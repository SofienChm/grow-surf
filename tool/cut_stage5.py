"""Makes the shipped stage 5 pictures from the user's originals.

Run from the project root:  python tool/cut_stage5.py

Put the Google Flow pictures into assets/images/needs/stage5/ with the names
of STAGE5_FROST_JUNCTION.md, part B (any picture type). Each object stands
on a plain grey background, which is made transparent. A missing original is
skipped, so the stand-in from `tool/make_art.py x stage5` stays. The rest of
stage 5 is stage 3 art.
"""
import glob
import os

from PIL import Image

from cut_stage3 import cut, shrink

N, OUT = 'assets/images/needs/stage5/', 'assets/images/stage5/'

# name, width in the game, then the colour distances that are surely
# background / object (see cut_stage3.cut).
OBJECTS = [
    ('tent', 520, 10, 30),
    ('bonfire', 360, 10, 30),
    ('crossing_signal', 260, 10, 30),
    ('crossing_barrier', 700, 10, 30),
    ('cabin', 800, 10, 30),
]


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, width, near, far in OBJECTS:
        found = glob.glob(f'{N}{name}.*')
        if not found:
            continue
        shrink(cut(Image.open(found[0]), near, far), width).save(
            f'{OUT}{name}.png', optimize=True)
        print(name)


if __name__ == '__main__':
    main()
