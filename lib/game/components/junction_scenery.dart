part of 'scenery_component.dart';

/// What stands beside the way in stage 5. Positions are in lateral units past
/// the edge of the track. Looks only: nothing here can be touched, so it may
/// use the scenery's own random numbers. Most of it is stage 3 art.
extension on SceneryComponent {
  static const double _wallSetback = 1.2;
  static const double _iceSetback = 0.5;
  static const double _backRow = 5;
  static const double _cliffSetback = 8;

  bool _fillJunction(double end) {
    final before = _props.length;
    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1 : 1;
      while (_nextWall[i] < end) {
        _nextWall[i] += _addJunctionWall(side, _nextWall[i]);
      }
      while (_nextBack[i] < end) {
        _nextBack[i] += _addJunctionBack(side, _nextBack[i]);
      }
      while (_nextCliff[i] < end) {
        _nextCliff[i] += _addJunctionCliff(side, _nextCliff[i]);
      }
      while (_nextKerb[i] < end) {
        _nextKerb[i] += _addJunctionKerb(side, _nextKerb[i]);
      }
      while (_nextTree[i] < end) {
        _nextTree[i] += _addJunctionTree(side, _nextTree[i]);
      }
    }
    final rails = game.perspective.course.rails;
    while (_railsBuilt < rails.length && rails[_railsBuilt] < end) {
      _addCrossing(rails[_railsBuilt++]);
    }
    return _props.length > before;
  }

  double _addJunctionWall(int side, double at) {
    final roll = _random.nextDouble();
    switch (_biome(at)) {
      case Biome.junctionStreet:
        final kind = roll < 0.35
            ? _BoxKind.glass
            : roll < 0.6
            ? _BoxKind.brick
            : roll < 0.85
            ? _BoxKind.pink
            : _BoxKind.shop;
        _addBox(kind, side, at, _wallSetback + _between(0, 0.3));
        return kind.length + (_random.nextDouble() < 0.3 ? 6 : 1);
      case Biome.iceSteps:
        _addBox(_BoxKind.ice, side, at, _iceSetback + _between(0, 0.5));
        return _BoxKind.ice.length;
      case Biome.apartmentStreet:
        final kind = roll < 0.4
            ? _BoxKind.salmon
            : roll < 0.7
            ? _BoxKind.green
            : _BoxKind.grey;
        _addBox(kind, side, at, _wallSetback + _between(0, 0.2));
        return kind.length + (_random.nextDouble() < 0.25 ? 4 : 0.5);
      case Biome.highway:
        // A road bridge over the highway now and then, with a truck on it.
        if (side > 0 && roll < 0.5) {
          _addBox(_BoxKind.overpass, side, at, 1.6);
          if (_random.nextDouble() < 0.6) {
            _addFlat(_PropKind.truck, side, at + 6, 1.7, raise: 5);
          }
          return _BoxKind.overpass.length + _between(60, 90);
        }
        if (roll < 0.75) {
          _addBox(_BoxKind.shop, side, at, _wallSetback + 0.6);
          return _BoxKind.shop.length + _between(20, 40);
        }
        return 30;
      case Biome.railValley:
        _addFlat(
          roll < 0.35
              ? _PropKind.houseBlue
              : roll < 0.7
              ? _PropKind.houseTeal
              : _PropKind.cabin,
          side,
          at + 4,
          0.9 + _between(0, 0.6),
        );
        return _between(16, 26);
      default:
        return 8;
    }
  }

  /// Taller houses behind the street make the start look like a city.
  double _addJunctionBack(int side, double at) {
    if (_biome(at) == Biome.apartmentStreet) {
      _addBox(
        _random.nextDouble() < 0.5 ? _BoxKind.salmon : _BoxKind.grey,
        side,
        at,
        _backRow + _between(0, 1),
      );
      return 20;
    }
    if (_biome(at) == Biome.junctionStreet) {
      _addBox(
        _random.nextDouble() < 0.7 ? _BoxKind.glass : _BoxKind.pink,
        side,
        at,
        _backRow + _between(0, 1),
      );
      return 22;
    }
    return 10;
  }

  /// Ice cliffs frame everything outside the city, close in the ice steps.
  double _addJunctionCliff(int side, double at) {
    switch (_biome(at)) {
      case Biome.iceSteps:
        _addBox(_BoxKind.iceCliff, side, at, 4.5);
      case Biome.firstDrop ||
          Biome.pinePlateau ||
          Biome.campsite ||
          Biome.bigCliff ||
          Biome.railValley:
        _addBox(_BoxKind.iceCliff, side, at, _cliffSetback + _between(0, 2));
      default:
        break;
    }
    return _BoxKind.iceCliff.length;
  }

  double _addJunctionKerb(int side, double at) {
    final roll = _random.nextDouble();
    switch (_biome(at)) {
      case Biome.junctionStreet:
        _addFlat(
          roll < 0.45
              ? _PropKind.buriedCar
              : roll < 0.57
              ? _PropKind.bus
              : roll < 0.7
              ? _PropKind.truck
              : roll < 0.88
              ? _PropKind.lamp
              : _PropKind.hydrant,
          side,
          at,
          0.12,
        );
        return _between(9, 16);
      case Biome.apartmentStreet:
        // Parked cars, buses at the stops, lights at the corners.
        _addFlat(
          roll < 0.2
              ? _PropKind.van
              : roll < 0.38
              ? _PropKind.sedan
              : roll < 0.52
              ? _PropKind.suv
              : roll < 0.62
              ? _PropKind.cityBus
              : roll < 0.76
              ? _PropKind.lamp
              : roll < 0.88
              ? _PropKind.hydrant
              : _PropKind.trafficLight,
          side,
          at,
          0.12,
        );
        return _between(8, 14);
      case Biome.highway:
        _addFlat(
          roll < 0.45
              ? _PropKind.lamp
              : roll < 0.85
              ? _PropKind.fence
              : _PropKind.buriedCar,
          side,
          at,
          0.15,
        );
        return _between(10, 15);
      case Biome.campsite:
        _addFlat(
          roll < 0.5 ? _PropKind.tent : _PropKind.bonfire,
          side,
          at,
          0.3 + _between(0, 0.8),
          size: _between(0.85, 1.1),
        );
        return _between(8, 14);
      case Biome.railValley:
        _addFlat(
          roll < 0.4
              ? _PropKind.fence
              : roll < 0.65
              ? _PropKind.lamp
              : roll < 0.8
              ? _PropKind.hydrant
              : _PropKind.tent,
          side,
          at,
          0.15,
        );
        return _between(10, 16);
      case Biome.firstDrop || Biome.pinePlateau || Biome.bigCliff:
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

  double _addJunctionTree(int side, double at) {
    final far = math.pow(_random.nextDouble(), 1.5) * 6;
    final roll = _random.nextDouble();
    switch (_biome(at)) {
      case Biome.pinePlateau:
        _addFlat(
          roll < 0.8 ? _PropKind.pineLarge : _PropKind.boulder,
          side,
          at,
          0.4 + far,
        );
        return _between(2.5, 5);
      case Biome.firstDrop:
        _addFlat(
          roll < 0.6 ? _PropKind.roundTree : _PropKind.pineLarge,
          side,
          at,
          0.5 + far,
        );
        return _between(3, 7);
      case Biome.campsite:
        _addFlat(_PropKind.pineLarge, side, at, 1.6 + far);
        return _between(4, 8);
      case Biome.bigCliff:
        _addFlat(
          roll < 0.8 ? _PropKind.roundTree : _PropKind.boulder,
          side,
          at,
          0.3 + far,
        );
        return _between(2.5, 5);
      case Biome.highway || Biome.railValley:
        _addFlat(_PropKind.roundTree, side, at, 3.2 + far * 0.6);
        return _between(8, 14);
      case Biome.junctionStreet:
        // In the gaps between the houses.
        _addFlat(_PropKind.roundTree, side, at, 0.7 + far * 0.5);
        return _between(14, 24);
      default:
        return 10;
    }
  }

  /// Signals and barriers on both sides of a railway across the way.
  void _addCrossing(double at) {
    for (final side in const [-1, 1]) {
      _addFlat(_PropKind.crossingBarrier, side, at - 3, 0.05);
      _addFlat(_PropKind.crossingSignal, side, at - 2, 0.2);
    }
  }
}
