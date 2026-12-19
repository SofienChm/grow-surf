import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../game/grow_surfers_game.dart';
import '../../services/game_feedback.dart';
import '../../services/settings_service.dart';
import '../game_style.dart';
import 'overlay_panel.dart';

/// The player's choices. Opens over the home menu or the pause screen.
class SettingsOverlay extends StatelessWidget {
  const SettingsOverlay({super.key, required this.game});

  final GrowSurfersGame game;

  @override
  Widget build(BuildContext context) {
    // Taps beside the card must not reach the menu below and start a race.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: OverlayPanel(
        title: 'Settings',
        children: [
          _SteeringSlider(settings: game.settings),
          _OnOff(
            label: 'Sound',
            value: game.settings.sound,
            onChanged: (on) {
              game.settings.setSound(on);
              if (on) game.feedback.play(Sfx.tap);
            },
          ),
          _OnOff(
            label: 'Vibration',
            value: game.settings.vibration,
            onChanged: (on) {
              game.settings.setVibration(on);
              if (on) game.feedback.buzz(Buzz.medium);
            },
          ),
          _OnOff(
            label: 'Steering numbers',
            value: game.settings.steeringNumbers,
            onChanged: game.settings.setSteeringNumbers,
          ),
          FilledButton(
            onPressed: game.closeSettings,
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}

class _SteeringSlider extends StatelessWidget {
  const _SteeringSlider({required this.settings});

  final GameSettings settings;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: settings.steering,
      builder: (context, value, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const GameText('Steering speed', size: 22),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: GameStyle.gold,
              thumbColor: GameStyle.gold,
              inactiveTrackColor: Colors.white38,
              trackHeight: 6,
            ),
            child: Slider(
              value: value,
              min: GameSettings.minSteering,
              max: GameSettings.maxSteering,
              divisions: 7,
              label: '${(value * 100).round()}%',
              onChanged: settings.setSteering,
            ),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text('Calm'), Text('Quick')],
          ),
        ],
      ),
    );
  }
}

class _OnOff extends StatelessWidget {
  const _OnOff({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final ValueListenable<bool> value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: value,
      builder: (context, on, _) => Row(
        children: [
          Expanded(child: GameText(label, size: 22)),
          Switch(
            value: on,
            onChanged: onChanged,
            activeThumbColor: GameStyle.navy,
            activeTrackColor: GameStyle.gold,
          ),
        ],
      ),
    );
  }
}
