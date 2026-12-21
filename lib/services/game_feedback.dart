import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'settings_service.dart';

/// The sound effects in `assets/audio/`, made by `tool/make_sounds.py`.
enum Sfx {
  launch(0.8),
  hit(1),
  bump(0.6),
  crunch(0.8),
  land(0.6),
  crystal(0.55),
  coin(0.4),
  ramp(0.7),
  beep(0.7),
  go(0.8),
  win(0.8),
  lose(0.7),
  tap(0.5),
  buy(0.6),

  /// The giant snowball of stage 4 rolling near the player.
  rumble(0.8);

  const Sfx(this.volume);

  /// Loudness next to the others. The files are all equally loud.
  final double volume;

  String get file => '$name.wav';

  /// Sounds that can follow each other quickly get more players, so that a
  /// new one does not cut off the last one.
  int get players => switch (this) {
    coin || crystal => 3,
    hit || bump || land || tap => 2,
    _ => 1,
  };
}

/// How strong a vibration is.
enum Buzz { light, medium, heavy }

/// Sounds and vibrations. The game tells it what happened; the settings
/// decide whether anything is heard or felt.
abstract class GameFeedback {
  Future<void> load();

  /// [volume] scales the sound's own loudness, 0..1.
  void play(Sfx sfx, {double volume = 1});

  void buzz(Buzz strength);
}

/// Does nothing. Tests use this.
class SilentFeedback implements GameFeedback {
  const SilentFeedback();

  @override
  Future<void> load() async {}

  @override
  void play(Sfx sfx, {double volume = 1}) {}

  @override
  void buzz(Buzz strength) {}
}

/// Plays through the phone's speaker and vibration motor.
class DeviceFeedback implements GameFeedback {
  DeviceFeedback(this.settings);

  final GameSettings settings;

  /// A few players per sound, used in turn.
  final Map<Sfx, List<AudioPlayer>> _players = {};
  final Map<Sfx, int> _next = {};

  /// Game sounds mix with the player's own music and, on iPhone, stay quiet
  /// when the ring switch is on silent.
  static final AudioContext _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  @override
  Future<void> load() async {
    try {
      await AudioPlayer.global.setAudioContext(_context);
      // SoundPool on Android starts sounds without delay.
      final mode = defaultTargetPlatform == TargetPlatform.android
          ? PlayerMode.lowLatency
          : PlayerMode.mediaPlayer;
      for (final sfx in Sfx.values) {
        final players = <AudioPlayer>[];
        for (var i = 0; i < sfx.players; i++) {
          final player = AudioPlayer()..audioCache = FlameAudio.audioCache;
          await player.setPlayerMode(mode);
          await player.setAudioContext(_context);
          await player.setReleaseMode(ReleaseMode.stop);
          await player.setSource(AssetSource(sfx.file));
          players.add(player);
        }
        _players[sfx] = players;
      }
    } catch (error) {
      // A phone without sound must still play the game.
      debugPrint('Sounds could not be loaded: $error');
    }
  }

  @override
  void play(Sfx sfx, {double volume = 1}) {
    if (!settings.sound.value) return;
    final players = _players[sfx];
    if (players == null || players.isEmpty) return; // Still loading.
    final index = (_next[sfx] ?? 0) % players.length;
    _next[sfx] = index + 1;
    unawaited(_start(players[index], sfx.volume * volume));
  }

  Future<void> _start(AudioPlayer player, double volume) async {
    try {
      await player.stop();
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player.resume();
    } catch (error) {
      debugPrint('A sound could not be played: $error');
    }
  }

  @override
  void buzz(Buzz strength) {
    if (!settings.vibration.value) return;
    unawaited(switch (strength) {
      Buzz.light => HapticFeedback.lightImpact(),
      Buzz.medium => HapticFeedback.mediumImpact(),
      Buzz.heavy => HapticFeedback.heavyImpact(),
    });
  }
}
