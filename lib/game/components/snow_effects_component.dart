import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../game_tuning.dart';
import '../grow_surfers_game.dart';
import 'ground_strip.dart';
import 'racer_component.dart';

/// The wide blue groove a sled presses into the snow. Fades after a while.
class SledTrailComponent extends Component
    with HasGameReference<GrowSurfersGame> {
  SledTrailComponent(this.racer) : super(priority: -900);

  final RacerComponent racer;

  static const double _spacing = 0.5;
  static const double _halfWidth = 36 / GameTuning.designPerLateral;
  static const int _groove = 0xFF6F9BDB;
  static const int _ridge = 0xFFFFFFFF;

  /// Across the groove (offset, colour, opacity): soft snow ridge, blue
  /// bottom, soft snow ridge.
  static const List<(double, int, double)> _profile = [
    (-1.9, _ridge, 0),
    (-1.25, _ridge, 0.8),
    (-0.8, _groove, 0.62),
    (0.8, _groove, 0.62),
    (1.25, _ridge, 0.8),
    (1.9, _ridge, 0),
  ];

  final GroundStrip _strip = GroundStrip(
    columns: _profile.length,
    maxRows: 220,
  );
  final List<_TrailPoint> _points = [];
  double _time = 0;

  void reset() => _points.clear();

  @override
  void update(double dt) {
    if (!game.isRaceOn || !racer.inRace) return;
    _time += dt;
    final last = _points.lastOrNull;
    if (last == null || racer.travelled - last.distance >= _spacing) {
      _points.add(_now);
    }
    final oldest = game.player.travelled + GameTuning.despawnDepth;
    _points.removeWhere(
      (point) =>
          point.distance < oldest ||
          _time - point.time > GameTuning.trailSeconds,
    );
  }

  _TrailPoint get _now => _TrailPoint(
    racer.travelled,
    racer.lateral,
    racer.jumpHeight < 4,
    _time,
    _halfWidth * racer.bodyScale,
  );

  @override
  void render(Canvas canvas) {
    _strip.clear();
    for (final point in _points) {
      _addRow(point);
    }
    if (_points.isNotEmpty) _addRow(_now);
    _strip.draw(canvas);
  }

  void _addRow(_TrailPoint point) {
    final depth = point.distance - game.player.travelled;
    if (!point.onGround || depth > game.perspective.theme.spawnDepth) {
      _strip.lift();
      return;
    }
    if (!_strip.startRow()) return;
    final age = (_time - point.time) / GameTuning.trailSeconds;
    final fade = (1.5 - age * 1.5).clamp(0.0, 1.0);
    for (final (offset, color, opacity) in _profile) {
      _strip.add(
        game.perspective,
        point.lateral + offset * point.halfWidth,
        depth,
        withOpacity(color, opacity * fade),
      );
    }
  }
}

class _TrailPoint {
  const _TrailPoint(
    this.distance,
    this.lateral,
    this.onGround,
    this.time,
    this.halfWidth,
  );

  final double distance;
  final double lateral;
  final bool onGround;
  final double time;
  final double halfWidth;
}

/// Powder thrown up by a sled, bursts for hits and landings, and sparks behind
/// a strong boost. The flakes live in track space, so they stay behind.
class SnowSprayComponent extends Component
    with HasGameReference<GrowSurfersGame> {
  SnowSprayComponent(this.racer, {int maxFlakes = 130})
    : _maxFlakes = maxFlakes;

  final RacerComponent racer;

  final int _maxFlakes;
  static const double _gravity = 420;

  /// Boost (0..1) above which sparks fly.
  static const double _sparksFrom = 0.45;
  static const List<int> _sparkColors = [0xFFFFD34D, 0xFFFF8A3C, 0xFFFF6FA0];

  final math.Random _random = math.Random();
  final List<_Flake> _flakes = [];
  final Paint _paint = Paint();
  double _pending = 0;
  double _pendingSparks = 0;

  void reset() => _flakes.clear();

  /// Throws up [count] flakes at once.
  void burst(int count) {
    for (var i = 0; i < count; i++) {
      _emitSnow(strength: 1.6);
    }
  }

  double get _sledSpeed => racer.speedKmh * GameTuning.worldSpeedPerKmh;

  /// [towards] is -1..1: to which side most of the snow goes.
  void _emitSnow({required double strength, double towards = 0}) {
    if (_flakes.length >= _maxFlakes) return;
    final side = _random.nextDouble() < 0.5 + towards * 0.45 ? 1 : -1;
    final spread = _random.nextDouble() * 2 - 1;
    _flakes.add(
      _Flake(
        distance: racer.travelled - 0.3,
        // Keeps part of the sled's speed, so it lingers behind the sled.
        speed: _sledSpeed * 0.8,
        lateral: racer.lateral + side * 0.13 + spread * 0.05,
        drift: side * (0.1 + _random.nextDouble() * 0.35) * strength,
        height: racer.jumpHeight,
        rise: (60 + _random.nextDouble() * 110) * strength,
        fall: _gravity,
        radius: 3 + _random.nextDouble() * 5,
        life: 0.35 + _random.nextDouble() * 0.35,
        color: 0xFFFFFFFF,
      ),
    );
  }

  void _emitSpark() {
    if (_flakes.length >= _maxFlakes) return;
    final side = _random.nextBool() ? 1 : -1;
    _flakes.add(
      _Flake(
        distance: racer.travelled - 0.3,
        speed: _sledSpeed * 0.55,
        lateral: racer.lateral + side * 0.13 + _random.nextDouble() * 0.02,
        drift: 0,
        height: racer.jumpHeight + 18,
        rise: 10,
        fall: 0,
        radius: 6 + _random.nextDouble() * 5,
        life: 0.3 + _random.nextDouble() * 0.3,
        color: _sparkColors[_random.nextInt(_sparkColors.length)],
      ),
    );
  }

  @override
  void update(double dt) {
    priority = racer.priority + 1;
    if (game.isRunning && racer.isVisible) {
      if (racer.jumpHeight == 0) {
        // Digs in harder while turning.
        final turning = racer.steering.abs();
        _pending += racer.speedKmh * (0.5 + 1.6 * turning) * dt;
        for (; _pending >= 1; _pending--) {
          _emitSnow(strength: 0.8 + turning, towards: -racer.steering);
        }
      }
      final heat = racer == game.player ? game.player.boost - _sparksFrom : 0;
      if (heat > 0) {
        _pendingSparks += 150 * heat * dt;
        for (; _pendingSparks >= 1; _pendingSparks--) {
          _emitSpark();
        }
      }
    }
    for (final flake in _flakes) {
      flake
        ..age += dt
        ..distance += flake.speed * dt
        ..lateral += flake.drift * dt
        ..height = math.max(0, flake.height + flake.rise * dt)
        ..rise -= flake.fall * dt;
    }
    _flakes.removeWhere((flake) => flake.age >= flake.life);
  }

  @override
  void render(Canvas canvas) {
    final view = game.perspective;
    for (final flake in _flakes) {
      final depth = flake.distance - game.player.travelled;
      if (depth < GameTuning.despawnDepth) continue;
      final unit = view.depthScale(depth) * view.pixelScale;
      final left = 1 - flake.age / flake.life;
      final point = view.project(flake.lateral, depth, height: flake.height);
      if (point.dy > view.crestY(depth)) continue;
      _paint.color = Color(withOpacity(flake.color, 0.95 * left));
      canvas.drawCircle(point, flake.radius * unit, _paint);
    }
  }
}

class _Flake {
  _Flake({
    required this.distance,
    required this.speed,
    required this.lateral,
    required this.drift,
    required this.height,
    required this.rise,
    required this.fall,
    required this.radius,
    required this.life,
    required this.color,
  });

  double distance;
  final double speed;
  double lateral;
  final double drift;
  double height;
  double rise;
  final double fall;
  final double radius;
  final double life;
  final int color;
  double age = 0;
}
