# Stage 5 "Frost Junction": plan and art

Built on 2026-12-22. It follows the shape of our level 8 (`assets/level_08/`):
a city start, two drops, a highway, a huge cliff and a valley with a railway.
Only the general shape is used: our own track code places everything
(`TrackManager._random`), not the positions in `objects.csv`.

# Part A: the stage

| | |
| --- | --- |
| Name | **STAGE 5, "Frost Junction"** (`RaceStage.junction`, index 4) |
| Where | Only races with friends (`friendsOnly`), like stage 4 |
| Length | **2400 m** |
| Rules | `stage` limit in `database.rules.json` is 4: **deploy before release** |

| # | Biome | Metres | What happens |
| --- | --- | --- | --- |
| 1 | `junctionStreet` | 0 - 380 | City street between tall buildings, parked cars, buses, lamps, hydrants. Ramp at 250 m. |
| 2 | `firstDrop` | 380 - 560 | Open snow. Big ramp at 410 m: 88 m flight, ground falls 30 m (first step down). |
| 3 | `pinePlateau` | 560 - 900 | Pine forest plateau with rocks, bumps, curves and ice. Ramp at 730 m. |
| 4 | `iceSteps` | 900 - 1060 | Narrow way between ice walls. Ramp at 930 m: 92 m flight, falls 34 m (second step). |
| 5 | `apartmentStreet` | 1060 - 1320 | Street between apartment blocks (salmon, green, grey), like level 8 at 2081 m: parked vans, cars, SUVs and buses, traffic lights, lamps, hydrants. Vans, cars and SUVs in the way. Ramp at 1190 m. |
| 6 | `highway` | 1320 - 1510 | Wide highway: buses, trucks and cars in the way, road bridges with trucks, lamps, fences. Ramp at 1390 m. |
| 7 | `campsite` | 1510 - 1640 | Cliff top with tents and campfires among pines. |
| 8 | `bigCliff` | 1640 - 1890 | The big cliff: ramp at 1640 m flies 200 m, ground falls 118 m. The city skyline shows below. |
| 9 | `railValley` | 1890 - 2400 | Valley between ice cliffs: houses, cabins, tents. Ramp at 2000 m. **Railway crossing at 2190 m** with signals and barriers. Finish at 2400 m. |

Code: `StageLayout.frostJunction` (`stage_layout.dart`), scenery in
`components/junction_scenery.dart`, the railway is drawn in
`track_background_component.dart` (`_renderRails`). Art group
`ArtGroup.junction`: the 5 new pictures below plus stage 3 art (buildings,
cars, bus, ice, lamps, round trees). A picture may be in two groups; it stays
loaded while one of them needs it.

Later, if wanted: a train that crosses at fixed race-clock times (like the
stage 4 snowball), moving traffic on the highway.

# Part B: art to make with Google Flow (for the user)

One object alone on a **plain flat grey background**, no ground shadow.
Save into `assets/images/needs/stage5/` with the exact name (any picture
type), then run `python tool/cut_stage5.py`. Until a picture arrives the
game shows a stand-in.

Start every prompt with this style line:
```
Low-poly 3D game asset, soft studio lighting, clean flat shading, snowy winter palette, mobile game style, no text, no logo.
```

| # | File | Size | Prompt (after the style line) |
| --- | --- | --- | --- |
| 1 | `tent.png` | 1024x1024 | One dome camping tent, blue, snow on top, door flap open, three-quarter front view. |
| 2 | `bonfire.png` | 1024x1024 | One small campfire: logs in a ring of stones, bright orange flames, a little snow round it. |
| 3 | `crossing_signal.png` | 512x1024 | One railway crossing post: tall white pole, a red and white crossbuck sign on top, two round red lights below it, front view. |
| 4 | `crossing_barrier.png` | 1024x256 | One railway barrier: short grey post on the left, a long red and white striped arm going to the right, flat side view, horizontal. |
| 5 | `cabin.png` | 1024x1024 | One small wooden log cabin with a snowy roof, warm lit windows, a door in the middle, seen from the front. |
| 6 | `van.png` | 1024x1024 | One blue delivery van, boxy, snow on the roof and bonnet, three-quarter front view from the front left, wheels visible. |
| 7 | `sedan.png` | 1024x1024 | One lilac four-door family car, snow on the roof and bonnet, three-quarter front view from the front left, wheels visible. |
| 8 | `suv.png` | 1024x1024 | One dark green SUV, tall and boxy, snow on the roof, three-quarter front view from the front left, wheels visible. |
| 9 | `city_bus.png` | 2048x1024 | One mint green city bus with a white roof stripe, big windows, snow on the roof, three-quarter front view from the front left, wheels visible. |
| 10 | `traffic_light.png` | 512x1024 | One traffic light on a grey pole: black box with red, yellow and green lights, a little snow on top, front view. |
| 11 | `facade_apartment_salmon.png` | 1024x1536 | Flat front view of a five-storey apartment block wall: salmon pink plaster, rows of dark windows, small balconies with black railings, snow on the ledges. Fills the whole picture, no sky, no ground, no perspective. |
| 12 | `facade_apartment_green.png` | 1024x1536 | Same as 11 but sage green plaster and white window frames. |
| 13 | `facade_apartment_grey.png` | 1024x1536 | Same as 11 but light grey concrete and blue-grey trims. |

Cars must all face the same way (front left), like the cars already in the
game. Facades 11 to 13 are wall textures: straight front view only.

Everything else in stage 5 is already in the game (stage 3 art, pines,
crystals, ramps).
