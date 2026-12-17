import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../models/race_stage.dart';
import '../game_style.dart';

/// One button for each stage; the chosen one is gold, closed ones have a lock.
class StageSelector extends StatelessWidget {
  const StageSelector({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.isUnlocked,
  });

  final ValueListenable<RaceStage> selected;
  final ValueChanged<RaceStage> onSelect;
  final bool Function(RaceStage) isUnlocked;

  @override
  Widget build(BuildContext context) {
    // Taps between the buttons must not start the race.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: ValueListenableBuilder<RaceStage>(
          valueListenable: selected,
          builder: (context, current, _) => Row(
            spacing: 10,
            children: [
              for (final stage in RaceStage.values)
                Expanded(child: _button(stage, isSelected: stage == current)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(RaceStage stage, {required bool isSelected}) {
    final isOpen = isUnlocked(stage);
    return Semantics(
      button: true,
      enabled: isOpen,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFF09A1A) : GameStyle.slate,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? Colors.white : Colors.white60,
              width: 3,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: isOpen ? () => onSelect(stage) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        if (!isOpen)
                          const Icon(Icons.lock, size: 20, color: Colors.white),
                        GameText(stage.title, size: 22),
                      ],
                    ),
                    GameText(
                      isOpen ? stage.place : 'Win ${stage.unlockedBy!.title}',
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
