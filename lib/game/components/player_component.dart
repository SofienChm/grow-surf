import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/evolution_stage.dart';
import '../../models/player_profile.dart';
import '../../services/game_feedback.dart';
import '../game_sprites.dart';
import '../game_tuning.dart';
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

  double _targetLateral = 0;
  double _sideways = 0;
  double _stumbleLeft = 0;
  double? _visualScale;
  bool _hopping = false;
  bool _onBank = false;

  /// Distance where the current jump must end, if its ramp has a plan.
  double? _landAt;
  double _sinceLanding = double.infinity;
  double _landingStrength = 0;

  PlayerProfile get _profile => game.racingProfile;

  EvolutionStage get _creature => matchRacer?.look.creature ?? _profile.stage;

  @override
  String get creatureArt => _creature.spritePath;

  @override
  ({Offset knot, Offset tip}) get scarf => _creature.scarf;

  @override
  Pose? get pose => _creature.hasPoses ? _choosePose() : null;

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
  String get sledArt => matchRacer != null
      ? Art.friendsSled
      : Art.sleds[math.min(
          (_profile.sledLevel - 1) ~/ 4,
          Art.sleds.length - 1,
        )];

  bool get isStumbling => _stumbleLeft > 0;
  bool get isAirborne => motion.airborne;

  /// Speed across the slope, in lateral units per second.
  double get sideways => _sideways;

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
    _targetLateral = lateral;
    heldDirection = 0;
    _sideways = 0;
    _stumbleLeft = 0;
    _hopping = false;
    _onBank = false;
    _landAt = null;
    _sinceLanding = double.infinity;
    _landingStrength = 0;
  }

  /// Leaves the slingshot. [power] is 0..1, [aim] is -1 (left) to 1 (right).
  void launch({required double power, required double aim}) {
    motion.boost = _profile.launchBoostKmh * power;
    steerBy(aim * GameTuning.launchAimLateral);
    kickSquash(2.5);
  }

  /// Steers to a side for as long as it is set: -1 is left, 1 is right.
  double heldDirection = 0;

  void _steerWhileHeld(double dt) {
    if (heldDirection == 0) return;
    final step =
        heldDirection *
        GameTuning.steerSpeed *
        game.settings.steering.value *
        dt;
    // Stops softly at the edge, but runs into the walls of stage 3.
    final limit = _isWalled ? _edge + GameTuning.bankRide : _edge - 0.05;
    final room = limit - _targetLateral * heldDirection.sign;
    if (room > 0) steerBy(heldDirection.sign * math.min(step.abs(), room));
  }

  bool get _isWalled =>
      game.perspective.course.layout?.sectionAt(travelled).isWalled ?? false;

  void steerBy(double lateralDelta) => steerTo(_targetLateral + lateralDelta);

  /// Heads for a place across the slope, at most a bit up the bank.
  void steerTo(double target) {
    final limit = _edge + GameTuning.bankRide;
    _targetLateral = target.clamp(-limit, limit);
  }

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
    travelled += metresPerSecond * dt;
    _stumbleLeft = math.max(0, _stumbleLeft - dt);
    pull.scale(math.exp(-18 * dt)); // Snaps forward out of the slingshot.

    _steer(dt, onIce: onIce);
    _moveUpAndDown(dt, slope * metresPerSecond * GameTuning.designPerMetreUp);
    animate(dt, sideways: _sideways);
    _touchThings(from);
  }

  void _steer(double dt, {required bool onIce}) {
    // Turns push towards the outside, harder at higher speed.
    final turn = game.perspective.course.curvature(travelled);
    if (!isAirborne) steerBy(-turn * speedKmh * GameTuning.turnDrift * dt);
    _steerWhileHeld(dt);

    // The half-pipe wall leads back to the slope.
    final edge = _edge;
    final wallFrom = edge - 0.05;
    final over = _targetLateral.abs() - wallFrom;
    if (over > 0) {
      _targetLateral -=
          _targetLateral.sign *
          over *
          (1 - math.exp(-GameTuning.bankStiffness * dt));
    }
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

    // Steering changes the sideways speed; on ice only slowly.
    final wanted = (_targetLateral - lateral) * GameTuning.steerResponsiveness;
    final grip = onIce ? GameTuning.iceGrip : GameTuning.snowGrip;
    _sideways += (wanted - _sideways) * (1 - math.exp(-grip * dt));
    lateral += _sideways * dt;
    final limit = edge + GameTuning.bankRide;
    if (lateral.abs() > limit) {
      lateral = lateral.sign * limit;
      _sideways = 0;
    }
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
    _stumbleLeft = math.max(_stumbleLeft, _profile.stumbleSeconds * severity);
    showHit(severity);
    game.perspective.shake(GameTuning.hitShake * severity);
    game.playerSpray.burst(30);
    final kind = obstacle.kind;
    game.feedback
      ..play(
        kind.breaks
            ? Sfx.crunch
            : severity < 0.5
            ? Sfx.bump
            : Sfx.hit,
      )
      ..buzz(severity >= 0.85 ? Buzz.heavy : Buzz.medium);
    if (obstacle.kind.breaks) obstacle.removeFromParent();
    if (obstacle.kind.isBig) _slideOff(obstacle);
  }

  /// Leads the sled around something too big to drive through, on the nearer
  /// side unless there is no room.
  void _slideOff(ObstacleComponent obstacle) {
    final gap = obstacle.halfWidth + touchHalfWidth + 0.1;
    final side = lateral < obstacle.lateral ? -1 : 1;
    final nearer = obstacle.lateral + side * gap;
    steerTo(nearer.abs() <= _edge ? nearer : obstacle.lateral - side * gap);
  }
}
