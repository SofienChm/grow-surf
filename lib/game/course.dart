import 'dart:math' as math;

import '../models/race_stage.dart';
import 'game_tuning.dart';
import 'shrine_level.dart';
import 'stage_layout.dart';
import 'stage_theme.dart';

/// What the surroundings look like. Changes every few hundred metres.
enum Biome {
  forest,
  coast,
  ice,
  street,

  // Stage 3, in this order.
  city,
  field,
  canyon,
  town,
  ledge,
  cliff,
  downtown,

  // Stage 4, in this order.
  ashField,
  lavaRiver,
  basaltWoods,
  snowballGully,
  craterRim,
  lanternCanyon,
  hotSprings,

  // Stage 5, in this order.
  junctionStreet,
  firstDrop,
  pinePlateau,
  iceSteps,
  apartmentStreet,
  highway,
  campsite,
  bigCliff,
  railValley,

  // Stage 6, in this order.
  goldenStart,
  rockCave,
  crateCanyon,
  graveSteps,
  village,
  iceCave,
  goldenDescent,
  templeApproach,
}

/// One short slice of the slope, described at its near edge.
class TrackSegment {
  const TrackSegment({
    required this.curve,
    required this.heading,
    required this.centre,
    required this.height,
    required this.slope,
    required this.halfWidth,
    required this.iceCentre,
    required this.iceHalfWidth,
  });

  /// Change of heading per metre. Positive turns right.
  final double curve;

  /// Sideways lateral units per metre forward.
  final double heading;

  /// Sideways position of the middle of the slope.
  final double centre;

  /// Metres above the average slope; in stage 3 above the start.
  final double height;

  /// Metres up per metre forward. Negative is downhill.
  final double slope;
  final double halfWidth;

  /// Ice from the middle of the patch outwards. No ice if the width is 0.
  final double iceCentre;
  final double iceHalfWidth;
}

class RampSpot {
  const RampSpot(this.distance, this.lateral, {this.plan});
  final double distance;
  final double lateral;

  /// Only in stages with a layout: where the jump ends, and the looks.
  final RampPlan? plan;
}

/// The way down: an endless list of segments made from random pieces, or from
/// a [StageLayout]. The same seed always gives the same course.
class Course {
  Course([int seed = 0, RaceStage stage = RaceStage.slope]) {
    generate(seed, stage: stage);
  }

  static const double _step = GameTuning.segmentLength;

  final List<TrackSegment> _segments = [];
  final List<RampSpot> _ramps = [];
  math.Random _random = math.Random(0);
  double _heading = 0;
  double _centre = 0;
  double _halfWidth = GameTuning.slopeHalfWidth;
  int _lastPiece = -1;
  RaceStage _stage = RaceStage.slope;

  /// Street only: straight pieces left before the next turn.
  int _untilTurn = 0;
  bool _finishBuilt = false;

  /// Height and steepness that the next piece starts with. They stay 0 without
  /// a layout, because there each piece ends as high as it began.
  double _base = 0;
  double _grade = 0;

  RaceStage get stage => _stage;
  double get raceLength => _stage.raceLength;
  StageTheme get theme => _theme;
  StageTheme _theme = StageTheme.of(RaceStage.slope);

  /// Null if the stage is made of random pieces.
  StageLayout? get layout => switch (_stage) {
    RaceStage.city => StageLayout.snowCity,
    RaceStage.volcano => StageLayout.volcanoValley,
    RaceStage.junction => StageLayout.frostJunction,
    RaceStage.shrine => StageLayout.shrineCanyon,
    _ => null,
  };
  bool get isStreet => _stage == RaceStage.street;

  double get _end => _segments.length * _step;

  /// Lays out a new slope.
  void generate(int seed, {RaceStage stage = RaceStage.slope}) {
    _stage = stage;
    _theme = StageTheme.of(stage);
    _random = math.Random(seed);
    _segments.clear();
    _ramps.clear();
    _heading = 0;
    _centre = 0;
    _halfWidth = GameTuning.slopeHalfWidth;
    _lastPiece = -1;
    _finishBuilt = false;
    _base = 0;
    _grade = 0;
    if (isStreet) _untilTurn = _pick(2, 3);
    if (stage == RaceStage.shrine) _halfWidth = StageLayout.shrineHalfWidth;
    addStraight(_count(GameTuning.startStraight));
    stage == RaceStage.shrine ? _buildFromHeights() : _buildLayout();
    _extendTo(_theme.drawDepth * 2);
  }

  // Pieces. Lengths are in segments.

  void addStraight(int n) => _add(n);

  void addCurve(int n, double strength) => _add(n, curve: strength);

  /// Up and down again, or down and up for a negative [height] in metres.
  void addHill(int n, double height) => _add(n, hill: height);

  void addSCurve(int n, double strength) {
    addCurve(n, strength);
    addCurve(n, -strength);
  }

  void addIcePatch(int n, {double curve = 0, double hill = 0}) =>
      _add(n, ice: true, curve: curve, hill: hill);

  /// A ramp on the lip of a dip, so that the ground falls away behind it.
  void addRamp({double minDip = 5, double maxDip = 8.5}) {
    addStraight(6);
    final lane = (_random.nextInt(5) - 2) * 0.4;
    _ramps.add(RampSpot(_end, lane));
    addHill(44, -_between(minDip, maxDip));
  }

  void _add(
    int n, {
    double curve = 0,
    double hill = 0,
    bool ice = false,
    double? width,
    double? toGrade,
  }) {
    final length = n * _step;
    final limit = GameTuning.maxSlope * length / math.pi;
    final height = hill.clamp(-limit, limit);
    final fromWidth = _halfWidth;
    final toWidth = width ?? fromWidth;
    final fromGrade = _grade;
    final gradeChange = (toGrade ?? fromGrade) - fromGrade;
    final iceSide = ice ? _between(-0.9, 0.9) : 0.0;
    final iceSwing = ice ? _between(0.2, 0.6) : 0.0;
    final iceWidth = ice ? _between(0.5, 0.95) : 0.0;
    for (var i = 0; i < n; i++) {
      final t = i / n;
      final bend = curve * _smooth(math.min(t, 1 - t) * 4);
      _segments.add(
        TrackSegment(
          curve: bend,
          heading: _heading,
          centre: _centre,
          height:
              height * (1 - math.cos(2 * math.pi * t)) / 2 +
              _base +
              length * (fromGrade * t + gradeChange * t * t * t * (1 - t / 2)),
          slope:
              height * math.pi / length * math.sin(2 * math.pi * t) +
              fromGrade +
              gradeChange * _smooth(t),
          halfWidth: fromWidth + (toWidth - fromWidth) * _smooth(t),
          iceCentre: iceSide + iceSwing * math.sin(t * 5),
          // Starts and ends in a point.
          iceHalfWidth: iceWidth * _smooth(math.min(t, 1 - t) * 4),
        ),
      );
      _centre += _heading * _step + bend * _step * _step / 2;
      _heading += bend * _step;
    }
    _halfWidth = toWidth;
    _base += length * (fromGrade + gradeChange / 2);
    _grade = fromGrade + gradeChange;
  }

  /// Metres before a planned ramp without bumps.
  static const double _calmRunUp = 110;

  /// Lays out all sections up to the finish straight.
  void _buildLayout() {
    final sections = layout?.sections ?? const <StageSection>[];
    final planned = layout?.rampDistances ?? const <double>[];
    // A fast sled takes off from bumps and would fly over a ramp behind them.
    bool leadsToRamp(double at) =>
        planned.any((ramp) => ramp >= _end && ramp < at + _calmRunUp);
    var from = 0.0;
    for (final section in sections) {
      final end = from + section.length;
      final isLast = section == sections.last;
      // The first piece also changes the width and the steepness.
      double? width = section.halfWidth;
      void piece(
        int n, {
        double curve = 0,
        double hill = 0,
        bool ice = false,
        double? toGrade,
      }) {
        _add(
          n,
          curve: curve,
          hill: hill,
          ice: ice,
          width: width,
          toGrade: toGrade ?? section.grade,
        );
        width = null;
      }

      void fillTo(double at) {
        while (_count(at - _end) > 0) {
          final rest = _count(at - _end);
          var n = _pick(16, 28);
          if (rest - n < 12) n = rest;
          if (n < 12 || section.pieces.isEmpty) {
            piece(n);
            continue;
          }
          final side = _random.nextBool() ? 1.0 : -1.0;
          switch (section.pieces[_random.nextInt(section.pieces.length)]) {
            case CoursePiece.straight:
              piece(n);
            case CoursePiece.bumps when leadsToRamp(_end + n * _step):
              piece(n);
            case CoursePiece.bumps:
              piece(n, hill: side * _between(1.2, 2.6));
            case CoursePiece.curve:
              piece(n, curve: side * _between(0.3, 0.6) * GameTuning.maxCurve);
            case CoursePiece.ice:
              piece(n, ice: true, curve: side * 0.2 * GameTuning.maxCurve);
          }
        }
      }

      for (final plan in section.ramps) {
        final at = from + plan.at;
        const runUp = 24.0;
        if (at - runUp > _end) fillTo(at - runUp);
        if (at > _end) piece(_count(at - _end));
        final lane = plan.isBig ? 0.0 : (_random.nextInt(5) - 2) * 0.4;
        _ramps.add(RampSpot(_end, lane, plan: plan));
        // Steep quickly, then straight down, then level out softly.
        const easeIn = 16.0, easeOut = RampPlan.runOut;
        final steep =
            -(plan.drop + section.grade * (easeIn + easeOut) / 2) /
            (plan.length - (easeIn + easeOut) / 2);
        piece(_count(easeIn), toGrade: steep);
        piece(_count(plan.length - easeIn - easeOut), toGrade: steep);
        piece(_count(easeOut));
      }
      fillTo(isLast ? end - GameTuning.finishStraight : end);
      if (isLast) {
        _add(_count(GameTuning.finishStraight * 2), toGrade: 0);
        _finishBuilt = true;
      }
      from = end;
    }
  }

  /// Stage 6: the heights of the user's level 9, on a straight way, with
  /// the same width everywhere so that [levelLateral] keeps every object
  /// where level 9 has it. The ramps stand where level 9 has them.
  void _buildFromHeights() {
    final sections = layout!.sections;
    var from = 0.0;
    for (final section in sections) {
      for (final plan in section.ramps) {
        final at = from + plan.at;
        final (_, sideways, _) = ShrineLevel.things.firstWhere(
          (thing) => thing.$3 == LevelThing.ramp && (thing.$1 - at).abs() < 2,
        );
        _ramps.add(RampSpot(at, levelLateral(at, sideways), plan: plan));
      }
      from += section.length;
    }
    final last = (ShrineLevel.heights.length - 2) * ShrineLevel.step;
    while (_end < last) {
      final at = _end;
      _segments.add(
        TrackSegment(
          curve: 0,
          heading: 0,
          centre: 0,
          height: _levelHeight(at),
          slope: _levelSlope(at),
          halfWidth: layout!.sectionAt(at).halfWidth,
          iceCentre: 0,
          iceHalfWidth: 0,
        ),
      );
    }
    _base = _levelHeight(last);
    _grade = 0;
    _halfWidth = sections.last.halfWidth;
    _finishBuilt = true;
  }

  /// Sideways place in the game of something [sideways] metres from the
  /// middle of level 9's way, which is wider than the game's. Beyond the
  /// edge, places come [outsideShare] closer, because Unity's camera sees
  /// much further to the sides than ours.
  double levelLateral(double at, double sideways) {
    final scale = layout!.sectionAt(at).halfWidth / ShrineLevel.wayHalfWidth;
    final beyond = sideways.abs() - ShrineLevel.wayHalfWidth;
    if (beyond <= 0) return sideways * scale;
    return sideways.sign *
        (ShrineLevel.wayHalfWidth + beyond * outsideShare) *
        scale;
  }

  static const double outsideShare = 0.4;

  /// Smooth through the heights of level 9 (a cubic Hermite curve).
  double _levelHeight(double at) {
    final (i, t) = _levelIndex(at);
    final h = ShrineLevel.heights;
    final t2 = t * t, t3 = t2 * t;
    return h[i] * (2 * t3 - 3 * t2 + 1) +
        _levelTangent(i) * (t3 - 2 * t2 + t) +
        h[i + 1] * (3 * t2 - 2 * t3) +
        _levelTangent(i + 1) * (t3 - t2);
  }

  double _levelSlope(double at) {
    final (i, t) = _levelIndex(at);
    final h = ShrineLevel.heights;
    final t2 = t * t;
    return (h[i] * (6 * t2 - 6 * t) +
            _levelTangent(i) * (3 * t2 - 4 * t + 1) +
            h[i + 1] * (6 * t - 6 * t2) +
            _levelTangent(i + 1) * (3 * t2 - 2 * t)) /
        ShrineLevel.step;
  }

  (int, double) _levelIndex(double at) {
    final h = ShrineLevel.heights;
    final i = (at / ShrineLevel.step).floor().clamp(0, h.length - 2);
    return (i, (at - i * ShrineLevel.step) / ShrineLevel.step);
  }

  /// Change of height over one step, around height [i].
  double _levelTangent(int i) {
    final h = ShrineLevel.heights;
    final a = h[math.max(0, i - 1)], b = h[math.min(h.length - 1, i + 1)];
    final span = (i == 0 || i == h.length - 1) ? 1 : 2;
    return (b - a) / span;
  }

  void _extendTo(double distance) {
    while (_end < distance) {
      if (layout != null) {
        addStraight(50);
        continue;
      }
      final finishFrom = raceLength - GameTuning.finishStraight;
      const longestPiece = 130.0;
      if (!_finishBuilt && _end > finishFrom - longestPiece) {
        // One last piece fills the gap up to the finish straight.
        final rest = _count(finishFrom - _end);
        if (rest >= 15 && isStreet) {
          addHill(rest, -3);
        } else if (rest >= 15) {
          final side = _random.nextBool() ? 1 : -1;
          _add(rest, curve: side * GameTuning.maxCurve * 0.6, hill: -6);
        }
        addStraight(_count(raceLength + GameTuning.finishStraight - _end));
        _finishBuilt = true;
        continue;
      }
      isStreet ? _addStreetPiece() : _addRandomPiece();
    }
  }

  /// Gets wilder along the way: sharper turns and higher hills.
  void _addRandomPiece() {
    final wild = 0.55 + 0.45 * math.min(1, _end / 700);
    final side = _random.nextBool() ? 1.0 : -1.0;
    final turn = side * _between(0.4, 1) * GameTuning.maxCurve * wild;
    final hill = (_random.nextBool() ? 1 : -1) * _between(4.5, 9.5) * wild;
    var piece = _random.nextInt(6);
    if (piece == _lastPiece) piece = (piece + 1) % 6;
    _lastPiece = piece;
    switch (piece) {
      case 0:
        _add(_pick(35, 55), curve: turn, hill: hill);
      case 1:
        addHill(_pick(28, 42), hill);
      case 2:
        addSCurve(_pick(24, 32), turn);
      case 3:
        addIcePatch(_pick(30, 50), curve: turn * 0.6, hill: hill * 0.7);
      case 4:
        addRamp();
      case 5:
        _add(
          _pick(25, 40),
          curve: turn * 0.5,
          hill: hill * 0.6,
          width: _between(GameTuning.minHalfWidth, GameTuning.maxHalfWidth),
        );
    }
  }

  /// Straight with soft hills. A turn comes only once in a while.
  void _addStreetPiece() {
    if (_untilTurn == 0) {
      _untilTurn = _pick(3, 5);
      final side = _random.nextBool() ? 1.0 : -1.0;
      addCurve(_pick(25, 35), side * _between(0.55, 0.8) * GameTuning.maxCurve);
      return;
    }
    _untilTurn--;
    final hill = (_random.nextBool() ? 1 : -1) * _between(2.5, 5);
    var piece = _random.nextInt(4);
    if (piece == _lastPiece) piece = (piece + 1) % 4;
    _lastPiece = piece;
    switch (piece) {
      case 0:
        addStraight(_pick(20, 32));
      case 1:
        addHill(_pick(30, 45), hill);
      case 2:
        addIcePatch(_pick(25, 40), hill: hill * 0.6);
      case 3:
        addRamp(minDip: 4, maxDip: 6);
    }
  }

  double _between(double a, double b) => a + (b - a) * _random.nextDouble();
  int _pick(int from, int to) => from + _random.nextInt(to - from + 1);
  static int _count(double metres) => (metres / _step).ceil();

  // Reading the slope. Behind the start it simply goes on straight.

  List<RampSpot> get ramps => _ramps;

  /// Makes sure the slope exists up to [distance].
  void prepare(double distance) => _extendTo(distance + 2 * _step);

  TrackSegment segmentAt(double at) {
    final index = math.max(0, (at / _step).floor());
    if (index >= _segments.length) _extendTo((index + 2) * _step);
    return _segments[index];
  }

  double centre(double at) {
    if (at <= 0) return 0;
    final s = segmentAt(at);
    final d = at % _step;
    return s.centre + s.heading * d + s.curve * d * d / 2;
  }

  double heading(double at) {
    if (at <= 0) return 0;
    final s = segmentAt(at);
    return s.heading + s.curve * (at % _step);
  }

  double curvature(double at) => segmentAt(at).curve;

  double height(double at) {
    if (at <= 0) return 0;
    final a = segmentAt(at);
    final b = segmentAt(at + _step);
    final t = (at % _step) / _step;
    final t2 = t * t, t3 = t2 * t;
    return a.height * (2 * t3 - 3 * t2 + 1) +
        a.slope * _step * (t3 - 2 * t2 + t) +
        b.height * (3 * t2 - 2 * t3) +
        b.slope * _step * (t3 - t2);
  }

  double slope(double at) =>
      at <= 0 ? 0 : _blend(at, (segment) => segment.slope);

  double halfWidth(double at) => _blend(at, (segment) => segment.halfWidth);

  double iceCentre(double at) => _blend(at, (segment) => segment.iceCentre);

  double iceHalfWidth(double at) =>
      at <= 0 ? 0 : _blend(at, (segment) => segment.iceHalfWidth);

  bool isIce(double at, double lateral) =>
      (lateral - iceCentre(at)).abs() < iceHalfWidth(at);

  /// The lava pools across the way, in metres from the start line.
  List<({double from, double to})> get lava =>
      layout?.lavaDistances ?? const [];

  /// Metres from the start line to each railway across the way.
  List<double> get rails => layout?.railDistances ?? const [];

  /// Whether glowing lava lies across the way at [at].
  bool isLava(double at) => lava.any((pool) => at >= pool.from && at < pool.to);

  static const List<Biome> _slopeBiomes = [
    Biome.forest,
    Biome.coast,
    Biome.ice,
  ];

  Biome biomeAt(double at) => layout != null
      ? layout!.sectionAt(at).biome
      : isStreet
      ? Biome.street
      : _slopeBiomes[(math.max(0, at) ~/ GameTuning.biomeLength) %
            _slopeBiomes.length];

  double _blend(double at, double Function(TrackSegment) read) {
    if (at <= 0) return read(_segments.first);
    final a = read(segmentAt(at));
    return a + (read(segmentAt(at + _step)) - a) * (at % _step) / _step;
  }

  /// Height of the snow at the side in design units. [beyond] is the distance
  /// past the edge. A curved wall like a half-pipe, then soft hills. Beside
  /// a street it is a low ridge of cleared snow, then a flat pavement.
  double bankHeight(double beyond) {
    if (isStreet || layout != null) {
      final ridge = _smooth((beyond + 0.12) / 0.3);
      return 30 * ridge - 12 * _smooth((beyond - 0.22) / 0.25);
    }
    final x = beyond + GameTuning.bankInside;
    if (x <= 0) return 0;
    if (x < 0.75) return 124 * x * x;
    return 69.75 + 155 * (1 - math.exp(-1.2 * (x - 0.75)));
  }

  static double _smooth(double t) {
    final x = t.clamp(0.0, 1.0);
    return x * x * (3 - 2 * x);
  }
}
