"""Makes the smaller shipped copies of the user's pictures in needs/.

Run from the project root:  python tool/shrink_art.py
"""
from PIL import Image
import numpy as np
N, G = 'assets/images/needs/', 'assets/images/'

def small(im, size):
    """Resizes without dragging hidden background colours into the edges."""
    return (im.convert('RGBa').resize(size, Image.LANCZOS).convert('RGBA'))

def save(im, path):
    im.save(G + path, optimize=True)

def load(name):
    return Image.open(N + name + '.png').convert('RGBA')

# The sleds share one canvas: the bowl is at the same place in each picture.
for name in ['sled_1', 'sled_2', 'sled_3', 'sled_4', 'sled_rival']:
    save(small(load(name), (640, 640)), f'sleds/{name}.png')
# Stand-in for the fifth sled: the fourth one in gold.
a = np.array(Image.open(G + 'sleds/sled_4.png')).astype(float)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
lum = a[..., :3] @ [.3, .59, .11] / 255
gold = np.stack([np.interp(lum, [0, .25, .6, 1], c) for c in
                 ([40, 150, 255, 255], [25, 80, 196, 250], [60, 30, 50, 200])], -1)
blue = np.clip((b - r) / 60, 0, 1)[..., None]
a[..., :3] = a[..., :3] * (1 - blue) + gold * blue
save(Image.fromarray(a.astype('uint8')), 'sleds/sled_5.png')

save(small(load('rival'), (768, 768)), 'rival/rival.png')
save(small(load('lighthouse'), (378, 672)), 'env/lighthouse.png')
save(small(load('igloo'), (800, 450)), 'env/igloo.png')
save(small(load('ice_spikes'), (640, 640)), 'env/ice_spikes.png')
save(small(load('bg_clouds'), (1120, 480)), 'env/bg_clouds.png')
save(small(load('bg_mid'), (1792, 224)), 'env/bg_mid.png')

# Far layer: both ends fade into each other, so that the repeat has no seam.
far = np.array(load('bg_far').convert('RGBa')).astype(float)
w, n = far.shape[1], 40
t = (np.arange(n) / n)[None, :, None]
body = far[:, :w - n].copy()
body[:, :n] = far[:, w - n:] * (1 - t) + far[:, :n] * t
save(Image.fromarray(body.round().astype('uint8'), 'RGBa').convert('RGBA'), 'env/bg_far.png')

# Stage 2 (snowy street): cut to the visible part, then make it smaller.
for name, path, width in [('car', 'obstacles/car', 600), ('truck', 'obstacles/truck', 640),
                          ('cottage', 'env/cottage', 760)]:
    im = load(name)
    im = im.crop(im.getchannel('A').point(lambda v: 255 if v >= 24 else 0).getbbox())
    save(small(im, (width, round(width * im.height / im.width))), path + '.png')
