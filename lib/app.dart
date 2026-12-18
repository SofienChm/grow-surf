import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game/grow_surfers_game.dart';
import 'services/ad_reward_service.dart';
import 'services/game_feedback.dart';
import 'services/progression_service.dart';
import 'services/settings_service.dart';
import 'ui/overlays/friends_menu_overlay.dart';
import 'ui/overlays/friends_results_overlay.dart';
import 'ui/overlays/game_over_overlay.dart';
import 'ui/overlays/hud_overlay.dart';
import 'ui/overlays/launch_overlay.dart';
import 'ui/overlays/pause_overlay.dart';
import 'ui/overlays/settings_overlay.dart';
import 'ui/overlays/start_menu_overlay.dart';
import 'ui/game_style.dart';
import 'ui/splash_gate.dart';

class GrowSurfersApp extends StatefulWidget {
  const GrowSurfersApp({super.key, this.game});

  /// Lets tests supply a game with fixed randomness or fake services.
  final GrowSurfersGame? game;

  @override
  State<GrowSurfersApp> createState() => _GrowSurfersAppState();
}

class _GrowSurfersAppState extends State<GrowSurfersApp> {
  late final GrowSurfersGame _game = widget.game ?? _makeGame();

  static GrowSurfersGame _makeGame() {
    final settings = GameSettings.saved();
    return GrowSurfersGame(
      progression: SavedProgressionService(),
      ads: const NoAdRewardService(),
      settings: settings,
      feedback: DeviceFeedback(settings),
    );
  }

  static const TextStyle _buttonText = TextStyle(
    fontFamily: GameStyle.fontFamily,
    fontSize: 22,
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Grow Surfers',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: GameStyle.fontFamily,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: GameStyle.gold,
            foregroundColor: GameStyle.navy,
            minimumSize: const Size(0, 54),
            textStyle: _buttonText,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Colors.white, width: 2),
            minimumSize: const Size(0, 54),
            textStyle: _buttonText.copyWith(fontSize: 17),
          ),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2F7FE6),
          brightness: Brightness.dark,
        ),
      ),
      home: Scaffold(
        // The keyboard for names and codes must not shrink the game.
        resizeToAvoidBottomInset: false,
        body: SplashGate(
          ready: _game.loaded,
          child: GameWidget<GrowSurfersGame>(
            game: _game,
            initialActiveOverlays: const [GameOverlays.startMenu],
            overlayBuilderMap: {
              GameOverlays.startMenu: (_, game) => StartMenuOverlay(game: game),
              GameOverlays.launch: (_, game) => LaunchOverlay(game: game),
              GameOverlays.hud: (_, game) => HudOverlay(game: game),
              GameOverlays.pause: (_, game) => PauseOverlay(game: game),
              GameOverlays.gameOver: (_, game) => GameOverOverlay(game: game),
              GameOverlays.friendsMenu: (_, game) =>
                  FriendsMenuOverlay(game: game),
              GameOverlays.friendsResults: (_, game) =>
                  FriendsResultsOverlay(game: game),
              GameOverlays.settings: (_, game) => SettingsOverlay(game: game),
            },
          ),
        ),
      ),
    );
  }
}
