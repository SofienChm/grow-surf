"""Makes lib/game/shrine_level.dart from the user's Unity level 9.

Run from the project root:  python tool/make_stage6_level.py

Reads assets/level_09/overview.png (the height along the middle of the way)
and assets/level_09/objects.csv (every object: name, sideways metres,
metres from the start). Stage 6 is built from the result: the same heights,
and each object at its own place, so the stage is the same as level 9.
"""
import csv
import re

import numpy as np
from PIL import Image

SRC = 'assets/level_09/'
OUT = 'lib/game/shrine_level.dart'

# Chart of overview.png: pixel column of 0 m and pixels per metre; pixel row
# of 1200 m height and pixels per metre of height (read from its grid).
X0, X_SCALE = 92, 0.484
Y1200, Y_SCALE = 50, 0.46

STEP = 10  # metres between two heights in the output
STEEPEST, STEEPEST_UP = -0.85, 0.28  # what the sled physics rides well
FAR = 70  # metres sideways: further out is too far to see

# Unity name (without numbers) -> kind in the game. Others are left out:
# the ice cliffs and cave rocks are drawn by the stage's own walls, and
# icicles, magnets and the second part of each house have no picture.
KINDS = {
    'PP_Fantasy_Tree': 'tree',
    'PP_Fantasy_Tree_04': 'tree',
    'PP_Cemetery_Stone': 'gravestone',
    'SM_Prop_Crate': 'crate',
    'P_ENV_snowpile': 'snowPile',
    'P_ENV_snowpile_06': 'snowPile',
    'SM_Env_Stalagmite': 'stalagmite',
    'PP_Statue': 'statue',
    'SM_Prop_Bowl_Large': 'bowl',
    'SM_Prop_Statue_Lion': 'lion',
    'SM_Prop_Statue_Lion_02': 'lion',
    'winter well': 'well',
    'Wooden Sign': 'barrier',
    'SM_Bld_House_Roof_Thatch': 'house',
    'PP_Stone_Column_Mystic': 'column',
    'coin_rotating': 'coin',
    'SM_Env_Cave_Background_02_DoubleSided': 'arch',
    'SM_Env_Cave_Background_01_DoubleSided': 'arch',
    'SM_Env_Cave_Background_02': 'arch',
    'SM_Env_Cave_Background_01': 'arch',
    'SM_Bld_BridgeCover': 'gate',
    '1 Lane Ramp Pink': 'ramp',
}
WAY = 16  # metres from the middle to the edge of the way in level 9
# Cave rock is a roof over the way (an arch in the game) where it hangs at
# least ROOF metres above the snow and at most ROOF_SIDEWAYS metres from the
# middle. Elsewhere it is part of the walls. Arches closer than ARCH_GAP
# metres to the one before are left out.
ROOF, ROOF_SIDEWAYS, ARCH_GAP = 15, 40, 30


def heights():
    a = np.asarray(Image.open(SRC + 'overview.png').convert('RGB')).astype(float)
    pts = []
    for x in range(X0, a.shape[1]):
        c = a[40:300, x]
        line = (c[:, 2] > 130) & (c[:, 0] < 90) & (c[:, 1] < 130)
        ys = np.flatnonzero(line)
        if len(ys) == 0:
            continue
        w = 255 - c[ys, 0]
        y = (ys * w).sum() / w.sum() + 40
        pts.append(((x - X0) / X_SCALE, 1200 - (y - Y1200) / Y_SCALE))
    pts = np.array(pts)
    z = np.arange(0, pts[-1, 0], 1.0)
    h = smooth(np.interp(z, pts[:, 0], pts[:, 1]), 6)
    # Steps that are too steep get a little longer; the drop stays the same.
    out, carry = [], 0.0
    for v in np.diff(h):
        want = v + carry
        got = min(max(want, STEEPEST), STEEPEST_UP)
        carry = want - got
        out.append(got)
    h = smooth(np.r_[h[0], h[0] + np.cumsum(out)], 7)
    return h[::STEP] - h[0]


def smooth(h, sigma):
    k = np.exp(-0.5 * (np.arange(-40, 41) / sigma) ** 2)
    return np.convolve(np.pad(h, 40, mode='edge'), k / k.sum(), 'valid')


def things(h):
    seen, result = set(), []
    last_arch = -1e9
    for row in csv.DictReader(open(SRC + 'objects.csv')):
        name = row['name'].replace('000_static_', '').replace('_combined_static', '')
        name = re.sub(r'(_\d+|\s*\(\d+\))+$', '', name)
        kind = KINDS.get(name)
        at, x = float(row['metres_from_start']), float(row['x_sideways_m'])
        if kind is None or at < 0 or abs(x) > FAR:
            continue
        if kind == 'arch':
            ground = 1194.6 + np.interp(at, np.arange(len(h)) * STEP, h)
            above = float(row['y_height_m']) - ground
            if abs(x) > ROOF_SIDEWAYS or above < ROOF:
                continue
        key = (kind, round(at), round(x))  # Stacked crates are one stack.
        if key in seen:
            continue
        seen.add(key)
        result.append((at, x, kind))
    result.sort()
    arches = []
    for at, x, kind in result:
        if kind == 'arch':
            if at - last_arch < ARCH_GAP:
                continue
            last_arch = at
        arches.append((at, x, kind))
    return arches


def main():
    h = heights()
    t = things(h)
    lines = [
        '// Made by tool/make_stage6_level.py from the user\'s Unity level 9',
        '// (assets/level_09/). Do not change by hand: run the tool again.',
        '',
        '/// What stands in level 9. See [ShrineLevel.things].',
        'enum LevelThing {',
        *[f'  {k},' for k in sorted(set(KINDS.values()))],
        '}',
        '',
        '/// Stage 6 is the user\'s level 9: its heights and everything in it.',
        'abstract final class ShrineLevel {',
        f'  /// Metres between two [heights].',
        f'  static const double step = {STEP};',
        '',
        '  /// Metres from the middle of the way to its edge in level 9. The',
        '  /// game\'s way is narrower: sideways places are scaled to fit.',
        f'  static const double wayHalfWidth = {WAY};',
        '',
        '  /// Metres above the start, every [step] metres from the start.',
        '  static const List<double> heights = [',
        *[f'    {v:.2f},' for v in h],
        '  ];',
        '',
        '  /// Metres from the start, metres sideways (positive is right), kind.',
        '  /// Ordered by distance.',
        '  static const List<(double, double, LevelThing)> things = [',
        *[f'    ({a:.1f}, {x:.1f}, LevelThing.{k}),' for a, x, k in t],
        '  ];',
        '}',
        '',
    ]
    open(OUT, 'w', newline='\n').write('\n'.join(lines))
    print(len(h), 'heights,', len(t), 'things')


if __name__ == '__main__':
    main()
