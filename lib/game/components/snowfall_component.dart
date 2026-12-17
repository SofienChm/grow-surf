import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../game_tuning.dart';
import '../grow_surfers_game.dart';

/// Falling snow and, at high speed, white lines at the edges. Only for show.
class SnowfallComponent extends Component
    with HasGameReference<GrowSurfersGame> {
  SnowfallComponent() : super(priority: 1 << 20); // In front of everything.

  static const int _flakeCount = 36;
  static const int _lineCount = 26;

  final math.Random _random = math.Random(3);
  late final List<_SnowFlake> _flakes = List.generate(
    _flakeCount,
    (_) => _SnowFlake(
      x: _random.nextDouble(),
      y: _random.nextDouble(),
      size: 1 + _random.nextDouble() * 2.2,
    ),
  );
  final Paint _flakePaint = Paint()..color = const Color(0xCCFFFFFF);
  final Paint _linePaint = Paint();
  final Path _line = Path();
  double _time = 0;

  @override
  void update(double dt) {
    _time += dt;
    // While racing, the flakes fly past the viewer from the horizon.
    final rush = game.isRunning ? game.player.speedKmh * 0.012 : 0.0;
    for (final flake in _flakes) {
      final near = flake.size / 3;
      flake
        ..x +=
            ((flake.x - 0.5) * rush + math.sin(_time + flake.size * 9) * 0.02) *
            near *
            dt
        ..y += (0.06 + (flake.y - 0.25) * rush) * near * dt;
      if (flake.x < -0.05 ||
          flake.x > 1.05 ||
          flake.y > 1.05 ||
          flake.y < -0.05) {
        flake
          ..x = _random.nextDouble()
          ..y = rush > 0 ? _random.nextDouble() * 0.6 : -0.04;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final view = game.perspective;
    for (final flake in _flakes) {
      canvas.drawCircle(
        Offset(flake.x * view.width, flake.y * view.height),
        flake.size * view.pixelScale,
        _flakePaint,
      );
    }
    final fast =
        (game.player.speedKmh - GameTuning.speedLinesFromKmh) /
        (GameTuning.fovKickFullKmh - GameTuning.speedLinesFromKmh);
    final strength = math.min(1.0, math.max(fast, game.player.boost - 0.4));
    if (game.isRunning && strength > 0) _renderLines(canvas, strength);
  }

  /// Thin wedges that point at the player and rush out over the edges.
  void _renderLines(Canvas canvas, double strength) {
    final view = game.perspective;
    final centre = Offset(view.width / 2, view.height * 0.4);
    final reach = view.height * 0.62;
    for (var i = 0; i < _lineCount; i++) {
      final t = (_time * 1.9 + i * 0.381) % 1.0;
      final angle = (i + (i * 0.617 % 1.0)) * 2 * math.pi / _lineCount;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final across = Offset(-direction.dy, direction.dx);
      // The screen is narrow, so lines to the sides start further in.
      final from = reach * (0.45 + t * 0.5) * (1 - 0.35 * direction.dx.abs());
      final tip = centre + direction * from;
      final end = tip + direction * reach * (0.18 + 0.25 * t);
      final half = across * (1.5 + 3 * t);
      _linePaint.color = Color.fromRGBO(
        255,
        255,
        255,
        0.5 * strength * math.sin(math.pi * t),
      );
      _line
        ..reset()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(end.dx + half.dx, end.dy + half.dy)
        ..lineTo(end.dx - half.dx, end.dy - half.dy)
        ..close();
      canvas.drawPath(_line, _linePaint);
    }
  }
}

class _SnowFlake {
  _SnowFlake({required this.x, required this.y, required this.size});

  /// Position as a fraction of the screen.
  double x;
  double y;
  final double size;
}
