import 'dart:typed_data';
import 'dart:ui';

import '../perspective.dart';

/// A soft-edged band painted on the snow, such as ice or a sled's groove.
/// Built row by row from near to far; keeps its buffers between frames.
class GroundStrip {
  GroundStrip({required this.columns, required int maxRows})
    : _positions = Float32List(maxRows * columns * 2),
      _colors = Int32List(maxRows * columns),
      _indices = Uint16List(maxRows * (columns - 1) * 6),
      _maxRows = maxRows;

  final int columns;
  final int _maxRows;
  final Float32List _positions;
  final Int32List _colors;
  final Uint16List _indices;
  int _rows = 0;
  int _points = 0;
  int _corners = 0;
  bool _joined = false;

  static final Paint _paint = Paint();

  void clear() {
    _rows = 0;
    _points = 0;
    _corners = 0;
    _joined = false;
  }

  /// The next row starts a new band.
  void lift() => _joined = false;

  /// Starts a row. Must be followed by one [add] for each column.
  /// False when the strip is full.
  bool startRow() {
    if (_rows >= _maxRows) return false;
    if (_joined) {
      for (var c = 0; c < columns - 1; c++) {
        final v = _points + c;
        _indices[_corners++] = v - columns;
        _indices[_corners++] = v - columns + 1;
        _indices[_corners++] = v;
        _indices[_corners++] = v - columns + 1;
        _indices[_corners++] = v + 1;
        _indices[_corners++] = v;
      }
    }
    _joined = true;
    _rows++;
    return true;
  }

  void add(Perspective view, double lateral, double depth, int argb) {
    final point = view.projectFlat(lateral, depth);
    _positions[_points * 2] = point.dx;
    _positions[_points * 2 + 1] = point.dy;
    _colors[_points++] = argb;
  }

  void draw(Canvas canvas) {
    if (_corners == 0) return;
    final mesh = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_positions, 0, _points * 2),
      colors: Int32List.sublistView(_colors, 0, _points),
      indices: Uint16List.sublistView(_indices, 0, _corners),
    );
    canvas.drawVertices(mesh, BlendMode.dst, _paint);
    mesh.dispose();
  }
}

/// [rgb] with an opacity from 0 to 1.
int withOpacity(int rgb, double opacity) =>
    ((opacity.clamp(0.0, 1.0) * 255).round() << 24) | (rgb & 0xFFFFFF);

/// Mixes two opaque colours.
int mixColors(int a, int b, double t) {
  if (t <= 0) return a;
  if (t >= 1) return b;
  int channel(int shift) {
    final from = (a >> shift) & 0xFF;
    return from + ((((b >> shift) & 0xFF) - from) * t).round();
  }

  return 0xFF000000 | channel(16) << 16 | channel(8) << 8 | channel(0);
}
