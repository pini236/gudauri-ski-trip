#!/usr/bin/env python3
"""How many public GPS recordings ski along a candidate line (the method of research/missing-runs/).

Input: a folder of OSM `trackpoints` pages saved as p0.gpx, p1.gpx, ... (public data; read with
  curl "https://api.openstreetmap.org/api/0.6/trackpoints?bbox=44.46,42.46,44.52,42.56&page=N")
and a line as JSON [[lat, lon], ...] (or an object with "g").
A recording SUPPORTS the line when its winter (December to April), downhill, ski-speed (2 to 30 m/s)
points lie within 25 m of the line along at least 60 % of the part of the line that is not already a
run in our data (farther than 40 m from every run). Only trace ids are printed, never user names.
Usage: python3 tools/newruns/gps_support.py pages/ line.json [--all-seasons]
"""
import argparse, json, re, sys
import xml.etree.ElementTree as ET
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geo import Terrain, Resort, dist, line_dist


def uniform(xy, step):
    """Points exactly `step` metres apart along the line."""
    out, carry = [xy[0]], 0.0
    for a, b in zip(xy, xy[1:]):
        d = dist(a, b)
        pos = step - carry
        while pos <= d:
            f = pos / d
            out.append((a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f))
            pos += step
        carry = (carry + d) % step
    return out


def traces(folder):
    """trace key -> [(lat, lon, epoch or None)], in file order (the API keeps a trace's points in order)."""
    out = defaultdict(list)
    anon = 0
    for f in sorted(Path(folder).glob('p*.gpx'), key=lambda p: int(re.sub(r'\D', '', p.stem) or 0)):
        key = None
        for ev, el in ET.iterparse(str(f), events=('start', 'end')):
            tag = el.tag.rsplit('}', 1)[-1]
            if ev == 'start' and tag == 'trk':
                key = None
            elif ev == 'end' and tag == 'url':
                m = re.search(r'/traces/(\d+)', el.text or '')
                key = m.group(1) if m else None
            elif ev == 'start' and tag == 'trkseg' and key is None:
                anon += 1
                key = f'anon-{f.stem}-{anon}'
            elif ev == 'end' and tag == 'trkpt':
                t = None
                for c in el:
                    if c.tag.endswith('time') and c.text:
                        try:
                            t = datetime.fromisoformat(c.text.replace('Z', '+00:00')).timestamp()
                        except ValueError:
                            pass
                out[key].append((float(el.get('lat')), float(el.get('lon')), t))
                el.clear()
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('pages')
    ap.add_argument('line')
    ap.add_argument('--all-seasons', action='store_true')
    ap.add_argument('--near', type=float, default=25.0)
    a = ap.parse_args()
    T = Terrain()
    R = Resort(T)
    g = json.loads(Path(a.line).read_text())
    g = g['g'] if isinstance(g, dict) else g
    line = uniform([T.xy(*p) for p in g], 20.0)
    new = [i for i, p in enumerate(line) if all(line_dist(p, s['g']) > 40 for s in R.pistes)]
    print(f'line: {len(line) * 20} m, of which {len(new) * 20} m is not a run already in the data')
    if not new:
        return
    xs = [line[i][0] for i in new]
    ys = [line[i][1] for i in new]
    box = (min(xs) - 60, max(xs) + 60, min(ys) - 60, max(ys) + 60)
    rows = []
    tr = traces(a.pages)
    for key, pts in tr.items():
        hit = set()
        downhill = uphill = 0
        years = set()
        for i in range(1, len(pts)):
            (la0, lo0, t0), (la1, lo1, t1) = pts[i - 1], pts[i]
            if t0 is None or t1 is None or not 0 < t1 - t0 <= 30:
                continue
            d = datetime.fromtimestamp(t1, timezone.utc)
            if not a.all_seasons and d.month not in (12, 1, 2, 3, 4):
                continue
            p0, p1 = T.xy(la0, lo0), T.xy(la1, lo1)
            if not (box[0] <= p1[0] <= box[1] and box[2] <= p1[1] <= box[3]):
                continue
            v = dist(p0, p1) / (t1 - t0)
            if not 2 <= v <= 30:
                continue
            dh = T.elev_xy(*p1) - T.elev_xy(*p0)
            near = [j for j in new if dist(line[j], p1) <= a.near]
            if not near:
                continue
            if dh <= 0:
                downhill += 1
                hit.update(near)
                years.add(d.year if d.month < 8 else d.year + 1)
            else:
                uphill += 1
        if hit:
            hs = sorted(round(T.elev_xy(*line[j])) for j in hit)
            rows.append((len(hit) / len(new), key, downhill, uphill, sorted(years), f'{hs[-1]}-{hs[0]} m'))
    rows.sort(reverse=True)
    print(f'{len(tr)} recordings read; {len(rows)} have ski-speed downhill points on the new part')
    for share, key, dn, up, years, span in rows[:15]:
        print(f'  trace {key}: covers {share * 100:.0f} % of the new part, {dn} downhill points, {up} uphill, winters {years}, heights {span}')
    print('supporting recordings (60 % or more):', sum(1 for r in rows if r[0] >= 0.6))


if __name__ == '__main__':
    main()
