import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../game/grow_surfers_game.dart';
import '../../models/friends_match.dart';
import '../../models/run_stats.dart';
import '../game_style.dart';
import 'coin_label.dart';

/// Distance in the sky, pickups and pause on top, race progress on the right
/// and the speedometer at the bottom left.
class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});

  final GrowSurfersGame game;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Let drags that start on the HUD still steer.
        IgnorePointer(
          child: ValueListenableBuilder<RunStats>(
            valueListenable: game.stats,
            builder: (_, stats, _) => _Readouts(
              stats: stats,
              best: stats.isWithFriends
                  ? 0
                  : game.progression.profile.value.bestDistance /
                        stats.raceLength,
            ),
          ),
        ),
        IgnorePointer(
          child: ValueListenableBuilder<bool>(
            valueListenable: game.settings.steeringNumbers,
            builder: (_, on, _) =>
                on ? _SteeringNumbers(game: game) : const SizedBox.shrink(),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: IconButton(
                tooltip: game.match.value == null ? 'Pause' : 'Leave',
                onPressed: game.pauseRace,
                iconSize: 32,
                color: Colors.white,
                style: IconButton.styleFrom(
                  backgroundColor: GameStyle.slate,
                  side: const BorderSide(color: Colors.white, width: 3),
                  fixedSize: const Size.square(56),
                ),
                icon: Icon(
                  game.match.value == null ? Icons.pause : Icons.close,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Readouts extends StatelessWidget {
  const _Readouts({required this.stats, required this.best});

  final RunStats stats;

  /// Longest earlier run as a share of the race.
  final double best;

  @override
  Widget build(BuildContext context) {
    final gap = stats.leadOverBot.abs().round();
    final withFriends = stats.isWithFriends;
    final isAhead = withFriends ? stats.place == 1 : stats.isPlayerAhead;
    return Stack(
      fit: StackFit.expand,
      children: [
        Align(
          alignment: const Alignment(0, -0.8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameText('${stats.distance.floor()}m', size: 44),
              GameText(
                withFriends
                    ? '${RacerStanding.ordinal(stats.place)} '
                          'of ${stats.standings.length}'
                    : isAhead
                    ? '1st  +$gap m'
                    : '2nd  -$gap m',
                size: withFriends ? 30 : 18,
                color: isAhead
                    ? const Color(0xFF9DFFB0)
                    : const Color(0xFFFFC08A),
              ),
              AnimatedOpacity(
                opacity: stats.isFlying && !withFriends ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    const GameText('Air time:', size: 24),
                    CoinLabel(stats.airCoins, size: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Pickups pay nothing with friends; they only give speed.
                if (!withFriends)
                  Align(
                    alignment: Alignment.topLeft,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        GamePill(child: CoinLabel(stats.coins, size: 18)),
                        GamePill(
                          child: CoinLabel.crystals(stats.crystals, size: 18),
                        ),
                      ],
                    ),
                  ),
                Align(
                  alignment: const Alignment(1, -0.12),
                  child: FractionallySizedBox(
                    heightFactor: 0.36,
                    child: _RaceBar(stats: stats, best: best),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomLeft,
                  child: _Speedometer(
                    speedKmh: stats.speedKmh,
                    boost: stats.boost,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Upright start-to-finish bar with a marker for each racer.
class _RaceBar extends StatelessWidget {
  const _RaceBar({required this.stats, required this.best});

  final RunStats stats;
  final double best;

  static const double _width = 120;
  static const double _barWidth = 12;
  static const double _flagSize = 34;

  /// Distance from the right edge to the middle of the bar.
  static const double _barCentre = 48;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _width,
      child: LayoutBuilder(
        builder: (_, constraints) =>
            _buildBar(constraints.maxHeight - _flagSize + 4),
      ),
    );
  }

  Widget _buildBar(double length) {
    final progress = stats.playerProgress;
    final playerColor = stats.isWithFriends
        ? stats.standings[stats.place - 1].racer.look.color
        : GameStyle.cyan;
    // Once the finish was reached there is no best to beat any more, and
    // labels must not cover each other.
    final showBest = best > 0 && best < 1 && (best - progress).abs() > 0.07;

    Widget at(double share, Widget child, {double? left, double? right}) {
      const height = 24.0;
      return Positioned(
        bottom: length * share - height / 2,
        height: height,
        left: left,
        right: right,
        child: Center(child: child),
      );
    }

    Widget dot(double share, Color color, double size) => at(
      share,
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
        ),
      ),
      right: _barCentre - size / 2,
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          bottom: 0,
          height: length,
          right: _barCentre - _barWidth / 2,
          width: _barWidth,
          child: Container(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: GameStyle.slate,
              borderRadius: BorderRadius.circular(_barWidth / 2),
              border: Border.all(color: Colors.white70, width: 1.5),
            ),
            child: FractionallySizedBox(
              heightFactor: progress,
              child: const SizedBox.expand(
                child: ColoredBox(color: GameStyle.cyan),
              ),
            ),
          ),
        ),
        const Positioned(
          top: 0,
          right: _barCentre - _flagSize * 0.7,
          child: Icon(
            Icons.sports_score,
            size: _flagSize,
            color: Colors.white,
            shadows: [Shadow(color: GameStyle.navy, blurRadius: 4)],
          ),
        ),
        if (showBest) ...[
          dot(best, GameStyle.gold, 14),
          at(
            best,
            const GameText('BEST', size: 14, color: GameStyle.gold),
            left: _width - _barCentre + 12,
          ),
        ],
        if (stats.isWithFriends)
          for (final one in stats.standings.reversed)
            if (!one.isPlayer)
              dot(
                (one.distance / stats.raceLength).clamp(0.0, 1.0),
                one.racer.look.color,
                18,
              ),
        if (!stats.isWithFriends) ...[
          dot(stats.botProgress, GameStyle.rival, 18),
          at(
            stats.botProgress,
            const GameText('RIVAL', size: 13, color: GameStyle.rival),
            right: _barCentre + 13,
          ),
        ],
        dot(progress, playerColor, stats.isWithFriends ? 24 : 20),
        at(
          progress,
          GameText('${(progress * 100).floor()}%', size: 16),
          left: _width - _barCentre + 13,
        ),
      ],
    );
  }
}

class _Speedometer extends StatelessWidget {
  const _Speedometer({required this.speedKmh, required this.boost});

  final double speedKmh;
  final double boost;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GaugePainter(speedKmh: speedKmh, boost: boost),
      child: SizedBox.square(
        dimension: 112,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GameText('${speedKmh.round()}', size: 34),
            const GameText('km/h', size: 16),
          ],
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter({required this.speedKmh, required this.boost});

  final double speedKmh;
  final double boost;

  /// Speed at which the gauge is full, close to the fastest launch.
  static const double _fullSpeed = 120;
  static const double _start = math.pi * 0.75;
  static const double _sweep = math.pi * 1.5;
  static const double _thickness = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(_thickness / 2 + 2);
    final paint = Paint()..style = PaintingStyle.stroke;
    canvas.drawCircle(
      ring.center,
      ring.width / 2,
      Paint()..color = const Color(0x553D5475),
    );
    canvas.drawArc(
      ring,
      _start - 0.04,
      _sweep + 0.08,
      false,
      paint
        ..color = Colors.white
        ..strokeWidth = _thickness + 5,
    );
    canvas.drawArc(
      ring,
      _start,
      _sweep,
      false,
      paint
        ..color = const Color(0xFF6B7F9C)
        ..strokeWidth = _thickness,
    );
    // Turns from cyan to gold while a boost is active.
    canvas.drawArc(
      ring,
      _start,
      _sweep * (speedKmh / _fullSpeed).clamp(0.0, 1.0),
      false,
      paint..color = Color.lerp(GameStyle.cyan, GameStyle.gold, boost)!,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.speedKmh != speedKmh || old.boost != boost;
}

/// Live steering numbers for tuning on a phone (Settings, "Steering numbers").
/// Lateral units: 0 is the middle of the slope, the edge is about 2.3.
class _SteeringNumbers extends StatefulWidget {
  const _SteeringNumbers({required this.game});

  final GrowSurfersGame game;

  @override
  State<_SteeringNumbers> createState() => _SteeringNumbersState();
}

class _SteeringNumbersState extends State<_SteeringNumbers>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => setState(() {}))..start();

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.game.player;
    final view = widget.game.perspective;
    final onScreen =
        (view.screenX(player.lateral, 0) - view.width / 2) / view.width;
    String f(double value) => value.toStringAsFixed(2).padLeft(6);
    return Align(
      alignment: const Alignment(-0.95, 0.45),
      child: Container(
        padding: const EdgeInsets.all(8),
        color: Colors.black54,
        child: Text(
          'stick    ${f(player.stick)}\n'
          'angle    ${f(player.heading * 180 / math.pi)}\n'
          'turn     ${f(player.turnRate)}\n'
          'x        ${f(player.lateral)}\n'
          'speed x  ${f(player.sideways)}\n'
          'lean     ${f(player.steering)}\n'
          'camera x ${f(view.cameraLateral)}\n'
          'screen   ${f(onScreen)}\n'
          'edge     ${f(view.course.halfWidth(player.travelled))}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}
