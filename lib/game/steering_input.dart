import 'dart:math' as math;

import 'game_tuning.dart';

/// Turns held fingers into a direction: -1 is full left, 1 is full right.
///
/// A finger that stays where it landed steers to its half of the screen. One
/// that moves sideways works like a joystick around the place where it landed.
/// Both keep steering until the finger lifts. The newest finger counts.
class SteeringInput {
  final Map<int, _Touch> _touches = {};

  /// Player setting: above 1 a shorter slide steers fully.
  double sensitivity = 1;

  double get _radius => GameTuning.steerRadius / sensitivity;

  void press(int pointer, {required bool onRightHalf}) {
    _touches.remove(pointer); // So that it becomes the newest.
    _touches[pointer] = _Touch(onRightHalf ? 1 : -1);
  }

  void move(int pointer, double dx) => _touches[pointer]?.move(dx, _radius);

  void release(int pointer) => _touches.remove(pointer);

  void clear() => _touches.clear();

  void update(double dt) {
    for (final touch in _touches.values) {
      touch.held += dt;
    }
  }

  double get direction =>
      _touches.isEmpty ? 0 : _touches.values.last.direction(_radius);
}

class _Touch {
  _Touch(this.side);

  final double side;

  /// Seconds since it landed.
  double held = 0;

  /// Pixels from the middle of the joystick, which follows a finger that goes
  /// further, so that turning back works at once.
  double _offset = 0;
  bool _isJoystick = false;

  void move(double dx, double radius) {
    _offset = (_offset + dx).clamp(-radius, radius);
    if (_offset.abs() > GameTuning.steerDeadZone) _isJoystick = true;
  }

  double direction(double radius) {
    if (!_isJoystick) return held < GameTuning.steerHoldDelay ? 0 : side;
    const deadZone = GameTuning.steerDeadZone;
    final beyond = _offset.abs() - deadZone;
    if (beyond <= 0) return 0;
    return _offset.sign * math.min(beyond / (radius - deadZone), 1);
  }
}
