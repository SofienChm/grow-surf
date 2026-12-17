import 'dart:ui';

import 'package:flame/components.dart';

import '../game_tuning.dart';
import '../grow_surfers_game.dart';
import '../perspective.dart';

/// Base for everything that stands still on the track and is passed by.
abstract class TrackEntity extends PositionComponent
    with HasGameReference<GrowSurfersGame>, PerspectivePlacement {
  TrackEntity({
    required this.art,
    required double width,
    required this.trackDistance,
    required this.lateral,
    this.hasShadow = true,
  }) : super(size: Vector2(width, 0), anchor: Anchor.bottomCenter);

  /// Path of the sprite. Its proportions decide the height. Null if the thing
  /// is drawn in code.
  final String? art;

  /// Metres from the start line.
  final double trackDistance;
  final double lateral;
  final bool hasShadow;

  static final Paint _shadow = Paint()..color = const Color(0x38203060);
  static final Paint _artPaint = Paint()..filterQuality = FilterQuality.medium;

  double get depth => trackDistance - game.player.travelled;

  /// Metres before and behind [trackDistance] where it can be touched.
  double get reach => 0.8;

  /// A racer higher than this passes over it.
  double get clearance => GameTuning.groundClearance;

  Rect get shadowRect => Rect.fromCenter(
    center: Offset(size.x / 2, size.y - 2),
    width: size.x * 1.08,
    height: 16,
  );

  /// Half the width that can be touched, in lateral units.
  double get halfWidth => size.x * 0.42 / GameTuning.designPerLateral;

  /// Whether a racer moving from [from] to [to] metres touches this.
  bool touches({
    required double from,
    required double to,
    required double atLateral,
    required double racerHalfWidth,
  }) =>
      to >= trackDistance - reach &&
      from <= trackDistance + reach &&
      (atLateral - lateral).abs() < halfWidth + racerHalfWidth;

  @override
  void onLoad() {
    final art = this.art;
    if (art != null) size.y = size.x * game.sprites.aspect(art);
    _place();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _place();
    if (depth < GameTuning.despawnDepth) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    if (depth > game.perspective.theme.sceneryDepth) return; // In the haze.
    canvas.save();
    if (clipBehindHill(canvas, size.y)) {
      if (hasShadow) {
        canvas.drawOval(shadowRect, _shadow);
      }
      renderArt(canvas);
    }
    canvas.restore();
  }

  void renderArt(Canvas canvas) =>
      game.sprites[art!].render(canvas, size: size, overridePaint: _artPaint);

  void _place() =>
      placeOnTrack(game.perspective, lateral: lateral, depth: depth);
}
