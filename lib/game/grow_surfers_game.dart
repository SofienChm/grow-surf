import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;

import '../models/friends_match.dart';
import '../models/friends_room.dart';
import '../models/player_profile.dart';
import '../models/race_stage.dart';
import '../models/run_stats.dart';
import '../services/ad_reward_service.dart';
import '../services/friends_service.dart';
import '../services/game_feedback.dart';
import '../services/progression_service.dart';
import '../services/settings_service.dart';
import 'components/bot_component.dart';
import 'components/fog_painter.dart';
import 'components/giant_snowball_component.dart';
import 'components/player_component.dart';
import 'components/racer_component.dart';
import 'components/scenery_component.dart';
import 'components/slingshot_component.dart';
import 'components/snow_effects_component.dart';
import 'components/snowfall_component.dart';
import 'components/stick_component.dart';
import 'components/track_background_component.dart';
import 'game_tuning.dart';
import 'game_sprites.dart';
import 'perspective.dart';
import 'steering_input.dart';
import 'track_manager.dart';

part 'friends_race.dart';
part 'touch_controls.dart';

/// home -> aiming -> running (<-> paused) -> finished -> home
enum GamePhase { home, aiming, running, paused, finished }

/// Keys of the Flutter overlays registered on the `GameWidget`.
abstract final class GameOverlays {
  static const String startMenu = 'startMenu';
  static const String launch = 'launch';
  static const String hud = 'hud';
  static const String pause = 'pause';
  static const String gameOver = 'gameOver';
  static const String friendsMenu = 'friendsMenu';
  static const String friendsResults = 'friendsResults';
  static const String settings = 'settings';
}

/// The game: phases, the race loop, the stages and the overlays.
///
/// The race with friends is in `friends_race.dart`, the touches in
/// `touch_controls.dart`. Both are parts of this library, so they can use its
/// private members.
class GrowSurfersGame extends FlameGame with DragCallbacks {
  GrowSurfersGame({
    required this.progression,
    required this.ads,
    FriendsService? friends,
    GameSettings? settings,
    GameFeedback? feedback,
    math.Random? random,
  }) : friends = friends ?? FirebaseFriendsService(),
       settings = settings ?? GameSettings(),
       feedback = feedback ?? const SilentFeedback(),
       track = TrackManager(random: random);

  final ProgressionService progression;
  final AdRewardService ads;

  /// The player's choices, like how fast steering is.
  final GameSettings settings;

  /// Sounds and vibrations. Silent unless the app gives a real one.
  final GameFeedback feedback;

  /// Rooms and live positions for races with friends.
  final FriendsService friends;

  final Perspective perspective = Perspective();
  final PlayerComponent player = PlayerComponent();

  /// Everyone but the player. The stages only need the first one, the rival.
  final List<BotComponent> bots = [
    for (var i = 1; i < FriendsMatch.maxRacers; i++) BotComponent(),
  ];
  BotComponent get bot => bots.first;
  final TrackManager track;
  final GameSprites sprites = GameSprites();
  final FogPainter fogPainter = FogPainter();
  final TrackBackgroundComponent _background = TrackBackgroundComponent();
  final SceneryComponent scenery = SceneryComponent();

  /// Stage 4 only.
  final GiantSnowballComponent snowball = GiantSnowballComponent();
  late final SnowSprayComponent playerSpray = SnowSprayComponent(player);
  late final List<SnowSprayComponent> _botSprays = [
    for (final bot in bots)
      SnowSprayComponent(bot, maxFlakes: bot == this.bot ? 130 : 50),
  ];
  late final List<SledTrailComponent> _trails = [
    for (final bot in bots) SledTrailComponent(bot),
    SledTrailComponent(player),
  ];

  final ValueNotifier<RunStats> _stats = ValueNotifier(
    RunStats(raceLength: RaceStage.slope.raceLength),
  );

  late final _FriendsRace _withFriends = _FriendsRace(this);
  late final _TouchControls _touch = _TouchControls(this);

  /// What the UI listens to.
  ValueListenable<RunStats> get stats => _stats;

  /// The floating steering stick, and the finger offset for a full stick.
  SteeringInput get stick => _touch.stick;
  double get stickRange => _touch.stickRange;

  /// Slingshot power while aiming, 0..1.
  ValueListenable<double> get launchPower => _launchPower;
  final ValueNotifier<double> _launchPower = ValueNotifier(0);

  /// The stage of the next race. Chosen on the home menu.
  ValueListenable<RaceStage> get stage => _stage;
  final ValueNotifier<RaceStage> _stage = ValueNotifier(RaceStage.slope);

  double get raceLength => _stage.value.raceLength;

  bool get _isCity => _stage.value == RaceStage.city;

  double get rivalSpeedKmh {
    final profile = progression.profile.value;
    final speed = profile.rivalSpeedKmh;
    return _isCity
        ? math.min(
            speed +
                GameTuning.cityRivalExtraKmh +
                GameTuning.cityRivalExtraPerWin * profile.wins,
            GameTuning.cityRivalMaxKmh,
          )
        : speed;
  }

  double get _airCoinsPerSecond =>
      _isCity ? GameTuning.cityAirCoinsPerSecond : GameTuning.airCoinsPerSecond;

  /// The race with friends, or null while playing the stages.
  ValueListenable<FriendsMatch?> get match => _withFriends.match;

  /// Seconds until GO in a room race; 0 from GO on.
  ValueListenable<int> get countdown => _withFriends.countdown;

  /// Seconds since GO in a race with friends: the server's clock in a room,
  /// so the same on every phone. Things that move by themselves (the giant
  /// snowball of stage 4) follow it.
  double get raceSeconds => _withFriends.raceTime;

  /// The abilities in the current race: bought ones in the stages, the same
  /// for everyone with friends.
  PlayerProfile get racingProfile =>
      _withFriends.isOn ? FriendsMatch.equalPower : progression.profile.value;

  /// Where the slingshot of [racer] stands, or null if it has none.
  double? startLateralOf(RacerComponent racer) =>
      _withFriends.startLateralOf(racer);

  /// Metres ahead of the start line where the slingshot of [racer] stands.
  double startDepthOf(RacerComponent racer) =>
      _withFriends.startDepthOf(racer);

  /// What the last finished run paid.
  RunReward? get lastReward => _lastReward;
  RunReward? _lastReward;

  GamePhase _phase = GamePhase.home;
  GamePhase get phase => _phase;
  bool get isRunning => _phase == GamePhase.running;

  /// With friends the others go on after the player has arrived.
  /// In a room the others start at GO, also if the player is still aiming.
  bool get isRaceOn =>
      isRunning ||
      _phase == GamePhase.aiming &&
          _withFriends.isOnline &&
          _withFriends.isGo ||
      _phase == GamePhase.finished && _withFriends.isOn && !_withFriends.isOver;
  bool get isHeldInSlingshot =>
      _phase == GamePhase.home || _phase == GamePhase.aiming;

  double _sinceHudUpdate = 0;

  /// Seconds the game has run. Used to tell taps apart.
  double _clock = 0;

  /// TAP TO PLAY was pressed while the art of the stage was still loading.
  bool _launchWhenReady = false;

  @override
  void onGameResize(Vector2 size) {
    perspective.resize(size);
    super.onGameResize(size);
  }

  @override
  Future<void> onLoad() async {
    // World coordinates equal screen pixels; Perspective does the projection.
    // Flame's own camera only rolls and shakes the finished picture.
    camera.viewfinder.anchor = Anchor.center;
    await progression.load();
    // Opens where the player has not yet beaten the rival.
    final start = progression.stageToPlay;
    if (start != _stage.value) {
      _stage.value = start;
      progression.selectStage(start);
    }
    await Future.wait([
      settings.load(),
      sprites.load(images, stage: _stage.value),
    ]);
    // The sounds do not hold up the splash; until loaded they are silent.
    unawaited(feedback.load());
    await world.addAll([
      _background,
      scenery,
      ..._trails,
      track,
      for (final bot in bots) SlingshotComponent(bot),
      SlingshotComponent(player),
      ...bots,
      player,
      playerSpray,
      ..._botSprays,
      snowball,
      SnowfallComponent(),
    ]);
    await camera.viewport.add(StickComponent());
    _resetTrack();
    friends.room.addListener(_withFriends.onRoomChanged);
  }

  @override
  void onRemove() {
    friends.room.removeListener(_withFriends.onRoomChanged);
    super.onRemove();
  }

  @override
  void update(double dt) {
    final time = math.min(dt, GameTuning.maxFrameTime);
    if (_withFriends.isOnline) _withFriends.followServerClock(time);
    // The small tolerance avoids an extra step from rounding at 60 fps.
    _clock += time;
    final steps = math.max(1, (time / GameTuning.maxStep - 0.01).ceil());
    for (var i = 0; i < steps; i++) {
      if (isRaceOn) _advanceRace(time / steps);
      perspective.update(
        time / steps,
        travelled: player.travelled,
        // With friends, all four are in view at the start.
        lateral: isHeldInSlingshot ? 0 : player.lateral,
        heading: isRunning ? player.heading : 0,
        speedKmh: isRunning ? player.speedKmh : 0,
        boost: isRunning
            ? player.motion.boost / GameTuning.maxPickupBoostKmh
            : 0,
        jumpHeight: player.jumpHeight,
        pulledBack: !isHeldInSlingshot,
      );
      super.update(time / steps); // Places the components.
    }
    final shake = perspective.shakeOffset;
    camera.viewfinder
      ..angle = perspective.roll
      ..position = Vector2(
        perspective.width / 2 + shake.dx,
        perspective.height / 2 + shake.dy,
      );
  }

  void _advanceRace(double dt) {
    _touch.steer();
    if (isRunning) player.advance(dt);
    for (final bot in bots) {
      if (bot.inRace) bot.advance(dt);
    }
    track.advance();
    if (_withFriends.isOn) {
      _withFriends.advance(dt);
      return;
    }

    if (player.travelled >= raceLength || bot.travelled >= raceLength) {
      _finishRace(
        player.travelled >= bot.travelled ? RunOutcome.won : RunOutcome.lost,
      );
      return;
    }
    _sinceHudUpdate += dt;
    if (_sinceHudUpdate >= GameTuning.hudInterval) _publishStats();
  }

  void _publishStats([RunOutcome outcome = RunOutcome.inProgress]) {
    _sinceHudUpdate = 0;
    _stats.value = RunStats(
      raceLength: raceLength,
      distance: player.travelled,
      botDistance: bot.travelled,
      speedKmh: player.speedKmh,
      boost: player.boost,
      coins: player.coins,
      crystals: player.crystals,
      airCoins: (player.totalAirTime * _airCoinsPerSecond).floor(),
      isFlying: player.currentAirTime >= GameTuning.airTimeFrom,
      outcome: outcome,
      standings: _withFriends.standings(),
      isOver: _withFriends.isOver,
    );
  }

  /// Shows the home menu with the player waiting in the slingshot.
  void goHome() {
    _resetTrack();
    _phase = GamePhase.home;
    _showOnly(GameOverlays.startMenu);
  }

  /// The stage that the last race opened by a win, or null. The reward
  /// screen then leads there instead of back to the same stage.
  RaceStage? get stageWon {
    if (_withFriends.isOn || _stats.value.outcome != RunOutcome.won) {
      return null;
    }
    final next = _stage.value.next;
    return next != null && progression.isUnlocked(next) ? next : null;
  }

  /// After a win: the home menu of the next stage.
  void goToNextStage() {
    final next = stageWon;
    goHome();
    if (next != null) selectStage(next);
  }

  // ----------------------------------------------------- Race with friends

  /// Opens the menu for races with friends, also after such a race.
  void openFriends() => _withFriends.open();

  /// Host only: everyone in the room goes to the start.
  Future<void> startRoomRace() => friends.startRace(track.newSeed());

  /// All stages are open here. What was won in the stages does not matter.
  void changeMatch({RaceStage? stage, RacerLook? look, int? sled}) =>
      _withFriends.change(stage: stage, look: look, sled: sled);

  /// Back to the stages.
  void closeFriends() => _withFriends.close();

  /// Another race with the same friends on a new track.
  void playAgain() => _withFriends.playAgain();

  /// From a room race back to the waiting room. The others may still race.
  void backToRoom() => _withFriends.backToRoom();

  /// Gives up a race with friends.
  void leaveMatch() => _withFriends.leave();

  // ---------------------------------------------------------- Stages, race

  /// Changes the stage, with its own progress, and shows it behind the menu.
  void selectStage(RaceStage stage) {
    if (_phase != GamePhase.home || stage == _stage.value) return;
    if (_withFriends.isOn || stage.friendsOnly) return;
    if (!progression.isUnlocked(stage)) return;
    _stage.value = stage;
    progression.selectStage(stage);
    _resetTrack();
  }

  /// Leaves the menu so that the player can pull the slingshot back. Waits
  /// for the art of the stage if it is still loading.
  void prepareLaunch() {
    if (_phase != GamePhase.home) return;
    if (!_withFriends.mayLaunch) return;
    _useRacerArt(_withFriends.match.value);
    if (!sprites.isReady(_stage.value) || !sprites.racersReady) {
      _launchWhenReady = true;
      return;
    }
    _launchWhenReady = false;
    _resetTrack();
    _phase = GamePhase.aiming;
    _showOnly(GameOverlays.launch);
  }

  /// Loads the art of the stage on screen and frees that of the others.
  void _useStageArt() {
    final stage = _stage.value;
    if (sprites.isReady(stage)) {
      sprites.useStage(stage);
      return;
    }
    sprites.useStage(stage).then((_) {
      fogPainter.forgetPictures();
      if (stage != _stage.value) return;
      // Things placed while the pictures were missing had no size yet.
      if (_phase == GamePhase.home) _resetTrack();
      if (_launchWhenReady) prepareLaunch();
    });
  }

  /// Loads the characters and sleds of the friends race on screen, and
  /// frees those of earlier ones.
  void _useRacerArt(FriendsMatch? match) {
    final loading = sprites.useRacers(match?.art ?? const {});
    if (sprites.racersReady) return;
    loading.then((_) {
      if (sprites.racersReady && _launchWhenReady) prepareLaunch();
    });
  }

  void _resetTrack() {
    _touch.clear();
    _withFriends.resetRace();
    _useStageArt();
    final match = _withFriends.match.value;
    _useRacerArt(match);
    if (match == null) {
      player
        ..matchRacer = null
        ..reset();
      for (final bot in bots.skip(1)) {
        bot.leave();
      }
      bot.reset(speedKmh: rivalSpeedKmh);
      track.reset(stage: _stage.value);
      perspective.snapToStart();
    } else {
      _withFriends.placeRacers(match);
    }
    _background.reset();
    scenery.reset();
    snowball.reset();
    playerSpray.reset();
    for (final spray in _botSprays) {
      spray.reset();
    }
    for (final trail in _trails) {
      trail.reset();
    }
    _launchPower.value = 0;
  }

  void _launch() {
    final power = _launchPower.value;
    if (power < GameTuning.minLaunchPower) {
      _cancelPull();
      return;
    }
    final aim = -player.pull.x / _maxPull;
    if (_withFriends.holdShot(power, aim)) return;
    _fire(power, aim);
  }

  void _fire(double power, double aim) {
    player.launch(power: power, aim: aim);
    feedback
      ..play(Sfx.launch, volume: 0.5 + 0.5 * power)
      ..buzz(Buzz.light);
    if (_withFriends.isOn) _withFriends.onFired();
    _phase = GamePhase.running;
    _publishStats();
    _showOnly(GameOverlays.hud);
  }

  void _cancelPull() {
    player.pull.setZero();
    _launchPower.value = 0;
  }

  double get _maxPull => perspective.height * GameTuning.maxPullFraction;

  void _showOnly(String overlay) {
    overlays.removeAll(overlays.activeOverlays.toList());
    overlays.add(overlay);
  }

  /// With friends nobody can stop the race; this only offers to leave it.
  void pauseRace() {
    if (!isRunning) return;
    _touch.clear();
    if (_withFriends.isOn) {
      overlays.add(GameOverlays.pause);
      return;
    }
    _phase = GamePhase.paused;
    overlays.add(GameOverlays.pause);
    pauseEngine();
  }

  void resumeRace() {
    if (_withFriends.isOn) overlays.remove(GameOverlays.pause);
    if (_phase != GamePhase.paused) return;
    _phase = GamePhase.running;
    overlays.remove(GameOverlays.pause);
    resumeEngine();
  }

  /// Ends a paused race early. It counts as lost but still pays.
  void giveUp() {
    if (_phase != GamePhase.paused) return;
    _finishRace(RunOutcome.lost);
    resumeEngine();
  }

  void _finishRace(RunOutcome outcome) {
    _phase = GamePhase.finished;
    _publishStats(outcome);
    _lastReward = progression.recordRun(_stats.value);
    feedback.play(outcome == RunOutcome.won ? Sfx.win : Sfx.lose);
    if (outcome == RunOutcome.won) feedback.buzz(Buzz.medium);
    _showOnly(GameOverlays.gameOver);
  }

  /// Buys an upgrade on the home menu, with a sound.
  void buyUpgrade(UpgradeKind kind) {
    if (!progression.profile.value.canBuy(kind)) return;
    progression.buyUpgrade(kind);
    feedback
      ..play(Sfx.buy)
      ..buzz(Buzz.light);
  }

  /// Settings open on top of the menu or the pause screen.
  void openSettings() {
    if (isRunning && !_withFriends.isOn) return; // Pause first.
    overlays.add(GameOverlays.settings);
  }

  void closeSettings() => overlays.remove(GameOverlays.settings);

  // --------------------------------------------------------------- Touches

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _touch.start(event);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    _touch.move(event);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _touch.end(event);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    _touch.cancel();
    super.onDragCancel(event);
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (!_withFriends.isOn) pauseRace();
    }
    super.lifecycleStateChange(state);
  }
}
