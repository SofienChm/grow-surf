"""Makes the game's copies of the characters and sleds for races with friends.

Run from the project root:  python tool/cut_friends_art.py
In:  assets/images/needs/friends/   the user's originals:
       player-N.png    10 poses, 5 x 2, in the order of `Pose` (game_sprites.dart)
       NAME_front.png  the character seen from the front, for the menu
       sled-N_L.png    sled of colour N at look L, on the same 1024 canvas as
                       the other sleds (the bowl at `Art.bowl`)
Out: assets/images/player/NAME_sheet.png   10 frames of 384 px like baby_sheet
     assets/images/player/NAME_front.png   256 px, for the menu (also Skritch)
     assets/images/sleds/NAME_L.png        640 px, like sled_1..4
Needs Pillow, numpy and scipy.
"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

IN = 'assets/images/needs/friends/'
OUT = 'assets/images/'
CELL = 384
FEET = 0.91     # Where the feet are in a frame, as in baby_sheet.
ZOOM = 1.35     # Makes the body as wide as the Baby's.

# Character: pose sheet, sled colour and the sled pictures from plain to
# best. In the yellow set the 3rd and 4th pictures are the other way round.
CHARACTERS = {
    'dino': ('player-2', [2, 1], [2, 2], [2, 3], [2, 4]),
    'bunny': ('player-3', [3, 1], [3, 2], [3, 3], [3, 4]),
    'bear': ('player-4', [4, 1], [4, 2], [4, 3], [4, 4]),
    'spark': ('player-5', [1, 1], [1, 2], [1, 4], [1, 3]),
}


def clean(im, min_area):
    """Removes specks of colour that are not part of the picture."""
    a = np.array(im)
    solid = a[..., 3] > 8
    lab, _ = nd.label(solid)
    area = np.bincount(lab.ravel())
    a[(area[lab] < min_area) & solid] = 0
    return Image.fromarray(a, 'RGBA')


def premultiplied_resize(im, size):
    """Resizes without dark fringes around the edges."""
    return im.convert('RGBa').resize(size, Image.LANCZOS).convert('RGBA')


def sheet(name, source):
    im = clean(Image.open(IN + source + '.png').convert('RGBA'), 30)
    w, h = im.size
    cw, ch = w / 5, h / 2
    alpha = np.array(im)[..., 3] > 40
    # The lowest point of the sitting pose is the floor of every frame.
    first = alpha[:int(ch), :int(cw)]
    floor = np.nonzero(first.any(1))[0].max() + 1
    out = Image.new('RGBA', (CELL * 5, CELL * 2))
    for f in range(10):
        left, top = f % 5 * cw, f // 5 * ch
        s = 1 / ZOOM
        # Frame centre on the cell centre, floor on the feet line.
        frame = im.convert('RGBa').transform(
            (CELL, CELL), Image.AFFINE,
            (s, 0, left + cw / 2 - CELL / 2 * s,
             0, s, top + floor - FEET * CELL * s),
            Image.BICUBIC).convert('RGBA')
        out.paste(frame, (f % 5 * CELL, f // 5 * CELL))
    out.save(OUT + f'player/{name}_sheet.png', optimize=True)


def front(name):
    im = Image.open(IN + name + '_front.png').convert('RGBA')
    im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 24 else 0)
                 .getbbox())
    side = max(im.size)
    square = Image.new('RGBA', (side, side))
    square.paste(im, ((side - im.width) // 2, side - im.height))
    premultiplied_resize(square, (256, 256)).save(
        OUT + f'player/{name}_front.png', optimize=True)


def sled(name, look, source):
    im = clean(Image.open(IN + 'sled-%d_%d.png' % tuple(source))
               .convert('RGBA'), 400)
    premultiplied_resize(im, (640, 640)).save(
        OUT + f'sleds/{name}_{look}.png', optimize=True)


for name, (source, *sleds) in CHARACTERS.items():
    sheet(name, source)
    front(name)
    for look, source in enumerate(sleds, 1):
        sled(name, look, source)
    print('made', name)

# Skritch is the Baby: his poses and sleds are already in the game.
front('skritch')
