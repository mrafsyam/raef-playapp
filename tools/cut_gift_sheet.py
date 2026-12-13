"""Cuts Raf's gift picture sheet (gifts on plain white in a grid) into one
transparent PNG per gift: assets/images/gifts/<id>.png.

    python tools/cut_gift_sheet.py <sheet.png> <cols> <rows> id1,id2,...   (left to right, top to bottom)
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

sheet, cols, rows, ids = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4].split(',')
# gifts with a big white hole inside (the yo-yo's string loop): clear those holes too
# (id or id:min_area, default 500 px)
holes = dict((h.split(':') + ['500'])[:2] for h in sys.argv[5].split(',')) if len(sys.argv) > 5 else {}
im = np.asarray(Image.open(sheet).convert('RGB')).astype(np.int16)
H, W, _ = im.shape
ch, cw = H / rows, W / cols
for n, gid in enumerate(ids):
    r, c = divmod(n, cols)
    cell = im[int(r * ch):int((r + 1) * ch), int(c * cw):int((c + 1) * cw)]
    lo = cell.min(axis=2)
    spread = cell.max(axis=2) - lo
    whiteish = (lo > 222) & (spread < 22)
    lab, _ = ndimage.label(whiteish)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge))
    if gid in holes:
        sizes = ndimage.sum(np.ones_like(lab), lab, range(lab.max() + 1))
        big = [i for i in range(1, lab.max() + 1) if sizes[i] > int(holes[gid])]
        bg |= np.isin(lab, big)
    # soft edge: background pixels next to the drawing fade by how white they are
    alpha = np.where(bg, np.clip((255 - lo) * 8, 0, 255), 255).astype(np.uint8)
    alpha = np.where(ndimage.binary_erosion(bg, iterations=2), 0, alpha).astype(np.uint8)
    # drop specks and sheet-edge lines: keep parts of the drawing that are big and off the cell border
    parts, k = ndimage.label(alpha > 24)
    keep = np.zeros_like(alpha, dtype=bool)
    for i in range(1, k + 1):
        m = parts == i
        on_edge = m[0].any() or m[-1].any() or m[:, 0].any() or m[:, -1].any()
        if m.sum() > 300 and not on_edge:
            keep |= m
    alpha = np.where(ndimage.binary_dilation(keep, iterations=2), alpha, 0).astype(np.uint8)
    ys, xs = np.where(alpha > 24)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgba = np.dstack([cell, alpha]).astype(np.uint8)[y0:y1, x0:x1]
    out = Image.fromarray(rgba, 'RGBA')
    s = 400 / max(out.size)
    if s < 1:
        out = out.resize((round(out.width * s), round(out.height * s)), Image.LANCZOS)
    out.save(f'assets/images/gifts/{gid}.png', optimize=True)
    print(gid, out.size)
