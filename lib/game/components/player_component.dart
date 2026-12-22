import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/evolution_stage.dart';
import '../../models/player_profile.dart';
import '../../services/game_feedback.dart';
import '../game_sprites.dart';
import '../game_tuning.dart';
import '../sled_motion.dart';
import 'boost_pad_component.dart';
import 'collectible_component.dart';
import 'obstacle_component.dart';
import 'racer_component.dart';
import 'ramp_component.dart';
import 'track_entity.dart';

class PlayerComponent extends RacerComponent {
  int coins = 0;
  int crystals = 0;

  /// Seconds in the air on big jumps in this run, and in the current jump.
  double totalAirTime = 0;
  double currentAirTime = 0;

  /// Screen offset while held back in the slingshot.
  final Vector2 pull = Vector2.zero();

  /// The floating stick, -1 (left) to 1 (right), set by the touch controls.
  double stick = 0;

  /// Angle to the track in radians, positive to the right. The sled goes
  /// the way it points.
  @override
  double heading = 0;

  double _turnRate = 0;
  double _turnRateSpeed = 0;
  double _sideways = 0;

  /// A push aside by a car or house, lateral units per second.
  double _shove = 0;

  /// A place across the slope to steer to by itself, instead of the stick.
  /// Used by tests and simulations; a finger on the stick ends it.
  double? _aimAt;
  double _stumbleLeft = 0;
  double? _visualScale;
  bool _hopping = false;
  bool _onBank = false;

  /// On the lava of stage 4 now. It hurts once for each time in.
  bool _inLava = false;

  /// Distance where the current jump must end, if its ramp has a plan.
  double? _landAt;
  double _sinceLanding = double.infinity;
  double _landingStrength = 0;

  PlayerProfile get _profile => game.racingProfile;

  EvolutionStage get _creature => _profile.stage;

  @override
  String get creatureArt => matchRacer?.look.sheet ?? _creature.spritePath;

  @override
  ({Offset knot, Offset tip}) get scarf => _creature.scarf;

  @override
  Pose? get pose =>
      matchRacer != null || _creature.hasPoses ? _choosePose() : null;

  Pose _choosePose() {
    if (isStumbling) return Pose.hit;
    if (isAirborne && jumpHeight > 8) {
      return motion.airTime < 0.12 ? Pose.stand : Pose.air;
    }
    if (_sinceLanding < 0.22 && _landingStrength > 0.25) return Pose.land;
    final boosts = game.isRunning && boost > GameTuning.boostPoseFrom;
    return boosts && !isLeaning ? Pose.boost : restingPose;
  }

  @override
  double get bodyScale =>
      matchRacer == null ? _profile.bodyScale : GameTuning.friendsBodyScale;

  /// The sled gets a new look every four upgrade levels.
  @override
  String get sledArt =>
      matchRacer?.sledArt ??
      Art.sleds[math.min((_profile.sledLevel - 1) ~/ 4, Art.sleds.length - 1)];

  bool get isStumbling => _stumbleLeft > 0;
  bool get isAirborne => motion.airborne;

  /// Speed across the slope, in lateral units per second.
  double get sideways => _sideways;

  /// Turning speed in radians per second.
  double get turnRate => _turnRate;

  bool get isOnIce =>
      !isAirborne && game.perspective.course.isIce(travelled, lateral);

  /// 0..1, relative to a full-power launch.
  double get boost => (motion.boost / _profile.launchBoostKmh).clamp(0.0, 1.0);

  @override
  double get speedKmh {
    final stumble = lerpDouble(
      1,
      GameTuning.stumbleSpeedFactor,
      _stumbleLeft / _profile.stumbleSeconds,
    )!;
    return motion.speed(_profile.cruiseSpeedKmh) * stumble;
  }

  /// [lateral] is the place at the start line.
  void reset({double lateral = 0}) {
    resetPose();
    travelled = 0;
    this.lateral = lateral;
    coins = 0;
    crystals = 0;
    totalAirTime = 0;
    currentAirTime = 0;
    pull.setZero();
    stick = 0;
    heading = 0;
    _turnRate = 0;
    _turnRateSpeed = 0;
    _sideways = 0;
    _shove = 0;
    _aimAt = null;
    _stumbleLeft = 0;
    _hopping = false;
    _onBank = false;
    _inLava = false;
    _landAt = null;
    _sinceLanding = double.infinity;
    _landingStrength = 0;
  }

  /// Leaves the slingshot. [power] is 0..1, [aim] is -1 (left) to 1 (right).
  void launch({required double power, required double aim}) {
    motion.boost = _profile.launchBoostKmh * power;
    heading = aim * GameTuning.launchAimHeading;
    kickSquash(2.5);
  }

  bool get _isWalled =>
      game.perspective.course.layout?.sectionAt(travelled).isWalled ?? false;

  /// Steers by itself to a place across the slope, at most a bit up the
  /// bank, as a player with the stick would. For tests and simulations.
  void steerTo(double target) {
    final limit = _edge + GameTuning.bankRide;
    _aimAt = target.clamp(-limit, limit);
  }

  void steerBy(double lateralDelta) =>
      steerTo((_aimAt ?? lateral) + lateralDelta);

  /// A finger took the stick: no more steering by itself.
  void takeStick() => _aimAt = null;

  double get _edge => game.perspective.course.halfWidth(travelled);

  /// The player's own jump. Does nothing in the air or right after landing.
  void hop() {
    if (!motion.canJump) return;
    if (!isAirborne && _sinceLanding < GameTuning.hopRest) return;
    _hopping = true;
    motion.takeOff(GameTuning.hopTakeOff, sameEverywhere: true);
    kickSquash(3);
    game.playerSpray.burst(14);
  }

  /// Swipe down: back to the snow at once, also out of a ramp's flight.
  void dive() {
    if (!isAirborne) return;
    _landAt = null; // The ramp's plan would slow the fall again.
    motion.dive();
    kickSquash(2);
  }

  /// Advances the simulation. Only called while the race is running.
  void advance(double dt) {
    final slope = game.perspective.course.slope(travelled);
    final onIce = isOnIce;
    motion.glide(
      dt,
      slope: slope,
      onIce: onIce,
      fadeSeconds: _profile.boostFadeSeconds,
    );
    final from = travelled;
    final metresPerSecond = speedKmh * GameTuning.worldSpeedPerKmh;
    // A line across the slope covers less of the track.
    travelled += metresPerSecond * math.cos(heading) * dt;
    _stumbleLeft = math.max(0, _stumbleLeft - dt);
    pull.scale(math.exp(-18 * dt)); // Snaps forward out of the slingshot.

    _steer(dt, onIce: onIce);
    _moveUpAndDown(dt, slope * metresPerSecond * GameTuning.designPerMetreUp);
    // The body leans with the turning, not with the stick.
    animate(dt, sideways: 2 * _turnRate / GameTuning.maxTurnRate);
    _touchThings(from);
    _touchLava();
  }

  /// Stage 4: a sled that comes down on the lava river, or drives into it
  /// past the ramp, is hurt.
  void _touchLava() {
    final inLava =
        jumpHeight < GameTuning.groundClearance &&
        game.perspective.course.isLava(travelled);
    if (inLava && !_inLava) {
      knockedDown(1, sound: Sfx.hit);
      motion.takeOff(GameTuning.hopTakeOff * 0.6, always: true);
    }
    _inLava = inLava;
  }

  /// A full or partial stumble: slower for a while, with a shake, a sound
  /// and a vibration. [severity] is 0..1.
  void knockedDown(double severity, {required Sfx sound}) {
    _stumbleLeft = math.max(_stumbleLeft, _profile.stumbleSeconds * severity);
    showHit(severity);
    game.perspective.shake(GameTuning.hitShake * severity);
    game.playerSpray.burst(30);
    game.feedback
      ..play(sound)
      ..buzz(severity >= 0.85 ? Buzz.heavy : Buzz.medium);
  }

  /// Something big rolled into the sled at [from] (lateral units), [gap]
  /// wide from its middle: a full stumble and a push out of its way.
  void runOver({required double from, required double gap}) {
    knockedDown(1, sound: Sfx.crunch);
    final side = lateral < from ? -1 : 1;
    final nearer = from + side * (gap + touchHalfWidth + 0.1);
    final to = nearer.abs() <= _edge ? nearer : from - side * gap;
    _shove = (to - lateral) * GameTuning.shoveFade;
    _sideways = 0;
    heading = 0;
    _turnRate = 0;
    if (_aimAt != null) _aimAt = to;
  }

  /// The stick turns the sled; the sled goes the way it points, as fast
  /// across the slope as its angle and speed give, once the snow grips.
  void _steer(double dt, {required bool onIce}) {
    final speed = speedKmh;
    // Across the slope the sled is quicker than along it (see
    // GameTuning.crossSpeedPerKmh), so that steering answers at once.
    final crossSpeed = speed * GameTuning.crossSpeedPerKmh;
    final input = _aimAt == null ? stick : _autoStick(crossSpeed);

    // 1. Turning speed, softly following the stick; little in the air.
    final fast = ((speed - 40) / 60).clamp(0.0, 1.0);
    final limit = lerpDouble(
      GameTuning.maxHeadingSlow,
      GameTuning.maxHeadingFast,
      fast,
    )!;
    var wantedTurn =
        input * GameTuning.maxTurnRate * (isAirborne ? GameTuning.airSteer : 1);
    if (speed < GameTuning.minSteerKmh) wantedTurn = 0;
    // Turns more slowly near the largest angle, so it never hits it hard.
    if (wantedTurn * heading > 0) {
      final share = (heading / limit).abs().clamp(0.0, 1.0);
      wantedTurn *= 1 - share * share;
    }
    final turn = smoothDamp(
      _turnRate,
      wantedTurn,
      _turnRateSpeed,
      GameTuning.turnSmoothTime,
      dt,
    );
    _turnRate = turn.value;
    _turnRateSpeed = turn.velocity;

    // 2. Angle: turns, and slowly comes back down the slope by itself.
    heading += _turnRate * dt;
    final back = input.abs() < 0.05
        ? GameTuning.fallLineReturn
        : GameTuning.fallLineReturnSteering;
    heading *= math.exp(-back * dt);

    // The half-pipe wall turns the sled back to the slope.
    final edge = _edge;
    final wallFrom = edge - 0.05;
    final over = lateral.abs() - wallFrom;
    if (over > 0) heading -= lateral.sign * GameTuning.bankTurn * over * dt;
    heading = heading.clamp(-limit, limit);

    final onBank = lateral.abs() > wallFrom;
    final isWall = _isWalled;
    final hardHit = isWall ? GameTuning.wallHardHit : GameTuning.bankHardHit;
    if (onBank && !_onBank && _sideways.abs() > hardHit) {
      motion.boost -= isWall
          ? GameTuning.wallHitLossKmh
          : GameTuning.bankHitLossKmh;
      if (isWall) showHit(0.5);
      game.perspective.shake(GameTuning.hitShake * 0.5);
      game.feedback
        ..play(Sfx.bump, volume: isWall ? 1 : 0.7)
        ..buzz(Buzz.light);
      game.playerSpray.burst(16);
      kickSquash(-2);
    }
    _onBank = onBank;

    // 3. Speed across the slope follows the angle; on ice only slowly.
    final wanted = math.sin(heading) * crossSpeed / GameTuning.metresPerLateral;
    final grip = isAirborne
        ? GameTuning.airGrip
        : onIce
        ? GameTuning.iceGrip
        : GameTuning.snowGrip;
    _sideways += (wanted - _sideways) * (1 - math.exp(-grip * dt));
    lateral += (_sideways + _shove) * dt;
    _shove *= math.exp(-GameTuning.shoveFade * dt);
    final wall = edge + GameTuning.bankRide;
    if (lateral.abs() > wall) {
      // Against the wall: nothing more pushes outwards, so nothing jitters.
      final side = lateral.sign;
      lateral = side * wall;
      if (_sideways * side > 0) _sideways = 0;
      if (heading * side > 0) heading = 0;
      if (_turnRate * side > 0) _turnRate = 0;
      _shove = 0;
    }
  }

  /// The stick a player would hold to get to [_aimAt].
  double _autoStick(double crossSpeed) {
    final across = ((_aimAt! - lateral) * 5).clamp(-6.0, 6.0);
    final sine =
        (across * GameTuning.metresPerLateral / math.max(crossSpeed, 1)).clamp(
          -0.9,
          0.9,
        );
    final wantedHeading = math.asin(sine);
    return ((wantedHeading - heading) * 8 - _turnRate * 0.3).clamp(-1.0, 1.0);
  }

  /// [groundRate] is how fast the snow rises under the sled.
  void _moveUpAndDown(double dt, double groundRate) {
    _sinceLanding += dt;
    _aimJump();
    final impact = motion.fly(dt, groundRate: groundRate);
    if (isAirborne && !_hopping) {
      // Short hops over bumps do not count; a long one counts from take-off.
      final counted = currentAirTime >= GameTuning.airTimeFrom;
      final before = counted ? currentAirTime : 0.0;
      currentAirTime = motion.airTime;
      if (currentAirTime >= GameTuning.airTimeFrom) {
        totalAirTime += currentAirTime - before;
      }
    }
    if (impact == null) return;
    currentAirTime = 0;
    _hopping = false;
    _landAt = null;
    _sinceLanding = 0;
    final strength = (impact / 900).clamp(0.0, 1.0);
    _landingStrength = strength;
    kickSquash(-7 * strength);
    if (impact > 150) {
      game.playerSpray.burst((10 + 30 * strength).round());
      game.feedback.play(Sfx.land, volume: 0.4 + 0.6 * strength);
    }
    if (impact > GameTuning.hardLanding) {
      game.perspective.shake(GameTuning.landingShake * (0.4 + strength));
      game.feedback.buzz(Buzz.medium);
    }
  }

  /// Keeps a planned jump on its way to the landing place, also when the speed
  /// changes during the flight.
  void _aimJump() {
    final landAt = _landAt;
    if (landAt == null || !isAirborne) return;
    final course = game.perspective.course;
    motion.aim(
      seconds: (landAt - travelled) / (speedKmh * GameTuning.worldSpeedPerKmh),
      rise:
          (course.height(landAt) - course.height(travelled)) *
          GameTuning.designPerMetreUp,
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isRunning) animate(dt, sideways: 0);
    updatePose(dt);
    // Grows smoothly when GROW is bought in the menu.
    final targetScale = bodyScale;
    final scale = _visualScale ?? targetScale;
    _visualScale = scale + (targetScale - scale) * (1 - math.exp(-6 * dt));
    placeOnTrack(
      game.perspective,
      lateral: lateral,
      depth: 0,
      sizeFactor: _visualScale!,
    );
    position.add(pull);
  }

  /// Checks everything passed since [from]. This happens in track space, so it
  /// does not depend on the camera.
  void _touchThings(double from) {
    for (final other in game.track.entities) {
      if (other.isRemoving || jumpHeight > other.clearance) continue;
      if (other.touches(
        from: from,
        to: travelled,
        atLateral: lateral,
        racerHalfWidth: touchHalfWidth,
      )) {
        _touch(other);
      }
    }
  }

  void _touch(TrackEntity other) {
    switch (other) {
      case CollectibleComponent():
        if (other.wasTaken) return;
        other.wasTaken = true;
        switch (other.kind) {
          case CollectibleKind.crystal:
            crystals++;
            motion.addBoost(GameTuning.crystalBoostKmh);
            game.feedback
              ..play(Sfx.crystal)
              ..buzz(Buzz.light);
          case CollectibleKind.coin:
            coins++;
            game.feedback.play(Sfx.coin);
        }
        other.removeFromParent();
      case ObstacleComponent():
        _hit(other);
      case BoostPadComponent():
        if (other.wasUsed) return;
        other.wasUsed = true;
        motion.addBoost(GameTuning.rampBoostKmh);
        kickSquash(3);
        game.feedback
          ..play(Sfx.ramp, volume: 0.8)
          ..buzz(Buzz.light);
      case RampComponent():
        // A fast sled may still hang in the air from the bump before. It must
        // not miss a planned jump.
        final plan = other.plan;
        if (other.wasUsed || (plan == null && !motion.canJump)) return;
        other.wasUsed = true;
        _hopping = false;
        if (plan != null) _landAt = other.trackDistance + plan.flight;
        motion.takeOff(GameTuning.rampTakeOff, always: plan != null);
        motion.addBoost(GameTuning.rampBoostKmh);
        kickSquash(4);
        game.feedback
          ..play(Sfx.ramp)
          ..buzz(Buzz.light);
        game.playerSpray.burst(18);
    }
  }

  void _hit(ObstacleComponent obstacle) {
    if (obstacle.wasHit) return;
    obstacle.wasHit = true;
    final severity = obstacle.kind.severity;
    final kind = obstacle.kind;
    knockedDown(
      severity,
      sound: kind.breaks
          ? Sfx.crunch
          : severity < 0.5
          ? Sfx.bump
          : Sfx.hit,
    );
    if (obstacle.kind.breaks) obstacle.removeFromParent();
    if (obstacle.kind.isBig) _slideOff(obstacle);
  }

  /// Leads the sled around something too big to drive through, on the nearer
  /// side unless there is no room.
  void _slideOff(ObstacleComponent obstacle) {
    final gap = obstacle.halfWidth + touchHalfWidth + 0.1;
    final side = lateral < obstacle.lateral ? -1 : 1;
    final nearer = obstacle.lateral + side * gap;
    final to = nearer.abs() <= _edge ? nearer : obstacle.lateral - side * gap;
    // A push that fades out exactly at that place.
    _shove = (to - lateral) * GameTuning.shoveFade;
    _sideways = 0;
    heading = 0;
    _turnRate = 0;
    if (_aimAt != null) _aimAt = to;
  }
}
