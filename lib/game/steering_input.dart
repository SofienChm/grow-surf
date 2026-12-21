/// A floating stick, as in Sled Surfers: it appears where a finger touches
/// down, and how far the finger is to the side of that place says how hard
/// the sled turns. Holding the finger to the side keeps turning; bringing it
/// back to where it touched down stops turning.
///
/// Only one finger steers: the first one down. When it lifts, the stick is
/// gone, even if other fingers are still on the screen.
class SteeringInput {
  int? _owner;
  double _originX = 0;
  double _originY = 0;
  double _x = 0;

  /// True while a finger holds the stick.
  bool get isActive => _owner != null;

  /// Where the finger touched down, in screen pixels.
  double get originX => _originX;
  double get originY => _originY;

  /// How far the finger is to the side of [originX], in pixels.
  double get offset => _owner == null ? 0 : _x - _originX;

  /// Takes the stick if no other finger has it.
  void press(int pointer, double x, double y) {
    if (_owner != null) return;
    _owner = pointer;
    _originX = x;
    _originY = y;
    _x = x;
  }

  /// Follows the finger. Only the sideways part counts.
  void move(int pointer, double dx) {
    if (pointer == _owner) _x += dx;
  }

  /// Moves the place where the finger touched down to where it is now, so
  /// that what it did before (the slingshot pull) does not steer.
  void recentre() => _originX = _x;

  void release(int pointer) {
    if (pointer == _owner) _owner = null;
  }

  void clear() => _owner = null;

  /// -1 (full left) to 1 (full right). [range] is the finger offset in
  /// pixels for a full stick.
  double value(double range) =>
      range <= 0 ? 0 : (offset / range).clamp(-1.0, 1.0);
}
