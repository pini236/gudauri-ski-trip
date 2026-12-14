"""Shared helpers for the new-runs tools: the site's projection, the elevation model and the rule 4 checks.

The projection and the bilinear height lookup are the same as site/js/relief.js and site/js/app.js, so a line
checked here is checked against exactly what the site and the apps draw.
"""
import base64, json, math, struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TERRAIN = ROOT / 'site' / 'data' / 'terrain.json'
RUNS = ROOT / 'site' / 'data' / 'runs-and-lifts.json'


class Terrain:
    def __init__(self, path=TERRAIN):
        t = json.loads(Path(path).read_text(encoding='utf-8'))
        d = t['dem']
        raw = base64.b64decode(d['b64'])
        self.H = struct.unpack('<%dh' % (len(raw) // 2), raw)
        self.nx, self.ny = d['nx'], d['ny']
        self.x0, self.y0, self.x1, self.y1 = d['x0'], d['y0'], d['x1'], d['y1']
        self.sx = (self.x1 - self.x0) / (self.nx - 1)
        self.sy = (self.y1 - self.y0) / (self.ny - 1)
        self.lat0, self.lon0 = t['proj']['lat0'], t['proj']['lon0']
        self.kx = 111320 * math.cos(math.radians(self.lat0))
        self.ky = 111320

    def xy(self, lat, lon):
        return ((lon - self.lon0) * self.kx, -(lat - self.lat0) * self.ky)

    def latlon(self, x, y):
        return (self.lat0 - y / self.ky, self.lon0 + x / self.kx)

    def inside(self, lat, lon):
        x, y = self.xy(lat, lon)
        return self.x0 <= x <= self.x1 and self.y0 <= y <= self.y1

    def elev_xy(self, x, y):
        c = (x - self.x0) / self.sx
        r = (y - self.y0) / self.sy
        c = max(0.0, min(self.nx - 1.0001, c))
        r = max(0.0, min(self.ny - 1.0001, r))
        c0, r0 = int(c), int(r)
        fc, fr = c - c0, r - r0
        i = r0 * self.nx + c0
        H, nx = self.H, self.nx
        return (H[i] * (1 - fc) + H[i + 1] * fc) * (1 - fr) + (H[i + nx] * (1 - fc) + H[i + nx + 1] * fc) * fr

    def elev(self, lat, lon):
        return self.elev_xy(*self.xy(lat, lon))


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def length(xy):
    return sum(dist(xy[i], xy[i + 1]) for i in range(len(xy) - 1))


def resample(xy, step=10.0):
    """Points every `step` metres along the line (ends kept)."""
    out = [xy[0]]
    for i in range(len(xy) - 1):
        a, b = xy[i], xy[i + 1]
        d = dist(a, b)
        n = max(1, int(math.ceil(d / step)))
        for k in range(1, n + 1):
            f = k / n
            out.append((a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f))
    return out


def seg_dist(p, a, b):
    vx, vy = b[0] - a[0], b[1] - a[1]
    L2 = vx * vx + vy * vy
    if L2 == 0:
        return dist(p, a)
    f = max(0.0, min(1.0, ((p[0] - a[0]) * vx + (p[1] - a[1]) * vy) / L2))
    return math.hypot(p[0] - a[0] - f * vx, p[1] - a[1] - f * vy)


def line_dist(p, xy):
    return min(seg_dist(p, xy[i], xy[i + 1]) for i in range(len(xy) - 1)) if len(xy) > 1 else dist(p, xy[0])


def profile(T, xy, step=10.0):
    """Rule 4 numbers for a line in site metres: horizontal length, top and bottom heights, the accumulated
    counter-climb (every rise along the direction of travel, summed) and the largest single rise."""
    pts = resample(xy, step)
    hs = [T.elev_xy(*p) for p in pts]
    climb = 0.0
    low = hs[0]
    worst = 0.0
    for i in range(1, len(hs)):
        dh = hs[i] - hs[i - 1]
        if dh > 0:
            climb += dh
        low = min(low, hs[i])
        worst = max(worst, hs[i] - low)
    return {'len': round(length(xy)), 'top': round(hs[0]), 'bottom': round(hs[-1]), 'drop': round(hs[0] - hs[-1]),
            'climb': round(climb, 1), 'worst_rise': round(worst, 1), 'min': round(min(hs)), 'max': round(max(hs))}


class Resort:
    """Lift stations and piste lines of site/data/runs-and-lifts.json in site metres."""

    def __init__(self, T, path=RUNS):
        d = json.loads(Path(path).read_text(encoding='utf-8'))
        self.T = T
        self.lifts = []
        for l in d['lifts']:
            g = [T.xy(*p) for p in l['g']]
            self.lifts.append({'id': l['id'], 'name': l.get('name') or str(l['id']), 'kind': l.get('kind'),
                               'g': g, 'bottom': g[0], 'top': g[-1]})
            # a lift's g runs bottom to top in the data for most lifts; order the two ends by height to be safe
            e0, e1 = T.elev_xy(*g[0]), T.elev_xy(*g[-1])
            if e0 > e1:
                self.lifts[-1]['bottom'], self.lifts[-1]['top'] = g[-1], g[0]
        self.pistes = []
        for p in d['pistes']:
            for s in p['segs']:
                self.pistes.append({'key': p['key'], 'name': p.get('name') or p['key'], 'g': [T.xy(*q) for q in s['g']]})

    def piste(self, key):
        return [s['g'] for s in self.pistes if s['key'] == key]

    def near_stations(self, p, radius=200.0):
        out = []
        for l in self.lifts:
            for which in ('top', 'bottom'):
                d = dist(p, l[which])
                if d <= radius:
                    out.append((round(d), l['name'], which))
        return sorted(out)

    def near_pistes(self, p, radius=60.0):
        out = {}
        for s in self.pistes:
            d = line_dist(p, s['g'])
            if d <= radius:
                out[s['name']] = min(out.get(s['name'], 1e9), round(d))
        return sorted((d, n) for n, d in out.items())

    def off_piste_share(self, xy, radius=30.0, step=10.0):
        """Share of the line that is farther than `radius` from every piste already in the data."""
        pts = resample(xy, step)
        far = sum(1 for p in pts if all(line_dist(p, s['g']) > radius for s in self.pistes))
        return far / len(pts)
