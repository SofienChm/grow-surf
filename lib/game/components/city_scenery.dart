part of 'scenery_component.dart';

/// Buildings and blocks of ice. Each has one flat picture for its walls.
enum _BoxKind {
  glass(Art.facadeGlass, length: 13, width: 3.2, low: 26, high: 44),
  brick(Art.facadeBrick, length: 12, width: 3, low: 14, high: 21),
  pink(Art.facadePink, length: 12, width: 3, low: 13, high: 19),
  shop(Art.facadeShop, length: 11, width: 2.8, low: 6, high: 7.5),
  ice(Art.iceWall, length: 9, width: 3.5, low: 8, high: 17),

  /// Frames the valley, further out.
  iceCliff(Art.iceWall, length: 20, width: 9, low: 18, high: 36),
  overpass(Art.overpass, length: 18, width: 1.8, low: 5, high: 5),

  // Stage 4: the walls of the gully and of the lantern canyon.
  basaltWall(Art.wallBasalt, length: 10, width: 3, low: 12, high: 16),
  vineWall(Art.wallVines, length: 10, width: 3, low: 13, high: 15),

  // Stage 5: apartment blocks.
  salmon(Art.apartmentSalmon, length: 14, width: 3.2, low: 15, high: 24),
  green(Art.apartmentGreen, length: 13, width: 3.2, low: 14, high: 22),
  grey(Art.apartmentGrey, length: 13, width: 3.2, low: 16, high: 26),

  // Stage 6: ice cliffs and the rock of the cave.
  shrineIce(Art.wallIceCliff, length: 12, width: 4, low: 13, high: 22),
  shrineIceFar(Art.wallIceCliff, length: 20, width: 9, low: 20, high: 36),
  caveRock(Art.wallCaveRock, length: 10, width: 3, low: 15, high: 21);

  const _BoxKind(
    this.art, {
    required this.length,
    required this.width,
    required this.low,
    required this.high,
  });

  final String art;

  /// Metres along the way and lateral units across.
  final double length;
  final double width;

  /// Metres.
  final double low;
  final double high;
}

/// What stands beside the way in stage 3. All positions are in lateral units
/// past the edge of the track.
extension on SceneryComponent {
  /// Parked cars stand between the edge and the walls.
  static const double _wallSetback = 1.2;
  static const double _iceSetback = 0.5;
  static const double _backRow = 5;
  static const double _cliffSetback = 8;

  void _resetCity() {
    for (var i = 0; i < 2; i++) {
      _nextWall[i] = -6;
      _nextBack[i] = 4;
      _nextCliff[i] = 0;
      _nextKerb[i] = 10 + i * 5;
      _nextTree[i] = 0;
    }
    _stationBuilt = false;
  }

  bool _fillCity(double end) {
    final before = _props.length;
    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1 : 1;
      while (_nextWall[i] < end) {
        _nextWall[i] += _addWall(side, _nextWall[i]);
      }
      while (_nextBack[i] < end) {
        _nextBack[i] += _addBackRow(side, _nextBack[i]);
      }
      while (_nextCliff[i] < end) {
        _nextCliff[i] += _addCliff(side, _nextCliff[i]);
      }
      while (_nextKerb[i] < end) {
        _nextKerb[i] += _addAtKerb(side, _nextKerb[i]);
      }
      while (_nextTree[i] < end) {
        _nextTree[i] += _addTree(side, _nextTree[i]);
      }
    }
    return _props.length > before;
  }

  double _between(double a, double b) => a + (b - a) * _random.nextDouble();

  Biome _biome(double at) => game.perspective.course.biomeAt(at);

  void _addBox(_BoxKind kind, int side, double at, double beyond) {
    final course = game.perspective.course;
    // Never over the edge, also where the track gets wider.
    final edge = math.max(
      course.halfWidth(at),
      course.halfWidth(at + kind.length),
    );
    _props.add(
      _Prop(
        kind: _PropKind.box,
        distance: at,
        lateral: side * (edge + beyond),
        width: 0,
        mirrored: false,
        art: kind.art,
        box: BoxShape(
          length: kind.length,
          width: kind.width,
          height: _between(kind.low, kind.high),
        ),
      ),
    );
  }

  void _addFlat(
    _PropKind kind,
    int side,
    double at,
    double beyond, {
    double raise = 0,
    double size = 1,
  }) {
    final width = kind.width * size * _between(0.88, 1.12);
    final edge = game.perspective.course.halfWidth(at);
    _props.add(
      _Prop(
        kind: kind,
        distance: at,
        lateral:
            side * (edge + beyond + width / 2 / GameTuning.designPerLateral),
        width: width,
        mirrored: switch (kind) {
          _PropKind.station => false, // The sign must stay readable.
          // The arm reaches over the street.
          _PropKind.lamp || _PropKind.crossingBarrier => side > 0,
          // They face the way.
          _PropKind.guardianLion || _PropKind.woodSign => side < 0,
          _ => _random.nextBool(),
        },
        variant: _random.nextInt(1 << 10),
        raise: raise,
      ),
    );
  }

  // Each of these adds one thing at [at] and returns the metres to the next.

  double _addWall(int side, double at) {
    final roll = _random.nextDouble();
    switch (_biome(at)) {
      case Biome.city:
        final kind = roll < 0.3
            ? _BoxKind.glass
            : roll < 0.6
            ? _BoxKind.brick
            : roll < 0.88
            ? _BoxKind.pink
            : _BoxKind.shop;
        _addBox(kind, side, at, _wallSetback + _between(0, 0.3));
        return kind.length + (_random.nextDouble() < 0.4 ? 8 : 1);
      case Biome.downtown:
        final kind = roll < 0.55
            ? _BoxKind.glass
            : roll < 0.8
            ? _BoxKind.brick
            : _BoxKind.pink;
        _addBox(kind, side, at, _wallSetback + _between(0, 0.15));
        return kind.length + (_random.nextDouble() < 0.2 ? 5 : 0.5);
      case Biome.canyon:
        _addBox(_BoxKind.ice, side, at, _iceSetback + _between(0, 0.5));
        return _BoxKind.ice.length;
      case Biome.town || Biome.ledge:
        if (side > 0 && !_stationBuilt && _biome(at - 35) == Biome.town) {
          _stationBuilt = true;
          _addFlat(_PropKind.station, side, at + 12, 0.7);
          return 24;
        }
        if (_biome(at) == Biome.town &&
            side > 0 &&
            _biome(at + 60) == Biome.ledge) {
          // The road over the valley, with trucks on it.
          _addBox(_BoxKind.overpass, side, at, 1.6);
          if (roll < 0.6) {
            _addFlat(_PropKind.truck, side, at + 6, 1.7, raise: 5);
          }
          return _BoxKind.overpass.length;
        }
        if (roll < 0.4) {
          _addBox(_BoxKind.shop, side, at, _wallSetback);
          return _BoxKind.shop.length + _between(1, 5);
        }
        _addFlat(
          roll < 0.7 ? _PropKind.houseBlue : _PropKind.houseTeal,
          side,
          at + 4,
          0.8,
        );
        return 13;
      default:
        return 8;
    }
  }

  /// Higher houses behind the first ones make the city look deep from above.
  double _addBackRow(int side, double at) {
    if (_biome(at) case Biome.city || Biome.downtown) {
      _addBox(
        _random.nextDouble() < 0.75 ? _BoxKind.glass : _BoxKind.pink,
        side,
        at,
        _backRow + _between(0, 1),
      );
      return 22;
    }
    return 10;
  }

  double _addCliff(int side, double at) {
    switch (_biome(at)) {
      case Biome.field || Biome.town || Biome.ledge || Biome.cliff:
        _addBox(_BoxKind.iceCliff, side, at, _cliffSetback + _between(0, 2));
      case Biome.canyon:
        _addBox(_BoxKind.iceCliff, side, at, 4.5);
      default:
        break;
    }
    return _BoxKind.iceCliff.length;
  }

  double _addAtKerb(int side, double at) {
    final roll = _random.nextDouble();
    switch (_biome(at)) {
      case Biome.city || Biome.downtown:
        if (roll < 0.5) {
          _addFlat(_PropKind.buriedCar, side, at, 0.1);
        } else if (roll < 0.62) {
          _addFlat(_PropKind.bus, side, at, 0.1);
        } else if (roll < 0.74) {
          _addFlat(_PropKind.truck, side, at, 0.1);
        } else if (roll < 0.9) {
          _addFlat(_PropKind.lamp, side, at, 0.15);
        } else {
          _addFlat(_PropKind.hydrant, side, at, 0.15);
        }
        return _between(9, 16);
      case Biome.town || Biome.ledge:
        _addFlat(
          roll < 0.6
              ? _PropKind.fence
              : roll < 0.8
              ? _PropKind.lamp
              : _PropKind.buriedCar,
          side,
          at,
          0.12,
        );
        return _between(8, 14);
      case Biome.canyon || Biome.field || Biome.cliff:
        _addFlat(
          roll < 0.5 ? _PropKind.boulder : _PropKind.roundTree,
          side,
          at,
          0.1,
          size: 0.7,
        );
        return _between(9, 15);
      default:
        return 12;
    }
  }

  double _addTree(int side, double at) {
    final far = math.pow(_random.nextDouble(), 1.5) * 6;
    switch (_biome(at)) {
      case Biome.field:
        _addFlat(
          _random.nextDouble() < 0.75
              ? _PropKind.roundTree
              : _PropKind.pineLarge,
          side,
          at,
          0.5 + far,
        );
        return _between(3, 7);
      case Biome.cliff:
        _addFlat(
          _random.nextDouble() < 0.8 ? _PropKind.roundTree : _PropKind.boulder,
          side,
          at,
          0.3 + far,
        );
        return _between(2.5, 5);
      case Biome.town || Biome.ledge:
        _addFlat(_PropKind.roundTree, side, at, 3.2 + far * 0.6);
        return _between(8, 14);
      case Biome.city:
        // In the gaps between the houses.
        _addFlat(_PropKind.roundTree, side, at, 0.7 + far * 0.5);
        return _between(14, 24);
      default:
        return 10;
    }
  }
}
