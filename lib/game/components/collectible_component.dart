import 'dart:math' as math;
import 'dart:ui';

import '../game_sprites.dart';
import '../game_tuning.dart';
import 'track_entity.dart';

enum CollectibleKind {
  /// Gives a short speed boost.
  crystal(Art.crystal, width: 50),

  /// Worth the most money after the run.
  coin(Art.coin, width: 48);

  const CollectibleKind(this.art, {required this.width});
  final String art;
  final double width;
}

class CollectibleComponent extends TrackEntity {
  CollectibleComponent({
    required this.kind,
    required super.trackDistance,
    required super.lateral,
  }) : super(art: kind.art, width: kind.width);

  final CollectibleKind kind;
  double _time = 0;

  /// Each pickup counts only once.
  bool wasTaken = false;

  /// Easier to catch than its picture suggests.
  @override
  double get halfWidth => super.halfWidth * 1.5;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    if (depth < GameTuning.spawnDepth) super.render(canvas);
  }

  /// Floats above its shadow.
  @override
  void renderArt(Canvas canvas) {
    canvas.translate(0, -12 + math.sin(_time * 5) * 4);
    super.renderArt(canvas);
  }
}
