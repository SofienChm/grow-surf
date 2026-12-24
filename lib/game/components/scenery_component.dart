import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' hide BoxShape;

import '../../models/race_stage.dart';
import '../game_tuning.dart';
import '../course.dart';
import '../game_sprites.dart';
import '../grow_surfers_game.dart';
import '../shrine_level.dart';
import '../../ui/game_style.dart';
import 'fog_painter.dart';

part 'city_scenery.dart';
part 'volcano_scenery.dart';
part 'junction_scenery.dart';
part 'shrine_scenery.dart';

/// Trees, houses, windmills, presents and more on both sides of the slope.
///
/// One component keeps all 100+ props. They are drawn in slices of depth, each
/// with its own priority: in a turn, trees can stand in front of the slope
/// behind them, so they must be sorted with the things on it.
class SceneryComponent extends Component
    with HasGameReference<GrowSurfersGame> {
  SceneryComponent() {
    var from = GameTuning.despawnDepth;
    while (from < GameTuning.cityDrawDepth) {
      // Thin slices near the viewer, where the order is easy to see.
      final to = from + (from < 60 ? 4 : 14);
      _slices.add(_ScenerySlice(this, from, to));
      from = to;
    }
  }

  final List<_ScenerySlice> _slices = [];

  @override
  Future<void> onLoad() async => parent!.addAll(_slices);

  /// Where the scenery starts, beyond the edge of the slope.
  static const double _edge = 0.45;
  static const double _edgeSpacing = 8;
  static const double _forestSpacing = 4;
  static const double _landmarkSpacing = 26;

  /// Metres around a landmark where the forest keeps its distance.
  static const double _clearing = 7;

  /// Depth over which new props fade in.
  static const double _fadeDepth = 40;

  final math.Random _random = math.Random();

  /// Ordered from near to far.
  final List<_Prop> _props = [];
  double _nextEdge = 0;
  double _nextForest = 0;
  double _nextLandmark = 0;
  double _time = 0;
  // Stage 3: where the next thing of each sort comes, left and right.
  final List<double> _nextWall = [0, 0];
  final List<double> _nextBack = [0, 0];
  final List<double> _nextCliff = [0, 0];
  final List<double> _nextKerb = [0, 0];
  final List<double> _nextTree = [0, 0];
  bool _stationBuilt = false;

  /// Stage 5: railway crossings that have their signals.
  int _railsBuilt = 0;

  /// Stage 6: how many of [ShrineLevel.things] are placed.
  int _thingsPlaced = 0;

  final Map<int, _PropKind> _lastLandmark = {};
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _shadow = Paint();

  void reset() {
    _props.clear();
    _nextEdge = 0;
    _nextForest = 0;
    _nextLandmark = 12;
    _resetCity();
    _railsBuilt = 0;
    _thingsPlaced = 0;
  }

  @override
  void update(double dt) {
    _time += dt;
    final travelled = game.player.travelled;
    _props.removeWhere(
      (prop) => prop.end < travelled + GameTuning.despawnDepth,
    );
    final course = game.perspective.course;
    final end = travelled + course.theme.sceneryDepth;
    if (course.layout != null) {
      final added = switch (course.stage) {
        RaceStage.volcano => _fillVolcano(end),
        RaceStage.junction => _fillJunction(end),
        RaceStage.shrine => _fillShrine(end),
        _ => _fillCity(end),
      };
      if (added) {
        _props.sort((a, b) => a.distance.compareTo(b.distance));
      }
      return;
    }
    if (_nextEdge >= end && _nextForest >= end) return;

    // Landmarks run ahead, so that the forest can leave room for them.
    final landmarkSpacing = course.isStreet
        ? GameTuning.houseSpacing
        : _landmarkSpacing;
    while (_nextLandmark < end + landmarkSpacing) {
      for (final side in const [-1, 1]) {
        final at = _nextLandmark + (side > 0 ? landmarkSpacing / 2 : 0);
        _add(_landmarkKind(side, at), side, at, _random.nextDouble() * 0.35);
      }
      _nextLandmark += landmarkSpacing;
    }
    while (_nextEdge < end) {
      for (final side in const [-1, 1]) {
        _add(
          _edgeKind(_nextEdge),
          side,
          _nextEdge,
          _random.nextDouble() * 0.15,
        );
      }
      _nextEdge += _edgeSpacing;
    }
    while (_nextForest < end) {
      for (final side in const [-1, 1]) {
        final nearLandmark = _props.any(
          (prop) =>
              prop.kind.isLandmark &&
              prop.lateral.sign == side &&
              (prop.distance - _nextForest).abs() < _clearing,
        );
        // Squaring keeps the forest denser near the slope.
        final spread = math.pow(_random.nextDouble(), 2) * 5.0;
        _add(
          _forestKind(_nextForest),
          side,
          _nextForest,
          (course.isStreet
                  ? 1.7 // Behind the houses.
                  : nearLandmark
                  ? 1.5
                  : 0.45) +
              spread,
        );
      }
      // The forest thins out towards the sea and the ice.
      _nextForest +=
          _forestSpacing *
          switch (course.biomeAt(_nextForest)) {
            Biome.forest => 1,
            Biome.coast => 2.5,
            Biome.ice => 4,
            _ => 2,
          };
    }
    _props.sort((a, b) => a.distance.compareTo(b.distance));
  }

  void _add(_PropKind kind, int side, double at, double beyondEdge) {
    // Houses are the main thing beside a street, so they are bigger there.
    final size = kind.isLandmark && game.perspective.course.isStreet ? 1.35 : 1;
    final variation = (0.85 + _random.nextDouble() * 0.3) * size;
    final halfSpan = kind.span * variation / 2 / GameTuning.designPerLateral;
    _props.add(
      _Prop(
        kind: kind,
        distance: at + _random.nextDouble() * 3,
        lateral:
            side *
            (game.perspective.course.halfWidth(at) +
                _edge +
                halfSpan +
                beyondEdge),
        width: kind.width * variation,
        // Signs point towards the slope; the rest is mirrored for variety.
        mirrored: kind == _PropKind.signpost ? side > 0 : _random.nextBool(),
      ),
    );
  }

  /// Never the same one twice in a row on one side.
  _PropKind _landmarkKind(int side, double at) {
    final kinds = _PropKind.values
        .where(
          (kind) =>
              kind.landmarkIn.contains(game.perspective.course.biomeAt(at)) &&
              kind != _lastLandmark[side],
        )
        .toList();
    return _lastLandmark[side] = kinds[_random.nextInt(kinds.length)];
  }

  _PropKind _edgeKind(double at) {
    if (game.perspective.course.isStreet) {
      final roll = _random.nextDouble();
      if (roll < 0.3) return _PropKind.pineLights;
      if (roll < 0.55) return _PropKind.fence;
      if (roll < 0.7) return _PropKind.signpost;
      if (roll < 0.85) return _PropKind.giftRed;
      return _PropKind.giftGreen;
    }
    if (game.perspective.course.biomeAt(at) == Biome.ice &&
        _random.nextDouble() < 0.35) {
      return _PropKind.iceSmall;
    }
    final roll = _random.nextDouble();
    if (roll < 0.2) return _PropKind.giftRed;
    if (roll < 0.38) return _PropKind.giftGreen;
    if (roll < 0.54) return _PropKind.fence;
    if (roll < 0.62) return _PropKind.signpost;
    if (roll < 0.74) return _PropKind.pineLights;
    if (roll < 0.84) return _PropKind.rock;
    return _PropKind.pineSmall;
  }

  _PropKind _forestKind(double at) {
    if (game.perspective.course.biomeAt(at) == Biome.ice &&
        _random.nextDouble() < 0.6) {
      return _PropKind.iceSmall;
    }
    final roll = _random.nextDouble();
    if (roll < 0.6) return _PropKind.pineLarge;
    if (roll < 0.94) return _PropKind.pineSmall;
    return _PropKind.rock;
  }

  /// How many props stand before [distance].
  int _countBefore(double distance) {
    var low = 0, high = _props.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      if (_props[middle].distance < distance) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low;
  }

  /// Draws the props with a depth from [from] up to [to].
  void _renderSlice(Canvas canvas, double from, double to) {
    final view = game.perspective;
    final theme = view.theme;
    if (from >= theme.sceneryDepth) return;
    // The props are sorted by distance, so each slice starts at its own
    // instead of passing all the further ones (stage 3 has hundreds).
    final start = _countBefore(game.player.travelled + to);
    for (var i = start - 1; i >= 0; i--) {
      final prop = _props[i];
      // Long buildings stay until their far end has passed.
      final depth = math.max(
        prop.distance - game.player.travelled,
        GameTuning.despawnDepth,
      );
      if (depth >= to) continue;
      if (depth < from) break; // The rest is even nearer.
      final fade = (theme.sceneryDepth - depth) / _fadeDepth;
      if (fade <= 0) continue;
      final box = prop.box;
      if (box != null) {
        game.fogPainter.drawBox(
          canvas,
          view,
          game.sprites[prop.art!],
          box,
          near: prop.distance - game.player.travelled,
          inner: prop.lateral,
          opacity: math.min(fade, 1),
        );
        continue;
      }
      final unit = view.depthScale(depth) * view.pixelScale;
      final width = prop.width * unit;
      final reach = math.max(width, prop.kind.span * unit);
      final ground = view.project(
        prop.lateral,
        depth,
        height: prop.raise * GameTuning.designPerMetreUp,
      );
      if (ground.dx + reach < 0 || ground.dx - reach > view.width) continue;

      final height =
          width * game.sprites.aspect(prop.kind.art) * prop.kind.tall;
      final crest =
          view.crestY(
            depth,
            bank:
                view.bankAt(prop.lateral, depth) +
                prop.raise * GameTuning.designPerMetreUp,
          ) +
          1;
      if (ground.dy - height * 1.3 > crest) continue; // Behind a hill.
      if (ground.dy - height > view.height + 40) continue; // Below us.
      // Boxes that wait must be drawn before the canvas moves.
      game.fogPainter.flush(canvas);
      final opacity = math.min(fade, 1.0);
      _paint.color = Color.fromRGBO(255, 255, 255, opacity);
      final fogAmount = theme.fogCoversThings ? theme.fogAt(depth) : 0.0;
      _shadow.color = Color.fromRGBO(
        70,
        110,
        175,
        0.28 * opacity * (1 - fogAmount),
      );
      canvas.save();
      if (ground.dy > crest) {
        canvas.clipRect(Rect.fromLTRB(-2000, -2000, 4000, crest));
      }
      canvas.translate(ground.dx, ground.dy);
      // The light comes from the left, so shadows fall to the right.
      if (!prop.kind.spans) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(width * 0.14, 0),
            width: width * 1.1,
            height: width * 0.16,
          ),
          _shadow,
        );
      }
      if (prop.mirrored) canvas.scale(-1, 1);
      final target = Rect.fromLTWH(-width / 2, -height, width, height);
      final sprite = game.sprites.variant(prop.kind.art, prop.variant);
      // Without fog a plain picture is cheaper than the fog mesh.
      if (theme.fogCoversThings && fogAmount > 0.004) {
        game.fogPainter.draw(
          canvas,
          sprite,
          target,
          fog: theme.fog,
          fogAmount: fogAmount,
          opacity: opacity,
        );
        if (prop.kind == _PropKind.station) {
          _renderSign(canvas, target, (1 - fogAmount) * opacity);
        }
      } else {
        sprite.renderRect(canvas, target, overridePaint: _paint);
        if (prop.kind == _PropKind.station) {
          _renderSign(canvas, target, opacity);
        }
      }
      if (prop.kind == _PropKind.windmill) {
        canvas.translate(0, -height * 0.97);
        canvas.rotate(_time * 1.3 + prop.distance);
        final blades = prop.kind.span * width / prop.kind.width;
        game.sprites[Art.windmillBlades].renderRect(
          canvas,
          Rect.fromCenter(center: Offset.zero, width: blades, height: blades),
          overridePaint: _paint,
        );
      }
      canvas.restore();
    }
    game.fogPainter.flush(canvas);
  }
}

/// The name on the empty board of the station. The board in the picture is
/// right of the middle and a little tilted.
final TextPainter _sign = TextPainter(
  text: const TextSpan(
    text: 'STATION',
    style: TextStyle(
      fontFamily: GameStyle.fontFamily,
      fontSize: 40,
      letterSpacing: 4,
      color: Color(0xFFFFF1D6),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout();

void _renderSign(Canvas canvas, Rect wall, double opacity) {
  if (opacity < 0.3 || wall.width < 30) return; // Too far to read.
  final scale = wall.width * 0.35 / _sign.width;
  canvas.save();
  canvas.translate(wall.left + wall.width * 0.58, wall.top + wall.height * 0.5);
  canvas.rotate(-0.15);
  canvas.scale(scale);
  _sign.paint(canvas, Offset(-_sign.width / 2, -_sign.height / 2));
  canvas.restore();
}

class _ScenerySlice extends Component with HasGameReference<GrowSurfersGame> {
  _ScenerySlice(this.scenery, this.from, this.to);

  final SceneryComponent scenery;
  final double from;
  final double to;

  @override
  void update(double dt) =>
      priority = game.perspective.priorityAt((from + to) / 2);

  @override
  void render(Canvas canvas) => scenery._renderSlice(canvas, from, to);
}

enum _PropKind {
  pineLarge(Art.pine, 190),
  pineSmall(Art.pine, 125),
  pineLights(Art.pineLights, 150),
  rock(Art.rockSnowy, 120),
  fence(Art.fence, 170),
  signpost(Art.signpost, 90),
  giftRed(Art.giftRed, 74),
  giftGreen(Art.giftGreen, 88),
  house(Art.house, 300, landmarkIn: {Biome.forest, Biome.ice, Biome.street}),
  cottage(Art.cottage, 350, landmarkIn: {Biome.street}),
  tower(Art.tower, 200, landmarkIn: {Biome.forest}),
  cliff(Art.cliff, 430, landmarkIn: {Biome.forest, Biome.coast}),
  lighthouse(Art.lighthouse, 330, landmarkIn: {Biome.coast}),
  igloo(Art.igloo, 400, landmarkIn: {Biome.ice}),
  iceSpikes(Art.iceSpikes, 330, landmarkIn: {Biome.ice}),
  iceSmall(Art.iceSpikes, 120),
  windmill(Art.windmillMast, 50, span: 290, landmarkIn: {Biome.coast}),

  // Stage 3.
  roundTree(Art.roundTree, 430),
  boulder(Art.snowRock, 240),
  station(Art.houseStation, 660),
  houseBlue(Art.houseBlue, 560),
  houseTeal(Art.houseTeal, 560),
  buriedCar(Art.buriedCar, 270),
  bus(Art.bus, 340),
  truck(Art.truck, 320),
  lamp(Art.streetLamp, 110),
  hydrant(Art.hydrant, 66),

  // Stage 4.
  birch(Art.birch, 170),
  volcano(Art.volcanoSmall, 1100),
  basaltRock(Art.basalt, 220),
  mossRock(Art.mossRock, 190),
  lanternPost(Art.lanternPost, 80),
  hotSpring(Art.hotSpring, 420),

  // Stage 5.
  tent(Art.tent, 300),
  bonfire(Art.bonfire, 140),
  crossingSignal(Art.crossingSignal, 95),
  crossingBarrier(Art.crossingBarrier, 280),
  cabin(Art.cabin, 520),
  trafficLight(Art.trafficLight, 110),
  van(Art.van, 300),
  sedan(Art.sedan, 290),
  suv(Art.suv, 300),
  cityBus(Art.cityBus, 360),

  // Stage 6.
  crateStack(Art.crateStack, 200),
  gravestone(Art.gravestone, 150),
  stalagmite(Art.stalagmite, 210),
  column(Art.stalagmite, 300),
  spiritStatue(Art.spiritStatue, 190),
  goldenTree(Art.goldenTree, 380),
  snowPile(Art.snowPile, 260),
  guardianLion(Art.guardianLion, 230),
  brazier(Art.brazier, 150),
  well(Art.well, 230),
  woodSign(Art.woodSign, 120),

  /// Over the way, as wide as the canyon (see [_Prop.width]).
  bridge(Art.bridge, 0, spans: true),

  /// Stand on the snow on both sides with the way through the middle. The
  /// pictures are wide, so they are drawn a little lower than they are.
  caveArch(Art.caveArch, 0, spans: true, tall: 0.55),
  templeGate(Art.templeGate, 0, spans: true, tall: 0.7),

  /// Drawn as a box with the picture in [_Prop.art].
  box('', 0);

  const _PropKind(
    this.art,
    this.width, {
    double? span,
    this.landmarkIn = const {},
    this.spans = false,
    this.tall = 1,
  }) : span = span ?? width;

  final String art;
  final double width;

  /// Full width including moving parts.
  final double span;

  /// Where it stands as a landmark. Empty for small things.
  final Set<Biome> landmarkIn;
  bool get isLandmark => landmarkIn.isNotEmpty;

  /// Reaches over the whole way, so it has no shadow.
  final bool spans;

  /// Height as a share of what the picture's shape gives.
  final double tall;
}

class _Prop {
  const _Prop({
    required this.kind,
    required this.distance,
    required this.lateral,
    required this.width,
    required this.mirrored,
    this.variant = 0,
    this.raise = 0,
    this.art,
    this.box,
  });

  final _PropKind kind;
  final double distance;
  final double lateral;
  final double width;
  final bool mirrored;

  /// Chooses one of the colours, if there are several.
  final int variant;

  /// Metres above the snow.
  final double raise;

  /// Only for boxes. Their [distance] is the front and their [lateral] the
  /// wall along the way.
  final String? art;
  final BoxShape? box;

  double get end => distance + (box?.length ?? 0);
}
