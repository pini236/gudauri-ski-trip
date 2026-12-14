#!/usr/bin/env python3
"""List every OSM way inside a corridor and rank chains of them as candidates for a new run.

Read only. Input: an OSM XML file saved from the API `map` call (never fetched here), for example
  curl -o map.osm "https://api.openstreetmap.org/api/0.6/map?bbox=44.44,42.44,44.56,42.54"
Usage:
  python3 tools/newruns/corridor.py map.osm --between "Tatra 1" "Tatra 2" [--buffer 80] [--json out.json]
  python3 tools/newruns/corridor.py map.osm --around-lift Kobi --buffer 600
  python3 tools/newruns/corridor.py map.osm --bbox 42.49,44.49,42.50,44.51

It prints (1) every way with a part inside the corridor, with its tags, version, date, length inside and
heights from site/data/terrain.json, and (2) chains of non-piste ways that go from near the corridor's top
to near its bottom, each with the rule 4 numbers. A chain is a CANDIDATE only: an OSM track proves that a
track exists, not that the run follows it (docs/handoff/2026-12-13-new-runs-geometry-2/REPORT.md).
"""
import argparse, heapq, json, sys
import xml.etree.ElementTree as ET
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geo import Terrain, Resort, dist, length, line_dist, profile, resample


def read_osm(path, T):
    nodes, ways = {}, []
    for ev, el in ET.iterparse(path, events=('end',)):
        if el.tag == 'node':
            nodes[el.get('id')] = (float(el.get('lat')), float(el.get('lon')))
            el.clear()
        elif el.tag == 'way':
            tags = {t.get('k'): t.get('v') for t in el.findall('tag')}
            nds = [n.get('ref') for n in el.findall('nd')]
            ways.append({'id': int(el.get('id')), 'v': int(el.get('version')), 'ts': el.get('timestamp')[:10],
                         'cs': int(el.get('changeset')), 'tags': tags, 'nds': nds})
            el.clear()
    for w in ways:
        w['ll'] = [nodes[n] for n in w['nds'] if n in nodes]
        w['xy'] = [T.xy(*p) for p in w['ll']]
    return nodes, ways


def point_in_poly(p, poly):
    x, y = p
    inside = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            inside = not inside
        j = i
    return inside


def kind(tags):
    for k in ('piste:type', 'aerialway', 'highway', 'waterway', 'power', 'man_made', 'natural', 'landuse', 'barrier',
              'building', 'leisure'):
        if k in tags:
            return f'{k}={tags[k]}'
    return ','.join(f'{k}={v}' for k, v in list(tags.items())[:2]) or '(no tags)'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('osm')
    ap.add_argument('--between', nargs=2, metavar=('PISTE_A', 'PISTE_B'))
    ap.add_argument('--around-lift')
    ap.add_argument('--bbox', help='lat0,lon0,lat1,lon1')
    ap.add_argument('--buffer', type=float, default=80.0)
    ap.add_argument('--top', help='lat,lon of the expected start (default: the shared start of --between)')
    ap.add_argument('--bottom', help='lat,lon of the expected end')
    ap.add_argument('--target-len', type=float, help="MTA's length in metres, for the ranking")
    ap.add_argument('--join', type=float, default=25.0, help='gap in metres bridged between two ways that do not share a node')
    ap.add_argument('--json')
    a = ap.parse_args()

    T = Terrain()
    R = Resort(T)
    _, ways = read_osm(a.osm, T)

    top = bottom = None
    if a.between:
        A = max(R.piste(a.between[0]), key=length)
        B = max(R.piste(a.between[1]), key=length)
        poly = A + B[::-1]
        top, bottom = A[0], A[-1]

        def inside(p):
            return point_in_poly(p, poly) or line_dist(p, A) <= a.buffer or line_dist(p, B) <= a.buffer
    elif a.around_lift:
        L = next(l for l in R.lifts if l['name'] == a.around_lift)
        top, bottom = L['top'], L['bottom']

        def inside(p):
            return line_dist(p, L['g']) <= a.buffer
    else:
        la0, lo0, la1, lo1 = map(float, a.bbox.split(','))
        x0, y0 = T.xy(max(la0, la1), min(lo0, lo1))
        x1, y1 = T.xy(min(la0, la1), max(lo0, lo1))

        def inside(p):
            return x0 <= p[0] <= x1 and y0 <= p[1] <= y1
    if a.top:
        top = T.xy(*map(float, a.top.split(',')))
    if a.bottom:
        bottom = T.xy(*map(float, a.bottom.split(',')))

    rows = []
    for w in ways:
        if len(w['xy']) < 2 or 'building' in w['tags']:
            continue
        pts = resample(w['xy'], 10.0)
        ins = [p for p in pts if inside(p)]
        if len(ins) < 2:
            continue
        hs = [T.elev_xy(*p) for p in ins]
        rows.append({'id': w['id'], 'v': w['v'], 'date': w['ts'], 'changeset': w['cs'], 'kind': kind(w['tags']),
                     'name': w['tags'].get('name', ''), 'tags': w['tags'], 'len': round(length(w['xy'])),
                     'len_inside': (len(ins) - 1) * 10, 'hmax': round(max(hs)), 'hmin': round(min(hs)),
                     'off_piste': round(R.off_piste_share(w['xy']), 2)})
    rows.sort(key=lambda r: (r['kind'], -r['len_inside']))
    print(f'{len(rows)} ways with a part inside the corridor')
    for r in rows:
        extra = {k: v for k, v in r['tags'].items() if k not in ('name',) and f'{k}={v}' != r['kind']}
        print(f"  way {r['id']} v{r['v']} {r['date']} {r['kind']:28s} {r['name'][:24]:24s} len {r['len']:5d} "
              f"inside {r['len_inside']:5d} h {r['hmax']}-{r['hmin']} off-piste {r['off_piste']:.2f} {json.dumps(extra, ensure_ascii=False)[:160]}")

    chains = []
    if top and bottom:
        # graph of non-piste, non-lift linear ways (tracks, paths, roads, anything else that is a line)
        use = [w for w in ways if len(w['xy']) >= 2 and 'piste:type' not in w['tags'] and 'aerialway' not in w['tags']
               and 'building' not in w['tags'] and w['tags'] and w['nds'][0] != w['nds'][-1]
               and any(inside(p) for p in w['xy'])]
        pos, adj = {}, {}

        def edge(u, v, d, wid):
            adj.setdefault(u, []).append((v, d, wid))
            adj.setdefault(v, []).append((u, d, wid))
        for w in use:
            for i in range(len(w['nds']) - 1):
                u, v = w['nds'][i], w['nds'][i + 1]
                if i < len(w['xy']) - 1:
                    pos[u], pos[v] = w['xy'][i], w['xy'][i + 1]
                    edge(u, v, dist(w['xy'][i], w['xy'][i + 1]), w['id'])
        ids = list(pos)
        for i, u in enumerate(ids):  # bridge small gaps between ways that are not joined in OSM
            for v in ids[i + 1:]:
                d = dist(pos[u], pos[v])
                if 0 < d <= a.join and not any(x[0] == v for x in adj.get(u, [])):
                    edge(u, v, d, 0)
        starts = sorted((dist(pos[n], top), n) for n in ids if dist(pos[n], top) <= 200)
        ends = {n for n in ids if dist(pos[n], bottom) <= 200}
        print(f'\ngraph: {len(use)} ways, {len(ids)} nodes; {len(starts)} nodes within 200 m of the top, {len(ends)} of the bottom')
        seen_paths = set()
        for _, s in starts[:6]:
            # shortest path that never climbs more than 3 m per edge (a run does not go uphill)
            best = {s: 0.0}
            prev = {}
            pq = [(0.0, s)]
            while pq:
                d, u = heapq.heappop(pq)
                if d > best.get(u, 1e18):
                    continue
                hu = T.elev_xy(*pos[u])
                for v, w_, wid in adj.get(u, []):
                    if T.elev_xy(*pos[v]) - hu > 3:
                        continue
                    nd = d + w_
                    if nd < best.get(v, 1e18):
                        best[v] = nd
                        prev[v] = (u, wid)
                        heapq.heappush(pq, (nd, v))
            reach = [n for n in ends if n in best]
            if not reach:
                continue
            e = min(reach, key=lambda n: best[n] + dist(pos[n], bottom))
            path, wids = [e], []
            while path[-1] != s:
                u, wid = prev[path[-1]]
                wids.append(wid)
                path.append(u)
            path.reverse()
            wids.reverse()
            key = tuple(path)
            if key in seen_paths:
                continue
            seen_paths.add(key)
            xy = [pos[n] for n in path]
            order = []
            for wid in wids:
                if not order or order[-1] != wid:
                    order.append(wid)
            pr = profile(T, xy)
            chains.append({'ways': order, 'profile': pr, 'start_gap': round(dist(xy[0], top)),
                           'end_gap': round(dist(xy[-1], bottom)), 'off_piste': round(R.off_piste_share(xy), 2),
                           'bridged_m': round(sum(dist(pos[path[i]], pos[path[i + 1]]) for i in range(len(wids)) if wids[i] == 0)),
                           'g': [[round(v, 6) for v in T.latlon(*p)] for p in xy]})
        for c in chains:
            print('  chain', c['ways'], c['profile'], 'start gap', c['start_gap'], 'end gap', c['end_gap'],
                  'off-piste share', c['off_piste'], 'bridged', c['bridged_m'])
        if not chains:
            print('  no chain of non-piste ways joins the top to the bottom without climbing')
    if a.json:
        Path(a.json).write_text(json.dumps({'ways': rows, 'chains': chains}, ensure_ascii=False, indent=1))


if __name__ == '__main__':
    main()
