"""Makes the shipped stage 6 pictures from the user's originals.

Run from the project root:  python tool/cut_stage6.py

The Google Flow pictures are in assets/images/needs/stage6/. Flow names the
files after the prompt, so each one is found by the start of its name (or
by our own name, see STAGE6_SHRINE_CANYON.md, part B). Objects stand on a
plain grey background and the backdrops under a plain sky; both are made
transparent. Wall textures are only made smaller. A missing original is
skipped and keeps the picture that is already there.
"""
import glob
import os

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

from cut_stage3 import background, cut, shrink
from cut_stage4 import cut_sky

N, OUT = 'assets/images/needs/stage6/', 'assets/images/stage6/'

# our name, start of the Flow name, width in the game.
FLAT = [
    ('wall_ice_cliff', 'Icy_cliff_wall', 512),
    ('wall_cave_rock', 'Faceted_cave_rock_wall', 512),
]
# Then the colour distances that are surely background / object (see
# cut_stage3.cut).
BACKDROPS = [
    ('bg_stage6_peaks', 'Icy_mountains_panorama', 2048, 14, 34),
    ('bg_stage6_goldwoods', 'Snowy_hills_with_golden_trees', 2048, 14, 34),
]
# Then the size of enclosed background spots that are cleared too, and how
# Flow's grey ground shadow goes: SHADOW takes it with the background; for
# grey stone, which looks like the shadow, boxes (fractions of the picture)
# where grey becomes background; None keeps it.
SHADOW = 'shadow'
OBJECTS = [
    ('crate_stack', 'Three_wooden_crates', 360, 10, 30, 0, SHADOW),
    ('gravestone', 'Grey_stone_grave', 300, 10, 30, 0,
     [(0.56, 0.05, 1, 0.8), (0, 0.3, 0.355, 0.66)]),
    ('stalagmite', 'Grey_rock_stalagmite', 300, 10, 30, 0,
     [(0.62, 0.45, 1, 1)]),
    ('spirit_statue', 'Marble_snow_spirit_statue', 300, 10, 30, 400, SHADOW),
    ('golden_tree', 'Low-poly_tree_in_snow', 480, 10, 30, 200, SHADOW),
    ('snow_pile', 'Pile_of_white_snow', 420, 8, 24, 0, SHADOW),
    ('guardian_lion', 'Seated_stone_guardian_lion', 360, 10, 30, 0, SHADOW),
    ('brazier', 'Bronze_brazier', 300, 10, 30, 0, SHADOW),
    ('well', 'Snowy_stone_well', 360, 10, 30, 400, SHADOW),
    ('signpost', 'Wooden_signpost', 240, 10, 30, 0, SHADOW),
    ('temple_gate', 'Wooden_mountain_temple_gate', 1024, 10, 30, 400, SHADOW),
    ('cave_arch', 'Rock_cave_entrance_arch', 1024, 10, 30, 400, None),
]

# Parts of a cut picture made see-through (fractions of it): the floor that
# Flow drew inside the cave arch would stand up like a low wall in the game.
OPEN = {'cave_arch': (0.33, 0.84, 0.70, 1.0)}


def original(name, flow):
    found = glob.glob(f'{N}{name}.*') or glob.glob(f'{N}{flow}*')
    return Image.open(found[0]) if found else None


def _plain_background(rgb):
    h, w = rgb.shape[:2]
    known = np.zeros((h, w), bool)
    m = max(6, w // 60)
    known[:m] = known[-m:] = True
    known[:, :m] = known[:, -m:] = True
    return background(rgb, known)


def unshadow(im, how):
    if how is None:
        return im
    rgb = np.asarray(im.convert('RGB')).astype(float).copy()
    bg = _plain_background(rgb)
    if how != SHADOW:
        h, w = rgb.shape[:2]
        for box in how:
            x0, y0, x1, y1 = (int(v * s) for v, s in zip(box, (w, h, w, h)))
            part = rgb[y0:y1, x0:x1]
            grey = (part.max(-1) - part.min(-1) < 26) & (part.mean(-1) < 205)
            part[grey] = bg[y0:y1, x0:x1][grey]
        return Image.fromarray(rgb.clip(0, 255).round().astype('uint8'), 'RGB')
    return _flood_shadow(rgb, bg)


def _flood_shadow(rgb, bg):
    """Flow draws a soft grey shadow on the ground; the game draws its own.
    Grey pixels a little darker than the background that touch it become
    background, so that `cut` takes them away."""
    darker = bg.mean(-1) - rgb.mean(-1)
    grey = rgb.max(-1) - rgb.min(-1) < 20
    like = (darker > -6) & (darker < 75) & grey
    labels, _ = ndi.label(like)
    rim = np.unique(np.r_[labels[0], labels[-1], labels[:, 0], labels[:, -1]])
    shadow = np.isin(labels, rim[rim > 0])
    rgb[shadow] = bg[shadow]
    return Image.fromarray(rgb.clip(0, 255).round().astype('uint8'), 'RGB')


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, flow, width in FLAT:
        im = original(name, flow)
        if im is None:
            continue
        flat = shrink(im.convert('RGB').convert('RGBA'), width)
        flat.convert('RGB').save(f'{OUT}{name}.png', optimize=True)
        print(name)
    for name, flow, width, near, far in BACKDROPS:
        im = original(name, flow)
        if im is None:
            continue
        shrink(cut_sky(im, near, far), width).save(f'{OUT}{name}.png', optimize=True)
        print(name)
    for name, flow, width, near, far, holes, shadow in OBJECTS:
        im = original(name, flow)
        if im is None:
            continue
        out = cut(unshadow(im, shadow), near, far, holes)
        if name in OPEN:
            x0, y0, x1, y1 = (int(v * s) for v, s in zip(OPEN[name], out.size * 2))
            out.paste((0, 0, 0, 0), (x0, y0, x1, y1))
        shrink(out, width).save(f'{OUT}{name}.png', optimize=True)
        print(name)


if __name__ == '__main__':
    main()
