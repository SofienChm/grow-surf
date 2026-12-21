part of 'grow_surfers_game.dart';

/// Turns touches into the player's actions: the slingshot pull while aiming,
/// the floating stick and swipes while racing.
///
/// A quick flick up jumps, a quick flick down in the air dives back to the
/// snow. Swipes are found here by hand from the drag callbacks, because a
/// separate recognizer would make steering wait until it knows what a touch
/// is. The sideways part of a swipe still moves the stick.
class _TouchControls {
  _TouchControls(this.game);

  final GrowSurfersGame game;
  final SteeringInput _steering = SteeringInput();

  /// The stick, for drawing it.
  SteeringInput get stick => _steering;

  /// Finger offset in pixels for a full stick. A higher steering setting
  /// makes it shorter, so the same move turns harder.
  double get stickRange =>
      GameTuning.stickRange *
      game.perspective.width /
      game.settings.steering.value;

  /// Fingers that may still become a swipe: when they touched down and how
  /// far they moved since. A finger leaves once it swiped or took too long.
  final Map<int, ({double since, double dx, double dy})> _swipes = {};

  /// Forgets all fingers, for example at a pause or a new race.
  void clear() {
    _swipes.clear();
    _steering.clear();
  }

  /// Gives the player the stick. Once per physics step.
  void steer() {
    if (_steering.isActive) game.player.takeStick();
    game.player.stick = _steering.value(stickRange);
  }

  void start(DragStartEvent event) {
    // Also a finger that lands before GO (a slingshot held for the start
    // with friends): it steers as soon as the race runs, not only the next
    // one. Moves before that still go to the slingshot, see [move].
    if (game.isRunning || game.phase == GamePhase.aiming) {
      final at = event.canvasPosition;
      _steering.press(event.pointerId, at.x, at.y);
    }
    if (game.isRunning) {
      _swipes[event.pointerId] = (since: game._clock, dx: 0, dy: 0);
    }
  }

  void move(DragUpdateEvent event) {
    final delta = event.canvasDelta;
    if (game.isRunning) {
      _steering.move(event.pointerId, delta.x);
      _checkSwipe(event.pointerId, delta.x, delta.y);
    } else if (game.phase == GamePhase.aiming) {
      // The pull does not steer: the stick starts where the finger is at GO.
      _steering
        ..move(event.pointerId, delta.x)
        ..recentre();
      final pull = game.player.pull;
      final maxPull = game._maxPull;
      pull.setValues(
        (pull.x + delta.x).clamp(-maxPull, maxPull),
        (pull.y + delta.y).clamp(0, maxPull),
      );
      game._launchPower.value = math.min(pull.y / maxPull, 1);
    }
  }

  /// A quick move that goes mostly up or down is a swipe. [dy] is positive
  /// downwards.
  void _checkSwipe(int pointer, double dx, double dy) {
    final swipe = _swipes[pointer];
    if (swipe == null) return;
    if (game._clock - swipe.since > GameTuning.swipeTime) {
      _swipes.remove(pointer); // Too slow: only steering.
      return;
    }
    final moved = (since: swipe.since, dx: swipe.dx + dx, dy: swipe.dy + dy);
    _swipes[pointer] = moved;
    final far =
        moved.dy.abs() >= GameTuning.swipeDistance * game.perspective.height;
    final upright = moved.dy.abs() >= moved.dx.abs() * GameTuning.swipeUpright;
    if (!far || !upright) return;
    _swipes.remove(pointer); // One swipe per touch.
    if (moved.dy < 0) {
      game.player.hop();
    } else {
      game.player.dive();
    }
  }

  void end(DragEndEvent event) {
    _steering.release(event.pointerId);
    _swipes.remove(event.pointerId);
    if (game.phase == GamePhase.aiming) game._launch();
  }

  /// Flame turns a cancel into an end afterwards, so the pull goes first.
  void cancel() {
    if (game.phase == GamePhase.aiming) game._cancelPull();
  }
}
