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

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

from cut_stage3 import cut, shrink

N, OUT = 'assets/images/needs/stage4/', 'assets/images/stage4/'

# name, width in the game; then for objects the colour distances that are
# surely background / object (see cut_stage3.cut).
FLAT = [
    ('wall_basalt', 512),
    ('wall_vines', 512),
]
# The plain sky above the backdrops is cut away, so that the game's own sky
# and clouds show. Colour distances as for objects.
BACKDROPS = [
    ('bg_stage4_volcanoes', 2048, 14, 34),
    ('bg_stage4_woods', 2048, 14, 34),
]
OBJECTS = [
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


def cut_sky(im, near, far):
    """Clears the sky that touches the top edge. It may change colour from
    top to bottom, so each row has its own sky colour."""
    rgb = np.asarray(im.convert('RGB')).astype(float)
    h, w = rgb.shape[:2]
    top = rgb[: max(4, h // 40)].reshape(-1, 3)
    sky = np.empty((h, 3))
    sky[:] = np.median(top, 0)
    sky_like = np.abs(rgb - sky[:, None]).max(-1) < far
    for y in range(h):
        row = rgb[y][sky_like[y]]
        if len(row) > w // 10:
            sky[y] = np.median(row, 0)
        elif y:
            sky[y] = sky[y - 1]
    dist = np.abs(rgb - sky[:, None]).max(-1)
    labels, _ = ndi.label(ndi.median_filter(dist, 3) < near)
    outside = np.isin(labels, np.unique(labels[0][labels[0] > 0]))
    edge = ndi.binary_dilation(outside, iterations=2)
    alpha = np.where(edge, np.clip((dist - near * .5) / (far - near * .5), 0, 1), 1.)
    alpha[outside] = 0
    out = Image.fromarray(np.dstack([rgb, alpha * 255]).round().astype('uint8'), 'RGBA')
    # Only the empty sky above is cut off; the width stays, so it repeats.
    rows = np.flatnonzero((alpha > .1).any(1))
    return out.crop((0, int(rows[0]), w, h))


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, width in FLAT:
        im = original(name)
        if im is None:
            continue
        flat = shrink(im.convert('RGB').convert('RGBA'), width)
        flat.convert('RGB').save(f'{OUT}{name}.png', optimize=True)
        print(name)
    for name, width, near, far in BACKDROPS:
        im = original(name)
        if im is None:
            continue
        shrink(cut_sky(im, near, far), width).save(f'{OUT}{name}.png', optimize=True)
        print(name)
    for name, width, near, far in OBJECTS:
        im = original(name)
        if im is None:
            continue
        shrink(cut(im, near, far), width).save(f'{OUT}{name}.png', optimize=True)
        print(name)


if __name__ == '__main__':
    main()
