# Stage 6 "Shrine Canyon"

Races with friends only (`RaceStage.shrine`, index 5 in rooms), 2400 m.
Added 2026-12-24. It follows the general shape of the user's level 9
(`assets/level_09/`): high start in an ice canyon, a long flat stretch,
steps down into an ice cave, golden woods, a long descent, a flat finish at
a temple. Only the shape is used: nothing is placed from `objects.csv`. Our
own track code places everything.

## The way down (`StageLayout.shrineCanyon`)

| # | Biome | Metres | What happens |
| --- | --- | --- | --- |
| 1 | `crateCanyon` | 0 - 360 | Narrow canyon between ice cliffs, crate stacks in the way. Small ramp at 240 m. |
| 2 | `graveField` | 360 - 700 | Wide, nearly flat field of gravestones, wells and braziers, golden trees. Ramp at 540 m. |
| 3 | `caveDrop` | 700 - 1000 | Two big jumps down (at 730 m and 870 m), stalagmites. |
| 4 | `iceCave` | 1000 - 1400 | Walls of dark cave rock, 5 rock arches over the way (the first is the way in), spirit statues and stalagmites. No ramps. |
| 5 | `goldenWoods` | 1400 - 1800 | Golden trees close to the way (some in it), gravestones, ice. Ramp at 1600 m. |
| 6 | `longDescent` | 1800 - 2060 | Steep, with a big jump at 1860 m. |
| 7 | `templeApproach` | 2060 - 2400 | Guardian lions and braziers line the way, two temple gates over it (2090 m, 2290 m), finish. |

Obstacles: `crateStack`, `gravestone`, `stalagmite`, `brazier` and
`goldenTree` (big: only its trunk is in the way, too high to jump), plus
snowdrifts and snowmen. A crate stack stands behind each small ramp.

The cave arches and temple gates (`_PropKind.caveArch`, `templeGate`) are
one picture over the whole way, like the lantern bridges of stage 4, but
standing on the snow. Their width comes from the share of the picture
between the pillars (`_archOpening`, `_gateOpening` in
`shrine_scenery.dart`); they are drawn lower than the picture's shape
(`tall`).

The database rules allow `stage` up to 5: **deploy them before releasing
this version** (`firebase deploy --only database --project grow-surfers`).

# Part B: the art

All 16 pictures are the user's (Google Flow), in
`assets/images/needs/stage6/`. `python tool/cut_stage6.py` makes
`assets/images/stage6/`. It finds each picture by the start of the name
Flow gave it (or by our own name, below), cuts the grey background and
Flow's grey ground shadow, and clears the floor drawn inside the cave arch.
To replace a picture, drop the new one in with our name (any picture type)
and run the tool again.

| Our name | Use |
| --- | --- |
| `bg_stage6_peaks` | Far backdrop (2048 x 512, plain sky above) |
| `bg_stage6_goldwoods` | Near backdrop (2048 x 256, plain sky above) |
| `wall_ice_cliff` | Flat front view: canyon walls and far cliffs |
| `wall_cave_rock` | Flat front view: cave walls |
| `cave_arch` | Over the way in the cave |
| `temple_gate` | Over the way before the finish |
| `crate_stack`, `gravestone`, `stalagmite`, `brazier`, `golden_tree` | Obstacles and scenery |
| `spirit_statue`, `snow_pile`, `guardian_lion`, `well`, `signpost` | Scenery only |

The prompts used (put the style line first):

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, frozen fantasy canyon palette with white snow, icy teal-blue rock, warm gold and deep red accents, mobile game style, no text, no logo.
```

Objects: one object alone on a plain flat grey background. Walls: flat
front view, no perspective, seamless left to right. Backdrops: left and
right edges fit together.
