import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';

import '../models/evolution_stage.dart';
import '../models/friends_match.dart';
import '../models/race_stage.dart';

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

  // Stage 4. See STAGE4_VOLCANO_VALLEY.md, part B.
  static const String volcanoRange = 'stage4/bg_stage4_volcanoes.png';
  static const String volcanoWoods = 'stage4/bg_stage4_woods.png';
  static const String volcanoSmall = 'stage4/volcano_small.png';
  static const String basalt = 'stage4/basalt.png';
  static const String lavaColumn = 'stage4/lava_column.png';
  static const String mossRock = 'stage4/moss_rock.png';
  static const String birch = 'stage4/birch.png';
  static const String wallBasalt = 'stage4/wall_basalt.png';
  static const String wallVines = 'stage4/wall_vines.png';
  static const String bridge = 'stage4/bridge_lanterns.png';
  static const String giantSnowball = 'stage4/giant_snowball.png';
  static const String lanternPost = 'stage4/lantern_post.png';
  static const String hotSpring = 'stage4/hot_spring.png';

  // Stage 5. See STAGE5_FROST_JUNCTION.md, part B. It also uses much of the
  // stage 3 art (see [_junctionOnly]).
  static const String tent = 'stage5/tent.png';
  static const String bonfire = 'stage5/bonfire.png';
  static const String crossingSignal = 'stage5/crossing_signal.png';
  static const String crossingBarrier = 'stage5/crossing_barrier.png';
  static const String cabin = 'stage5/cabin.png';
  static const String apartmentSalmon = 'stage5/facade_apartment_salmon.png';
  static const String apartmentGreen = 'stage5/facade_apartment_green.png';
  static const String apartmentGrey = 'stage5/facade_apartment_grey.png';
  static const String trafficLight = 'stage5/traffic_light.png';
  static const String van = 'stage5/van.png';
  static const String sedan = 'stage5/sedan.png';
  static const String suv = 'stage5/suv.png';
  static const String cityBus = 'stage5/city_bus.png';

  // Stage 6. See STAGE6_SHRINE_CANYON.md, part B. Made by
  // `tool/cut_stage6.py` from the user's pictures.
  static const String shrinePeaks = 'stage6/bg_stage6_peaks.png';
  static const String shrineWoods = 'stage6/bg_stage6_goldwoods.png';
  static const String wallIceCliff = 'stage6/wall_ice_cliff.png';
  static const String wallCaveRock = 'stage6/wall_cave_rock.png';
  static const String crateStack = 'stage6/crate_stack.png';
  static const String gravestone = 'stage6/gravestone.png';
  static const String stalagmite = 'stage6/stalagmite.png';
  static const String spiritStatue = 'stage6/spirit_statue.png';
  static const String goldenTree = 'stage6/golden_tree.png';
  static const String snowPile = 'stage6/snow_pile.png';
  static const String guardianLion = 'stage6/guardian_lion.png';
  static const String brazier = 'stage6/brazier.png';
  static const String well = 'stage6/well.png';
  static const String woodSign = 'stage6/signpost.png';
  static const String templeGate = 'stage6/temple_gate.png';
  static const String caveArch = 'stage6/cave_arch.png';

  static const String crystal = 'pickups/crystal.png';
  static const String coin = 'pickups/coin.png';

  static const List<String> sleds = [
    'sleds/sled_1.png',
    'sleds/sled_2.png',
    'sleds/sled_3.png',
    'sleds/sled_4.png',
    'sleds/sled_5.png',
  ];

  static const String rivalSled = 'sleds/sled_rival.png';

  /// Ten poses of the Baby, see [Pose]. Made by `tool/cut_player_sheet.py`.
  static const String babySheet = 'player/baby_sheet.png';

  /// Characters and sleds that only races with friends use. They are loaded
  /// for the racers of a race (see [GameSprites.useRacers]). Made by
  /// `tool/cut_friends_art.py`.
  static final List<String> racerOnly = [
    for (final look in RacerLook.values)
      if (look.sheet != babySheet) look.sheet,
    for (final look in RacerLook.values)
      for (final sled in look.sleds)
        if (!sleds.contains(sled)) sled,
  ];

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
    volcanoRange,
    volcanoWoods,
    shrinePeaks,
    shrineWoods,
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
    volcanoSmall,
    basalt,
    lavaColumn,
    mossRock,
    birch,
    wallBasalt,
    wallVines,
    bridge,
    giantSnowball,
    lanternPost,
    hotSpring,
    tent,
    bonfire,
    crossingSignal,
    crossingBarrier,
    cabin,
    trafficLight,
    van,
    sedan,
    suv,
    cityBus,
    crateStack,
    gravestone,
    stalagmite,
    spiritStatue,
    goldenTree,
    snowPile,
    guardianLion,
    brazier,
    well,
    woodSign,
    templeGate,
    caveArch,
    crystal,
    coin,
  ];

  /// Red pictures that are also made in these colours when loading.
  static const Map<String, List<Color>> _recoloured = {
    buriedCar: [Color(0xFF2F6FD6), Color(0xFFF2B92E), Color(0xFF3E9C86)],
  };

  /// Art that only stages 1 and 2 use. Everything not listed here, in
  /// [_cityOnly], [_volcanoOnly], [_junctionOnly] or [_shrineOnly] is used everywhere. Check `game_test.dart` ("every stage
  /// finds all its art") after adding art to a stage.
  static const List<String> _hillsOnly = [
    farLayer,
    midLayer,
    pineLights,
    rockSnowy,
    cliff,
    house,
    cottage,
    tower,
    windmillMast,
    windmillBlades,
    lighthouse,
    igloo,
    iceSpikes,
    giftRed,
    giftGreen,
    signpost,
    rock,
    log,
    stump,
    car,
  ];

  /// Art that only stage 3 uses.
  static const List<String> _cityOnly = [
    cityMountains,
    citySkyline,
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
  ];

  /// Art that only stage 4 uses.
  static const List<String> _volcanoOnly = [
    volcanoRange,
    volcanoWoods,
    volcanoSmall,
    basalt,
    lavaColumn,
    mossRock,
    birch,
    wallBasalt,
    wallVines,
    bridge,
    giantSnowball,
    lanternPost,
    hotSpring,
  ];

  /// Art that only stage 5 uses. Much of it is stage 3 art: a picture may be
  /// in several groups and stays loaded while one of them needs it.
  static const List<String> _junctionOnly = [
    cityMountains,
    citySkyline,
    facadeGlass,
    facadeBrick,
    facadePink,
    facadeShop,
    houseBlue,
    houseTeal,
    roundTree,
    snowRock,
    buriedCar,
    bus,
    iceWall,
    streetLamp,
    overpass,
    tent,
    bonfire,
    crossingSignal,
    crossingBarrier,
    cabin,
    apartmentSalmon,
    apartmentGreen,
    apartmentGrey,
    trafficLight,
    van,
    sedan,
    suv,
    cityBus,
  ];

  /// Art that only stage 6 uses.
  static const List<String> _shrineOnly = [
    shrinePeaks,
    shrineWoods,
    wallIceCliff,
    wallCaveRock,
    crateStack,
    gravestone,
    stalagmite,
    spiritStatue,
    goldenTree,
    snowPile,
    guardianLion,
    brazier,
    well,
    woodSign,
    templeGate,
    caveArch,
    cabin, // Stage 5's: the houses of level 9's village.
  ];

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

  ({Offset knot, Offset tip}) get scarf => (knot: knot, tip: tip);
}

/// The art that only some stages use. Only the group of the stage on screen
/// is kept in memory.
enum ArtGroup {
  hills(Art._hillsOnly),
  city(Art._cityOnly),
  volcano(Art._volcanoOnly),
  junction(Art._junctionOnly),
  shrine(Art._shrineOnly);

  const ArtGroup(this.paths);

  final List<String> paths;

  static ArtGroup of(RaceStage stage) => switch (stage) {
    RaceStage.slope || RaceStage.street => hills,
    RaceStage.city => city,
    RaceStage.volcano => volcano,
    RaceStage.junction => junction,
    RaceStage.shrine => shrine,
  };

  static final Set<String> _all = {for (final group in values) ...group.paths};
}

/// Loads the art and hands out sprites by path. The art every stage uses
/// stays; that of a group of stages is loaded when such a stage is shown and
/// freed when another one is (see [useStage]).
class GameSprites {
  final Map<String, Sprite> _sprites = {};
  late Images _images;
  Future<void>? _firstLoad;
  bool _isLoaded = false;

  /// Keeps every group once loaded. For tests, which switch stages without
  /// waiting for pictures.
  bool _keepsAll = false;

  final Map<ArtGroup, Future<void>> _loading = {};
  final Set<ArtGroup> _ready = {};
  ArtGroup? _wanted;

  /// Stands in for art that is not loaded (yet): draws nothing.
  late final Sprite _blank;

  /// Paths that were asked for while not loaded. Tests check that it stays
  /// empty.
  @visibleForTesting
  final Set<String> missing = {};

  Sprite operator [](String path) => _sprites[path] ?? _missing(path);

  Sprite _missing(String path) {
    if (missing.add(path)) debugPrint('Art not loaded: $path');
    return _blank;
  }

  /// Whether the art of [stage] can be drawn.
  bool isReady(RaceStage stage) => _ready.contains(ArtGroup.of(stage));

  /// Loads the art of [stage]. Once it is there, the art only other stages
  /// use is freed. Completes at once if it is already loaded.
  Future<void> useStage(RaceStage stage) {
    final group = ArtGroup.of(stage);
    _wanted = group;
    if (_ready.contains(group)) {
      _releaseAllBut(group);
      return SynchronousFuture(null);
    }
    return _loading[group] ??= _loadGroup(group).then((_) {
      _ready.add(group);
      if (_wanted == group) {
        _releaseAllBut(group);
      } else if (!_keepsAll) {
        _release(group); // Another stage was chosen meanwhile.
      }
    });
  }

  void _releaseAllBut(ArtGroup keep) {
    if (_keepsAll) return;
    for (final group in ArtGroup.values) {
      if (group != keep && _ready.contains(group)) _release(group);
    }
  }

  void _release(ArtGroup group) {
    _ready.remove(group);
    _loading.remove(group);
    // Pictures that another group still needs stay.
    final kept = {
      for (final other in _ready) ...other.paths,
      ...?_wanted?.paths,
    };
    for (final path in group.paths) {
      if (kept.contains(path)) continue;
      _sprites.remove(path);
      for (final variant in _variants.remove(path) ?? const <Sprite>[]) {
        variant.image.dispose();
      }
      _images.clear(path); // Disposes the picture.
    }
  }

  Future<void> _loadGroup(ArtGroup group) =>
      Future.wait([for (final path in group.paths) _loadOne(path)]);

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

  /// Loads the art every stage uses and that of [stage]. With [everything]
  /// all groups are loaded and kept, as tests need.
  Future<void> load(
    Images images, {
    RaceStage stage = RaceStage.slope,
    bool everything = false,
  }) async {
    // Returns at once when done: tests load in real time and then call this
    // again under a fake clock, where waiting on the old future never ends.
    if (_isLoaded) return;
    await (_firstLoad ??= _load(images, stage, everything));
    _isLoaded = true;
  }

  Future<void> _load(Images images, RaceStage stage, bool everything) async {
    _images = images;
    _keepsAll = everything;
    images.prefix = 'assets/images/';
    _blank = Sprite(await _emptyImage());
    final shared = [
      for (final path in [...Art._untrimmed, ...Art._trimmed])
        if (!ArtGroup._all.contains(path)) path,
    ];
    await Future.wait([
      for (final path in shared) _loadOne(path),
      for (final path in Art._creatures)
        images.load(path).then((image) async {
          _creatures[path] = [
            for (final size in _creatureSizes)
              await _shrink(image, _whole(image), size),
          ];
          images.clear(path); // The large original is not needed any more.
        }),
      _loadSheet(Art.babySheet),
      if (everything)
        for (final group in ArtGroup.values) useStage(_stageOf(group))
      else
        useStage(stage),
      useRacers(everything ? Art.racerOnly.toSet() : _racersWanted),
    ]);
    if (everything) _wanted = ArtGroup.of(stage);
  }

  /// Cuts a sheet into its poses, in a few sizes.
  Future<void> _loadSheet(String path) async {
    final image = await _images.load(path);
    final side = image.width / _sheetColumns;
    final poses = <Pose, List<Image>>{};
    for (final pose in Pose.values) {
      final frame = Rect.fromLTWH(
        pose.index % _sheetColumns * side,
        pose.index ~/ _sheetColumns * side,
        side,
        side,
      );
      poses[pose] = [
        for (final size in _creatureSizes) await _shrink(image, frame, size),
      ];
    }
    _poses[path] = poses;
    _images.clear(path); // The large original is not needed any more.
  }

  // ------------------------------------------- Art of a race with friends

  final Map<String, Future<void>> _racerLoads = {};
  final Set<String> _racersReady = {};
  Set<String> _racersWanted = const {};

  /// Whether all that [useRacers] asked for last can be drawn.
  bool get racersReady => _racersWanted.every(_racersReady.contains);

  /// Loads the characters and sleds in [paths] (from [Art.racerOnly]) and
  /// frees the others. Completes when they are there.
  Future<void> useRacers(Set<String> paths) {
    paths = {
      for (final path in paths)
        if (Art.racerOnly.contains(path)) path,
    };
    _racersWanted = paths;
    if (_firstLoad == null) return SynchronousFuture(null); // Done in [load].
    if (!_keepsAll) {
      for (final path in [..._racersReady]) {
        if (!paths.contains(path)) _releaseRacer(path);
      }
    }
    if (racersReady) return SynchronousFuture(null);
    return Future.wait([
      for (final path in paths)
        _racerLoads[path] ??= _loadRacer(path).then((_) {
          _racersReady.add(path);
          if (!_racersWanted.contains(path) && !_keepsAll) {
            _releaseRacer(path);
          }
        }),
    ]);
  }

  Future<void> _loadRacer(String path) async {
    try {
      if (path.endsWith('_sheet.png')) {
        await _loadSheet(path);
      } else {
        await _loadOne(path);
      }
    } catch (error) {
      debugPrint('Could not load $path: $error');
    }
  }

  void _releaseRacer(String path) {
    if (!_racersReady.remove(path)) return; // Still loading: freed after.
    _racerLoads.remove(path);
    final poses = _poses.remove(path);
    if (poses != null) {
      for (final copies in poses.values) {
        for (final copy in copies) {
          copy.dispose();
        }
      }
    } else {
      _sprites.remove(path);
      _images.clear(path);
    }
  }

  static RaceStage _stageOf(ArtGroup group) => switch (group) {
    ArtGroup.hills => RaceStage.slope,
    ArtGroup.city => RaceStage.city,
    ArtGroup.volcano => RaceStage.volcano,
    ArtGroup.junction => RaceStage.junction,
    ArtGroup.shrine => RaceStage.shrine,
  };

  /// Loads one picture: whole or trimmed to its visible pixels, and with the
  /// other colours it comes in.
  Future<void> _loadOne(String path) async {
    if (_sprites.containsKey(path)) return; // Shared with a loaded group.
    final image = await _images.load(path);
    if (!Art._trimmed.contains(path)) {
      _sprites[path] = Sprite(image);
      return;
    }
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
  }

  static Future<Image> _emptyImage() {
    final recorder = PictureRecorder();
    Canvas(recorder);
    final picture = recorder.endRecording();
    return picture.toImage(1, 1).whenComplete(picture.dispose);
  }

  /// Widths in pixels of the copies of each creature, small to large.
  static const List<int> _creatureSizes = [96, 192, 384];
  static const int _sheetColumns = 5;
  final Map<String, List<Image>> _creatures = {};
  final Map<String, Map<Pose, List<Image>>> _poses = {};

  /// The smallest copy that is still sharp when drawn [pixels] wide. With a
  /// [pose], [path] is a pose sheet.
  Image creature(String path, double pixels, {Pose? pose}) {
    final copies = pose == null ? _creatures[path] : _poses[path]?[pose];
    if (copies == null) return _missing(path).image;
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
