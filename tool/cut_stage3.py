"""Makes the shipped stage 3 pictures from the user's originals in needs/stage3/.

Run from the project root:  python tool/cut_stage3.py
Objects stand on a plain background in the originals; it is made transparent.
"""
import glob
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

N, OUT = 'assets/images/needs/stage3/', 'assets/images/stage3/'


def load(key):
    return Image.open(glob.glob(f'{N}*{key}.*')[0])


def shrink(im, width):
    return im.convert('RGBa').resize(
        (width, round(width * im.height / im.width)), Image.LANCZOS).convert('RGBA')


def background(rgb, known):
    """The plain background as a smooth surface, also behind the object."""
    h, w = known.shape
    y, x = np.mgrid[0:h, 0:w]
    x, y = x / w - .5, y / h - .5
    terms = np.stack([np.ones_like(x), x, y, x * x, y * y, x * y], -1)
    fit = np.linalg.lstsq(terms[known][::7], rgb[known][::7], rcond=None)[0]
    return terms @ fit


def cut(im, near, far, holes=0):
    """[near] and [far]: colour distance that is surely background / object.

    [holes]: also clears enclosed background spots of at least so many pixels.
    """
    rgb = np.asarray(im.convert('RGB')).astype(float)
    h, w = rgb.shape[:2]
    known = np.zeros((h, w), bool)
    m = max(6, w // 60)
    known[:m] = known[-m:] = True
    known[:, :m] = known[:, -m:] = True
    for _ in range(3):
        bg = background(rgb, known)
        dist = np.abs(rgb - bg).max(-1)
        labels, count = ndi.label(ndi.median_filter(dist, 3) < near)
        rim = np.unique(np.r_[labels[0], labels[-1], labels[:, 0], labels[:, -1]])
        outside = np.isin(labels, rim[rim > 0])
        known = ndi.binary_erosion(outside, iterations=3)
    if holes:
        size = ndi.sum_labels(np.ones_like(labels), labels, np.arange(count + 1))
        outside |= np.isin(labels, np.flatnonzero(size >= holes)) & (labels > 0)
    # Only the pixels next to the background can be half transparent.
    edge = ndi.binary_dilation(outside, iterations=2)
    alpha = np.where(edge, np.clip((dist - near * .5) / (far - near * .5), 0, 1), 1.)
    alpha[outside] = 0
    # Only the object itself, no specks.
    labels, count = ndi.label(alpha > .3)
    size = ndi.sum_labels(np.ones_like(labels), labels, np.arange(count + 1))
    size[0] = 0
    body = labels == size.argmax()
    alpha *= ndi.binary_dilation(body, iterations=2)
    # Takes the background colour out of the edges: use the colour just inside.
    inside = ndi.binary_erosion(alpha > .98, iterations=1)
    idx = ndi.distance_transform_edt(~inside, return_distances=False, return_indices=True)
    rgb = np.where((alpha < .98)[..., None] | (edge & ~inside)[..., None],
                   rgb[idx[0], idx[1]], rgb)
    out = Image.fromarray(np.dstack([rgb, alpha * 255]).round().astype('uint8'), 'RGBA')
    return out.crop(out.getchannel('A').point(lambda v: 255 if v > 24 else 0).getbbox())


def sink(im, share, color=(0xC6, 0xD6, 0xE8)):
    """The lower end goes into the fog (`StageTheme.fog`), without a hard line."""
    a = np.asarray(im).astype(float)
    y = np.linspace(0, 1, im.height)
    t = np.clip((y - 1 + share) / share, 0, 1)[:, None, None]
    a[..., :3] += (np.array(color) - a[..., :3]) * (t * t * (3 - 2 * t)) * .95
    return Image.fromarray(a.round().astype('uint8'), 'RGBA')


def save(im, name):
    im.save(f'{OUT}{name}.png', optimize=True)


def main():
    save(load('33984c29').convert('RGBA'), 'bg_stage3_sky_mountains')
    save(sink(load('9700c9cc').convert('RGBA'), .4), 'bg_stage3_skyline')
    for name, key, width in [('facade_glass', '4e2bb7b8', 512), ('facade_brick', '11338849', 512),
                             ('facade_pink', '6768b080', 512), ('facade_shop', '4bf6bc4c', 640),
                             ('ice_wall', 'ce63f855', 512), ('overpass', 'c524a212', 1024)]:
        save(shrink(load(key).convert('RGB').convert('RGBA'), width).convert('RGB'), name)
    for name, key, width, near, far, holes in [
        ('house_station', '0bf204a5', 720, 12, 40, 0),
        ('house_blue', '5f8ea3cc', 600, 10, 30, 0),
        ('house_teal', 'dca60b1c', 600, 5, 16, 0),
        ('tree_round', '00624058', 480, 10, 30, 0),
        ('rock_snow', '1247366b', 480, 5, 16, 0),
        ('car_buried', '74bb5000', 560, 6, 18, 0),
        ('bus', 'f0c8ffcd', 640, 10, 30, 0),
        ('street_lamp', '1f5687dd', 200, 10, 40, 0),
    ]:
        save(shrink(cut(load(key), near, far, holes), width), name)


if __name__ == '__main__':
    main()
