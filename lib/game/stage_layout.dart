import 'components/obstacle_component.dart' show ObstacleKind;
import 'course.dart' show Biome;

/// What the space between the ramps of a section is made of.
enum CoursePiece { straight, bumps, curve, ice }

/// A ramp at a fixed place. The jump always ends [flight] metres later,
/// whatever the speed, where the way is kept clear.
class RampPlan {
  const RampPlan(
    this.at, {
    required this.flight,
    required this.drop,
    this.width = 170,
    this.isPink = false,
  });

  /// Metres from the start of the section.
  final double at;
  final double flight;

  /// Metres the ground falls behind the ramp.
  final double drop;

  /// In design units.
  final double width;
  final bool isPink;

  /// The ground goes on falling this far behind the landing place.
  static const double runOut = 30;
  double get length => flight + runOut;

  /// Too big for an obstacle to fly over and a ramp off to one side.
  bool get isBig => flight > 70;
}

/// A part of the way with its own look and dangers.
class StageSection {
  const StageSection({
    required this.biome,
    required this.length,
    required this.halfWidth,
    required this.grade,
    required this.pieces,
    required this.obstacles,
    this.rowSpacing = 22,
    this.ramps = const [],
    this.isWalled = false,
    this.lava = const [],
    this.rails = const [],
  });

  final Biome biome;
  final double length;

  /// In lateral units.
  final double halfWidth;

  /// Metres up per metre forward between the ramps. Negative is downhill.
  final double grade;
  final List<CoursePiece> pieces;
  final List<ObstacleKind> obstacles;

  /// Metres between two rows of pickups and obstacles.
  final double rowSpacing;
  final List<RampPlan> ramps;

  /// Between buildings or ice. Hitting the side hurts more.
  final bool isWalled;

  /// Lava across the way, from and to in metres from the start of the
  /// section. Lies under a ramp's flight; a sled on the ground there is hurt.
  final List<({double from, double to})> lava;

  /// Railways across the way, in metres from the start of the section.
  /// Only looks: the sled rides over them.
  final List<double> rails;
}

/// A designed stage: the sections always come in the same order. Only small
/// things inside them depend on the seed.
class StageLayout {
  const StageLayout(this.sections);

  final List<StageSection> sections;

  double get length => sections.fold(0, (sum, s) => sum + s.length);

  /// Metres from the start line to each ramp.
  List<double> get rampDistances {
    var from = 0.0;
    final result = <double>[];
    for (final section in sections) {
      result.addAll(section.ramps.map((ramp) => from + ramp.at));
      from += section.length;
    }
    return result;
  }

  /// Metres from the start line to each lava pool.
  List<({double from, double to})> get lavaDistances {
    var start = 0.0;
    final result = <({double from, double to})>[];
    for (final section in sections) {
      for (final pool in section.lava) {
        result.add((from: start + pool.from, to: start + pool.to));
      }
      start += section.length;
    }
    return result;
  }

  /// Metres from the start line to each railway.
  List<double> get railDistances {
    var start = 0.0;
    final result = <double>[];
    for (final section in sections) {
      result.addAll(section.rails.map((at) => start + at));
      start += section.length;
    }
    return result;
  }

  /// The section at [at] metres. The last one goes on behind the finish.
  StageSection sectionAt(double at) {
    var end = 0.0;
    for (final section in sections) {
      end += section.length;
      if (at < end) return section;
    }
    return sections.last;
  }

  /// Stage 3: from the edge of the city through the mountains to downtown.
  static const StageLayout snowCity = StageLayout([
    StageSection(
      biome: Biome.city,
      length: 450,
      halfWidth: 2.8,
      grade: -0.03,
      pieces: [CoursePiece.straight, CoursePiece.bumps, CoursePiece.curve],
      obstacles: [
        ObstacleKind.buriedCar,
        ObstacleKind.hydrant,
        ObstacleKind.snowdrift,
      ],
      rowSpacing: 24,
      ramps: [RampPlan(230, flight: 50, drop: 8)],
    ),
    StageSection(
      biome: Biome.field,
      length: 350,
      halfWidth: 3.6,
      grade: -0.06,
      pieces: [CoursePiece.bumps, CoursePiece.curve, CoursePiece.ice],
      obstacles: [
        ObstacleKind.boulder,
        ObstacleKind.roundTree,
        ObstacleKind.snowdrift,
        ObstacleKind.snowman,
      ],
      ramps: [RampPlan(150, flight: 55, drop: 10)],
    ),
    StageSection(
      biome: Biome.canyon,
      length: 150,
      halfWidth: 2.25,
      grade: -0.05,
      pieces: [CoursePiece.straight],
      obstacles: [ObstacleKind.boulder, ObstacleKind.snowdrift],
      ramps: [RampPlan(46, flight: 74, drop: 22)],
      isWalled: true,
    ),
    StageSection(
      biome: Biome.town,
      length: 250,
      halfWidth: 2.6,
      grade: -0.03,
      pieces: [CoursePiece.straight, CoursePiece.bumps],
      obstacles: [
        ObstacleKind.buriedCar,
        ObstacleKind.hydrant,
        ObstacleKind.snowman,
      ],
      ramps: [
        RampPlan(66, flight: 48, drop: 6, isPink: true),
        RampPlan(160, flight: 52, drop: 7, isPink: true),
      ],
    ),
    StageSection(
      biome: Biome.ledge,
      length: 300,
      halfWidth: 2.4,
      grade: -0.03,
      pieces: [CoursePiece.straight, CoursePiece.ice],
      obstacles: [ObstacleKind.buriedCar, ObstacleKind.snowdrift],
      ramps: [RampPlan(46, flight: 105, drop: 34, width: 240)],
    ),
    StageSection(
      biome: Biome.cliff,
      length: 250,
      halfWidth: 3.4,
      grade: -0.04,
      pieces: [],
      obstacles: [],
      ramps: [RampPlan(0, flight: 205, drop: 122, width: 360)],
    ),
    StageSection(
      biome: Biome.downtown,
      length: 550,
      halfWidth: 2.4,
      grade: -0.04,
      pieces: [CoursePiece.straight, CoursePiece.bumps, CoursePiece.curve],
      obstacles: [
        ObstacleKind.buriedCar,
        ObstacleKind.bus,
        ObstacleKind.truck,
        ObstacleKind.hydrant,
      ],
      rowSpacing: 24,
      ramps: [
        RampPlan(120, flight: 52, drop: 8),
        RampPlan(250, flight: 52, drop: 8),
        RampPlan(380, flight: 52, drop: 8),
      ],
      isWalled: true,
    ),
  ]);

  /// Stage 4, races with friends only: a valley between volcanoes. Our own
  /// order (see STAGE4_VOLCANO_VALLEY.md): an ash field, a jump over a lava
  /// river, birch woods with basalt, a gully where a giant snowball rolls,
  /// a climb to the crater rim and a big air, the lantern canyon with boost
  /// pads, and the hot springs at the finish.
  static const StageLayout volcanoValley = StageLayout([
    StageSection(
      biome: Biome.ashField,
      length: 230,
      halfWidth: 3.3,
      grade: -0.03,
      pieces: [CoursePiece.straight, CoursePiece.bumps],
      obstacles: [ObstacleKind.snowdrift, ObstacleKind.mossRock],
      rowSpacing: 26,
      ramps: [RampPlan(170, flight: 50, drop: 8)],
    ),
    StageSection(
      biome: Biome.lavaRiver,
      length: 170,
      halfWidth: 3.0,
      grade: -0.04,
      pieces: [CoursePiece.straight],
      obstacles: [ObstacleKind.basalt],
      ramps: [RampPlan(40, flight: 78, drop: 14, width: 360)],
      lava: [(from: 56, to: 100)],
    ),
    StageSection(
      biome: Biome.basaltWoods,
      length: 360,
      halfWidth: 2.8,
      grade: -0.06,
      pieces: [CoursePiece.bumps, CoursePiece.curve, CoursePiece.ice],
      obstacles: [
        ObstacleKind.basalt,
        ObstacleKind.mossRock,
        ObstacleKind.snowdrift,
      ],
      ramps: [RampPlan(220, flight: 55, drop: 10)],
    ),
    StageSection(
      biome: Biome.snowballGully,
      length: 320,
      halfWidth: 2.4,
      grade: -0.07,
      pieces: [CoursePiece.straight, CoursePiece.curve],
      obstacles: [ObstacleKind.snowdrift, ObstacleKind.basalt],
      rowSpacing: 30,
      isWalled: true,
    ),
    StageSection(
      biome: Biome.craterRim,
      length: 250,
      halfWidth: 3.0,
      grade: 0.05, // Uphill to the rim.
      pieces: [CoursePiece.straight],
      obstacles: [ObstacleKind.mossRock, ObstacleKind.snowdrift],
      ramps: [RampPlan(150, flight: 115, drop: 40, width: 300)],
    ),
    StageSection(
      biome: Biome.lanternCanyon,
      length: 390,
      halfWidth: 2.4,
      grade: -0.06,
      pieces: [CoursePiece.straight, CoursePiece.curve, CoursePiece.bumps],
      obstacles: [
        ObstacleKind.lavaColumn,
        ObstacleKind.basalt,
        ObstacleKind.snowdrift,
      ],
      rowSpacing: 24,
      ramps: [
        RampPlan(130, flight: 52, drop: 8),
        RampPlan(280, flight: 52, drop: 8, isPink: true),
      ],
      isWalled: true,
    ),
    StageSection(
      biome: Biome.hotSprings,
      length: 280,
      halfWidth: 3.2,
      grade: -0.04,
      pieces: [CoursePiece.straight, CoursePiece.curve],
      obstacles: [ObstacleKind.mossRock, ObstacleKind.snowdrift],
    ),
  ]);

  /// Stage 5, races with friends only: the shape of our level 8 (see
  /// STAGE5_FROST_JUNCTION.md). A city street, a first drop, a plateau of
  /// pines, a second drop between ice, a street of apartment blocks, a wide
  /// highway, a campsite on the
  /// cliff top, the big cliff, and the valley with a railway crossing.
  static const StageLayout frostJunction = StageLayout([
    StageSection(
      biome: Biome.junctionStreet,
      length: 380,
      halfWidth: 2.8,
      grade: -0.02,
      pieces: [CoursePiece.straight, CoursePiece.bumps, CoursePiece.curve],
      obstacles: [
        ObstacleKind.buriedCar,
        ObstacleKind.hydrant,
        ObstacleKind.snowdrift,
      ],
      rowSpacing: 24,
      ramps: [RampPlan(250, flight: 50, drop: 6)],
    ),
    StageSection(
      biome: Biome.firstDrop,
      length: 180,
      halfWidth: 3.4,
      grade: -0.07,
      pieces: [CoursePiece.bumps],
      obstacles: [ObstacleKind.boulder, ObstacleKind.snowdrift],
      ramps: [RampPlan(30, flight: 88, drop: 30, width: 300)],
    ),
    StageSection(
      biome: Biome.pinePlateau,
      length: 340,
      halfWidth: 3.2,
      grade: -0.03,
      pieces: [CoursePiece.bumps, CoursePiece.curve, CoursePiece.ice],
      obstacles: [
        ObstacleKind.boulder,
        ObstacleKind.roundTree,
        ObstacleKind.snowdrift,
        ObstacleKind.snowman,
      ],
      ramps: [RampPlan(170, flight: 55, drop: 10)],
    ),
    StageSection(
      biome: Biome.iceSteps,
      length: 160,
      halfWidth: 2.4,
      grade: -0.06,
      pieces: [CoursePiece.straight],
      obstacles: [ObstacleKind.boulder, ObstacleKind.snowdrift],
      ramps: [RampPlan(30, flight: 92, drop: 34, width: 260)],
      isWalled: true,
    ),
    StageSection(
      biome: Biome.apartmentStreet,
      length: 260,
      halfWidth: 2.8,
      grade: -0.02,
      pieces: [CoursePiece.straight, CoursePiece.bumps],
      obstacles: [
        ObstacleKind.van,
        ObstacleKind.sedan,
        ObstacleKind.suv,
        ObstacleKind.hydrant,
      ],
      rowSpacing: 24,
      ramps: [RampPlan(130, flight: 52, drop: 7)],
    ),
    StageSection(
      biome: Biome.highway,
      length: 190,
      halfWidth: 3.4,
      grade: -0.02,
      pieces: [CoursePiece.straight, CoursePiece.bumps],
      obstacles: [
        ObstacleKind.bus,
        ObstacleKind.truck,
        ObstacleKind.buriedCar,
        ObstacleKind.snowdrift,
      ],
      rowSpacing: 26,
      ramps: [RampPlan(70, flight: 52, drop: 7, isPink: true)],
    ),
    StageSection(
      biome: Biome.campsite,
      length: 130,
      halfWidth: 3.0,
      grade: -0.03,
      pieces: [CoursePiece.straight],
      obstacles: [ObstacleKind.snowdrift, ObstacleKind.snowman],
    ),
    StageSection(
      biome: Biome.bigCliff,
      length: 250,
      halfWidth: 3.4,
      grade: -0.04,
      pieces: [],
      obstacles: [],
      ramps: [RampPlan(0, flight: 200, drop: 118, width: 360)],
    ),
    StageSection(
      biome: Biome.railValley,
      length: 510,
      halfWidth: 3.0,
      grade: -0.02,
      pieces: [CoursePiece.straight, CoursePiece.bumps, CoursePiece.curve],
      obstacles: [
        ObstacleKind.boulder,
        ObstacleKind.roundTree,
        ObstacleKind.hydrant,
        ObstacleKind.snowman,
      ],
      ramps: [RampPlan(110, flight: 52, drop: 7)],
      rails: [300],
    ),
  ]);

  /// Stage 6, races with friends only: the general shape of our level 9
  /// (see STAGE6_SHRINE_CANYON.md). An ice canyon full of crates, a field of
  /// gravestones, two steps down into an ice cave, golden woods, a long
  /// descent with a big jump, and the way up to a mountain temple.
  static const StageLayout shrineCanyon = StageLayout([
    StageSection(
      biome: Biome.crateCanyon,
      length: 360,
      halfWidth: 2.6,
      grade: -0.03,
      pieces: [CoursePiece.straight, CoursePiece.curve, CoursePiece.bumps],
      obstacles: [ObstacleKind.crateStack, ObstacleKind.snowdrift],
      rowSpacing: 24,
      ramps: [RampPlan(240, flight: 50, drop: 6)],
      isWalled: true,
    ),
    StageSection(
      biome: Biome.graveField,
      length: 340,
      halfWidth: 3.2,
      grade: -0.02,
      pieces: [
        CoursePiece.straight,
        CoursePiece.bumps,
        CoursePiece.curve,
        CoursePiece.ice,
      ],
      obstacles: [
        ObstacleKind.gravestone,
        ObstacleKind.snowdrift,
        ObstacleKind.snowman,
      ],
      ramps: [RampPlan(180, flight: 55, drop: 10)],
    ),
    StageSection(
      biome: Biome.caveDrop,
      length: 300,
      halfWidth: 3.0,
      grade: -0.06,
      pieces: [CoursePiece.bumps],
      obstacles: [ObstacleKind.stalagmite, ObstacleKind.snowdrift],
      ramps: [
        RampPlan(30, flight: 84, drop: 26, width: 300),
        RampPlan(170, flight: 76, drop: 22, width: 280),
      ],
    ),
    StageSection(
      biome: Biome.iceCave,
      length: 400,
      halfWidth: 2.4,
      grade: -0.05,
      pieces: [CoursePiece.straight, CoursePiece.curve],
      obstacles: [ObstacleKind.stalagmite, ObstacleKind.snowdrift],
      rowSpacing: 26,
      isWalled: true,
    ),
    StageSection(
      biome: Biome.goldenWoods,
      length: 400,
      halfWidth: 3.2,
      grade: -0.04,
      pieces: [CoursePiece.bumps, CoursePiece.curve, CoursePiece.ice],
      obstacles: [
        ObstacleKind.goldenTree,
        ObstacleKind.gravestone,
        ObstacleKind.snowdrift,
      ],
      ramps: [RampPlan(200, flight: 55, drop: 10)],
    ),
    StageSection(
      biome: Biome.longDescent,
      length: 260,
      halfWidth: 3.2,
      grade: -0.07,
      pieces: [CoursePiece.straight, CoursePiece.bumps],
      obstacles: [ObstacleKind.stalagmite, ObstacleKind.snowdrift],
      ramps: [RampPlan(60, flight: 110, drop: 40, width: 320)],
    ),
    StageSection(
      biome: Biome.templeApproach,
      length: 340,
      halfWidth: 2.6,
      grade: -0.02,
      pieces: [CoursePiece.straight, CoursePiece.curve],
      obstacles: [
        ObstacleKind.brazier,
        ObstacleKind.crateStack,
        ObstacleKind.snowdrift,
      ],
      rowSpacing: 26,
      ramps: [RampPlan(90, flight: 52, drop: 7, isPink: true)],
    ),
  ]);
}
