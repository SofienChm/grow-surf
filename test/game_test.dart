import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:grow_surfers/app.dart';
import 'package:grow_surfers/game/grow_surfers_game.dart';
import 'package:grow_surfers/game/components/boost_pad_component.dart';
import 'package:grow_surfers/game/components/collectible_component.dart';
import 'package:grow_surfers/game/components/fog_painter.dart';
import 'package:grow_surfers/game/components/obstacle_component.dart';
import 'package:grow_surfers/game/components/ramp_component.dart';
import 'package:grow_surfers/game/components/track_entity.dart';
import 'package:grow_surfers/game/course.dart';
import 'package:grow_surfers/game/game_sprites.dart';
import 'package:grow_surfers/game/game_tuning.dart';
import 'package:grow_surfers/game/perspective.dart';
import 'package:grow_surfers/game/steering_input.dart';
import 'package:grow_surfers/game/sled_motion.dart';
import 'package:grow_surfers/game/snowball_path.dart';
import 'package:grow_surfers/game/shrine_level.dart';
import 'package:grow_surfers/game/stage_layout.dart';
import 'package:grow_surfers/game/track_manager.dart';
import 'package:grow_surfers/game/stage_theme.dart';
import 'package:grow_surfers/models/evolution_stage.dart';
import 'package:grow_surfers/models/player_profile.dart';
import 'package:grow_surfers/models/race_stage.dart';
import 'package:grow_surfers/models/run_stats.dart';
import 'package:grow_surfers/models/friends_match.dart';
import 'package:grow_surfers/models/friends_room.dart';
import 'package:grow_surfers/services/ad_reward_service.dart';
import 'package:grow_surfers/services/friends_service.dart';
import 'package:grow_surfers/services/game_feedback.dart';
import 'package:grow_surfers/services/progression_service.dart';
import 'package:grow_surfers/services/settings_service.dart';
import 'package:grow_surfers/ui/overlays/upgrade_card.dart';
import 'package:grow_surfers/ui/splash_gate.dart';
import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const double _frame = 1 / 60;

Future<GrowSurfersGame> _pumpGame(
  WidgetTester tester, {
  int seed = 1,
  PlayerProfile profile = const PlayerProfile(),
  bool skipSplash = true,
  FriendsService? friends,
  RaceStage? onlyArtOf,
  GameFeedback? feedback,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final game = GrowSurfersGame(
    progression: InMemoryProgressionService(profile),
    ads: const NoAdRewardService(),
    friends: friends,
    feedback: feedback,
    random: Random(seed),
  );
  // Image decoding needs real time, so do it before the fake clock starts.
  await tester.runAsync(() async {
    // Normally all art, so that tests can switch stages without waiting.
    await game.sprites.load(
      game.images,
      stage: onlyArtOf ?? RaceStage.slope,
      everything: onlyArtOf == null,
    );
    final splashDecoded = Completer<void>();
    SplashGate.image
        .resolve(ImageConfiguration.empty)
        .addListener(
          ImageStreamListener((_, _) {
            if (!splashDecoded.isCompleted) splashDecoded.complete();
          }),
        );
    await splashDecoded.future;
  });
  await tester.pumpWidget(GrowSurfersApp(key: UniqueKey(), game: game));
  await tester.pump();
  if (skipSplash) {
    await tester.pump(SplashGate.minimumTime);
    await tester.pump();
    await tester.pump(SplashGate.fadeTime * 1.1);
    await tester.pump();
  }
  return game;
}

/// From the home menu: opens the slingshot and fires at full power.
Future<void> _launch(WidgetTester tester, {Offset pull = _fullPull}) async {
  await tester.tap(find.text('TAP TO PLAY'));
  await tester.pump();
  await tester.dragFrom(const Offset(206, 720), pull);
  await tester.pump();
}

const Offset _fullPull = Offset(0, 180);

/// Wins the stages before [stage], each after the win that opens it.
void _openBefore(ProgressionService progression, RaceStage stage) {
  final before = stage.unlockedBy;
  if (before == null || progression.isUnlocked(stage)) return;
  _openBefore(progression, before);
  progression.selectStage(before);
  progression.recordRun(const RunStats(raceLength: 1, outcome: RunOutcome.won));
}

/// Chooses [stage], after the win that opens it.
void _openStage(GrowSurfersGame game, RaceStage stage, {int level = 1}) {
  final progression = game.progression;
  _openBefore(progression, stage);
  progression.selectStage(game.stage.value);
  game.selectStage(stage);
  progression.recordRun(const RunStats(raceLength: 1, outcome: RunOutcome.won));
  expect(game.stage.value, stage);
  if (level == 1) return;
  progression.recordRun(const RunStats(raceLength: 1, distance: 1e7));
  for (var i = 1; i < level; i++) {
    progression.buyUpgrade(UpgradeKind.sled);
    progression.buyUpgrade(UpgradeKind.grow);
  }
}

/// Lets the pictures that load in the background arrive.
Future<void> _settleArt(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 300 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}

/// From the home menu: practice with bots in [stage], fired at full power.
Future<void> _practice(
  WidgetTester tester,
  GrowSurfersGame game,
  RaceStage stage,
) async {
  await tester.tap(find.text('FRIENDS'));
  await tester.pump();
  game.changeMatch(stage: stage);
  await tester.pump();
  await _settleArt(
    tester,
    () => game.sprites.racersReady && game.sprites.isReady(stage),
  );
  game.sprites.missing.clear(); // The menu may have shown stage 1 first.
  await tester.tap(find.text('PRACTICE WITH BOTS'));
  await tester.pump();
  await _settleArt(tester, () => game.phase == GamePhase.aiming);
  await tester.dragFrom(const Offset(206, 720), _fullPull);
  await tester.pump();
}

Future<GrowSurfersGame> _startGame(
  WidgetTester tester, {
  int seed = 1,
  PlayerProfile profile = const PlayerProfile(),
  GameFeedback? feedback,
}) async {
  final game = await _pumpGame(
    tester,
    seed: seed,
    profile: profile,
    feedback: feedback,
  );
  await _launch(tester);
  expect(game.isRunning, isTrue);
  return game;
}

/// Drives straight through [scene], with nothing else on the track.
void _driveThrough(
  GrowSurfersGame game,
  List<TrackEntity> scene, {
  void Function()? onFrame,
}) {
  game.track.useOnly(scene);
  while (game.player.travelled < scene.last.trackDistance + 2) {
    game.update(_frame);
    onFrame?.call();
  }
}

/// Plays a whole race like a decent human who misses some pickups.
void _playRace(GrowSurfersGame game, Random random, {double missRate = 0.3}) {
  final skipped = <TrackEntity, bool>{};
  while (game.isRunning) {
    final pickups =
        game.track.entities
            .whereType<CollectibleComponent>()
            .where((e) => e.depth > 3 && e.depth < 30 && !e.isRemoving)
            .toList()
          ..sort((a, b) => a.depth.compareTo(b.depth));
    if (pickups.isNotEmpty) {
      final next = pickups.first;
      final skip = skipped.putIfAbsent(
        next,
        () => random.nextDouble() < missRate,
      );
      if (!skip) game.player.steerTo(next.lateral);
    }
    game.update(_frame);
  }
}

void main() {
  group('camera', () {
    /// Looks at the slope from [at] metres, after the camera has settled.
    Perspective viewFrom(double at, {int seed = 1, double speed = 50}) {
      final view = Perspective()..resize(Vector2(400, 800));
      view.course.generate(seed);
      for (var i = 0; i < 300; i++) {
        view.update(_frame, travelled: at, speedKmh: speed, pulledBack: true);
      }
      return view;
    }

    test('far things are smaller and closer to the horizon', () {
      final view = viewFrom(0);
      expect(view.depthScale(0), 1);
      expect(view.depthScale(50), lessThan(view.depthScale(10)));
      expect(view.project(0, 0).dy, closeTo(view.playerY, 0.5));
      expect(view.project(0, 40).dy, lessThan(view.project(0, 10).dy));
      expect(view.project(0, 40).dy, greaterThan(view.horizonY));
      expect(view.project(1, 0).dx - view.project(0, 0).dx, view.lateralUnit);
      // Horizon about 25% from the top, player about half way down.
      expect(view.horizonY / 800, closeTo(0.25, 0.01));
      expect(view.playerY / 800, closeTo(0.5, 0.01));
    });

    test('the snow reaches below the screen everywhere on the slope', () {
      for (var at = 0.0; at < 1200; at += 15) {
        final view = viewFrom(at, seed: 3, speed: 110);
        expect(
          view.project(0, GameTuning.despawnDepth).dy,
          greaterThan(800),
          reason: 'at $at m',
        );
      }
    });

    test('the camera turns with the slope and tilts with the hills', () {
      final yaws = <double>[];
      final horizons = <double>[];
      for (var at = 60.0; at < 1100; at += 20) {
        final view = viewFrom(at);
        yaws.add(view.yaw);
        horizons.add(view.horizonY / 800);
      }
      expect(yaws.reduce(max) - yaws.reduce(min), greaterThan(0.1));
      expect(horizons.reduce(max), greaterThan(0.28));
      expect(horizons.reduce(min), lessThan(0.22));
    });

    test('it keeps the sled in the middle, a little late', () {
      final view = viewFrom(0);
      view.update(_frame, lateral: 1, pulledBack: true);
      expect(view.cameraLateral, inExclusiveRange(0, 1));
      for (var i = 0; i < 30; i++) {
        view.update(_frame, lateral: 1, pulledBack: true);
      }
      final offCentre = view.screenX(1, 0) - view.width / 2;
      expect(offCentre.abs(), lessThan(view.width * 0.03));
    });

    test('it swings round the way the sled goes, and does not roll', () {
      double yawWith(double heading) {
        final view = viewFrom(0, speed: 80);
        for (var i = 0; i < 60; i++) {
          view.update(_frame, heading: heading, speedKmh: 80, pulledBack: true);
        }
        expect(view.roll.abs(), lessThan(0.001), reason: 'straight start');
        return view.yaw;
      }

      final straight = yawWith(0);
      expect(yawWith(0.4), greaterThan(straight + 0.02));
      expect(yawWith(-0.4), lessThan(straight - 0.02));
    });

    test('things behind a hill are hidden', () {
      var hidden = 0;
      for (var at = 60.0; at < 1100; at += 20) {
        final view = viewFrom(at);
        for (var depth = 5.0; depth < 120; depth += 5) {
          if (view.project(0, depth).dy > view.crestY(depth) + 2) hidden++;
          expect(
            view.projectFlat(0, depth).dy,
            lessThanOrEqualTo(view.crestY(depth)),
          );
        }
      }
      expect(hidden, greaterThan(10));
    });

    test('speed makes the lens wider', () {
      final slow = viewFrom(0, speed: 40);
      final fast = viewFrom(0, speed: 110);
      expect(fast.lateralUnit, lessThan(slow.lateralUnit * 0.85));
    });
  });

  group('course', () {
    test('the same seed gives the same slope', () {
      final a = Course(7), b = Course(7), other = Course(8);
      var differences = 0;
      for (var at = 0.0; at < 3000; at += 10) {
        expect(a.centre(at), b.centre(at));
        expect(a.height(at), b.height(at));
        if (a.height(at) != other.height(at)) differences++;
      }
      expect(a.ramps.length, b.ramps.length);
      expect(differences, greaterThan(50));
    });

    test('there are no impossible places, also far past the finish', () {
      for (var seed = 0; seed < 60; seed++) {
        final course = Course(seed);
        for (var at = 0.0; at < 4000; at += 2) {
          final segment = course.segmentAt(at);
          expect(segment.curve.abs(), lessThanOrEqualTo(GameTuning.maxCurve));
          expect(
            segment.slope.abs(),
            lessThanOrEqualTo(GameTuning.maxSlope + 1e-9),
          );
          expect(
            segment.halfWidth,
            inInclusiveRange(GameTuning.minHalfWidth, GameTuning.maxHalfWidth),
          );
          // Ice always leaves snow on at least one side.
          expect(segment.iceHalfWidth, lessThan(segment.halfWidth * 0.6));
          // No steps or gaps between pieces.
          expect(
            (course.height(at + 1) - course.height(at)).abs(),
            lessThan(1),
          );
          expect(
            (course.centre(at + 1) - course.centre(at)).abs(),
            lessThan(3),
          );
        }
        final ramps = course.ramps;
        for (var i = 1; i < ramps.length; i++) {
          expect(ramps[i].distance - ramps[i - 1].distance, greaterThan(80));
        }
      }
    });

    test('every race has turns both ways, hills, and a straight finish', () {
      for (var seed = 0; seed < 20; seed++) {
        final course = Course(seed);
        final curves = [
          for (var at = 60.0; at < 1100; at += 5) course.curvature(at),
        ];
        final heights = [
          for (var at = 60.0; at < 1100; at += 5) course.height(at),
        ];
        expect(curves.reduce(max), greaterThan(0.0008));
        expect(curves.reduce(min), lessThan(-0.0008));
        expect(heights.reduce(max) - heights.reduce(min), greaterThan(3));
        for (var at = 1150.0; at < 1240; at += 5) {
          expect(course.curvature(at), 0);
          expect(course.height(at), closeTo(0, 1e-6));
        }
      }
    });
  });

  group('street course', () {
    Course street(int seed) => Course(seed, RaceStage.street);

    test('is mostly straight, with a turn once in a while', () {
      double turning(Course course) {
        var metres = 0;
        for (var at = 0; at < 1200; at++) {
          if (course.curvature(at.toDouble()) != 0) metres++;
        }
        return metres / 1200;
      }

      var streets = 0.0, slopes = 0.0;
      for (var seed = 0; seed < 40; seed++) {
        final share = turning(street(seed));
        expect(share, inExclusiveRange(0.02, 0.35), reason: 'seed $seed');
        streets += share / 40;
        slopes += turning(Course(seed)) / 40;
      }
      debugPrint('turning: street $streets, slope $slopes');
      expect(streets, lessThan(slopes * 0.6));
    });

    test('has no impossible places and a straight, level finish', () {
      for (var seed = 0; seed < 40; seed++) {
        final course = street(seed);
        for (var at = 0.0; at < 3000; at += 2) {
          final segment = course.segmentAt(at);
          expect(segment.curve.abs(), lessThanOrEqualTo(GameTuning.maxCurve));
          expect(
            segment.slope.abs(),
            lessThanOrEqualTo(GameTuning.maxSlope + 1e-9),
          );
          expect(course.biomeAt(at), Biome.street);
        }
        for (var at = 1150.0; at < 1240; at += 5) {
          expect(course.curvature(at), 0);
          expect(course.height(at), closeTo(0, 1e-6));
        }
      }
    });
  });

  group('snow city', () {
    Course city(int seed) => Course(seed, RaceStage.city);
    const layout = StageLayout.snowCity;

    test('has the same seven sections in every race', () {
      expect(layout.length, RaceStage.city.raceLength);
      for (final seed in [1, 2]) {
        final course = city(seed);
        final order = <Biome>[];
        for (var at = 0.0; at < 2300; at += 5) {
          final biome = course.biomeAt(at);
          if (order.isEmpty || order.last != biome) order.add(biome);
        }
        expect(order, const [
          Biome.city,
          Biome.field,
          Biome.canyon,
          Biome.town,
          Biome.ledge,
          Biome.cliff,
          Biome.downtown,
        ]);
        final ramps = course.ramps;
        expect(ramps.length, 10);
        var from = 0.0;
        var i = 0;
        for (final section in layout.sections) {
          for (final plan in section.ramps) {
            expect(ramps[i++].distance, closeTo(from + plan.at, 2));
          }
          from += section.length;
        }
      }
    });

    test('the same seed gives the same course', () {
      final a = city(5), b = city(5), other = city(6);
      var differences = 0;
      for (var at = 0.0; at < 2600; at += 10) {
        expect(a.centre(at), b.centre(at));
        expect(a.height(at), b.height(at));
        if (a.height(at) != other.height(at)) differences++;
      }
      expect(differences, greaterThan(50));
    });

    test('is smooth, leads far down and ends straight and level', () {
      for (var seed = 0; seed < 40; seed++) {
        final course = city(seed);
        for (var at = 0.0; at < 3000; at += 1) {
          expect(course.curvature(at).abs(), lessThan(GameTuning.maxCurve));
          final rise = course.height(at + 1) - course.height(at);
          expect(rise, inInclusiveRange(-0.7, GameTuning.maxSlope));
          expect(
            (course.slope(at + 1) - course.slope(at)).abs(),
            lessThan(0.09),
          );
          expect(course.halfWidth(at), inInclusiveRange(2.2, 3.7));
        }
        final cliff = course.height(1500) - course.height(1740);
        expect(cliff, greaterThan(115));
        for (var at = 2242.0; at < 2400; at += 5) {
          expect(course.curvature(at), 0);
        }
        expect(course.slope(2400), closeTo(0, 1e-9));
      }
    });

    test('fog grows from clear to full', () {
      final theme = StageTheme.of(RaceStage.city);
      expect(theme.fogAt(-5), 0);
      expect(theme.fogAt(theme.fogStart), 0);
      expect(theme.fogAt((theme.fogStart + theme.fogEnd) / 2), 0.5);
      expect(theme.fogAt(theme.fogEnd), 1);
      expect(theme.fogAt(2000), 1);
      // The end of the snow must never be seen.
      for (final stage in RaceStage.values) {
        final theme = StageTheme.of(stage);
        expect(theme.fogAt(theme.drawDepth), 1);
      }
      expect(FogPainter.overlay(0xFF000000, 0, 0xFFFFFFFF, 0), 0);
      expect(FogPainter.overlay(0xFF000000, 0.3, 0xFFC6D6E8, 1), 0xFFC6D6E8);
    });
  });

  group('frost junction', () {
    Course junction(int seed) => Course(seed, RaceStage.junction);
    const layout = StageLayout.frostJunction;

    test('has the same nine sections, ramps and railway in every race', () {
      expect(layout.length, RaceStage.junction.raceLength);
      for (final seed in [1, 2]) {
        final course = junction(seed);
        final order = <Biome>[];
        for (var at = 0.0; at < 2400; at += 5) {
          final biome = course.biomeAt(at);
          if (order.isEmpty || order.last != biome) order.add(biome);
        }
        expect(order, const [
          Biome.junctionStreet,
          Biome.firstDrop,
          Biome.pinePlateau,
          Biome.iceSteps,
          Biome.apartmentStreet,
          Biome.highway,
          Biome.campsite,
          Biome.bigCliff,
          Biome.railValley,
        ]);
        expect(course.ramps.map((ramp) => ramp.distance), [
          for (final at in layout.rampDistances) closeTo(at, 2),
        ]);
        expect(course.rails, [2190]);
        // No ramp flies over the railway or lands on it.
        for (final ramp in course.ramps) {
          final landing = ramp.distance + ramp.plan!.flight;
          expect(
            (course.rails.single - landing).abs(),
            greaterThan(GameTuning.landingRoom),
          );
        }
      }
    });

    test('drops in two steps and off the big cliff, smoothly', () {
      for (var seed = 0; seed < 20; seed++) {
        final course = junction(seed);
        for (var at = 0.0; at < 2500; at += 1) {
          expect(course.curvature(at).abs(), lessThan(GameTuning.maxCurve));
          final rise = course.height(at + 1) - course.height(at);
          expect(rise, inInclusiveRange(-0.9, GameTuning.maxSlope));
          expect(
            (course.slope(at + 1) - course.slope(at)).abs(),
            lessThan(0.09),
          );
          expect(course.halfWidth(at), inInclusiveRange(2.3, 3.4));
        }
        double drop(double from, double to) =>
            course.height(from) - course.height(to);
        // The cliff is the biggest fall, then the two steps.
        expect(drop(1635, 1885), greaterThan(110));
        expect(drop(400, 560), greaterThan(25));
        expect(drop(925, 1055), greaterThan(28));
      }
    });

    testWidgets('shares the stage 3 pictures without freeing them', (
      tester,
    ) async {
      // Without a game, which would ask for the art of its own stage.
      final sprites = GameSprites();
      await tester.runAsync(
        () => sprites.load(Images(), stage: RaceStage.city),
      );
      for (final stage in [RaceStage.junction, RaceStage.city]) {
        await tester.runAsync(() => sprites.useStage(stage));
        expect(sprites.isReady(stage), isTrue);
        sprites[Art.buriedCar];
        sprites[Art.facadeGlass];
        expect(sprites.missing, isEmpty, reason: stage.name);
      }
      // Back in stage 3, the stage 5 pictures are freed.
      sprites[Art.tent];
      expect(sprites.missing, {Art.tent});
    });
  });

  group('shrine canyon', () {
    Course shrine(int seed) => Course(seed, RaceStage.shrine);
    const layout = StageLayout.shrineCanyon;

    test('has the parts of level 9 in its order and its one ramp', () {
      expect(layout.length, RaceStage.shrine.raceLength);
      for (final seed in [1, 2]) {
        final course = shrine(seed);
        final order = <Biome>[];
        for (var at = 0.0; at < 3850; at += 5) {
          final biome = course.biomeAt(at);
          if (order.isEmpty || order.last != biome) order.add(biome);
        }
        expect(order, const [
          Biome.goldenStart,
          Biome.rockCave,
          Biome.crateCanyon,
          Biome.graveSteps,
          Biome.village,
          Biome.iceCave,
          Biome.goldenDescent,
          Biome.templeApproach,
        ]);
        expect(course.ramps.single.distance, closeTo(1091.1, 0.01));
        expect(course.ramps.single.plan!.isPink, isTrue);
      }
    });

    test('has the heights of level 9 and rides smoothly', () {
      final course = shrine(0);
      for (var at = 0.0; at < 3950; at += 1) {
        expect(course.curvature(at), 0);
        expect(course.centre(at), 0);
        final rise = course.height(at + 1) - course.height(at);
        expect(rise, inInclusiveRange(-0.9, GameTuning.maxSlope));
        expect((course.slope(at + 1) - course.slope(at)).abs(), lessThan(0.09));
        expect(course.halfWidth(at), StageLayout.shrineHalfWidth);
      }
      // The flat parts of level 9 (its chart: 1195, 1101, 901, 701 m).
      expect(course.height(150), closeTo(0, 1));
      expect(course.height(1000), closeTo(1101 - 1195, 2.5));
      expect(course.height(2400), closeTo(901 - 1195, 2.5));
      expect(course.height(3500), closeTo(701 - 1195, 2.5));
    });

    test('puts what level 9 has in the way at its place, and only that', () {
      final inWay = [
        for (final thing in ShrineLevel.things)
          if (thing.$2.abs() <= ShrineLevel.wayHalfWidth) thing,
      ];
      expect(
        inWay.where((t) => t.$3 == LevelThing.crate).length,
        greaterThan(10),
      );
      for (final (_, _, thing) in inWay) {
        if (const {
          LevelThing.coin,
          LevelThing.arch,
          LevelThing.gate,
          LevelThing.ramp,
          LevelThing.lion,
          LevelThing.house,
        }.contains(thing)) {
          continue;
        }
        expect(TrackManager.levelObstacle(thing), isNotNull, reason: '$thing');
      }
      // Ordered, so that the track manager can walk through them.
      for (var i = 1; i < ShrineLevel.things.length; i++) {
        expect(
          ShrineLevel.things[i].$1,
          greaterThanOrEqualTo(ShrineLevel.things[i - 1].$1),
        );
      }
    });

    test('its obstacles use only its own art or art every stage has', () {
      for (final thing in LevelThing.values) {
        final kind = TrackManager.levelObstacle(thing);
        if (kind == null) continue;
        expect(
          ArtGroup.shrine.paths.contains(kind.art) ||
              !ArtGroup.values.any((group) => group.paths.contains(kind.art)),
          isTrue,
          reason: kind.name,
        );
      }
    });
  });

  group('volcano valley', () {
    Course volcano(int seed) => Course(seed, RaceStage.volcano);
    const layout = StageLayout.volcanoValley;

    test('has the same seven sections, ramps and lava in every race', () {
      expect(layout.length, RaceStage.volcano.raceLength);
      for (final seed in [1, 2]) {
        final course = volcano(seed);
        final order = <Biome>[];
        for (var at = 0.0; at < 2000; at += 5) {
          final biome = course.biomeAt(at);
          if (order.isEmpty || order.last != biome) order.add(biome);
        }
        expect(order, const [
          Biome.ashField,
          Biome.lavaRiver,
          Biome.basaltWoods,
          Biome.snowballGully,
          Biome.craterRim,
          Biome.lanternCanyon,
          Biome.hotSprings,
        ]);
        expect(course.ramps.length, 6);
        expect(course.ramps.map((ramp) => ramp.distance), [
          for (final at in layout.rampDistances) closeTo(at, 2),
        ]);
        // The lava lies under the flight of the ramp before it.
        expect(course.lava, hasLength(1));
        final pool = course.lava.single;
        final ramp = course.ramps.lastWhere((r) => r.distance < pool.from);
        expect(pool.from - ramp.distance, greaterThan(10));
        expect(ramp.distance + ramp.plan!.flight, greaterThan(pool.to + 10));
        expect(course.isLava(pool.from + 1), isTrue);
        expect(course.isLava(pool.to + 1), isFalse);
      }
    });

    test('the same seed gives the same course; it is smooth and climbs', () {
      final a = volcano(5), b = volcano(5);
      for (var at = 0.0; at < 2100; at += 10) {
        expect(a.centre(at), b.centre(at));
        expect(a.height(at), b.height(at));
      }
      for (var seed = 0; seed < 20; seed++) {
        final course = volcano(seed);
        var climbs = 0.0;
        for (var at = 0.0; at < 2100; at += 1) {
          expect(course.curvature(at).abs(), lessThan(GameTuning.maxCurve));
          final rise = course.height(at + 1) - course.height(at);
          expect(rise, inInclusiveRange(-0.7, GameTuning.maxSlope));
          if (rise > 0) climbs += rise;
          expect(
            (course.slope(at + 1) - course.slope(at)).abs(),
            lessThan(0.09),
          );
          expect(course.halfWidth(at), inInclusiveRange(2.3, 3.4));
        }
        // The way up to the crater rim.
        expect(climbs, greaterThan(5));
        expect(course.slope(1200), greaterThan(0));
      }
    });

    test('the snowball follows only the clock and its phase', () {
      const path = SnowballPath(1.3), same = SnowballPath(1.3);
      const other = SnowballPath(4.4);
      expect(path.side, 1);
      expect(other.side, -1);
      for (var t = 0.0; t < 60; t += 0.5) {
        expect(path.travelled(t), same.travelled(t));
        expect(path.lateral(t, 2.4), same.lateral(t, 2.4));
      }
      final start = SnowballPath.startSeconds;
      expect(path.isRolling(start - 0.1), isFalse);
      expect(path.isRolling(start + 1), isTrue);
      expect(path.travelled(start + 1), greaterThan(SnowballPath.from));
      // In the way while it rolls, then into the wall, then gone.
      for (var t = start + 2; t < SnowballPath.smashSeconds - 3; t += 0.25) {
        expect(path.lateral(t, 2.4).abs(), lessThan(2.4 - 1.2));
      }
      final end = SnowballPath.smashSeconds;
      expect(path.travelled(end), SnowballPath.smashAt);
      expect(path.lateral(end - 0.01, 2.4), greaterThan(2.4));
      expect(path.isRolling(end), isFalse);
      expect(path.isSmashed(end), isTrue);
      expect(path.travelled(end + 10), SnowballPath.smashAt);
      // The gully is where it rolls.
      final gully = volcano(1);
      expect(gully.biomeAt(SnowballPath.from), Biome.snowballGully);
      expect(gully.biomeAt(SnowballPath.smashAt), Biome.snowballGully);
    });

    test('a room keeps stage 4; an unknown stage becomes the last one', () {
      const race = RoomRace(
        startAt: 1000,
        seed: 7,
        stage: RaceStage.volcano,
        racers: [],
      );
      expect(RoomRace.fromJson(race.toJson())!.stage, RaceStage.volcano);
      final room = FriendsRoom.fromJson('ABCD', {
        'host': 'a',
        'stage': 9,
        'players': {
          'a': {'name': 'Ann', 'look': 0, 'slot': 0},
        },
      });
      expect(room!.stage, RaceStage.values.last);
      final rules = File('database.rules.json').readAsStringSync();
      expect(
        rules,
        contains('newData.val() <= ${RaceStage.values.length - 1}"'),
        reason: 'the host must be able to pick every stage',
      );
    });

    test('stage 4 is never saved', () async {
      SharedPreferences.setMockInitialValues({});
      final progression = SavedProgressionService();
      await progression.load();
      progression.selectStage(RaceStage.volcano);
      progression.recordRun(
        const RunStats(
          raceLength: 2000,
          distance: 2000,
          outcome: RunOutcome.won,
        ),
      );
      await pumpEventQueue();
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getKeys().where((key) => key.startsWith('volcano')),
        isEmpty,
      );
    });

    testWidgets('only the friends menu offers stage 4', (tester) async {
      final game = await _pumpGame(tester);
      expect(find.text('STAGE 3'), findsOneWidget);
      expect(find.text('STAGE 4'), findsNothing);
      game.selectStage(RaceStage.volcano);
      expect(game.stage.value, RaceStage.slope);
      await tester.tap(find.text('FRIENDS'));
      await tester.pump();
      expect(find.text('Volcano Valley'), findsOneWidget);
      await tester.tap(find.text('STAGE 4'));
      await tester.pump();
      expect(game.match.value!.stage, RaceStage.volcano);
      expect(game.perspective.course.stage, RaceStage.volcano);
    });

    testWidgets('the snowball knocks down whoever it rolls into', (
      tester,
    ) async {
      final game = await _pumpGame(tester);
      await _practice(tester, game, RaceStage.volcano);
      final player = game.player;
      expect(game.snowball.place, isNotNull);
      game.track.useOnly([]); // Nothing else to hit.
      while (game.raceSeconds < SnowballPath.startSeconds + 3 ||
          player.isStumbling) {
        game.update(_frame);
      }
      // Beside it: nothing happens.
      final ball = game.snowball.place!;
      player
        ..travelled = ball.travelled - 0.3
        ..lateral = ball.lateral > 0 ? -2.3 : 2.3;
      game.update(_frame);
      expect(player.isStumbling, isFalse);
      // In its way: knocked down and pushed aside.
      final now = game.snowball.place!;
      player
        ..travelled = now.travelled - 0.3
        ..lateral = now.lateral;
      game.update(_frame);
      expect(player.isStumbling, isTrue);
      for (var i = 0; i < 30; i++) {
        game.update(_frame);
      }
      final after = game.snowball.place!;
      expect(
        (player.lateral - after.lateral).abs(),
        greaterThan(GameTuning.snowballHalfWidth),
      );
    });

    testWidgets('the lava hurts a sled on the snow, not one flying over it', (
      tester,
    ) async {
      for (final fly in [true, false]) {
        final game = await _pumpGame(tester);
        await _practice(tester, game, RaceStage.volcano);
        final course = game.perspective.course;
        final pool = course.lava.single;
        final ramp = course.ramps.lastWhere((r) => r.distance < pool.from);
        final player = game.player;
        var hurt = false;
        while (player.travelled < pool.to + 5) {
          if (!fly) {
            // Past the ramp, down into the lava.
            game.track.useOnly([]);
            player.lateral = ramp.lateral + 1.6;
          } else {
            for (final thing in game.track.entities) {
              if (thing is ObstacleComponent) thing.wasHit = true;
            }
            player.steerTo(ramp.lateral);
          }
          game.update(_frame);
          if (player.travelled > pool.from && player.isStumbling) hurt = true;
        }
        expect(hurt, !fly, reason: fly ? 'flew over' : 'drove in');
      }
    });

    testWidgets('three boost pads in the lantern canyon, each boosts once', (
      tester,
    ) async {
      final game = await _pumpGame(tester);
      game.openFriends();
      game.changeMatch(stage: RaceStage.volcano);
      final pads = <BoostPadComponent>{};
      for (var at = 0.0; at < 2000; at += 3) {
        game.player.travelled = at;
        game.perspective.update(_frame, travelled: at);
        game.track.advance();
        pads.addAll(game.track.entities.whereType<BoostPadComponent>());
      }
      expect(pads, hasLength(3));
      final course = game.perspective.course;
      for (final pad in pads) {
        expect(course.biomeAt(pad.trackDistance), Biome.lanternCanyon);
        for (final ramp in course.ramps) {
          final behind = pad.trackDistance - ramp.distance;
          expect(behind < -40 || behind > ramp.plan!.flight, isTrue);
        }
      }

      final race = await _startGame(tester);
      final player = race.player;
      race.track.useOnly([]);
      for (var i = 0; i < 700 || player.isAirborne; i++) {
        race.update(_frame); // Until the launch boost has faded.
      }
      final before = player.motion.boost;
      final pad = BoostPadComponent(
        trackDistance: player.travelled + 10,
        lateral: player.lateral,
      );
      _driveThrough(race, [pad]);
      expect(pad.wasUsed, isTrue);
      expect(player.motion.boost, greaterThan(before + 4));
    });

    for (final seed in [0, 1, 2]) {
      testWidgets('every jump of stage 4 lands in the clear (seed $seed)', (
        tester,
      ) async {
        final game = await _pumpGame(tester, seed: seed);
        await _practice(tester, game, RaceStage.volcano);
        final player = game.player;
        final course = game.perspective.course;
        var landings = 0;
        var nearestBall = double.infinity;
        for (final ramp in course.ramps) {
          final plan = ramp.plan!;
          while (player.travelled < ramp.distance && !player.isAirborne ||
              player.travelled < ramp.distance - 1) {
            for (final thing in game.track.entities) {
              if (thing is ObstacleComponent &&
                  thing.trackDistance < ramp.distance) {
                thing.wasHit = true;
              }
            }
            player.steerTo(ramp.lateral);
            game.update(_frame);
            if (game.snowball.path!.isRolling(game.raceSeconds)) {
              final ball = game.snowball.place!.travelled;
              nearestBall = min(nearestBall, (ball - player.travelled).abs());
            }
          }
          while (!player.isAirborne && player.travelled < ramp.distance + 4) {
            game.update(_frame);
          }
          expect(player.isAirborne, isTrue, reason: '${ramp.distance}');
          while (player.isAirborne && game.isRunning) {
            final y = player.position.y - player.jumpHeight * player.scale.y;
            expect(y, inInclusiveRange(150, 800));
            game.update(_frame);
            expect(player.isStumbling, isFalse);
          }
          landings++;
          final landed = player.travelled - ramp.distance;
          expect(
            landed,
            inInclusiveRange(plan.flight * 0.85, plan.flight + 6),
            reason: 'ramp at ${ramp.distance}',
          );
          final at = player.travelled;
          expect(player.lateral.abs(), lessThan(course.halfWidth(at)));
          expect(course.isLava(at), isFalse);
          for (final thing in game.track.entities) {
            if (thing is! ObstacleComponent) continue;
            final ahead = thing.trackDistance - at;
            expect(ahead > 12 || ahead < -10, isTrue);
          }
        }
        expect(landings, 6);
        debugPrint(
          'volcano $seed: nearest to the snowball ${nearestBall.round()} m',
        );
        // A good run meets the snowball in the gully.
        expect(nearestBall, lessThan(5));
      });
    }
  });

  group('momentum', () {
    double speedAfter(double seconds, {double slope = 0, bool onIce = false}) {
      final motion = SledMotion()..boost = 10;
      for (var t = 0.0; t < seconds; t += _frame) {
        motion.glide(_frame, slope: slope, onIce: onIce, fadeSeconds: 3);
      }
      return motion.speed(50);
    }

    test('ice is faster than snow, downhill gains and uphill slows', () {
      final flat = speedAfter(2);
      expect(speedAfter(2, onIce: true), greaterThan(flat + 5));
      expect(speedAfter(2, slope: -0.15), greaterThan(flat + 10));
      expect(speedAfter(2, slope: 0.15), lessThan(flat - 10));
    });

    test('speed returns to normal but never drops to a crawl', () {
      expect(speedAfter(30), closeTo(50, 0.1));
      expect(
        speedAfter(30, slope: GameTuning.maxSlope),
        greaterThanOrEqualTo(50 - GameTuning.maxSlowdownKmh),
      );
    });

    test('a ramp jump goes up, comes down and lands once', () {
      final motion = SledMotion()..takeOff(GameTuning.rampTakeOff);
      expect(motion.airborne, isTrue);
      var highest = 0.0, seconds = 0.0;
      double? impact;
      while (impact == null) {
        impact = motion.fly(_frame, groundRate: 0);
        highest = max(highest, motion.height);
        seconds += _frame;
        expect(seconds, lessThan(3));
      }
      expect(highest, closeTo(820 * 820 / 2 / GameTuning.gravity, 3));
      expect(seconds, closeTo(2 * 820 / GameTuning.gravity, 0.03));
      expect(impact, greaterThan(GameTuning.hardLanding));
      expect(motion.airborne, isFalse);
      expect(motion.height, 0);
      expect(motion.fly(_frame, groundRate: 0), isNull);
    });

    test('a hop clears obstacles in every dip and on every hill', () {
      for (var start = 0.0; start < 60; start += 3) {
        final motion = SledMotion();
        double rate(double t) =>
            -8 * pi / 60 * sin(2 * pi * (start + 35 * t) / 60) * 35 * 80;
        motion
          ..fly(_frame, groundRate: rate(0))
          ..takeOff(GameTuning.hopTakeOff, sameEverywhere: true);
        var highest = 0.0;
        for (var t = 0.0; t < 0.4; t += _frame) {
          motion.fly(_frame, groundRate: rate(t));
          highest = max(highest, motion.height);
        }
        expect(highest, greaterThan(GameTuning.groundClearance * 1.5));
      }
    });

    test('only a fast sled takes off over a crest', () {
      bool flies(double metresPerSecond) {
        final motion = SledMotion();
        for (var at = 0.0; at < 60; at += metresPerSecond * _frame) {
          // A round hill, 5 m high and 60 m long.
          final slope = 5 * pi / 60 * sin(2 * pi * at / 60);
          motion.fly(
            _frame,
            groundRate: slope * metresPerSecond * GameTuning.designPerMetreUp,
          );
          if (motion.airborne) return true;
        }
        return false;
      }

      expect(flies(15), isFalse);
      expect(flies(45), isTrue);
    });
  });

  test('GROW levels unlock the stages and grow steadily', () {
    expect(EvolutionStage.forGrowLevel(1).name, 'Baby');
    expect(EvolutionStage.forGrowLevel(20).name, 'Adult');
    for (var level = 1; level < 13; level++) {
      expect(
        EvolutionStage.scaleForGrowLevel(level + 1),
        greaterThan(EvolutionStage.scaleForGrowLevel(level)),
      );
    }
  });

  test('income goes x1.0, x1.2, x1.4 and multiplies the reward', () {
    expect(PlayerProfile.incomeFor(1), 1.0);
    expect(PlayerProfile.incomeFor(2), 1.2);
    expect(PlayerProfile.incomeFor(3), 1.4);
    const stats = RunStats(
      raceLength: 1200,
      distance: 600,
      coins: 4,
      crystals: 10,
      outcome: RunOutcome.lost,
    );
    expect(RunReward.forRun(stats, multiplier: 1).total, 100);
    expect(RunReward.forRun(stats, multiplier: 1.4).total, 140);
  });

  test('upgrades cost coins, need enough of them and stop at the cap', () {
    final service = InMemoryProgressionService(const PlayerProfile(coins: 50));
    service.buyUpgrade(UpgradeKind.sled);
    expect(service.profile.value.sledLevel, 2);
    expect(service.profile.value.coins, 10);
    service.buyUpgrade(UpgradeKind.grow);
    expect(service.profile.value.growLevel, 1);
    expect(
      const PlayerProfile(
        coins: 1000000,
        growLevel: 20,
      ).canBuy(UpgradeKind.grow),
      isFalse,
    );
  });

  test('progress is saved and loaded again', () async {
    SharedPreferences.setMockInitialValues({});
    final first = SavedProgressionService();
    await first.load();
    first.recordRun(
      const RunStats(raceLength: 1200, distance: 1200, outcome: RunOutcome.won),
    );
    first.buyUpgrade(UpgradeKind.income);
    await pumpEventQueue();

    final second = SavedProgressionService();
    await second.load();
    expect(second.profile.value.coins, 220 - 40);
    expect(second.profile.value.wins, 1);
    expect(second.profile.value.incomeLevel, 2);
    expect(second.profile.value.bestDistance, 1200);
  });

  test('a win in stage 2 opens stage 3, also after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final first = SavedProgressionService();
    await first.load();
    expect(first.isUnlocked(RaceStage.slope), isTrue);
    expect(first.isUnlocked(RaceStage.street), isFalse);
    expect(first.isUnlocked(RaceStage.city), isFalse);
    const won = RunStats(
      raceLength: 1200,
      distance: 1200,
      outcome: RunOutcome.won,
    );
    first.recordRun(won); // Opens stage 2, not stage 3.
    expect(first.isUnlocked(RaceStage.street), isTrue);
    expect(first.isUnlocked(RaceStage.city), isFalse);
    first.selectStage(RaceStage.street);
    first.recordRun(const RunStats(raceLength: 1200, outcome: RunOutcome.lost));
    expect(first.isUnlocked(RaceStage.city), isFalse);
    first.recordRun(won);
    expect(first.isUnlocked(RaceStage.city), isTrue);
    first.selectStage(RaceStage.city);
    first.recordRun(won);
    await pumpEventQueue();

    final second = SavedProgressionService();
    await second.load();
    expect(second.isUnlocked(RaceStage.city), isTrue);
    second.selectStage(RaceStage.city);
    expect(second.profile.value.wins, 1);
    expect(second.profile.value.coins, 220);
  });

  testWidgets('a win leads on to the next stage; a loss stays', (tester) async {
    final game = await _pumpGame(tester);
    await _launch(tester);
    game.bot.travelled = game.raceLength; // The rival arrives first.
    game.update(_frame);
    await tester.pump();
    expect(find.text('Next stage'), findsNothing);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(game.stage.value, RaceStage.slope);

    await _launch(tester);
    game.player.travelled = game.raceLength;
    game.update(_frame);
    await tester.pump();
    expect(find.text('Next: STAGE 2, Snowy street!'), findsOneWidget);
    await tester.tap(find.text('Next stage'));
    await tester.pump();
    expect(game.phase, GamePhase.home);
    expect(game.stage.value, RaceStage.street);
    expect(game.perspective.course.stage, RaceStage.street);
    expect(game.progression.profile.value.wins, 0); // Its own progress.

    // Stage 3 is the last: a win there goes home.
    _openStage(game, RaceStage.city);
    await _launch(tester);
    game.player.travelled = game.raceLength;
    game.update(_frame);
    await tester.pump();
    expect(find.text('Next stage'), findsNothing);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('the app opens on the first stage not yet won', (tester) async {
    SharedPreferences.setMockInitialValues({'wins': 2, 'street.wins': 1});
    final saved = SavedProgressionService();
    await saved.load();
    expect(saved.stageToPlay, RaceStage.city);
    SharedPreferences.setMockInitialValues({'wins': 2});
    await saved.load();
    expect(saved.stageToPlay, RaceStage.street);
    SharedPreferences.setMockInitialValues({});
    await saved.load();
    expect(saved.stageToPlay, RaceStage.slope);
    // Stage 2 stays open for those who won it before it was locked.
    SharedPreferences.setMockInitialValues({'street.wins': 1});
    await saved.load();
    expect(saved.isUnlocked(RaceStage.street), isTrue);
    expect(saved.stageToPlay, RaceStage.slope);
  });

  testWidgets('the rival waits ahead in its own slingshot, then is fair', (
    tester,
  ) async {
    final game = await _pumpGame(tester);
    final bot = game.bot;
    expect(bot.travelled, GameTuning.botStartAhead);
    expect(bot.lateral, GameTuning.botStartLateral);
    expect(game.startLateralOf(bot), GameTuning.botStartLateral);
    expect(game.startDepthOf(bot), GameTuning.botStartAhead);
    expect(game.startDepthOf(game.player), 0);
    await _launch(tester);
    game.track.useOnly([]);
    for (var i = 0; i < 10; i++) {
      game.update(_frame);
    }
    expect(bot.travelled, GameTuning.botStartAhead); // Still waiting.
    for (var i = 0; i < 230; i++) {
      game.update(_frame);
    }
    // Four seconds after GO: where it would be after starting on the line.
    final fair = bot.speedKmh * GameTuning.worldSpeedPerKmh * 240 * _frame;
    expect(bot.travelled, closeTo(fair, 0.5));
  });

  testWidgets('stage 3 is locked in the menu until stage 2 is won', (
    tester,
  ) async {
    final game = await _pumpGame(tester);
    expect(find.text('Win STAGE 2'), findsOneWidget);
    await tester.tap(find.text('STAGE 3'));
    await tester.pump();
    expect(game.stage.value, RaceStage.slope);
    expect(game.phase, GamePhase.home);
    game.selectStage(RaceStage.city); // Not from code either.
    expect(game.stage.value, RaceStage.slope);

    _openStage(game, RaceStage.street);
    game.progression.recordRun(
      const RunStats(raceLength: 1200, outcome: RunOutcome.won),
    );
    await tester.pump();
    expect(find.text('Win STAGE 2'), findsNothing);
    await tester.tap(find.text('STAGE 3'));
    await tester.pump();
    expect(game.perspective.course.stage, RaceStage.city);
    expect(find.text('Rival 72 km/h'), findsOneWidget);
    expect(game.stats.value.outcome, RunOutcome.inProgress);
  });

  for (final level in [1, 10, 20]) {
    testWidgets('every jump of stage 3 lands in the clear (level $level)', (
      tester,
    ) async {
      for (var seed = 0; seed < 3; seed++) {
        final game = await _pumpGame(tester, seed: seed);
        _openStage(game, RaceStage.city, level: level);
        await _launch(tester);
        final player = game.player;
        final course = game.perspective.course;
        var landings = 0;
        for (final ramp in course.ramps) {
          final plan = ramp.plan!;
          // Straight to the ramp, with nothing in the way.
          while (player.travelled < ramp.distance && !player.isAirborne ||
              player.travelled < ramp.distance - 1) {
            for (final thing in game.track.entities) {
              if (thing is ObstacleComponent &&
                  thing.trackDistance < ramp.distance) {
                thing.wasHit = true;
              }
            }
            player.steerTo(ramp.lateral);
            game.update(_frame);
            if (!game.isRunning) break;
          }
          if (!game.isRunning) break; // The rival was faster.
          while (!player.isAirborne && player.travelled < ramp.distance + 4) {
            game.update(_frame);
          }
          expect(player.isAirborne, isTrue, reason: '${ramp.distance}');
          var highest = 0.0;
          while (player.isAirborne && game.isRunning) {
            highest = max(highest, player.jumpHeight);
            // The player and the landing place stay on the screen.
            final y = player.position.y - player.jumpHeight * player.scale.y;
            expect(y, inInclusiveRange(200, 800));
            game.update(_frame);
            expect(player.isStumbling, isFalse);
          }
          if (!game.isRunning) break;
          landings++;
          final landed = player.travelled - ramp.distance;
          expect(
            landed,
            inInclusiveRange(plan.flight * 0.85, plan.flight + 6),
            reason: 'ramp at ${ramp.distance}',
          );
          if (plan.flight > 200) expect(highest, greaterThan(2000));
          final at = player.travelled;
          expect(player.lateral.abs(), lessThan(course.halfWidth(at)));
          for (final thing in game.track.entities) {
            if (thing is! ObstacleComponent) continue;
            final ahead = thing.trackDistance - at;
            expect(ahead > 12 || ahead < -10, isTrue);
          }
        }
        expect(landings, greaterThanOrEqualTo(6));
      }
    });
  }

  test('each stage saves its own progress; old progress is stage 1', () async {
    SharedPreferences.setMockInitialValues({'coins': 500, 'growLevel': 8});
    final first = SavedProgressionService();
    await first.load();
    expect(first.profile.value.growLevel, 8);
    first.selectStage(RaceStage.street);
    expect(first.profile.value.growLevel, 1);
    expect(first.profile.value.coins, 0);
    first.recordRun(
      const RunStats(raceLength: 1200, distance: 1200, outcome: RunOutcome.won),
    );
    first.buyUpgrade(UpgradeKind.sled);
    await pumpEventQueue();

    final second = SavedProgressionService();
    await second.load();
    expect(second.profile.value.coins, 500);
    expect(second.profile.value.wins, 0);
    expect(second.profile.value.sledLevel, 1);
    expect(second.profile.value.growLevel, 8);
    second.selectStage(RaceStage.street);
    expect(second.profile.value.coins, 220 - 40);
    expect(second.profile.value.wins, 1);
    expect(second.profile.value.sledLevel, 2);
    expect(second.profile.value.growLevel, 1);
  });

  testWidgets('switching stage shows the character and rival of that stage', (
    tester,
  ) async {
    final game = await _pumpGame(
      tester,
      profile: const PlayerProfile(coins: 60, growLevel: 13, wins: 4),
    );
    // Stage 1 is won, so the app opens on stage 2.
    expect(game.stage.value, RaceStage.street);
    expect(find.text('Baby'), findsOneWidget);
    expect(find.text('Rival 64 km/h'), findsOneWidget);
    expect(game.bot.speedKmh, 64);
    await tester.tap(find.text('SLED')); // No coins in this stage yet.
    await tester.pump();
    expect(game.progression.profile.value.sledLevel, 1);
    await tester.tap(find.text('STAGE 1'));
    await tester.pump();
    expect(find.text('Adult'), findsOneWidget);
    expect(game.progression.profile.value.coins, 60);
    expect(game.bot.speedKmh, 78);
  });

  testWidgets('splash covers the menu for two seconds, then disappears', (
    tester,
  ) async {
    final game = await _pumpGame(tester, skipSplash: false);
    final splash = find.bySemanticsLabel('Loading');
    await tester.pump(const Duration(milliseconds: 1900));
    expect(splash, findsOneWidget);
    await tester.tapAt(const Offset(206, 720));
    expect(game.phase, GamePhase.home);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(SplashGate.fadeTime * 1.1);
    await tester.pump();
    expect(splash, findsNothing);
    expect(find.text('TAP TO PLAY'), findsOneWidget);
  });

  testWidgets('cards buy upgrades and never start the race', (tester) async {
    final game = await _pumpGame(
      tester,
      profile: const PlayerProfile(coins: 60, growLevel: 1),
    );
    await tester.tap(find.text('SLED'));
    await tester.pump();
    expect(game.progression.profile.value.sledLevel, 2);
    final growCard = find.widgetWithText(UpgradeCard, 'GROW');
    await tester.tap(growCard); // Not affordable any more.
    await tester.pump();
    expect(game.progression.profile.value.growLevel, 1);
    expect(game.phase, GamePhase.home);
  });

  testWidgets('stage 1 is the default; the menu switches stages', (
    tester,
  ) async {
    final game = await _pumpGame(tester);
    expect(game.stage.value, RaceStage.slope);
    expect(game.perspective.course.stage, RaceStage.slope);
    await tester.tap(find.text('STAGE 2')); // Locked until stage 1 is won.
    await tester.pump();
    expect(game.stage.value, RaceStage.slope);
    game.progression.recordRun(
      const RunStats(raceLength: 1, outcome: RunOutcome.won),
    );
    await tester.pump();

    await tester.tap(find.text('STAGE 2'));
    await tester.pump();
    expect(game.phase, GamePhase.home);
    expect(game.perspective.course.stage, RaceStage.street);

    await _launch(tester);
    expect(game.isRunning, isTrue);
    expect(game.perspective.course.stage, RaceStage.street);
    game.selectStage(RaceStage.slope); // Too late for this race.
    expect(game.stage.value, RaceStage.street);

    // The choice stays for the next race, and can be changed back.
    _playRace(game, Random(1));
    await tester.pump();
    game.goHome();
    await tester.pump();
    expect(game.perspective.course.stage, RaceStage.street);
    await tester.tap(find.text('STAGE 1'));
    await tester.pump();
    expect(game.perspective.course.stage, RaceStage.slope);
  });

  testWidgets('each stage has its own obstacles; pickups are never in a car', (
    tester,
  ) async {
    for (final stage in RaceStage.solo) {
      final seen = <ObstacleKind>{};
      for (var seed = 0; seed < 4; seed++) {
        final game = await _pumpGame(tester, seed: seed);
        _openStage(game, stage);
        await _launch(tester);
        while (game.isRunning) {
          final things = game.track.entities.toList();
          final obstacles = things.whereType<ObstacleComponent>();
          seen.addAll(obstacles.map((e) => e.kind));
          for (final big in obstacles.where((e) => e.kind.isBig)) {
            for (final pickup in things.whereType<CollectibleComponent>()) {
              expect(
                (pickup.trackDistance - big.trackDistance).abs() > big.reach ||
                    (pickup.lateral - big.lateral).abs() > big.halfWidth,
                isTrue,
              );
            }
          }
          game.update(_frame);
        }
      }
      const street = {
        ObstacleKind.car,
        ObstacleKind.truck,
        ObstacleKind.cottage,
        ...ObstacleKind.smallOnStreet,
      };
      expect(seen, switch (stage) {
        RaceStage.slope => ObstacleKind.onSlope.toSet(),
        RaceStage.street => street,
        RaceStage.city => {
          for (final section in StageLayout.snowCity.sections)
            ...section.obstacles,
        },
        RaceStage.volcano ||
        RaceStage.junction ||
        RaceStage.shrine => fail('friends only'),
      });
    }
  });

  testWidgets('cars stop a hop, cost speed and push the sled aside', (
    tester,
  ) async {
    final game = await _startGame(tester);
    final car = ObstacleComponent(
      kind: ObstacleKind.car,
      trackDistance: 30,
      lateral: 0,
    );
    var hopped = false;
    _driveThrough(
      game,
      [car],
      onFrame: () {
        if (hopped || car.trackDistance - game.player.travelled > 10) return;
        hopped = true;
        game.player.hop();
      },
    );
    expect(car.wasHit, isTrue);
    expect(game.player.isStumbling, isTrue);
    for (var i = 0; i < 40; i++) {
      game.update(_frame);
    }
    expect(game.player.lateral.abs(), greaterThan(car.halfWidth));

    // A house at the kerb pushes back onto the street.
    final edge = game.perspective.course.halfWidth(60);
    game.player.steerTo(edge);
    final house = ObstacleComponent(
      kind: ObstacleKind.cottage,
      trackDistance: game.player.travelled + 40,
      lateral: edge - GameTuning.houseInStreet,
    );
    _driveThrough(game, [house]);
    expect(house.wasHit, isTrue);
    for (var i = 0; i < 40; i++) {
      game.update(_frame);
    }
    expect(game.player.lateral, lessThan(house.lateral - house.halfWidth));
  });

  testWidgets('launch power follows the pull; a tiny pull does not launch', (
    tester,
  ) async {
    final game = await _pumpGame(tester);
    await _launch(tester, pull: const Offset(0, 12));
    expect(game.phase, GamePhase.aiming);
    expect(game.player.pull.length, 0);

    final gesture = await tester.startGesture(const Offset(206, 720));
    await gesture.moveBy(const Offset(0, 30));
    await gesture.moveBy(const Offset(-40, 120));
    await tester.pump();
    expect(game.launchPower.value, 1);
    expect(game.player.travelled, 0);
    await gesture.up();
    await tester.pump();
    expect(game.isRunning, isTrue);
    expect(game.player.speedKmh, greaterThan(game.bot.speedKmh));
    for (var i = 0; i < 30; i++) {
      game.update(_frame);
    }
    // Pulled to the left, so it flies to the right.
    expect(game.player.lateral, greaterThan(0.1));
  });

  testWidgets('pause freezes the race, giving up still pays', (tester) async {
    final game = await _startGame(tester);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    final frozen = game.player.travelled;
    expect(frozen, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 60));
    expect(game.player.travelled, frozen);

    await tester.tap(find.text('Resume'));
    await tester.pump();
    for (var i = 0; i < 120; i++) {
      game.update(_frame);
    }
    expect(game.player.travelled, greaterThan(frozen));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    await tester.tap(find.text('Give up and collect coins'));
    await tester.pump();
    expect(find.text('Rival wins!'), findsOneWidget);
    expect(game.progression.profile.value.coins, greaterThan(0));
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(game.phase, GamePhase.home);
  });

  testWidgets('holding the stick to one side stops at the edge', (
    tester,
  ) async {
    final game = await _startGame(tester);
    game.track.useOnly(const []);
    final player = game.player;
    final finger = await tester.startGesture(const Offset(300, 600));
    await finger.moveBy(const Offset(-150, 0));
    for (var i = 0; i < 300; i++) {
      game.update(_frame);
      final edge = game.perspective.course.halfWidth(player.travelled);
      expect(player.lateral, greaterThanOrEqualTo(-edge - GameTuning.bankRide));
    }
    final edge = game.perspective.course.halfWidth(player.travelled);
    expect(player.lateral, lessThan(-edge + 0.4));
    await finger.up();
    for (var i = 0; i < 180; i++) {
      game.update(_frame);
    }
    // The wall turns it back onto the slope.
    expect(player.lateral, greaterThan(-edge));
  });

  testWidgets('holding on into a wall of stage 3 costs speed, once', (
    tester,
  ) async {
    final game = await _pumpGame(tester);
    _openStage(game, RaceStage.city);
    await tester.pump();
    await _launch(tester);
    game.track.useOnly(const []);
    final player = game.player;
    final layout = game.perspective.course.layout!;
    while (!layout.sectionAt(player.travelled).isWalled) {
      game.update(_frame);
    }
    var hits = 0;
    var before = player.motion.boost;
    // Slides far right, into the wall, and keeps the finger there.
    final hold = await tester.startGesture(const Offset(100, 600));
    for (var i = 0; i < 180; i++) {
      if (i < 10) await hold.moveBy(const Offset(30, 0));
      game.update(_frame);
      if (player.motion.boost < before - GameTuning.wallHitLossKmh / 2) hits++;
      before = player.motion.boost;
    }
    await hold.up();
    expect(hits, 1);
    expect(game.isRunning, isTrue);
  });

  testWidgets('the stick turns the sled, which goes the way it points', (
    tester,
  ) async {
    final game = await _startGame(tester);
    game.track.useOnly(const []);
    final player = game.player;
    void play(double seconds) {
      for (var t = 0.0; t < seconds; t += _frame) {
        game.update(_frame);
      }
    }

    play(0.5); // Out of the slingshot.
    // A finger held still does nothing.
    final finger = await tester.startGesture(const Offset(200, 600));
    play(0.3);
    expect(player.heading.abs(), lessThan(0.02));
    final start = player.lateral;

    // Held to the right: it turns right, more and more.
    await finger.moveBy(Offset(game.stickRange * 2, 0));
    play(0.15);
    expect(player.turnRate, greaterThan(1));
    expect(player.steering, greaterThan(0.1), reason: 'leans into it');
    play(0.35);
    expect(player.heading, greaterThan(0.3));
    expect(player.lateral, greaterThan(start + 0.3));

    // Let go: it keeps its line a moment, then turns back down the slope.
    await finger.up();
    play(0.1);
    expect(player.sideways, greaterThan(1));
    play(2.5);
    expect(player.heading.abs(), lessThan(0.05));
    final settled = player.lateral;
    play(0.5);
    expect(player.lateral, closeTo(settled, 0.15));
  });

  testWidgets('faster sleds cross faster; in the air it turns little', (
    tester,
  ) async {
    final game = await _startGame(tester);
    game.track.useOnly(const []);
    final player = game.player;

    // The same angle at two speeds.
    double crossing(double boost) {
      player
        ..lateral = 0
        ..heading = 0.3
        ..motion.boost = boost;
      final from = player.lateral;
      for (var i = 0; i < 20; i++) {
        player.heading = 0.3;
        player.advance(_frame);
      }
      return player.lateral - from;
    }

    final slow = crossing(-10);
    final fast = crossing(40);
    expect(fast, greaterThan(slow * 1.3));

    // Full stick for a fifth of a second, on the snow and in the air.
    double turned() {
      player.heading = 0;
      for (var i = 0; i < 12; i++) {
        player.stick = 1;
        player.advance(_frame);
      }
      return player.heading;
    }

    for (var i = 0; i < 30; i++) {
      player.advance(_frame); // Rest after landing.
    }
    final onSnow = turned();
    for (var i = 0; i < 30; i++) {
      player
        ..stick = 0
        ..advance(_frame); // The turning stops.
    }
    player
      ..heading = 0
      ..hop();
    final inAir = turned();
    expect(player.isAirborne, isTrue);
    expect(inAir, lessThan(onSnow * 0.25));
  });

  test('the stick goes as far as the finger, up to its range', () {
    final input = SteeringInput()
      ..press(1, 100, 500)
      ..move(1, 25)
      ..press(2, 300, 500) // A second finger does not take over.
      ..move(2, -80);
    expect(input.value(50), 0.5);
    input.move(1, 100);
    expect(input.value(50), 1);
    input.release(2);
    expect(input.isActive, isTrue);
    input.release(1);
    expect(input.value(50), 0);
    expect(input.isActive, isFalse);
    input
      ..press(3, 0, 0)
      ..move(3, -20);
    expect(input.value(40), -0.5);
  });

  test('smooth damping reaches its target without overshooting', () {
    var value = 0.0;
    var velocity = 0.0;
    var highest = 0.0;
    for (var i = 0; i < 60; i++) {
      final next = smoothDamp(value, 1, velocity, 0.08, _frame);
      value = next.value;
      velocity = next.velocity;
      highest = max(highest, value);
    }
    expect(value, closeTo(1, 0.001));
    expect(highest, lessThanOrEqualTo(1));
  });

  testWidgets('a swipe up jumps; taps, slides and slow moves do not', (
    tester,
  ) async {
    final game = await _startGame(tester);
    game.track.useOnly(const []);
    void wait(double seconds) {
      for (var t = 0.0; t < seconds; t += _frame) {
        game.update(_frame);
      }
    }

    const spot = Offset(206, 600);
    wait(0.5);
    for (var i = 0; i < 2; i++) {
      await tester.tapAt(spot);
      wait(0.1);
    }
    await tester.dragFrom(spot, const Offset(80, -30)); // Mostly sideways.
    wait(0.1);
    final slow = await tester.startGesture(spot);
    wait(0.5);
    await slow.moveBy(const Offset(0, -120)); // Too slow for a swipe.
    await slow.up();
    wait(0.1);
    await tester.dragFrom(spot, const Offset(0, 120)); // Down on the snow.
    wait(0.1);
    expect(game.player.isAirborne, isFalse);

    await tester.dragFrom(spot, const Offset(10, -120));
    expect(game.player.isAirborne, isTrue);
    wait(GameTuning.hopSeconds / 2);
    expect(game.player.jumpHeight, greaterThan(GameTuning.groundClearance));
    // The slope may fall away below the jump, so it can last a bit longer.
    for (var t = 0.0; t < 2 && game.player.isAirborne; t += _frame) {
      game.update(_frame);
    }
    expect(game.player.isAirborne, isFalse);
  });

  testWidgets('a swipe down in the air lands at once', (tester) async {
    final game = await _startGame(tester);
    game.track.useOnly(const []);
    const spot = Offset(206, 600);
    for (var t = 0.0; t < 0.5; t += _frame) {
      game.update(_frame);
    }
    await tester.dragFrom(spot, const Offset(0, -120));
    for (var t = 0.0; t < GameTuning.hopSeconds / 2; t += _frame) {
      game.update(_frame);
    }
    expect(game.player.jumpHeight, greaterThan(GameTuning.groundClearance));
    await tester.dragFrom(spot, const Offset(0, 120));
    var seconds = 0.0;
    while (game.player.isAirborne) {
      game.update(_frame);
      seconds += _frame;
    }
    expect(seconds, lessThan(GameTuning.hopSeconds / 4));
  });

  testWidgets('the Baby changes pose with what happens', (tester) async {
    final game = await _startGame(tester);
    game.track.useOnly(const []);
    final player = game.player;
    final seen = <Pose?>{};
    Future<void> play(int frames, [void Function()? each]) async {
      for (var i = 0; i < frames; i++) {
        each?.call();
        await tester.pump(const Duration(microseconds: 16667));
        seen.add(player.pose);
      }
    }

    await play(5);
    expect(seen, contains(Pose.boost));
    final finger = await tester.startGesture(const Offset(206, 600));
    await finger.moveBy(const Offset(-100, 0));
    await play(10);
    expect(seen, contains(Pose.leanLeft));
    await finger.moveBy(const Offset(200, 0));
    await play(16);
    expect(seen, contains(Pose.leanRight));
    await finger.up();
    await play(40);
    player.hop();
    await play(70);
    expect(seen, containsAll([Pose.stand, Pose.air, Pose.land]));
  });

  testWidgets('a jump carries the player over an obstacle', (tester) async {
    final game = await _startGame(tester);
    final rock = ObstacleComponent(
      kind: ObstacleKind.rock,
      trackDistance: 25,
      lateral: 0,
    );
    _driveThrough(
      game,
      [rock],
      onFrame: () {
        if (rock.trackDistance - game.player.travelled < 6) game.player.hop();
      },
    );
    expect(rock.wasHit, isFalse);
  });

  testWidgets('the player stays in view through a whole wild race', (
    tester,
  ) async {
    final game = await _startGame(tester);
    final random = Random(2);
    var frame = 0;
    while (game.isRunning) {
      if (frame++ % 40 == 0) {
        game.player.steerTo(random.nextDouble() * 4 - 2);
      }
      game.update(_frame);
      final player = game.player;
      expect(player.position.x, inInclusiveRange(60, 412 - 60));
      if (player.travelled > 60) {
        expect(player.position.y / 915, inInclusiveRange(0.35, 0.67));
      }
      // Never through the bank.
      expect(
        player.lateral.abs(),
        lessThanOrEqualTo(
          game.perspective.course.halfWidth(player.travelled) +
              GameTuning.bankRide +
              0.05,
        ),
      );
    }
  });

  testWidgets('the camera pulls back after the launch', (tester) async {
    final game = await _startGame(tester);
    final close = game.player.scale.x;
    for (var i = 0; i < 90; i++) {
      game.update(_frame);
    }
    expect(game.player.scale.x, lessThan(close * 0.65));
    // The sled is small: 8 to 15% of the screen width, smaller at speed.
    final sledWidth = 116 * game.player.scale.x;
    expect(sledWidth / 412, inInclusiveRange(0.08, 0.15));
  });

  testWidgets('ramps pay air time, own hops do not', (tester) async {
    final game = await _startGame(tester);
    game.track.useOnly([]);
    game.player.hop();
    for (var i = 0; i < 45; i++) {
      game.update(_frame);
      if (game.player.travelled > 25) break;
    }
    expect(game.player.totalAirTime, 0);
    _driveThrough(game, [RampComponent(trackDistance: 34, lateral: 0)]);
    while (game.player.isAirborne) {
      game.update(_frame);
    }
    expect(game.player.totalAirTime, greaterThan(1));
    for (var i = 0; i < 10; i++) {
      game.update(_frame);
    }
    expect(game.stats.value.airCoins, greaterThanOrEqualTo(10));
  });

  testWidgets('crystals boost and coins count, each exactly once', (
    tester,
  ) async {
    final game = await _startGame(tester);
    _driveThrough(game, [
      CollectibleComponent(
        kind: CollectibleKind.crystal,
        trackDistance: 10,
        lateral: 0,
      ),
      CollectibleComponent(
        kind: CollectibleKind.coin,
        trackDistance: 20,
        lateral: 0,
      ),
    ]);
    expect(game.player.crystals, 1);
    expect(game.player.coins, 1);
  });

  testWidgets('obstacles only slow a player in the same lane', (tester) async {
    final game = await _startGame(tester);
    var stumbled = false;
    void watch() => stumbled |= game.player.isStumbling;

    _driveThrough(game, [
      ObstacleComponent(
        kind: ObstacleKind.rock,
        trackDistance: 10,
        lateral: GameTuning.lanes.first,
      ),
    ], onFrame: watch);
    expect(stumbled, isFalse);

    _driveThrough(game, [
      ObstacleComponent(kind: ObstacleKind.rock, trackDistance: 30, lateral: 0),
    ], onFrame: watch);
    expect(stumbled, isTrue);
  });

  for (final (stage, kind, gap) in [
    for (final stage in EvolutionStage.all) ...[
      (stage, ObstacleKind.log, GameTuning.rampToObstacleGap),
      (stage, ObstacleKind.car, GameTuning.rampToCarGap),
    ],
  ]) {
    testWidgets('a ramp carries the ${stage.name} over a ${kind.name}', (
      tester,
    ) async {
      final level = stage.growLevelRequired;
      final game = await _startGame(
        tester,
        profile: PlayerProfile(growLevel: level, sledLevel: level),
      );
      var stumbled = false;
      var jumped = false;
      _driveThrough(
        game,
        [
          RampComponent(trackDistance: 30, lateral: 0),
          ObstacleComponent(kind: kind, trackDistance: 30 + gap, lateral: 0),
        ],
        onFrame: () {
          stumbled |= game.player.isStumbling;
          jumped |= game.player.isAirborne;
        },
      );
      expect(jumped, isTrue);
      expect(stumbled, isFalse);
    });
  }

  testWidgets('a snowman breaks and costs less speed than a rock', (
    tester,
  ) async {
    Future<double> slowestAfter(ObstacleKind kind) async {
      final game = await _startGame(tester);
      final obstacle = ObstacleComponent(
        kind: kind,
        trackDistance: 12,
        lateral: 0,
      );
      var slowest = double.infinity;
      _driveThrough(game, [
        obstacle,
      ], onFrame: () => slowest = min(slowest, game.player.speedKmh));
      expect(obstacle.wasHit, isTrue);
      return slowest;
    }

    final rock = await slowestAfter(ObstacleKind.rock);
    final snowman = await slowestAfter(ObstacleKind.snowman);
    final drift = await slowestAfter(ObstacleKind.snowdrift);
    expect(snowman, greaterThan(rock));
    expect(drift, greaterThan(snowman));
  });

  testWidgets('the player stays on screen at both edges of the wide slope', (
    tester,
  ) async {
    final game = await _startGame(
      tester,
      profile: const PlayerProfile(growLevel: 20),
    );
    for (final edge in [-1.0, 1.0]) {
      game.player.steerTo(edge);
      for (var i = 0; i < 60; i++) {
        game.update(_frame);
      }
      expect(game.player.position.x, inInclusiveRange(60, 412 - 60));
    }
  });

  testWidgets('closer objects are bigger and drawn in front', (tester) async {
    final game = await _startGame(tester);
    for (var i = 0; i < 120; i++) {
      game.update(_frame);
    }
    final sorted = game.track.entities.toList()
      ..sort((a, b) => a.depth.compareTo(b.depth));
    expect(sorted.length, greaterThan(4));
    expect(sorted.first.priority, greaterThan(sorted.last.priority));
    expect(sorted.first.scale.x, greaterThan(sorted.last.scale.x));
  });

  for (final (place, seed) in [
    for (final place in RaceStage.solo)
      for (var seed = 0; seed < 4; seed++) (place, seed),
  ]) {
    testWidgets('early runs are lost, upgrades lead to a win '
        '(${place.name}, seed $seed)', (tester) async {
      final game = await _pumpGame(tester, seed: seed);
      _openStage(game, place);
      final progression = game.progression;
      final random = Random(seed);
      final log = <String>[];
      var runs = 0;
      while (progression.profile.value.wins < 6 && runs < 40) {
        runs++;
        await _launch(tester);
        _playRace(game, random);
        await tester.pump();
        final stats = game.stats.value;
        log.add(
          '${stats.outcome.name[0]}${stats.leadOverBot.round()}'
          '/${game.lastReward!.total}',
        );
        if (runs <= 2) expect(stats.outcome, RunOutcome.lost, reason: '$log');
        game.goHome(); // Stays in this stage, also after a win.
        await tester.pump();
        // Always buys the cheapest affordable upgrade.
        while (true) {
          final profile = progression.profile.value;
          final options = UpgradeKind.values.where(profile.canBuy).toList()
            ..sort((a, b) => profile.costOf(a).compareTo(profile.costOf(b)));
          if (options.isEmpty) break;
          progression.buyUpgrade(options.first);
        }
        await tester.pump();
      }
      final end = progression.profile.value;
      debugPrint(
        '${place.name} $seed: $log sled ${end.sledLevel} grow ${end.growLevel} '
        'income ${end.incomeLevel}',
      );
      expect(end.wins, 6);
    });
  }

  testWidgets('a fully upgraded player beats the fastest rival of stage 3', (
    tester,
  ) async {
    for (var seed = 0; seed < 3; seed++) {
      final game = await _pumpGame(tester, seed: seed);
      _openStage(game, RaceStage.city, level: 20);
      for (var i = 0; i < 12; i++) {
        game.progression.recordRun(
          const RunStats(raceLength: 1, outcome: RunOutcome.won),
        );
      }
      await _launch(tester);
      expect(game.bot.speedKmh, GameTuning.cityRivalMaxKmh);
      _playRace(game, Random(seed));
      debugPrint('full upgrade $seed: ${game.stats.value.leadOverBot.round()}');
      expect(game.stats.value.outcome, RunOutcome.won);
    }
  });

  testWidgets('a fully upgraded player beats the fastest rival', (
    tester,
  ) async {
    final game = await _pumpGame(
      tester,
      profile: const PlayerProfile(growLevel: 20, sledLevel: 20, wins: 100),
    );
    expect(game.stage.value, RaceStage.street); // Stage 1 is won.
    game.selectStage(RaceStage.slope);
    await _launch(tester);
    expect(game.bot.speedKmh, 94);
    _playRace(game, Random(1));
    expect(game.stats.value.outcome, RunOutcome.won);
  });

  group('race with friends', () {
    /// Opens the friends menu and fires the slingshot.
    Future<GrowSurfersGame> startMatch(
      WidgetTester tester, {
      int seed = 1,
      RaceStage stage = RaceStage.slope,
      PlayerProfile profile = const PlayerProfile(),
    }) async {
      final game = await _pumpGame(tester, seed: seed, profile: profile);
      await tester.tap(find.text('FRIENDS'));
      await tester.pump();
      game.changeMatch(stage: stage);
      await tester.pump();
      await tester.tap(find.text('PRACTICE WITH BOTS'));
      await tester.pump();
      await tester.dragFrom(const Offset(206, 720), _fullPull);
      await tester.pump();
      expect(game.isRunning, isTrue);
      return game;
    }

    for (final stage in RaceStage.values) {
      testWidgets('a seed gives the same track however one drives '
          '(${stage.name})', (tester) async {
        /// Every thing that appears on the way, in order.
        Future<List<String>> drive(int gameSeed, double side) async {
          final game = await _pumpGame(tester, seed: gameSeed);
          game.openFriends();
          game.changeMatch(stage: stage);
          // Other games before this one must not matter.
          final seen = <TrackEntity>{};
          final log = <String>[];
          game.track.reset(stage: stage, seed: 4711, hasCoins: false);
          for (var at = 0.0; at < stage.raceLength; at += 3 + side) {
            game.player.travelled = at;
            game.perspective.update(_frame, travelled: at, lateral: side);
            game.track.advance();
            for (final thing in game.track.entities) {
              if (!seen.add(thing)) continue;
              final kind = switch (thing) {
                ObstacleComponent() =>
                  '${thing.kind.name} ${thing.mirrored} ${thing.variant}',
                CollectibleComponent() => thing.kind.name,
                _ => '${thing.runtimeType}',
              };
              log.add('$kind ${thing.trackDistance} ${thing.lateral}');
            }
          }
          return log;
        }

        final first = await drive(1, 0);
        final second = await drive(99, 1.7);
        expect(first.length, greaterThan(50));
        expect(second, first);
        expect(first.where((thing) => thing.startsWith('coin')), isEmpty);
      });
    }

    testWidgets('upgrades make no difference', (tester) async {
      final runs = <(double, double)>[];
      for (final level in [1, 20]) {
        final game = await startMatch(
          tester,
          profile: PlayerProfile(sledLevel: level, growLevel: level),
        );
        for (var i = 0; i < 300; i++) {
          game.update(_frame);
        }
        runs.add((game.player.travelled, game.player.touchHalfWidth));
      }
      expect(runs.first, runs.last);
    });

    for (final stage in RaceStage.values) {
      testWidgets('four race, all are ranked, nothing is paid '
          '(${stage.name})', (tester) async {
        final places = <int>[];
        for (var seed = 0; seed < 6; seed++) {
          const profile = PlayerProfile(coins: 7);
          final game = await startMatch(
            tester,
            seed: seed,
            stage: stage,
            profile: profile,
          );
          expect(game.stats.value.standings.length, 4);
          _playRace(game, Random(seed));
          expect(game.phase, GamePhase.finished);
          final place = game.stats.value.place;
          places.add(place);
          await tester.pump();
          for (var i = 0; i < 60 * 25 && game.isRaceOn; i++) {
            game.update(_frame);
          }
          final stats = game.stats.value;
          expect(stats.isOver, isTrue);
          expect(stats.place, place); // Nobody overtakes after the finish.
          final times = [for (final one in stats.standings) one.finishTime!];
          expect(times, [...times]..sort());
          debugPrint('${stage.name} $seed: place $place, $times');
          expect(game.progression.profile.value, same(profile));
          await tester.pump();
          expect(find.text('Play again'), findsOneWidget);
        }
        debugPrint('${stage.name} places: $places');
        // A fair fight: not always first and not always last.
        expect(places.any((place) => place > 1), isTrue);
        expect(places.any((place) => place < 4), isTrue);
      });
    }

    testWidgets('the race ends some time after the first one', (tester) async {
      final game = await startMatch(tester);
      var steps = 0;
      while (game.isRunning && steps++ < 60 * 200) {
        game.player.travelled = min(game.player.travelled, 300);
        game.update(_frame);
      }
      final stats = game.stats.value;
      expect(stats.isOver, isTrue);
      expect(stats.place, 4);
      expect(stats.standings.last.finishTime, isNull);
      await tester.pump();
      expect(find.text('Too late'), findsOneWidget);
    });

    testWidgets(
      'it cannot be paused, only left; the stages stay as they were',
      (tester) async {
        final game = await startMatch(tester, stage: RaceStage.city);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pump();
        final at = game.player.travelled;
        game.update(_frame);
        expect(game.player.travelled, greaterThan(at));
        await tester.tap(find.text('Keep racing'));
        await tester.pump();
        expect(find.text('Leave race?'), findsNothing);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pump();
        await tester.tap(find.text('Leave'));
        await tester.pump();
        expect(find.text('PRACTICE WITH BOTS'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pump();
        expect(game.stage.value, RaceStage.slope);
        expect(game.match.value, isNull);
        expect(game.progression.isUnlocked(RaceStage.city), isFalse);
        await _launch(tester);
        expect(game.bot.speedKmh, 64);
        expect(game.bots.where((bot) => bot.inRace).length, 1);
        expect(game.stats.value.standings, isEmpty);
      },
    );

    testWidgets('play again starts on a new track', (tester) async {
      final game = await startMatch(tester);
      final seed = game.match.value!.seed;
      _playRace(game, Random(1));
      await tester.pump();
      await tester.tap(find.text('Play again'));
      await tester.pump();
      expect(game.phase, GamePhase.aiming);
      expect(game.match.value!.seed, isNot(seed));
    });
  });

  group('rooms', () {
    /// Makes a room as "Ann" and lets "Bob" join it.
    Future<(GrowSurfersGame, _FakeFriends)> openRoom(
      WidgetTester tester, {
      bool withFriend = true,
    }) async {
      final friends = _FakeFriends();
      final game = await _pumpGame(tester, friends: friends);
      await tester.tap(find.text('FRIENDS'));
      await tester.pump();
      await tester.enterText(
        find.widgetWithText(TextField, 'Your name'),
        'Ann',
      );
      await tester.tap(find.text('CREATE ROOM'));
      await tester.pump();
      expect(find.text('ROOM ABCD'), findsOneWidget);
      expect(find.text('WAITING FOR FRIENDS'), findsOneWidget);
      if (withFriend) {
        friends.addFriend();
        await tester.pump();
        // Both stand on their slingshots behind the waiting room.
        expect(game.bots.where((bot) => bot.isRemote).length, 1);
        expect(find.text('Bob'), findsOneWidget);
      }
      return (game, friends);
    }

    /// One frame, with the server clock and Bob moving on.
    void step(GrowSurfersGame game, _FakeFriends friends) {
      friends.tick(_frame);
      game.update(_frame);
    }

    testWidgets('a name is needed, and a wrong code is explained', (
      tester,
    ) async {
      await _pumpGame(tester, friends: _FakeFriends());
      await tester.tap(find.text('FRIENDS'));
      await tester.pump();
      await tester.tap(find.text('CREATE ROOM'));
      await tester.pump();
      expect(find.text('Type your name first.'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Your name'),
        'Ann',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Room code'),
        'zzzz',
      );
      await tester.tap(find.text('JOIN'));
      await tester.pump();
      expect(find.text('There is no room ZZZZ.'), findsOneWidget);
    });

    testWidgets('a race starts on every phone at GO, the friend is followed '
        'and both are ranked by their own times', (tester) async {
      final (game, friends) = await openRoom(tester);
      await tester.tap(find.text('START RACE'));
      await tester.pump();
      expect(game.phase, GamePhase.aiming);
      expect(game.match.value!.isOnline, isTrue);
      expect(game.countdown.value, 5);
      await tester.pump();
      expect(find.text('5'), findsOneWidget);

      // Released before GO: it waits.
      await tester.dragFrom(const Offset(206, 720), _fullPull);
      await tester.pump();
      expect(game.phase, GamePhase.aiming);
      final bob = game.bots.firstWhere((bot) => bot.isRemote);
      friends.bobRuns = true;
      final pressed = friends.clock;
      while (game.countdown.value > 0 || game.phase == GamePhase.aiming) {
        step(game, friends);
        if (game.phase == GamePhase.aiming) {
          expect(game.player.travelled, 0);
        }
        if (friends.clock - pressed > 6000) fail('No GO');
      }
      expect(game.phase, GamePhase.running);

      for (var i = 0; i < 60 * 200 && game.phase == GamePhase.running; i++) {
        step(game, friends);
        if (i == 600) {
          // Follows Bob closely, wherever the messages say he is.
          expect((bob.travelled - friends.bobTravelled).abs(), lessThan(3));
          expect(bob.lateral, closeTo(friends.bobLateral, 0.05));
        }
      }
      expect(game.phase, GamePhase.finished);
      final sent = friends.sent.last;
      expect(sent.finishTime, isNotNull);
      expect(friends.sent.length, greaterThan(100));
      for (var i = 0; i < 60 * 40 && game.isRaceOn; i++) {
        step(game, friends);
      }
      final stats = game.stats.value;
      expect(stats.isOver, isTrue);
      expect(stats.standings.length, 2);
      final times = [for (final one in stats.standings) one.finishTime!];
      expect(times, [...times]..sort());
      expect(
        stats.standings.firstWhere((one) => !one.isPlayer).finishTime,
        friends.bobFinish,
      );
      debugPrint('Ann and Bob: $times');
      await tester.pump();
      await tester.tap(find.text('Back to room'));
      await tester.pump();
      expect(find.text('ROOM ABCD'), findsOneWidget);
      expect(game.match.value!.isOnline, isFalse);

      // The host starts again, and everyone goes to the start.
      await tester.tap(find.text('START RACE'));
      await tester.pump();
      expect(game.phase, GamePhase.aiming);
      expect(game.match.value!.startAt, friends.room.value!.race!.startAt);
    });

    testWidgets('a finger put down before GO steers once the race runs', (
      tester,
    ) async {
      final (game, friends) = await openRoom(tester);
      await tester.tap(find.text('START RACE'));
      await tester.pump();
      await tester.dragFrom(const Offset(206, 720), _fullPull);
      await tester.pump();
      expect(game.phase, GamePhase.aiming, reason: 'the shot waits for GO');
      final finger = await tester.startGesture(const Offset(300, 600));
      while (game.phase == GamePhase.aiming) {
        step(game, friends);
      }
      for (var i = 0; i < 20; i++) {
        step(game, friends);
      }
      final before = game.player.lateral;
      await finger.moveBy(const Offset(-100, 0));
      for (var i = 0; i < 30; i++) {
        step(game, friends);
      }
      expect(game.player.lateral, lessThan(before - 0.5));
      await finger.up();
    });

    testWidgets('who leaves is not waited for', (tester) async {
      final (game, friends) = await openRoom(tester);
      await tester.tap(find.text('START RACE'));
      await tester.pump();
      await tester.dragFrom(const Offset(206, 720), _fullPull);
      await tester.pump();
      while (game.phase == GamePhase.aiming) {
        step(game, friends);
      }
      friends.removeBob();
      for (var i = 0; i < 60 * 200 && game.isRaceOn; i++) {
        step(game, friends);
      }
      final stats = game.stats.value;
      expect(stats.isOver, isTrue);
      expect(stats.place, 1);
      expect(stats.standings.last.hasLeft, isTrue);
      await tester.pump();
      expect(find.text('Left'), findsOneWidget);
    });

    test('a player keeps character and sled in the room', () {
      const bob = RoomPlayer(
        id: 'bob',
        name: 'Bob',
        look: RacerLook.bear,
        sled: 2,
        slot: 1,
      );
      final back = RoomPlayer.fromJson('bob', bob.toJson())!;
      expect((back.look, back.sled, back.slot), (RacerLook.bear, 2, 1));
      // Rooms of older versions have no sled.
      final old = RoomPlayer.fromJson('x', {'name': 'X', 'look': 9, 'slot': 0});
      expect((old!.look, old.sled), (RacerLook.values.last, 0));
      expect(back.racer.sledArt, 'sleds/bear_3.png');
    });

    testWidgets('each one races as the chosen character on the chosen sled', (
      tester,
    ) async {
      final (game, friends) = await openRoom(tester);
      await tester.tap(find.bySemanticsLabel('Dino').first);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Dino sled 4').first);
      await tester.pump();
      final me = friends.room.value!.player('me')!;
      expect((me.look, me.sled), (RacerLook.dino, 3));
      // Bob has the bunny: it cannot be chosen.
      await tester.tap(find.bySemanticsLabel('Bunny').first);
      await tester.pump();
      expect(friends.room.value!.player('me')!.look, RacerLook.dino);

      await tester.tap(find.text('START RACE'));
      await tester.pump();
      expect(game.player.creatureArt, 'player/dino_sheet.png');
      expect(game.player.sledArt, 'sleds/dino_4.png');
      expect(game.player.hasScarf, isFalse);
      final bob = game.bots.firstWhere((bot) => bot.isRemote);
      expect(bob.creatureArt, 'player/bunny_sheet.png');
      expect(bob.sledArt, 'sleds/bunny_1.png');
      expect(bob.pose, isNotNull);
    });

    testWidgets('leaving the room goes back to practice with bots', (
      tester,
    ) async {
      final (game, _) = await openRoom(tester, withFriend: false);
      await tester.tap(find.text('Leave room'));
      await tester.pump();
      await tester.pump();
      expect(find.text('CREATE ROOM'), findsOneWidget);
      expect(game.match.value!.racers.every((one) => one.id == null), isTrue);
      await tester.tap(find.text('PRACTICE WITH BOTS'));
      await tester.pump();
      expect(game.phase, GamePhase.aiming);
    });
  });

  group('art of each stage', () {
    void render(GrowSurfersGame game) {
      final recorder = ui.PictureRecorder();
      game.render(Canvas(recorder));
      recorder.endRecording().dispose();
    }

    for (final stage in RaceStage.values) {
      testWidgets('every stage finds all its art (${stage.name})', (
        tester,
      ) async {
        final game = await _pumpGame(tester, onlyArtOf: stage);
        if (stage.friendsOnly) {
          await _practice(tester, game, stage);
        } else {
          _openStage(game, stage);
          await tester.pump();
          // The menu showed stage 1 first, without its art.
          game.sprites.missing.clear();
          await _launch(tester);
        }
        expect(game.isRunning, isTrue);
        final random = Random(2);
        var frame = 0;
        while (game.isRunning) {
          if (frame % 40 == 0) {
            game.player.steerTo((random.nextDouble() - 0.5) * 3);
          }
          game.update(_frame);
          if (frame++ % 12 == 0) render(game);
        }
        expect(game.sprites.missing, isEmpty);
      });
    }

    testWidgets('a race with friends loads only the art of its racers', (
      tester,
    ) async {
      final game = await _pumpGame(tester, onlyArtOf: RaceStage.slope);
      Future<void> settle() async {
        for (var i = 0; i < 300 && !game.sprites.racersReady; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
        }
        await tester.pump();
      }

      game.openFriends();
      await tester.pump();
      for (final look in RacerLook.values) {
        game.changeMatch(look: look, sled: look.index % 4);
        await settle();
        expect(game.sprites.racersReady, isTrue);
      }
      await tester.tap(find.text('PRACTICE WITH BOTS'));
      await tester.pump();
      expect(game.phase, GamePhase.aiming);
      await tester.dragFrom(const Offset(206, 720), _fullPull);
      await tester.pump();
      expect(game.isRunning, isTrue);
      game.sprites.missing.clear();
      for (var frame = 0; frame < 240; frame++) {
        game.update(_frame);
        if (frame % 12 == 0) render(game);
      }
      expect(game.sprites.missing, isEmpty);
      expect(
        {game.player.creatureArt, for (final bot in game.bots) bot.creatureArt},
        hasLength(4),
        reason: 'four different characters',
      );
    });

    testWidgets('a stage waits for its art; the others are freed', (
      tester,
    ) async {
      final game = await _pumpGame(tester, onlyArtOf: RaceStage.slope);
      expect(game.sprites.isReady(RaceStage.city), isFalse);
      _openStage(game, RaceStage.city);
      await tester.pump();
      await tester.tap(find.text('TAP TO PLAY'));
      await tester.pump();
      expect(game.phase, GamePhase.home, reason: 'the art is not there yet');
      for (var i = 0; i < 300 && game.phase == GamePhase.home; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(game.phase, GamePhase.aiming, reason: 'goes on once loaded');
      expect(game.sprites.isReady(RaceStage.city), isTrue);
      expect(game.sprites.isReady(RaceStage.slope), isFalse);
      expect(game.sprites.isReady(RaceStage.street), isFalse);
      // While loading, the menu showed the stage without some of its art.
      game.sprites.missing.clear();
      render(game);
      expect(game.sprites.missing, isEmpty);
    });
  });

  group('sound and vibration', () {
    test('every sound has its file', () {
      for (final sfx in Sfx.values) {
        expect(
          File('assets/audio/${sfx.file}').existsSync(),
          isTrue,
          reason: sfx.file,
        );
      }
    });

    testWidgets('the race is heard and felt: launch, pickups, hits, finish', (
      tester,
    ) async {
      final heard = _HeardFeedback();
      final game = await _startGame(tester, feedback: heard);
      expect(heard.sounds, [Sfx.launch]);
      _driveThrough(game, [
        CollectibleComponent(
          kind: CollectibleKind.crystal,
          trackDistance: 10,
          lateral: 0,
        ),
        CollectibleComponent(
          kind: CollectibleKind.coin,
          trackDistance: 20,
          lateral: 0,
        ),
        ObstacleComponent(
          kind: ObstacleKind.snowman,
          trackDistance: 30,
          lateral: 0,
        ),
        ObstacleComponent(
          kind: ObstacleKind.rock,
          trackDistance: 60,
          lateral: 0,
        ),
      ]);
      expect(heard.sounds, [
        Sfx.launch,
        Sfx.crystal,
        Sfx.coin,
        Sfx.crunch,
        Sfx.hit,
      ]);
      expect(heard.buzzes.last, Buzz.heavy);
      while (game.isRunning) {
        game.update(_frame);
      }
      expect(heard.sounds.last, anyOf(Sfx.win, Sfx.lose));
    });

    testWidgets('buying an upgrade rings; a card too dear stays quiet', (
      tester,
    ) async {
      final heard = _HeardFeedback();
      final game = await _pumpGame(tester, feedback: heard);
      game.buyUpgrade(UpgradeKind.sled);
      expect(heard.sounds, isEmpty);
      game.progression.recordRun(const RunStats(raceLength: 1, distance: 1e6));
      game.buyUpgrade(UpgradeKind.sled);
      expect(heard.sounds, [Sfx.buy]);
      expect(game.progression.profile.value.sledLevel, 2);
    });

    testWidgets('the vibration switch stops vibrating', (tester) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final settings = GameSettings();
      final feedback = DeviceFeedback(settings)..buzz(Buzz.heavy);
      expect(calls, ['HapticFeedback.vibrate']);
      settings.setVibration(false);
      feedback.buzz(Buzz.heavy);
      expect(calls, hasLength(1));
    });

    test('sound and vibration choices are saved', () async {
      SharedPreferences.setMockInitialValues({});
      GameSettings.saved()
        ..setSound(false)
        ..setVibration(false);
      await Future<void>.delayed(Duration.zero);
      final again = GameSettings.saved();
      await again.load();
      expect(again.sound.value, isFalse);
      expect(again.vibration.value, isFalse);
    });

    testWidgets('the settings screen has all three switches', (tester) async {
      final game = await _pumpGame(tester);
      game.openSettings();
      await tester.pump();
      await tester.tap(find.byType(Switch).at(0));
      await tester.pump();
      expect(game.settings.sound.value, isFalse);
      await tester.tap(find.byType(Switch).at(1));
      await tester.pump();
      expect(game.settings.vibration.value, isFalse);
      await tester.tap(find.byType(Switch).at(2));
      await tester.pump();
      expect(game.settings.steeringNumbers.value, isTrue);
    });
  });

  group('settings', () {
    testWidgets('the gear opens the settings, not the race', (tester) async {
      final game = await _pumpGame(tester);
      await tester.tap(find.bySemanticsLabel('Settings'));
      await tester.pump();
      expect(find.text('Steering speed'), findsOneWidget);
      // A tap beside the card does not start a race.
      await tester.tapAt(const Offset(30, 880));
      await tester.pump();
      expect(game.phase, GamePhase.home);
      await tester.tap(find.text('Done'));
      await tester.pump();
      expect(find.text('Steering speed'), findsNothing);
      expect(find.text('TAP TO PLAY'), findsOneWidget);
    });

    testWidgets('quicker steering turns harder for the same move', (
      tester,
    ) async {
      Future<double> crossing(double steering) async {
        final game = await _startGame(tester);
        game.settings.setSteering(steering);
        game.track.useOnly(const []);
        final start = game.player.lateral;
        final finger = await tester.startGesture(const Offset(150, 600));
        await finger.moveBy(const Offset(25, 0));
        // Before the sled reaches its largest angle.
        for (var i = 0; i < 15; i++) {
          game.update(_frame);
        }
        await finger.up();
        return game.player.lateral - start;
      }

      final calm = await crossing(GameSettings.minSteering);
      final normal = await crossing(1);
      final quick = await crossing(GameSettings.maxSteering);
      expect(normal, greaterThan(calm * 1.2));
      expect(quick, greaterThan(normal * 1.2));
    });

    test('steering stays inside its range', () {
      final settings = GameSettings()..setSteering(5);
      expect(settings.steering.value, GameSettings.maxSteering);
      settings.setSteering(0);
      expect(settings.steering.value, GameSettings.minSteering);
    });
  });
}

/// Remembers every sound and vibration the game asked for.
class _HeardFeedback implements GameFeedback {
  final List<Sfx> sounds = [];
  final List<Buzz> buzzes = [];

  @override
  Future<void> load() async {}

  @override
  void play(Sfx sfx, {double volume = 1}) => sounds.add(sfx);

  @override
  void buzz(Buzz strength) => buzzes.add(strength);
}

/// A room on this phone only: Bob is a friend who drives at a steady speed.
class _FakeFriends implements FriendsService {
  final ValueNotifier<FriendsRoom?> _room = ValueNotifier(null);
  final List<RacerPing> sent = [];
  double clock = 1e6;
  bool bobRuns = false;
  double bobTravelled = 0;
  double bobLateral = 0.4;
  double? bobFinish;

  @override
  ValueListenable<FriendsRoom?> get room => _room;

  @override
  String? myId;

  @override
  int get serverNow => clock.round();

  @override
  final Map<String, RacerPing> pings = {};

  static const RoomPlayer _bob = RoomPlayer(
    id: 'bob',
    name: 'Bob',
    look: RacerLook.bunny,
    slot: 1,
  );

  void _change({List<RoomPlayer>? players, RaceStage? stage, RoomRace? race}) {
    final room = _room.value!;
    _room.value = FriendsRoom(
      code: room.code,
      hostId: room.hostId,
      stage: stage ?? room.stage,
      players: players ?? room.players,
      race: race ?? room.race,
    );
  }

  void addFriend() => _change(players: [..._room.value!.players, _bob]);

  void removeBob() => _change(
    players: _room.value!.players.where((one) => one != _bob).toList(),
  );

  /// Bob drives at a steady speed after GO and sends where he is.
  void tick(double seconds) {
    clock += seconds * 1000;
    final race = _room.value?.race;
    if (!bobRuns || race == null || clock < race.startAt) return;
    final speed = FriendsMatch.equalPower.cruiseSpeedKmh + 4;
    final length = race.stage.raceLength;
    if (bobFinish == null) {
      bobTravelled += speed * GameTuning.worldSpeedPerKmh * seconds;
      bobLateral = 0.4 * sin(clock / 2000);
      if (bobTravelled >= length) bobFinish = (clock - race.startAt) / 1000;
    }
    pings['bob'] = RacerPing(
      travelled: bobTravelled,
      lateral: bobLateral,
      height: 0,
      speedKmh: bobFinish == null ? speed : 0,
      finishTime: bobFinish,
      sentAt: serverNow,
    );
  }

  @override
  Future<void> createRoom({
    required String name,
    required RacerLook look,
    required int sled,
    required RaceStage stage,
  }) async {
    myId = 'me';
    _room.value = FriendsRoom(
      code: 'ABCD',
      hostId: 'me',
      stage: stage,
      players: [
        RoomPlayer(id: 'me', name: name, look: look, sled: sled, slot: 0),
      ],
    );
  }

  @override
  Future<void> joinRoom(
    String code, {
    required String name,
    required RacerLook look,
    required int sled,
  }) async {
    throw FriendsError('There is no room ${FriendsService.cleanCode(code)}.');
  }

  @override
  Future<void> leaveRoom() async => _room.value = null;

  @override
  Future<void> setLook(RacerLook look) async => _changeMe(look: look);

  @override
  Future<void> setSled(int sled) async => _changeMe(sled: sled);

  void _changeMe({RacerLook? look, int? sled}) => _change(
    players: [
      for (final one in _room.value!.players)
        if (one.id == myId)
          RoomPlayer(
            id: one.id,
            name: one.name,
            look: look ?? one.look,
            sled: sled ?? one.sled,
            slot: one.slot,
          )
        else
          one,
    ],
  );

  @override
  Future<void> setStage(RaceStage stage) async => _change(stage: stage);

  @override
  Future<void> startRace(int seed) async {
    final room = _room.value!;
    pings.clear();
    _change(
      race: RoomRace(
        startAt: serverNow + FriendsService.countdownMs,
        seed: seed,
        stage: room.stage,
        racers: room.players,
      ),
    );
  }

  @override
  void sendPing(RacerPing ping) {
    pings[myId!] = ping;
    sent.add(ping);
  }
}
