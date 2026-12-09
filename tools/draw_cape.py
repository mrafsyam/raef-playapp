"""Draws the cape Raef wears in his Collection scene, shaped to raef_full.png
(424x1100): the cape behind him (cape_back.png) and the knot at his neck
(cape_knot.png). Prints each box as [left, top, width, height] fractions."""
import math
from PIL import Image, ImageDraw, ImageFilter, ImageChops

K = 4
W, H = 520, 1100  # a little wider than Raef (x offset -48)
OX = 48
INK = (60, 16, 16, 255)
RED = (214, 40, 40, 255)
DARK = (150, 20, 26, 255)
LIGHT = (240, 92, 80, 255)


def P(pts):
    return [((x + OX) * K, y * K) for x, y in pts]


def bez(p0, p1, p2, n=40):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in [i / n for i in range(n + 1)]]


def save(im, name):
    im = im.resize((im.width // K, im.height // K), Image.LANCZOS)
    bb = im.getchannel('A').getbbox()
    im.crop(bb).save(f'assets/images/gifts/{name}.png', optimize=True)
    print(name, [round((bb[0] - OX) / 424, 4), round(bb[1] / 1100, 4), round((bb[2] - bb[0]) / 424, 4), round((bb[3] - bb[1]) / 1100, 4)])


# ---- cape behind Raef: from the shoulders, flaring out to below the knees
im = Image.new('RGBA', (W * K, H * K), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
left = bez((150, 372), (40, 560), (-30, 860))
hem = []
xs = [-30 + i * (480 / 6) for i in range(7)]
for i in range(6):  # wavy bottom
    a, b = xs[i], xs[i + 1]
    hem += bez((a, 860 + (8 if i % 2 else 0)), ((a + b) / 2, 900 if i % 2 == 0 else 850), (b, 860 + (0 if i % 2 else 8)), 16)
right = bez((450, 860), (470, 560), (330, 372))
top = bez((330, 372), (240, 340), (150, 372))
shape = left + hem + right + top
d.polygon(P(shape), fill=RED)
# folds: soft dark and light vertical bands
f = Image.new('RGBA', im.size, (0, 0, 0, 0))
fd = ImageDraw.Draw(f)
for x0, col in [(10, DARK), (95, LIGHT), (190, DARK), (300, LIGHT), (395, DARK)]:
    fd.polygon(P([(x0 + 70, 380), (x0 + 110, 380), (x0 + 40, 880), (x0 - 10, 880)]), fill=col[:3] + (150,))
f = f.filter(ImageFilter.GaussianBlur(10 * K))
m = Image.new('L', im.size, 0)
ImageDraw.Draw(m).polygon(P(shape), fill=255)
f.putalpha(ImageChops.multiply(f.getchannel('A'), m))
im = Image.alpha_composite(im, f)
d = ImageDraw.Draw(im)
d.line(P(shape + [shape[0]]), fill=INK, width=5 * K, joint='curve')
save(im, 'cape_back')

# ---- knot at the neck, in front of the T-shirt collar
im = Image.new('RGBA', (W * K, H * K), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
cx, cy = 262, 372
for side in (-1, 1):  # collar bands to the shoulders
    band = bez((cx + side * 70, cy - 8), (cx + side * 30, cy + 8), (cx, cy + 4), 20)
    band2 = list(reversed(bez((cx + side * 70, cy + 6), (cx + side * 30, cy + 22), (cx, cy + 18), 20)))
    d.polygon(P(band + band2), fill=RED, outline=INK)
    d.line(P(band + band2 + [band[0]]), fill=INK, width=3 * K)
# two tails
for pts in ([(cx - 4, cy + 10), (cx - 30, cy + 50), (cx - 14, cy + 58), (cx + 2, cy + 20)],
            [(cx + 4, cy + 10), (cx + 26, cy + 48), (cx + 12, cy + 56), (cx - 2, cy + 20)]):
    d.polygon(P(pts), fill=DARK)
    d.line(P(pts + [pts[0]]), fill=INK, width=3 * K)
# knot
d.ellipse(P([(cx - 13, cy - 2), (cx + 13, cy + 22)]), fill=RED, outline=INK, width=3 * K)
d.ellipse(P([(cx - 6, cy + 2), (cx + 2, cy + 9)]), fill=LIGHT)
save(im, 'cape_knot')
