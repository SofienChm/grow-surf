import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../game_tuning.dart';
import '../grow_surfers_game.dart';

/// The floating stick: a ring where the finger touched down and a knob where
/// it is, fading in and out. Drawn on the screen, not in the world, so the
/// camera's roll and shake do not move it. Only while racing.
class StickComponent extends Component with HasGameReference<GrowSurfersGame> {
  double _shown = 0;
  Offset _origin = Offset.zero;
  double _knob = 0;

  final Paint _ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;
  final Paint _fill = Paint();
  final Paint _knobPaint = Paint();

  @override
  void update(double dt) {
    final stick = game.stick;
    final on = stick.isActive && game.isRunning;
    final step = dt / GameTuning.stickFade;
    _shown = (on ? _shown + step : _shown - step).clamp(0.0, 1.0);
    if (on) {
      _origin = Offset(stick.originX, stick.originY);
      _knob = stick.value(game.stickRange);
    }
  }

  @override
  void render(Canvas canvas) {
    if (_shown <= 0) return;
    final range = game.stickRange;
    final alpha = 0.35 * _shown;
    final white = const Color(0xFFFFFFFF);
    _ring.color = white.withValues(alpha: alpha);
    _fill.color = white.withValues(alpha: alpha * 0.25);
    _knobPaint.color = white.withValues(alpha: math.min(1, alpha * 1.6));
    canvas
      ..drawCircle(_origin, range, _fill)
      ..drawCircle(_origin, range, _ring)
      ..drawCircle(
        _origin.translate(_knob * range, 0),
        range * 0.42,
        _knobPaint,
      );
  }
}
