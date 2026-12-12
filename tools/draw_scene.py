"""Draws the background of Raef's Collection scene (assets/images/gifts/scene_bg.jpg).
Night sky, tree line, grassy park, a play mat and a launch pad.
A 2:1 landscape stage: the 4:5 "core" where Raef and his toys stand sits in the
middle (x from 0.3 to 0.7), with more park on both sides so the scene fills a
landscape screen and can be zoomed."""
import math, random
from PIL import Image, ImageDraw, ImageFilter

S = 2
W, H = 800 * S, 1000 * S  # core
WW = 2 * H  # whole stage
OX = (WW - W) // 2
im = Image.new('RGBA', (WW, H))
d = ImageDraw.Draw(im)

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)

# sky
sky = [(0.0, (14, 27, 77)), (0.30, (34, 64, 140)), (0.50, (92, 128, 205))]
for y in range(int(H * 0.52)):
    t = y / H
    for i in range(len(sky) - 1):
        if sky[i][0] <= t <= sky[i + 1][0] or i == len(sky) - 2:
            u = min(1, (t - sky[i][0]) / (sky[i + 1][0] - sky[i][0]))
            d.line([(0, y), (WW, y)], fill=lerp(sky[i][1], sky[i + 1][1], u))
            break

# stars
r = random.Random(3)
for _ in range(170):
    x, y = r.random() * WW, r.random() * H * 0.4
    s = r.choice([2, 2, 3, 4]) * S
    d.ellipse([x - s, y - s, x + s, y + s], fill=(255, 255, 240, r.randint(140, 255)))
for _ in range(14):
    x, y = r.random() * WW, r.random() * H * 0.35
    s = 12 * S
    d.polygon([(x, y - s), (x + s * .25, y - s * .25), (x + s, y), (x + s * .25, y + s * .25),
               (x, y + s), (x - s * .25, y + s * .25), (x - s, y), (x - s * .25, y - s * .25)], fill=(255, 255, 230, 230))

# moon with glow
mx, my, mr = OX + W * 0.16, H * 0.1, 46 * S
glow = Image.new('RGBA', (WW, H), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.ellipse([mx - mr * 2.4, my - mr * 2.4, mx + mr * 2.4, my + mr * 2.4], fill=(255, 250, 200, 70))
im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(40 * S)))
moon = Image.new('L', (WW, H), 0)
mdr = ImageDraw.Draw(moon)
mdr.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=255)
mdr.ellipse([mx - mr + 30 * S, my - mr - 12 * S, mx + mr + 30 * S, my + mr - 12 * S], fill=0)
im.paste((255, 246, 196, 255), (0, 0), moon)

# far hills and tree line
def hills(y0, amp, col, seed, step):
    rr = random.Random(seed)
    pts = [(0, H)]
    x = -step
    while x <= WW + step:
        pts.append((x, y0 - rr.random() * amp))
        x += step
    pts.append((WW, H))
    ImageDraw.Draw(im).polygon(pts, fill=col)
hills(H * 0.47, 30 * S, (52, 92, 120, 255), 1, 120 * S)
# round tree tops
rr = random.Random(5)
x = -20 * S
while x < WW + 40 * S:
    rad = rr.uniform(34, 58) * S
    y = H * 0.5 - rr.uniform(10, 40) * S
    d.ellipse([x - rad, y - rad, x + rad, y + rad], fill=(30, 86, 62, 255))
    d.ellipse([x - rad * .7, y - rad * .9, x + rad * .3, y - rad * .1], fill=(44, 110, 74, 255))
    x += rad * 1.3

# grass
gy = int(H * 0.5)
for y in range(gy, H):
    t = (y - gy) / (H - gy)
    d.line([(0, y), (WW, y)], fill=lerp((120, 196, 92), (70, 150, 60), t))
# grass horizon curve
d.ellipse([-WW * 0.3, gy - 40 * S, WW * 1.3, gy + 60 * S], fill=(124, 199, 95, 255))
# lighter path patches
for cx, cy, rx, ry in [(0.75, 0.62, 0.3, 0.05), (0.3, 0.9, 0.4, 0.06)]:
    d.ellipse([OX + W * (cx - rx), H * (cy - ry), OX + W * (cx + rx), H * (cy + ry)], fill=(136, 206, 104, 255))

# play mat (left), road loop
mat = Image.new('RGBA', (WW, H), (0, 0, 0, 0))
md = ImageDraw.Draw(mat)
box = [OX + W * 0.0, H * 0.62, OX + W * 0.36, H * 0.84]
md.rounded_rectangle(box, radius=24 * S, fill=(233, 214, 170, 255), outline=(190, 160, 110, 255), width=4 * S)
md.rounded_rectangle([box[0] + 26 * S, box[1] + 26 * S, box[2] - 26 * S, box[3] - 26 * S], radius=30 * S,
                     outline=(150, 150, 160, 255), width=26 * S)
for i in range(5):
    x = box[0] + 70 * S + i * 40 * S
    md.line([(x, box[1] + 26 * S), (x + 18 * S, box[1] + 26 * S)], fill=(255, 255, 255, 255), width=4 * S)
    md.line([(x, box[3] - 26 * S), (x + 18 * S, box[3] - 26 * S)], fill=(255, 255, 255, 255), width=4 * S)
mat = mat.transform((WW, H), Image.AFFINE, (1, 0.18, -H * 0.13, 0, 1, 0), resample=Image.BICUBIC)
im.alpha_composite(mat)

# launch pad (right back)
px, py = OX + W * 0.83, H * 0.53
d.ellipse([px - 70 * S, py - 14 * S, px + 70 * S, py + 14 * S], fill=(150, 160, 175, 255), outline=(90, 100, 115, 255), width=3 * S)
d.rectangle([px - 70 * S, py - 4 * S, px + 70 * S, py + 4 * S], fill=(150, 160, 175, 255))

# spotlight under Raef
spot = Image.new('RGBA', (WW, H), (0, 0, 0, 0))
sd = ImageDraw.Draw(spot)
sd.ellipse([OX + W * 0.3, H * 0.86, OX + W * 0.7, H * 0.94], fill=(255, 255, 220, 120))
im.alpha_composite(spot.filter(ImageFilter.GaussianBlur(10 * S)))

# grass tufts and flowers
for _ in range(150):
    x, y = r.random() * WW, H * (0.56 + r.random() * 0.43)
    if OX < x < OX + W * 0.4 and H * 0.6 < y < H * 0.86:
        continue
    for k in (-1, 0, 1):
        d.line([(x, y), (x + k * 7 * S, y - 14 * S)], fill=(56, 128, 50, 255), width=3 * S)
for _ in range(45):
    x, y = r.random() * WW, H * (0.56 + r.random() * 0.43)
    if OX < x < OX + W * 0.4 and H * 0.6 < y < H * 0.86:
        continue
    c = r.choice([(255, 255, 255), (255, 214, 64), (255, 138, 170)])
    for a in range(5):
        ang = a * 2 * math.pi / 5
        fx, fy = x + math.cos(ang) * 6 * S, y + math.sin(ang) * 6 * S
        d.ellipse([fx - 4 * S, fy - 4 * S, fx + 4 * S, fy + 4 * S], fill=c + (255,))
    d.ellipse([x - 3 * S, y - 3 * S, x + 3 * S, y + 3 * S], fill=(255, 190, 40, 255))

im = im.resize((WW // S, H // S), Image.LANCZOS).convert('RGB')
im.save('assets/images/gifts/scene_bg.jpg', quality=88)
print('ok')
