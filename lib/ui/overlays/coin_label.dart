import 'package:flutter/material.dart';

import '../../game/game_sprites.dart';
import '../game_style.dart';

/// A coin (or crystal) followed by an amount.
class CoinLabel extends StatelessWidget {
  const CoinLabel(this.amount, {super.key, this.size = 16}) : _art = Art.coin;

  const CoinLabel.crystals(this.amount, {super.key, this.size = 16})
    : _art = Art.crystal;

  final int amount;
  final double size;
  final String _art;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Image.asset(
          'assets/images/$_art',
          width: size * 1.3,
          height: size * 1.3,
          cacheWidth: 128,
        ),
        GameText('$amount', size: size),
      ],
    );
  }
}
