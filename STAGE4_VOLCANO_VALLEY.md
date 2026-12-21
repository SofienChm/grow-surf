# Stage 4 "Volcano Valley": a new map for races with friends

Written 2026-12-21. Part A says what the stage is and how it is built (it
is built). Part B is the art for the user to make with Google Flow.

The stage is our own design. Only general ideas came from sled games in
general (a volcano valley, a rolling snowball, jumps, bridges); the order,
the sections and the special moments are ours. Never copy anything (files,
levels, pictures, sounds) out of another game's APK into this project.

---

# Part A: the stage

## 0. Decisions

| | |
| --- | --- |
| Name | **STAGE 4, "Volcano Valley"** (`RaceStage.volcano`, index 3) |
| Where | **Only in races with friends** (rooms and PRACTICE WITH BOTS), `RaceStage.friendsOnly`. Not on the home menu, no coins, nothing saved. In the solo game it would need its own saved profile and rival. |
| Length | **2000 m** |
| Feel | A snowy valley between volcanoes: dark rock, glowing lava, birch woods, a gully, a crater rim and a lantern canyon. Very different from stages 1 to 3. |
| Camera / steering | The same as the other stages. |

## 1. The way down (`StageLayout.volcanoValley`)

| # | Biome | Metres | What happens |
| --- | --- | --- | --- |
| 1 | `ashField` | 0 - 230 | Wide easy start, birches, hot springs and fences, small volcanoes further out. A kicker at 170 m. |
| 2 | `lavaRiver` | 230 - 400 | **Jump over the lava river**: a wide planned ramp at 270 m flies 78 m. The lava lies in the dip under the flight (286 - 330 m). A sled that misses the ramp or dives early lands in it: full stumble and a small hop. |
| 3 | `basaltWoods` | 400 - 760 | Birch woods with basalt and mossy rocks, curves, bumps and ice. One ramp. |
| 4 | `snowballGully` | 760 - 1080 | Narrow walled gully of basalt. **The giant snowball** rolls out of a side gully here (see 2). Few obstacles. |
| 5 | `craterRim` | 1080 - 1330 | **Climb** to the crater rim (grade +0.05), then the big air: a ramp at 1230 m flies 115 m. |
| 6 | `lanternCanyon` | 1330 - 1720 | Walled canyon down. **Lantern bridges** high over the way every 110 to 130 m, **lava columns**, **3 boost pads**, two small ramps. |
| 7 | `hotSprings` | 1720 - 2000 | Open basin with hot springs and lantern posts, finish. |

## 2. The giant snowball (our own twist)

It does not chase the racers from the start. It rolls out of a side gully
into the snowball gully **19 s after GO**, at 780 m, at a steady **30 km/h**,
slower than the sleds. So most racers catch up with it in the narrow gully
and must get past it while it weaves from side to side. At 1066 m it turns
into the wall and smashes (snow chunks, crunch sound, vibration nearby).

- The same on every phone: its place comes only from the race clock
  (`GrowSurfersGame.raceSeconds`, the server clock in a room) and one number
  from the track's seed (`TrackManager.snowballPhase`). See `SnowballPath`.
- Each phone checks only its own player (`GiantSnowballComponent`). A hit
  is a full stumble and a push aside; it cannot be jumped. Bots and friends
  pass through it.
- A low rumble (`Sfx.rumble`) is heard while it is within 80 m.
- All numbers are in `GameTuning` (`snowball...`). In the test runs a good
  player meets it in the gully; slower ones may only see it smash.

## 3. Other new things

- **Lava river**: `StageSection.lava`, drawn on the snow in code
  (`TrackBackgroundComponent._renderLava`), hurts in `PlayerComponent._touchLava`.
- **Boost pads**: `BoostPadComponent`, drawn in code, arrows light up in
  turn. Give a ramp's boost without a jump. Placed by `TrackManager._planPads`
  with the track's random numbers, never in a ramp's run-up or landing.
- **Lantern bridges**: a flat picture over the whole canyon, 8 m above the
  snow (`GameTuning.bridgeHeight`), no collision.
- **Obstacles**: `basalt`, `lavaColumn`, `mossRock`.
- **Scenery**: `components/volcano_scenery.dart`; the gully and canyon walls
  are boxes like the stage 3 walls.
- **Theme**: `StageTheme._volcano`: blue sky with warm haze, light blue fog,
  far view like stage 3, the camera follows jumps.
- **Bots** in practice: `GameTuning.standInVolcanoKmh` = `[-14, -11, -8]`.

## 4. Not done (ideas for later)

- Steam over the hot springs and volcanoes, lava fountains and embers.
- Orange glow on the snow beside the lava columns.
- A stage 4 picture in the friends menu (its stage buttons have no pictures).

## 5. Before releasing

- **Deploy the database rules** (`stage` up to 3):
  `firebase deploy --only database --project grow-surfers`. Without it the
  host cannot pick stage 4.
- Phones with an older app read stage index 3 as stage 3 (unknown indexes
  are clamped to the last stage they know), so they would race on another
  track. Everyone in a room should update first.
- Try it on a phone: snowball timing, the lava jump, the climb, the frame
  rate (it draws as far as stage 3).

---

# Part B: art to make with Google Flow (for the user)

**How to use:** paste each prompt alone into Google Flow (image
generation). Save the result with the given file name into
`assets/images/needs/stage4/`. Then ask Claude Code to run
`python tool/cut_stage4.py`, which removes the grey background, trims and
makes the small game files in `assets/images/stage4/`.

- Any size with the same shape (width to height) works. Bigger is fine.
- Objects: one object alone, on a **plain flat grey background**, no
  shadow on the ground. The tool cuts the grey away.
- "Flat front view" pictures are wall textures: the game builds 3D boxes
  from them, so they must have no perspective.
- Backgrounds (1, 2): the left and right edges must fit together.
- Until a picture arrives the game uses a simple stand-in, so the stage
  works without any art.

## Must have

### 1. `bg_stage4_volcanoes.png`
- Size: 2048 x 512. Background: plain light blue sky above the mountains.
- View: straight ahead. Used: far background, all sections.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, wide seamless horizontally tileable panorama, no text, no logo. A range of snow-covered mountains seen straight from the front, with two big volcanoes: dark rocky cones with snow on their sides, thin orange lava streams near the top and soft grey smoke rising from the craters. The mountains fill the lower 80 percent and touch the bottom edge everywhere. Plain flat light blue sky above. Left and right edges fit together.
```

### 2. `bg_stage4_woods.png`
- Size: 2048 x 256. Background: plain light blue above the trees.
- View: straight ahead. Used: near background, all sections.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, wide seamless horizontally tileable strip, no text, no logo. A long low line of snowy hills seen straight from the front, covered with white birch trees and a few dark rocks, slightly hazy like a little far away. The hills touch the bottom edge everywhere. Plain flat light blue sky above. Left and right edges fit together.
```

### 3. `volcano_small.png`
- Size: 1024 x 768. Object on plain grey.
- View: from behind and above like a chase camera, about 30 degrees down.
- Used: beside the open parts of the valley.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, one object isolated on a plain flat grey background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down. A small volcano cone of dark faceted rock, patches of snow on its lower slopes, a glowing orange lava crater on top with a little orange lava running down one side, a puff of grey smoke above.
```

### 4. `basalt.png`
- Size: 512 x 512. Object on plain grey. View: chase camera, 30 degrees down.
- Used: obstacle and scenery in most sections.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, one object isolated on a plain flat grey background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down. A cluster of three dark grey hexagonal basalt rock columns of different heights, flat tops covered with white snow.
```

### 5. `lava_column.png`
- Size: 384 x 640. Object on plain grey. View: chase camera, 30 degrees down.
- Used: obstacle in the lantern canyon.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, one object isolated on a plain flat grey background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down. One tall pillar of black volcanic rock with bright glowing orange and yellow cracks running through it, a small glowing top, a little snow at its foot.
```

### 6. `moss_rock.png`
- Size: 512 x 400. Object on plain grey. View: chase camera, 30 degrees down.
- Used: obstacle and scenery, most sections.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, one object isolated on a plain flat grey background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down. A low pile of three rounded grey boulders with green moss on their sides and white snow on top.
```

### 7. `birch.png`
- Size: 448 x 768. Object on plain grey. View: chase camera, 30 degrees down.
- Used: scenery, most sections (the only tree).
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, one object isolated on a plain flat grey background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down. One slim birch tree with a white trunk with black marks, a light yellow-green crown made of chunky low-poly blobs, snow resting on the top of the crown.
```

### 8. `wall_basalt.png`
- Size: 512 x 768. **Filled edge to edge, no background.** View: flat front view.
- Used: walls of the snowball gully.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, the picture is filled completely from edge to edge, no background, no text, no logo. Flat, straight front view of a rock wall, like a game texture: no perspective, no sky, no ground. Tall dark grey basalt columns side by side, small ledges with snow, a few thin glowing orange cracks near the bottom.
```

### 9. `wall_vines.png`
- Size: 512 x 768. **Filled edge to edge, no background.** View: flat front view.
- Used: walls of the lantern canyon.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, the picture is filled completely from edge to edge, no background, no text, no logo. Flat, straight front view of a rock wall, like a game texture: no perspective, no sky, no ground. Grey-brown cliff rock covered with hanging green climbing vines and small leaves, snow on the ledges, darker at the bottom.
```

### 10. `bridge_lanterns.png`
- Size: 1024 x 320. Object on plain grey. View: flat side view, no perspective.
- Used: bridges over the lantern canyon.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, one object isolated on a plain flat grey background, no text, no logo. Flat, straight side view of a long wooden footbridge, like a game texture, no perspective: brown planks with thin rope railings, snow on top of the planks, five round red and orange paper lanterns hanging below the bridge, glowing warm. The bridge goes from the left edge to the right edge.
```

### 11. `giant_snowball.png`
- Size: 768 x 768. Object on plain grey. View: chase camera, 30 degrees down.
- Used: the rolling snowball in the gully.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, one object isolated on a plain flat grey background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down. One huge round snowball made of packed lumpy snow, with a few dark stones, broken branches and a bit of wooden fence stuck in it, loose snow flying off its sides.
```

## Nice to have (the stage works without them)

### 12. `lantern_post.png`
- Size: 256 x 768. Object on plain grey. View: chase camera, 30 degrees down.
- Used: the hot springs at the finish.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, one object isolated on a plain flat grey background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down. One tall wooden post with a short arm at the top and one round red paper lantern hanging from it, glowing warm orange, a little snow on the top of the post.
```

### 13. `hot_spring.png`
- Size: 768 x 512. Object on plain grey. View: chase camera, 30 degrees down.
- Used: the ash field and the hot springs.
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy volcanic valley palette with white snow, charcoal grey rock and glowing orange lava accents, mobile game style, one object isolated on a plain flat grey background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down. A small round hot-spring pool with turquoise water, a ring of grey stones with snow on them, a little stone fountain in the middle and soft white steam rising.
```

## Not needed

- Snow, ice, ramps, boost pads, lava glow on the snow, steam, embers, the
  snowball smash, sky and fog: drawn in code.
- Clouds, finish gate, crystals, snowdrift, fence: the existing files are
  used again (clouds tinted warmer).
- Characters and sleds: the friends characters as now.
