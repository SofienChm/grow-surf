import 'dart:math' as math;
import 'dart:ui';

import '../../models/friends_match.dart';
import '../../models/friends_room.dart';
import '../game_tuning.dart';
import '../game_sprites.dart';
import 'racer_component.dart';

/// Another racer, driven by the game. In the stages it is the rival, who runs
/// at a steady pace. In a race with friends it has the same power as the
/// player and stands in for a real one. For a friend in a room it follows the
/// positions that the friend's phone sends.
class BotComponent extends RacerComponent {
  BotComponent() {
    reset(speedKmh: 0);
  }

  double _targetLateral = 0;
  double _speedKmh = 0;
  bool _inRace = true;

  /// Seconds the rival still waits in its slingshot after GO.
  double _waitLeft = 0;

  /// Where it returns to after an obstacle, so that the others do not all end
  /// up in the same lane.
  double? _homeLateral;

  /// Speed of a friend, from the last position received.
  double _remoteKmh = 0;

  /// A friend on another phone, not driven here.
  bool get isRemote => matchRacer?.id != null;

  RacerPing? get _ping => game.friends.pings[matchRacer?.id];

  /// A friend who gave up the race or lost the connection.
  bool get hasLeft {
    if (!isRemote) return false;
    if (_ping?.hasLeft ?? false) return true;
    final room = game.friends.room.value;
    return room == null || room.player(matchRacer?.id) == null;
  }

  /// Seconds from GO to the finish line, as the friend's phone measured it.
  double? get remoteFinishTime => isRemote ? _ping?.finishTime : null;

  @override
  bool get inRace => _inRace;

  @override
  String get creatureArt => matchRacer?.look.sheet ?? Art.rival;

  @override
  String get sledArt => matchRacer?.sledArt ?? Art.rivalSled;

  @override
  double get bodyScale =>
      matchRacer == null ? GameTuning.botScale : GameTuning.friendsBodyScale;

  @override
  double get speedKmh => isRemote
      ? _remoteKmh
      : matchRacer == null
      ? _speedKmh
      : motion.speed(_speedKmh);

  @override
  ({Offset knot, Offset tip}) get scarf => matchRacer == null
      ? (knot: const Offset(0.62, 0.56), tip: const Offset(0.83, 0.62))
      : Pose.sit.scarf;

  @override
  Pose? get pose {
    if (matchRacer == null) return null;
    if (motion.airborne && jumpHeight > 8) return Pose.air;
    final launch = FriendsMatch.equalPower.launchBoostKmh;
    final boosts =
        game.isRaceOn && motion.boost > launch * GameTuning.boostPoseFrom;
    return boosts && !isLeaning ? Pose.boost : restingPose;
  }

  double get depth => travelled - game.player.travelled;

  /// The rival of the stages, in its slingshot [GameTuning.botStartAhead]
  /// metres ahead. It leaves as late as it takes to ride that far, so that
  /// from then on it is where it would be after starting beside the player.
  void reset({required double speedKmh}) {
    _prepare(speedKmh, GameTuning.botStartLateral);
    matchRacer = null;
    _homeLateral = null;
    travelled = GameTuning.botStartAhead;
    _waitLeft = speedKmh <= 0
        ? 0
        : GameTuning.botStartAhead / (speedKmh * GameTuning.worldSpeedPerKmh);
  }

  /// Takes part in a race with friends, starting at [lateral].
  void join(
    MatchRacer racer, {
    required double lateral,
    required double extraKmh,
  }) {
    final cruise = FriendsMatch.equalPower.cruiseSpeedKmh + extraKmh;
    _prepare(cruise, lateral);
    matchRacer = racer;
    _homeLateral = lateral * 1.8; // Spreads out after the start.
  }

  /// Not needed in this race.
  void leave() {
    reset(speedKmh: 0);
    _inRace = false;
  }

  void _prepare(double speedKmh, double lateral) {
    _inRace = true;
    _speedKmh = speedKmh;
    _remoteKmh = 0;
    _waitLeft = 0;
    travelled = 0;
    this.lateral = lateral;
    _targetLateral = lateral;
    resetPose();
  }

  /// Leaves the slingshot in a race with friends.
  void launch() {
    motion.boost = FriendsMatch.equalPower.launchBoostKmh;
    kickSquash(2.5);
  }

  /// Advances the simulation. Only called while the race is running.
  void advance(double dt) {
    if (isRemote) {
      _follow(dt);
      return;
    }
    if (_waitLeft > 0) {
      _waitLeft -= dt;
      if (_waitLeft <= 0) kickSquash(2.5); // Leaves the slingshot.
      animate(dt, sideways: 0);
      return;
    }
    final metresPerSecond = speedKmh * GameTuning.worldSpeedPerKmh;
    if (matchRacer != null) {
      final slope = game.perspective.course.slope(travelled);
      motion.glide(
        dt,
        slope: slope,
        onIce: false,
        fadeSeconds: FriendsMatch.equalPower.boostFadeSeconds,
      );
      motion.fly(
        dt,
        groundRate: slope * metresPerSecond * GameTuning.designPerMetreUp,
      );
    }
    travelled += metresPerSecond * dt;
    _targetLateral = game.track.safestLane(
      from: travelled,
      lookAhead: GameTuning.botLookAhead,
      preferred: _homeLateral ?? _targetLateral,
    );
    final maxStep = GameTuning.botLateralSpeed * dt;
    final step = (_targetLateral - lateral).clamp(-maxStep, maxStep);
    lateral += step;
    animate(dt, sideways: step / dt);
  }

  /// Moves on at the friend's speed and eases towards where the friend
  /// really is, so that late or missing messages do not make it jump.
  void _follow(double dt) {
    final ping = _ping;
    if (ping == null) {
      animate(dt, sideways: 0);
      return;
    }
    _remoteKmh = ping.speedKmh;
    final metresPerSecond = _remoteKmh * GameTuning.worldSpeedPerKmh;
    final sentAt = ping.sentAt;
    final age = sentAt == null || ping.finishTime != null
        ? 0.0
        : ((game.friends.serverNow - sentAt) / 1000).clamp(0.0, 0.5);
    final target = ping.travelled + metresPerSecond * age;
    final moved = travelled + metresPerSecond * dt;
    final gap = target - moved;
    travelled = gap.abs() > GameTuning.remoteSnapGap
        ? target
        : moved + gap * math.min(1, dt * GameTuning.remoteCatchUp);
    final step =
        (ping.lateral - lateral) *
        math.min(1, dt * GameTuning.remoteSideCatchUp);
    lateral += step;
    motion
      ..height = ping.height
      ..airborne = ping.height > 0;
    animate(dt, sideways: step / dt);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isRaceOn) animate(dt, sideways: 0);
    updatePose(dt);
    isVisible =
        inRace &&
        !hasLeft &&
        depth > GameTuning.despawnDepth &&
        depth < game.perspective.theme.spawnDepth;
    if (isVisible) {
      placeOnTrack(
        game.perspective,
        lateral: lateral,
        depth: depth,
        sizeFactor: bodyScale,
      );
    }
  }
}
