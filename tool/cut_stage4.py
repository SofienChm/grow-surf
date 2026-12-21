"""Makes the shipped stage 4 pictures from the user's originals.

Run from the project root:  python tool/cut_stage4.py

Put the Google Flow pictures into assets/images/needs/stage4/ with the names
of STAGE4_VOLCANO_VALLEY.md, part B (any picture type). Objects stand on a
plain grey background and the backdrops under a plain sky; both are made
transparent. Wall textures are only made smaller. A missing original is skipped, so the
stand-in from `tool/make_art.py x stage4` stays.
"""
import glob
import os

from PIL import Image

from cut_stage3 import cut, shrink

N, OUT = 'assets/images/needs/stage4/', 'assets/images/stage4/'

# name, width in the game; then for objects the colour distances that are
# surely background / object (see cut_stage3.cut).
FLAT = [
    ('wall_basalt', 512),
    ('wall_vines', 512),
]
OBJECTS = [
    # The plain sky above the backdrops is cut away like a background, so
    # that the game's own sky and clouds show.
    ('bg_stage4_volcanoes', 2048, 10, 30),
    ('bg_stage4_woods', 2048, 10, 30),
    ('volcano_small', 900, 10, 30),
    ('basalt', 420, 10, 30),
    ('lava_column', 300, 10, 30),
    ('moss_rock', 420, 10, 30),
    ('birch', 360, 10, 30),
    ('bridge_lanterns', 1024, 10, 30),
    ('giant_snowball', 560, 10, 30),
    ('lantern_post', 200, 10, 30),
    ('hot_spring', 600, 10, 30),
]


def original(name):
    found = glob.glob(f'{N}{name}.*')
    return Image.open(found[0]) if found else None


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, width in FLAT:
        im = original(name)
        if im is None:
            continue
        flat = shrink(im.convert('RGB').convert('RGBA'), width)
        flat.convert('RGB').save(f'{OUT}{name}.png', optimize=True)
        print(name)
    for name, width, near, far in OBJECTS:
        im = original(name)
        if im is None:
            continue
        shrink(cut(im, near, far), width).save(f'{OUT}{name}.png', optimize=True)
        print(name)


if __name__ == '__main__':
    main()
