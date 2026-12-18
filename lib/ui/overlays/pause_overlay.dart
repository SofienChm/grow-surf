import 'package:flutter/material.dart';

import '../../game/grow_surfers_game.dart';
import 'overlay_panel.dart';

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.game});

  final GrowSurfersGame game;

  @override
  Widget build(BuildContext context) {
    if (game.match.value != null) {
      return OverlayPanel(
        title: 'Leave race?',
        children: [
          const Text('The race does not stop!', textAlign: TextAlign.center),
          FilledButton(
            onPressed: game.resumeRace,
            child: const Text('Keep racing'),
          ),
          OutlinedButton(
            onPressed: game.leaveMatch,
            child: const Text('Leave'),
          ),
          OutlinedButton(
            onPressed: game.openSettings,
            child: const Text('Settings'),
          ),
        ],
      );
    }
    return OverlayPanel(
      title: 'Paused',
      children: [
        FilledButton(onPressed: game.resumeRace, child: const Text('Resume')),
        OutlinedButton(
          onPressed: game.giveUp,
          child: const Text('Give up and collect coins'),
        ),
        OutlinedButton(
          onPressed: game.openSettings,
          child: const Text('Settings'),
        ),
      ],
    );
  }
}
