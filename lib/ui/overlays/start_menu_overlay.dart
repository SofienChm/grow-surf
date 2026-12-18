import 'package:flutter/material.dart';

import '../../game/game_sprites.dart';
import '../../game/grow_surfers_game.dart';
import '../../models/player_profile.dart';
import '../game_style.dart';
import 'coin_label.dart';
import 'home_side_buttons.dart';
import 'upgrade_card.dart';

/// Home menu: coins, the stage and its rival, side tiles for the stages and
/// friends, the three upgrade cards, and tap anywhere else to play.
class StartMenuOverlay extends StatelessWidget {
  const StartMenuOverlay({super.key, required this.game});

  final GrowSurfersGame game;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: game.prepareLaunch,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          // Two stages can have equal profiles but different rivals.
          child: ListenableBuilder(
            listenable: Listenable.merge([
              game.progression.profile,
              game.stage,
            ]),
            builder: (context, _) => _menu(game.progression.profile.value),
          ),
        ),
      ),
    );
  }

  Widget _menu(PlayerProfile profile) => Column(
    children: [
      Stack(
        alignment: Alignment.center,
        children: [
          GamePill(child: CoinLabel(profile.coins, size: 22)),
          Align(
            alignment: Alignment.centerLeft,
            child: _SettingsButton(onTap: game.openSettings),
          ),
        ],
      ),
      const SizedBox(height: 6),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: GameText(game.stage.value.place.toUpperCase(), size: 40),
      ),
      const SizedBox(height: 4),
      _rivalPill(),
      const SizedBox(height: 10),
      Expanded(
        flex: 5,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FriendsTile(onTap: game.openFriends),
            const Spacer(),
            // Taps on the tiles must not start the race.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              // Shrinks on short screens.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topRight,
                child: StageTiles(
                  selected: game.stage,
                  onSelect: game.selectStage,
                  isUnlocked: game.progression.isUnlocked,
                ),
              ),
            ),
          ],
        ),
      ),
      const FittedBox(child: GameText('TAP TO PLAY', size: 34)),
      // Keeps the character visible between the text and the cards.
      const Spacer(flex: 4),
      // Taps between or on the cards must not start the race.
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.only(top: 10, right: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 12,
              children: [
                for (final kind in UpgradeKind.values)
                  Expanded(
                    child: UpgradeCard(
                      kind: kind,
                      profile: profile,
                      onBuy: () => game.progression.buyUpgrade(kind),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  /// The rival to beat, in a gold bar like a prize.
  Widget _rivalPill() => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFD94A), Color(0xFFF2A91C)],
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: GameStyle.navy, width: 2.5),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(6, 3, 14, 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Image.asset(
            'assets/images/${Art.rival}',
            width: 34,
            height: 34,
            cacheWidth: 128,
          ),
          GameText('Rival ${game.rivalSpeedKmh.round()} km/h', size: 18),
        ],
      ),
    ),
  );
}

/// A round gear button that opens the settings.
class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Settings',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: GameStyle.slate,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
        ),
        child: const Icon(Icons.settings_rounded, color: Colors.white),
      ),
    ),
  );
}
