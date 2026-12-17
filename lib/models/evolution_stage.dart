import 'dart:ui';

/// One age stage of the player's creature, unlocked by the GROW upgrade.
class EvolutionStage {
  const EvolutionStage({
    required this.index,
    required this.name,
    required this.growLevelRequired,
    required this.scale,
    required this.spritePath,
    required this.scarf,
    this.hasPoses = false,
  });

  final int index;
  final String name;

  /// GROW upgrade level at which this stage starts.
  final int growLevelRequired;

  /// Multiplies the size of the creature and its sled.
  final double scale;

  /// Relative to `assets/images/`.
  final String spritePath;

  /// The loose end of the scarf in the picture, so that it can flutter.
  /// Fractions of the canvas.
  final ({Offset knot, Offset tip}) scarf;

  /// Drawn from a sheet with ten poses instead of one picture.
  final bool hasPoses;

  EvolutionStage? get next => index == all.length - 1 ? null : all[index + 1];

  static EvolutionStage forGrowLevel(int level) =>
      all.lastWhere((stage) => level >= stage.growLevelRequired);

  /// Size at [level]. Every level adds a little on the way to the next stage.
  static double scaleForGrowLevel(int level) {
    final stage = forGrowLevel(level);
    final next = stage.next;
    if (next == null) return stage.scale;
    final progress =
        (level - stage.growLevelRequired) /
        (next.growLevelRequired - stage.growLevelRequired);
    return stage.scale + (next.scale - stage.scale) * progress;
  }

  static const List<EvolutionStage> all = [
    EvolutionStage(
      index: 0,
      name: 'Baby',
      growLevelRequired: 1,
      scale: 0.82,
      spritePath: 'player/baby_sheet.png',
      hasPoses: true,
      scarf: (knot: Offset(0.43, 0.70), tip: Offset(0.42, 0.84)),
    ),
    EvolutionStage(
      index: 1,
      name: 'Kid',
      growLevelRequired: 4,
      scale: 0.91,
      spritePath: 'player/kid.png',
      scarf: (knot: Offset(0.40, 0.59), tip: Offset(0.275, 0.70)),
    ),
    EvolutionStage(
      index: 2,
      name: 'Teen',
      growLevelRequired: 8,
      scale: 1.0,
      spritePath: 'player/teen.png',
      scarf: (knot: Offset(0.62, 0.51), tip: Offset(0.74, 0.59)),
    ),
    EvolutionStage(
      index: 3,
      name: 'Adult',
      growLevelRequired: 13,
      scale: 1.12,
      spritePath: 'player/adult.png',
      scarf: (knot: Offset(0.575, 0.51), tip: Offset(0.725, 0.50)),
    ),
  ];
}
