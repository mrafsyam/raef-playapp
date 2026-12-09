# Converts GeoJSON to a compact app map format: {"w":W,"h":H,"regions":[{"id","polys":[[x,y,x,y...]]}]}
import json, math, sys
def dp(pts, eps):
    if len(pts) < 3: return pts
    a, b = pts[0], pts[-1]; dmax, idx = 0, 0
    ax, ay = a; bx, by = b; L = math.hypot(bx-ax, by-ay) or 1e-12
    for i in range(1, len(pts)-1):
        px, py = pts[i]
        d = abs((by-ay)*px-(bx-ax)*py+bx*ay-by*ax)/L if (ax,ay)!=(bx,by) else math.hypot(px-ax,py-ay)
        if d > dmax: dmax, idx = d, i
    if dmax > eps:
        return dp(pts[:idx+1], eps)[:-1] + dp(pts[idx:], eps)
    return [a, b]
def polys(g):
    if g['type'] == 'Polygon': return [g['coordinates']]
    return g['coordinates']
def build(features, idf, eps, width, minarea, bbox=None, lat0=None, shift=None):
    rings = []
    for f in features:
        rid = idf(f)
        if rid is None: continue
        dx = (shift or {}).get(rid, 0)
        dx, dy = dx if isinstance(dx, tuple) else (dx, 0)
        for p in polys(f['geometry']):
            rings.append((rid, [[pt[0]+dx, pt[1]+dy] for pt in p[0]]))
    if lat0 is None:
        lats = [pt[1] for _, r in rings for pt in r]; lat0 = (min(lats)+max(lats))/2
    k = math.cos(math.radians(lat0))
    proj = lambda lon, lat: (lon*k, -lat)
    pr = [(rid, [proj(*pt[:2]) for pt in r]) for rid, r in rings]
    xs = [x for _, r in pr for x, _ in r]; ys = [y for _, r in pr for _, y in r]
    if bbox: x0, y0, x1, y1 = bbox
    else: x0, y0, x1, y1 = min(xs), min(ys), max(xs), max(ys)
    s = width/(x1-x0); H = (y1-y0)*s
    out = {}
    for rid, r in pr:
        pts = [((x-x0)*s, (y-y0)*s) for x, y in r]
        area = abs(sum(pts[i][0]*pts[i-1][1]-pts[i-1][0]*pts[i][1] for i in range(len(pts))))/2
        if area < minarea and rid in out: continue
        pts = dp(pts, eps)
        if len(pts) < 3: continue
        out.setdefault(rid, []).append([round(v, 1) for p in pts for v in p])
    return {"w": round(width), "h": round(H), "regions": [{"id": k2, "polys": v} for k2, v in out.items()]}
if __name__ == '__main__':
    mode, src, dst = sys.argv[1:4]
    d = json.load(open(src))
    if mode == 'my':
        ids = {'KDH':'kedah','KTN':'kelantan','PRK':'perak','PNG':'penang','KUL':'kuala-lumpur','NSN':'negeri-sembilan','MLK':'malacca','PLS':'perlis','PHG':'pahang','TRG':'terengganu','PJY':'putrajaya','LBN':'labuan','SGR':'selangor','SBH':'sabah','JHR':'johor','SWK':'sarawak'}
        m = build(d['features'], lambda f: ids[f['properties']['state_code']], 1.2, 1000, 4, shift={'sabah':-4,'sarawak':-4,'labuan':-4})
    elif mode == 'myp':  # old portrait layout; the app now uses tools/map_portrait.py instead
        ids = {'KDH':'kedah','KTN':'kelantan','PRK':'perak','PNG':'penang','KUL':'kuala-lumpur','NSN':'negeri-sembilan','MLK':'malacca','PLS':'perlis','PHG':'pahang','TRG':'terengganu','PJY':'putrajaya','LBN':'labuan','SGR':'selangor','SBH':'sabah','JHR':'johor','SWK':'sarawak'}
        b = (-10.5, -7.0)
        m = build(d['features'], lambda f: ids[f['properties']['state_code']], 1.2, 1000, 4, shift={'sabah': b, 'sarawak': b, 'labuan': b}, lat0=4)
    elif mode == 'sea':  # Southeast Asia countries (Natural Earth admin 0, 50m)
        ids = {'VNM': 'vietnam', 'TLS': 'timor-leste', 'THA': 'thailand', 'SGP': 'singapore', 'PHL': 'philippines',
               'MYS': 'malaysia', 'LAO': 'laos', 'IDN': 'indonesia', 'KHM': 'cambodia', 'MMR': 'myanmar', 'BRN': 'brunei'}
        def idf(f):
            return ids.get(f['properties']['ADM0_A3'])
        m = build(d['features'], idf, 1.0, 1000, 3, bbox=(92 * math.cos(math.radians(8)), -29, 142 * math.cos(math.radians(8)), 11), lat0=8)
    else:
        cont = {'Asia':'asia','Europe':'europe','Africa':'africa','North America':'north-america','South America':'south-america','Oceania':'oceania','Antarctica':None,'Seven seas (open ocean)':None}
        def idf(f):
            c = cont.get(f['properties']['CONTINENT'])
            return c
        m = build(d['features'], idf, 1.0, 1000, 3, bbox=(-180*math.cos(0), -84, 180, 58), lat0=0)
    json.dump(m, open(dst, 'w'), separators=(',', ':'))
    print(dst, m['w'], m['h'], [(r['id'], len(r['polys'])) for r in m['regions']])
