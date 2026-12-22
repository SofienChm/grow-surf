import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../models/race_stage.dart';
import '../course.dart';
import '../game_tuning.dart';
import '../grow_surfers_game.dart';
import '../perspective.dart';
import '../stage_theme.dart';
import 'ground_strip.dart';

/// Sky, the sliding backdrop and the snow: dunes, banks and ice.
class TrackBackgroundComponent extends Component
    with HasGameReference<GrowSurfersGame> {
  TrackBackgroundComponent() : super(priority: -1000);

  /// Extra picture around the screen, needed when the camera rolls or shakes.
  static const double overscan = 70;

  static const int _bank = 0xFF9DBFEB;
  static const int _hill = 0xFFFDFEFF;
  static const int _hillShade = 0xFFC3D8F5;
  static const int _ice = 0xFF5E8ED0;
  static const int _iceLight = 0xFF86B4E8;

  // Stage 2: packed snow on a street, with the road showing in the wheel
  // tracks.
  static const int _street = 0xFFDCE5F1;
  static const int _streetShade = 0xFFB3C3DB;
  static const int _asphalt = 0xFF7285A3;
  static const int _pavement = 0xFFF3F7FD;

  /// Middle and half width of the wheel tracks, in lateral units.
  static const List<double> _wheelTracks = [-1.62, -0.82, 0.82, 1.62];
  static const double _wheelHalfWidth = 0.13;

  // The snow mesh. Rows stick to world positions, so that the shading moves
  // with the ground: fine rows near the viewer, coarse ones far away.
  static const int _fineRow = 2;
  static const int _coarseRow = 6;
  static const double _fineDepth = 66;

  /// Beyond this depth rows are a pixel or two apart and lie in fog, so every
  /// second one is left out. Matters in stage 3, which is drawn to 420 m.
  static const int _farRow = 12;
  static const double _farDepth = 180;

  /// On the slope: share of the half width. Beyond it: lateral units past the
  /// edge.
  static const List<double> _inner = [0, 0.14, 0.28, 0.42, 0.56, 0.7];
  static const List<double> _outer = [
    -0.36, -0.2, -0.05, 0.1, 0.25, 0.42, 0.65, 1, 1.6, 2.6, 4.5, 9, 24, 170, //
  ];
  static const int _side = 20; // _inner + _outer
  static const int _columns = _side * 2 - 1;
  static const int _maxRows = 112;

  final Float32List _positions = Float32List(_maxRows * _columns * 2);
  final Int32List _colors = Int32List(_maxRows * _columns);
  final Uint16List _indices = Uint16List(_maxRows * (_columns - 1) * 6);
  final List<int> _rows = [];

  /// Colours by world row. They never change, only the haze over them does.
  final Map<int, Int32List> _rowColors = {};

  final GroundStrip _iceStrip = GroundStrip(columns: 6, maxRows: 100);
  final GroundStrip _lavaStrip = GroundStrip(
    columns: _lavaProfile.length,
    maxRows: 90,
  );

  // Stage 5: a railway across the way. Along it (metres from its near
  // edge, colour): a bed of grey gravel with two dark rails on it. Each
  // colour change comes twice, so that the edges are sharp.
  static const int _gravel = 0xFF8E939B;
  static const int _rail = 0xFF3A3D44;
  static const List<(double, int)> _railProfile = [
    (0, _gravel),
    (0.9, _gravel),
    (0.9, _rail),
    (1.08, _rail),
    (1.08, _gravel),
    (2.2, _gravel),
    (2.2, _rail),
    (2.38, _rail),
    (2.38, _gravel),
    (3.2, _gravel),
  ];
  final GroundStrip _railStrip = GroundStrip(columns: 5, maxRows: 40);

  // Stage 4: the lava river. Across it (share of the width, colour,
  // opacity): glowing snow, dark crust at the shores, bright lava between.
  static const int _lavaCrust = 0xFF3B1D15;
  static const int _lavaHot = 0xFFFF6A14;
  static const int _lavaBright = 0xFFFFC447;
  static const List<(double, int, double)> _lavaProfile = [
    (-1.25, _lavaHot, 0),
    (-1.05, _lavaCrust, 0.95),
    (-0.8, _lavaHot, 1),
    (-0.3, _lavaBright, 1),
    (0.25, _lavaHot, 1),
    (0.75, _lavaBright, 1),
    (1.05, _lavaCrust, 0.95),
    (1.25, _lavaHot, 0),
  ];
  double _time = 0;
  final GroundStrip _wheelStrip = GroundStrip(
    columns: _wheelTracks.length * 4,
    maxRows: 110,
  );
  final Path _path = Path();

  static final Paint _plain = Paint();
  static final Paint _picture = Paint()..filterQuality = FilterQuality.medium;
  static final Paint _mark = Paint()..color = const Color(0x597FA6DE);
  static final Paint _glint = Paint()..color = const Color(0xB3FFFFFF);
  static final Paint _crack = Paint()..color = const Color(0x9EF2FAFF);
  static final Paint _laneLine = Paint()..color = const Color(0xCCF2B93B);
  static final Paint _finishLight = Paint()..color = const Color(0xFFFFFFFF);
  static final Paint _finishDark = Paint()..color = const Color(0xFF2B2654);
  static final Paint _farShadow = Paint()..color = const Color(0x55406CA8);
  final Paint _haze = Paint();
  final Paint _sky = Paint();
  double _skyHeight = 0;
  StageTheme? _skyTheme;
  final Map<Color, Paint> _tinted = {};

  /// How much the skyline shows, 0..1.
  double _cityInSight = 0;

  void reset() {
    _rowColors.clear();
    _cityInSight = _seesCity ? 1 : 0;
  }

  bool get _seesCity => const {
    Biome.city,
    Biome.ledge,
    Biome.cliff,
    Biome.downtown,
    Biome.junctionStreet,
    Biome.apartmentStreet,
    Biome.highway,
    Biome.bigCliff,
    Biome.railValley,
  }.contains(game.perspective.course.biomeAt(game.player.travelled));

  @override
  void update(double dt) {
    _time += dt;
    final target = _seesCity ? 1.0 : 0.0;
    _cityInSight += (target - _cityInSight) * (1 - math.exp(-dt / 0.8));
  }

  @override
  void render(Canvas canvas) {
    final view = game.perspective;
    final travelled = view.travelled;
    _renderBackdrop(canvas, view);
    _renderSnow(canvas, view, travelled);
    if (view.course.isStreet) _renderStreet(canvas, view, travelled);
    _renderIce(canvas, view, travelled);
    if (view.course.lava.isNotEmpty) _renderLava(canvas, view, travelled);
    if (view.course.rails.isNotEmpty) _renderRails(canvas, view, travelled);
    _renderMarks(canvas, view, travelled);
    _renderFarShadow(canvas, view);
    _renderFinishLine(canvas, view, view.course.raceLength - travelled);
  }

  // ------------------------------------------------------------ Backdrop

  void _renderBackdrop(Canvas canvas, Perspective view) {
    final horizon = view.horizonY;
    final theme = view.theme;
    if (_skyHeight != view.height || _skyTheme != theme) {
      _skyHeight = view.height;
      _skyTheme = theme;
      _haze.color = Color(theme.fog);
      _sky.shader = Gradient.linear(
        Offset.zero,
        Offset(0, view.height * 0.36),
        theme.sky,
        const [0, 0.55, 1],
      );
    }
    // The sky moves up and down with the horizon.
    final skyTop = horizon - view.height * 0.34;
    canvas.save();
    canvas.translate(0, skyTop);
    canvas.drawRect(
      Rect.fromLTRB(
        -overscan,
        -overscan - skyTop,
        view.width + overscan,
        view.height,
      ),
      _sky,
    );
    canvas.restore();

    for (final layer in theme.layers) {
      if (!layer.inFront) _renderLayer(canvas, view, layer);
    }
    canvas.drawRect(
      Rect.fromLTRB(
        -overscan,
        horizon + 1,
        view.width + overscan,
        view.height + overscan,
      ),
      _haze,
    );
    for (final layer in theme.layers) {
      if (layer.inFront) _renderLayer(canvas, view, layer);
    }
  }

  /// Repeats a picture sideways.
  void _renderLayer(Canvas canvas, Perspective view, BackdropLayer layer) {
    final opacity = layer.onlyNearCity ? _cityInSight : 1.0;
    if (opacity < 0.02) return;
    final tint = layer.tint;
    final paint = tint == null
        ? _picture
        : _tinted[tint] ??= (Paint()
            ..filterQuality = FilterQuality.medium
            ..colorFilter = ColorFilter.mode(tint, BlendMode.modulate));
    paint.color = Color.fromRGBO(255, 255, 255, opacity);
    final height = view.height * layer.height;
    final ground = layer.onFarEdge ? view.farEdgeY : view.horizonY;
    final bottom = ground - view.height * layer.raise + layer.sink;
    final sprite = game.sprites[layer.art];
    final width = height * sprite.srcSize.x / sprite.srcSize.y;
    final pan = view.yaw * view.yawPixels + view.cameraLateral * 12;
    // At the start the middle of the picture is in the middle of the screen.
    final left = view.width / 2 - width / 2 - pan * layer.rate;
    var x = left - ((left + overscan) / width).ceilToDouble() * width;
    for (; x < view.width + overscan; x += width) {
      sprite.renderRect(
        canvas,
        Rect.fromLTWH(x, bottom - height, width + 0.5, height),
        overridePaint: paint,
      );
    }
  }

  // ---------------------------------------------------------------- Snow

  void _renderSnow(Canvas canvas, Perspective view, double travelled) {
    _rows.clear();
    var at =
        ((travelled + GameTuning.despawnDepth) / _fineRow).floor() * _fineRow;
    final nearest = at;
    _rowColors.removeWhere((row, _) => row < nearest);
    final coarseFrom =
        ((travelled + _fineDepth) / _coarseRow).ceil() * _coarseRow;
    for (; at < coarseFrom; at += _fineRow) {
      _rows.add(at);
    }
    final farFrom = ((travelled + _farDepth) / _farRow).ceil() * _farRow;
    for (; at < farFrom; at += _coarseRow) {
      _rows.add(at);
    }
    // Rows stay on world positions, also where the spacing changes.
    for (at = farFrom; at <= travelled + view.theme.drawDepth; at += _farRow) {
      _rows.add(at);
    }

    var v = 0;
    var n = 0;
    // From far to near, so that closer hills cover the ones behind.
    for (var r = _rows.length - 1; r >= 0; r--) {
      final world = _rows[r];
      final depth = world - travelled;
      final haze = view.theme.fogAt(depth);
      view.selectRow(depth);
      final colors = _rowColors[world] ??= _colorRow(world);
      for (var c = 0; c < _columns; c++) {
        final lateral = _columnLateral(c, view.rowHalfWidth);
        _positions[v * 2] = view.rowX(lateral);
        _positions[v * 2 + 1] = view.rowY(lateral);
        _colors[v] = mixColors(colors[c], view.theme.fog, haze);
        if (r > 0 && c < _columns - 1) {
          _indices[n++] = v;
          _indices[n++] = v + 1;
          _indices[n++] = v + _columns;
          _indices[n++] = v + 1;
          _indices[n++] = v + _columns + 1;
          _indices[n++] = v + _columns;
        }
        v++;
      }
    }
    final mesh = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_positions, 0, v * 2),
      colors: Int32List.sublistView(_colors, 0, v),
      indices: Uint16List.sublistView(_indices, 0, n),
    );
    canvas.drawVertices(mesh, BlendMode.dst, _plain);
    mesh.dispose();
  }

  static double _columnLateral(int column, double halfWidth) {
    final i = column - (_side - 1);
    final k = i.abs();
    final lateral = k < _inner.length
        ? _inner[k] * halfWidth
        : halfWidth + _outer[k - _inner.length];
    return i < 0 ? -lateral : lateral;
  }

  Int32List _colorRow(int world) {
    final course = game.perspective.course;
    final at = world.toDouble();
    final halfWidth = course.halfWidth(at);
    final slope = course.slope(at);
    // Light and dark bands show the movement, like on a road.
    final band = (world ~/ 8).isEven ? 0.0 : 0.2;
    final colors = Int32List(_columns);
    for (var c = 0; c < _columns; c++) {
      final lateral = _columnLateral(c, halfWidth);
      colors[c] = course.isStreet
          ? _streetColor(lateral, halfWidth, at, slope, band)
          : _snowColor(course.theme, lateral, halfWidth, at, slope, band);
    }
    return colors;
  }

  /// Light comes from the upper left, so the left wall is the shaded one.
  static int _snowColor(
    StageTheme theme,
    double lateral,
    double halfWidth,
    double at,
    double slope,
    double band,
  ) {
    final beyond = lateral.abs() - halfWidth;
    final wave =
        0.5 +
        0.28 * math.sin(at * 0.21 + lateral * 1.7) +
        0.22 * math.sin(at * 0.09 - lateral * 2.6);
    // Falling ground lies in the shade, rising ground catches the light.
    final fall = (-slope * 4.2).clamp(0.0, 0.85);
    final rise = (slope * 3).clamp(0.0, 0.6);
    var color = mixColors(theme.snowLight, theme.snowShade, wave * 0.45 + band);
    if (beyond > 0.42) {
      color = mixColors(
        _hill,
        _hillShade,
        wave * (lateral < 0 ? 1.2 : 0.8) * math.min(1, (beyond - 0.3) * 2),
      );
    } else if (beyond > -GameTuning.bankInside) {
      // Dark foot, bright rim.
      final t = (beyond + GameTuning.bankInside) / 0.77;
      final foot = 1 - (t * 2 - 0.7).abs().clamp(0.0, 1.0);
      color = mixColors(color, _bank, foot * (lateral < 0 ? 1 : 0.55));
      color = mixColors(color, _hill, (t - 0.6) * 2.5);
    }
    color = mixColors(color, _hill, rise);
    return mixColors(color, theme.snowDip, fall);
  }

  static int _streetColor(
    double lateral,
    double halfWidth,
    double at,
    double slope,
    double band,
  ) {
    final beyond = lateral.abs() - halfWidth;
    final wave = 0.5 + 0.5 * math.sin(at * 0.17 + lateral * 2.1);
    var color = mixColors(_street, _streetShade, wave * 0.3 + band * 0.7);
    if (beyond > 0.35) {
      color = mixColors(_pavement, _hillShade, wave * 0.3 + band);
    } else if (beyond > 0.08) {
      color = _hill; // Top of the ridge.
    } else if (beyond > -0.3) {
      color = mixColors(color, _bank, lateral < 0 ? 0.9 : 0.6);
    }
    color = mixColors(color, _hill, (slope * 2).clamp(0.0, 0.4));
    return mixColors(
      color,
      StageTheme.of(RaceStage.street).snowDip,
      (-slope * 3).clamp(0.0, 0.6),
    );
  }

  // -------------------------------------------------------------- Street

  /// Wheel tracks and the dashed line in the middle.
  void _renderStreet(Canvas canvas, Perspective view, double travelled) {
    const step = 2.0;
    final first = ((travelled + GameTuning.despawnDepth) / step).floor();
    final last = ((travelled + 190) / step).ceil();
    _wheelStrip.clear();
    for (var i = first; i <= last; i++) {
      if (!_wheelStrip.startRow()) break;
      final at = i * step;
      final depth = at - travelled;
      final fade = ((190 - depth) / 110).clamp(0.0, 1.0);
      for (var t = 0; t < _wheelTracks.length; t++) {
        // Snow covers the tracks here and there.
        final cover = 0.5 + 0.5 * math.sin(at * 0.07 + t * 1.9);
        final color = withOpacity(_asphalt, (0.35 + 0.35 * cover) * fade);
        final clear = withOpacity(_asphalt, 0);
        final middle = _wheelTracks[t] + 0.03 * math.sin(at * 0.11 + t);
        void add(double offset, int color) =>
            _wheelStrip.add(view, middle + offset, depth, color);
        add(-_wheelHalfWidth * 1.5, clear);
        add(-_wheelHalfWidth * 0.8, color);
        add(_wheelHalfWidth * 0.8, color);
        add(_wheelHalfWidth * 1.5, clear);
      }
    }
    _wheelStrip.draw(canvas);

    const dashEvery = 8.0;
    const dashLength = 3.5;
    const half = 0.035;
    _path.reset();
    for (
      var at = (travelled / dashEvery).floor() * dashEvery - dashEvery;
      at < travelled + 110;
      at += dashEvery
    ) {
      final from = math.max(at - travelled, GameTuning.despawnDepth);
      final to = at + dashLength - travelled;
      if (to <= from) continue;
      _addQuad(
        view.projectFlat(-half, from),
        view.projectFlat(-half, to),
        view.projectFlat(half, to),
        view.projectFlat(half, from),
      );
    }
    canvas.drawPath(_path, _laneLine);
  }

  // ----------------------------------------------------------------- Ice

  void _renderIce(Canvas canvas, Perspective view, double travelled) {
    const step = 2.0;
    final course = view.course;
    final first = ((travelled + GameTuning.despawnDepth) / step).floor();
    final last = ((travelled + 170) / step).ceil();
    _iceStrip.clear();
    _path.reset();
    for (var i = first; i <= last; i++) {
      final at = i * step;
      final half = course.iceHalfWidth(at);
      if (half <= 0) {
        _iceStrip.lift();
        continue;
      }
      if (!_iceStrip.startRow()) break;
      final depth = at - travelled;
      final centre = course.iceCentre(at);
      final fade = ((190 - depth) / 90).clamp(0.0, 1.0) * math.min(1, half * 5);
      final edge = half * 0.95 + 0.07 * _noise(i);
      final otherEdge = half * 0.95 + 0.07 * _noise(i + 500);
      final tone = mixColors(_ice, _iceLight, _noise(i ~/ 2 + 90));
      void add(double offset, int color, double opacity) => _iceStrip.add(
        view,
        centre + offset,
        depth,
        withOpacity(color, opacity * fade),
      );
      add(-edge - 0.16, _iceLight, 0);
      add(-edge * 0.9, tone, 0.85);
      add(-half * 0.25, _iceLight, 0.95);
      add(half * 0.2, tone, 0.95);
      add(otherEdge * 0.9, _ice, 0.85);
      add(otherEdge + 0.16, _iceLight, 0);
      if (depth < 70 && i % 2 == 0) _addCrack(view, i, centre, half, depth);
    }
    _iceStrip.draw(canvas);
    canvas.drawPath(_path, _crack);
  }

  /// Stage 5: gravel and two rails across the whole way and up the banks.
  void _renderRails(Canvas canvas, Perspective view, double travelled) {
    final course = view.course;
    _railStrip.clear();
    for (final at in course.rails) {
      final near = at - travelled;
      if (near + 3.2 < GameTuning.despawnDepth) continue;
      if (near > view.theme.drawDepth) continue;
      _railStrip.lift();
      for (final (offset, color) in _railProfile) {
        if (!_railStrip.startRow()) break;
        final depth = near + offset;
        final reach = course.halfWidth(at) + 2.5;
        final tone = mixColors(color, view.theme.fog, view.theme.fogAt(depth));
        for (final share in const [-1.0, -0.5, 0.0, 0.5, 1.0]) {
          _railStrip.add(view, share * reach, depth, tone);
        }
      }
    }
    _railStrip.draw(canvas);
  }

  /// Glowing lava across the whole way and up the banks, with a soft glow
  /// on the snow before and after it. It flickers slowly.
  void _renderLava(Canvas canvas, Perspective view, double travelled) {
    const step = 2.0;
    const glow = 5.0;
    final course = view.course;
    _lavaStrip.clear();
    for (final pool in course.lava) {
      final from = math.max(
        pool.from - glow,
        travelled + GameTuning.despawnDepth,
      );
      final to = math.min(pool.to + glow, travelled + view.theme.drawDepth);
      if (to <= from) continue;
      _lavaStrip.lift();
      for (var at = from; at <= to; at += step) {
        if (!_lavaStrip.startRow()) break;
        final depth = at - travelled;
        // Soft at both shores.
        final shore = math.min(at - (pool.from - glow), pool.to + glow - at);
        final edge = (shore / glow).clamp(0.0, 1.0);
        final reach = course.halfWidth(at) + 1.2;
        final i = (at / step).round();
        for (final (share, color, opacity) in _lavaProfile) {
          final wave = 0.5 + 0.5 * math.sin(_time * 2.1 + i * 0.7 + share * 3);
          final hot = color == _lavaCrust
              ? color
              : mixColors(color, _lavaBright, wave * 0.35);
          final tone = mixColors(hot, view.theme.fog, view.theme.fogAt(depth));
          _lavaStrip.add(
            view,
            share * reach + 0.06 * (_noise(i + (share * 10).round()) - 0.5),
            depth,
            withOpacity(
              tone,
              opacity * (at < pool.from || at > pool.to ? edge * 0.5 : 1),
            ),
          );
        }
      }
    }
    _lavaStrip.draw(canvas);
  }

  /// A bent white line across the ice.
  void _addCrack(
    Perspective view,
    int seed,
    double centre,
    double half,
    double depth,
  ) {
    var lateral = centre + (_noise(seed + 11) * 1.5 - 0.75) * half;
    var at = depth;
    for (var k = 0; k < 3; k++) {
      final nextLateral = (lateral + (_noise(seed * 3 + k) - 0.5) * half).clamp(
        centre - half * 0.85,
        centre + half * 0.85,
      );
      final nextAt = at + 0.6 + _noise(seed * 5 + k) * 1.6;
      _sliver(view, lateral, at, nextLateral, nextAt, 0.007);
      lateral = nextLateral;
      at = nextAt;
    }
  }

  /// Short scratches scattered over the slope: the main cue for speed.
  void _renderMarks(Canvas canvas, Perspective view, double travelled) {
    const spacing = 0.55;
    const reach = 60.0;
    // Only a stage with a layout gets much wider than usual.
    final reachAcross =
        0.4 +
        (view.course.layout == null
            ? GameTuning.slopeHalfWidth
            : view.course.halfWidth(travelled));
    final first = ((travelled + GameTuning.despawnDepth) / spacing).floor();
    final last = ((travelled + reach) / spacing).ceil();
    for (final bright in const [false, true]) {
      _path.reset();
      for (var i = first; i <= last; i++) {
        if ((i % 3 == 0) != bright) continue;
        final from = i * spacing - travelled;
        final lateral = (_noise(i) * 2 - 1) * reachAcross;
        final to = from + 0.5 + _noise(i + 7919) * 1.3;
        _sliver(view, lateral, from, lateral, to, bright ? 0.011 : 0.007);
      }
      canvas.drawPath(_path, bright ? _glint : _mark);
    }
  }

  /// Adds a thin sliver, pointed at both ends, to the path.
  void _sliver(
    Perspective view,
    double fromLateral,
    double from,
    double toLateral,
    double to,
    double halfWidth,
  ) {
    if (from < GameTuning.despawnDepth) return;
    final middle = (fromLateral + toLateral) / 2;
    _addQuad(
      view.projectFlat(fromLateral, from),
      view.projectFlat(middle - halfWidth, (from + to) / 2),
      view.projectFlat(toLateral, to),
      view.projectFlat(middle + halfWidth, (from + to) / 2),
    );
  }

  void _addQuad(Offset a, Offset b, Offset c, Offset d) => _path
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(c.dx, c.dy)
    ..lineTo(d.dx, d.dy)
    ..close();

  /// High over the snow the light throws the shadow far ahead. It shows where
  /// the sled is going to land.
  void _renderFarShadow(Canvas canvas, Perspective view) {
    if (!view.theme.cameraFollowsJumps) return;
    final metres = game.player.jumpHeight / GameTuning.designPerMetreUp;
    if (metres < 3) return;
    final middle = metres * 1.1;
    final length = 2 + metres * 0.16;
    final lateral = game.player.lateral;
    _path.reset();
    const corners = 12;
    for (var i = 0; i < corners; i++) {
      final angle = i * 2 * math.pi / corners;
      final point = view.projectFlat(
        lateral + 0.3 * math.cos(angle),
        middle + length * math.sin(angle),
      );
      i == 0
          ? _path.moveTo(point.dx, point.dy)
          : _path.lineTo(point.dx, point.dy);
    }
    _path.close();
    canvas.drawPath(_path, _farShadow);
  }

  void _renderFinishLine(Canvas canvas, Perspective view, double depth) {
    if (depth > view.theme.drawDepth || depth < GameTuning.despawnDepth) return;
    const columns = 24;
    const edge = GameTuning.slopeHalfWidth;
    const width = 2 * edge / columns;
    for (final dark in const [false, true]) {
      _path.reset();
      for (var row = 0; row < 2; row++) {
        for (var column = 0; column < columns; column++) {
          if ((row + column).isOdd != dark) continue;
          final left = column * width - edge;
          _addQuad(
            view.projectFlat(left, depth + row),
            view.projectFlat(left, depth + row + 1),
            view.projectFlat(left + width, depth + row + 1),
            view.projectFlat(left + width, depth + row),
          );
        }
      }
      canvas.drawPath(_path, dark ? _finishDark : _finishLight);
    }
  }

  /// Repeatable pseudo-random value in 0..1, so the snow does not flicker.
  static double _noise(int seed) {
    final value = math.sin(seed * 12.9898) * 43758.5453;
    return value - value.floorToDouble();
  }
}
