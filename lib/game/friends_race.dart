part of 'grow_surfers_game.dart';

/// The race with friends: practice with bots, and room races where every
/// phone follows the server clock and the pings of the others.
///
/// Holds what only matters there. The phases, the race loop and the overlays
/// stay in [GrowSurfersGame].
class _FriendsRace {
  _FriendsRace(this.game);

  final GrowSurfersGame game;

  FriendsService get _service => game.friends;

  /// The race with friends, or null while playing the stages.
  final ValueNotifier<FriendsMatch?> match = ValueNotifier(null);

  /// Seconds until GO in a room race; 0 from GO on.
  final ValueNotifier<int> countdown = ValueNotifier(0);

  /// The stage to go back to after races with friends.
  RaceStage _soloStage = RaceStage.slope;

  /// Seconds since the launch, and when each racer reached the finish.
  double _raceTime = 0;
  double get raceTime => _raceTime;
  final Map<RacerComponent, double> _finishTimes = {};
  bool isOver = false;

  /// Room races: the race last taken part in, whether GO has passed, a
  /// slingshot shot released before GO, and the time since the last ping.
  String? _roomCode;
  int? _roomRace;
  bool isGo = false;
  ({double power, double aim})? _heldShot;
  double _sincePing = 0;
  bool _sentFinish = false;

  bool get isOn => match.value != null;
  bool get isOnline => match.value?.isOnline ?? false;

  /// A room with real friends, as opposed to practice with bots.
  bool get _isRoom => match.value?.racers.any((one) => one.id != null) ?? false;

  /// Clears what belongs to one race.
  void resetRace() {
    _raceTime = 0;
    _finishTimes.clear();
    isOver = false;
    isGo = false;
    _heldShot = null;
    _sincePing = 0;
    _sentFinish = false;
    countdown.value = 0;
  }

  // --------------------------------------------------------------- Start

  /// Where the slingshot of [racer] stands, or null if it has none.
  double? startLateralOf(RacerComponent racer) {
    final match = this.match.value;
    if (match == null) {
      if (racer == game.player) return 0;
      return racer == game.bot ? GameTuning.botStartLateral : null;
    }
    final place = match.racers.indexWhere((one) => one == racer.matchRacer);
    return place < 0 ? null : _startLateral(match, place);
  }

  /// Metres ahead of the start line of the slingshot of [racer]: only the
  /// rival of the stages stands ahead.
  double startDepthOf(RacerComponent racer) =>
      match.value == null && racer == game.bot ? GameTuning.botStartAhead : 0;

  static double _startLateral(FriendsMatch match, int place) =>
      (place - (match.racers.length - 1) / 2) * GameTuning.startSpacing;

  /// Puts everyone on their slingshot and lays out the shared track.
  void placeRacers(FriendsMatch match) {
    final player = game.player;
    final bots = game.bots;
    player
      ..matchRacer = match.player
      ..reset(lateral: _startLateral(match, match.playerIndex));
    final extraKmh = switch (match.stage) {
      RaceStage.slope => GameTuning.standInSlopeKmh,
      RaceStage.street => GameTuning.standInStreetKmh,
      RaceStage.city => GameTuning.standInCityKmh,
      RaceStage.volcano => GameTuning.standInVolcanoKmh,
      RaceStage.junction => GameTuning.standInJunctionKmh,
      RaceStage.shrine => GameTuning.standInShrineKmh,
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
    game.track.reset(stage: match.stage, seed: match.seed, hasCoins: false);
    game.perspective.snapToStart(close: GameTuning.friendsStartClose);
  }

  /// A room waits for the host to start.
  bool get mayLaunch => !_isRoom || isOnline;

  /// Before GO in a room the shot is kept and flies at GO. Until then the
  /// pull can still be changed. Returns whether it was kept.
  bool holdShot(double power, double aim) {
    if (!isOnline || isGo) return false;
    _heldShot = (power: power, aim: aim);
    return true;
  }

  void onFired() {
    _heldShot = null;
    for (final bot in game.bots.where((bot) => bot.inRace && !bot.isRemote)) {
      bot.launch();
    }
  }

  // ---------------------------------------------------------------- Race

  /// Counts down to GO and keeps the race time equal on every phone, also
  /// after the app was in the background.
  void followServerClock(double frameTime) {
    final startAt = match.value!.startAt!;
    final seconds = (_service.serverNow - startAt) / 1000;
    if (!isGo) {
      final left = math.max(0, -seconds).ceil();
      if (left != countdown.value && left > 0 && left <= 3) {
        game.feedback.play(Sfx.beep);
      }
      countdown.value = left;
      if (seconds < 0 || game.phase != GamePhase.aiming) return;
      isGo = true;
      game.feedback
        ..play(Sfx.go)
        ..buzz(Buzz.light);
      final shot = _heldShot;
      if (shot != null) game._fire(shot.power, shot.aim);
    }
    // The steps of this frame add [frameTime] again.
    _raceTime = seconds - frameTime;
  }

  /// Notes who arrives. The race ends when everyone is there, or some time
  /// after the first one.
  void advance(double dt) {
    _raceTime += dt;
    final player = game.player;
    final raceLength = game.raceLength;
    // Who gave up is not waited for.
    final racers = [
      player,
      ...game.bots.where((bot) => bot.inRace && !bot.hasLeft),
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
      isOver =
          racers.every(_finishTimes.containsKey) ||
          _raceTime >= first + GameTuning.finishWait;
    }
    if (isOnline) _sendPosition(dt);
    final waiting = game.isRunning || game.phase == GamePhase.aiming;
    if (waiting && (isOver || _finishTimes.containsKey(player))) {
      game._touch.clear();
      game.overlays.remove(GameOverlays.pause);
      game._phase = GamePhase.finished;
      game._publishStats();
      final first = game._stats.value.place == 1;
      game.feedback.play(first ? Sfx.win : Sfx.lose);
      if (first) game.feedback.buzz(Buzz.medium);
      game._showOnly(GameOverlays.friendsResults);
      return;
    }
    game._sinceHudUpdate += dt;
    if (isOver || game._sinceHudUpdate >= GameTuning.hudInterval) {
      game._publishStats();
    }
  }

  /// Tells the others where the player is, and the finish time once known.
  void _sendPosition(double dt) {
    if (_sentFinish) return;
    final player = game.player;
    final finish = _finishTimes[player];
    _sincePing += dt;
    if (finish == null && _sincePing < GameTuning.pingInterval) return;
    _sincePing = 0;
    _sentFinish = finish != null;
    _service.sendPing(
      RacerPing(
        travelled: player.travelled,
        lateral: player.lateral,
        height: player.jumpHeight,
        speedKmh: game.isRunning ? player.speedKmh : 0,
        finishTime: finish,
      ),
    );
  }

  /// Everyone in the race with friends, the leader first.
  List<RacerStanding> standings() => [
    for (final racer in [game.player, ...game.bots])
      if (racer.matchRacer case final who?)
        if (racer == game.player || racer.inRace)
          RacerStanding(
            racer: who,
            distance: racer.travelled,
            isPlayer: racer == game.player,
            finishTime: _finishTimes[racer],
            hasLeft: racer is BotComponent && racer.hasLeft,
          ),
  ]..sort(RacerStanding.compare);

  // --------------------------------------------------------- Menu, rooms

  /// Opens the menu for races with friends, also after such a race.
  void open() {
    if (game.phase != GamePhase.home && match.value == null) return;
    final before = match.value;
    if (before == null) _soloStage = game.stage.value;
    game._phase = GamePhase.home;
    final room = _service.room.value;
    final myId = _service.myId;
    if (room != null && myId != null) {
      _showRoom(room, myId);
    } else {
      _setMatch(
        stage: before?.stage ?? RaceStage.slope,
        look: before?.player.look ?? RacerLook.skritch,
        sled: before?.player.sled ?? 0,
      );
    }
    game._showOnly(GameOverlays.friendsMenu);
  }

  /// The people in the room on their slingshots, behind the waiting room.
  void _showRoom(FriendsRoom room, String myId) {
    match.value = FriendsMatch.preview(room, myId);
    game._stage.value = room.stage;
    game._resetTrack();
  }

  /// Follows the room: who is in it, and the start of a race.
  void onRoomChanged() {
    final room = _service.room.value;
    final myId = _service.myId;
    final inFriends = match.value != null;
    if (room == null || myId == null) {
      _roomCode = null;
      // Left the room, or it was closed: back to the menu with the bots.
      if (inFriends && _isRoom) {
        if (game.phase == GamePhase.paused) game.resumeEngine();
        game._phase = GamePhase.home;
        match.value = null;
        game._stage.value = _soloStage;
        open();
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
    if (inFriends && game.phase == GamePhase.home && !isOnline) {
      _showRoom(room, myId);
    }
  }

  void _startRoomRace(RoomRace race, String myId) {
    _roomRace = race.startAt;
    if (match.value == null) _soloStage = game.stage.value;
    if (game.phase == GamePhase.paused) game.resumeEngine();
    match.value = FriendsMatch.fromRace(race, myId);
    game._stage.value = race.stage;
    game._phase = GamePhase.home;
    game.prepareLaunch();
  }

  /// All stages are open here. What was won in the stages does not matter.
  void change({RaceStage? stage, RacerLook? look, int? sled}) {
    final match = this.match.value;
    if (match == null || game.phase != GamePhase.home) return;
    _setMatch(
      stage: stage ?? match.stage,
      look: look ?? match.player.look,
      sled: sled ?? match.player.sled,
      seed: match.seed,
    );
  }

  void _setMatch({
    required RaceStage stage,
    required RacerLook look,
    required int sled,
    int? seed,
  }) {
    match.value = FriendsMatch.withBots(
      stage: stage,
      seed: seed ?? game.track.newSeed(),
      look: look,
      sled: sled,
    );
    game._stage.value = stage;
    game._resetTrack();
  }

  /// Back to the stages.
  void close() {
    if (match.value == null) return;
    if (_service.room.value != null) _service.leaveRoom();
    match.value = null;
    game._stage.value = _soloStage;
    game.goHome();
  }

  /// Another race with the same friends on a new track.
  void playAgain() {
    if (match.value == null || game.phase != GamePhase.finished) return;
    if (isOnline) {
      backToRoom();
      return;
    }
    open();
    game.prepareLaunch();
  }

  /// From a room race back to the waiting room. The others may still race.
  void backToRoom() {
    if (!isOnline) return;
    final player = game.player;
    if (game.phase == GamePhase.running || game.phase == GamePhase.aiming) {
      _service.sendPing(
        RacerPing(
          travelled: player.travelled,
          lateral: player.lateral,
          height: 0,
          speedKmh: 0,
          hasLeft: true,
        ),
      );
    }
    game._phase = GamePhase.home;
    open();
  }

  /// Gives up a race with friends.
  void leave() {
    if (isOnline) {
      backToRoom();
    } else if (game.isRunning) {
      open();
    }
  }
}
