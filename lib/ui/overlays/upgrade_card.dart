import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../game/game_sprites.dart';
import '../../models/evolution_stage.dart';
import '../../models/player_profile.dart';
import '../game_style.dart';
import 'coin_label.dart';

/// One upgrade on the home menu: title, level badge, a picture of what it
/// improves, pips up to the next new look, and the UPGRADE button.
/// The whole card buys, not only the button.
class UpgradeCard extends StatelessWidget {
  const UpgradeCard({
    super.key,
    required this.kind,
    required this.profile,
    required this.onBuy,
  });

  final UpgradeKind kind;
  final PlayerProfile profile;
  final VoidCallback onBuy;

  /// Title, pip colour, button colours (top, bottom).
  (String, Color, Color, Color) get _look => switch (kind) {
    UpgradeKind.sled => (
      'SLED',
      const Color(0xFF4CC9FF),
      const Color(0xFF6FD3FF),
      const Color(0xFF2A8BE0),
    ),
    UpgradeKind.grow => (
      'GROW',
      const Color(0xFFC08CFF),
      const Color(0xFFB58AF5),
      const Color(0xFF7440C9),
    ),
    UpgradeKind.income => (
      'INCOME',
      const Color(0xFFFFC93F),
      const Color(0xFFC98A4B),
      const Color(0xFF8A5527),
    ),
  };

  /// Filled and total pips. They fill up to the next new look: a new sled
  /// every four levels, a new age, or every five income levels.
  (int, int) get _pips {
    final level = profile.levelOf(kind);
    switch (kind) {
      case UpgradeKind.sled:
        return ((level - 1) % 4 + 1, 4);
      case UpgradeKind.grow:
        final stage = profile.stage;
        final end = stage.next?.growLevelRequired ?? 21;
        return (
          level - stage.growLevelRequired + 1,
          end - stage.growLevelRequired,
        );
      case UpgradeKind.income:
        return ((level - 1) % 5 + 1, 5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (title, pipColor, top, bottom) = _look;
    final affordable = profile.canBuy(kind);
    final maxed = profile.isMaxed(kind);
    return Semantics(
      button: true,
      enabled: affordable,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: affordable ? onBuy : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFF2B3D66),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFDCE8F5), width: 3),
                boxShadow: const [
                  BoxShadow(color: Color(0x55000000), offset: Offset(0, 4)),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 5,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 2, right: 22),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: GameText(title, size: 17),
                        ),
                      ),
                    ),
                    AspectRatio(aspectRatio: 1.25, child: _picture()),
                    _pipRow(pipColor),
                    _button(top, bottom, affordable: affordable, maxed: maxed),
                  ],
                ),
              ),
            ),
            Positioned(top: -11, right: -9, child: _badge()),
          ],
        ),
      ),
    );
  }

  Widget _picture() => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF4F9FF), Color(0xFFC9E2F7)],
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // A little snow mound for the item to stand on.
          const Align(
            alignment: Alignment(0, 1.25),
            child: FractionallySizedBox(
              widthFactor: 1.2,
              heightFactor: 0.42,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.all(Radius.elliptical(200, 60)),
                ),
              ),
            ),
          ),
          Padding(padding: const EdgeInsets.all(6), child: _item()),
          if (_caption case final caption?)
            Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 5, 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: GameText(caption, size: 22),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  String? get _caption => switch (kind) {
    UpgradeKind.sled => null,
    UpgradeKind.grow => profile.stage.name,
    UpgradeKind.income => 'x${profile.incomeMultiplier.toStringAsFixed(1)}',
  };

  Widget _item() => switch (kind) {
    UpgradeKind.sled => Image.asset(
      'assets/images/${Art.sleds[math.min((profile.sledLevel - 1) ~/ 4, Art.sleds.length - 1)]}',
      cacheWidth: 256,
      fit: BoxFit.contain,
    ),
    UpgradeKind.grow => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _CreaturePicture(profile.stage),
    ),
    UpgradeKind.income => const _CoinPile(),
  };

  Widget _pipRow(Color color) {
    final (filled, total) = _pips;
    return SizedBox(
      height: 11,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 3,
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: i < filled ? color : const Color(0xFF7D8FB0),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _button(
    Color top,
    Color bottom, {
    required bool affordable,
    required bool maxed,
  }) {
    Color tone(Color c) =>
        affordable ? c : Color.lerp(c, const Color(0xFF5A6478), 0.6)!;
    return Container(
      // Fixed, so that a MAX card is as tall as the others.
      height: 52,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1B2747), width: 2),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.5, 0.5, 1],
          colors: [tone(top), tone(top), tone(bottom), tone(bottom)],
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: maxed
            ? const GameText('MAX', size: 22)
            : Column(
                children: [
                  const GameText('UPGRADE', size: 17),
                  CoinLabel(profile.costOf(kind), size: 16),
                ],
              ),
      ),
    );
  }

  Widget _badge() => Container(
    width: 34,
    height: 34,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFF2B3D66),
      shape: BoxShape.circle,
      border: Border.all(color: const Color(0xFFDCE8F5), width: 3),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: GameText('${profile.levelOf(kind)}', size: 17),
      ),
    ),
  );
}

/// The creature of an age stage. The Baby is the first pose of its sheet.
class _CreaturePicture extends StatelessWidget {
  const _CreaturePicture(this.stage);

  final EvolutionStage stage;

  @override
  Widget build(BuildContext context) {
    final path = 'assets/images/${stage.spritePath}';
    if (!stage.hasPoses) {
      return Image.asset(path, cacheWidth: 256, fit: BoxFit.contain);
    }
    // The sheet has five columns and two rows of square poses.
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, box) {
          final s = box.maxWidth;
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: s * 5,
              maxWidth: s * 5,
              minHeight: s * 2,
              maxHeight: s * 2,
              child: Image.asset(path, cacheWidth: 960, fit: BoxFit.fill),
            ),
          );
        },
      ),
    );
  }
}

/// Three coins in a little heap.
class _CoinPile extends StatelessWidget {
  const _CoinPile();

  @override
  Widget build(BuildContext context) {
    Widget coin() => Image.asset(
      'assets/images/${Art.coin}',
      cacheWidth: 160,
      fit: BoxFit.contain,
    );
    return Stack(
      children: [
        Align(
          alignment: const Alignment(-0.75, 0.3),
          child: FractionallySizedBox(widthFactor: 0.5, child: coin()),
        ),
        Align(
          alignment: const Alignment(0.75, 0.3),
          child: FractionallySizedBox(widthFactor: 0.5, child: coin()),
        ),
        Align(
          alignment: const Alignment(0, -0.6),
          child: FractionallySizedBox(widthFactor: 0.6, child: coin()),
        ),
      ],
    );
  }
}
