import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import 'course.dart';
import 'game_tuning.dart';
import 'stage_theme.dart';

/// The chase camera. Maps track space (lateral, depth, height) to the screen.
///
/// Depth is measured in metres from the player: 0 is the player, positive is
/// ahead, negative is towards the viewer. The camera turns with the slope and
/// tilts with the hills, always a little late.
class Perspective {
  Perspective() {
    update(0);
  }

  final Course course = Course();

  double _width = 1;
  double _height = 1;
  double _travelled = 0;
  double _centre = 0;

  // Smoothed camera state.
  double _cameraLateral = 0;
  double _ground = 0;
  double _yaw = 0;
  double _travelYaw = 0;
  double _pitch = 0;
  double _kick = 0;
  double _boostKick = 0;
  double _roll = 0;
  double _shake = 0;
  double _clock = 0;

  /// How much this is a long jump, 0..1.
  double _air = 0;

  /// 1 right behind the sled in the slingshot, 0 at the normal distance.
  double _close = 1;

  // Derived from the state above in [_derive].
  double _focal = 1;
  double _lateralUnit = 1;
  double _horizonY = 0;
  double _playerY = 1;

  // What hills hide: for steps of [_clipStep] metres the scale, the height of
  // the snow and the highest point on screen so far.
  static const double _clipStep = 2;
  static final int _maxClipCount =
      ((GameTuning.cityDrawDepth - GameTuning.despawnDepth) / _clipStep)
          .ceil() +
      1;
  final Float64List _clipScale = Float64List(_maxClipCount);
  final Float64List _clipY = Float64List(_maxClipCount);
  final Float64List _clipTop = Float64List(_maxClipCount);
  int _clipCount = 1;

  /// The same as [_clipTop], for the flat ground beside a kerb. Nearly all
  /// buildings stand on it, so it is worth keeping.
  final Float64List _clipTopBeside = Float64List(_maxClipCount);
  double _bankBeside = 0;

  StageTheme get theme => course.theme;

  double get width => _width;
  double get height => _height;
  double get horizonY => _horizonY;
  double get playerY => _playerY;
  double get cameraLateral => _cameraLateral;
  double get travelled => _travelled;

  /// Direction of view, in lateral units per metre: the track's direction
  /// and, a little late, the way the sled goes. The backdrop slides by it.
  double get yaw => _yaw + _travelYaw;

  /// How strongly speed stretches the view, 0..1.
  double get kick => _kick;

  /// How far the camera has risen over the snow with a jump, in design units.
  double get cameraLift => theme.cameraFollowsJumps
      ? math.max(0, _ground - course.height(_travelled)) *
            GameTuning.designPerMetreUp
      : 0;

  /// Rotation of the whole picture, in radians.
  double get roll => _roll;

  /// Metres from the camera to the player.
  double get focal => _focal;

  /// Pixels per lateral unit at the player.
  double get lateralUnit => _lateralUnit;

  /// Pixels per design unit at the player.
  double get pixelScale => _lateralUnit / GameTuning.designPerLateral;

  /// Pixels that the point infinitely far ahead moves per unit of [yaw].
  double get yawPixels => _focal * _lateralUnit;

  /// Shake after hits, and a soft slow sway at speed.
  Offset get shakeOffset =>
      Offset(math.sin(_clock * 71), math.sin(_clock * 93 + 1)) *
          (_shake * pixelScale) +
      Offset(
        (math.sin(_clock * 1.3) * 0.6 + math.sin(_clock * 0.7) * 0.4) *
            GameTuning.swayPixels *
            _kick,
        0,
      );

  void resize(Vector2 size) {
    _width = size.x;
    _height = size.y;
    _derive();
  }

  void shake(double amount) => _shake = math.max(_shake, amount);

  /// Jumps straight to the slingshot view, without any lag. [close] is how
  /// near the camera is, 0..1.
  void snapToStart({double close = 1}) {
    _travelled = 0;
    _cameraLateral = 0;
    _ground = 0;
    _yaw = 0;
    _travelYaw = 0;
    _pitch = 0;
    _kick = 0;
    _boostKick = 0;
    _roll = 0;
    _shake = 0;
    _air = 0;
    _close = close;
    update(0);
  }

  /// Follows the player. [heading] is the sled's angle to the track in
  /// radians, [boost] how much of a boost is left (0..1), [jumpHeight] is in
  /// design units.
  void update(
    double dt, {
    double travelled = 0,
    double lateral = 0,
    double heading = 0,
    double speedKmh = 0,
    double boost = 0,
    double jumpHeight = 0,
    bool pulledBack = false,
  }) {
    double follow(double value, double target, double lag) =>
        value + (target - value) * (1 - math.exp(-dt / lag));

    _clock += dt;
    _travelled = travelled;
    course.prepare(travelled + theme.drawDepth);
    _centre = course.centre(travelled);
    final lag = GameTuning.maxLateralLag * _width / _lateralUnit;
    _cameraLateral = follow(
      _cameraLateral,
      lateral * GameTuning.cameraFollowShare,
      GameTuning.cameraSideLag,
    ).clamp(lateral - lag, lateral + lag);
    var height = course.height(travelled);
    if (theme.cameraFollowsJumps) {
      // The player first rises in the picture, then the camera rises too.
      const headroom = GameTuning.airHeadroom;
      final jump = jumpHeight / GameTuning.designPerMetreUp;
      height += jump - headroom * (1 - math.exp(-jump / headroom));
      _air = follow(
        _air,
        ((jump - 2) / GameTuning.airZoomHeight).clamp(0.0, 1.0),
        0.35,
      );
      _ground = _ground.clamp(
        height - GameTuning.maxHeightLag,
        height + GameTuning.maxHeightLag,
      );
    }
    _ground = follow(_ground, height, GameTuning.heightLag);
    _yaw = follow(_yaw, course.heading(travelled), GameTuning.yawLag);
    // Like a camera on a rope behind the sled: it swings round the way the
    // sled goes, later at low speed.
    final metresPerSecond = speedKmh * GameTuning.worldSpeedPerKmh;
    final rope = (GameTuning.cameraRopeMetres / math.max(metresPerSecond, 1))
        .clamp(0.12, 0.45);
    _travelYaw = follow(
      _travelYaw,
      (math.tan(heading) /
              GameTuning.metresPerLateral *
              GameTuning.cameraHeadingShare)
          .clamp(-GameTuning.maxCameraTurn, GameTuning.maxCameraTurn),
      rope,
    );
    // High above the snow its slope does not matter for the view.
    _pitch = follow(
      _pitch,
      course.slope(travelled) * (1 - _air),
      GameTuning.pitchLag,
    );
    const full = GameTuning.fovKickFullKmh - GameTuning.fovKickFromKmh;
    _kick = follow(
      _kick,
      ((speedKmh - GameTuning.fovKickFromKmh) / full).clamp(0.0, 1.0),
      0.15,
    );
    _boostKick = follow(_boostKick, boost.clamp(0.0, 1.0), 0.15);
    final turning = course.curvature(travelled) / GameTuning.maxCurve;
    _roll = follow(_roll, turning.clamp(-1.0, 1.0) * GameTuning.maxRoll, 0.25);
    _shake *= math.exp(-7 * dt);
    if (_shake < 0.05) _shake = 0;
    if (pulledBack) {
      _close = math.max(0, _close - dt / GameTuning.pullBackSeconds);
    }
    _derive();
  }

  void _derive() {
    final close = _close * _close * (3 - 2 * _close);
    double mix(double chase, double near) => chase + (near - chase) * close;

    final lens =
        (1 - GameTuning.fovKick * _kick) *
        (1 - GameTuning.boostFovKick * _boostKick) *
        (1 - GameTuning.airZoomOut * _air);
    _focal = mix(GameTuning.cameraDepth, GameTuning.closeCameraDepth) * lens;
    _lateralUnit =
        math.min(_width, _height * GameTuning.maxScreenAspect) *
        mix(theme.lateralUnitFraction, GameTuning.closeLateralUnitFraction) *
        lens;
    _playerY =
        _height *
        mix(theme.playerLineFraction, GameTuning.closePlayerLineFraction);
    // Downhill the camera looks down, which moves the horizon up.
    final tilt = (_pitch * GameTuning.pitchFollow * _focal * _metreUp / _height)
        .clamp(-theme.maxPitchShift, theme.maxPitchShift);
    _horizonY =
        _height *
        (mix(theme.horizonFraction, GameTuning.closeHorizonFraction) + tilt);

    _clipCount =
        ((theme.drawDepth - GameTuning.despawnDepth) / _clipStep).ceil() + 1;
    _bankBeside = course.layout == null ? 0 : course.bankHeight(10);
    final up = _bankBeside * pixelScale;
    var top = double.infinity;
    var topBeside = double.infinity;
    for (var i = 0; i < _clipCount; i++) {
      final depth = GameTuning.despawnDepth + i * _clipStep;
      _clipScale[i] = depthScale(depth);
      _clipY[i] = _snowY(depth);
      top = math.min(top, _clipY[i]);
      _clipTop[i] = top;
      topBeside = math.min(topBeside, _clipY[i] - up * _clipScale[i]);
      _clipTopBeside[i] = topBeside;
    }
  }

  /// Pixels for one metre of hill height at the player.
  double get _metreUp => pixelScale * GameTuning.designPerMetreUp;

  double _snowY(double depth) {
    final rise = course.height(_travelled + depth) - _ground;
    return _horizonY +
        (_playerY - _horizonY - rise * _metreUp) * depthScale(depth);
  }

  /// 1 at the player, approaching 0 far ahead, about 5 at the lens.
  double depthScale(double depth) =>
      _focal / math.max(_focal + depth, _focal * 0.2);

  /// How far the middle of the slope is to the side of where we look.
  double bend(double depth) =>
      course.centre(_travelled + depth) - _centre - yaw * depth;

  /// Height of the snow bank at a place beside the slope, in design units.
  double bankAt(double lateral, double depth) =>
      course.bankHeight(lateral.abs() - course.halfWidth(_travelled + depth));

  double screenX(double lateral, double depth) =>
      _width / 2 +
      (lateral + bend(depth) - _cameraLateral) *
          _lateralUnit *
          depthScale(depth);

  /// Screen height of something [metres] above the start of the course.
  double screenYAt(double metres, double depth) =>
      _horizonY +
      (_playerY - _horizonY - (metres - _ground) * _metreUp) *
          depthScale(depth);

  /// Where the snow ends in the distance, but never above the horizon. High in
  /// the air this is far below it.
  double get farEdgeY => math.max(_horizonY, _clipY[_clipCount - 1]);

  /// A point on the snow, or [height] design units above it.
  Offset project(double lateral, double depth, {double height = 0}) {
    final up = (bankAt(lateral, depth) + height) * pixelScale;
    return Offset(
      screenX(lateral, depth),
      _snowY(depth) - up * depthScale(depth),
    );
  }

  /// Like [project], for things painted on the snow. Parts behind a hill are
  /// pressed onto its crest, where they disappear.
  Offset projectFlat(double lateral, double depth) {
    final point = project(lateral, depth);
    final crest = crestY(depth);
    return point.dy > crest ? Offset(point.dx, crest) : point;
  }

  /// Screen height of the highest crest in front of [depth]. Everything below
  /// is hidden. [bank] is the height of the snow bank at that place.
  double crestY(double depth, {double bank = 0}) {
    final last = math.min(
      ((depth - GameTuning.despawnDepth) / _clipStep).floor(),
      _clipCount - 1,
    );
    if (last < 0) return double.infinity;
    if (bank <= 0) return _clipTop[last];
    if ((bank - _bankBeside).abs() < 0.01) return _clipTopBeside[last];
    final up = bank * pixelScale;
    var top = double.infinity;
    for (var i = 0; i <= last; i++) {
      final y = _clipY[i] - up * _clipScale[i];
      if (y < top) top = y;
    }
    return top;
  }

  // One row of the snow mesh at a time, without creating objects.
  double _rowX = 0;
  double _rowY = 0;
  double _rowScale = 1;
  double rowHalfWidth = 1;

  void selectRow(double depth) {
    _rowScale = depthScale(depth);
    _rowX =
        _width / 2 + (bend(depth) - _cameraLateral) * _lateralUnit * _rowScale;
    _rowY = _snowY(depth);
    rowHalfWidth = course.halfWidth(_travelled + depth);
  }

  double rowX(double lateral) => _rowX + lateral * _lateralUnit * _rowScale;
  double rowY(double lateral) =>
      _rowY -
      course.bankHeight(lateral.abs() - rowHalfWidth) * pixelScale * _rowScale;

  /// Drawing order: nearer things later.
  int priorityAt(double depth) => (depthScale(depth) * 100000).round();
}

/// Places a component on the track: position, perspective scale and order.
/// The component's anchor must sit on the ground (bottom centre).
mixin PerspectivePlacement on PositionComponent {
  /// Pixels at the bottom that a hill hides, in the component's own units.
  double hiddenHeight = 0;

  void placeOnTrack(
    Perspective perspective, {
    required double lateral,
    required double depth,
    double sizeFactor = 1,
  }) {
    final point = perspective.project(lateral, depth);
    final unit =
        perspective.depthScale(depth) * perspective.pixelScale * sizeFactor;
    position.setValues(point.dx, point.dy);
    scale.setAll(unit);
    priority = perspective.priorityAt(depth);
    final crest = perspective.crestY(
      depth,
      bank: perspective.bankAt(lateral, depth),
    );
    hiddenHeight = math.max(0, point.dy - crest - 1) / unit;
  }

  /// Cuts off what is behind a hill. False if nothing is left to draw.
  bool clipBehindHill(Canvas canvas, double height) {
    if (hiddenHeight <= 0) return true;
    if (hiddenHeight >= height) return false;
    canvas.clipRect(Rect.fromLTRB(-2000, -4000, 2000, size.y - hiddenHeight));
    return true;
  }
}
