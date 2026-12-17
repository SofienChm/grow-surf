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
import '../services/progression_service.dart';
import 'components/bot_component.dart';
import 'components/fog_painter.dart';
import 'components/player_component.dart';
import 'components/racer_component.dart';
import 'components/scenery_component.dart';
import 'components/slingshot_component.dart';
import 'components/snow_effects_component.dart';
import 'components/snowfall_component.dart';
import 'components/track_background_component.dart';
import 'game_tuning.dart';
import 'game_sprites.dart';
import 'perspective.dart';
import 'steering_input.dart';
import 'track_manager.dart';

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
}

class GrowSurfersGame extends FlameGame with DragCallbacks {
  GrowSurfersGame({
    required this.progression,
    required this.ads,
    FriendsService? friends,
    math.Random? random,
  }) : friends = friends ?? FirebaseFriendsService(),
       track = TrackManager(random: random);

  final ProgressionService progression;
  final AdRewardService ads;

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

  /// What the UI listens to.
  ValueListenable<RunStats> get stats => _stats;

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
  ValueListenable<FriendsMatch?> get match => _match;
  final ValueNotifier<FriendsMatch?> _match = ValueNotifier(null);

  /// The stage to go back to after races with friends.
  RaceStage _soloStage = RaceStage.slope;

  /// Seconds since the launch, and when each racer reached the finish.
  double _raceTime = 0;
  final Map<RacerComponent, double> _finishTimes = {};
  bool _matchOver = false;

  /// Room races: the race last taken part in, whether GO has passed, a
  /// slingshot shot released before GO, and the time since the last ping.
  String? _roomCode;
  int? _roomRace;
  bool _go = false;
  ({double power, double aim})? _heldShot;
  double _sincePing = 0;
  bool _sentFinish = false;

  /// Seconds until GO in a room race; 0 from GO on.
  ValueListenable<int> get countdown => _countdown;
  final ValueNotifier<int> _countdown = ValueNotifier(0);

  bool get _isOnline => _match.value?.isOnline ?? false;

  /// The abilities in the current race: bought ones in the stages, the same
  /// for everyone with friends.
  PlayerProfile get racingProfile => _match.value == null
      ? progression.profile.value
      : FriendsMatch.equalPower;

  /// Where the slingshot of [racer] stands, or null if it has none.
  double? startLateralOf(RacerComponent racer) {
    final match = _match.value;
    if (match == null) return racer == player ? 0 : null;
    final place = match.racers.indexWhere((one) => one == racer.matchRacer);
    return place < 0 ? null : _startLateral(match, place);
  }

  static double _startLateral(FriendsMatch match, int place) =>
      (place - (match.racers.length - 1) / 2) * GameTuning.startSpacing;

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
      _phase == GamePhase.aiming && _isOnline && _go ||
      _phase == GamePhase.finished && _match.value != null && !_matchOver;
  bool get isHeldInSlingshot =>
      _phase == GamePhase.home || _phase == GamePhase.aiming;

  final SteeringInput _steering = SteeringInput();

  double _sinceHudUpdate = 0;

  // Double tap detection. Done by hand because a separate tap recognizer would
  // make steering wait until it knows that a touch is not a tap.
  double _clock = 0;
  double _touchStart = 0;
  double _touchMoved = 0;
  double? _lastTap;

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
    await Future.wait([progression.load(), sprites.load(images)]);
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
      SnowfallComponent(),
    ]);
    _resetTrack();
    friends.room.addListener(_onRoomChanged);
  }

  @override
  void onRemove() {
    friends.room.removeListener(_onRoomChanged);
    super.onRemove();
  }

  @override
  void update(double dt) {
    final time = math.min(dt, GameTuning.maxFrameTime);
    if (_isOnline) _followServerClock(time);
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
        steering: player.sideways,
        speedKmh: isRunning ? player.speedKmh : 0,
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

  /// Counts down to GO and keeps the race time equal on every phone, also
  /// after the app was in the background.
  void _followServerClock(double frameTime) {
    final startAt = _match.value!.startAt!;
    final seconds = (friends.serverNow - startAt) / 1000;
    if (!_go) {
      _countdown.value = math.max(0, -seconds).ceil();
      if (seconds < 0 || _phase != GamePhase.aiming) return;
      _go = true;
      final shot = _heldShot;
      if (shot != null) _fire(shot.power, shot.aim);
    }
    // The steps of this frame add [frameTime] again.
    _raceTime = seconds - frameTime;
  }

  void _advanceRace(double dt) {
    _steering.update(dt);
    player.heldDirection = _steering.direction;
    if (isRunning) player.advance(dt);
    for (final bot in bots) {
      if (bot.inRace) bot.advance(dt);
    }
    track.advance();
    if (_match.value != null) {
      _advanceMatch(dt);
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

  /// Notes who arrives. The race ends when everyone is there, or some time
  /// after the first one.
  void _advanceMatch(double dt) {
    _raceTime += dt;
    // Who gave up is not waited for.
    final racers = [
      player,
      ...bots.where((bot) => bot.inRace && !bot.hasLeft),
    ];
    for (final racer in racers) {
      if (_finishTimes.containsKey(racer)) continue;
      if (racer is BotComponent && racer.isRemote) {
        // Measured on the friend's phone.
        if (racer.remoteFinishTime case final time?) {
          _finishTimes[racer] = time;
        }
        continue;
      }
      final past = racer.travelled - raceLength;
      if (past < 0) continue;
      // The moment at the line, not at the end of this step.
      final speed = racer.speedKmh * GameTuning.worldSpeedPerKmh;
      _finishTimes[racer] = _raceTime - math.min(past / speed, dt);
    }
    if (_finishTimes.isNotEmpty) {
      final first = _finishTimes.values.reduce(math.min);
      _matchOver =
          racers.every(_finishTimes.containsKey) ||
          _raceTime >= first + GameTuning.finishWait;
    }
    if (_isOnline) _sendPosition(dt);
    final waiting = isRunning || _phase == GamePhase.aiming;
    if (waiting && (_matchOver || _finishTimes.containsKey(player))) {
      _steering.clear();
      overlays.remove(GameOverlays.pause);
      _phase = GamePhase.finished;
      _publishStats();
      _showOnly(GameOverlays.friendsResults);
      return;
    }
    _sinceHudUpdate += dt;
    if (_matchOver || _sinceHudUpdate >= GameTuning.hudInterval) {
      _publishStats();
    }
  }

  /// Tells the others where the player is, and the finish time once known.
  void _sendPosition(double dt) {
    if (_sentFinish) return;
    final finish = _finishTimes[player];
    _sincePing += dt;
    if (finish == null && _sincePing < GameTuning.pingInterval) return;
    _sincePing = 0;
    _sentFinish = finish != null;
    friends.sendPing(
      RacerPing(
        travelled: player.travelled,
        lateral: player.lateral,
        height: player.jumpHeight,
        speedKmh: isRunning ? player.speedKmh : 0,
        finishTime: finish,
      ),
    );
  }

  /// Everyone in the race with friends, the leader first.
  List<RacerStanding> _standings() => [
    for (final racer in [player, ...bots])
      if (racer.matchRacer case final who?)
        if (racer == player || racer.inRace)
          RacerStanding(
            racer: who,
            distance: racer.travelled,
            isPlayer: racer == player,
            finishTime: _finishTimes[racer],
            hasLeft: racer is BotComponent && racer.hasLeft,
          ),
  ]..sort(RacerStanding.compare);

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
      standings: _standings(),
      isOver: _matchOver,
    );
  }

  /// Shows the home menu with the player waiting in the slingshot.
  void goHome() {
    _resetTrack();
    _phase = GamePhase.home;
    _showOnly(GameOverlays.startMenu);
  }

  /// Opens the menu for races with friends, also after such a race.
  void openFriends() {
    if (_phase != GamePhase.home && _match.value == null) return;
    final before = _match.value;
    if (before == null) _soloStage = _stage.value;
    _phase = GamePhase.home;
    final room = friends.room.value;
    final myId = friends.myId;
    if (room != null && myId != null) {
      _showRoom(room, myId);
    } else {
      _setMatch(
        stage: before?.stage ?? RaceStage.slope,
        look: before?.player.look ?? RacerLook.blue,
      );
    }
    _showOnly(GameOverlays.friendsMenu);
  }

  /// The people in the room on their slingshots, behind the waiting room.
  void _showRoom(FriendsRoom room, String myId) {
    _match.value = FriendsMatch.preview(room, myId);
    _stage.value = room.stage;
    _resetTrack();
  }

  /// Follows the room: who is in it, and the start of a race.
  void _onRoomChanged() {
    final room = friends.room.value;
    final myId = friends.myId;
    final inFriends = _match.value != null;
    if (room == null || myId == null) {
      _roomCode = null;
      // Left the room, or it was closed: back to the menu with the bots.
      if (inFriends && _match.value!.racers.any((one) => one.id != null)) {
        if (_phase == GamePhase.paused) resumeEngine();
        _phase = GamePhase.home;
        _match.value = null;
        _stage.value = _soloStage;
        openFriends();
      }
      return;
    }
    final race = room.race;
    if (room.code != _roomCode) {
      // A race that was on before joining is not ours.
      _roomCode = room.code;
      _roomRace = race?.startAt;
    }
    if (race != null &&
        race.startAt != _roomRace &&
        race.racers.any((one) => one.id == myId)) {
      _startRoomRace(race, myId);
      return;
    }
    if (inFriends && _phase == GamePhase.home && !_isOnline) {
      _showRoom(room, myId);
    }
  }

  void _startRoomRace(RoomRace race, String myId) {
    _roomRace = race.startAt;
    if (_match.value == null) _soloStage = _stage.value;
    if (_phase == GamePhase.paused) resumeEngine();
    _match.value = FriendsMatch.fromRace(race, myId);
    _stage.value = race.stage;
    _phase = GamePhase.home;
    prepareLaunch();
  }

  /// Host only: everyone in the room goes to the start.
  Future<void> startRoomRace() => friends.startRace(track.newSeed());

  /// All stages are open here. What was won in the stages does not matter.
  void changeMatch({RaceStage? stage, RacerLook? look}) {
    final match = _match.value;
    if (match == null || _phase != GamePhase.home) return;
    _setMatch(
      stage: stage ?? match.stage,
      look: look ?? match.player.look,
      seed: match.seed,
    );
  }

  void _setMatch({
    required RaceStage stage,
    required RacerLook look,
    int? seed,
  }) {
    _match.value = FriendsMatch.withBots(
      stage: stage,
      seed: seed ?? track.newSeed(),
      look: look,
    );
    _stage.value = stage;
    _resetTrack();
  }

  /// Back to the stages.
  void closeFriends() {
    if (_match.value == null) return;
    if (friends.room.value != null) friends.leaveRoom();
    _match.value = null;
    _stage.value = _soloStage;
    goHome();
  }

  /// Another race with the same friends on a new track.
  void playAgain() {
    if (_match.value == null || _phase != GamePhase.finished) return;
    if (_isOnline) {
      backToRoom();
      return;
    }
    openFriends();
    prepareLaunch();
  }

  /// From a room race back to the waiting room. The others may still race.
  void backToRoom() {
    if (!_isOnline) return;
    if (_phase == GamePhase.running || _phase == GamePhase.aiming) {
      friends.sendPing(
        RacerPing(
          travelled: player.travelled,
          lateral: player.lateral,
          height: 0,
          speedKmh: 0,
          hasLeft: true,
        ),
      );
    }
    _phase = GamePhase.home;
    openFriends();
  }

  /// Changes the stage, with its own progress, and shows it behind the menu.
  void selectStage(RaceStage stage) {
    if (_phase != GamePhase.home || stage == _stage.value) return;
    if (_match.value != null) return;
    if (!progression.isUnlocked(stage)) return;
    _stage.value = stage;
    progression.selectStage(stage);
    _resetTrack();
  }

  /// Leaves the menu so that the player can pull the slingshot back.
  void prepareLaunch() {
    if (_phase != GamePhase.home) return;
    // A room waits for the host to start.
    if (_match.value?.racers.any((one) => one.id != null) ?? false) {
      if (!_isOnline) return;
    }
    _resetTrack();
    _phase = GamePhase.aiming;
    _showOnly(GameOverlays.launch);
  }

  void _resetTrack() {
    _lastTap = null;
    _steering.clear();
    _raceTime = 0;
    _finishTimes.clear();
    _matchOver = false;
    _go = false;
    _heldShot = null;
    _sincePing = 0;
    _sentFinish = false;
    _countdown.value = 0;
    final match = _match.value;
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
      _placeRacers(match);
      track.reset(stage: match.stage, seed: match.seed, hasCoins: false);
      perspective.snapToStart(close: GameTuning.friendsStartClose);
    }
    _background.reset();
    scenery.reset();
    playerSpray.reset();
    for (final spray in _botSprays) {
      spray.reset();
    }
    for (final trail in _trails) {
      trail.reset();
    }
    _launchPower.value = 0;
  }

  void _placeRacers(FriendsMatch match) {
    player
      ..matchRacer = match.player
      ..reset(lateral: _startLateral(match, match.playerIndex));
    final extraKmh = switch (match.stage) {
      RaceStage.slope => GameTuning.standInSlopeKmh,
      RaceStage.street => GameTuning.standInStreetKmh,
      RaceStage.city => GameTuning.standInCityKmh,
    };
    var next = 0;
    for (final (place, racer) in match.racers.indexed) {
      if (place == match.playerIndex) continue;
      bots[next].join(
        racer,
        lateral: _startLateral(match, place),
        extraKmh: racer.id == null ? extraKmh[next] : 0,
      );
      next++;
    }
    for (final bot in bots.skip(next)) {
      bot.leave();
    }
  }

  void _launch() {
    final power = _launchPower.value;
    if (power < GameTuning.minLaunchPower) {
      _cancelPull();
      return;
    }
    final aim = -player.pull.x / _maxPull;
    if (_isOnline && !_go) {
      // Flies at GO. Until then the pull can still be changed.
      _heldShot = (power: power, aim: aim);
      return;
    }
    _fire(power, aim);
  }

  void _fire(double power, double aim) {
    _heldShot = null;
    player.launch(power: power, aim: aim);
    if (_match.value != null) {
      for (final bot in bots.where((bot) => bot.inRace && !bot.isRemote)) {
        bot.launch();
      }
    }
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
    _steering.clear();
    if (_match.value != null) {
      overlays.add(GameOverlays.pause);
      return;
    }
    _phase = GamePhase.paused;
    overlays.add(GameOverlays.pause);
    pauseEngine();
  }

  void resumeRace() {
    if (_match.value != null) overlays.remove(GameOverlays.pause);
    if (_phase != GamePhase.paused) return;
    _phase = GamePhase.running;
    overlays.remove(GameOverlays.pause);
    resumeEngine();
  }

  /// Gives up a race with friends.
  void leaveMatch() {
    if (_isOnline) {
      backToRoom();
    } else if (isRunning) {
      openFriends();
    }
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
    _showOnly(GameOverlays.gameOver);
  }

  /// Flame reports every touch as a drag, also one that does not move.
  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    final lastTap = _lastTap;
    _lastTap = null;
    _touchStart = _clock;
    _touchMoved = 0;
    if (isRunning) {
      _steering.press(
        event.pointerId,
        onRightHalf: event.canvasPosition.x > perspective.width / 2,
      );
    }
    if (!isRunning || lastTap == null) return;
    if (_clock - lastTap <= GameTuning.doubleTapPause) {
      player.hop();
      _touchMoved = double.infinity; // A third tap starts a new pair.
    }
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    final delta = event.canvasDelta;
    _touchMoved += delta.length;
    if (isRunning) {
      _steering.move(event.pointerId, delta.x);
    } else if (_phase == GamePhase.aiming) {
      final pull = player.pull;
      pull.setValues(
        (pull.x + delta.x).clamp(-_maxPull, _maxPull),
        (pull.y + delta.y).clamp(0, _maxPull),
      );
      _launchPower.value = math.min(pull.y / _maxPull, 1);
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _steering.release(event.pointerId);
    final wasTap =
        _touchMoved < GameTuning.tapSlop &&
        _clock - _touchStart <= GameTuning.tapTime;
    if (isRunning && wasTap) _lastTap = _clock;
    if (_phase == GamePhase.aiming) _launch();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    // Flame turns a cancel into an end, so drop the pull first.
    if (_phase == GamePhase.aiming) _cancelPull();
    super.onDragCancel(event);
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      if (_match.value == null) pauseRace();
    }
    super.lifecycleStateChange(state);
  }
}
