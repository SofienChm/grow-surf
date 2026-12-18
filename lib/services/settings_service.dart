import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Choices of the player that stay on the phone. Sound and vibration go here
/// too once the game has them.
class GameSettings {
  /// Kept only while the app runs. Tests use this.
  GameSettings() : _saves = false;

  /// Kept on the phone.
  GameSettings.saved() : _saves = true;

  final bool _saves;

  static const double minSteering = 0.7;
  static const double maxSteering = 1.4;
  static const String _steeringKey = 'settings.steering';

  /// How fast the sled moves across the slope, and how short a slide of the
  /// finger steers fully. 1 is normal.
  ValueListenable<double> get steering => _steering;
  final ValueNotifier<double> _steering = ValueNotifier(1);

  Future<void> load() async {
    if (!_saves) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _steering.value = _clampSteering(prefs.getDouble(_steeringKey) ?? 1);
    } catch (error) {
      debugPrint('Settings could not be loaded: $error');
    }
  }

  void setSteering(double value) {
    _steering.value = _clampSteering(value);
    if (!_saves) return;
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setDouble(_steeringKey, _steering.value))
        .catchError((Object error) {
          debugPrint('Settings could not be saved: $error');
          return false;
        });
  }

  static double _clampSteering(double value) =>
      value.clamp(minSteering, maxSteering).toDouble();
}
