import 'package:flutter/material.dart';

/// Colours and text shared by the menu and the HUD.
abstract final class GameStyle {
  static const String fontFamily = 'LilitaOne';
  static const Color navy = Color(0xFF22335C);
  static const Color slate = Color(0xD93D5475);
  static const Color cyan = Color(0xFF5BE9FB);
  static const Color rival = Color(0xFFFF5A4F);
  static const Color gold = Color(0xFFFFC93F);
}

/// Chunky white text with a dark outline, readable on snow and sky.
class GameText extends StatelessWidget {
  const GameText(
    this.text, {
    super.key,
    required this.size,
    this.color = Colors.white,
  });

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Copies all around the letters make the outline, lower ones add depth.
    final o = (size * 0.065).clamp(1.0, 4.0);
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: GameStyle.fontFamily,
        fontSize: size,
        height: 1.05,
        color: color,
        shadows: [
          for (final (x, y) in const [
            (-1.0, 0.0),
            (1.0, 0.0),
            (0.0, -1.0),
            (-0.7, -0.7),
            (0.7, -0.7),
            (-0.8, 0.9),
            (0.8, 0.9),
            (0.0, 1.7),
          ])
            Shadow(color: GameStyle.navy, offset: Offset(x * o, y * o)),
        ],
      ),
    );
  }
}

/// Dark rounded label with a white rim.
class GamePill extends StatelessWidget {
  const GamePill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: GameStyle.slate,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white, width: 2.5),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 5, 14, 5),
      child: child,
    ),
  );
}
