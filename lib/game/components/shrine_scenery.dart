part of 'scenery_component.dart';

/// What stands beside the way in stage 6: everything of the user's level 9
/// outside the way, at its own place (`shrine_level.dart`), and walls of ice
/// or rock behind it. Looks only.
extension on SceneryComponent {
  /// Share of the arch's and the gate's picture between their pillars at
  /// the snow.
  static const double _archOpening = 0.27;
  static const double _gateOpening = 0.34;

  /// Level 9's things look bigger next to its way than ours do.
  static const double _levelSize = 1.6;

  bool _fillShrine(double end) {
    final before = _props.length;
    const things = ShrineLevel.things;
    final course = game.perspective.course;
    while (_thingsPlaced < things.length && things[_thingsPlaced].$1 < end) {
      final (at, sideways, thing) = things[_thingsPlaced++];
      final inWay = sideways.abs() <= ShrineLevel.wayHalfWidth;
      if (thing == LevelThing.arch) {
        _addSpan(_PropKind.caveArch, at);
      } else if (thing == LevelThing.gate) {
        _addSpan(_PropKind.templeGate, at);
      } else if (!inWay && sideways.abs() < _wallMetres(at)) {
        final kind = _shrineProp(thing);
        if (kind != null) {
          _addLevelProp(kind, at, course.levelLateral(at, sideways));
        }
      }
    }
    for (var i = 0; i < 2; i++) {
      final side = i == 0 ? -1 : 1;
      while (_nextWall[i] < end) {
        _nextWall[i] += _addShrineWall(side, _nextWall[i]);
      }
    }
    return _props.length > before;
  }

  /// Metres from the middle of level 9's way to the ice or rock that closes
  /// it in. Things further out cannot be seen.
  double _wallMetres(double at) => switch (_biome(at)) {
    Biome.goldenStart => 30,
    Biome.rockCave => 40,
    Biome.crateCanyon => 45,
    _ => 72,
  };

  _PropKind? _shrineProp(LevelThing thing) => switch (thing) {
    LevelThing.tree => _PropKind.goldenTree,
    LevelThing.gravestone => _PropKind.gravestone,
    LevelThing.crate => _PropKind.crateStack,
    LevelThing.snowPile => _PropKind.snowPile,
    LevelThing.stalagmite => _PropKind.stalagmite,
    LevelThing.column => _PropKind.column,
    LevelThing.statue => _PropKind.spiritStatue,
    LevelThing.bowl => _PropKind.brazier,
    LevelThing.lion => _PropKind.guardianLion,
    LevelThing.well => _PropKind.well,
    LevelThing.barrier => _PropKind.woodSign,
    LevelThing.house => _PropKind.cabin,
    LevelThing.coin ||
    LevelThing.arch ||
    LevelThing.gate ||
    LevelThing.ramp => null,
  };

  void _addLevelProp(_PropKind kind, double at, double lateral) {
    _props.add(
      _Prop(
        kind: kind,
        distance: at,
        lateral: lateral,
        width: kind.width * _levelSize * _between(0.9, 1.1),
        // Lions and signs face the way.
        mirrored: switch (kind) {
          _PropKind.guardianLion || _PropKind.woodSign => lateral < 0,
          _ => _random.nextBool(),
        },
        variant: _random.nextInt(1 << 10),
      ),
    );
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

  /// Ice cliffs, and rock in the caves, at [_wallMetres].
  double _addShrineWall(int side, double at) {
    final course = game.perspective.course;
    final beyond =
        course.levelLateral(at, _wallMetres(at)) - course.halfWidth(at);
    final kind = switch (_biome(at)) {
      Biome.rockCave || Biome.iceCave => _BoxKind.caveRock,
      Biome.goldenStart || Biome.crateCanyon => _BoxKind.shrineIce,
      _ => _BoxKind.shrineIceFar,
    };
    _addBox(kind, side, at, beyond + _between(0, 0.4));
    return kind.length;
  }
}
