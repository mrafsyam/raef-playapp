"""Draws the pictures for the two sample Baca Buku books.

Each page is a simple flat cartoon scene (4:3) with Raef cut out from his
poses in assets/images. Output: assets/images/books/<book>/pNN.webp + cover.webp

Run from the repo root:  python3 tools/draw_books.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, 'assets', 'images')
OUT = os.path.join(IMG, 'books')

S = 2  # supersample
W, H = 1200, 900
OL = (60, 45, 35)  # outline colour
LW = 5 * S

POSE = {
    'stand': 'raef_full.png',
    'cheer': 'raef_celebrate.png',
    'kick': 'raef_celebrate_2.png',
    'flag': 'raef_celebrate_3.png',
    'wave': 'raef_celebrate_4.png',
    'thumb': 'raef_celebrate_5.png',
    'sit': 'raef_celebrate_6.png',
}


def P(x, y):
    return (x * S, y * S)


def box(x0, y0, x1, y1):
    return [x0 * S, y0 * S, x1 * S, y1 * S]


class Scene:
    def __init__(self, top=(120, 190, 255), bottom=(200, 235, 255), horizon=0.62):
        self.im = Image.new('RGBA', (W * S, H * S))
        self.d = ImageDraw.Draw(self.im)
        self.horizon = horizon
        self.gradient(0, H, top, bottom)

    def gradient(self, y0, y1, c0, c1):
        for y in range(y0 * S, y1 * S):
            t = (y - y0 * S) / max(1, (y1 - y0) * S)
            c = tuple(int(c0[i] + (c1[i] - c0[i]) * t) for i in range(3))
            self.d.line([(0, y), (W * S, y)], fill=c)

    def rect(self, x0, y0, x1, y1, fill, r=0, outline=True):
        if r:
            self.d.rounded_rectangle(box(x0, y0, x1, y1), r * S, fill=fill, outline=OL if outline else None,
                                     width=LW if outline else 0)
        else:
            self.d.rectangle(box(x0, y0, x1, y1), fill=fill, outline=OL if outline else None,
                             width=LW if outline else 0)

    def ellipse(self, x0, y0, x1, y1, fill, outline=True):
        self.d.ellipse(box(x0, y0, x1, y1), fill=fill, outline=OL if outline else None, width=LW if outline else 0)

    def poly(self, pts, fill, outline=True):
        self.d.polygon([P(x, y) for x, y in pts], fill=fill, outline=OL if outline else None,
                       width=LW if outline else 0)

    def line(self, pts, fill=OL, w=5):
        self.d.line([P(x, y) for x, y in pts], fill=fill, width=w * S, joint='curve')

    # ---- outdoor pieces ----
    def sun(self, x, y, r=60, color=(255, 214, 64)):
        for i in range(12):
            a = i * math.pi / 6
            self.line([(x + math.cos(a) * (r + 12), y + math.sin(a) * (r + 12)),
                       (x + math.cos(a) * (r + 38), y + math.sin(a) * (r + 38))], fill=(255, 190, 40), w=8)
        self.ellipse(x - r, y - r, x + r, y + r, color)

    def cloud(self, x, y, s=1.0):
        for dx, dy, r in [(0, 0, 40), (45, -20, 50), (95, 0, 40), (50, 15, 42)]:
            self.d.ellipse(box(x + (dx - r) * s, y + (dy - r) * s, x + (dx + r) * s, y + (dy + r) * s),
                           fill=(255, 255, 255))

    def ground(self, color=(120, 200, 90), y=None):
        y = y or int(H * self.horizon)
        self.rect(-10, y, W + 10, H + 10, color, outline=False)
        self.line([(0, y), (W, y)], fill=(90, 160, 70), w=4)
        r = random.Random(y)
        for _ in range(40):
            gx, gy = r.random() * W, y + 20 + r.random() * (H - y - 30)
            self.line([(gx, gy), (gx - 6, gy - 14)], fill=(95, 170, 70), w=3)
            self.line([(gx, gy), (gx + 6, gy - 14)], fill=(95, 170, 70), w=3)

    def tree(self, x, y, s=1.0):
        self.rect(x - 16 * s, y - 120 * s, x + 16 * s, y, (150, 100, 60))
        for dx, dy, r in [(0, -190, 75), (-55, -150, 55), (55, -150, 55)]:
            self.ellipse(x + (dx - r) * s, y + (dy - r) * s, x + (dx + r) * s, y + (dy + r) * s, (80, 170, 80))

    def bush(self, x, y, s=1.0, color=(70, 160, 75)):
        for dx, r in [(-40, 35), (0, 45), (40, 35)]:
            self.ellipse(x + (dx - r) * s, y - (r * 1.6) * s, x + (dx + r) * s, y + 4 * s, color)

    def flower(self, x, y, color=(255, 120, 160)):
        self.line([(x, y), (x, y - 40)], fill=(70, 150, 60), w=4)
        for i in range(5):
            a = i * 2 * math.pi / 5
            cx, cy = x + math.cos(a) * 13, y - 40 + math.sin(a) * 13
            self.ellipse(cx - 10, cy - 10, cx + 10, cy + 10, color, outline=False)
        self.ellipse(x - 8, y - 48, x + 8, y - 32, (255, 220, 60), outline=False)

    def butterfly(self, x, y, color=(255, 150, 60), s=1.0):
        self.ellipse(x - 40 * s, y - 35 * s, x - 2 * s, y + 5 * s, color)
        self.ellipse(x + 2 * s, y - 35 * s, x + 40 * s, y + 5 * s, color)
        self.ellipse(x - 30 * s, y, x - 2 * s, y + 28 * s, (255, 200, 90))
        self.ellipse(x + 2 * s, y, x + 30 * s, y + 28 * s, (255, 200, 90))
        self.rect(x - 5 * s, y - 30 * s, x + 5 * s, y + 30 * s, (70, 50, 40), r=4)
        self.line([(x - 2 * s, y - 30 * s), (x - 14 * s, y - 50 * s)], w=3)
        self.line([(x + 2 * s, y - 30 * s), (x + 14 * s, y - 50 * s)], w=3)

    def house(self, x, y, w=330, h=230, wall=(255, 230, 180), roof=(210, 80, 70)):
        self.rect(x, y - h, x + w, y, wall)
        self.poly([(x - 30, y - h), (x + w / 2, y - h - 140), (x + w + 30, y - h)], roof)
        self.rect(x + w * 0.38, y - 130, x + w * 0.62, y, (160, 100, 60), r=8)
        self.ellipse(x + w * 0.56 - 8, y - 70, x + w * 0.56 + 4, y - 58, (255, 210, 60), outline=False)
        self.window(x + 30, y - h + 40, 70, 70)
        self.window(x + w - 100, y - h + 40, 70, 70)

    def window(self, x, y, w, h, glass=(170, 220, 255)):
        self.rect(x, y, x + w, y + h, glass)
        self.line([(x + w / 2, y), (x + w / 2, y + h)])
        self.line([(x, y + h / 2), (x + w, y + h / 2)])

    def road(self, y0=600, y1=760):
        self.rect(-10, y0, W + 10, y1, (110, 110, 120), outline=False)
        for x in range(20, W, 160):
            self.rect(x, (y0 + y1) / 2 - 6, x + 90, (y0 + y1) / 2 + 6, (255, 255, 255), outline=False)

    def car(self, x, y, color=(240, 90, 80), s=1.0):
        def b(a, b_, c, d_):
            return (x + a * s, y + b_ * s, x + c * s, y + d_ * s)
        self.poly([(x + 60 * s, y - 120 * s), (x + 250 * s, y - 120 * s), (x + 310 * s, y - 60 * s),
                   (x + 10 * s, y - 60 * s)], color)
        self.rect(*b(-10, -70, 380, 10), color, r=20)
        self.poly([(x + 80 * s, y - 108 * s), (x + 150 * s, y - 108 * s), (x + 150 * s, y - 66 * s),
                   (x + 45 * s, y - 66 * s)], (180, 225, 255))
        self.poly([(x + 165 * s, y - 108 * s), (x + 245 * s, y - 108 * s), (x + 285 * s, y - 66 * s),
                   (x + 165 * s, y - 66 * s)], (180, 225, 255))
        for cx in (70, 290):
            self.ellipse(*b(cx - 42, -30, cx + 42, 54), (50, 50, 60))
            self.ellipse(*b(cx - 18, -6, cx + 18, 30), (200, 200, 210))
        self.ellipse(*b(350, -50, 376, -30), (255, 240, 150))

    def school(self, x, y, w=620, h=300):
        self.rect(x, y - h, x + w, y, (255, 240, 200))
        self.rect(x - 20, y - h - 40, x + w + 20, y - h, (90, 150, 220))
        self.rect(x + w / 2 - 140, y - h - 110, x + w / 2 + 140, y - h - 40, (255, 255, 255), r=10)
        for i in range(3):
            self.window(x + 40 + i * 70, y - h + 50, 50, 60)
            self.window(x + w - 190 + i * 70, y - h + 50, 50, 60)
        self.rect(x + w / 2 - 60, y - 140, x + w / 2 + 60, y, (90, 150, 220), r=10)
        self.line([(x + w / 2, y - 140), (x + w / 2, y)])
        # flag pole
        fx = x + w + 70
        self.line([(fx, y), (fx, y - h - 160)], fill=(150, 150, 160), w=8)
        self.flag(fx, y - h - 160)

    def flag(self, x, y):
        # simple striped flag (red/white) with a blue corner
        for i in range(6):
            c = (220, 50, 50) if i % 2 == 0 else (255, 255, 255)
            self.rect(x, y + i * 14, x + 140, y + (i + 1) * 14, c, outline=False)
        self.rect(x, y, x + 60, y + 42, (30, 60, 150), outline=False)
        self.ellipse(x + 14, y + 8, x + 40, y + 34, (255, 215, 0), outline=False)
        self.ellipse(x + 20, y + 8, x + 44, y + 32, (30, 60, 150), outline=False)
        self.d.rectangle(box(x, y, x + 140, y + 84), outline=OL, width=3 * S)

    def text(self, x, y, s, size=40, fill=(255, 255, 255)):
        from PIL import ImageFont
        f = ImageFont.truetype(os.path.join(ROOT, 'assets', 'fonts', 'Fredoka.ttf'), size * S)
        self.d.text(P(x, y), s, font=f, fill=fill, anchor='mm')

    # ---- playground ----
    def slide(self, x, y):
        self.rect(x, y - 300, x + 18, y, (120, 120, 140))
        self.rect(x + 100, y - 300, x + 118, y, (120, 120, 140))
        for i in range(6):
            self.line([(x + 9, y - 40 - i * 45), (x + 109, y - 40 - i * 45)], w=6)
        self.rect(x - 10, y - 320, x + 130, y - 290, (255, 200, 60), r=6)
        self.poly([(x + 120, y - 315), (x + 140, y - 300), (x + 420, y - 20), (x + 390, y - 5), (x + 110, y - 290)],
                  (255, 120, 80))

    def swing(self, x, y, seat_y=None):
        self.line([(x, y), (x + 80, y - 380)], fill=(80, 120, 200), w=14)
        self.line([(x + 400, y), (x + 320, y - 380)], fill=(80, 120, 200), w=14)
        self.line([(x + 70, y - 380), (x + 330, y - 380)], fill=(80, 120, 200), w=14)
        sy = seat_y or (y - 120)
        self.line([(x + 150, y - 380), (x + 150, sy)], w=4)
        self.line([(x + 250, y - 380), (x + 250, sy)], w=4)
        self.rect(x + 130, sy, x + 270, sy + 20, (255, 200, 60), r=6)

    def net(self, x, y, w=420, h=360):
        self.rect(x - 15, y - h - 20, x, y, (200, 90, 60))
        self.rect(x + w, y - h - 20, x + w + 15, y, (200, 90, 60))
        self.line([(x - 15, y - h - 20), (x + w + 15, y - h - 20)], fill=(200, 90, 60), w=14)
        for i in range(8):
            self.line([(x + i * w / 7, y - h), (x + i * w / 7, y)], fill=(240, 200, 80), w=6)
        for j in range(7):
            self.line([(x, y - h + j * h / 6), (x + w, y - h + j * h / 6)], fill=(240, 200, 80), w=6)

    def bench(self, x, y):
        self.rect(x, y - 90, x + 280, y - 70, (180, 120, 70), r=4)
        self.rect(x, y - 150, x + 280, y - 125, (180, 120, 70), r=4)
        self.rect(x + 20, y - 70, x + 34, y, (100, 80, 60))
        self.rect(x + 246, y - 70, x + 260, y, (100, 80, 60))

    def ball(self, x, y, r=40):
        self.ellipse(x - r, y - r, x + r, y + r, (255, 255, 255))
        pts = [(x + math.cos(a) * r * 0.4, y + math.sin(a) * r * 0.4) for a in
               [i * 2 * math.pi / 5 - math.pi / 2 for i in range(5)]]
        self.poly(pts, (40, 40, 40), outline=False)

    # ---- indoor ----
    def room(self, wall=(255, 235, 200), floor=(210, 160, 110), fy=640):
        self.rect(-10, -10, W + 10, fy, wall, outline=False)
        self.rect(-10, fy, W + 10, H + 10, floor, outline=False)
        self.line([(0, fy), (W, fy)], fill=(170, 120, 80), w=6)

    def paste(self, path, x, y, h=None, w=None):
        im = Image.open(path).convert('RGBA')
        if h:
            im = im.resize((int(im.width * h * S / im.height), int(h * S)), Image.LANCZOS)
        elif w:
            im = im.resize((int(w * S), int(im.height * w * S / im.width)), Image.LANCZOS)
        self.im.alpha_composite(im, (int(x * S - im.width / 2), int(y * S - im.height)))

    def raef(self, pose, x, y, h=520, flip=False):
        im = Image.open(os.path.join(IMG, POSE[pose])).convert('RGBA')
        im = im.resize((int(im.width * h * S / im.height), int(h * S)), Image.LANCZOS)
        if flip:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        # soft ground shadow
        sh = Image.new('RGBA', self.im.size, (0, 0, 0, 0))
        ImageDraw.Draw(sh).ellipse([x * S - im.width * 0.4, y * S - 18 * S, x * S + im.width * 0.4, y * S + 14 * S],
                                   fill=(0, 0, 0, 70))
        self.im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6 * S)))
        self.im.alpha_composite(im, (int(x * S - im.width / 2), int(y * S - im.height)))

    def save(self, path):
        out = self.im.resize((W, H), Image.LANCZOS).convert('RGB')
        os.makedirs(os.path.dirname(path), exist_ok=True)
        out.save(path, 'WEBP', quality=82, method=6)


def outdoor(top=(120, 190, 255), bottom=(205, 235, 255), sun=True, clouds=True, ground=(120, 200, 90)):
    s = Scene(top, bottom)
    if sun:
        s.sun(1060, 120)
    if clouds:
        s.cloud(120, 110)
        s.cloud(560, 80, 0.8)
    s.ground(ground)
    return s


# ---------------- Book 1: Raef pergi ke sekolah ----------------

def school_pages():
    pages = []

    # 1 wake up in bedroom
    s = Scene()
    s.room(wall=(200, 225, 255))
    s.window(120, 140, 260, 220, glass=(255, 235, 150))
    s.sun(250, 250, 50)
    s.d.rectangle(box(120, 140, 380, 360), outline=OL, width=LW)
    s.line([(250, 140), (250, 360)])
    s.line([(120, 250), (380, 250)])
    s.rect(620, 470, 1120, 640, (255, 255, 255), r=20)  # bed
    s.rect(600, 380, 640, 720, (160, 100, 60), r=8)
    s.rect(1100, 440, 1140, 720, (160, 100, 60), r=8)
    s.rect(660, 450, 800, 510, (255, 255, 255), r=20)  # pillow
    s.rect(780, 500, 1110, 650, (100, 170, 240), r=20)  # blanket
    s.raef('stand', 470, 800, 560)
    pages.append(s)

    # 2 brush teeth
    s = Scene()
    s.room(wall=(210, 240, 240), floor=(170, 200, 220))
    for x in range(0, W, 80):
        for y in range(0, 640, 80):
            s.d.rectangle(box(x, y, x + 78, y + 78), outline=(190, 225, 225), width=2 * S)
    s.rect(640, 160, 900, 380, (200, 235, 255), r=20)  # mirror
    s.line([(680, 200), (720, 170)], fill=(255, 255, 255), w=6)
    s.rect(600, 440, 940, 500, (255, 255, 255), r=16)  # sink
    s.rect(720, 500, 820, 760, (255, 255, 255), r=10)
    s.rect(760, 400, 780, 445, (170, 170, 180))
    s.rect(860, 380, 900, 445, (120, 200, 255), r=8)  # cup
    s.rect(868, 330, 878, 385, (255, 120, 120), r=4)  # toothbrush
    s.rect(884, 335, 892, 385, (120, 220, 120), r=4)
    s.raef('thumb', 360, 800, 560)
    for bx, by, r in [(520, 260, 22), (560, 200, 16), (490, 180, 12)]:
        s.ellipse(bx - r, by - r, bx + r, by + r, (230, 245, 255))
    pages.append(s)

    # 3 breakfast
    s = Scene()
    s.room(wall=(255, 225, 190))
    s.window(820, 120, 220, 180)
    s.raef('sit', 520, 700, 430)
    s.rect(220, 560, 980, 610, (190, 130, 80), r=10)  # table top
    s.rect(260, 610, 290, 860, (160, 100, 60))
    s.rect(910, 610, 940, 860, (160, 100, 60))
    s.ellipse(300, 520, 480, 570, (255, 255, 255))  # plate
    s.rect(330, 490, 450, 545, (230, 170, 90), r=18)  # bread
    s.rect(345, 500, 435, 535, (255, 225, 160), r=12)
    s.rect(700, 440, 770, 560, (240, 250, 255), r=8)  # milk glass
    s.rect(706, 470, 764, 554, (255, 255, 255), r=6, outline=False)
    pages.append(s)

    # 4 backpack at the door
    s = outdoor()
    s.house(80, 620)
    s.bush(560, 630)
    s.raef('thumb', 760, 820, 560)
    s.tree(1080, 640, 0.9)
    pages.append(s)

    # 5 go by car
    s = outdoor()
    s.tree(1080, 600, 0.9)
    s.road(600, 780)
    s.car(80, 740, s=1.35)
    s.raef('wave', 860, 860, 520)
    pages.append(s)

    # 6 the school
    s = outdoor()
    s.school(120, 640)
    s.text(430, 278, 'SEKOLAH', 44, fill=(60, 90, 160))
    s.raef('flag', 1000, 860, 480)
    pages.append(s)

    # 7 into class, good morning
    s = Scene()
    s.room(wall=(255, 245, 215))
    s.rect(160, 120, 760, 420, (50, 110, 80))  # blackboard
    s.rect(150, 420, 770, 440, (160, 100, 60))
    s.text(460, 230, 'Selamat pagi!', 64)
    s.text(460, 330, 'Good morning!', 46, fill=(255, 240, 150))
    s.rect(880, 160, 1100, 400, (255, 255, 255), r=10)  # alphabet chart
    for i, ch in enumerate('ABCDEF'):
        s.text(925 + (i % 3) * 65, 225 + (i // 3) * 110, ch, 56, fill=[(230, 80, 80), (60, 150, 230), (60, 170, 90)][i % 3])
    s.raef('wave', 900, 860, 500)
    pages.append(s)

    # 8 read and colour
    s = Scene()
    s.room(wall=(230, 240, 255))
    s.raef('sit', 600, 690, 420)
    s.rect(200, 600, 1000, 650, (240, 190, 110), r=8)  # desk
    s.rect(240, 650, 270, 860, (180, 130, 70))
    s.rect(930, 650, 960, 860, (180, 130, 70))
    s.poly([(300, 600), (470, 560), (470, 600)], (255, 255, 255))  # open book
    s.poly([(470, 560), (640, 600), (470, 600)], (255, 255, 255))
    s.line([(330, 590), (440, 566)], fill=(150, 150, 150), w=3)
    s.line([(500, 570), (610, 594)], fill=(150, 150, 150), w=3)
    for i, c in enumerate([(230, 60, 60), (60, 140, 230), (250, 200, 40), (60, 180, 90)]):
        s.rect(720 + i * 50, 580, 740 + i * 50, 600, c, r=4)
        s.poly([(720 + i * 50, 580), (730 + i * 50, 560), (740 + i * 50, 580)], c)
    pages.append(s)

    # 9 break time, play ball
    s = outdoor()
    s.school(-200, 520, w=520, h=220)
    s.tree(1100, 600, 0.8)
    s.raef('kick', 560, 860, 520)
    s.ball(870, 700, 45)
    s.line([(810, 690), (790, 690)], w=4)
    s.line([(815, 715), (790, 720)], w=4)
    pages.append(s)

    # 10 home time, sunset
    s = outdoor(top=(255, 160, 110), bottom=(255, 220, 160), sun=False, clouds=False)
    s.sun(1000, 360, 80, color=(255, 150, 60))
    s.ground()
    s.school(100, 620)
    s.text(410, 258, 'SEKOLAH', 44, fill=(60, 90, 160))
    s.raef('cheer', 980, 870, 500)
    pages.append(s)
    return pages


# ---------------- Book 2: Raef ke taman permainan ----------------

def playground_pages():
    pages = []

    # 1 holiday, sunny
    s = outdoor()
    s.house(420, 640)
    s.tree(160, 650)
    s.flower(900, 760)
    s.flower(960, 790, (160, 120, 255))
    s.flower(1040, 770)
    s.raef('stand', 300, 860, 400)
    pages.append(s)

    # 2 let's go to the park
    s = outdoor()
    s.house(-120, 640)
    s.bush(520, 650)
    s.raef('wave', 780, 870, 560)
    pages.append(s)

    # 3 walk to the park
    s = outdoor()
    s.poly([(420, 540), (780, 540), (1200, 900), (0, 900)], (230, 210, 170))
    s.tree(160, 600)
    s.tree(1060, 600)
    s.bush(330, 600, 0.7)
    s.bush(880, 600, 0.7)
    s.raef('stand', 600, 860, 470)
    pages.append(s)

    # 4 slide
    s = outdoor()
    s.tree(1080, 600, 0.8)
    s.slide(260, 760)
    s.raef('cheer', 820, 870, 460)
    pages.append(s)

    # 5 swing
    s = outdoor()
    s.tree(120, 600, 0.8)
    s.swing(380, 800, seat_y=640)
    s.raef('sit', 580, 668, 300)
    pages.append(s)

    # 6 climb the net
    s = outdoor()
    s.net(380, 780)
    s.raef('flag', 590, 860, 440)
    s.tree(1080, 620, 0.8)
    pages.append(s)

    # 7 butterfly
    s = outdoor()
    for x in range(60, 1200, 110):
        s.flower(x, 820 + (x % 3) * 20, [(255, 120, 160), (160, 120, 255), (255, 170, 60)][x % 3])
    s.butterfly(850, 330, s=1.3)
    s.butterfly(1020, 470, (120, 170, 255), s=0.9)
    s.raef('wave', 450, 840, 500)
    pages.append(s)

    # 8 tired, drink water
    s = outdoor()
    s.tree(1000, 610)
    s.bench(330, 770)
    s.raef('sit', 470, 700, 330)
    s.paste(os.path.join(IMG, 'gifts', 'bottle.png'), 700, 690, h=130)
    pages.append(s)

    # 9 football on the field
    s = outdoor(ground=(110, 190, 85))
    s.rect(940, 420, 1160, 640, (255, 255, 255), outline=False)  # goal
    s.d.rectangle(box(940, 420, 1160, 640), outline=OL, width=LW)
    for i in range(1, 6):
        s.line([(940 + i * 37, 420), (940 + i * 37, 640)], fill=(200, 200, 200), w=2)
        s.line([(940, 420 + i * 37), (1160, 420 + i * 37)], fill=(200, 200, 200), w=2)
    s.raef('kick', 420, 860, 520)
    s.ball(740, 640, 45)
    pages.append(s)

    # 10 evening, go home happy
    s = outdoor(top=(255, 150, 110), bottom=(255, 215, 160), sun=False, clouds=False)
    s.sun(240, 380, 80, color=(255, 150, 60))
    s.ground()
    s.slide(560, 640)
    s.tree(1100, 620, 0.8)
    s.raef('thumb', 380, 870, 480)
    pages.append(s)
    return pages


def tiles():
    """Square pictures for the Learn&Play home tiles (assets/images/home/)."""
    out = os.path.join(IMG, 'home')
    # Quick Game: Raef on his adventure route with map pins
    s = outdoor()
    s.poly([(200, 900), (420, 560), (600, 560), (1000, 900)], (240, 220, 170), outline=False)
    for x, y, c in [(330, 640, (230, 70, 70)), (760, 700, (60, 140, 230)), (520, 560, (60, 170, 90))]:
        s.ellipse(x - 34, y - 90, x + 34, y - 22, c)
        s.poly([(x - 28, y - 50), (x + 28, y - 50), (x, y)], c)
        s.ellipse(x - 13, y - 69, x + 13, y - 43, (255, 255, 255), outline=False)
    s.tree(1040, 620, 0.8)
    s.raef('flag', 600, 900, 720)
    # Baca Buku: Raef sitting with a big open book
    b = Scene(top=(255, 236, 200), bottom=(255, 215, 170))
    b.room(wall=(255, 232, 195), floor=(205, 150, 100), fy=660)
    for i, c in enumerate([(230, 80, 80), (80, 140, 230), (250, 200, 50), (90, 180, 100), (200, 120, 220)]):
        b.rect(170 + i * 70, 190, 225 + i * 70, 420, c, r=6)  # bookshelf
    b.rect(150, 420, 540, 445, (160, 100, 60))
    b.raef('sit', 640, 790, 560)
    b.poly([(390, 720), (640, 650), (640, 800), (390, 860)], (255, 255, 255))
    b.poly([(640, 650), (890, 720), (890, 860), (640, 800)], (255, 255, 255))
    for k in range(4):
        b.line([(420, 750 + k * 22), (610, 700 + k * 22)], fill=(170, 170, 170), w=3)
        b.line([(670, 700 + k * 22), (860, 750 + k * 22)], fill=(170, 170, 170), w=3)
    os.makedirs(out, exist_ok=True)
    for name, sc in [('quick_game', s), ('baca_buku', b)]:
        im = sc.im.resize((W, H), Image.LANCZOS).convert('RGB')
        x0 = (W - H) // 2
        im.crop((x0, 0, x0 + H, H)).resize((600, 600), Image.LANCZOS).save(
            os.path.join(out, f'{name}.webp'), 'WEBP', quality=82, method=6)


def main():
    tiles()
    for book, pages in [('sekolah', school_pages()), ('taman', playground_pages())]:
        for i, s in enumerate(pages, 1):
            s.save(os.path.join(OUT, book, f'p{i:02d}.webp'))
        # cover = page that best shows the story
        cover = {'sekolah': 6, 'taman': 4}[book]
        pages[cover - 1].save(os.path.join(OUT, book, 'cover.webp'))
        print(book, len(pages), 'pages')


if __name__ == '__main__':
    main()
