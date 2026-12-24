part of 'scenery_component.dart';

/// What stands beside the way in stage 6. Positions are in lateral units past
/// the edge of the track. Looks only: nothing here can be touched, so it may
/// use the scenery's own random numbers.
extension on SceneryComponent {
  static const double _canyonSetback = 0.5;
  static const double _caveSetback = 0.9;
  static const double _farSetback = 8;

  /// Metres from the start of their section to the cave arches (the first
  /// is the way in, the last the way out) and to the temple gates. Kept away
  /// from the ramps of those sections.
  static const List<double> _arches = [0, 95, 190, 290, 392];
  static const List<double> _gates = [30, 230];

  /// Share of the arch's and the gate's picture between their pillars at
  /// the snow.
  static const double _archOpening = 0.27;
  static const double _gateOpening = 0.34;

  bool _fillShrine(double end) {
    final before = _props.length;
    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1 : 1;
      while (_nextWall[i] < end) {
        _nextWall[i] += _addShrineWall(side, _nextWall[i]);
      }
      while (_nextCliff[i] < end) {
        _nextCliff[i] += _addShrineFar(side, _nextCliff[i]);
      }
      while (_nextKerb[i] < end) {
        _nextKerb[i] += _addShrineKerb(side, _nextKerb[i]);
      }
      while (_nextTree[i] < end) {
        _nextTree[i] += _addShrineTree(side, _nextTree[i]);
      }
    }
    final spans = _shrineSpans();
    while (_spansBuilt < spans.length && spans[_spansBuilt].at < end) {
      final (:at, :kind) = spans[_spansBuilt++];
      _addSpan(kind, at);
    }
    return _props.length > before;
  }

  /// The arches and gates in the order of the way.
  List<({double at, _PropKind kind})> _shrineSpans() {
    final result = <({double at, _PropKind kind})>[];
    var start = 0.0;
    for (final section in game.perspective.course.layout!.sections) {
      final (offsets, kind) = switch (section.biome) {
        Biome.iceCave => (_arches, _PropKind.caveArch),
        Biome.templeApproach => (_gates, _PropKind.templeGate),
        _ => (const <double>[], _PropKind.caveArch),
      };
      for (final at in offsets) {
        result.add((at: start + at, kind: kind));
      }
      start += section.length;
    }
    return result;
  }

  /// One picture over the whole way, its pillars just past both edges.
  void _addSpan(_PropKind kind, double at) {
    final edge = game.perspective.course.halfWidth(at);
    final opening = kind == _PropKind.caveArch ? _archOpening : _gateOpening;
    final width = 2 * (edge + 0.45) / opening;
    _props.add(
      _Prop(
        kind: kind,
        distance: at,
        lateral: 0,
        width: width * GameTuning.designPerLateral,
        mirrored: kind == _PropKind.caveArch && _random.nextBool(),
      ),
    );
  }

  double _addShrineWall(int side, double at) {
    switch (_biome(at)) {
      case Biome.crateCanyon:
        _addBox(
          _BoxKind.shrineIce,
          side,
          at,
          _canyonSetback + _between(0, 0.4),
        );
        return _BoxKind.shrineIce.length;
      case Biome.iceCave:
        _addBox(_BoxKind.caveRock, side, at, _caveSetback + _between(0, 0.2));
        return _BoxKind.caveRock.length;
      case Biome.caveDrop || Biome.longDescent:
        _addBox(_BoxKind.shrineIce, side, at, 2.5 + _between(0, 1.5));
        return _BoxKind.shrineIce.length + _between(0, 10);
      default:
        return 8;
    }
  }

  /// Ice cliffs frame the open parts, further out.
  double _addShrineFar(int side, double at) {
    switch (_biome(at)) {
      case Biome.graveField || Biome.goldenWoods || Biome.templeApproach:
        _addBox(_BoxKind.shrineIceFar, side, at, _farSetback + _between(0, 2));
        return _BoxKind.shrineIceFar.length + _between(0, 6);
      default:
        return 10;
    }
  }

  double _addShrineKerb(int side, double at) {
    final roll = _random.nextDouble();
    switch (_biome(at)) {
      case Biome.crateCanyon:
        _addFlat(
          roll < 0.55
              ? _PropKind.crateStack
              : roll < 0.85
              ? _PropKind.snowPile
              : _PropKind.woodSign,
          side,
          at,
          0.08,
          size: roll < 0.55 ? _between(0.8, 1.1) : 1,
        );
        return _between(8, 14);
      case Biome.graveField:
        _addFlat(
          roll < 0.6
              ? _PropKind.gravestone
              : roll < 0.75
              ? _PropKind.well
              : roll < 0.88
              ? _PropKind.brazier
              : _PropKind.woodSign,
          side,
          at,
          0.1 + _between(0, 0.8),
        );
        return _between(6, 11);
      case Biome.caveDrop || Biome.longDescent:
        _addFlat(
          roll < 0.55 ? _PropKind.stalagmite : _PropKind.snowPile,
          side,
          at,
          0.1 + _between(0, 0.5),
          size: _between(0.8, 1.2),
        );
        return _between(10, 16);
      case Biome.iceCave:
        // Statues watch over the way, with stalagmites between them.
        _addFlat(
          roll < 0.45 ? _PropKind.spiritStatue : _PropKind.stalagmite,
          side,
          at,
          0.08,
          size: roll < 0.45 ? 1 : _between(0.7, 1.1),
        );
        return _between(14, 22);
      case Biome.goldenWoods:
        _addFlat(
          roll < 0.4
              ? _PropKind.gravestone
              : roll < 0.75
              ? _PropKind.snowPile
              : _PropKind.well,
          side,
          at,
          0.15,
        );
        return _between(12, 20);
      case Biome.templeApproach:
        // Lions and braziers line the way to the temple.
        _addFlat(
          roll < 0.5 ? _PropKind.guardianLion : _PropKind.brazier,
          side,
          at,
          0.1,
        );
        return _between(9, 13);
      default:
        return 12;
    }
  }

  double _addShrineTree(int side, double at) {
    final far = math.pow(_random.nextDouble(), 1.5).toDouble() * 6;
    switch (_biome(at)) {
      case Biome.goldenWoods:
        _addFlat(_PropKind.goldenTree, side, at, 0.4 + far);
        return _between(2.5, 5);
      case Biome.graveField || Biome.templeApproach:
        _addFlat(_PropKind.goldenTree, side, at, 1.6 + far);
        return _between(7, 13);
      case Biome.caveDrop || Biome.longDescent:
        _addFlat(
          _random.nextDouble() < 0.7
              ? _PropKind.goldenTree
              : _PropKind.stalagmite,
          side,
          at,
          0.8 + far,
        );
        return _between(5, 10);
      default:
        return 10;
    }
  }
}
