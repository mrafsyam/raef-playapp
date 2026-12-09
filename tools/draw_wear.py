"""Draws gifts Raef wears, shaped to his body in raef_full.png (424x1100):
sunglasses on his eyes, and the flashlight clipped to his bag strap (used when
he holds the trophy). The cap, shoes, trophy and flashlight-in-hand pictures
were cut from Raf's own picture of Raef and fitted by hand (hat_worn,
shoe_back_worn, shoe_front_worn, trophy_hand, flashlight_hand, flashlight_beam).
Writes assets/images/gifts/*_worn.png and prints each box
[left, top, width, height] as fractions of Raef's picture, for gifts.json."""
import math
from PIL import Image, ImageDraw, ImageFilter, ImageChops

K = 4
RW, RH = 424, 1100
PAD = 60  # drawings may stick out of Raef's picture a little
INK = (24, 26, 34, 255)
OUT = 'assets/images/gifts/'
RAEF = Image.open('assets/images/raef_full.png').convert('RGBA')


def canvas():
    return Image.new('RGBA', ((RW + 2 * PAD) * K, RH * K), (0, 0, 0, 0))


def P(pts):
    return [((x + PAD) * K, y * K) for x, y in pts]


def bez(p0, p1, p2, n=30):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in [i / n for i in range(n + 1)]]


def clip_to(src, pts, blur=0):
    if blur:
        src = src.filter(ImageFilter.GaussianBlur(blur * K))
    m = Image.new('L', src.size, 0)
    ImageDraw.Draw(m).polygon(P(pts), fill=255)
    src.putalpha(ImageChops.multiply(src.getchannel('A'), m))
    return src


def save(im, name):
    im = im.resize((im.width // K, im.height // K), Image.LANCZOS)
    bb = im.getchannel('A').getbbox()
    im.crop(bb).save(OUT + name + '.png', optimize=True)
    print(name, [round((bb[0] - PAD) / RW, 4), round(bb[1] / RH, 4), round((bb[2] - bb[0]) / RW, 4), round((bb[3] - bb[1]) / RH, 4)])


def rrect_pts(x0, y0, x1, y1, r, bottom_round=1.0, n=10):
    """Rounded lens shape; the bottom corners are rounder (wayfarer style)."""
    pts = []
    def corner(cx, cy, rr, a0):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    rb = r * bottom_round
    corner(x1 - r, y0 + r, r, 270)
    corner(x1 - rb, y1 - rb, rb, 0)
    corner(x0 + rb, y1 - rb, rb, 90)
    corner(x0 + r, y0 + r, r, 180)
    return pts


# ---------------- sunglasses: lenses over both eyes, arms to the ears
im = canvas()
d = ImageDraw.Draw(im)
lenses = [rrect_pts(203, 226, 290, 281, 10, 2.2), rrect_pts(307, 226, 394, 281, 10, 2.2)]
d.line(P([(206, 236), (170, 232)]), fill=INK, width=7 * K)   # arm to left ear
d.line(P([(391, 236), (404, 232)]), fill=INK, width=7 * K)   # arm to right ear
d.line(P(bez((288, 238), (298, 230), (309, 238))), fill=INK, width=7 * K)  # bridge
for L in lenses:
    d.polygon(P(L), fill=(40, 44, 58, 255))
    g = canvas()
    gd = ImageDraw.Draw(g)
    x0 = min(x for x, _ in L); x1 = max(x for x, _ in L); y0 = min(y for _, y in L)
    gd.rectangle(P([(x0, y0 + 22), (x1, y0 + 60)]), fill=(70, 80, 110, 200))
    gd.polygon(P([(x0 + 12, y0 + 4), (x0 + 30, y0 + 4), (x0 + 12, y0 + 40), (x0 + 2, y0 + 40)]), fill=(255, 255, 255, 120))
    gd.polygon(P([(x0 + 38, y0 + 4), (x0 + 46, y0 + 4), (x0 + 26, y0 + 44), (x0 + 18, y0 + 44)]), fill=(255, 255, 255, 70))
    im = Image.alpha_composite(im, clip_to(g, L, 2))
    d = ImageDraw.Draw(im)
    d.line(P(L + [L[0]]), fill=INK, width=8 * K, joint='curve')
save(im, 'sunglasses_worn')


# ---------------- flashlight drawing (used clipped to the bag strap)
def flashlight(im, x0, y0, x1, y1, r, beam=True):
    """Cylinder from tail (x0,y0) to head (x1,y1), radius r, beam out of the head."""
    d = ImageDraw.Draw(im)
    ang = math.atan2(y1 - y0, x1 - x0)
    nx, ny = -math.sin(ang), math.cos(ang)
    ux, uy = math.cos(ang), math.sin(ang)
    if beam:  # light cone, bright at the lens and fading out
        L, spread = 190, 0.3
        for i in range(40, 0, -1):
            t = i / 40
            ll = L * t
            pts = [(x1 + nx * r * 1.3, y1 + ny * r * 1.3),
                   (x1 + ll * math.cos(ang + spread), y1 + ll * math.sin(ang + spread)),
                   (x1 + ll * math.cos(ang - spread), y1 + ll * math.sin(ang - spread)),
                   (x1 - nx * r * 1.3, y1 - ny * r * 1.3)]
            b = canvas()
            ImageDraw.Draw(b).polygon(P(pts), fill=(255, 240, 150, 9))
            im = Image.alpha_composite(im, b)
        d = ImageDraw.Draw(im)
    def quad(a, b, ra, rb):
        return [(a[0] + nx * ra, a[1] + ny * ra), (b[0] + nx * rb, b[1] + ny * rb),
                (b[0] - nx * rb, b[1] - ny * rb), (a[0] - nx * ra, a[1] - ny * ra)]
    L = math.hypot(x1 - x0, y1 - y0)
    hs = (x0 + ux * L * 0.62, y0 + uy * L * 0.62)
    body = quad((x0, y0), hs, r, r)
    head = quad(hs, (x1, y1), r, r * 1.45)
    d.polygon(P(body), fill=(40, 150, 170, 255))
    d.line(P([(x0 + nx * r * 0.45, y0 + ny * r * 0.45), (hs[0] + nx * r * 0.45, hs[1] + ny * r * 0.45)]), fill=(140, 220, 230, 255), width=3 * K)
    d.line(P(body + [body[0]]), fill=INK, width=3 * K)
    d.polygon(P(head), fill=(30, 120, 140, 255))
    d.line(P(head + [head[0]]), fill=INK, width=3 * K)
    # lens
    e = (x1, y1)
    lens = [(e[0] + nx * r * 1.45 * math.cos(t) + ux * 5 * math.sin(t), e[1] + ny * r * 1.45 * math.cos(t) + uy * 5 * math.sin(t))
            for t in [i * 2 * math.pi / 30 for i in range(30)]]
    d.polygon(P(lens), fill=(255, 250, 200, 255), outline=INK)
    d.line(P(lens + [lens[0]]), fill=INK, width=3 * K)
    # button
    bx, by = x0 + ux * L * 0.3 + nx * r * 0.9, y0 + uy * L * 0.3 + ny * r * 0.9
    d.ellipse(P([(bx - 4, by - 4), (bx + 4, by + 4)]), fill=(20, 60, 70, 255))
    return im


# clipped to the bag strap when the hand holds the trophy (pointing down, no beam)
im = flashlight(canvas(), 186, 532, 184, 600, 9, beam=False)
d = ImageDraw.Draw(im)
d.rounded_rectangle(P([(176, 524), (196, 542)]), radius=3 * K, fill=(90, 90, 100, 255), outline=INK, width=2 * K)
save(im, 'flashlight_clip')
