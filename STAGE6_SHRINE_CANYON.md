# Stage 6 "Shrine Canyon"

Races with friends only (`RaceStage.shrine`, index 5 in rooms), 3850 m.
Since 2026-12-24 it is the user's own Unity level 9 (`assets/level_09/`),
as exactly as this 2.5D game allows (the user asked for this and confirmed
that level 9 is their own project). The first version (2400 m, only the
general shape) was replaced.

## How it is made

`python tool/make_stage6_level.py` writes `lib/game/shrine_level.dart`
from level 9:

- **Heights**: read from the chart in `overview.png`, every 10 m. Steps
  steeper than the sled physics rides (-0.85 m per metre) are made a few
  metres longer; every flat part keeps its height (within 4.5 m).
- **Things**: every object of `objects.csv` within 70 m of the middle, at
  its own distance and sideways place. Stacked crates are one stack. Ice
  cliffs, icicles, magnets and the temple bases are left out (the walls
  and other pictures stand for them). Cave rock that hangs 15 m or more
  over the way becomes a rock arch over it.

The game (`Course._buildFromHeights`) follows those heights on a straight
way with one width (`StageLayout.shrineHalfWidth`). Level 9's way is 16 m
from the middle to the edge; `Course.levelLateral` scales sideways places
to fit, and squeezes the space beyond the edge (`outsideShare`), because
Unity's camera sees much further to the sides.

- Inside the way: obstacles at their place (`TrackManager.levelObstacle`),
  coins become crystals. Nothing is added at random. The one ramp is level
  9's pink ramp at 1091 m.
- Outside: scenery at its place, 1.6 times bigger, up to the walls of ice
  or cave rock of each part (`shrine_scenery.dart`).

## The parts (`StageLayout.shrineCanyon`)

| Biome | Metres | Level 9 |
| --- | --- | --- |
| `goldenStart` | 0 - 400 | Golden trees and gravestones, ice cliffs |
| `rockCave` | 400 - 900 | Rock arches, statues, stalagmites, two steps down |
| `crateCanyon` | 900 - 1300 | Crates, pink ramp; well and barriers at 1320 m |
| `graveSteps` | 1300 - 1850 | Gravestones and snow piles, steps down |
| `village` | 1850 - 2100 | Houses (stage 5's cabin picture), trees, a well |
| `iceCave` | 2100 - 2700 | Cave arches, statues, gravestones |
| `goldenDescent` | 2700 - 3250 | The long descent through golden trees |
| `templeApproach` | 3250 - 3850 | Lions, bowls (braziers), two temple gates (3429 m, 3538 m) |

Practice bots ride at -3, -1 and +1 km/h (`standInShrineKmh`): on this long
way the usual gaps left them more than 20 s behind.

What it cannot copy: the 3D rock overhangs and icicles (only arches), the
Unity camera, and the exact look of the 3D models (the user's Flow
pictures stand for them).

The database rules allow `stage` up to 5 (deployed on 2026-12-24).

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
