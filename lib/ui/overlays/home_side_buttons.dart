import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../game/game_sprites.dart';
import '../../models/race_stage.dart';
import '../game_style.dart';

/// A square light-blue button with a picture and a ribbon under it, as at the
/// sides of the home menu.
class SideTile extends StatelessWidget {
  const SideTile({
    super.key,
    required this.picture,
    required this.label,
    this.caption,
    this.onTap,
    this.highlighted = false,
    this.ribbon = const Color(0xFF2F6FD6),
  });

  final Widget picture;
  final String label;

  /// A smaller line under the ribbon.
  final String? caption;
  final VoidCallback? onTap;
  final bool highlighted;
  final Color ribbon;

  static const double size = 78;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: highlighted,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap ?? () {}, // A closed tile must not start the race.
        child: SizedBox(
          width: size,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: size,
                height: size,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFDDF0FF), Color(0xFF9CCBF2)],
                  ),
                  border: Border.all(
                    color: highlighted ? GameStyle.gold : Colors.white,
                    width: highlighted ? 4 : 3,
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x55000000), offset: Offset(0, 4)),
                  ],
                ),
                child: picture,
              ),
              Transform.translate(
                offset: const Offset(0, -8),
                child: Container(
                  constraints: const BoxConstraints(minWidth: size - 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: highlighted ? const Color(0xFFF09A1A) : ribbon,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: GameText(label, size: 15),
                  ),
                ),
              ),
              if (caption case final caption?)
                Transform.translate(
                  offset: const Offset(0, -7),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: GameText(caption, size: 13),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The stages as a column of tiles. The chosen one has a gold rim, closed
/// ones are dimmed with a lock and say what opens them.
class StageTiles extends StatelessWidget {
  const StageTiles({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.isUnlocked,
  });

  final ValueListenable<RaceStage> selected;
  final ValueChanged<RaceStage> onSelect;
  final bool Function(RaceStage) isUnlocked;

  static String _art(RaceStage stage) => switch (stage) {
    RaceStage.slope => Art.pine,
    RaceStage.street => Art.car,
    RaceStage.city => Art.houseStation,
    RaceStage.volcano => Art.volcanoSmall, // Not on the home menu.
    RaceStage.junction => Art.tent, // Not on the home menu.
    RaceStage.shrine => Art.guardianLion, // Not on the home menu.
  };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RaceStage>(
      valueListenable: selected,
      builder: (context, current, _) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          for (final stage in RaceStage.solo) _tile(stage, stage == current),
        ],
      ),
    );
  }

  Widget _tile(RaceStage stage, bool isSelected) {
    final isOpen = isUnlocked(stage);
    final picture = Image.asset(
      'assets/images/${_art(stage)}',
      cacheWidth: 192,
      fit: BoxFit.contain,
    );
    return SideTile(
      label: stage.title,
      caption: isOpen ? null : 'Win ${stage.unlockedBy!.title}',
      highlighted: isSelected,
      ribbon: isOpen ? const Color(0xFF2F6FD6) : const Color(0xFF6B7488),
      onTap: isOpen ? () => onSelect(stage) : null,
      picture: isOpen
          ? picture
          : Stack(
              alignment: Alignment.center,
              children: [
                Opacity(opacity: 0.45, child: picture),
                const Icon(Icons.lock, size: 34, color: GameStyle.navy),
              ],
            ),
    );
  }
}

/// Opens the races with friends: two creatures side by side.
class FriendsTile extends StatelessWidget {
  const FriendsTile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Widget creature(String art) =>
        Image.asset('assets/images/$art', cacheWidth: 160, fit: BoxFit.contain);
    return SideTile(
      label: 'FRIENDS',
      ribbon: const Color(0xFF1FA35A),
      onTap: onTap,
      picture: Stack(
        children: [
          Align(
            alignment: const Alignment(0.9, 0.4),
            child: FractionallySizedBox(
              widthFactor: 0.72,
              child: creature(Art.rival),
            ),
          ),
          Align(
            alignment: const Alignment(-0.9, 0.6),
            child: FractionallySizedBox(
              widthFactor: 0.72,
              child: creature('player/kid.png'),
            ),
          ),
        ],
      ),
    );
  }
}
