#!/usr/bin/env python3
"""Turn a GPX recording into checked candidate lines for a new run.

Usage:
  python3 tools/newruns/gpx_candidate.py ride.gpx --name "Tatra 3" --expect-len 3000 \
      [--source "recording by a tester, 21.12.2026, app X"] [--out out/] [--min-len 300]

What it does (nothing is snapped to anything: the line is the recording, thinned):
  1. reads every track point (lat, lon, time; GPX 1.0 and 1.1);
  2. drops standing (under 1 m/s) and every stretch that gains height (a lift ride, a walk up), using
     the height of site/data/terrain.json under each point, never the phone's own height;
  3. keeps each continuous descent (speed 1.5 to 35 m/s) as one candidate line, smoothed over five
     readings (GPS jitter) and thinned to 5 m;
  4. runs the accuracy rule 4 checks on each: continuous descent (accumulated counter-climb up to
     10 m), start and end within 200 m of a lift station or 60 m of a run already in the data, and
     the length against MTA's (--expect-len, within 15 %);
  5. writes <out>/<name>-candidates.json (each line as [lat, lon] with its checks and a ready
     `research` object: conf, status, notes, sources, gps) and <out>/<name>-preview.svg.

One recording gives confidence `low`; two independent recordings that agree `medium`; agreement with
an OSM way `high` (the scale already used in site/data/runs-and-lifts.json). The tool never writes
into site/data: adding a line to the map is a separate, reviewed step.
A GPX file may hold personal data (times, a name): keep recordings out of the repo.
"""
import argparse, json, math, re, sys
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geo import Terrain, Resort, dist, length, line_dist, profile, resample, seg_dist

STAND_MPS = 1.0      # slower than this is standing
RUN_MIN_MPS = 1.5    # a descent moves at least this fast on average
RUN_MAX_MPS = 35.0   # faster than this is a GPS jump
GAP_S = 45           # a longer hole in the recording splits it
PAUSE_S = 90         # a stop shorter than this inside a descent does not split it
RISE_M = 12.0        # a rise larger than this ends the descent (a lift or a walk up)
CLIMB_MAX = 10.0     # rule 4: accumulated counter-climb
STATION_M = 200.0    # rule 4: an end within this of a lift station
PISTE_M = 60.0       # rule 4: or within this of a run
LEN_TOL = 0.15       # length against MTA's


def parse_time(s):
    s = s.strip().replace('Z', '+00:00')
    try:
        t = datetime.fromisoformat(s)
    except ValueError:
        t = datetime.fromisoformat(re.sub(r'\.\d+', '', s))
    if t.tzinfo is None:
        t = t.replace(tzinfo=timezone.utc)
    return t.timestamp()


def read_gpx(path):
    """[[(lat, lon, t or None), ...] per track segment]"""
    segs = []
    cur = None
    for ev, el in ET.iterparse(str(path), events=('start', 'end')):
        tag = el.tag.rsplit('}', 1)[-1]
        if ev == 'start' and tag in ('trkseg', 'rte'):
            cur = []
            segs.append(cur)
        elif ev == 'end' and tag in ('trkpt', 'rtept'):
            if cur is None:
                cur = []
                segs.append(cur)
            t = None
            for c in el:
                if c.tag.rsplit('}', 1)[-1] == 'time' and c.text:
                    try:
                        t = parse_time(c.text)
                    except ValueError:
                        t = None
            cur.append((float(el.get('lat')), float(el.get('lon')), t))
            el.clear()
    return [s for s in segs if len(s) >= 2]


def simplify(xy, tol=5.0):
    """Douglas-Peucker: thins the recording, moves no point."""
    if len(xy) < 3:
        return list(xy)
    keep = [False] * len(xy)
    keep[0] = keep[-1] = True
    stack = [(0, len(xy) - 1)]
    while stack:
        a, b = stack.pop()
        worst, wi = 0.0, None
        for i in range(a + 1, b):
            d = seg_dist(xy[i], xy[a], xy[b])
            if d > worst:
                worst, wi = d, i
        if wi is not None and worst > tol:
            keep[wi] = True
            stack += [(a, wi), (wi, b)]
    return [p for p, k in zip(xy, keep) if k]


def smooth(xy, n=5):
    """Running mean over n readings: takes out the second-to-second GPS jitter that would inflate the length."""
    if len(xy) < n + 2:
        return list(xy)
    h = n // 2
    out = [xy[0]]
    for i in range(1, len(xy) - 1):
        a, b = max(0, i - h), min(len(xy), i + h + 1)
        out.append((sum(p[0] for p in xy[a:b]) / (b - a), sum(p[1] for p in xy[a:b]) / (b - a)))
    out.append(xy[-1])
    return out


def descents(T, seg):
    """Split one recorded segment into descents. Points are (lat, lon, t)."""
    pts = [(T.xy(la, lo), t) for la, lo, t in seg if T.inside(la, lo)]
    if len(pts) < 2:
        return []
    timed = all(t is not None for _, t in pts)
    if not timed:
        # no times: the whole segment is one line, turned to run downhill; speed cannot be checked
        xy = [p for p, _ in pts]
        if T.elev_xy(*xy[0]) < T.elev_xy(*xy[-1]):
            xy.reverse()
        return [{'xy': xy, 'timed': False, 'secs': None}]
    out, cur = [], []

    def close():
        if len(cur) >= 2:
            out.append({'xy': [p for p, _ in cur], 'timed': True, 'secs': cur[-1][1] - cur[0][1]})
        cur.clear()
    low = None          # lowest height seen in the current descent
    still_since = None  # time the skier stopped
    for i in range(1, len(pts)):
        (a, ta), (b, tb) = pts[i - 1], pts[i]
        dt = tb - ta
        if dt <= 0:
            continue
        v = dist(a, b) / dt
        h = T.elev_xy(*b)
        if dt > GAP_S or v > RUN_MAX_MPS:
            close()
            low = still_since = None
            continue
        if v < STAND_MPS:
            if still_since is None:
                still_since = ta
            if tb - still_since > PAUSE_S:
                close()
                low = None
            continue
        still_since = None
        if low is not None and h - low > RISE_M:   # going up: a lift or a climb, not the run
            close()
            low = None
            continue
        if not cur:
            cur.append((a, ta))
            low = T.elev_xy(*a)
        cur.append((b, tb))
        low = min(low, h)
    close()
    # a descent must actually go down and move like a skier
    good = []
    for d in out:
        xy = d['xy']
        drop = T.elev_xy(*xy[0]) - T.elev_xy(*xy[-1])
        L = length(xy)
        if drop > 20 and d['secs'] > 0 and L / d['secs'] >= RUN_MIN_MPS:
            # trim a rising head or tail (the lift's last metres before the skier turned downhill)
            hs = [T.elev_xy(*p) for p in xy]
            i0 = max(range(len(hs)), key=lambda i: hs[i] if i < len(hs) // 2 else -1e9)
            i1 = min(range(len(hs)), key=lambda i: hs[i] if i >= len(hs) // 2 else 1e9)
            if i1 - i0 >= 2:
                d['xy'] = xy[i0:i1 + 1]
            good.append(d)
    return good


def check(T, R, xy, expect_len=None):
    pr = profile(T, xy)
    s_st, e_st = R.near_stations(xy[0], STATION_M), R.near_stations(xy[-1], STATION_M)
    s_pi, e_pi = R.near_pistes(xy[0], PISTE_M), R.near_pistes(xy[-1], PISTE_M)
    c = {
        'descends': {'ok': pr['climb'] <= CLIMB_MAX, 'counter_climb_m': pr['climb'], 'limit_m': CLIMB_MAX},
        'start': {'ok': bool(s_st or s_pi), 'stations': [f'{n} {w} {d} m' for d, n, w in s_st[:4]],
                  'runs': [f'{n} {d} m' for d, n in s_pi[:4]]},
        'end': {'ok': bool(e_st or e_pi), 'stations': [f'{n} {w} {d} m' for d, n, w in e_st[:4]],
                'runs': [f'{n} {d} m' for d, n in e_pi[:4]]},
    }
    if expect_len:
        off = (pr['len'] - expect_len) / expect_len
        c['length'] = {'ok': abs(off) <= LEN_TOL, 'len_m': pr['len'], 'expected_m': expect_len, 'off_pct': round(off * 100, 1)}
    c['new_share'] = round(R.off_piste_share(xy), 2)  # share farther than 30 m from every run already in the data
    return pr, c


def preview(T, R, cands, path, title):
    xs = [p[0] for c in cands for p in c['xy']]
    ys = [p[1] for c in cands for p in c['xy']]
    pad = 350
    x0, x1, y0, y1 = min(xs) - pad, max(xs) + pad, min(ys) - pad, max(ys) + pad
    W = 900
    k = W / (x1 - x0)
    Hh = (y1 - y0) * k

    def path_d(xy):
        return 'M' + ' L'.join(f'{(x - x0) * k:.1f},{(y - y0) * k:.1f}' for x, y in xy)
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {Hh:.0f}" font-family="sans-serif" font-size="12">',
         f'<rect width="{W}" height="{Hh:.0f}" fill="#f4f6f8"/>']
    for s in R.pistes:
        o.append(f'<path d="{path_d(s["g"])}" fill="none" stroke="#9aa7b4" stroke-width="2"/>')
    for l in R.lifts:
        o.append(f'<path d="{path_d(l["g"])}" fill="none" stroke="#333" stroke-width="1.2" stroke-dasharray="5 4"/>')
        tx, ty = l['top']
        o.append(f'<text x="{(tx - x0) * k + 4:.0f}" y="{(ty - y0) * k:.0f}" fill="#333">{l["name"]}</text>')
    cols = ['#d6336c', '#1c7ed6', '#2f9e44', '#f08c00', '#7048e8']
    for i, c in enumerate(cands):
        col = cols[i % len(cols)]
        o.append(f'<path d="{path_d(c["xy"])}" fill="none" stroke="{col}" stroke-width="3"/>')
        sx, sy = c['xy'][0]
        o.append(f'<circle cx="{(sx - x0) * k:.1f}" cy="{(sy - y0) * k:.1f}" r="5" fill="{col}"/>')
        o.append(f'<text x="{(sx - x0) * k + 8:.0f}" y="{(sy - y0) * k - 6:.0f}" fill="{col}" font-weight="bold">#{i + 1} {c["profile"]["len"]} m {"PASS" if c["pass"] else "FAIL"}</text>')
    o.append(f'<text x="10" y="18" font-weight="bold">{title}: recorded descents (colour) over the runs (grey) and lifts (dashed) in the data. North is up.</text></svg>')
    Path(path).write_text('\n'.join(o), encoding='utf-8')


def build(gpx, name, expect_len=None, source=None, min_len=300.0, T=None, R=None):
    T = T or Terrain()
    R = R or Resort(T)
    cands = []
    for seg in read_gpx(gpx):
        for d in descents(T, seg):
            xy = simplify(smooth(d['xy']) if d['timed'] else d['xy'], 5.0)
            if length(xy) < min_len:
                continue
            pr, c = check(T, R, xy, expect_len)
            ok = all(v['ok'] for v in c.values() if isinstance(v, dict))
            cands.append({'xy': xy, 'profile': pr, 'checks': c, 'pass': ok, 'timed': d['timed'],
                          'mean_mps': round(length(d['xy']) / d['secs'], 1) if d['secs'] else None})
    # best first: passing, then closest to the expected length, then longest
    cands.sort(key=lambda c: (not c['pass'], abs(c['profile']['len'] - expect_len) if expect_len else 0, -c['profile']['len']))
    src = source or f'GPS recording {Path(gpx).name}'
    out = []
    for i, c in enumerate(cands):
        ch = c['checks']
        notes = (f"One GPS recording, smoothed over five readings and thinned to 5 m, nothing snapped. {c['profile']['len']} m, from {c['profile']['top']} m to "
                 f"{c['profile']['bottom']} m, counter-climb {c['profile']['climb']} m. Starts near "
                 f"{', '.join(ch['start']['stations'] + ch['start']['runs']) or 'nothing known'}; ends near "
                 f"{', '.join(ch['end']['stations'] + ch['end']['runs']) or 'nothing known'}. "
                 + (f"MTA lists {expect_len} m ({ch['length']['off_pct']:+.1f} %). " if expect_len else '')
                 + f"{int(ch['new_share'] * 100)} % of it is farther than 30 m from every run already in the data. "
                 + ('Times missing in the file, so speed was not checked. ' if not c['timed'] else '')
                 + 'A single recording proves that someone skied this line, not that it is the groomed centre line: '
                   'confidence low until a second independent recording or an OSM way agrees.')
        out.append({'name': name, 'rank': i + 1, 'pass': c['pass'], 'profile': c['profile'], 'checks': ch,
                    'mean_mps': c['mean_mps'],
                    'research': {'conf': 'low', 'status': 'gps-single', 'notes': notes, 'sources': [src], 'gps': 1,
                                 'osmIds': [], 'historical': False, 'userConfirmed': False},
                    'g': [[round(v, 6) for v in T.latlon(*p)] for p in c['xy']]})
    return cands, out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('gpx')
    ap.add_argument('--name', required=True, help='the run this recording is meant to be, e.g. "Tatra 3"')
    ap.add_argument('--expect-len', type=float, help="MTA's length in metres")
    ap.add_argument('--source', help='how the recording was made, without personal details')
    ap.add_argument('--out', default='.')
    ap.add_argument('--min-len', type=float, default=300.0)
    a = ap.parse_args()
    T = Terrain()
    R = Resort(T)
    cands, out = build(a.gpx, a.name, a.expect_len, a.source, a.min_len, T, R)
    if not cands:
        print('no descent found in the recording (inside the map area, at least', int(a.min_len), 'm long)')
        return 1
    slug = re.sub(r'[^a-z0-9]+', '-', a.name.lower()).strip('-')
    od = Path(a.out)
    od.mkdir(parents=True, exist_ok=True)
    (od / f'{slug}-candidates.json').write_text(json.dumps(out, ensure_ascii=False, indent=1), encoding='utf-8')
    preview(T, R, cands, od / f'{slug}-preview.svg', a.name)
    for o in out:
        ch = o['checks']
        print(f"#{o['rank']} {'PASS' if o['pass'] else 'FAIL'} {o['profile']['len']} m {o['profile']['top']}->{o['profile']['bottom']} m "
              f"climb {o['profile']['climb']} m | start {'ok' if ch['start']['ok'] else 'FAR'} {ch['start']['stations'][:2]} "
              f"| end {'ok' if ch['end']['ok'] else 'FAR'} {ch['end']['stations'][:2]}"
              + (f" | length {ch['length']['off_pct']:+.1f} %" if 'length' in ch else '') + f" | new {int(ch['new_share'] * 100)} %")
    print('written:', od / f'{slug}-candidates.json', od / f'{slug}-preview.svg')
    return 0


if __name__ == '__main__':
    sys.exit(main())
