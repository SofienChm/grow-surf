import 'dart:ui';

import '../game_tuning.dart';
import 'track_entity.dart';

/// Stage 4: a flat plate on the snow with three arrows that light up one
/// after the other. Driving over it gives a ramp's boost, without a jump.
class BoostPadComponent extends TrackEntity {
  BoostPadComponent({required super.trackDistance, required super.lateral})
    : super(art: null, width: 210, hasShadow: false) {
    size.y = 40;
  }

  static final Paint _plate = Paint()..color = const Color(0xFF2E2A36);
  static final Paint _rim = Paint()..color = const Color(0xFFFF8A1F);
  static final Paint _dark = Paint()..color = const Color(0xFF6A3A1A);
  static final Paint _lit = Paint()..color = const Color(0xFFFFD34D);
  final Path _path = Path();
  double _time = 0;

  /// Each pad boosts only once.
  bool wasUsed = false;

  /// Lies on the snow: only a sled on the ground uses it.
  @override
  double get clearance => 12;

  @override
  double get reach => GameTuning.padLength / 2;

  /// Easier to catch than its width suggests.
  @override
  double get halfWidth => super.halfWidth * 1.2;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  /// A point of the plate: [side] -1..1, [along] 0 near and 1 far. Converted
  /// from the screen back into this component's own units.
  Offset _at(double side, double along) {
    final half = size.x / 2 / GameTuning.designPerLateral;
    final point = game.perspective.projectFlat(
      lateral + side * half,
      depth + (along - 0.5) * GameTuning.padLength,
    );
    return Offset(
      (point.dx - position.x) / scale.x + size.x / 2,
      (point.dy - position.y) / scale.y + size.y,
    );
  }

  void _shape(Canvas canvas, List<Offset> corners, Paint paint) {
    _path
      ..reset()
      ..addPolygon(corners, true);
    canvas.drawPath(_path, paint);
  }

  @override
  void renderArt(Canvas canvas) {
    _shape(canvas, [
      _at(-1.08, -0.04),
      _at(-1.08, 1.04),
      _at(1.08, 1.04),
      _at(1.08, -0.04),
    ], _rim);
    _shape(canvas, [_at(-1, 0), _at(-1, 1), _at(1, 1), _at(1, 0)], _plate);
    // The lit arrow runs from near to far, about seven times a second.
    final lit = (_time * 7).floor() % 3;
    for (var i = 0; i < 3; i++) {
      final from = 0.1 + i * 0.28;
      _shape(canvas, [
        _at(-0.7, from),
        _at(0, from + 0.18),
        _at(0.7, from),
        _at(0.7, from + 0.11),
        _at(0, from + 0.29),
        _at(-0.7, from + 0.11),
      ], i == lit ? _lit : _dark);
    }
  }
}
