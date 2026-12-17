import 'package:flutter/material.dart';

/// Covers [child] with the splash image until [ready] completes and the image
/// has been visible for [minimumTime], then fades it away.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.ready, required this.child});

  static const Duration minimumTime = Duration(seconds: 2);
  static const Duration fadeTime = Duration(milliseconds: 500);

  static const ImageProvider image = AssetImage(
    'assets/images/splash/splashcreen.jpeg',
  );

  final Future<void> ready;
  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _fading = false;
  bool _gone = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _wait();
  }

  Future<void> _wait() async {
    // Decoding can take seconds on slow devices, so the clock starts after it.
    await precacheImage(SplashGate.image, context);
    await Future.wait([
      widget.ready,
      Future<void>.delayed(SplashGate.minimumTime),
    ]);
    if (mounted) setState(() => _fading = true);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!_gone)
          AnimatedOpacity(
            opacity: _fading ? 0 : 1,
            duration: SplashGate.fadeTime,
            onEnd: () => setState(() => _gone = true),
            // Opaque to touches, so the menu cannot be tapped through it.
            child: const AbsorbPointer(
              child: ColoredBox(
                color: Color(0xFF5248C8),
                child: Image(
                  image: SplashGate.image,
                  fit: BoxFit.cover,
                  semanticLabel: 'Loading',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
