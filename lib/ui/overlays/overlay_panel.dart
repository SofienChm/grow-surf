import 'package:flutter/material.dart';

import '../game_style.dart';

/// Dimmed backdrop with a centred card, shared by all full-screen overlays.
class OverlayPanel extends StatelessWidget {
  const OverlayPanel({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x8022335C),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 340),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF3C8FE6), Color(0xFF2458B8)],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white, width: 4),
              ),
              child: DefaultTextStyle.merge(
                style: const TextStyle(fontSize: 18, color: Colors.white),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [GameText(title, size: 40), ...children],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
