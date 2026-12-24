/// Every gameplay and camera number in one place.
///
/// Units: depth/distance in metres, lateral position in lateral units (0 is the
/// middle of the slope), sprite sizes and jump heights in design units
/// ([designPerLateral] of them make one lateral unit).
abstract final class GameTuning {
  // ---------------------------------------------------------------- Race
  /// Metres travelled per second for each displayed km/h. Real life is 1/3.6
  /// (0.28); a little more so that the race still feels fast. It was 0.45
  /// until 2026-12-22, when the user found it too fast to control.
  static const double worldSpeedPerKmh = 0.34;

  /// The same for the speed across the slope: kept at the old 0.45 when the
  /// race was slowed down, so that steering did not get slower with it.
  static const double crossSpeedPerKmh = 0.45;

  /// Long frames are simulated in steps of at most this many seconds.
  static const double maxStep = 1 / 60;

  /// Below this frame rate the game slows down instead of simulating more.
  static const double maxFrameTime = 1 / 15;

  /// How often the HUD is refreshed, in seconds.
  static const double hudInterval = 1 / 15;

  // -------------------------------------------------------------- Camera
  /// Metres from the camera to the player. Smaller means a wider lens.
  static const double cameraDepth = 11;

  /// Screen heights, as a fraction from the top. The distance between the two
  /// is the height of the camera above the snow.
  static const double horizonFraction = 0.25;
  static const double playerLineFraction = 0.5;

  /// Screen widths covered by one lateral unit at the player. Sets how big the
  /// player is: 0.38 makes the sled about 13% of the screen width.
  static const double lateralUnitFraction = 0.38;

  /// The same four for the close camera at the slingshot.
  static const double closeCameraDepth = 12;
  static const double closeHorizonFraction = 0.24;
  static const double closePlayerLineFraction = 0.73;
  static const double closeLateralUnitFraction = 0.7;

  /// Seconds to pull back from the slingshot to the chase view.
  static const double pullBackSeconds = 1.0;

  /// Share of the player's move across the slope that the camera follows.
  /// At 1 the sled stays in the middle of the screen and the slope moves
  /// around it, as in Sled Surfers (2026-12-21).
  static const double cameraFollowShare = 1;

  /// Seconds the camera lags behind that move.
  static const double cameraSideLag = 0.04;

  /// The camera looks the way the sled is going, like a camera hanging
  /// behind it on a rope: this share of the sled's angle to the track, at
  /// most [maxCameraTurn] lateral units per metre, late by the time the sled
  /// needs for [cameraRopeMetres].
  static const double cameraHeadingShare = 0.6;
  static const double maxCameraTurn = 0.1;
  static const double cameraRopeMetres = 11;

  /// The player never gets further than this from the middle of the view, in
  /// screen widths, so the sled stays on screen at the edges of the slope.
  static const double maxLateralLag = 0.34;
  static const double heightLag = 0.12;
  static const double yawLag = 0.22;
  static const double pitchLag = 0.25;

  /// 0 keeps the camera level, 1 tilts it fully with the slope.
  static const double pitchFollow = 0.65;

  /// Largest shift of the horizon by the pitch, in screen heights.
  static const double maxPitchShift = 0.12;

  /// Largest roll into a turn of the track, in radians (about 1 degree).
  /// Steering does not roll the picture.
  static const double maxRoll = 0.02;

  /// Wider lens at high speed: the share by which things shrink, and more
  /// while a boost lasts.
  static const double fovKick = 0.30;
  static const double fovKickFromKmh = 20;
  static const double fovKickFullKmh = 120;
  static const double boostFovKick = 0.10;

  /// Soft sideways sway of the picture at full speed, in pixels.
  static const double swayPixels = 5;

  /// Camera shake in design units.
  static const double hitShake = 16;
  static const double landingShake = 10;

  /// Wider screens than this do not make everything bigger.
  static const double maxScreenAspect = 0.62;
  static const double designPerLateral = 300;

  /// Design units in one metre of hill height.
  static const double designPerMetreUp = 80;

  /// Everything nearer than this is out of sight below the screen.
  static const double despawnDepth = -8.5;
  static const double drawDepth = 240;

  /// Stage 3 shows more, because the jumps look down on the city.
  static const double cityDrawDepth = 420;
  static const double sceneryDepth = 170;
  static const double spawnDepth = 120;

  // --------------------------------------------------------------- Track
  static const double segmentLength = 2;

  /// Usual half width of the slope, and how far it narrows and widens.
  static const double slopeHalfWidth = 2.3;
  static const double minHalfWidth = 2;
  static const double maxHalfWidth = 2.65;

  /// Sharpest turn: change of heading (lateral units per metre) per metre.
  static const double maxCurve = 0.0042;

  /// Steepest hill: metres up per metre forward.
  static const double maxSlope = 0.32;
  static const double startStraight = 50;
  static const double finishStraight = 60;
  static const double biomeLength = 400;

  /// Places for items on a slope of the usual width.
  static const List<double> lanes = [
    -2, -1.6, -1.2, -0.8, -0.4, 0, 0.4, 0.8, 1.2, 1.6, 2, //
  ];
  static const double firstRowDistance = 35;
  static const double rowSpacing = 20;

  /// Share of the rows with only pickups and no obstacle, and the chance of
  /// a second obstacle in a row of the street or a designed stage. Fewer
  /// obstacles since 2026-12-22, asked by the user.
  static const double emptyRowShare = 0.3;
  static const double secondObstacleChance = 0.25;
  static const double rampToObstacleGap = 6;

  // ------------------------------------------------------ Street (stage 2)
  /// Metres between two rows of houses on one side.
  static const double houseSpacing = 13;

  /// Metres behind a ramp where the car to fly over stands.
  static const double rampToCarGap = 14;

  /// Cars and houses fade out over this many metres behind the player.
  static const double bigFadeDepth = 4;

  /// How far the middle of a house in the way is inside the kerb.
  static const double houseInStreet = 0.15;

  // -------------------------------------------------------- City (stage 3)
  /// Ramps of a [RampPlan] change the gravity during the flight, so that the
  /// sled comes down at the planned place. These are the limits.
  static const double minAimedGravity = 380;
  static const double maxAimedGravity = 5200;

  /// Air time pays more here, because flying is what this stage is about.
  static const double cityAirCoinsPerSecond = 10;

  /// Free metres behind a planned landing place.
  static const double landingRoom = 26;

  /// The rival drives faster, because the way leads down all the time, but
  /// never so fast that a full upgrade cannot beat it.
  static const double cityRivalExtraKmh = 8;
  static const double cityRivalExtraPerWin = 3;
  static const double cityRivalMaxKmh = 106;

  /// Camera in long jumps: metres that the player rises in the picture before
  /// the camera rises too, and how far it may stay behind.
  static const double airHeadroom = 1.2;
  static const double maxHeightLag = 2.6;

  /// Share by which things shrink in a long jump, and the jump height in
  /// metres for the full effect.
  static const double airZoomOut = 0.14;
  static const double airZoomHeight = 14;

  // ---------------------------------------------- Volcano Valley (stage 4)
  /// Metres along the way of a boost pad.
  static const double padLength = 5;

  /// The giant snowball: rolls out of a side gully at [snowballFrom] metres,
  /// [snowballStartSeconds] after GO, at a steady speed slower than the
  /// sleds, so that most racers catch up and must get past it. It smashes
  /// on the wall at [snowballSmashAt] metres, near the end of the gully.
  static const double snowballFrom = 780;
  static const double snowballSmashAt = 1066;
  static const double snowballStartSeconds = 25;
  static const double snowballKmh = 30;

  /// Drawn width in design units, and half the width that can be touched
  /// in lateral units.
  static const double snowballWidth = 560;
  static const double snowballHalfWidth = 0.85;

  /// Sideways weave: at most this far from the middle, once every so many
  /// metres, always leaving this much room to the edge.
  static const double snowballWeave = 0.9;
  static const double snowballWeaveMetres = 90;
  static const double snowballRoom = 1.3;

  /// Metres before and behind its middle where it can be touched; too high
  /// to jump over (design units).
  static const double snowballReach = 1.6;
  static const double snowballClearance = 150;

  /// Metres from the snow to the bottom of a lantern bridge: above every jump.
  static const double bridgeHeight = 8;

  /// Heard within this many metres, felt when it smashes within the second.
  static const double snowballHearing = 80;
  static const double snowballFeeling = 60;

  /// Hitting a wall of houses or ice hard is worse than a bank of snow.
  static const double wallHitLossKmh = 20;

  // --------------------------------------------------------------- Speed
  static const double minSpeedKmh = 18;

  /// km/h gained per second on a slope of 1 (45 degrees) straight down.
  static const double slopePull = 85;

  /// km/h gained per second on ice.
  static const double iceGain = 7;

  /// Boosts last this much longer on ice and in the air.
  static const double iceGlide = 1.8;
  static const double airGlide = 1.6;

  /// Seconds to get back to normal speed after a climb.
  static const double climbRecovery = 1.6;

  /// Most speed above or below normal.
  static const double maxBoostKmh = 75;
  static const double maxSlowdownKmh = 18;

  static const double crystalBoostKmh = 4.5;
  static const double rampBoostKmh = 8;

  /// Pickups do not boost beyond this.
  static const double maxPickupBoostKmh = 17;

  /// Share of the speed that is left right after a full hit.
  static const double stumbleSpeedFactor = 0.35;

  /// Share of a full launch from which the Baby shows its speed picture.
  static const double boostPoseFrom = 0.3;

  // ------------------------------------------------------------ Steering
  // Like Sled Surfers (2026-12-21): the stick turns the sled, and the sled
  // goes the way it points. These are our own starting values, to be tuned
  // on a phone.

  /// Finger offset for a full stick, in screen widths (Sled Surfers: 128 of
  /// a 1080 wide canvas), and seconds the stick picture takes to fade.
  static const double stickRange = 0.12;
  static const double stickFade = 0.5;

  /// Turning speed at full stick, radians per second.
  static const double maxTurnRate = 4.2;

  /// Time the turning speed takes to follow the stick. Small is instant.
  static const double turnSmoothTime = 0.04;

  /// Share of the turning left in the air (Sled Surfers: 0.15).
  static const double airSteer = 0.15;

  /// No turning below this speed.
  static const double minSteerKmh = 5;

  /// Largest angle to the track in radians, slow (40 km/h and less) and fast
  /// (100 km/h and more): about 37 and 26 degrees.
  static const double maxHeadingSlow = 0.65;
  static const double maxHeadingFast = 0.42;

  /// Per second, how fast the sled turns back down the slope without a
  /// finger to the side, and while steering.
  static const double fallLineReturn = 4;
  static const double fallLineReturnSteering = 0.3;

  /// How fast the speed across the slope follows the angle: the grip of the
  /// snow. Low means sliding. In the air it keeps nearly all of it.
  static const double snowGrip = 22;
  static const double iceGrip = 2;
  static const double airGrip = 1;

  /// Metres in one lateral unit, to turn an angle and a speed into a speed
  /// across the slope.
  static const double metresPerLateral = designPerLateral / designPerMetreUp;

  /// A car or house hit pushes the sled aside; this is how fast the push
  /// fades, per second.
  static const double shoveFade = 6;

  // --------------------------------------------------------------- Banks
  /// The wall starts this far inside the edge and can be ridden this far out.
  static const double bankInside = 0.35;
  static const double bankRide = 0.3;

  /// How fast the wall turns the sled back to the slope: radians per second
  /// for each lateral unit up the wall.
  static const double bankTurn = 6;

  /// Sideways speed above which hitting the wall costs speed.
  static const double bankHardHit = 2.4;

  /// The same for the walls of stage 3: holding on into them costs speed.
  static const double wallHardHit = 1.6;
  static const double bankHitLossKmh = 12;

  // ----------------------------------------------------------------- Air
  static const double gravity = 1300;
  static const double rampTakeOff = 820;

  /// The player's own jump (swipe up) is lower than a ramp's.
  static const double hopTakeOff = 455;
  static const double hopSeconds = 2 * hopTakeOff / gravity;

  /// Seconds on the ground before the player can jump again.
  static const double hopRest = 0.25;

  /// Above this height the player passes over things on the ground.
  static const double groundClearance = 35;

  /// The same for cars, trucks and houses. Higher than the player's own jump.
  static const double bigClearance = 90;

  /// Air time counts after this many seconds and then pays per second.
  static const double airTimeFrom = 0.35;
  static const double airCoinsPerSecond = 10;

  /// Swipe down in the air: the sled falls at least this fast at once, with
  /// this much gravity, so that it lands in about a fifth of a second.
  static const double diveSpeed = 900;
  static const double diveGravity = 4000;

  /// Landing from this fall speed counts as hard.
  static const double hardLanding = 420;

  // --------------------------------------------------------------- Touch
  /// A swipe moves at least this far up or down, in screen heights, within
  /// [swipeTime] seconds of the touch, and this many times as far up or down
  /// as sideways. Slower or flatter moves only steer.
  static const double swipeDistance = 0.05;
  static const double swipeTime = 0.3;
  static const double swipeUpright = 1.2;

  // ----------------------------------------------------------- Slingshot
  /// Longest pull, as a fraction of the screen height.
  static const double maxPullFraction = 0.11;

  /// Releasing with less power than this puts the sled back.
  static const double minLaunchPower = 0.15;

  /// Angle to the track, in radians, of a launch with a full sideways pull.
  static const double launchAimHeading = 0.25;

  // --------------------------------------------------------------- Rival
  /// The rival waits in its own slingshot this far ahead and to the side,
  /// like a starting grid, not right beside the player. It leaves a moment
  /// after the player, so that it is where it would be after starting
  /// level with the player: the head start is only for the look.
  static const double botStartLateral = 0.75;
  static const double botStartAhead = 5.5;
  static const double botScale = 1;
  static const double botLateralSpeed = 1.6;
  static const double botLookAhead = 20;

  // -------------------------------------------------------- With friends
  /// Lateral units between two places at the start line. Neighbours share a
  /// post of their slingshots.
  static const double startSpacing = 0.52;

  /// The same size for everyone, so that nobody is easier to hit.
  static const double friendsBodyScale = 0.9;

  /// How close the camera is at the start, 0..1. Far enough to see all four.
  static const double friendsStartClose = 0.36;

  /// Seconds the others have to arrive after the first one.
  static const double finishWait = 20;

  /// Seconds between two positions sent to the others in a room.
  static const double pingInterval = 0.1;

  /// How a friend's sled follows the positions received: metres behind or
  /// ahead at which it jumps there, and how fast it closes smaller gaps.
  static const double remoteSnapGap = 25;
  static const double remoteCatchUp = 3;
  static const double remoteSideCatchUp = 8;

  /// km/h that the stand-in bots are faster or slower than the normal speed,
  /// so that a decent player can come in at any place. They take no crystals,
  /// but also hit nothing and never fly off a ramp. One for each bot.
  static const List<double> standInSlopeKmh = [2, 6, 10];
  static const List<double> standInStreetKmh = [-2, 1, 4];
  static const List<double> standInCityKmh = [-16, -13, -10];
  static const List<double> standInVolcanoKmh = [-14, -11, -8];
  static const List<double> standInJunctionKmh = [-15, -12, -9];
  static const List<double> standInShrineKmh = [-15, -12, -9];

  /// Names are shown up to this many metres ahead.
  static const double nameDepth = 70;

  // ------------------------------------------------------------- Effects
  static const double speedLinesFromKmh = 75;
  static const double trailSeconds = 1.8;
}
