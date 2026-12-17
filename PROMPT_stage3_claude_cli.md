# Task: Build Stage 3 "Snow City", gameplay and map style copied from the reference video

Same project and stack as before (Dart, Flutter 3.35.4, Flame 1.35.1, Flutter widgets for HUD,
ValueNotifier, shared_preferences, Lilita One, `tool/make_art.py`, `test/game_test.dart`). Do not change the stack.
Build on the pseudo-3D track/camera system from the previous task. Reuse it; do not write a second renderer.

Reference images: `docs/reference/map3_*.jpg` (frames from the Stage 3 reference video).
- `map3_sheet.jpg`: one frame per second for the whole run (read left→right, top row then bottom row).
- `map3_burst1.jpg`: forest → ice canyon → small town, first jumps.
- `map3_burst2.jpg`: big cliff jump over the city (the key moment of this stage).
- `map3_big1.jpg`, `map3_big2.jpg`: town and downtown street, full size.
Open them once at the start, then work from this document.

Start by reading how stages/levels work in our code today (if there is no stage system, create a
small one). Write a plan of 15 lines max, then do the phases below. Run `flutter analyze` and
`flutter test` after each phase. Keep the game playable after every phase.

---

## What the reference Stage 3 looks like

### Mood and style
- Low-poly 3D look, soft light, **overcast stormy sky** (grey-blue clouds, darker at the top,
  lighter near the horizon). Cold, slightly desaturated palette, compared with the bright blue sky of stage 1.
- Light, steady snowfall, plus **distance fog**: far objects fade toward a light grey-blue.
- Big grey rocky mountains and **tall ice cliffs** frame the background.
- Bright accent colours on the buildings (red brick, pink, yellow, teal, blue glass) stand out against the white snow.

### The route: a descent through themed sections (~2.3 km)
The run tells a story, going from the mountains down into the city:
1. **City start (0–450 m)**: wide snowy avenue between glass skyscrapers and colourful
   apartment blocks, with cars buried in snow on the sides.
2. **Open slope + forest (450–800 m)**: wide white field, round snow-covered low-poly trees,
   dark pines on the far ridge, a few rocks.
3. **Ice canyon (800–950 m)**: tall pale-blue ice walls on both sides, snowy bushes and rocks along the edges,
   track narrows a bit, small jumps (air time counter shows up here).
4. **Small town (950–1200 m)**: wooden "STATION" building, shops, picket fences, colourful
   low houses lining the track, pink and yellow kicker ramps, a highway / overpass with
   parked trucks on one side.
5. **Mountain edge (1200–1500 m)**: houses on a ledge, big drop opening ahead, yellow ramp at the edge.
6. **THE BIG CLIFF JUMP (1500–1750 m)**: launch off the ramp, then a very long fall (air time 200–300) down a slope
   full of snowy trees and rocks, with the **whole downtown visible below**: a canyon of
   skyscrapers between ice cliffs. The player becomes tiny on screen and the camera keeps the landing area in view.
7. **Downtown streets (1750 m → finish)**: track = snowy street between tall buildings (a corridor),
   parked cars/buses/trucks and fire hydrants on the sides, occasional ramps, finish line.

### Gameplay and camera specific to this stage
- **High chase camera**, the player is small (~8–12% of screen width) and sits around 45–60% height. Lots of track visible ahead.
- **Long air time is the main fun.** Drops are much bigger than in stage 1: the track can fall away steeply, and
  the camera must show the landing zone below while the player is airborne.
- **Track width changes a lot**: very wide open fields, then narrow streets/canyons.
- **Walls in streets and in the canyon**: building facades / ice walls act like the side banks from the previous task.
  Hitting them pushes you back and slows you down, but never kills you.
- **Obstacles**: rocks, trees, parked cars, buses, hydrants. Hitting one = wobble + slowdown.
- **Ramps**: yellow striped kickers, and pink "box" kickers in the town.
- **Snow trail**: the blue rut behind the sled is very visible on this map; keep it.
- **HUD in the reference**: distance, air time + coin, vertical progress bar with a % bubble.
  Keep our current HUD, and just make sure air time and the progress bar work on this stage.

---

## Implementation

### Phase 0: art list FIRST (before writing code)
Read the Art rule at the bottom and write `ART_REQUESTS_STAGE3.md` right away, so I can generate the
images while you code. Then continue with placeholders (simple coloured shapes from `tool/make_art.py`).
When I drop the real files in `assets/`, they must work with no code change (same file names and sizes).

### Phase 1: Stage system + Stage 3 config
- A `StageTheme` data class: sky gradient colours, fog colour + fog start/end depth, snow
  particle density, snow surface colours (2 shades), bank/wall style, background layers, prop
  sets per section, music/sfx keys if they exist.
- A `StageLayout` (list of sections with length in meters, piece mix, width range, prop set,
  obstacle density). Stage 3 follows the 7 sections above **in a fixed order** (designed course, not random),
  but small details inside each section can use a seeded random.
- Stage select/unlock: Stage 3 unlocks after stage 2 (or whatever rule we have), saved in shared_preferences.

### Phase 2: Renderer additions (in the existing pseudo-3D renderer)
- **Distance fog**: blend segment and sprite colours toward the fog colour by depth (for sprites use a
  `ColorFilter` / overlay with opacity by depth). This alone gives most of the reference look.
- **Big drops**: allow steep negative segment `y` changes, clip correctly behind crests, and render the far
  lower area (the city below) as visible when the camera is on a ledge.
- **Air camera**: while airborne, the camera lags behind and tilts down, so the landing area stays on screen;
  smoothly come back to normal after landing. Add a slight zoom-out (FOV up) during long air time.
- **Corridor walls**: dense rows of building-facade sprites placed at the track edges (alternate facade images
  and colours, vary heights) so streets read as canyons between buildings. Same system for ice walls in section 3.
- **Background layers for this stage**: far mountains + ice cliffs layer, mid skyline layer (skyscrapers),
  with horizontal parallax on curves and vertical shift on hills/drops.

### Phase 3: Gameplay
- Physics tuning for this stage: allow higher top speed on long downhill parts, longer air time.
  Air time coins scale with air time.
- Walls: push back + slowdown, no death. Obstacles: wobble + slowdown.
- Place ramps at the right spots, plus the big cliff ramp at ~1500 m. Make sure every big jump has a
  safe landing (test it: no landing inside a building or off the track).
- Finish line + results screen, reusing the existing flow.

### Phase 4: Tests and performance
- Tests: stage layout is deterministic, section order/length is right, no unlandable jump,
  fog factor math, unlock saved and loaded.
- 60 FPS on a mid-range phone: lots of buildings = cull hard, cap sprites per frame,
  reuse Paint/Path objects, no allocations in `render`.

---

## Art rule (IMPORTANT: save tokens)
**Never generate images yourself** (no image scripts, no big SVG/pixel code). Only tiny placeholder
shapes in `tool/make_art.py`. Track, banks, fog, ice surface, trail, sky gradient and particles are drawn in code.

For EVERY image the stage needs, write it in `ART_REQUESTS_STAGE3.md` with:
1. File name + path in `assets/`
2. Exact pixel size, PNG, transparent background yes/no
3. View angle (all props: **seen from behind/above, ~30° down, slightly from the front**, like a chase camera)
4. Where it's used in the game (section number)
5. **A ready-to-paste image-generation prompt**, one per image, each fully self-contained (repeat the
   style line in every prompt, because I paste them one by one)

Use this style line at the start of every prompt:
`Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, isolated on transparent background, no text, no logo, no shadow on the ground.`
(For background layers, replace the last part with "seamless horizontally tileable, no transparent background" or say which parts are transparent.)

Group the list by priority (must-have first) and keep it short: reuse one image with tints/flips
where possible instead of asking for variants. Expected list (adjust if needed):
- Must-have: `bg_stage3_sky_mountains.png` (tileable, mountains + ice cliffs), `bg_stage3_skyline.png` (tileable
  skyscraper skyline, transparent sky), building facades x4 (glass tower, red brick block, pink block,
  yellow shop), small town houses x3 (one is the wooden "STATION" building: ask for the sign blank, I'll add text in code),
  snowy round tree, snowy rock, parked car buried in snow (tint in code for colours), bus, ice wall chunk.
- Nice-to-have: truck, fire hydrant, picket fence piece, pink box ramp, overpass piece, street lamp.

At the end, give me a short summary: what changed, files touched, tuning values, and remind me which
images from `ART_REQUESTS_STAGE3.md` are still placeholders.
