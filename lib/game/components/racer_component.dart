import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import '../../models/friends_match.dart';
import '../game_sprites.dart';
import '../game_tuning.dart';
import '../grow_surfers_game.dart';
import '../perspective.dart';
import '../sled_motion.dart';

/// Shared state and drawing for the player and the bot: a creature on a sled.
///
/// Most creatures are one still picture; the Baby has ten. The rest of the life is added here: leaning, bobbing,
/// squashing, shaking, and bending the picture for the scarf and the ears.
abstract class RacerComponent extends PositionComponent
    with
        HasGameReference<GrowSurfersGame>,
        PerspectivePlacement,
        HasVisibility {
  RacerComponent() : super(size: Vector2(70, 84), anchor: Anchor.bottomCenter);

  /// Square size of the creature art, in design units.
  static const double _creatureSize = 140;

  /// Where the feet are in the art, as a fraction of its height.
  static const double _feetLine = 0.91;

  /// Width of the bowl, without wings.
  static const double _sledWidth = 116;

  /// Height of the drawn bowl. Flatter than the art, which is seen more from
  /// above than the creature.
  static const double _sledHeight = 66;

  /// Where the creature sits, as a fraction of the bowl's height.
  static const double _seatLine = 0.36;

  static final Paint _artPaint = Paint()..filterQuality = FilterQuality.medium;
  static final Paint _flashPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..colorFilter = const ColorFilter.mode(
      Color(0xB3FFFFFF),
      BlendMode.srcATop,
    );
  static final Paint _shadow = Paint()..color = const Color(0x4D203060);

  /// Metres from the start line.
  double travelled = 0;
  double lateral = 0;

  /// Who this is in a race with friends, otherwise null.
  MatchRacer? get matchRacer => _matchRacer;
  MatchRacer? _matchRacer;
  set matchRacer(MatchRacer? racer) {
    _matchRacer = racer;
    _tintPaint.colorFilter = _hueFilter(racer?.look.hue ?? 0);
    _nameTag?.dispose();
    _nameTag = null;
  }

  /// False for a sled that is not needed in this race.
  bool get inRace => true;

  final SledMotion motion = SledMotion();

  /// Height above the snow. Only the body moves; the shadow stays down.
  double get jumpHeight => motion.height;

  /// Tilt of the drawn body, in radians. Positive leans right.
  double lean = 0;

  /// How hard it steers, -1..1, smoothed.
  double steering = 0;

  // Squash and stretch: a spring around 0. Negative is flat.
  double _squash = 0;
  double _squashSpeed = 0;

  // A second spring shakes the body sideways after a hit.
  double _wobble = 0;
  double _wobbleSpeed = 0;
  double _flash = 0;
  double _time = 0;
  double _lastSlope = 0;

  double _sitTime = 0;
  Pose _leanPose = Pose.sit;
  final Paint _tintPaint = Paint()..filterQuality = FilterQuality.medium;
  TextPainter? _nameTag;

  double get speedKmh;
  String get creatureArt;
  String get sledArt;

  /// The loose end of the scarf in the art, as fractions of the canvas.
  ({Offset knot, Offset tip}) get scarf;

  /// The picture to show, or null if this creature has only one.
  Pose? get pose => null;

  /// Leaning into a turn, or sitting with small movements.
  Pose get restingPose {
    if (_leanPose != Pose.sit) return _leanPose;
    const sitting = [Pose.sit, Pose.sitHigh, Pose.sit, Pose.sitLow];
    return sitting[(_sitTime * 3).floor() % sitting.length];
  }

  bool get isLeaning => _leanPose != Pose.sit;

  /// Leaning starts late and ends late, so the picture does not flicker.
  void updatePose(double dt) {
    _sitTime += dt;
    final amount = steering.abs();
    if (amount > 0.42) {
      _leanPose = steering < 0 ? Pose.leanLeft : Pose.leanRight;
    } else if (amount < 0.2) {
      _leanPose = Pose.sit;
    }
  }

  /// How much bigger than normal it is, for touching things.
  double get bodyScale => 1;

  double get touchHalfWidth =>
      _sledWidth * 0.36 * bodyScale / GameTuning.designPerLateral;

  void resetPose() {
    motion.reset();
    lean = 0;
    steering = 0;
    _squash = 0;
    _squashSpeed = 0;
    _wobble = 0;
    _wobbleSpeed = 0;
    _flash = 0;
    _lastSlope = 0;
    _leanPose = Pose.sit;
  }

  /// Stretches on take-off (positive) or squashes on landing (negative).
  void kickSquash(double speed) => _squashSpeed += speed;

  void showHit(double severity) {
    _flash = 0.28;
    _wobbleSpeed = (_wobble >= 0 ? -1 : 1) * 9 * severity;
    kickSquash(-3 * severity);
  }

  /// [sideways] is the speed across the slope in lateral units per second.
  void animate(double dt, {required double sideways}) {
    _time += dt;
    final view = game.perspective;
    steering +=
        ((sideways * 0.5).clamp(-1.0, 1.0) - steering) *
        (1 - math.exp(-12 * dt));

    final slope = view.course.slope(travelled);
    final turn = view.course.curvature(travelled) / GameTuning.maxCurve;
    // Riding up a wall tilts the sled towards the middle.
    final depth = travelled - view.travelled;
    final wall = view.bankAt(lateral, depth) * lateral.sign * -0.003;
    final spin = motion.airborne
        ? (steering * 0.35 + 0.12 * math.sin(motion.airTime * 7)) *
              (jumpHeight / 90).clamp(0.0, 1.0)
        : 0.0;
    final target = steering * 0.3 + turn * 0.12 + wall + spin;
    lean += (target.clamp(-0.5, 0.5) - lean) * (1 - math.exp(-11 * dt));

    // Bumps: changes of the slope push into the spring.
    if (!motion.airborne) _squashSpeed -= (slope - _lastSlope) * 9;
    _lastSlope = slope;
    _squashSpeed += (-240 * _squash - 15 * _squashSpeed) * dt;
    _squash = (_squash + _squashSpeed * dt).clamp(-0.3, 0.3);
    _wobbleSpeed += (-420 * _wobble - 9 * _wobbleSpeed) * dt;
    _wobble += _wobbleSpeed * dt;
    _flash = math.max(0, _flash - dt);
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    if (clipBehindHill(canvas, 190)) {
      canvas.save();
      _renderBody(canvas);
      canvas.restore();
      _renderName(canvas);
    }
    canvas.restore();
  }

  /// The name over the head of everyone but the player. It shrinks less than
  /// the sled, so that it can be read from far away.
  void _renderName(Canvas canvas) {
    final racer = matchRacer;
    if (racer == null || identical(this, game.player)) return;
    final depth = travelled - game.player.travelled;
    if (depth > GameTuning.nameDepth) return;
    const outline = Color(0xFF22335C);
    final tag = _nameTag ??= TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: racer.name,
        style: TextStyle(
          fontFamily: 'LilitaOne',
          fontSize: 32,
          color: Color.lerp(racer.look.color, const Color(0xFFFFFFFF), 0.35),
          shadows: const [
            Shadow(color: outline, offset: Offset(-2, -2)),
            Shadow(color: outline, offset: Offset(2, -2)),
            Shadow(color: outline, offset: Offset(-2, 2)),
            Shadow(color: outline, offset: Offset(2, 3)),
          ],
        ),
      ),
    )..layout();
    final near = (1 - depth / GameTuning.nameDepth).clamp(0.0, 1.0);
    final unit = (0.34 + 0.2 * near) / scale.x;
    canvas.translate(size.x / 2, size.y - jumpHeight - _creatureSize * 1.08);
    canvas.scale(unit);
    tag.paint(canvas, Offset(-tag.width / 2, -tag.height));
  }

  /// Turns all colours by [degrees], as bright as before.
  static ColorFilter? _hueFilter(double degrees) {
    if (degrees == 0) return null;
    final angle = degrees * math.pi / 180;
    final c = math.cos(angle), s = math.sin(angle);
    const r = 0.213, g = 0.715, b = 0.072;
    return ColorFilter.matrix([
      r + c * (1 - r) - s * r, g - c * g - s * g, b - c * b + s * (1 - b), 0, 0,
      r - c * r + s * 0.143, g + c * (1 - g) + s * 0.14, b - c * b - s * 0.283,
      0, 0, //
      r - c * r - s * (1 - r), g - c * g + s * g, b + c * (1 - b) + s * b, 0, 0,
      0, 0, 0, 1, 0, //
    ]);
  }

  void _renderBody(Canvas canvas) {
    final high = jumpHeight;
    // The shadow shrinks as the racer rises.
    final shadowScale = 1 / (1 + high / 260);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x / 2, size.y),
        width: _sledWidth * 1.08 * shadowScale,
        height: 28 * shadowScale,
      ),
      _shadow,
    );

    final moving = game.isRunning && !motion.airborne;
    final speed = speedKmh;
    final bob = moving
        ? (math.sin(travelled * 0.55) + 0.6 * math.sin(travelled * 0.23)) *
              math.min(speed / 40, 1.4) *
              1.6
        : math.sin(_time * 2.2) * 0.8;
    final shiver = moving && speed > 65
        ? math.sin(_time * 88) * math.min((speed - 65) / 30, 1) * 1.1
        : 0.0;

    canvas.translate(
      size.x / 2 + steering * 9 + shiver,
      size.y - high - bob.abs(),
    );
    canvas.rotate(lean + _wobble);
    // A bit further from the lens, unless the camera rises too.
    final above = math.max(0, high - game.perspective.cameraLift);
    final distance = 1 / (1 + above / 1400);
    canvas.scale((1 - _squash * 0.6) * distance, (1 + _squash) * distance);

    final flashes = _flash > 0 && (_flash * 14).floor().isEven;
    final paint = flashes
        ? _flashPaint
        : matchRacer == null
        ? _artPaint
        : _tintPaint;
    const bowl = Art.bowl;
    final width = _sledWidth / bowl.width;
    final height = _sledHeight / bowl.height;
    game.sprites[sledArt].renderRect(
      canvas,
      Rect.fromLTWH(-width / 2, -height * bowl.bottom, width, height),
      overridePaint: paint,
    );
    // The creature follows every movement a little more than the sled.
    canvas.translate(0, -_sledHeight * _seatLine - bob * 0.5);
    canvas.rotate(steering * 0.08 + _wobble * 0.6);
    canvas.scale(1 - _squash * 0.3, 1 + _squash * 0.5);
    _renderCreature(canvas, paint);
  }

  // The creature is drawn as a grid whose points can be moved.
  static const int _cells = 14;
  static final Float32List _gridPoints = Float32List(
    (_cells + 1) * (_cells + 1) * 2,
  );
  static final Float32List _gridTexture = Float32List(_gridPoints.length);
  static final Uint16List _gridIndices = _buildGrid();
  static final Paint _gridPaint = Paint();
  static final Float64List _identity = Float64List.fromList(const [
    1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, //
  ]);
  static double get _devicePixels =>
      PlatformDispatcher.instance.views.first.devicePixelRatio;
  ImageShader? _shader;
  Image? _shaderImage;

  static Uint16List _buildGrid() {
    const n = _cells + 1;
    final indices = Uint16List(_cells * _cells * 6);
    var k = 0;
    for (var y = 0; y < _cells; y++) {
      for (var x = 0; x < _cells; x++) {
        final v = y * n + x;
        for (final corner in [v, v + 1, v + n, v + 1, v + n + 1, v + n]) {
          indices[k++] = corner;
        }
      }
    }
    return indices;
  }

  void _renderCreature(Canvas canvas, Paint paint) {
    final pose = this.pose;
    final image = game.sprites.creature(
      creatureArt,
      _creatureSize * scale.x * _devicePixels,
      pose: pose,
    );
    if (!identical(image, _shaderImage)) {
      _shaderImage = image;
      _shader = ImageShader(
        image,
        TileMode.decal,
        TileMode.decal,
        _identity,
        filterQuality: FilterQuality.medium,
      );
    }
    final (:knot, :tip) = pose == null
        ? scarf
        : (knot: pose.knot, tip: pose.tip);
    final length = (tip - knot).distance;
    final alongX = (tip.dx - knot.dx) / length;
    final alongY = (tip.dy - knot.dy) / length;
    final rush = game.isRunning ? (speedKmh / 90).clamp(0.15, 1.1) : 0.2;
    final beat = _time * 13;

    var i = 0;
    for (var y = 0; y <= _cells; y++) {
      for (var x = 0; x <= _cells; x++) {
        final u = x / _cells, v = y / _cells;
        var dx = 0.0, dy = 0.0;
        // Scarf: waves run from the knot to the tip and grow on the way.
        final fromX = u - knot.dx, fromY = v - knot.dy;
        final s = (fromX * alongX + fromY * alongY) / length;
        if (s > 0.15 && s < 1.6) {
          final off = (fromX * alongY - fromY * alongX) / 0.09;
          final weight = math.min(s - 0.15, 1) * math.exp(-off * off);
          final wave = math.sin(beat - s * 3.2) * 0.07 * rush * weight;
          dx -= alongY * wave;
          dy += alongX * wave - 0.05 * rush * weight;
        }
        // Ears: the outer top corners flap and trail behind the steering.
        if (v < 0.4) {
          final side = (u - 0.5) * 2;
          final weight = side * side * (0.4 - v) * 2.5;
          dy += math.sin(beat * 0.8 + side) * 0.022 * rush * weight;
          dy -= _squash * 0.25 * weight;
          dx -= steering * 0.05 * weight;
        }
        _gridPoints[i] = (u + dx - 0.5) * _creatureSize;
        _gridPoints[i + 1] = (v + dy - _feetLine) * _creatureSize;
        _gridTexture[i] = u * image.width;
        _gridTexture[i + 1] = v * image.height;
        i += 2;
      }
    }
    _gridPaint
      ..shader = _shader
      ..colorFilter = paint.colorFilter;
    final mesh = Vertices.raw(
      VertexMode.triangles,
      _gridPoints,
      textureCoordinates: _gridTexture,
      indices: _gridIndices,
    );
    canvas.drawVertices(mesh, BlendMode.srcOver, _gridPaint);
    mesh.dispose();
  }
}
