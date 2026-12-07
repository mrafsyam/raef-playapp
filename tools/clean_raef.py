import cv2, numpy as np, sys
from PIL import Image, ImageDraw, ImageFont
src, out = sys.argv[1], sys.argv[2]
im = np.array(Image.open(src).convert('RGBA'))
rgb = cv2.cvtColor(im[:, :, :3], cv2.COLOR_RGB2BGR)
H, W = rgb.shape[:2]
hsv = cv2.cvtColor(rgb, cv2.COLOR_BGR2HSV)
v = hsv[:, :, 2].astype(int); s = hsv[:, :, 1].astype(int)

mask = np.zeros((H, W), np.uint8)
# 1. chest logo: whole ellipse
cv2.ellipse(mask, (818, 1413), (170, 128), -4, 0, 360, 255, -1)
strap = ((hsv[:, :, 0] > 15) & (hsv[:, :, 0] < 40) & (s > 90) & (v > 120)).astype(np.uint8) * 255
strap[:, :958] = 0
strap = cv2.dilate(strap, np.ones((5, 5), np.uint8))
mask[strap > 0] = 0
mask[:, 966:] = 0
chest = mask.copy()
# 2. pants text + figure: bright / coloured pixels inside polygons
pants = np.zeros((H, W), np.uint8)
cv2.fillPoly(pants, [np.array([[595, 1880], [770, 1880], [775, 2275], [590, 2275]])], 255)
cv2.fillPoly(pants, [np.array([[778, 1860], [955, 1860], [955, 2170], [778, 2170]])], 255)
bright = ((v > 95) | (s > 90)).astype(np.uint8) * 255
m2 = cv2.bitwise_and(pants, bright)
m2 = cv2.dilate(m2, np.ones((7, 7), np.uint8), iterations=2)
# keep alpha region only (don't paint background)
m2[im[:, :, 3] < 128] = 0
mask = cv2.bitwise_or(mask, m2)
# 3. shoe charm text: yellow/orange pixels in box
shoe = np.zeros((H, W), np.uint8)
cv2.rectangle(shoe, (680, 2500), (765, 2615), 255, -1)
yellow = (((hsv[:, :, 0] > 8) & (hsv[:, :, 0] < 35) & (s > 80) & (v > 120))).astype(np.uint8) * 255
m3 = cv2.dilate(cv2.bitwise_and(shoe, yellow), np.ones((5, 5), np.uint8), iterations=2)
mask = cv2.bitwise_or(mask, m3)

# Chest + pants: fill with sampled cloth colour then blend texture
fill = cv2.inpaint(rgb, mask, 9, cv2.INPAINT_TELEA)
# For the big chest/pants areas, flatten to cloth colour with soft noise to avoid smears
cloth_mask = cv2.bitwise_and(mask, cv2.bitwise_not(m3))
ys, xs = np.where((v < 70) & (im[:, :, 3] > 200) & (np.arange(H)[:, None] > 1250) & (np.arange(H)[:, None] < 2300))
cloth = np.median(rgb[ys, xs], axis=0)
noise = np.random.default_rng(1).normal(0, 6, rgb.shape)
flat = np.clip(cloth + noise, 0, 255).astype(np.uint8)
flat = cv2.GaussianBlur(flat, (5, 5), 0)
soft = cv2.GaussianBlur(cloth_mask, (21, 21), 0).astype(float)[:, :, None] / 255
res = (fill * (1 - soft) + (0.6 * flat + 0.4 * fill) * soft).astype(np.uint8)
ring = cv2.dilate(chest, np.ones((41, 41), np.uint8)) & ~chest
ry, rx = np.where((ring > 0) & (v < 110) & (s < 80) & (im[:, :, 3] > 200))
shirt = np.median(rgb[ry, rx], axis=0)
tex = np.random.default_rng(2).normal(0, 9, rgb.shape)
tex = cv2.GaussianBlur(tex, (0, 0), 1.6) * 1.8
flat = np.clip(shirt + tex, 0, 255).astype(np.uint8)
cs = cv2.GaussianBlur(chest, (25, 25), 0).astype(float)[:, :, None] / 255
res = (res * (1 - cs) + flat * cs).astype(np.uint8)
res = cv2.cvtColor(res, cv2.COLOR_BGR2RGB)
out_im = Image.fromarray(np.dstack([res, im[:, :, 3]]))

# Raef's own emblem on the chest: yellow badge with "R"
d = ImageDraw.Draw(out_im)
cx, cy, r = 812, 1405, 118
import math
def star(rad):
    pts = []
    for i in range(10):
        rr = rad if i % 2 == 0 else rad * 0.5
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return pts
d.polygon(star(r + 12), fill=(30, 30, 36, 255))
d.polygon(star(r), fill=(255, 201, 40, 255))
try:
    f = ImageFont.truetype(sys.argv[3], 96)
    f.set_variation_by_axes([700, 100])
except Exception:
    f = ImageFont.load_default()
d.text((cx, cy + 12), 'R', font=f, fill=(30, 30, 36, 255), anchor='mm')
out_im = out_im.rotate(0)
out_im.save(out)
Image.fromarray(mask).save('/tmp/raef/mask.png')
