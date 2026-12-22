import 'package:flutter/material.dart';

import '../../game/grow_surfers_game.dart';
import '../../models/run_stats.dart';
import 'coin_label.dart';
import 'overlay_panel.dart';

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({super.key, required this.game});

  final GrowSurfersGame game;

  @override
  Widget build(BuildContext context) {
    final stats = game.stats.value;
    final reward = game.lastReward!;
    final won = stats.outcome == RunOutcome.won;
    final next = game.stageWon;
    return OverlayPanel(
      title: won ? 'You win!' : 'Rival wins!',
      children: [
        if (!won)
          const Text('Upgrade and try again!', textAlign: TextAlign.center),
        if (next != null)
          Text(
            'Next: ${next.title}, ${next.place}!',
            textAlign: TextAlign.center,
          ),
        _Row('Distance ${stats.distance.floor()} m', '+${reward.fromDistance}'),
        _Row(
          '${stats.coins} coins, ${stats.crystals} crystals',
          '+${reward.fromItems}',
        ),
        if (reward.fromAir > 0) _Row('Air time', '+${reward.fromAir}'),
        if (won) _Row('Win bonus', '+${reward.winBonus}'),
        _Row('Income', 'x${reward.multiplier.toStringAsFixed(1)}'),
        const Divider(color: Colors.white54),
        Center(child: CoinLabel(reward.total, size: 36)),
        // TODO(ads): offer AdRewardPlacement.doubleCoins here.
        if (next != null)
          FilledButton(
            onPressed: game.goToNextStage,
            child: const Text('Next stage'),
          )
        else
          FilledButton(onPressed: game.goHome, child: const Text('Continue')),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        Text(value),
      ],
    );
  }
}
