"""Draws the 4 places of Raef's Collection (assets/images/gifts/place_<id>.jpg).
Each is a 2:1 stage (2000x1000). Soft storybook style: warm pastels, thin
rounded brown outlines, low clutter so the gifts stand out. Raef stands in the
middle; the ground starts a little above half way down.
Run: python3 tools/draw_places.py"""
import math, random
from PIL import Image, ImageDraw, ImageFilter

S = 2  # supersample
W, H = 2000 * S, 1000 * S
LINE = (110, 72, 46, 255)
LW = 4 * S


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


def vgrad(d, y0, y1, stops, x0=0, x1=W):
    for y in range(int(y0), int(y1)):
        t = (y - y0) / max(1, y1 - y0)
        for i in range(len(stops) - 1):
            if t <= stops[i + 1][0] or i == len(stops) - 2:
                u = (t - stops[i][0]) / max(1e-6, stops[i + 1][0] - stops[i][0])
                d.line([(x0, y), (x1, y)], fill=lerp(stops[i][1], stops[i + 1][1], min(1, max(0, u))))
                break


def cloud(d, cx, cy, sc, col=(255, 248, 232, 255)):
    puffs = [(-60, 10, 42), (-20, -12, 55), (30, -6, 48), (70, 12, 36), (0, 18, 40)]
    for ox, oy, r in puffs:  # outline pass
        r2 = (r + 3) * sc
        d.ellipse([cx + ox * sc - r2, cy + oy * sc - r2, cx + ox * sc + r2, cy + oy * sc + r2], fill=LINE)
    for ox, oy, r in puffs:
        d.ellipse([cx + ox * sc - r * sc, cy + oy * sc - r * sc, cx + ox * sc + r * sc, cy + oy * sc + r * sc], fill=col)


def hills(d, y0, amp, col, seed, step):
    rr = random.Random(seed)
    pts = [(-step, H)]
    x = -step
    while x <= W + step:
        pts.append((x, y0 - rr.random() * amp))
        x += step
    pts.append((W + step, H))
    # smooth with a curve: draw many ellipses along points
    d.polygon(pts, fill=col)
    for i in range(1, len(pts) - 2):
        (xa, ya), (xb, yb) = pts[i], pts[i + 1]
        r = step * 0.62
        d.ellipse([xa - r, ya - r * 0.35, xa + r, ya + r * 0.35], fill=col)


def tree_line(d, y, seed, dark, light, rmin=40, rmax=64):
    rr = random.Random(seed)
    x = -20 * S
    while x < W + 40 * S:
        rad = rr.uniform(rmin, rmax) * S
        yy = y - rr.uniform(8, 36) * S
        d.ellipse([x - rad - LW, yy - rad - LW, x + rad + LW, yy + rad + LW], fill=LINE)
        d.ellipse([x - rad, yy - rad, x + rad, yy + rad], fill=dark)
        d.ellipse([x - rad * .7, yy - rad * .85, x + rad * .25, yy - rad * .1], fill=light)
        x += rad * 1.35


def tufts(d, rr, n, y0, y1, col, avoid=()):
    for _ in range(n):
        x, y = rr.random() * W, y0 + rr.random() * (y1 - y0)
        if any(a[0] < x < a[2] and a[1] < y < a[3] for a in avoid):
            continue
        for k in (-1, 0, 1):
            d.line([(x, y), (x + k * 8 * S, y - 16 * S)], fill=col, width=3 * S)


def flowers(d, rr, n, y0, y1, avoid=()):
    for _ in range(n):
        x, y = rr.random() * W, y0 + rr.random() * (y1 - y0)
        if any(a[0] < x < a[2] and a[1] < y < a[3] for a in avoid):
            continue
        c = rr.choice([(255, 255, 255), (255, 214, 90), (255, 160, 180), (190, 170, 255)])
        for a in range(5):
            ang = a * 2 * math.pi / 5
            fx, fy = x + math.cos(ang) * 7 * S, y + math.sin(ang) * 7 * S
            d.ellipse([fx - 5 * S, fy - 5 * S, fx + 5 * S, fy + 5 * S], fill=c + (255,))
        d.ellipse([x - 4 * S, y - 4 * S, x + 4 * S, y + 4 * S], fill=(255, 180, 50, 255))


def spotlight(im, col=(255, 255, 230, 110)):
    spot = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(spot).ellipse([W * 0.42, H * 0.86, W * 0.58, H * 0.94], fill=col)
    im.alpha_composite(spot.filter(ImageFilter.GaussianBlur(12 * S)))


def save(im, name):
    im.resize((W // S, H // S), Image.LANCZOS).convert('RGB').save(f'assets/images/gifts/place_{name}.jpg', quality=86)
    print('wrote', name)


GY = H * 0.52  # horizon


def taman():
    im = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(im)
    vgrad(d, 0, GY + 40 * S, [(0, (150, 205, 236)), (1, (222, 240, 246))])
    # sun
    sx, sy, sr = W * 0.62, H * 0.2, 60 * S
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([sx - sr * 2.2, sy - sr * 2.2, sx + sr * 2.2, sy + sr * 2.2], fill=(255, 240, 190, 120))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(30 * S)))
    d.ellipse([sx - sr - LW, sy - sr - LW, sx + sr + LW, sy + sr + LW], fill=LINE)
    d.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=(255, 214, 110, 255))
    for cx, cy, sc in [(0.25, 0.2, 1.1), (0.45, 0.3, 0.8), (0.8, 0.22, 1.0), (0.06, 0.32, 0.7)]:
        cloud(d, W * cx, H * cy, sc * S)
    hills(d, GY - 30 * S, 40 * S, (168, 200, 150, 255), 2, 160 * S)
    tree_line(d, GY + 10 * S, 7, (96, 156, 96, 255), (126, 182, 112, 255))
    vgrad(d, GY, H, [(0, (150, 205, 110)), (1, (112, 178, 84))])
    d.ellipse([-W * 0.3, GY - 30 * S, W * 1.3, GY + 50 * S], fill=(152, 207, 112, 255))
    # sandy path to the middle
    d.ellipse([W * 0.3, H * 0.8, W * 0.7, H * 1.05], fill=(236, 214, 160, 255), outline=LINE, width=LW // 2)
    spotlight(im)
    rr = random.Random(11)
    avoid = [(W * 0.3, H * 0.8, W * 0.7, H)]
    tufts(d, rr, 120, GY + 30 * S, H, (80, 146, 64, 255), avoid)
    flowers(d, rr, 45, GY + 40 * S, H, avoid)
    save(im, 'taman')


def bilik():
    im = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(im)
    fy = H * 0.56  # where wall meets floor
    vgrad(d, 0, fy, [(0, (250, 232, 206)), (1, (246, 222, 192))])
    # soft wallpaper stripes
    for x in range(0, W, 90 * S):
        d.rectangle([x, 0, x + 40 * S, fy], fill=(252, 238, 216, 255))
    # window
    wx0, wy0, wx1, wy1 = W * 0.42, H * 0.12, W * 0.58, H * 0.4
    d.rounded_rectangle([wx0, wy0, wx1, wy1], radius=16 * S, fill=(176, 220, 244, 255), outline=LINE, width=LW * 2)
    cloud(d, (wx0 + wx1) / 2 - 30 * S, wy0 + 70 * S, 0.6 * S)
    d.line([((wx0 + wx1) / 2, wy0), ((wx0 + wx1) / 2, wy1)], fill=LINE, width=LW * 2)
    d.line([(wx0, (wy0 + wy1) / 2), (wx1, (wy0 + wy1) / 2)], fill=LINE, width=LW * 2)
    for side in (-1, 1):  # curtains
        x = wx0 - 30 * S if side < 0 else wx1 - 10 * S
        d.rounded_rectangle([x, wy0 - 20 * S, x + 40 * S, wy1 + 30 * S], radius=18 * S, fill=(255, 176, 160, 255), outline=LINE, width=LW)
    # shelf on the left wall with a few books
    sx0, sy = W * 0.12, H * 0.26
    d.rounded_rectangle([sx0, sy, sx0 + 260 * S, sy + 18 * S], radius=6 * S, fill=(196, 140, 92, 255), outline=LINE, width=LW)
    for i, c in enumerate([(120, 170, 230), (250, 200, 90), (150, 210, 150), (240, 140, 140)]):
        bx = sx0 + 30 * S + i * 34 * S
        d.rounded_rectangle([bx, sy - 70 * S + i % 2 * 10 * S, bx + 28 * S, sy], radius=4 * S, fill=c + (255,), outline=LINE, width=LW // 2)
    # picture frame on the right wall: a little star
    px, py = W * 0.8, H * 0.24
    d.rounded_rectangle([px - 70 * S, py - 60 * S, px + 70 * S, py + 60 * S], radius=10 * S, fill=(255, 246, 226, 255), outline=LINE, width=LW * 2)
    pts = []
    for k in range(10):
        r = (40 if k % 2 == 0 else 17) * S
        a = -math.pi / 2 + k * math.pi / 5
        pts.append((px + r * math.cos(a), py + r * math.sin(a)))
    d.polygon(pts, fill=(255, 205, 70, 255), outline=LINE)
    # skirting board
    d.rectangle([0, fy - 14 * S, W, fy + 4 * S], fill=(232, 200, 160, 255))
    d.line([(0, fy - 14 * S), (W, fy - 14 * S)], fill=LINE, width=LW)
    # wooden floor
    vgrad(d, fy + 4 * S, H, [(0, (214, 164, 112)), (1, (190, 138, 90))])
    y = fy + 4 * S
    gap = 34 * S
    while y < H:
        d.line([(0, y), (W, y)], fill=(170, 120, 78, 255), width=2 * S)
        rr = random.Random(int(y))
        x = rr.random() * 300 * S
        while x < W:
            d.line([(x, y), (x, y + gap)], fill=(170, 120, 78, 255), width=2 * S)
            x += rr.uniform(260, 420) * S
        y += gap
        gap = int(gap * 1.12)
    # round rug under Raef
    d.ellipse([W * 0.33 - LW, H * 0.78 - LW, W * 0.67 + LW, H * 0.99 + LW], fill=LINE)
    d.ellipse([W * 0.33, H * 0.78, W * 0.67, H * 0.99], fill=(164, 200, 230, 255))
    d.ellipse([W * 0.37, H * 0.81, W * 0.63, H * 0.96], fill=(196, 222, 242, 255))
    save(im, 'bilik')


def bandar():
    im = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(im)
    vgrad(d, 0, H * 0.6, [(0, (160, 210, 240)), (1, (226, 242, 250))])
    for cx, cy, sc in [(0.3, 0.18, 1.0), (0.62, 0.12, 0.8), (0.86, 0.26, 0.9)]:
        cloud(d, W * cx, H * cy, sc * S)
    # pastel buildings
    rr = random.Random(4)
    x = -30 * S
    base = H * 0.55
    cols = [(244, 196, 160), (190, 214, 236), (246, 226, 160), (200, 226, 190), (236, 190, 210), (220, 210, 240)]
    i = 0
    while x < W:
        bw = rr.uniform(150, 230) * S
        bh = rr.uniform(150, 300) * S
        c = cols[i % len(cols)] + (255,)
        d.rounded_rectangle([x, base - bh, x + bw, base + 10 * S], radius=10 * S, fill=c, outline=LINE, width=LW)
        # windows
        wy = base - bh + 30 * S
        while wy < base - 60 * S:
            wx = x + 24 * S
            while wx < x + bw - 50 * S:
                d.rounded_rectangle([wx, wy, wx + 28 * S, wy + 34 * S], radius=5 * S, fill=(255, 250, 230, 255), outline=LINE, width=LW // 2)
                wx += 48 * S
            wy += 56 * S
        x += bw + rr.uniform(10, 30) * S
        i += 1
    # a few round trees in front of the buildings
    for tx in [0.12, 0.42, 0.58, 0.9]:
        cx, cy, r = W * tx, base - 20 * S, 46 * S
        d.rectangle([cx - 8 * S, cy, cx + 8 * S, base + 10 * S], fill=(150, 104, 70, 255), outline=LINE, width=LW // 2)
        d.ellipse([cx - r - LW, cy - r - LW, cx + r + LW, cy + r + LW], fill=LINE)
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(120, 182, 110, 255))
        d.ellipse([cx - r * .6, cy - r * .8, cx + r * .2, cy - r * .1], fill=(150, 204, 130, 255))
    # far pavement, road, near pavement
    d.rectangle([0, base + 10 * S, W, H * 0.69], fill=(226, 216, 200, 255))
    d.line([(0, base + 10 * S), (W, base + 10 * S)], fill=LINE, width=LW)
    d.rectangle([0, H * 0.69, W, H * 0.86], fill=(140, 144, 156, 255))
    d.line([(0, H * 0.69), (W, H * 0.69)], fill=LINE, width=LW)
    d.line([(0, H * 0.86), (W, H * 0.86)], fill=LINE, width=LW)
    for x in range(20 * S, W, 140 * S):
        if W * 0.43 < x + 70 * S and x < W * 0.57:
            continue
        d.rounded_rectangle([x, H * 0.77, x + 70 * S, H * 0.78], radius=3 * S, fill=(255, 255, 255, 255))
    vgrad(d, H * 0.86 + LW, H, [(0, (232, 222, 206)), (1, (214, 202, 184))])
    for x in range(0, W, 160 * S):
        d.line([(x, H * 0.86), (x - 30 * S, H)], fill=(196, 184, 166, 255), width=2 * S)
    # zebra crossing behind Raef
    for k in range(6):
        y0 = H * 0.70 + k * 26 * S
        d.rectangle([W * 0.45, y0, W * 0.55, y0 + 13 * S], fill=(250, 250, 250, 255))
    spotlight(im, (255, 255, 240, 90))
    save(im, 'bandar')


def kem():
    im = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(im)
    vgrad(d, 0, GY + 30 * S, [(0, (20, 32, 84)), (0.6, (44, 70, 140)), (1, (90, 120, 190))])
    rr = random.Random(3)
    for _ in range(200):
        x, y = rr.random() * W, rr.random() * H * 0.45
        s = rr.choice([2, 2, 3, 4]) * S
        d.ellipse([x - s, y - s, x + s, y + s], fill=(255, 255, 240, rr.randint(150, 255)))
    for _ in range(14):
        x, y = rr.random() * W, rr.random() * H * 0.4
        s = 12 * S
        d.polygon([(x, y - s), (x + s * .25, y - s * .25), (x + s, y), (x + s * .25, y + s * .25),
                   (x, y + s), (x - s * .25, y + s * .25), (x - s, y), (x - s * .25, y - s * .25)], fill=(255, 255, 230, 230))
    mx, my, mr = W * 0.6, H * 0.18, 46 * S
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([mx - mr * 2.4, my - mr * 2.4, mx + mr * 2.4, my + mr * 2.4], fill=(255, 250, 200, 70))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(40 * S)))
    moon = Image.new('L', (W, H), 0)
    md = ImageDraw.Draw(moon)
    md.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=255)
    md.ellipse([mx - mr + 30 * S, my - mr - 12 * S, mx + mr + 30 * S, my + mr - 12 * S], fill=0)
    im.paste((255, 246, 196, 255), (0, 0), moon)
    hills(d, GY - 20 * S, 30 * S, (52, 92, 120, 255), 1, 140 * S)
    tree_line(d, GY + 8 * S, 5, (30, 86, 62, 255), (44, 110, 74, 255), 36, 58)
    vgrad(d, GY, H, [(0, (96, 160, 92)), (1, (60, 120, 64))])
    d.ellipse([-W * 0.3, GY - 30 * S, W * 1.3, GY + 50 * S], fill=(100, 164, 96, 255))
    # lake on the right
    lx0, ly0, lx1, ly1 = W * 0.6, H * 0.56, W * 1.04, H * 0.8
    d.ellipse([lx0 - LW, ly0 - LW, lx1 + LW, ly1 + LW], fill=LINE)
    d.ellipse([lx0, ly0, lx1, ly1], fill=(70, 120, 186, 255))
    d.ellipse([lx0 + 40 * S, ly0 + 20 * S, lx1 - 60 * S, ly1 - 40 * S], fill=(92, 144, 206, 255))
    # campfire glow
    fx, fy = W * 0.3, H * 0.8
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([fx - 160 * S, fy - 80 * S, fx + 160 * S, fy + 50 * S], fill=(255, 200, 110, 90))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(30 * S)))
    for a in (-0.4, 0.4):
        d.line([(fx - 50 * S * math.cos(a), fy + 10 * S), (fx + 50 * S * math.cos(a), fy - 6 * S + 20 * S * a)], fill=(130, 86, 52, 255), width=14 * S)
    d.polygon([(fx - 30 * S, fy), (fx, fy - 70 * S), (fx + 30 * S, fy)], fill=(255, 150, 60, 255), outline=LINE)
    d.polygon([(fx - 15 * S, fy), (fx, fy - 38 * S), (fx + 15 * S, fy)], fill=(255, 220, 100, 255))
    spotlight(im, (255, 255, 220, 100))
    avoid = [(lx0, ly0, lx1, ly1), (fx - 80 * S, fy - 80 * S, fx + 80 * S, fy + 30 * S)]
    tufts(d, rr, 120, GY + 30 * S, H, (50, 110, 52, 255), avoid)
    flowers(d, rr, 30, GY + 40 * S, H, avoid)
    save(im, 'kem')


if __name__ == '__main__':
    taman()
    bilik()
    bandar()
    kem()
