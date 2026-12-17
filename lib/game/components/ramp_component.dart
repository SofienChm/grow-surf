import 'dart:ui';

import '../game_tuning.dart';
import '../stage_layout.dart';
import 'track_entity.dart';

/// A striped kicker, drawn in code: a slanted deck that rises away from the
/// viewer.
class RampComponent extends TrackEntity {
  RampComponent({
    required super.trackDistance,
    required super.lateral,
    this.plan,
  }) : super(art: null, width: plan?.width ?? 170, hasShadow: false) {
    size.y = 110;
  }

  /// Where the jump ends, in stages with a layout.
  final RampPlan? plan;
  bool get _isPink => plan?.isPink ?? false;

  static const double _length = 3.4;
  static const double _lip = 66;
  static const int _stripes = 3;

  static final Paint _deck = Paint()..color = const Color(0xFFFFB629);
  static final Paint _stripe = Paint()..color = const Color(0xFF5A3A22);
  static final Paint _wall = Paint()..color = const Color(0xFFC9761A);
  static final Paint _pinkDeck = Paint()..color = const Color(0xFFFF4FA8);
  static final Paint _pinkStripe = Paint()..color = const Color(0xFFD42C86);
  static final Paint _pinkWall = Paint()..color = const Color(0xFFB8226F);
  static final Paint _shade = Paint()..color = const Color(0x40304A80);
  static final Paint _outline = Paint()
    ..color = const Color(0xFF2A2450)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5
    ..strokeJoin = StrokeJoin.round;
  final Path _path = Path();

  @override
  double get clearance => plan == null ? super.clearance : _lip * 2;

  /// Each ramp launches and boosts only once.
  bool wasUsed = false;

  /// A point of the ramp. [side] is -1..1, [along] 0 at the foot and 1 at the
  /// lip. Converted from the screen back into this component's own units.
  Offset _at(double side, double along, {double? height}) {
    final half = size.x / 2 / GameTuning.designPerLateral;
    final point = game.perspective.project(
      lateral + side * half * (1 - along * 0.1),
      depth + along * _length,
      height: height ?? _lip * along,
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
      _at(-1.1, 0, height: 0),
      _at(-1.1, 1.1, height: 0),
      _at(1.35, 1.1, height: 0),
      _at(1.2, 0, height: 0),
    ], _shade);
    for (final side in const [-1.0, 1.0]) {
      _shape(canvas, [
        _at(side, 0),
        _at(side, 1),
        _at(side, 1, height: 0),
      ], _isPink ? _pinkWall : _wall);
    }
    final deck = [_at(-1, 0), _at(-1, 1), _at(1, 1), _at(1, 0)];
    _shape(canvas, deck, _isPink ? _pinkDeck : _deck);
    // Arrows that point up the ramp.
    for (var i = 0; i < _stripes; i++) {
      final from = 0.1 + i * 0.28;
      _shape(canvas, [
        _at(-0.72, from),
        _at(0, from + 0.16),
        _at(0.72, from),
        _at(0.72, from + 0.12),
        _at(0, from + 0.28),
        _at(-0.72, from + 0.12),
      ], _isPink ? _pinkStripe : _stripe);
    }
    _shape(canvas, deck, _outline);
  }
}
