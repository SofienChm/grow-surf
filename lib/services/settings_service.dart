import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Choices of the player that stay on the phone.
class GameSettings {
  /// Kept only while the app runs. Tests use this.
  GameSettings() : _saves = false;

  /// Kept on the phone.
  GameSettings.saved() : _saves = true;

  final bool _saves;

  static const double minSteering = 0.7;
  static const double maxSteering = 1.4;
  static const String _steeringKey = 'settings.steering';
  static const String _soundKey = 'settings.sound';
  static const String _vibrationKey = 'settings.vibration';

  /// How fast the sled moves across the slope, and how short a slide of the
  /// finger steers fully. 1 is normal.
  ValueListenable<double> get steering => _steering;
  final ValueNotifier<double> _steering = ValueNotifier(1);

  /// Sound effects on or off.
  ValueListenable<bool> get sound => _sound;
  final ValueNotifier<bool> _sound = ValueNotifier(true);

  /// Vibration on hits, landings and boosts on or off.
  ValueListenable<bool> get vibration => _vibration;
  final ValueNotifier<bool> _vibration = ValueNotifier(true);

  /// Shows the steering numbers on the race screen, for tuning. Not saved.
  ValueListenable<bool> get steeringNumbers => _steeringNumbers;
  final ValueNotifier<bool> _steeringNumbers = ValueNotifier(false);

  void setSteeringNumbers(bool on) => _steeringNumbers.value = on;

  Future<void> load() async {
    if (!_saves) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _steering.value = _clampSteering(prefs.getDouble(_steeringKey) ?? 1);
      _sound.value = prefs.getBool(_soundKey) ?? true;
      _vibration.value = prefs.getBool(_vibrationKey) ?? true;
    } catch (error) {
      debugPrint('Settings could not be loaded: $error');
    }
  }

  void setSteering(double value) {
    _steering.value = _clampSteering(value);
    _save((prefs) => prefs.setDouble(_steeringKey, _steering.value));
  }

  void setSound(bool on) {
    _sound.value = on;
    _save((prefs) => prefs.setBool(_soundKey, on));
  }

  void setVibration(bool on) {
    _vibration.value = on;
    _save((prefs) => prefs.setBool(_vibrationKey, on));
  }

  void _save(Future<bool> Function(SharedPreferences prefs) write) {
    if (!_saves) return;
    SharedPreferences.getInstance().then(write).catchError((Object error) {
      debugPrint('Settings could not be saved: $error');
      return false;
    });
  }

  static double _clampSteering(double value) =>
      value.clamp(minSteering, maxSteering).toDouble();
}
