import 'dart:ui';

import '../models/race_stage.dart';
import 'game_sprites.dart';
import 'game_tuning.dart';

/// One picture of the backdrop. It repeats sideways.
class BackdropLayer {
  const BackdropLayer(
    this.art, {
    required this.height,
    required this.rate,
    this.raise = 0,
    this.sink = 0,
    this.inFront = false,
    this.onlyNearCity = false,
    this.onFarEdge = false,
    this.tint,
  });

  final String art;

  /// As a share of the screen height, so any picture size works.
  final double height;

  /// How much it follows the turns: far things slide less.
  final double rate;

  /// Above the horizon (share of the screen) or below it (pixels).
  final double raise;
  final double sink;

  /// Drawn over the haze at the horizon instead of behind it.
  final bool inFront;

  /// Hidden where the city is not in sight.
  final bool onlyNearCity;

  /// Stands where the snow ends instead of at the horizon. The two are far
  /// apart when the camera is high in the air.
  final bool onFarEdge;

  /// Multiplied with the picture.
  final Color? tint;
}

/// How a stage looks and how its camera stands. No gameplay in here.
class StageTheme {
  const StageTheme({
    required this.sky,
    required this.fog,
    required this.fogStart,
    required this.fogEnd,
    required this.layers,
    this.fogCoversThings = false,
    this.snowLight = 0xFFE9F3FF,
    this.snowShade = 0xFFB4D0F3,
    this.snowDip = 0xFF86ABDF,
    this.flakes = 36,
    this.drawDepth = GameTuning.drawDepth,
    this.sceneryDepth = GameTuning.sceneryDepth,
    this.spawnDepth = GameTuning.spawnDepth,
    this.horizonFraction = GameTuning.horizonFraction,
    this.playerLineFraction = GameTuning.playerLineFraction,
    this.lateralUnitFraction = GameTuning.lateralUnitFraction,
    this.maxPitchShift = GameTuning.maxPitchShift,
    this.cameraFollowsJumps = true,
  });

  /// From the top of the sky to the horizon.
  final List<Color> sky;

  /// Far snow fades to this colour between the two depths.
  final int fog;
  final double fogStart;
  final double fogEnd;

  /// Trees, buildings and obstacles fade too, not only the snow.
  final bool fogCoversThings;
  final List<BackdropLayer> layers;

  final int snowLight;
  final int snowShade;
  final int snowDip;

  /// Falling snowflakes on screen.
  final int flakes;

  /// How far ahead the snow, the scenery and the obstacles are shown.
  final double drawDepth;
  final double sceneryDepth;
  final double spawnDepth;

  // See [GameTuning] for these.
  final double horizonFraction;
  final double playerLineFraction;
  final double lateralUnitFraction;
  final double maxPitchShift;

  /// In long jumps the camera rises with the player and looks down on the
  /// landing place.
  final bool cameraFollowsJumps;

  /// 0 is clear, 1 is nothing but fog.
  double fogAt(double depth) =>
      ((depth - fogStart) / (fogEnd - fogStart)).clamp(0.0, 1.0);

  static StageTheme of(RaceStage stage) => switch (stage) {
    RaceStage.slope || RaceStage.street => _sunny,
    RaceStage.city => _stormy,
    RaceStage.volcano => _volcano,
    RaceStage.junction => _junction,
    RaceStage.shrine => _shrine,
  };

  static const StageTheme _sunny = StageTheme(
    sky: [Color(0xFF2F84E6), Color(0xFF7CC4F6), Color(0xFFDDF1FC)],
    fog: 0xFFE3EEFD,
    fogStart: 60,
    fogEnd: 230,
    layers: [
      BackdropLayer(Art.clouds, height: 0.24, rate: 0.22, raise: 0.06),
      BackdropLayer(Art.farLayer, height: 0.2, rate: 0.5, sink: 3),
      BackdropLayer(
        Art.midLayer,
        height: 0.055,
        rate: 0.8,
        sink: 5,
        inFront: true,
      ),
    ],
  );

  static const StageTheme _stormy = StageTheme(
    sky: [Color(0xFF56647F), Color(0xFF8797B2), Color(0xFFC3D0E2)],
    fog: 0xFFC6D6E8,
    fogStart: 45,
    fogEnd: 390,
    fogCoversThings: true,
    layers: [
      BackdropLayer(
        Art.clouds,
        height: 0.26,
        rate: 0.18,
        raise: 0.07,
        tint: Color(0xFFB3BDCF),
      ),
      BackdropLayer(
        Art.cityMountains,
        height: 0.19,
        rate: 0.45,
        sink: 4,
        inFront: true,
        onFarEdge: true,
      ),
      BackdropLayer(
        Art.citySkyline,
        height: 0.1,
        rate: 0.65,
        sink: 4,
        inFront: true,
        onFarEdge: true,
        onlyNearCity: true,
      ),
    ],
    snowLight: 0xFFEAF5FC,
    snowShade: 0xFFCBE0F0,
    snowDip: 0xFFBAD4EB,
    flakes: 70,
    drawDepth: GameTuning.cityDrawDepth,
    sceneryDepth: 370,
    spawnDepth: 260,
    horizonFraction: 0.27,
    playerLineFraction: 0.54,
    lateralUnitFraction: 0.31,
    maxPitchShift: 0.2,
  );

  /// Stage 4: clear blue sky, warm haze low down, light blue fog.
  static const StageTheme _volcano = StageTheme(
    sky: [Color(0xFF3E7BC9), Color(0xFF8CC2EE), Color(0xFFF3DCC4)],
    fog: 0xFFC4DDF0,
    fogStart: 70,
    fogEnd: 400,
    fogCoversThings: true,
    layers: [
      BackdropLayer(
        Art.clouds,
        height: 0.24,
        rate: 0.2,
        raise: 0.07,
        tint: Color(0xFFE2D8CF),
      ),
      BackdropLayer(
        Art.volcanoRange,
        height: 0.22,
        rate: 0.45,
        sink: 4,
        inFront: true,
        onFarEdge: true,
      ),
      BackdropLayer(
        Art.volcanoWoods,
        height: 0.07,
        rate: 0.75,
        sink: 5,
        inFront: true,
        onFarEdge: true,
      ),
    ],
    snowLight: 0xFFF1F4F7,
    snowShade: 0xFFC9D3DE,
    snowDip: 0xFF9FAFC2,
    flakes: 24,
    drawDepth: GameTuning.cityDrawDepth,
    sceneryDepth: 340,
    spawnDepth: 240,
    horizonFraction: 0.26,
    playerLineFraction: 0.53,
    lateralUnitFraction: 0.33,
    maxPitchShift: 0.18,
  );

  /// Stage 5: a clear cold day, pale blue fog, the city far below.
  static const StageTheme _junction = StageTheme(
    sky: [Color(0xFF3F86DD), Color(0xFF86BEEC), Color(0xFFD6ECFA)],
    fog: 0xFFB6DBF2,
    fogStart: 60,
    fogEnd: 400,
    fogCoversThings: true,
    layers: [
      BackdropLayer(Art.clouds, height: 0.24, rate: 0.2, raise: 0.07),
      BackdropLayer(
        Art.cityMountains,
        height: 0.2,
        rate: 0.45,
        sink: 4,
        inFront: true,
        onFarEdge: true,
      ),
      BackdropLayer(
        Art.citySkyline,
        height: 0.1,
        rate: 0.65,
        sink: 4,
        inFront: true,
        onFarEdge: true,
        onlyNearCity: true,
      ),
    ],
    snowLight: 0xFFF0F7FC,
    snowShade: 0xFFCADDEE,
    snowDip: 0xFFB0CBE4,
    flakes: 40,
    drawDepth: GameTuning.cityDrawDepth,
    sceneryDepth: 360,
    spawnDepth: 250,
    horizonFraction: 0.27,
    playerLineFraction: 0.54,
    lateralUnitFraction: 0.32,
    maxPitchShift: 0.2,
  );

  /// Stage 6: a bright frosty day between ice cliffs, golden woods below.
  static const StageTheme _shrine = StageTheme(
    sky: [Color(0xFF3C8BE0), Color(0xFF88C6F0), Color(0xFFE0F2FB)],
    fog: 0xFFC2E2F4,
    fogStart: 60,
    fogEnd: 380,
    fogCoversThings: true,
    layers: [
      BackdropLayer(Art.clouds, height: 0.24, rate: 0.2, raise: 0.07),
      BackdropLayer(
        Art.shrinePeaks,
        height: 0.21,
        rate: 0.45,
        sink: 4,
        inFront: true,
        onFarEdge: true,
      ),
      BackdropLayer(
        Art.shrineWoods,
        height: 0.06,
        rate: 0.75,
        sink: 5,
        inFront: true,
        onFarEdge: true,
      ),
    ],
    snowLight: 0xFFF1F7FB,
    snowShade: 0xFFC8DCEC,
    snowDip: 0xFFA9C4DE,
    flakes: 34,
    drawDepth: GameTuning.cityDrawDepth,
    sceneryDepth: 350,
    spawnDepth: 250,
    horizonFraction: 0.27,
    playerLineFraction: 0.54,
    lateralUnitFraction: 0.32,
    maxPitchShift: 0.2,
  );
}
