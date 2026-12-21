import 'dart:math' as math;

import 'game_tuning.dart';

/// Stage 4: where the giant snowball is. It rolls out of a side gully into
/// the snowball gully, slower than the sleds, weaves from side to side and
/// smashes on a wall at the end of the gully.
///
/// Everything here comes from the race clock (seconds since GO, the same on
/// every phone) and [phase] (one draw from the track's seed), never from a
/// racer, so every phone in a room sees the same snowball.
class SnowballPath {
  const SnowballPath(this.phase);

  /// 0..2 pi. Decides the side it comes from and its weave.
  final double phase;

  static const double from = GameTuning.snowballFrom;
  static const double smashAt = GameTuning.snowballSmashAt;
  static const double startSeconds = GameTuning.snowballStartSeconds;
  static double get _speed =>
      GameTuning.snowballKmh * GameTuning.worldSpeedPerKmh;

  /// Seconds after GO when it hits the wall.
  static double get smashSeconds => startSeconds + (smashAt - from) / _speed;

  /// +1: comes from the right and smashes on the right wall.
  int get side => phase < math.pi ? 1 : -1;

  bool isRolling(double seconds) =>
      seconds >= startSeconds && seconds < smashSeconds;

  bool isSmashed(double seconds) => seconds >= smashSeconds;

  /// Metres from the start line.
  double travelled(double seconds) =>
      from +
      _speed * (seconds - startSeconds).clamp(0.0, smashSeconds - startSeconds);

  /// Lateral units from the middle of the way, [halfWidth] wide there.
  double lateral(double seconds, double halfWidth) {
    final along = travelled(seconds) - from;
    final room = math.max(0.0, halfWidth - GameTuning.snowballRoom);
    final weave =
        math.min(GameTuning.snowballWeave, room) *
        math.sin(phase + along / GameTuning.snowballWeaveMetres * 2 * math.pi);
    final enter = _smooth((seconds - startSeconds) / 1.5);
    final out = _smooth(1 - (smashAt - from - along) / 30);
    var x = side * (halfWidth + 2.5) * (1 - enter) + weave * enter;
    x += (side * (halfWidth + 0.5) - x) * out;
    return x;
  }

  static double _smooth(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }
}
