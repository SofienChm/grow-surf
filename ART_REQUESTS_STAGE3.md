# Art requests for stage 3, "Snow City"

**Status 2026-12-16: all 16 pictures have arrived and are in the game.** The originals are in
`assets/images/needs/stage3/`; `python tool/cut_stage3.py` makes the game files from them.

All files go into `assets/images/stage3/`. To change one, replace the file with the same name
and build the game again: no code change.

- PNG. Other sizes also work if the **shape** (width to height) stays the same.
  Please keep files under about 500 KB.
- Empty margins do not matter, except for the two backgrounds.
- **Flat front views are on purpose.** The game builds real 3D boxes from the
  `facade_`, `ice_wall` and `overpass` pictures, so that streets look right from
  inside and from above in the cliff jump. A picture in perspective would look crooked.
- Sections: 1 city start, 2 slope and forest, 3 ice canyon, 4 small town,
  5 mountain edge, 6 cliff jump, 7 downtown.
- Paste each prompt alone; it is complete.

## Must have

### 1. `assets/images/stage3/bg_stage3_sky_mountains.png`

- Size: 2048 x 512 px PNG. Transparent: Yes, above the mountains.
- View: Straight ahead.
- Used in section: All sections, far background.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, seamless horizontally tileable, transparent above the mountains, no text, no logo. Wide panorama of big grey rocky mountains with snow on them, and tall pale-blue ice cliffs in front, soft and hazy, seen straight from the front. The mountains fill the lower 80 percent and reach the bottom edge everywhere. Left and right edges fit together.
```

### 2. `assets/images/stage3/bg_stage3_skyline.png`

- Size: 2048 x 512 px PNG. Transparent: Yes, above the buildings.
- View: Straight ahead.
- Used in section: 1, 5, 6, 7, behind the real buildings.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, seamless horizontally tileable, transparent sky above the buildings, no text, no logo. Wide skyline of many modern skyscrapers of different heights, pale grey-blue and hazy like far away, a few blue glass towers, seen straight from the front. The buildings reach the bottom edge everywhere. Left and right edges fit together.
```

### 3. `assets/images/stage3/facade_glass.png`

- Size: 512 x 1280 px PNG. Transparent: No.
- View: Flat front view.
- Used in section: 1, 7.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, the picture is filled completely from edge to edge, no transparent background, no text, no logo. Flat, straight front view of one building wall, like a game texture: no perspective, no sides, no roof, no sky, no ground. Tall modern glass skyscraper: blue glass panels in a regular grid with light grey vertical strips, a bright blue stripe, a thin line of snow at the very top, entrance at the bottom.
```

### 4. `assets/images/stage3/facade_brick.png`

- Size: 512 x 768 px PNG. Transparent: No.
- View: Flat front view.
- Used in section: 1, 7.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, the picture is filled completely from edge to edge, no transparent background, no text, no logo. Flat, straight front view of one building wall, like a game texture: no perspective, no sides, no roof, no sky, no ground. Apartment block of red-orange brick, five floors with regular rows of windows and small balconies, snow on the window sills, door at the bottom.
```

### 5. `assets/images/stage3/facade_pink.png`

- Size: 512 x 768 px PNG. Transparent: No.
- View: Flat front view.
- Used in section: 1, 7.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, the picture is filled completely from edge to edge, no transparent background, no text, no logo. Flat, straight front view of one building wall, like a game texture: no perspective, no sides, no roof, no sky, no ground. Pastel pink apartment block with teal window frames, five floors, small balconies, snow on the window sills, door at the bottom.
```

### 6. `assets/images/stage3/facade_shop.png`

- Size: 768 x 512 px PNG. Transparent: No.
- View: Flat front view.
- Used in section: 4, 5, 1.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, the picture is filled completely from edge to edge, no transparent background, no text, no logo. Flat, straight front view of one building wall, like a game texture: no perspective, no sides, no roof, no sky, no ground. Low two-floor yellow shop with a teal cornice at the top, big shop window, red and white striped awning with snow on it, blank sign.
```

### 7. `assets/images/stage3/house_station.png`

- Size: 768 x 640 px PNG. Transparent: Yes.
- View: from behind and above, about 30 degrees down, slightly from the front.
- Used in section: 4.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, isolated on transparent background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down, slightly from the front. Wooden train station building with brown plank walls, red gable roof with snow and a small tower. One wide EMPTY wooden sign board in the middle of the front wall, its centre exactly at the middle of the picture from left to right and 45 percent from the top.
```

### 8. `assets/images/stage3/house_blue.png`

- Size: 640 x 640 px PNG. Transparent: Yes.
- View: from behind and above, about 30 degrees down, slightly from the front.
- Used in section: 4, 5.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, isolated on transparent background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down, slightly from the front. Small two-floor town house with light blue wooden walls, white window frames, flat roof with thick snow.
```

### 9. `assets/images/stage3/house_teal.png`

- Size: 640 x 640 px PNG. Transparent: Yes.
- View: from behind and above, about 30 degrees down, slightly from the front.
- Used in section: 4, 5.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, isolated on transparent background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down, slightly from the front. Small two-floor corner house with teal green walls, orange door, white cornice, flat roof with thick snow.
```

### 10. `assets/images/stage3/tree_round.png`

- Size: 512 x 512 px PNG. Transparent: Yes.
- View: from behind and above, about 30 degrees down, slightly from the front.
- Used in section: 1, 2, 3, 4, 6.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, isolated on transparent background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down, slightly from the front. Round broad-leaved tree with a short orange-brown trunk, crown made of chunky low-poly blobs almost covered in white snow, some green leaves showing below.
```

### 11. `assets/images/stage3/rock_snow.png`

- Size: 512 x 400 px PNG. Transparent: Yes.
- View: from behind and above, about 30 degrees down, slightly from the front.
- Used in section: 2, 3, 6, also an obstacle.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, isolated on transparent background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down, slightly from the front. One dark grey angular boulder with flat facets and a cap of white snow.
```

### 12. `assets/images/stage3/car_buried.png`

- Size: 640 x 448 px PNG. Transparent: Yes.
- View: from behind and above, about 30 degrees down, slightly from the front.
- Used in section: 1, 5, 7, also an obstacle.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, isolated on transparent background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down, slightly from the front. Small parked car half buried in snow, body in strong pure RED (the game changes the red to other colours), dark grey windows, thick snow on the roof and bonnet. Nothing else in the picture is red.
```

### 13. `assets/images/stage3/bus.png`

- Size: 768 x 640 px PNG. Transparent: Yes.
- View: from behind and above, about 30 degrees down, slightly from the front.
- Used in section: 1, 7, also an obstacle.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, isolated on transparent background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down, slightly from the front. Parked city bus, dark blue with a white stripe, dark windows, thick snow on the roof.
```

### 14. `assets/images/stage3/ice_wall.png`

- Size: 512 x 768 px PNG. Transparent: No.
- View: Flat front view.
- Used in section: 3, 5, 6.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, the picture is filled completely from edge to edge, no transparent background, no text, no logo. Flat, straight front view of a wall of ice, like a game texture: no perspective, no sky, no ground. Tall pale-blue and grey ice blocks with large vertical facets and cracks, small ledges with snow, darker at the bottom.
```

## Nice to have

### 15. `assets/images/stage3/street_lamp.png`

- Size: 256 x 768 px PNG. Transparent: Yes.
- View: from behind and above, about 30 degrees down, slightly from the front.
- Used in section: 1, 4, 7.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, isolated on transparent background, no text, no logo, no shadow on the ground. Seen from behind and above like a chase camera, about 30 degrees down, slightly from the front. One dark metal street lamp with a curved arm and a warm yellow light, a little snow on top.
```

### 16. `assets/images/stage3/overpass.png`

- Size: 1024 x 320 px PNG. Transparent: No.
- View: Flat front view.
- Used in section: 4, right side.

```
Low-poly 3D game asset, soft studio lighting, clean flat shading, cold winter palette with bright accent colours, snow on top surfaces, mobile game style, the picture is filled completely from edge to edge, no transparent background, no text, no logo. Flat, straight side view of a highway bridge, like a game texture: no perspective, no sky, no ground. Grey concrete wall with three pillars, a metal guard rail along the top edge, a little snow on the ledges.
```

## Not needed

- Truck, car, fire hydrant: your stage 2 art is used again.
- Fence and pine: the files from stage 1 are used again.
- Yellow and pink ramps, snow, ice, trail, sky, fog, snowfall: drawn in code.
- The word STATION: written by the game on the empty sign.
- Other car colours: made from the red car.
