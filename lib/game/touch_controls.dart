part of 'grow_surfers_game.dart';

/// Turns touches into the player's actions: the slingshot pull while aiming,
/// steering and the double tap jump while racing.
///
/// Flame reports every touch as a drag, also one that does not move. Double
/// taps are found here by hand, because a separate tap recognizer would make
/// steering wait until it knows that a touch is not a tap.
class _TouchControls {
  _TouchControls(this.game);

  final GrowSurfersGame game;
  final SteeringInput _steering = SteeringInput();

  double _touchStart = 0;
  double _touchMoved = 0;
  double? _lastTap;

  /// Forgets all fingers, for example at a pause or a new race.
  void clear() {
    _lastTap = null;
    _steering.clear();
  }

  /// Moves the player as far as the fingers slid. Once per physics step.
  void steer() {
    final pixels = _steering.take();
    if (pixels == 0) return;
    game.player.slide(
      pixels /
          game.perspective.width *
          GameTuning.steerAcrossScreen *
          game.settings.steering.value,
    );
  }

  void start(DragStartEvent event) {
    final lastTap = _lastTap;
    _lastTap = null;
    _touchStart = game._clock;
    _touchMoved = 0;
    // Also a finger that lands before GO (a slingshot held for the start
    // with friends): it steers as soon as the race runs, not only the next
    // one. Moves before that still go to the slingshot, see [move].
    if (game.isRunning || game.phase == GamePhase.aiming) {
      _steering.press(event.pointerId);
    }
    if (!game.isRunning || lastTap == null) return;
    if (game._clock - lastTap <= GameTuning.doubleTapPause) {
      game.player.hop();
      _touchMoved = double.infinity; // A third tap starts a new pair.
    }
  }

  void move(DragUpdateEvent event) {
    final delta = event.canvasDelta;
    _touchMoved += delta.length;
    if (game.isRunning) {
      _steering.move(event.pointerId, delta.x);
    } else if (game.phase == GamePhase.aiming) {
      final pull = game.player.pull;
      final maxPull = game._maxPull;
      pull.setValues(
        (pull.x + delta.x).clamp(-maxPull, maxPull),
        (pull.y + delta.y).clamp(0, maxPull),
      );
      game._launchPower.value = math.min(pull.y / maxPull, 1);
    }
  }

  void end(DragEndEvent event) {
    _steering.release(event.pointerId);
    final wasTap =
        _touchMoved < GameTuning.tapSlop &&
        game._clock - _touchStart <= GameTuning.tapTime;
    if (game.isRunning && wasTap) _lastTap = game._clock;
    if (game.phase == GamePhase.aiming) game._launch();
  }

  /// Flame turns a cancel into an end afterwards, so the pull goes first.
  void cancel() {
    if (game.phase == GamePhase.aiming) game._cancelPull();
  }
}
