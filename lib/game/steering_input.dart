/// Turns fingers that slide sideways into a sideways move of the sled.
///
/// The sled follows the finger: it moves as far as the finger slides and stays
/// where the finger stops. A finger held still does nothing. Every finger on
/// the screen counts.
class SteeringInput {
  final Set<int> _down = {};
  double _pixels = 0;

  void press(int pointer) => _down.add(pointer);

  void move(int pointer, double dx) {
    if (_down.contains(pointer)) _pixels += dx;
  }

  void release(int pointer) => _down.remove(pointer);

  void clear() {
    _down.clear();
    _pixels = 0;
  }

  /// Pixels slid sideways since the last call, positive to the right.
  double take() {
    final pixels = _pixels;
    _pixels = 0;
    return pixels;
  }
}
