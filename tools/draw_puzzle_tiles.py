"""Home tile pictures for Brain Teaser and Jom Tulis (assets/images/home/).
Uses the scene helpers from draw_books.py. Run: python tools/draw_puzzle_tiles.py"""
import os
import random

from PIL import Image, ImageDraw

from draw_books import IMG, OL, S, W, H, Scene, outdoor


def brain_teaser():
    s = outdoor()
    d = s.d
    # a hedge maze seen from above, on the grass
    x0, y0, cell, n, m = 190, 330, 86, 7, 5
    s.rect(x0 - 20, y0 - 20, x0 + n * cell + 20, y0 + m * cell + 20, (245, 232, 190), r=30)
    path = [(0, 0), (1, 0), (1, 1), (2, 1), (3, 1), (3, 2), (4, 2), (4, 3), (5, 3), (6, 3), (6, 4)]
    steps = {frozenset(p) for p in zip(path, path[1:])}
    rnd = random.Random(7)
    hedge = (70, 150, 70)
    walls = []
    for c in range(n):
        for r in range(m):
            if c < n - 1 and rnd.random() < 0.45 and frozenset([(c, r), (c + 1, r)]) not in steps:
                walls.append(((x0 + (c + 1) * cell, y0 + r * cell), (x0 + (c + 1) * cell, y0 + (r + 1) * cell)))
            if r < m - 1 and rnd.random() < 0.45 and frozenset([(c, r), (c, r + 1)]) not in steps:
                walls.append(((x0 + c * cell, y0 + (r + 1) * cell), (x0 + (c + 1) * cell, y0 + (r + 1) * cell)))
    walls += [((x0, y0), (x0 + n * cell, y0)), ((x0, y0 + cell), (x0, y0 + m * cell)),
              ((x0, y0 + m * cell), (x0 + n * cell, y0 + m * cell)), ((x0 + n * cell, y0), (x0 + n * cell, y0 + (m - 1) * cell))]
    pts = [(x0 + (c + 0.5) * cell, y0 + (r + 0.5) * cell) for c, r in path]
    s.line(pts, fill=(255, 154, 60), w=30)
    for a, b in walls:
        s.line([a, b], fill=hedge, w=22)
    # goal star
    gx, gy = x0 + 6.5 * cell, y0 + 4.5 * cell
    s.ellipse(gx - 36, gy - 36, gx + 36, gy + 36, (255, 214, 64))
    s.raef('thumb', 905, 890, 540)
    return s


def jom_tulis():
    s = Scene(top=(220, 205, 255), bottom=(240, 232, 255))
    s.room(wall=(235, 225, 255), floor=(190, 160, 220), fy=700)
    # notebook page with ruled lines and a half-traced "BA"
    s.rect(165, 170, 740, 760, (255, 255, 255), r=24)
    for y in (300, 470, 640):
        s.line([(195, y), (710, y)], fill=(150, 190, 240), w=4)
    s.line([(195, 385), (710, 385)], fill=(200, 215, 245), w=3)
    def dotted(pts):
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            k = int(max(abs(bx - ax), abs(by - ay)) / 22) + 1
            for i in range(k + 1):
                x, y = ax + (bx - ax) * i / k, ay + (by - ay) * i / k
                s.ellipse(x - 7, y - 7, x + 7, y + 7, (120, 120, 120), outline=False)
    # B (traced in green) and A (dotted)
    s.line([(270, 300), (270, 640)], fill=(67, 182, 73), w=34)
    s.line([(270, 300), (360, 300), (405, 340), (405, 430), (360, 470), (270, 470)], fill=(67, 182, 73), w=34)
    dotted([(270, 470), (370, 470), (420, 515), (420, 600), (370, 640), (270, 640)])
    dotted([(590, 300), (500, 640)])
    dotted([(590, 300), (680, 640)])
    dotted([(530, 520), (650, 520)])
    s.ellipse(578, 288, 602, 312, (67, 182, 73))
    # big pencil
    s.poly([(700, 640), (860, 330), (910, 360), (750, 670)], (255, 200, 50))
    s.poly([(700, 640), (750, 670), (690, 710)], (245, 215, 170))
    s.poly([(690, 710), (700, 684), (712, 696)], OL)
    s.raef('wave', 905, 900, 520)
    return s


def main():
    out = os.path.join(IMG, 'home')
    for name, sc in [('brain_teaser', brain_teaser()), ('jom_tulis', jom_tulis())]:
        im = sc.im.resize((W, H), Image.LANCZOS).convert('RGB')
        x0 = (W - H) // 2
        im.crop((x0, 0, x0 + H, H)).resize((600, 600), Image.LANCZOS).save(
            os.path.join(out, f'{name}.webp'), 'WEBP', quality=82, method=6)
        print(name)


if __name__ == '__main__':
    main()
