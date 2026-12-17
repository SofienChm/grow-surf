import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';

import '../models/evolution_stage.dart';

/// Paths of all game art, relative to `assets/images/`.
/// See ART_GUIDE.md for what each file should look like.
abstract final class Art {
  static const String rival = 'rival/rival.png';

  /// Backdrop layers from far to near. Each repeats sideways.
  static const String clouds = 'env/bg_clouds.png';
  static const String farLayer = 'env/bg_far.png';
  static const String midLayer = 'env/bg_mid.png';
  static const String lighthouse = 'env/lighthouse.png';
  static const String igloo = 'env/igloo.png';
  static const String iceSpikes = 'env/ice_spikes.png';
  static const String pine = 'env/pine.png';
  static const String pineLights = 'env/pine_lights.png';
  static const String rockSnowy = 'env/rock_snowy.png';
  static const String cliff = 'env/cliff.png';
  static const String house = 'env/house.png';
  static const String cottage = 'env/cottage.png';
  static const String tower = 'env/tower.png';
  static const String windmillMast = 'env/windmill_mast.png';
  static const String windmillBlades = 'env/windmill_blades.png';
  static const String giftRed = 'env/gift_red.png';
  static const String giftGreen = 'env/gift_green.png';
  static const String fence = 'env/fence.png';
  static const String signpost = 'env/signpost.png';
  static const String slingshotPost = 'env/slingshot_post.png';
  static const String finishGate = 'env/finish_gate.png';

  static const String rock = 'obstacles/rock.png';
  static const String log = 'obstacles/log.png';
  static const String stump = 'obstacles/stump.png';
  static const String snowman = 'obstacles/snowman.png';
  static const String snowdrift = 'obstacles/snowdrift.png';
  static const String hydrant = 'obstacles/hydrant.png';

  static const String car = 'obstacles/car.png';
  static const String truck = 'obstacles/truck.png';

  // Stage 3. See ART_REQUESTS_STAGE3.md.
  static const String cityMountains = 'stage3/bg_stage3_sky_mountains.png';
  static const String citySkyline = 'stage3/bg_stage3_skyline.png';
  static const String facadeGlass = 'stage3/facade_glass.png';
  static const String facadeBrick = 'stage3/facade_brick.png';
  static const String facadePink = 'stage3/facade_pink.png';
  static const String facadeShop = 'stage3/facade_shop.png';
  static const String houseStation = 'stage3/house_station.png';
  static const String houseBlue = 'stage3/house_blue.png';
  static const String houseTeal = 'stage3/house_teal.png';
  static const String roundTree = 'stage3/tree_round.png';
  static const String snowRock = 'stage3/rock_snow.png';
  static const String buriedCar = 'stage3/car_buried.png';
  static const String bus = 'stage3/bus.png';
  static const String iceWall = 'stage3/ice_wall.png';
  static const String streetLamp = 'stage3/street_lamp.png';
  static const String overpass = 'stage3/overpass.png';

  static const String crystal = 'pickups/crystal.png';
  static const String coin = 'pickups/coin.png';

  static const List<String> sleds = [
    'sleds/sled_1.png',
    'sleds/sled_2.png',
    'sleds/sled_3.png',
    'sleds/sled_4.png',
    'sleds/sled_5.png',
  ];

  /// Everyone's sled in a race with friends, in their own colour.
  static const String friendsSled = 'sleds/sled_3.png';
  static const String rivalSled = 'sleds/sled_rival.png';

  /// Ten poses of the Baby, see [Pose]. Made by `tool/cut_player_sheet.py`.
  static const String babySheet = 'player/baby_sheet.png';

  /// Full canvas too. They are bent while drawing, which looks rough if the
  /// picture is much larger than on screen.
  static final List<String> _creatures = [
    for (final stage in EvolutionStage.all)
      if (!stage.hasPoses) stage.spritePath,
    rival,
  ];

  /// Used with their full canvas, because their framing matters.
  static const List<String> _untrimmed = [
    clouds,
    farLayer,
    midLayer,
    cityMountains,
    citySkyline,
    windmillBlades, // Must keep turning around its centre.
    ...sleds, // The bowl is at the same place in each, see [bowl].
    rivalSled,
  ];

  /// Used without the empty margin around them, so that the lowest pixel
  /// touches the ground however the art was framed.
  static const List<String> _trimmed = [
    pine,
    pineLights,
    rockSnowy,
    cliff,
    house,
    cottage,
    tower,
    windmillMast,
    lighthouse,
    igloo,
    iceSpikes,
    giftRed,
    giftGreen,
    fence,
    signpost,
    slingshotPost,
    finishGate,
    rock,
    log,
    stump,
    snowman,
    snowdrift,
    hydrant,
    car,
    truck,
    facadeGlass,
    facadeBrick,
    facadePink,
    facadeShop,
    houseStation,
    houseBlue,
    houseTeal,
    roundTree,
    snowRock,
    buriedCar,
    bus,
    iceWall,
    streetLamp,
    overpass,
    crystal,
    coin,
  ];

  /// Red pictures that are also made in these colours when loading.
  static const Map<String, List<Color>> _recoloured = {
    buriedCar: [Color(0xFF2F6FD6), Color(0xFFF2B92E), Color(0xFF3E9C86)],
  };

  /// Where the bowl is in every sled picture, as fractions of the canvas.
  /// Wings, nose and engine stick out of it.
  static const Rect bowl = Rect.fromLTRB(0.099, 0.193, 0.901, 0.807);
}

/// The pictures in the pose sheet, in their order, with the loose end of the
/// scarf as fractions of the frame, so that it can flutter.
enum Pose {
  sit(Offset(0.43, 0.70), Offset(0.42, 0.84)),
  stand(Offset(0.43, 0.63), Offset(0.42, 0.78)),
  sitLow(Offset(0.43, 0.70), Offset(0.42, 0.84)),
  sitHigh(Offset(0.43, 0.67), Offset(0.42, 0.81)),
  leanLeft(Offset(0.60, 0.64), Offset(0.83, 0.66)),
  leanRight(Offset(0.40, 0.64), Offset(0.17, 0.67)),
  air(Offset(0.41, 0.62), Offset(0.27, 0.71)),
  land(Offset(0.40, 0.69), Offset(0.21, 0.73)),
  hit(Offset(0.40, 0.67), Offset(0.22, 0.71)),
  boost(Offset(0.60, 0.64), Offset(0.88, 0.67));

  const Pose(this.knot, this.tip);

  final Offset knot;
  final Offset tip;
}

/// Loads all art once and hands out sprites by path.
class GameSprites {
  final Map<String, Sprite> _sprites = {};
  bool _loaded = false;

  Sprite operator [](String path) => _sprites[path]!;

  /// One of the colours of a picture that has several.
  Sprite variant(String path, int number) {
    final others = _variants[path];
    if (others == null) return this[path];
    final i = number % (others.length + 1);
    return i == 0 ? this[path] : others[i - 1];
  }

  final Map<String, List<Sprite>> _variants = {};

  /// Height divided by width of the visible art.
  double aspect(String path) {
    final size = this[path].srcSize;
    return size.y / size.x;
  }

  Future<void> load(Images images) async {
    if (_loaded) return;
    images.prefix = 'assets/images/';
    await Future.wait([
      for (final path in Art._untrimmed)
        images.load(path).then((image) => _sprites[path] = Sprite(image)),
      for (final path in Art._creatures)
        images.load(path).then((image) async {
          _creatures[path] = [
            for (final size in _creatureSizes)
              await _shrink(image, _whole(image), size),
          ];
          images.clear(path); // The large original is not needed any more.
        }),
      images.load(Art.babySheet).then((image) async {
        final side = image.width / _sheetColumns;
        for (final pose in Pose.values) {
          final frame = Rect.fromLTWH(
            pose.index % _sheetColumns * side,
            pose.index ~/ _sheetColumns * side,
            side,
            side,
          );
          _poses[pose] = [
            for (final size in _creatureSizes)
              await _shrink(image, frame, size),
          ];
        }
        images.clear(Art.babySheet);
      }),
      for (final path in Art._trimmed)
        images.load(path).then((image) async {
          final bounds = await _visibleBounds(image);
          _sprites[path] = Sprite(
            image,
            srcPosition: Vector2(bounds.left, bounds.top),
            srcSize: Vector2(bounds.width, bounds.height),
          );
          final colors = Art._recoloured[path];
          if (colors == null) return;
          _variants[path] = [
            for (final color in colors)
              Sprite(
                await _recolour(image, color),
                srcPosition: Vector2(bounds.left, bounds.top),
                srcSize: Vector2(bounds.width, bounds.height),
              ),
          ];
        }),
    ]);
    _loaded = true;
  }

  /// Widths in pixels of the copies of each creature, small to large.
  static const List<int> _creatureSizes = [96, 192, 384];
  static const int _sheetColumns = 5;
  final Map<String, List<Image>> _creatures = {};
  final Map<Pose, List<Image>> _poses = {};

  /// The smallest copy that is still sharp when drawn [pixels] wide. With a
  /// [pose] it comes from the pose sheet.
  Image creature(String path, double pixels, {Pose? pose}) {
    final copies = pose == null ? _creatures[path]! : _poses[pose]!;
    return copies.firstWhere(
      (copy) => copy.width >= pixels * 0.8,
      orElse: () => copies.last,
    );
  }

  /// Gives everything red another colour. Snow, glass and grey stay.
  static Future<Image> _recolour(Image image, Color color) async {
    final data = (await image.toByteData(
      format: ImageByteFormat.rawStraightRgba,
    ))!;
    final pixels = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    for (var i = 0; i < pixels.length; i += 4) {
      final r = pixels[i], g = pixels[i + 1], b = pixels[i + 2];
      if (r >= g + 40 && r >= b + 40) {
        final low = g < b ? g : b;
        final range = r - low;
        pixels[i] = low + (range * color.r).round();
        pixels[i + 1] = low + (range * color.g).round();
        pixels[i + 2] = low + (range * color.b).round();
      }
      // The decoder expects colours multiplied with the opacity.
      final alpha = pixels[i + 3];
      for (var c = 0; c < 3; c++) {
        pixels[i + c] = pixels[i + c] * alpha ~/ 255;
      }
    }
    final buffer = await ImmutableBuffer.fromUint8List(pixels);
    final descriptor = ImageDescriptor.raw(
      buffer,
      width: image.width,
      height: image.height,
      pixelFormat: PixelFormat.rgba8888,
    );
    final codec = await descriptor.instantiateCodec();
    final result = (await codec.getNextFrame()).image;
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
    return result;
  }

  static Rect _whole(Image image) =>
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());

  static Future<Image> _shrink(Image image, Rect part, int size) async {
    final recorder = PictureRecorder();
    Canvas(recorder).drawImageRect(
      image,
      part,
      Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    final small = await picture.toImage(size, size);
    picture.dispose();
    return small;
  }

  /// The smallest rectangle around everything that is not transparent.
  static Future<Rect> _visibleBounds(Image image) async {
    final width = image.width;
    final height = image.height;
    final full = _whole(image);
    final data = await image.toByteData();
    if (data == null) return full;

    const minAlpha = 24;
    const step = 2; // Every second pixel is precise enough.
    var left = width, top = height, right = -1, bottom = -1;
    for (var y = 0; y < height; y += step) {
      for (var x = 0; x < width; x += step) {
        if (data.getUint8((y * width + x) * 4 + 3) < minAlpha) continue;
        if (x < left) left = x;
        if (x > right) right = x;
        if (y < top) top = y;
        bottom = y;
      }
    }
    if (right < 0) return full;
    return Rect.fromLTRB(
      left.toDouble(),
      top.toDouble(),
      right + 1.0,
      bottom + 1.0,
    );
  }
}
