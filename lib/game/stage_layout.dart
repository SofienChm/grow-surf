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
}
