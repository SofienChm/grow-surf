# Grow Surfers

Portrait 2.5D sled racing game for mobile. Flutter 3.35.4, Flame 1.35.1 (newest
that works with this Flutter), `shared_preferences`. State uses `ValueNotifier`
only. Dart package `grow_surfers`, app ID `com.miniminds.growsurfers` (final,
Android and iOS, chosen 2026-12-17). Firebase (`firebase_core`, `firebase_auth`,
`firebase_database`) for races with friends, kept below `firebase_core` 4.14
(see the note in `pubspec.yaml`): newer ones need Flutter 3.38+ on iOS.
Git repo `https://github.com/SofienChm/grow-surf`, branch `main`.
A push to `main` starts the iOS build.

## iOS build (TestFlight)

`.github/workflows/ios-testflight.yml`, copied from PrimalLift
(`C:\laragon\www\PrimalLift`), the owner's app whose TestFlight setup works.
It builds on a macOS runner on push to `main` or by hand, and uploads with
`xcrun altool`. Build number = GitHub run number. CocoaPods only (Swift
Package Manager off: Flutter 3.35 cannot use it with Firebase). iOS 15,
iPhone only (an iPad build must allow every orientation or Apple rejects it).
Secrets, same names as PrimalLift: `APPSTORE_KEY_ID`, `APPSTORE_ISSUER_ID`,
`APPSTORE_PRIVATE_KEY`, `BUILD_CERTIFICATE_BASE64`, `P12_PASSWORD`,
`KEYCHAIN_PASSWORD`, `TEAM_ID` (same values as PrimalLift) and
`BUILD_PROVISION_PROFILE_BASE64` (an App Store profile for
`com.miniminds.growsurfers`). Never revoke the shared distribution
certificate. Works end to end: first TestFlight build installed on an iPhone
on 2026-12-18. Signing uses the Apple Distribution certificate that expires
2027-10-01 (`dist.p12`, shared with the owner's other apps) and the
"Grow Surfers App Store" profile: renew both and update the secrets before then.
Every push to `main` makes a new TestFlight build.

## Game loop

Splash -> home menu (coins, stage name and rival on top, FRIENDS tile left, stage
tiles right, 3 upgrade cards with item picture, level badge and pips, TAP TO PLAY)
-> slingshot pull and release
-> 1200 m race (stage 3: 2300 m) against the rival -> reward screen -> home.

- Every run pays coins, win or lose:
  `(distance/10 + coins*5 + crystals*2 + airCoins + 100 if won) * income`.
- **SLED:** launch power, speed, boost duration. New sled look every 4 levels.
- **GROW:** size, speed, faster recovery from hits. Sets the age stage: Baby 1,
  Kid 4, Teen 8, Adult 13.
- **INCOME:** x1.0, +0.2 per level, no cap. SLED and GROW cap at level 20.
- Crystals and ramps give a short speed boost. Rocks, logs and stumps hurt most,
  snowmen break, snowdrifts only slow a little.
- Crystals do NOT evolve the character.
- Air time on ramps and crests pays 10 coins per second; own hops pay nothing.
- **Stages** (`RaceStage`): 1 is the winding slope (default), 2 is a mostly
  straight snowy street with cars, trucks and houses in the way, 3 "Snow City"
  is a designed way down from the mountains into a city. It opens after one win
  in stage 2 (`RaceStage.unlockedBy`, read from the saved wins). Since
  2026-12-22 stage 2 also opens only after a win in stage 1 (a stage already
  won stays open). After a win the reward screen offers "Next stage"
  (`GrowSurfersGame.stageWon`, `goToNextStage`), which opens the home menu of
  the next stage; stage 3 is the last. The app opens on the first open stage
  not yet won (`ProgressionService.stageToPlay`). Each stage
  has its own saved coins, upgrades, age and rival (`selectStage`). The choice is kept until the app closes, not saved.
  4 "Volcano Valley" (2000 m, added 2026-12-21) is **only for races with
  friends** (`RaceStage.friendsOnly`; the home menu and saving use
  `RaceStage.solo`). See `STAGE4_VOLCANO_VALLEY.md`: lava river jump, giant
  snowball in a gully, climb to a crater rim, lantern canyon with boost pads.
  5 "Frost Junction" (2400 m, added 2026-12-22) is also friends only. It
  follows the general shape of the user's level 8 (`assets/level_08/`): city
  street, two drops, highway, campsite, big cliff, valley with a railway
  crossing. Only the shape is used: never place things from `objects.csv`.
  See `STAGE5_FROST_JUNCTION.md`.
  6 "Shrine Canyon" (3850 m, friends only) is the user's own Unity level 9
  (`assets/level_09/`), copied as exactly as the game allows, at the
  user's request (2026-12-24): its heights, and every object at its place,
  from `lib/game/shrine_level.dart` (made by `tool/make_stage6_level.py`;
  never edit it by hand). Nothing on it is random. See
  `STAGE6_SHRINE_CANYON.md`.
- The rival waits in its own slingshot `botStartAhead` metres ahead and to
  the right (`botStartLateral`), like a starting grid (asked by the user on
  2026-12-22: beside the player looked bad). It leaves as much later as it
  takes to ride that far, so the race stays exactly as fair as before.
- Game speed: `worldSpeedPerKmh` 0.34 since 2026-12-22 (was 0.45; the user
  could not control the sled). The km/h shown are unchanged. Speed across
  the slope still uses the old 0.45 (`crossSpeedPerKmh`), and the same day
  steering was made quicker (`maxTurnRate` 4.2, `turnSmoothTime` 0.04,
  `snowGrip` 22, `fallLineReturn` 4) because the user felt a delay. Stage 4's
  snowball start was moved from 19 to 25 s to match.
- Fewer obstacles since 2026-12-22 (asked by the user, solo and friends):
  `emptyRowShare` of the rows have only pickups, and a second obstacle
  comes with `secondObstacleChance`.
- The rival starts at 64 km/h and gains 3.5 per win (max 94). Intended balance:
  the first 2 to 4 runs are lost, then upgrades lead to a win. In stage 3 the
  rival is 8 km/h faster plus 3 more per win (max 106). It was 7 until
  2026-12-18, when quicker steering let the first runs be won.

### Race with friends (second part of the game)

PLAY WITH FRIENDS on the home menu. Decided by the user on 2026-12-17: 4
players, only friends by room code (no strangers), equal power for everyone, no
coins, each player picks a character (the user will draw them later).

- `FriendsMatch` holds what must be equal on every phone: stage, seed, racers.
  `GrowSurfersGame.match` is null while playing the stages.
- Power is `FriendsMatch.equalPower`, size `friendsBodyScale`. Read abilities
  through `game.racingProfile`, not from the saved profile.
- All stages are open. Nothing is saved or paid, and there are no coins on the track.
- No pause, only leaving. The race goes on until all arrive, at most 20 s after
  the first (`finishWait`). Sleds pass through each other.
- Rooms (built 2026-12-17): name, CREATE ROOM gives a 4-letter code, JOIN.
  The host picks the stage and presses START RACE (2 to 4 players). Every
  phone counts down to the same server time (`RoomRace.startAt`); a slingshot
  released early flies at GO. Race time comes from the server clock.
- Room races have only real friends, no bots: bots would move differently on
  each phone. PRACTICE WITH BOTS is the offline race with 3 bots.
- Each phone sends its position 10 times a second (`RacerPing`) and its own
  finish time; the ranking uses those times. A friend is drawn by a
  `BotComponent` that follows the pings (`isRemote`). Who leaves the room or
  the race (`hasLeft`) is not waited for. A new host is chosen when the host
  leaves. `FriendsService` is faked in the tests (`_FakeFriends`).
- Firebase project `grow-surfers` (not the empty `growsurfers`). Realtime
  Database in europe-west1; rules in `database.rules.json`, deploy with
  `firebase deploy --only database --project grow-surfers`; guest (anonymous) sign-in
  is on. Deploy the rules before an app version that needs them is released.
- Old rooms: rooms have `made` (server time). Each phone removes its own
  player and `live` entry when it disconnects (`onDisconnect`). CREATE ROOM
  also deletes up to 30 old rooms: those without players after 1 hour, all
  after 24 hours (`FriendsService.roomQuietMs`, `roomMaxAgeMs`; the same
  numbers are in the rules, which allow only that query and those deletes). `lib/firebase_options.dart` and `android/app/google-services.json`
  come from `flutterfire configure`; run it again after adding a platform.
  Nothing signs in or connects until a room is used.
- Firebase needs Kotlin 2.3 (`android/settings.gradle.kts`) and the
  `compilerOptions` style in `android/app/build.gradle.kts`.
- `RacerLook` (added 2026-12-19): five characters, Skritch (the Baby), Bunny,
  Dino, Spark and Bear, each with a 10-pose sheet, a menu picture and 4 sleds
  of its colour. Each player picks a character (one per room) and one of its
  sleds (`RoomPlayer.sled`, only looks). Rooms store the index: add new
  characters at the end, and raise the `look` limit in the rules. Only
  Skritch has a scarf (`hasScarf`).
- Friends art (`Art.racerOnly`) is loaded only for the racers of the race on
  screen (`GameSprites.useRacers`, from `_resetTrack` and `prepareLaunch`,
  which waits for it) and freed after.

## Code map (`lib/`)

| File | Role |
| --- | --- |
| `app.dart` | App widget, creates the services, registers overlays |
| `game/grow_surfers_game.dart` | `GamePhase` flow, race loop, stages, overlay switching |
| `game/friends_race.dart` | Part of the game library: race with friends (match, rooms, pings, finish times) |
| `game/touch_controls.dart` | Part of the game library: slingshot pull, steering, swipes |
| `game/game_tuning.dart` | All numbers: camera, track, speed, grip, banks, air |
| `game/course.dart` | Seeded endless list of 2 m segments: curve, height, width, ice, ramps, biomes |
| `game/stage_theme.dart` | Looks and camera of each stage: sky, fog, view distance, backdrop layers |
| `game/stage_layout.dart` | Stages 3 to 6: the seven sections each, the planned ramps, stage 4's lava |
| `game/snowball_path.dart`, `components/giant_snowball_component.dart` | Stage 4: where the giant snowball is (race clock only), drawing it, hitting the player |
| `components/volcano_scenery.dart`, `components/boost_pad_component.dart` | Stage 4: what stands beside the way; boost pads |
| `components/junction_scenery.dart` | Stage 5: what stands beside the way (mostly stage 3 art), railway signals |
| `components/shrine_scenery.dart` | Stage 6: level 9's things beside the way, walls, cave arches and temple gates over it |
| `game/shrine_level.dart` | Stage 6: level 9's heights and things (made by `tool/make_stage6_level.py`) |
| `game/sled_motion.dart` | Momentum and jump physics, no drawing |
| `game/steering_input.dart` | The floating stick: one finger, offset from where it touched down |
| `game/perspective.dart` | Chase camera: projection, lag, yaw, pitch, roll, shake, hiding behind hills |
| `game/track_manager.dart` | Spawns rows, finds a safe lane for the bot |
| `game/game_sprites.dart` | `Art` (all image paths) and the sprite loader |
| `game/components/` | `RacerComponent` (base of player and bot), `TrackEntity` (base of obstacles, pickups, ramps, gate), slingshot, scenery, snow trail and spray, snowfall and speed lines, background (sky layers, snow mesh, ice), `GroundStrip` (ice and sled groove) |
| `game/components/city_scenery.dart`, `fog_painter.dart` | Stage 3: what stands beside the way; draws foggy pictures and 3D boxes |
| `models/player_profile.dart` | Saved progress, upgrade costs, all abilities, rival speed |
| `models/evolution_stage.dart` | Stages: level, scale, sprite |
| `models/race_stage.dart` | The six stages, race length, unlocking, `friendsOnly`. `Course.stage` / `isStreet` / `layout` decide pieces, banks, colours, scenery and obstacles |
| `models/friends_match.dart` | Race with friends: seed, racers, looks, ranking |
| `models/friends_room.dart`, `services/friends_service.dart` | Rooms in the database (`rooms/{code}`: host, stage, players, race, live) and the Firebase service |
| `models/run_stats.dart` | HUD snapshot and `RunReward` |
| `services/` | `SavedProgressionService`; `GameSettings` (steering speed, sound, vibration, saved); `GameFeedback` (sounds and vibration); ads are a stub; missions list is empty |
| `ui/game_style.dart` | UI colours, `GameText` (outlined), `GamePill`; font Lilita One (OFL) |
| `ui/splash_gate.dart`, `ui/overlays/` | Splash, home (`home_side_buttons.dart`, `upgrade_card.dart`; `stage_selector.dart` is only in the friends menu), launch, HUD, pause, game over, settings (gear on the home menu, button on the pause screen) |
| `tool/cut_player_sheet.py`, `tool/shrink_art.py` | Cut the Baby poses out of the user's sheet; make small shipped copies of the user's pictures in `needs/` |
| `tool/cut_friends_art.py` | Makes the friends characters (sheets, menu pictures) and their sleds from `needs/friends/` |
| `tool/make_art.py` | Draws the stand-in art and processes the pictures in `needs/` (`x stage3`, `x stage4`: stand-ins of those stages) |
| `tool/cut_stage5.py` | Makes `assets/images/stage5/` from `needs/stage5/` (objects only) |
| `tool/cut_stage6.py` | Makes `assets/images/stage6/` from the user's Flow pictures in `needs/stage6/` (also removes Flow's ground shadows) |
| `tool/cut_stage4.py` | Makes `assets/images/stage4/` from the user's Google Flow pictures in `needs/stage4/` (cuts the grey background and the sky) |
| `tool/make_sounds.py` | Synthesizes the sound effects in `assets/audio/` (original, WAV, about 320 KB in all) |

## Sound and vibration

Added 2026-12-18 (tests only, not yet heard on a phone). `flame_audio`
2.11.14 (audioplayers 6.7). The game calls `game.feedback.play(Sfx.x)` and
`game.feedback.buzz(Buzz.x)`; `DeviceFeedback` checks the settings, so
callers never do. Tests and any game built without one get
`SilentFeedback`; `_HeardFeedback` in the tests records the calls.
Each `Sfx` has a few players used in turn, low-latency mode on Android.
Sounds mix with the player's own music and follow the iPhone silent switch
(iOS `ambient`, Android no audio focus). They load after the splash, so the
first moment may be silent. To change a sound, edit `tool/make_sounds.py`
and run it, or drop a better file with the same name into `assets/audio/`.

## Rules that are easy to break

- Track space: lateral in units (0 = middle, edge = `slopeHalfWidth`), depth in metres from the player (0 = player line,
  positive = ahead). Component sizes are in design units; `placeOnTrack` scales.
- The camera follows the slope: it turns, tilts and lags. The user asked for this
  on 2026-12-16 (`PROMPT_claude_cli.md`); it replaces the older rule that the
  camera must never swing. Since 2026-12-21 it follows jumps in every stage
  (`StageTheme.cameraFollowsJumps`, before only stage 3), rising a little
  late to show the landing place. Not yet confirmed by the user on a phone.
- Cars, trucks and houses (`ObstacleKind.isBig`) are too high for the own jump,
  push the sled aside when hit and fade out behind the player. Only ramps clear them.
- Stage 3 ramps have a `RampPlan`: gravity changes during the flight so that the
  sled lands `flight` metres later at any speed. Keep bumps away from the run-up
  (`Course._calmRunUp`) and obstacles away from the landing.
- Stage 3 buildings and ice are boxes with a flat front picture on the walls, so
  facade art must be a straight front view, not in perspective.
- Stage 3 art is in `assets/images/stage3/`. `python tool/make_art.py x stage3`
  makes missing stand-ins and never overwrites a file; `tool/cut_stage3.py` cuts
  and shrinks the user's originals. The STATION text is placed by hand on the
  board in the picture (`_renderSign`). Cars are recoloured from
  the red one when loading.
- Everything placed on the track must use `TrackManager._random`, never another
  random or the player's position, or phones in one race get different tracks.
  Things that move by themselves (stage 4's snowball) follow only
  `GrowSurfersGame.raceSeconds` and a number drawn from that random.
- Stage 6 is index 5 in rooms. The rules allow `stage` up to 5: raise the
  limit when adding a stage, and deploy the rules before the release. Art
  in one group only (like `stump`, stages 1 and 2) cannot be used by
  another stage: it is freed with its group. A picture can be listed in
  several groups (stage 5 lists stage 3 art); it stays while one needs it.
- Obstacles stay few: 1 or 2 per row, not a full slope.
- Draw through `Perspective.project`. Use `projectFlat` for paint on the snow and
  `crestY` / `clipBehindHill` for sprites, or they show through hills.
- Collisions are in track space (`TrackEntity.touches`), not Flame hitboxes.
- Flame's camera only rolls and shakes the finished picture, so the background
  is drawn larger than the screen (`overscan`).
- Steering is like Sled Surfers (2026-12-21, from
  `CONTROLS_CAMERA_SLED_SURFERS.md`, taken from that game's APK): a
  floating stick (`SteeringInput`, `StickComponent`) appears where the
  first finger touches down. Its sideways offset (full at `stickRange`
  screen widths) sets how fast the sled **turns** (`maxTurnRate`,
  smoothed by `smoothDamp`). The sled goes the way it points
  (`PlayerComponent.heading`): speed across the slope is
  `sin(heading) * speed`, following with `snowGrip` / `iceGrip` /
  `airGrip`, so a faster sled crosses faster. Without the stick the heading
  returns down the slope (`fallLineReturn`). In the air it turns 15%. A
  line across the slope covers less track (`cos(heading)`). The banks turn
  the heading back inside (`bankTurn`). This replaces "the sled follows
  the finger" of 2026-12-19 (`sled_control_reference.dart` is a decompiled
  copy of our own game, not of Sled Surfers; ignore it).
  `GameSettings.steering` (0.7 to 1.4) shortens the stick range.
  The numbers are starting values, not yet tried on a phone; tune
  `maxTurnRate`, `turnSmoothTime`, `snowGrip`, `stickRange`, `fovKick`.
- `PlayerComponent.steerTo` steers by itself (an autopilot that moves the
  stick) for tests and simulations; a finger on the stick ends it. Turning
  steering changes lanes about 3 times slower than the old steering, so the
  simulated player looks 30 m ahead.
- The camera keeps the sled in the middle (`cameraFollowShare` 1,
  `cameraSideLag`) and swings round the way it goes, like a camera on a rope
  (`cameraHeadingShare`, `maxCameraTurn`). It does not roll with steering.
  Strong speed zoom (`fovKick`, plus `boostFovKick`) and a soft sway at
  speed (`swayPixels`). The stick's moves before GO (the slingshot pull) do
  not steer: it starts where the finger is at GO. A finger put down
  before GO steers once the race runs. Settings has an unsaved "Steering
  numbers" switch that shows stick, angle, turn rate and position in the HUD.
- Swipe up jumps, swipe down in the air dives back to the snow (chosen by
  the user on 2026-12-19, replaces the double tap). A swipe is a quick,
  mostly vertical move (`swipeDistance`, `swipeTime`, `swipeUpright`), one
  per touch; its sideways part still moves the stick. It is detected from the drag
  callbacks on purpose: a separate recognizer would delay steering. A dive
  also cancels a stage 3 ramp's planned flight (`RampPlan`).
- The snow beside the slope rises like a half-pipe (`Course.bankHeight`);
  `project` already includes it.
- `assets/images/inspiration/` (target look) and `needs/` (user's originals)
  are not shipped. The game uses smaller processed copies.
- `SceneryComponent` draws the side props in depth slices with their own
  priority, because in turns trees can stand in front of the track behind them.
- Creatures are bent as a mesh (scarf, ears), see `RacerComponent`. Scarf
  positions are in `EvolutionStage` and `BotComponent`; update them with new art.
- The Baby uses ten poses (`Pose`, chosen in `PlayerComponent`); the other ages
  are one picture each (`EvolutionStage.hasPoses`).
- Sled pictures keep their full canvas with the bowl at the same place
  (`Art.bowl`), so that every creature sits right. Wings and engine stick out.
- All art except creatures, sleds and the backdrop layers is trimmed to its visible pixels at
  load time, so margins in the files do not matter. Widths are set in code.
- Art used by only some stages is in an `ArtGroup` (`Art._hillsOnly` for
  stages 1 and 2, `Art._cityOnly` for stage 3). Only the group of the stage
  on screen is in memory; `_useStageArt` loads it when the stage changes and
  TAP TO PLAY waits for it. Art that is not loaded draws nothing (and is
  listed in `GameSprites.missing`), so a wrong list shows as a missing
  picture, not a crash. When adding art to a stage, put it in the right
  list and run the "every stage finds all its art" tests. Tests load all
  groups (`everything: true`).
- Stage 3 buildings with the same picture one after another are drawn in
  one call (`FogPainter.flush`). Flush before changing the canvas.
- Jumping moves only the drawn body. The component stays on the ground.
- `update` runs in steps of at most 1/60 s so physics stay the same at any frame rate.
- `PositionComponent` already has `distance()`, so racers use `travelled`.
- The splash timer starts after the image is decoded (`precacheImage`).
  Otherwise slow phones never show it.
- Creature sprites keep their full square canvas: feet at about 91% of height.
- Windows hides extensions: check new assets for names like `baby.png.png`.

## Commands

```sh
flutter analyze && flutter test        # must both be clean before finishing
flutter build apk --release            # build/app/outputs/flutter-apk/app-release.apk
dart run flutter_launcher_icons        # after changing assets/images/icons/icon.jpeg
```

Tests are in `test/game_test.dart`. They preload images in `runAsync` and
include simulated careers that print race results, useful for balancing.
For visual checks, use a temporary golden test and delete it afterwards.
Emulator: `Medium_Phone_API_36.1` (wake the screen before taking screenshots).
The user's laptop is slow: do not start the emulator unless asked.
Ask before installing on the user's connected phone.

## Status (2026-12-18)

Done: everything in the game loop above, saving, splash, icons, release APK
(signed with the debug key). The new camera, track and physics were
checked with tests and rendered frames only, not yet on an emulator or phone.
iOS builds on GitHub Actions and installs from TestFlight (see "iOS build").

The user's own art: creatures, sleds 1 to 4 and rival sled, backdrop layers,
lighthouse, igloo, ice crystals, pine, house, hydrant, and for stage 2 car,
truck and cottage. Everything else in `env/`,
`obstacles/`, `pickups/` and `sled_5` is stand-in art from a script, to be
overwritten at the same paths.
The ramp is now drawn in code, so `obstacles/ramp.png` is unused.
`ART_GUIDE.md` is the checklist for it; `ART_REQUESTS.md` lists what helps most. Shrink oversized files when they arrive.

Stage 3 was built on 2026-12-16: checked with tests and rendered frames, not yet
on a phone. A frame takes about twice as long to prepare as in stage 1, so watch
the frame rate. All 16 pictures in `stage3/` are the user's art, made from
`needs/stage3/` by `tool/cut_stage3.py` (it holds a second version of most).

Done on 2026-12-18 (tests only, not yet on a phone): quicker steering,
settings screen with steering speed, per-stage art loading (about 20 MB less
in memory; all art together is about 65 MB unpacked), old rooms cleared,
`grow_surfers_game.dart` split into three files, cheaper stage 3 drawing
(fewer draw calls, fewer far snow rows). The new database rules
(`database.rules.json`) must be deployed for room creation to work.

Done on 2026-12-19 (tests and rendered frames, not yet on a phone):
characters and sleds to choose in races with friends; the sled follows the
finger instead of hold-to-steer. The new rules
(`look` up to 4, `sled`) must be deployed before this version is released.

Done on 2026-12-21 (tests and rendered frames, not yet on a phone):
Sled Surfers steering (floating stick, the sled turns and goes where it
points) and camera (sled in the middle, swings with the sled, follows jumps
in every stage, stronger speed zoom). The career simulations still lose the
first 3 to 5 runs in stages 1 and 2 and the first 2 in stage 3 (one stage 3
career loses its 2nd run by only 10 m). `*.xapk` and `*.apk` are
git-ignored: the Sled Surfers APK in the project folder must never be pushed.

Done on 2026-12-21 (tests and rendered frames with stand-in art, not yet on
a phone): stage 4 "Volcano Valley" for races with friends. The new rules
(`stage` up to 3) must be deployed before this version is released. Its art
is stand-in until the user makes the pictures in part B of
`STAGE4_VOLCANO_VALLEY.md` (then run `python tool/cut_stage4.py`).

Done on 2026-12-22 (tests and rendered frames with stand-in art, not yet on
a phone): stage 5 "Frost Junction" for races with friends. The new rules
(`stage` up to 4) must be deployed before this version is released. 5 new
pictures to make, see part B of `STAGE5_FROST_JUNCTION.md` (then run
`python tool/cut_stage5.py`).

Done on 2026-12-24 (tests and rendered frames, not yet on a phone): stage
6 "Shrine Canyon" for races with friends, with the user's 16 pictures, then
remade the same day as an exact copy of the user's level 9. The
friends menu shows the stage buttons in rows of three. The new rules
(`stage` up to 5) must be deployed before this version is released.

Next or open:

- **Music** for the menu and the race, with its own switch in settings.
  Must be original or properly licensed. Sound effects and vibration are
  done (see "Sound and vibration").
- **Tutorial for the first race.** Today only "Swipe up to jump, down to land" is shown.
  Teach in the first run, step by step, with short hints that wait for the
  player: pull back the slingshot, slide the finger to steer,
  swipe up to jump, swipe down to land, crystals and ramps give speed. Save
  that it was done, so it is shown once. Also consider letting the first
  race be easy to win, because losing the first runs on purpose may make new
  players quit.

- Name decided: "Grow Surfers". It is close to "Subway Surfers"; trademarks
  have not been checked. The character is still called Skritch.
- Final art: poses for Kid, Teen and Adult, see `ART_REQUESTS.md`.
- Missions, rewarded ads (2x coins, see the TODO in `game_over_overlay.dart`)
  and music.
- Before the store: a release signing key.

The character must stay an original design, only loosely inspired by Stitch.
Never use Disney assets or names in the game or store listing.

## Working with the user

Reply in simple, clear English. Say what was really tested and what was not.
