import 'package:flutter/material.dart';

import '../../game/grow_surfers_game.dart';
import '../game_style.dart';

/// Instructions and power meter while the player is in the slingshot.
class LaunchOverlay extends StatelessWidget {
  const LaunchOverlay({super.key, required this.game});

  final GrowSurfersGame game;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: const Alignment(0, -0.35),
          child: Container(
            width: 290,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: GameStyle.slate,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                if (game.match.value?.isOnline ?? false)
                  ValueListenableBuilder<int>(
                    valueListenable: game.countdown,
                    builder: (_, seconds, _) => GameText(
                      seconds > 0 ? '$seconds' : 'GO!',
                      size: 54,
                      color: GameStyle.gold,
                    ),
                  ),
                const FittedBox(
                  child: GameText('Pull back, aim and release!', size: 21),
                ),
                const FittedBox(
                  child: GameText('In the race: slide left or right', size: 16),
                ),
                const FittedBox(
                  child: GameText('Swipe up to jump, down to land', size: 16),
                ),
                ValueListenableBuilder<double>(
                  valueListenable: game.launchPower,
                  builder: (_, power, _) => LinearProgressIndicator(
                    value: power,
                    minHeight: 16,
                    borderRadius: BorderRadius.circular(8),
                    backgroundColor: Colors.white24,
                    color: Color.lerp(
                      Colors.amber,
                      Colors.deepOrangeAccent,
                      power,
                    ),
                    semanticsLabel: 'Launch power',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
