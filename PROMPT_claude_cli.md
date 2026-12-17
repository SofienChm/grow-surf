# Task: Rework camera, track and character animation to match the reference game

You are working on our Flutter/Flame sled racing game (2.5D, mobile portrait).
Stack (do NOT change it): Dart, Flutter 3.35.4, Flame 1.35.1, Flutter widgets for menus/HUD,
ValueNotifier for state, shared_preferences for saves, font Lilita One, stand-in art from
`tool/make_art.py`, tests in `test/game_test.dart`.

Reference images are in `docs/reference/` (contact sheets extracted from two screen recordings):
- `insp_*.jpg` = the INSPIRATION game (target feel). Look at `insp_sheet.jpg`, `insp_turn.jpg`, `insp_hill.jpg`, `insp_start.jpg`, `insp_big.jpg`.
- `our_*.jpg` = OUR current game. Look at `our_sheet.jpg`, `our_burst.jpg`.
Open these images once at the start, then work from this document. Do not re-open them repeatedly.

Before coding: read the existing game code (camera, track/road, player, obstacles, background, HUD),
then write a short plan (max 15 lines) and start. Work in the phases below, run `flutter analyze`
and `flutter test` at the end of each phase, and keep the game playable after every phase.

---

## What is wrong today (observed in our video)

1. **Camera is fixed.** The background (ice arch, lighthouses, clouds) never moves: same position
   in every frame for 20+ seconds. The horizon is locked at ~38% from the top. The road always
   converges to the same vanishing point. It feels like a treadmill, not a descent.
2. **Character is too big and too low.** It takes ~28% of screen width and sits at ~70% height,
   so it hides the track and you can't see what's coming.
3. **The track is a flat straight road.** Flat white plane with ski lines, props on the sides,
   items spread in lanes. No hills, no real curves, no banks, no ice, no ramps. Speed shows
   15–29 km/h and feels slow.
4. **Character sprite is frozen.** Same pose in every frame; only a jump scale. No lean when
   steering, no bounce, no reaction to landing or hitting things.

## What the inspiration does (target)

### Camera
- Chase camera **behind and above** the player, looking down the slope (pitch ~25–35°).
- Horizon at **~22–28% from the top**. Player sits around **45–55% screen height** and is
  **small (~12–15% of screen width)**. The lower half of the screen shows the track right behind/under
  the player, including the groove the sled leaves in the snow.
- **The camera follows the track**: on curves the whole world swings (yaw), so background and
  scenery slide sideways. The player does not slide across a fixed straight road.
- **Follows terrain**: going over a crest the horizon drops and the view tips down; at the bottom of a dip
  the horizon rises. When the player jumps, the camera does NOT jump with it: the player rises
  on screen and gets a little smaller, and the blob shadow stays on the ground far below.
- **Smoothing / lag**: camera position and rotation lerp toward the target (feel ~0.15–0.25 s lag),
  never rigidly glued.
- **Speed feel**: FOV widens a bit with speed; white radial speed lines from screen edges at
  high speed / boost; light falling snow particles always.
- Small camera shake on hard landing and on collision.
- Start sequence: camera close behind the sled (slingshot/rope launch), then pulls back to the
  normal chase distance over ~1 s as the run starts.

### Track (piste)
- Not lanes. It is a **wide open slope with free analog steering** (joystick / drag), variable width.
- **Continuous curves** left/right (gentle and sharp), sometimes S-bends.
- **Hills and dips** (rolling snow dunes): going downhill gains speed, uphill loses speed.
  Speed is momentum based (in the video it goes from ~90 to ~40 km/h depending on terrain).
- **Raised snow banks / half-pipe edges** on the sides instead of a flat edge: steering into
  them rides up the wall a little and pushes the player back to the center.
- **Ice patches**: darker, glossy blue sections (cracks texture) = less friction, faster, less grip.
- **Ramps** (yellow/orange striped kickers) that launch into air. Air time counter + coins for air time.
- Snow groove/trail: a darker blue rut behind the sled on the snow (fade out over ~1–2 s).
- Scenery placed **along the track in world space** (trees, lighthouses, windmills, igloos,
  rocks, gift boxes, snowmen) so it moves past as we go, and big landmarks far away that
  shift with curves.
- Sections/biomes change every few hundred meters (forest → lighthouses/windmills → igloos/ice crystals).

### Character
- Leans/banks into turns (rotate sprite ±10–20° plus a small sideways offset).
- Constant small life: bounce/bob on bumps, tiny squash & stretch, sled vibration at high speed.
- Air: spin/flip slightly, arms out, then landing squash + snow puff.
- Snow spray particles from the sled runners, stronger on turns; flame/trail particles on boost.
- Hit reaction: wobble + flash, short slowdown.

---

## Implementation plan (2.5D inside Flame — do not switch to a 3D engine)

### Phase 1 — Pseudo-3D track and camera
Implement a segment-based pseudo-3D road renderer (classic "OutRun-style" projection):
- Track = list of segments (e.g. 200 world units each). Each segment has `curve` (dx),
  `y` (height, for hills), `width`, `surface` (snow / ice), plus attached props/pickups.
- Build the track from piece helpers: `addStraight(n)`, `addCurve(n, strength)`,
  `addHill(n, height)`, `addSCurve()`, `addIcePatch(n)`, `addRamp()`. Generate procedurally
  and endlessly with a seed, mixing pieces by difficulty/distance.
- Camera: `cameraHeight`, `cameraDepth` (from FOV), `cameraZ` behind player. Project each
  segment edge to screen, draw back-to-front with `Canvas.drawPath` polygons:
  snow surface (alternate 2 subtle shades for motion), ice surface, and **side bank polygons**
  (raised edges, slightly darker/shaded) so it looks like a half-pipe.
- Curves: accumulate dx per segment so the road bends; apply centrifugal push on the player.
- Hills: use segment `y` in projection; clip segments hidden behind crests (maxY clip).
- Place horizon/camera so horizon is ~25% from top and player is ~50% height, ~13% width.
- Camera smoothing (lerp position + a small roll toward steering direction, max ~4°).
- Background: horizontal parallax driven by accumulated curve (layers move at different
  rates), vertical shift driven by hill slope. Keep it in layers: sky, far mountains/arch, mid scenery.
- Ground scenery and obstacles become sprites anchored to segments, scaled by projection,
  drawn back-to-front with the road, culled when off screen.
- Keep collisions in **track space** (segment index + x offset), not screen space.

### Phase 2 — Physics and track features
- Momentum: acceleration from slope, friction by surface (ice lower), air drag, steering grip by surface.
- Display speed in a believable range (~40–100 km/h).
- Banks: steering into an edge raises the player a little and pushes back; hitting it too
  hard slows you down.
- Ramps → airborne state with vertical velocity + gravity; blob shadow stays on track surface;
  air time counter + coins. Landing: squash, snow puff, camera shake.
- Snow groove trail behind the sled drawn as projected quads on the track.
- Speed lines overlay + FOV kick when speed > threshold or boosting.

### Phase 3 — Character animation (procedural first, no new art needed)
Using the current sprite:
- Lean: rotate by steering input (smoothed), small x offset.
- Bob: sin-based vertical offset tied to speed + random bump impulses on terrain changes.
- Squash/stretch on landing and on jump take-off.
- Air: slight rotation spin, then auto-level before landing.
- Particles: snow spray (Flame `ParticleSystemComponent`) from runners, more on turns and ice;
  puff on landing; boost trail.
- Hit: wobble + white flash + short slowdown.
If the current art is one single image, split the scarf (or another element) into a separate
layer in `tool/make_art.py` placeholder art so it can flutter with speed.

### Phase 4 — Polish and tests
- Start sequence (close camera → pull back).
- Tune numbers in one config file (`game_tuning.dart`): camera height, depth/FOV, lag, horizon, player screen Y/size,
  segment length, speeds, friction per surface, bank stiffness, gravity.
- Add tests in `test/game_test.dart` for: segment projection math, track generator
  (deterministic with seed, no impossible sections), physics (ice faster than snow, uphill slows),
  airborne/landing state transitions.
- Check 60 FPS on a mid-range phone: limit draw distance (~150–250 segments), cull props, reuse Paths/Paints, no allocations per frame.

---

## Art rule (IMPORTANT: save tokens)
**Do not generate images yourself** (no long SVG/pixel code, no image-generation scripts
beyond small placeholder tweaks in `tool/make_art.py`). The track, banks, ice, ramps, trail and
speed lines must be drawn procedurally in code, so they need no images.

If you decide new art is needed, **stop and write `ART_REQUESTS.md`** with, for each image:
file name, exact pixel size, transparent background or not, camera angle (back view, slightly from above),
number of frames and their order, and a ready-to-paste image-generation prompt in the same cartoon
style as the current character. Use placeholders until I add the files. Expected candidates:
1. `player_sheet.png`: character on sled, back view slightly from above, frames: idle x4 (bob),
   lean_left, lean_right, air, land(squash), hit, boost. Same canvas size per frame, transparent.
2. `bg_far.png`, `bg_mid.png`: horizontally tileable panoramic layers (≥3× screen width) for parallax.
3. Scenery sprites (only if the existing ones don't work at small sizes): tree, lighthouse, windmill, igloo, ramp sign.

When done, give me a short summary: what changed, files touched, tuning values to tweak, and the ART_REQUESTS list (if any).
