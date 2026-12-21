import 'dart:math' as math;

import 'game_tuning.dart';

/// Momentum and jumps of a sled, without any drawing.
class SledMotion {
  /// km/h above (or, after a climb, below) the normal speed.
  double boost = 0;

  /// Height above the snow in design units, and speed upwards.
  double height = 0;
  double verticalSpeed = 0;
  bool airborne = false;

  /// Pull of this flight. Aimed jumps change it, landing sets it back.
  double gravity = GameTuning.gravity;

  /// Rising snow also lifts the sled, so that it never cuts the jump short.
  bool _liftedBySnow = false;
  double _lastGroundRate = 0;

  /// Seconds since take-off.
  double airTime = 0;

  void reset() {
    boost = 0;
    height = 0;
    verticalSpeed = 0;
    airborne = false;
    gravity = GameTuning.gravity;
    airTime = 0;
    _liftedBySnow = false;
    _lastGroundRate = 0;
  }

  double speed(double cruiseKmh) =>
      math.max(GameTuning.minSpeedKmh, cruiseKmh + boost);

  /// Pickups top the boost up to a limit, but never cut a stronger one.
  void addBoost(double kmh) => boost = math.max(
    boost,
    math.min(boost + kmh, GameTuning.maxPickupBoostKmh),
  );

  /// Gains speed downhill and on ice, loses it uphill, and drifts back to
  /// normal. [slope] is positive uphill.
  void glide(
    double dt, {
    required double slope,
    required bool onIce,
    required double fadeSeconds,
  }) {
    if (!airborne) {
      boost -= slope * GameTuning.slopePull * dt;
      if (onIce) boost += GameTuning.iceGain * dt;
    }
    final fade = boost < 0
        ? GameTuning.climbRecovery
        : fadeSeconds *
              (airborne
                  ? GameTuning.airGlide
                  : onIce
                  ? GameTuning.iceGlide
                  : 1);
    boost = (boost * math.exp(-dt / fade)).clamp(
      -GameTuning.maxSlowdownKmh,
      GameTuning.maxBoostKmh,
    );
  }

  /// On the snow, or only just lifted off by a bump.
  bool get canJump => !airborne || height < 12;

  /// Jumps up, on top of the movement the hill already gives. With
  /// [sameEverywhere] the jump is never lower than on flat snow, so that it
  /// always clears an obstacle. With [always] it also works a bit above the
  /// snow.
  void takeOff(
    double speed, {
    bool sameEverywhere = false,
    bool always = false,
  }) {
    if (!canJump && !always) return;
    // After a bump the sled may be falling towards the snow.
    verticalSpeed = math.max(verticalSpeed, _lastGroundRate);
    airborne = true;
    airTime = 0;
    _liftedBySnow = sameEverywhere;
    verticalSpeed += speed;
  }

  /// Falls back to the snow at once. Does nothing on the snow.
  void dive() {
    if (!airborne) return;
    _liftedBySnow = false;
    verticalSpeed = math.min(
      verticalSpeed,
      _lastGroundRate - GameTuning.diveSpeed,
    );
    gravity = math.max(gravity, GameTuning.diveGravity);
  }

  /// Sets the gravity so that the sled comes down after [seconds] on snow that
  /// is [rise] design units higher than the snow below it now.
  void aim({required double seconds, required double rise}) {
    if (!airborne || seconds < 0.1) return;
    gravity =
        (2 * (verticalSpeed * seconds + height - rise)) / (seconds * seconds);
    gravity = gravity.clamp(
      GameTuning.minAimedGravity,
      GameTuning.maxAimedGravity,
    );
  }

  /// Moves up and down. [groundRate] is how fast the snow below rises, in
  /// design units per second. Returns the impact speed when landing.
  double? fly(double dt, {required double groundRate}) {
    final rising = groundRate - _lastGroundRate;
    _lastGroundRate = groundRate;
    if (!airborne) {
      final falling = verticalSpeed - gravity * dt;
      // Over a crest at speed, the snow falls away faster than the sled.
      if (falling <= groundRate + 2) {
        verticalSpeed = groundRate;
        return null;
      }
      airborne = true;
      airTime = 0;
      _liftedBySnow = false;
    } else if (_liftedBySnow && rising > 0) {
      verticalSpeed += rising;
    }
    airTime += dt;
    // The exact path of a throw, whatever the frame rate.
    height += (verticalSpeed - groundRate) * dt - gravity * dt * dt / 2;
    verticalSpeed -= gravity * dt;
    if (height > 0 || verticalSpeed > groundRate) return null;
    final impact = groundRate - verticalSpeed;
    height = 0;
    airborne = false;
    gravity = GameTuning.gravity;
    verticalSpeed = groundRate;
    return impact;
  }
}

/// Moves [current] towards [target] like a damped spring that never
/// overshoots, as Unity's `Mathf.SmoothDamp` does. [velocity] is the speed of
/// the last call; keep the returned one for the next.
({double value, double velocity}) smoothDamp(
  double current,
  double target,
  double velocity,
  double smoothTime,
  double dt,
) {
  final time = math.max(0.0001, smoothTime);
  final omega = 2 / time;
  final x = omega * dt;
  final decay = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x);
  final change = current - target;
  final temp = (velocity + omega * change) * dt;
  var newVelocity = (velocity - omega * temp) * decay;
  var value = target + (change + temp) * decay;
  if ((target - current > 0) == (value > target)) {
    value = target;
    newVelocity = 0;
  }
  return (value: value, velocity: newVelocity);
}
