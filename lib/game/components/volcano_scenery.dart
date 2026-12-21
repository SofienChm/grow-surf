part of 'scenery_component.dart';

/// What stands beside the way in stage 4. Positions are in lateral units past
/// the edge of the track. Looks only: nothing here can be touched, so it may
/// use the scenery's own random numbers.
extension on SceneryComponent {
  static const double _wallSetback = 0.45;

  bool _fillVolcano(double end) {
    final before = _props.length;
    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1 : 1;
      while (_nextWall[i] < end) {
        _nextWall[i] += _addVolcanoWall(side, _nextWall[i]);
      }
      while (_nextCliff[i] < end) {
        _nextCliff[i] += _addVolcanoFar(side, _nextCliff[i]);
      }
      while (_nextKerb[i] < end) {
        _nextKerb[i] += _addVolcanoKerb(side, _nextKerb[i]);
      }
      while (_nextTree[i] < end) {
        _nextTree[i] += _addVolcanoTree(side, _nextTree[i]);
      }
    }
    // Bridges span the lantern canyon from wall to wall.
    while (_nextBack[0] < end) {
      _nextBack[0] += _addBridge(_nextBack[0]);
    }
    return _props.length > before;
  }

  double _addVolcanoWall(int side, double at) {
    switch (_biome(at)) {
      case Biome.snowballGully:
        _addBox(_BoxKind.basaltWall, side, at, _wallSetback + _between(0, 0.3));
        return _BoxKind.basaltWall.length;
      case Biome.lanternCanyon:
        _addBox(_BoxKind.vineWall, side, at, _wallSetback + _between(0, 0.3));
        return _BoxKind.vineWall.length;
      default:
        return 6;
    }
  }

  /// Small volcanoes and big basalt further out, where the valley is open.
  double _addVolcanoFar(int side, double at) {
    switch (_biome(at)) {
      case Biome.ashField || Biome.lavaRiver || Biome.craterRim:
        _addFlat(_PropKind.volcano, side, at, _between(3.5, 7));
        return _between(45, 80);
      case Biome.basaltWoods || Biome.hotSprings:
        _addFlat(_PropKind.volcano, side, at, _between(6, 9));
        return _between(90, 140);
      default:
        return 20;
    }
  }

  double _addVolcanoKerb(int side, double at) {
    final roll = _random.nextDouble();
    switch (_biome(at)) {
      case Biome.ashField:
        _addFlat(
          roll < 0.35
              ? _PropKind.fence
              : roll < 0.6
              ? _PropKind.hotSpring
              : _PropKind.mossRock,
          side,
          at,
          0.15,
          size: roll >= 0.35 && roll < 0.6 ? 1 : 0.8,
        );
        return _between(12, 20);
      case Biome.lavaRiver || Biome.craterRim:
        _addFlat(
          roll < 0.6 ? _PropKind.basaltRock : _PropKind.mossRock,
          side,
          at,
          0.1,
          size: 0.8,
        );
        return _between(10, 18);
      case Biome.basaltWoods:
        _addFlat(
          roll < 0.5 ? _PropKind.basaltRock : _PropKind.mossRock,
          side,
          at,
          0.1 + _between(0, 0.6),
          size: 0.7,
        );
        return _between(9, 16);
      case Biome.hotSprings:
        _addFlat(
          roll < 0.45
              ? _PropKind.lanternPost
              : roll < 0.75
              ? _PropKind.hotSpring
              : _PropKind.mossRock,
          side,
          at,
          0.12,
          size: roll >= 0.45 && roll < 0.75 ? 1 : 0.8,
        );
        return _between(9, 15);
      default:
        return 12;
    }
  }

  double _addVolcanoTree(int side, double at) {
    final far = math.pow(_random.nextDouble(), 1.5).toDouble() * 6;
    switch (_biome(at)) {
      case Biome.basaltWoods:
        _addFlat(_PropKind.birch, side, at, 0.4 + far);
        return _between(2.5, 5);
      case Biome.ashField || Biome.hotSprings:
        _addFlat(_PropKind.birch, side, at, 1 + far);
        return _between(5, 10);
      case Biome.lavaRiver || Biome.craterRim:
        _addFlat(
          _random.nextDouble() < 0.6 ? _PropKind.birch : _PropKind.basaltRock,
          side,
          at,
          1.5 + far,
        );
        return _between(9, 16);
      case Biome.snowballGully || Biome.lanternCanyon:
        // On top of the walls.
        _addFlat(_PropKind.birch, side, at, 3.6 + far * 0.6, raise: 14);
        return _between(10, 18);
      default:
        return 10;
    }
  }

  double _addBridge(double at) {
    if (_biome(at) != Biome.lanternCanyon ||
        _biome(at + 30) != Biome.lanternCanyon) {
      return 15;
    }
    final edge = game.perspective.course.halfWidth(at);
    final span = 2 * (edge + _wallSetback + 1.2);
    _props.add(
      _Prop(
        kind: _PropKind.bridge,
        distance: at,
        lateral: 0,
        width: span * GameTuning.designPerLateral,
        mirrored: _random.nextBool(),
        raise: GameTuning.bridgeHeight,
      ),
    );
    return _between(110, 130);
  }
}
