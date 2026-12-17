"""Cuts the creature out of the user's pose sheet (it is painted in a bowl).

Run from the project root:  python tool/cut_player_sheet.py
In:  assets/images/needs/player_poses.png   10 poses, 5 x 2
Out: assets/images/player/baby_sheet.png    10 frames of 384 px, upright, no bowl
Needs Pillow, numpy and scipy. If the input picture changes, the region numbers
in PARTS must be looked up again.
"""
from PIL import Image
import numpy as np
from scipy import ndimage as nd

K = 4          # Work at 4x, so the cut edges are smooth.
CELL = 384
ZOOM = 1.47    # Same creature size as in the single pictures.
FEET = 0.91
CENTERS = [(149, 283), (448, 283), (747, 283), (1045, 283), (1351, 281),
           (141, 600), (448, 600), (747, 600), (1045, 600), (1351, 601)]
TILT = [0, 0, 0, 0, -11, 11, 0, 0, 0, -11]  # Tilt of the painted bowl.
PARTS = [(2, 3, 5, 7, 9, 10), (2, 3, 4, 5), (2, 3, 6, 11, 13, 14),
         (2, 3, 4, 5, 7, 8), (2, 3, 6, 11, 15, 32), (2, 3, 6, 13, 19, 32),
         (2, 3, 4, 5, 10), (2, 3, 5, 8, 22), (3, 4, 5, 6, 8, 9),
         (2, 4, 12, 14)]
LABEL_X = [149, 448, 747, 1045, 1345]

sheet = Image.open('assets/images/needs/player_poses.png').convert('RGBA')
out = Image.new('RGBA', (CELL * 5, CELL * 2))
for f in range(10):
    left, top = LABEL_X[f % 5] - 125, 10 if f < 5 else 330
    part = np.array(sheet.crop((left, top, left + 250, top + 290))).astype(float)
    part[..., :3] *= part[..., 3:] / 255
    big = np.array(Image.fromarray(part.astype('uint8'))
                   .resize((250 * K, 290 * K), Image.LANCZOS)).astype(float)
    r, g, b, alpha = (big[..., i] for i in range(4))
    lum = big[..., :3] @ [.3, .59, .11]
    labels, _ = nd.label((lum > 78) | (alpha < 128))
    keep = np.isin(labels, PARTS[f])
    keep |= (r > 100) & (r > g * 1.4) & (r > b * 1.4)        # Scarf fringe.
    dark = lum <= 78
    near = nd.distance_transform_edt(~keep) <= 9             # Outline.
    keep |= near & dark
    # Nothing but the creature is above the rim of the bowl.
    bottom = (CENTERS[f][1] - top) * K
    above = np.arange(big.shape[0]) < bottom - (112 if not TILT[f] else 138) * K
    keep |= above[:, None] & (alpha > 8)
    if f == 9:  # The head is open to the background here: take it by place.
        rows = np.arange(big.shape[0]) < bottom - 118 * K
        columns = abs(np.arange(big.shape[1]) - (CENTERS[f][0] - left) * K) < 64 * K
        keep |= rows[:, None] & columns[None] & (alpha > 8)
    holes = nd.binary_fill_holes(keep) & ~keep
    lab, n = nd.label(holes)
    if n:
        area = np.bincount(lab.ravel())
        keep |= holes & (area[lab] < 700)
    lab, n = nd.label(keep)                                  # Drop crumbs.
    area = np.bincount(lab.ravel())
    keep &= (area[lab] > 4000) | (above[:, None] & (area[lab] > 100))
    mask = nd.gaussian_filter(keep.astype(float), 1.2)
    big *= np.clip(mask * 1.6 - 0.3, 0, 1)[..., None]        # Premultiplied.
    im = Image.fromarray(np.clip(big, 0, 255).astype('uint8'), 'RGBa')
    cx, cy = (CENTERS[f][0] - left) * K, bottom - 50 * K
    if TILT[f]:
        chans = [c.rotate(TILT[f], Image.BICUBIC, center=(cx, cy))
                 for c in im.split()]
        im = Image.merge('RGBa', chans)
    s = K / ZOOM
    floor = bottom - 42 * K
    chans = [c.transform((CELL, CELL), Image.AFFINE,
                         (s, 0, cx - CELL / 2 * s, 0, s, floor - FEET * CELL * s),
                         Image.BICUBIC) for c in im.split()]
    cell = Image.merge('RGBa', chans).convert('RGBA')
    out.paste(cell, (f % 5 * CELL, f // 5 * CELL))
out.save('assets/images/player/baby_sheet.png', optimize=True)
