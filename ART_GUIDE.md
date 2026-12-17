# Art guide

Every file below already exists with stand-in art. Overwrite it with the same
name and rebuild; no code changes are needed. For sleds, rival and the first
row of `env/`, put the big picture in `needs/` and run `python tool/shrink_art.py`. All paths are in `assets/images/`.

## Rules for every sprite

- PNG with a **transparent background**.
- **No shadow** on the ground. The game draws it. A little snow at the base is fine.
- One object per file, whole object visible, nothing cut off.
- **Camera:** straight from the front, slightly from above (about 20 degrees).
  Not turned to the side, so it looks right on both sides of the slope.
- **Light** from the upper left. Same style as the character: cartoon, dark
  navy outline, soft shading.
- Empty space around the object is fine. The game removes it.
- No text, no logos.

## Files

| File | Canvas | What to draw |
| --- | --- | --- |
| `env/bg_far.png`, `bg_mid.png`, `bg_clouds.png`, `lighthouse.png`, `igloo.png`, `ice_spikes.png` | | **Done** |
| `env/pine.png` | 512x512 | Snowy pine, used large and small. **Done** |
| `env/house.png` | 680x860 | Snowy shop. **Done** |
| `env/cottage.png`, `obstacles/car.png`, `obstacles/truck.png` | 760, 600, 640 wide | Stage 2. Made from `needs/` by `tool/shrink_art.py`. **Done** |
| `env/cliff.png` | 768x620 | Brown cliff with thick snow |
| `env/tower.png` | 500x768 | Wooden watchtower with wreath and stockings |
| `env/windmill_mast.png` | 96x740 | Windmill pole without blades |
| `env/windmill_blades.png` | 512x512 | Three blades, hub exactly in the centre |
| `env/gift_red.png`, `gift_green.png` | 440x466 | Presents with a bow |
| `env/pine_lights.png` | 512x512 | Pine with lights and a star |
| `env/rock_snowy.png` | 512x512 | Large rock with snow on top |
| `env/fence.png` | 768x448 | Short piece of wooden fence |
| `env/signpost.png` | 512x512 | Wooden sign with an arrow pointing **right** |
| `env/slingshot_post.png` | 256x512 | One slingshot post (used twice) |
| `env/finish_gate.png` | 1024x640 | Finish arch, open and transparent in the middle |
| `obstacles/rock.png` | 512x512 | Rock, different from the scenery one |
| `obstacles/log.png` | 768x384 | Fallen log lying sideways |
| `obstacles/stump.png` | 512x512 | Tree stump |
| `obstacles/snowman.png` | 512x512 | Snowman facing the player |
| `obstacles/snowdrift.png` | 768x384 | Low, soft pile of snow |
| `obstacles/hydrant.png` | 340x560 | Red hydrant. **Done** |
| `pickups/crystal.png` | 512x512 | Blue diamond |
| `pickups/coin.png` | 512x512 | Gold coin from the front |
| `sleds/sled_1.png` to `sled_5.png`, `sled_rival.png` | 1024x1024 | Bowl sleds. The bowl must stay at exactly the same place in each picture (x 101-923, y 197-826); wings and engine stick out. **1 to 4 and rival done**, 5 is a gold copy of 4 |
| `rival/rival.png` | 1024x1024 | The rival, **from behind**, same framing as the player. **Done** |
| `player/baby_sheet.png` | 1920x768 | Ten Baby poses without sled, made by `tool/cut_player_sheet.py`. **Done** |
| `player/kid.png`, `teen.png`, `adult.png` | 1024x1024 | Skritch **sitting, from behind**, no sled. Bottom of the body at 91% of the height, centred |

Obstacles must stand out from the snow: use brown, grey or bright colours.
