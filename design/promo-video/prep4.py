#!/usr/bin/env python3
"""The real mountain for the 3D shots (m3d.js): the project's own elevation model, runs, lifts and peaks as one script file.

  python3 design/promo-video/prep4.py        ->  design/promo-video/assets/m3d-data.js

Geometry comes only from site/data/terrain.json, site/data/runs-and-lifts.json and site/data/places.json (the accuracy rules: nothing is invented).
"""
import json, math, os

HERE = os.path.dirname(os.path.abspath(__file__))
SITE = os.path.join(HERE, '..', '..', 'site', 'data')
t = json.load(open(os.path.join(SITE, 'terrain.json')))
r = json.load(open(os.path.join(SITE, 'runs-and-lifts.json')))
lat0, lon0 = t['proj']['lat0'], t['proj']['lon0']
kx, ky = 111320 * math.cos(lat0 * math.pi / 180), 111320
P = lambda p: [round((p[1] - lon0) * kx, 1), round(-(p[0] - lat0) * ky, 1)]   # as site/js/app.js: x east, y south, metres
out = {
    'dem': {k: t['dem'][k] for k in ('nx', 'ny', 'x0', 'y0', 'x1', 'y1', 'b64')},
    'peaks': t['peaks'],
    'pistes': [{'key': p['key'], 'color': p['color'], 'kind': p.get('kind', 'run'), 'ref': (p.get('refs') or [''])[0],
                'segs': [{'area': bool(s.get('area')), 'g': [P(q) for q in s['g']]} for s in p['segs']]} for p in r['pistes']],
    'lifts': [{'name': l.get('name'), 'kind': l['kind'], 'g': [P(q) for q in l['g']]} for l in r['lifts']],
}
# food and coffee places (site/data/places.json, from the open map), only those inside the elevation model: pins in the food shot
pl = json.load(open(os.path.join(SITE, 'places.json')))
d = out['dem']
out['food'] = [q for q in (P(p['ll']) for p in pl['places'] if p['kind'] in ('food', 'cafe')) if d['x0'] < q[0] < d['x1'] and d['y0'] < q[1] < d['y1']]
os.makedirs(os.path.join(HERE, 'assets'), exist_ok=True)
with open(os.path.join(HERE, 'assets', 'm3d-data.js'), 'w') as fh:
    fh.write('window.M3D_DATA=' + json.dumps(out, separators=(',', ':')) + ';\n')
print('m3d-data.js', os.path.getsize(os.path.join(HERE, 'assets', 'm3d-data.js')) // 1024, 'KB;', len(out['pistes']), 'runs,', len(out['lifts']), 'lifts')
