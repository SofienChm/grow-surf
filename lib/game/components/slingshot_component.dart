import 'dart:ui';

import 'package:flame/components.dart';

import '../game_sprites.dart';
import '../game_tuning.dart';
import '../grow_surfers_game.dart';
import 'racer_component.dart';

/// Two posts at the start line with a band that holds a sled.
class SlingshotComponent extends Component
    with HasGameReference<GrowSurfersGame> {
  SlingshotComponent(this.racer);

  final RacerComponent racer;

  static const double _postLateral = GameTuning.startSpacing / 2;
  static const double _postDepth = 0.6;
  static const double _postHeight = 92;

  static final Paint _art = Paint()..filterQuality = FilterQuality.medium;
  static final Paint _band = Paint()
    ..color = const Color(0xFF7A2E2E)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void update(double dt) {
    // The band passes behind the sled, which is the side facing the viewer.
    priority = racer.priority + 1;
  }

  @override
  void render(Canvas canvas) {
    final start = game.startLateralOf(racer);
    if (start == null) return;
    final view = game.perspective;
    final depth =
        _postDepth + game.startDepthOf(racer) - game.player.travelled;
    if (depth < GameTuning.despawnDepth + 1) return;

    final unit = view.depthScale(depth) * view.pixelScale;
    final tops = <Offset>[];
    final height = _postHeight * unit;
    final width = height / game.sprites.aspect(Art.slingshotPost);
    for (final side in const [-1.0, 1.0]) {
      final base = view.project(start + side * _postLateral, depth);
      tops.add(base.translate(0, -height * 0.72));
      game.sprites[Art.slingshotPost].renderRect(
        canvas,
        Rect.fromLTWH(base.dx - width / 2, base.dy - height, width, height),
        overridePaint: _art,
      );
    }

    _band.strokeWidth = 7 * unit;
    final path = Path()..moveTo(tops.first.dx, tops.first.dy);
    if (game.isHeldInSlingshot) {
      final sled = racer;
      final halfWidth = 46 * sled.scale.x;
      final y = sled.position.y - 26 * sled.scale.y;
      path
        ..lineTo(sled.position.x - halfWidth, y)
        ..lineTo(sled.position.x + halfWidth, y);
    }
    path.lineTo(tops.last.dx, tops.last.dy);
    canvas.drawPath(path, _band);
  }
}
