import 'package:flutter/material.dart';

import '../../game/grow_surfers_game.dart';
import '../../models/friends_match.dart';
import '../../models/run_stats.dart';
import '../game_style.dart';
import 'overlay_panel.dart';

/// Places and times of a race with friends. Fills up while the last ones are
/// still on their way.
class FriendsResultsOverlay extends StatelessWidget {
  const FriendsResultsOverlay({super.key, required this.game});

  final GrowSurfersGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RunStats>(
      valueListenable: game.stats,
      builder: (_, stats, _) => OverlayPanel(
        title: stats.place == 1
            ? 'You win!'
            : '${RacerStanding.ordinal(stats.place)} place',
        children: [
          for (final (i, one) in stats.standings.indexed)
            _line(i + 1, one, isOver: stats.isOver),
          const SizedBox(height: 4),
          if (game.match.value?.isOnline ?? false) ...[
            FilledButton(
              onPressed: game.backToRoom,
              child: const Text('Back to room'),
            ),
          ] else ...[
            FilledButton(
              onPressed: game.playAgain,
              child: const Text('Play again'),
            ),
            OutlinedButton(
              onPressed: game.openFriends,
              child: const Text('Back'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _line(int place, RacerStanding one, {required bool isOver}) {
    final time = one.finishTime;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: one.isPlayer ? Colors.white24 : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          spacing: 10,
          children: [
            SizedBox(
              width: 44,
              child: GameText(
                time == null ? '-' : RacerStanding.ordinal(place),
                size: 22,
                color: place == 1 ? GameStyle.gold : Colors.white,
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: one.racer.look.color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
            Expanded(
              child: Text(one.racer.name, overflow: TextOverflow.ellipsis),
            ),
            Text(
              time != null
                  ? '${time.toStringAsFixed(2)} s'
                  : one.hasLeft
                  ? 'Left'
                  : isOver
                  ? 'Too late'
                  : 'Racing...',
            ),
          ],
        ),
      ),
    );
  }
}
