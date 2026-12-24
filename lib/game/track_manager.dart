import 'dart:math' as math;

import 'package:flame/components.dart';

import '../models/race_stage.dart';
import 'grow_surfers_game.dart';
import 'components/boost_pad_component.dart';
import 'components/collectible_component.dart';
import 'components/finish_gate_component.dart';
import 'components/obstacle_component.dart';
import 'components/ramp_component.dart';
import 'components/track_entity.dart';
import 'course.dart';
import 'game_tuning.dart';
import 'shrine_level.dart';
import 'stage_layout.dart';

/// Fills the track with rows of entities just inside the spawn depth.
class TrackManager extends Component with HasGameReference<GrowSurfersGame> {
  TrackManager({math.Random? random}) : _source = random ?? math.Random();

  /// Gives every race another track.
  final math.Random _source;

  /// Decides the things on the current track.
  late math.Random _random = _source;

  /// Coins pay nothing in a race with friends, so there are none.
  bool _hasCoins = true;

  int newSeed() => _source.nextInt(1 << 31);
  final List<TrackEntity> _entities = [];
  double _nextRow = GameTuning.firstRowDistance;
  int _nextRamp = 0;

  /// Stage 6: the next of [ShrineLevel.things] to look at.
  int _nextThing = 0;

  /// Stage 4: decides the side and weave of the giant snowball.
  double snowballPhase = 0;

  /// Stage 4: boost pads still to come, nearest first.
  final List<({double at, double lateral})> _pads = [];

  /// Lane of the pickups. It wanders over the slope and guides the player.
  int _trailLane = GameTuning.lanes.length ~/ 2;

  Iterable<TrackEntity> get entities => _entities;

  /// Lays out a new track. With a [seed] everything on it is the same each
  /// time and on every phone.
  void reset({
    RaceStage stage = RaceStage.slope,
    int? seed,
    bool hasCoins = true,
  }) {
    _random = seed == null ? _source : math.Random(seed);
    _hasCoins = hasCoins;
    for (final entity in _entities) {
      entity.removeFromParent();
    }
    _entities.clear();
    _nextRow = GameTuning.firstRowDistance;
    _nextRamp = 0;
    _nextThing = 0;
    _trailLane = GameTuning.lanes.length ~/ 2;
    game.perspective.course.generate(_random.nextInt(1 << 31), stage: stage);
    _spawn(FinishGateComponent(trackDistance: stage.raceLength));
    if (stage == RaceStage.volcano) {
      snowballPhase = _random.nextDouble() * 2 * math.pi;
    }
    _planPads();
  }

  /// Stage 4: one boost pad in each stretch of the lantern canyon that no
  /// ramp needs for its run-up or landing.
  void _planPads() {
    _pads.clear();
    final course = game.perspective.course;
    final layout = course.layout;
    if (layout == null) return;
    var from = 0.0;
    for (final section in layout.sections) {
      final end = from + section.length;
      if (section.biome == Biome.lanternCanyon) {
        final busy = [
          for (final plan in section.ramps)
            (
              from: from + plan.at - 45,
              to: from + plan.at + plan.flight + GameTuning.landingRoom,
            ),
        ];
        var start = from + 15;
        for (final stretch in [...busy, (from: end - 10, to: end)]) {
          if (stretch.from - start >= GameTuning.padLength + 6) {
            final at =
                start +
                _random.nextDouble() *
                    (stretch.from - start - GameTuning.padLength);
            final lane = (_random.nextInt(5) - 2) * 0.45;
            _pads.add((at: at, lateral: lane));
          }
          start = stretch.to;
        }
      }
      from = end;
    }
  }

  /// Replaces everything on the track and stops adding more. For tests.
  void useOnly(List<TrackEntity> entities) {
    for (final entity in _entities) {
      entity.removeFromParent();
    }
    _entities.clear();
    _nextRow = double.infinity;
    entities.forEach(_spawn);
  }

  /// Advances the simulation. Only called while the race is running.
  void advance() {
    _entities.removeWhere((entity) => entity.isRemoving || entity.isRemoved);
    final course = game.perspective.course;
    final horizon = game.player.travelled + course.theme.spawnDepth;
    // Keep the finish straight clear.
    final lastRow = course.raceLength - GameTuning.rowSpacing;
    while (_pads.isNotEmpty && _pads.first.at <= horizon) {
      final pad = _pads.removeAt(0);
      _spawn(BoostPadComponent(trackDistance: pad.at, lateral: pad.lateral));
    }
    if (course.stage == RaceStage.shrine) _spawnLevelThings(horizon);
    while (_nextRow <= horizon && _nextRow < lastRow) {
      final layout = course.layout;
      if (layout != null) {
        final section = layout.sectionAt(_nextRow);
        if (_spawnPlannedRamp(_nextRow + section.rowSpacing * 1.3)) continue;
        _spawnSectionRow(_nextRow, section);
        _nextRow += section.rowSpacing;
        continue;
      }
      // Cars are big, so the street stays clear for longer before a ramp.
      final rampRoom = GameTuning.rowSpacing * (_isStreet ? 1.3 : 0.5);
      if (!_spawnRampBefore(_nextRow + rampRoom)) {
        _isStreet ? _spawnStreetRow(_nextRow) : _spawnRow(_nextRow);
      }
      _nextRow += GameTuning.rowSpacing;
    }
  }

  bool get _isStreet => game.perspective.course.isStreet;

  /// Builds the next ramp of the course if it stands before [end]. The rows
  /// behind it stay away, so that there is room to fly.
  bool _spawnRampBefore(double end) {
    final ramps = game.perspective.course.ramps;
    if (_nextRamp >= ramps.length || ramps[_nextRamp].distance > end) {
      return false;
    }
    final ramp = ramps[_nextRamp++];
    final at = ramp.distance;
    _spawn(RampComponent(trackDistance: at, lateral: ramp.lateral));
    _spawnObstacle(
      _isStreet ? ObstacleKind.car : ObstacleKind.log,
      at + (_isStreet ? GameTuning.rampToCarGap : GameTuning.rampToObstacleGap),
      ramp.lateral,
    );
    for (final side in const [-0.6, 0.6]) {
      _spawnCollectible(CollectibleKind.crystal, at, ramp.lateral + side);
    }
    for (var i = 0; i < 2; i++) {
      _spawnCollectible(CollectibleKind.coin, at + 40 + i * 4, ramp.lateral);
    }
    _nextRow = math.max(_nextRow, at + 38);
    return true;
  }

  /// Stage 3: the next ramp, crystals that lead to it and coins behind the
  /// landing place. Nothing else stands where the sled may come down.
  bool _spawnPlannedRamp(double end) {
    final course = game.perspective.course;
    final ramps = course.ramps;
    if (_nextRamp >= ramps.length || ramps[_nextRamp].distance > end) {
      return false;
    }
    final ramp = ramps[_nextRamp++];
    final plan = ramp.plan!;
    final at = ramp.distance;
    _spawn(RampComponent(trackDistance: at, lateral: ramp.lateral, plan: plan));
    // Stage 6 has only what level 9 has.
    if (course.stage == RaceStage.shrine) return true;
    void pickup(CollectibleKind kind, double at) =>
        _spawnPickup(kind, at, ramp.lateral);
    for (final before in const [11.0, 7.0, 3.0]) {
      pickup(CollectibleKind.crystal, at - before);
    }
    if (!plan.isBig) {
      _spawn(
        ObstacleComponent(
          kind: switch (course.stage) {
            RaceStage.volcano => ObstacleKind.basalt,
            RaceStage.shrine => ObstacleKind.crateStack,
            _ => ObstacleKind.buriedCar,
          },
          trackDistance: at + GameTuning.rampToCarGap + 8,
          lateral: ramp.lateral,
          variant: _random.nextInt(1 << 10),
        ),
      );
    }
    final landing = at + plan.flight;
    for (var i = 0; i < 3; i++) {
      pickup(CollectibleKind.coin, landing + 8 + i * 4);
    }
    _nextRow = math.max(_nextRow, landing + GameTuning.landingRoom);
    return true;
  }

  void _spawnSectionRow(double at, StageSection section) {
    if (section.obstacles.isEmpty) return;
    _moveTrail();
    final trail = GameTuning.lanes[_trailLane];
    _spawnTrail(at, trail);
    if (_isEmptyRow) return;
    ObstacleKind any() =>
        section.obstacles[_random.nextInt(section.obstacles.length)];
    final kind = any();
    if (_random.nextDouble() < 0.35) {
      // In the way after the pickups.
      _spawnObstacle(kind, at + 11, trail.clamp(-1.6, 1.6));
      return;
    }
    _spawnObstacle(kind, at + 2, _streetLaneFor(kind, trail));
    if (_random.nextDouble() < GameTuning.secondObstacleChance) {
      final other = any();
      _spawnObstacle(other, at + 10, _streetLaneFor(other, trail));
    }
  }

  /// Stage 6: what level 9 has inside the way, up to [horizon], at its own
  /// place. Its coins are crystals here. The rest stands beside the way
  /// (see `shrine_scenery.dart`).
  void _spawnLevelThings(double horizon) {
    const things = ShrineLevel.things;
    final course = game.perspective.course;
    while (_nextThing < things.length && things[_nextThing].$1 <= horizon) {
      final (at, sideways, thing) = things[_nextThing++];
      if (sideways.abs() > ShrineLevel.wayHalfWidth) continue;
      final lateral = course.levelLateral(at, sideways);
      if (thing == LevelThing.coin) {
        _spawnPickup(CollectibleKind.crystal, at, lateral);
        continue;
      }
      final kind = levelObstacle(thing);
      if (kind == null) continue;
      _spawn(
        ObstacleComponent(
          kind: kind,
          trackDistance: at,
          lateral: lateral,
          mirrored: lateral > 0,
          variant: at.round(),
        ),
      );
    }
  }

  /// What a thing of level 9 is when it stands in the way. Null for those
  /// that never do, or that are not obstacles.
  static ObstacleKind? levelObstacle(LevelThing thing) => switch (thing) {
    LevelThing.tree => ObstacleKind.goldenTree,
    LevelThing.gravestone => ObstacleKind.gravestone,
    LevelThing.crate => ObstacleKind.crateStack,
    LevelThing.snowPile => ObstacleKind.snowPile,
    LevelThing.stalagmite || LevelThing.column => ObstacleKind.stalagmite,
    LevelThing.statue => ObstacleKind.spiritStatue,
    LevelThing.bowl => ObstacleKind.brazier,
    LevelThing.well => ObstacleKind.well,
    LevelThing.barrier => ObstacleKind.barrier,
    LevelThing.lion ||
    LevelThing.house ||
    LevelThing.coin ||
    LevelThing.arch ||
    LevelThing.gate ||
    LevelThing.ramp => null,
  };

  /// The [preferred] lane if it is clear, otherwise the closest clear one.
  double safestLane({
    required double from,
    required double lookAhead,
    required double preferred,
  }) {
    final blocked = {
      for (final entity in _entities)
        if ((entity is ObstacleComponent || entity is RampComponent) &&
            entity.trackDistance > from &&
            entity.trackDistance < from + lookAhead)
          entity,
    };
    bool isFree(double lane) => blocked.every(
      (entity) =>
          (entity.lateral - lane).abs() >
          math.max(0.42, entity.halfWidth + 0.18),
    );
    if (isFree(preferred)) return preferred;
    final clear = GameTuning.lanes.where(isFree);
    if (clear.isEmpty) return preferred;
    return clear.reduce(
      (a, b) => (a - preferred).abs() <= (b - preferred).abs() ? a : b,
    );
  }

  /// A row is a short line of pickups with one or two obstacles around it. The
  /// rest of the wide slope stays open.
  void _spawnRow(double at) {
    const lanes = GameTuning.lanes;
    _moveTrail();
    final trail = lanes[_trailLane];
    final beside = lanes[_trailLane + (_random.nextBool() ? 1 : -1)];
    final roll = _random.nextDouble();
    if (_isEmptyRow) {
      _spawnTrail(at, trail);
    } else if (roll < 0.4) {
      _spawnTrail(at, trail);
      _spawnObstacle(_anySolid(), at, beside);
      if (_random.nextDouble() < GameTuning.secondObstacleChance) {
        _spawnObstacle(_anyObstacle(), at + 6, _laneAwayFromTrail());
      }
    } else if (roll < 0.7) {
      // Something in the way after the pickups: steer around or jump.
      _spawnTrail(at, trail);
      _spawnObstacle(_anySolid(), at + 11, trail);
    } else {
      _spawnTrail(at, trail);
      _spawnObstacle(_anyObstacle(), at + 3, _laneAwayFromTrail());
    }
  }

  /// A row with only pickups. Draws from the track's random, like every
  /// choice here, so that all phones in a room get the same track.
  bool get _isEmptyRow => _random.nextDouble() < GameTuning.emptyRowShare;

  void _moveTrail() => _trailLane = (_trailLane + _random.nextInt(5) - 2).clamp(
    1,
    GameTuning.lanes.length - 2,
  );

  /// Stage 2: like [_spawnRow], but with cars, trucks and houses. They are
  /// wide, so they keep more distance from the pickups.
  void _spawnStreetRow(double at) {
    _moveTrail();
    final trail = GameTuning.lanes[_trailLane];
    _spawnTrail(at, trail);
    if (_isEmptyRow) return;
    final vehicle = _random.nextDouble() < 0.6
        ? ObstacleKind.car
        : ObstacleKind.truck;
    final roll = _random.nextDouble();
    if (roll < 0.2) {
      // A house sticks out into the street, across from the pickups.
      final side = trail > 0 ? -1 : 1;
      final kerb = game.perspective.course.halfWidth(at + 3);
      _spawn(
        ObstacleComponent(
          kind: ObstacleKind.cottage,
          trackDistance: at + 3,
          lateral: side * (kerb - GameTuning.houseInStreet),
          mirrored: side > 0,
        ),
      );
    } else if (roll < 0.5) {
      // In the way after the pickups. Leaves time to steer back.
      _spawnObstacle(vehicle, at + 11, trail.clamp(-1.6, 1.6));
      _nextRow += 6;
    } else {
      _spawnObstacle(vehicle, at + 2, _streetLaneFor(vehicle, trail));
      if (_random.nextDouble() < GameTuning.secondObstacleChance) {
        const small = ObstacleKind.smallOnStreet;
        final kind = small[_random.nextInt(small.length)];
        _spawnObstacle(kind, at + 10, _streetLaneFor(kind, trail));
      }
    }
  }

  /// A random lane with room for a sled between [kind] and the [trail].
  double _streetLaneFor(ObstacleKind kind, double trail) {
    final free = [
      for (final lane in GameTuning.lanes)
        if ((lane - trail).abs() >= kind.halfWidth + 0.4 &&
            (!kind.isBig || lane.abs() <= 1.6))
          lane,
    ];
    return free[_random.nextInt(free.length)];
  }

  void _spawnTrail(double at, double lateral) {
    _spawnCollectible(CollectibleKind.crystal, at, lateral);
    if (_random.nextDouble() < 0.4) return;
    _spawnCollectible(
      _random.nextDouble() < 0.4
          ? CollectibleKind.coin
          : CollectibleKind.crystal,
      at + 4,
      lateral,
    );
  }

  /// A random lane at least two lanes away from the pickups.
  double _laneAwayFromTrail() {
    final free = [
      for (var i = 0; i < GameTuning.lanes.length; i++)
        if ((i - _trailLane).abs() >= 2) GameTuning.lanes[i],
    ];
    return free[_random.nextInt(free.length)];
  }

  ObstacleKind _anyObstacle() =>
      ObstacleKind.onSlope[_random.nextInt(ObstacleKind.onSlope.length)];

  ObstacleKind _anySolid() {
    final kind = _anyObstacle();
    return kind == ObstacleKind.snowdrift ? ObstacleKind.rock : kind;
  }

  void _spawnObstacle(ObstacleKind kind, double at, double lateral) => _spawn(
    ObstacleComponent(
      kind: kind,
      trackDistance: at,
      lateral: _fit(lateral, at),
      mirrored: kind.isBig && _random.nextBool(),
      variant: at.round(),
    ),
  );

  /// Moves things closer together where the slope is narrow.
  double _fit(double lateral, double at) =>
      lateral *
      game.perspective.course.halfWidth(at) /
      GameTuning.slopeHalfWidth;

  void _spawnCollectible(CollectibleKind kind, double at, double lateral) =>
      _spawnPickup(kind, at, _fit(lateral, at));

  void _spawnPickup(CollectibleKind kind, double at, double lateral) {
    if (kind == CollectibleKind.coin && !_hasCoins) return;
    _spawn(
      CollectibleComponent(kind: kind, trackDistance: at, lateral: lateral),
    );
  }

  void _spawn(TrackEntity entity) {
    _entities.add(entity);
    game.world.add(entity);
  }
}
