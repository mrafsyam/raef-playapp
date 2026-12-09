"""Phone (portrait) layout of the Malaysia states map, made from
assets/maps/malaysia_states.json: Peninsular Malaysia fills the width so its
states are big enough to tap, and Sabah/Sarawak/Labuan sit smaller in the
empty corner at bottom-left. Writes assets/maps/malaysia_states_portrait.json."""
import json

B = {'sabah', 'sarawak', 'labuan'}
m = json.load(open('assets/maps/malaysia_states.json'))


def bbox(rs):
    xs = [v for r in rs for p in r['polys'] for v in p[0::2]]
    ys = [v for r in rs for p in r['polys'] for v in p[1::2]]
    return min(xs), min(ys), max(xs), max(ys)


pen = [r for r in m['regions'] if r['id'] not in B]
bor = [r for r in m['regions'] if r['id'] in B]
W = 1000
px0, py0, px1, py1 = bbox(pen)
ps = (W - 20) / (px1 - px0)
bx0, by0, bx1, by1 = bbox(bor)
bs = 0.44 * W / (bx1 - bx0)
pen_h = (py1 - py0) * ps
bor_h = (by1 - by0) * bs
H = pen_h + 0.5 * bor_h + 20


def move(r, s, x0, y0, ox, oy):
    return {'id': r['id'], 'polys': [[round((v - (x0 if i % 2 == 0 else y0)) * s + (ox if i % 2 == 0 else oy), 1)
                                     for i, v in enumerate(p)] for p in r['polys']]}


out = [move(r, ps, px0, py0, 10, 10) for r in pen]
out += [move(r, bs, bx0, by0, 10, H - bor_h - 10) for r in bor]
json.dump({'w': W, 'h': round(H), 'regions': out}, open('assets/maps/malaysia_states_portrait.json', 'w'), separators=(',', ':'))
print(W, round(H), round(ps, 3), round(bs, 3))
