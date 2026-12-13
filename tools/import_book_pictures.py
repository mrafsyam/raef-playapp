"""Imports book pictures (e.g. downloaded from Gemini) into assets/images/books/<book>/.

Usage: python3 tools/import_book_pictures.py <book id> <folder>
Looks in <folder> for book_<id>_cover.* and book_<id>_p01..p14.*, resizes to 1200x900 webp.
"""
import glob
import os
import sys

from PIL import Image, ImageChops

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def trim_white_frame(im):
    """Cuts off a plain white border/frame that Gemini sometimes draws around a picture."""
    diff = ImageChops.difference(im, Image.new('RGB', im.size, (255, 255, 255))).convert('L')
    bb = diff.point(lambda v: 255 if v > 18 else 0).getbbox()
    if not bb:
        return im
    x0, y0, x1, y1 = bb
    w, h = im.size
    if x0 > w * 0.01 or y0 > h * 0.01 or x1 < w * 0.99 or y1 < h * 0.99:
        m = int(min(w, h) * 0.02)  # skip the rounded corners / frame line
        return im.crop((x0 + m, y0 + m, x1 - m, y1 - m))
    return im


def main(book, folder):
    out = os.path.join(ROOT, 'assets', 'images', 'books', book)
    os.makedirs(out, exist_ok=True)
    names = ['cover'] + [f'p{i:02d}' for i in range(1, 15)]
    names = [n for n in names if n in ("cover", "p01", "p02", "p03", "p04", "p05", "p06", "p07", "p08", "p09", "p10") or glob.glob(os.path.join(folder, f"book_{book}_{n}.*"))]
    for n in names:
        found = glob.glob(os.path.join(folder, f'book_{book}_{n}.*'))
        if not found:
            print('missing', n)
            continue
        im = Image.open(found[0]).convert('RGB')
        im = trim_white_frame(im)
        w, h = im.size
        if abs(w / h - 4 / 3) > 0.01:  # centre-crop to 4:3
            if w / h > 4 / 3:
                nw = int(h * 4 / 3)
                im = im.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
            else:
                nh = int(w * 3 / 4)
                im = im.crop((0, (h - nh) // 2, w, (h - nh) // 2 + nh))
        im.resize((1200, 900), Image.LANCZOS).save(os.path.join(out, f'{n}.webp'), 'WEBP', quality=82, method=6)
    print(book, 'imported')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
