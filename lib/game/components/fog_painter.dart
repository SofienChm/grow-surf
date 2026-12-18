import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import '../game_tuning.dart';
import '../perspective.dart';
import 'ground_strip.dart';

/// Where a building or a block of ice stands.
class BoxShape {
  const BoxShape({
    required this.length,
    required this.width,
    required this.height,
  });

  /// Metres along the way, lateral units across, metres high.
  final double length;
  final double width;
  final double height;
}

/// Draws pictures that fade into the fog: flat ones and boxes. The fog is
/// mixed in by the colours of the corners, so each picture is one draw call.
class FogPainter {
  /// A wall along the way is cut into cells, because the picture is stretched
  /// evenly inside each triangle: with few cells straight lines get wavy.
  static const int _cells = 8;
  static const int _rows = 6;
  static const int _boxPoints = (_cells + 1) * (_rows + 1) + 8;
  static const int _boxCorners = (_cells * _rows + 2) * 6;

  /// Boxes with the same picture one after another are drawn in one call,
  /// up to this many. About half the boxes of stage 3 follow one like them.
  static const int _batch = 24;
  static const int _maxPoints = _boxPoints * _batch;

  /// The side of a box that faces the way, and the side that faces the
  /// viewer, are darkened by these shares. The light comes from the left.
  static const int _shade = 0xFF3C5078;
  static const double _leftSide = 0.3;
  static const double _rightSide = 0.06;
  static const double _front = 0.14;
  static const int _roof = 0xFFF4F9FE;

  static final Float64List _identity = Float64List.fromList(const [
    1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, //
  ]);

  final Map<Image, Paint> _paints = {};
  final Float32List _points = Float32List(_maxPoints * 2);
  final Float32List _texture = Float32List(_maxPoints * 2);
  final Int32List _colors = Int32List(_maxPoints);
  final Uint16List _indices = Uint16List(_boxCorners * _batch);
  int _count = 0;
  int _corners = 0;

  /// Boxes waiting to be drawn, all with this picture and opacity.
  Image? _pendingImage;
  double _pendingOpacity = 1;

  /// Draws the boxes that wait. Call it before changing the canvas
  /// (translate, clip) or drawing anything else, and when done.
  void flush(Canvas canvas) {
    final image = _pendingImage;
    if (image == null) return;
    _pendingImage = null;
    _flush(canvas, image, _pendingOpacity);
  }

  /// Lets go of the pictures, so that their memory can be freed when the art
  /// of another stage is shown.
  void forgetPictures() {
    _pendingImage = null;
    _count = 0;
    _corners = 0;
    for (final paint in _paints.values) {
      (paint.shader as ImageShader?)?.dispose();
    }
    _paints.clear();
  }

  Paint _paintFor(Image image, double opacity) =>
      (_paints[image] ??= Paint()
          ..shader = ImageShader(
            image,
            TileMode.clamp,
            TileMode.clamp,
            _identity,
            filterQuality: FilterQuality.medium,
          ))
        ..color = Color.fromRGBO(255, 255, 255, opacity);

  void _point(double x, double y, double u, double v, int color) {
    _points[_count * 2] = x;
    _points[_count * 2 + 1] = y;
    _texture[_count * 2] = u;
    _texture[_count * 2 + 1] = v;
    _colors[_count++] = color;
  }

  void _quad(int a, int b, int c, int d) {
    // No list here: this runs thousands of times a frame in stage 3.
    _indices[_corners] = a;
    _indices[_corners + 1] = b;
    _indices[_corners + 2] = c;
    _indices[_corners + 3] = a;
    _indices[_corners + 4] = c;
    _indices[_corners + 5] = d;
    _corners += 6;
  }

  void _flush(Canvas canvas, Image image, double opacity) {
    if (_corners == 0) return;
    final mesh = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_points, 0, _count * 2),
      textureCoordinates: Float32List.sublistView(_texture, 0, _count * 2),
      colors: Int32List.sublistView(_colors, 0, _count),
      indices: Uint16List.sublistView(_indices, 0, _corners),
    );
    // The colour lies over the picture, but only where the picture is.
    canvas.drawVertices(mesh, BlendMode.dstATop, _paintFor(image, opacity));
    mesh.dispose();
    _count = 0;
    _corners = 0;
  }

  /// The colour to lay over a picture for some shade with fog in front of it.
  static int overlay(int shade, double amount, int fog, double fogAmount) {
    final opacity = 1 - (1 - amount) * (1 - fogAmount);
    if (opacity <= 0) return 0;
    return withOpacity(mixColors(shade, fog, fogAmount / opacity), opacity);
  }

  /// A flat picture, such as a tree.
  void draw(
    Canvas canvas,
    Sprite sprite,
    Rect target, {
    required int fog,
    required double fogAmount,
    double opacity = 1,
  }) {
    flush(canvas); // Normally done by the caller already.
    final src = sprite.src;
    // Half a pixel less, so that the edge does not smear.
    final from = src.deflate(0.5);
    final color = withOpacity(fog, fogAmount);
    _point(target.left, target.top, from.left, from.top, color);
    _point(target.right, target.top, from.right, from.top, color);
    _point(target.right, target.bottom, from.right, from.bottom, color);
    _point(target.left, target.bottom, from.left, from.bottom, color);
    _quad(0, 1, 2, 3);
    _flush(canvas, sprite.image, opacity);
  }

  /// A building beside the way. [near] is the depth of its front and [inner]
  /// the lateral position of the wall along the way. The picture is used for
  /// both walls; the roof is snow.
  void drawBox(
    Canvas canvas,
    Perspective view,
    Sprite sprite,
    BoxShape box, {
    required double near,
    required double inner,
    double opacity = 1,
  }) {
    final pending = _pendingImage;
    if (pending != null &&
        (!identical(pending, sprite.image) ||
            _pendingOpacity != opacity ||
            _count + _boxPoints > _maxPoints)) {
      flush(canvas);
    }
    final far = near + box.length;
    final focal = view.focal;
    final closest = math.max(GameTuning.despawnDepth + 1, -focal * 0.75);
    if (far <= closest) return;
    final from = math.max(near, closest);
    final side = inner.sign;
    final outer = inner + side * box.width;
    final theme = view.theme;
    final roof =
        view.course.height(math.max(0, view.travelled + near)) + box.height;

    final nearTop = view.screenYAt(roof, from);
    final farTop = view.screenYAt(roof, far);
    final xs = [
      view.screenX(inner, from),
      view.screenX(inner, far),
      view.screenX(outer, from),
      view.screenX(outer, far),
    ];
    if (xs.every((x) => x < -60) || xs.every((x) => x > view.width + 60)) {
      return;
    }
    if (math.min(nearTop, farTop) > view.height + 60) return;

    final src = sprite.src.deflate(0.5);
    int tone(double amount, double depth) =>
        overlay(_shade, amount, theme.fog, theme.fogAt(depth));

    /// Lower end of a wall: on the snow, or where a hill hides it.
    double foot(double lateral, double depth) {
      final bank = view.bankAt(lateral, depth);
      return math.min(
        view.project(lateral, depth).dy,
        view.crestY(depth, bank: bank),
      );
    }

    // Wall along the way. Cells get shorter towards the viewer, because the
    // picture is stretched evenly inside each one.
    final facesView = side < 0 ? xs[1] > xs[0] : xs[1] < xs[0];
    if (facesView) {
      final cells = from < 60 ? _cells : 2;
      final rows = from < 60 ? _rows : 2;
      final nearScale = view.depthScale(from);
      final farScale = view.depthScale(far);
      for (var i = 0; i <= cells; i++) {
        final scale = nearScale + (farScale - nearScale) * i / cells;
        final depth = i == 0
            ? from
            : i == cells
            ? far
            : focal / scale - focal;
        final along = (depth - near) / box.length;
        // Seen from the way, the front edge is left on the right side.
        final u = side < 0
            ? src.right - along * src.width
            : src.left + along * src.width;
        final x = view.screenX(inner, depth);
        final top = view.screenYAt(roof, depth);
        final color = tone(side < 0 ? _leftSide : _rightSide, depth);
        final bottom = math.max(top, foot(inner, depth));
        for (var row = 0; row <= rows; row++) {
          final down = row / rows;
          _point(
            x,
            top + (bottom - top) * down,
            u,
            src.top + src.height * down,
            color,
          );
          if (i == 0 || row == 0) continue;
          final here = _count - 1;
          final before = here - rows - 1;
          _quad(before - 1, here - 1, here, before);
        }
      }
    }

    // Wall towards the viewer.
    if (near >= closest) {
      final color = tone(_front, from);
      final first = _count;
      final flip = side < 0;
      final inU = flip ? src.right : src.left;
      final outU = flip ? src.left : src.right;
      final innerFoot = math.max(nearTop, foot(inner, from));
      final outerFoot = math.max(nearTop, foot(outer, from));
      _point(xs[0], nearTop, inU, src.top, color);
      _point(xs[2], nearTop, outU, src.top, color);
      _point(xs[2], outerFoot, outU, src.bottom, color);
      _point(xs[0], innerFoot, inU, src.bottom, color);
      _quad(first, first + 1, first + 2, first + 3);
    }

    // Roof, seen only from above.
    if (farTop < nearTop) {
      final first = _count;
      final color = mixColors(_roof, theme.fog, theme.fogAt((from + far) / 2));
      final u = src.center.dx, v = src.center.dy;
      _point(xs[0], nearTop, u, v, color);
      _point(xs[1], farTop, u, v, color);
      _point(xs[3], farTop, u, v, color);
      _point(xs[2], nearTop, u, v, color);
      _quad(first, first + 1, first + 2, first + 3);
    }
    // Drawn with the next ones that look alike, see [flush].
    _pendingImage = sprite.image;
    _pendingOpacity = opacity;
  }
}
