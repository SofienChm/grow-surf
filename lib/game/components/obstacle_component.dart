import 'dart:ui';

import 'package:flame/extensions.dart';

import '../game_sprites.dart';
import '../game_tuning.dart';
import 'track_entity.dart';

enum ObstacleKind {
  rock(Art.rock, width: 96, severity: 1),
  log(Art.log, width: 150, severity: 1),
  stump(Art.stump, width: 84, severity: 0.85),
  hydrant(Art.hydrant, width: 66, severity: 0.9),

  /// Breaks apart when hit, so it costs less speed.
  snowman(Art.snowman, width: 88, severity: 0.6, breaks: true),

  /// Soft snow that only slows the sled a little.
  snowdrift(Art.snowdrift, width: 128, severity: 0.35),

  // Stage 2.
  car(Art.car, width: 290, severity: 1, isBig: true),
  truck(Art.truck, width: 340, severity: 1, isBig: true),

  /// Stands at the kerb and sticks out into the street.
  cottage(Art.cottage, width: 480, severity: 1, isBig: true),

  // Stage 3.
  buriedCar(Art.buriedCar, width: 270, severity: 1, isBig: true),
  bus(Art.bus, width: 360, severity: 1, isBig: true),
  boulder(Art.snowRock, width: 150, severity: 1),
  roundTree(Art.roundTree, width: 330, severity: 1, isBig: true, trunk: 0.35),

  // Stage 4.
  basalt(Art.basalt, width: 140, severity: 1),
  lavaColumn(Art.lavaColumn, width: 120, severity: 1),
  mossRock(Art.mossRock, width: 130, severity: 0.9),

  // Stage 5.
  van(Art.van, width: 300, severity: 1, isBig: true),
  sedan(Art.sedan, width: 290, severity: 1, isBig: true),
  suv(Art.suv, width: 300, severity: 1, isBig: true),

  // Stage 6.
  crateStack(Art.crateStack, width: 150, severity: 1),
  gravestone(Art.gravestone, width: 125, severity: 0.9),
  stalagmite(Art.stalagmite, width: 130, severity: 1),
  brazier(Art.brazier, width: 125, severity: 0.9),
  spiritStatue(Art.spiritStatue, width: 150, severity: 1),
  well(Art.well, width: 190, severity: 1),
  barrier(Art.woodSign, width: 110, severity: 0.9),

  /// Soft snow, like a snowdrift.
  snowPile(Art.snowPile, width: 210, severity: 0.35),
  goldenTree(Art.goldenTree, width: 330, severity: 1, isBig: true, trunk: 0.3);

  const ObstacleKind(
    this.art, {
    required this.width,
    required this.severity,
    this.breaks = false,
    this.isBig = false,
    this.trunk = 1,
  });

  /// What lies on the slope of stage 1.
  static const List<ObstacleKind> onSlope = [
    rock,
    log,
    stump,
    hydrant,
    snowman,
    snowdrift,
  ];

  /// The small things between the cars of stage 2.
  static const List<ObstacleKind> smallOnStreet = [hydrant, snowman, snowdrift];

  final String art;
  final double width;

  /// Share of the full stumble (slowdown and recovery time) a hit causes.
  final double severity;
  final bool breaks;

  /// Too high for the player's own jump, and pushes the sled aside.
  final bool isBig;

  /// Share of the width that is near the ground. The crown of a tree is wide,
  /// but only its trunk is in the way.
  final double trunk;

  /// Half the width that can be touched, in lateral units.
  double get halfWidth => width * trunk * 0.42 / GameTuning.designPerLateral;
}

class ObstacleComponent extends TrackEntity {
  ObstacleComponent({
    required this.kind,
    required super.trackDistance,
    required super.lateral,
    this.mirrored = false,
    this.variant = 0,
  }) : super(art: kind.art, width: kind.width);

  final ObstacleKind kind;
  final bool mirrored;

  /// Chooses one of the colours, if there are several.
  final int variant;

  /// Each obstacle hurts only once.
  bool wasHit = false;

  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  @override
  double get halfWidth => kind.halfWidth;

  @override
  double get reach => kind.isBig ? 1.3 : super.reach;

  @override
  double get clearance =>
      kind.isBig ? GameTuning.bigClearance : super.clearance;

  /// Big things would fill the screen once they are behind the player.
  double get _opacity =>
      kind.isBig ? (1 + depth / GameTuning.bigFadeDepth).clamp(0.0, 1.0) : 1.0;

  /// Big things are seen from a corner, so they cover more ground.
  @override
  Rect get shadowRect => kind.isBig
      ? Rect.fromCenter(
          center: Offset(size.x * 0.52, size.y - size.x * 0.12),
          width: size.x,
          height: size.x * 0.26,
        )
      : super.shadowRect;

  @override
  void render(Canvas canvas) {
    if (_opacity > 0) super.render(canvas);
  }

  @override
  void renderArt(Canvas canvas) {
    if (mirrored) {
      canvas.translate(size.x, 0);
      canvas.scale(-1, 1);
    }
    final sprite = game.sprites.variant(kind.art, variant);
    final theme = game.perspective.theme;
    if (theme.fogCoversThings) {
      game.fogPainter.draw(
        canvas,
        sprite,
        size.toRect(),
        fog: theme.fog,
        fogAmount: theme.fogAt(depth),
        opacity: _opacity,
      );
      return;
    }
    _paint.color = Color.fromRGBO(255, 255, 255, _opacity);
    sprite.render(canvas, size: size, overridePaint: _paint);
  }
}
