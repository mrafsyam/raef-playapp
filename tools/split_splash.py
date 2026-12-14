"""Split one of Raf's splash pictures into two layers (Option A).

  python tools/split_splash.py <picture.png> <id> <x0> <y0> <x1> <y1>

x0..y1 = a box around Raef as fractions of the picture (a bit generous).
Writes assets/images/splash/splash_<id>_bg.webp (Raef painted out) and
splash_<id>_raef.webp (Raef alone, transparent), and prints where Raef sits
(fractions of the picture) for assets/content/splashes.json "raef".
Needs: pip install "rembg[cpu]" opencv-python-headless
"""
import json, sys
import numpy as np
import cv2
from PIL import Image
from rembg import remove, new_session

src, sid = sys.argv[1], sys.argv[2]
x0, y0, x1, y1 = map(float, sys.argv[3:7])
# Optional: circle cx cy r (fractions of the width) that also belongs to Raef,
# e.g. a see-through space helmet the cut-out tool leaves behind.
circle = tuple(map(float, sys.argv[7:10])) if len(sys.argv) >= 10 else None
im = Image.open(src).convert('RGB')
W, H = im.size
box = (int(W * x0), int(H * y0), int(W * x1), int(H * y1))
cut = remove(im.crop(box), session=new_session('isnet-anime'))
a = np.array(cut)[:, :, 3]
a[a < 24] = 0
# Keep only Raef: the biggest blob (drops stray bits of the scene).
n, lab, st, _ = cv2.connectedComponentsWithStats(cv2.dilate((a > 0).astype(np.uint8), np.ones((9, 9), np.uint8)))
if n > 2:
    a[lab != 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))] = 0
if circle:
    cx, cy, r = circle
    ys, xs = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    inside = (xs + box[0] - cx * W) ** 2 + (ys + box[1] - cy * H) ** 2 <= (r * W) ** 2
    a[inside] = 255
# Fill holes inside Raef (white paper, eyes) so nothing shows through.
solid = (a > 0).astype(np.uint8)
flood = np.pad(1 - solid, 1, constant_values=1)
ff = flood.copy()
cv2.floodFill(ff, None, (0, 0), 2)
holes = (ff[1:-1, 1:-1] == 1)
a[holes] = 255
cut = im.crop(box).convert('RGBA')  # original colours (rembg blanks the holes)
cut.putalpha(Image.fromarray(a))
bb = cut.getbbox()
raef = cut.crop(bb)
# Raef layer: max 900 px tall (plenty for a phone or tablet).
if raef.height > 900:
    raef = raef.resize((round(raef.width * 900 / raef.height), 900), Image.LANCZOS)
raef.save(f"assets/images/splash/splash_{sid}_raef.webp", "WEBP", quality=82, method=6)
# Background: paint out Raef (mask grown so no outline is left).
mask = np.zeros((H, W), np.uint8)
mask[box[1]:box[3], box[0]:box[2]] = (a > 0).astype(np.uint8) * 255
mask = cv2.dilate(mask, np.ones((25, 25), np.uint8))
small = 0.5
bgr = cv2.cvtColor(np.array(im), cv2.COLOR_RGB2BGR)
s = cv2.resize(bgr, None, fx=small, fy=small, interpolation=cv2.INTER_AREA)
m = cv2.resize(mask, (s.shape[1], s.shape[0]), interpolation=cv2.INTER_NEAREST)
filled = cv2.inpaint(s, m, 9, cv2.INPAINT_TELEA)
bg = Image.fromarray(cv2.cvtColor(filled, cv2.COLOR_BGR2RGB)).resize((1280, 720), Image.LANCZOS)
bg.save(f'assets/images/splash/splash_{sid}_bg.webp', 'WEBP', quality=80, method=6)
gx0, gy0 = box[0] + bb[0], box[1] + bb[1]
gx1, gy1 = box[0] + bb[2], box[1] + bb[3]
print(json.dumps({'x': round(gx0 / W, 4), 'y': round(gy0 / H, 4), 'w': round((gx1 - gx0) / W, 4), 'h': round((gy1 - gy0) / H, 4)}))
