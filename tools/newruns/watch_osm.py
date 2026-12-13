#!/usr/bin/env python3
"""Daily read-only check: what changed in OpenStreetMap around Gudauri since a date.

Usage:
  python3 tools/newruns/watch_osm.py --since 2026-12-13            # ways and notes (a few seconds)
  python3 tools/newruns/watch_osm.py --since 2026-12-13 --traces   # also public GPS traces (minutes)

It only reads api.openstreetmap.org (no sign-in, writes nothing to OSM or to site/data) and prints:
  1. ALERTS: a way named like a run we are looking for, a drag lift or carpet that is not in our data,
     a piste or lift way whose id is not in site/data/runs-and-lifts.json, a known piste or lift that
     disappeared from OSM (for example the Khada or Snow Park chair);
  2. every piste, lift, track and path way edited since the date (id, version, date, tags);
  3. map notes opened or commented since the date (text only, no user names);
  4. with --traces: public GPS traces with points recorded since the date (trace ids only).
Exit code 0 when nothing needs a look, 2 when there is an alert (so a scheduled job can flag it).
"""
import argparse, json, re, subprocess, sys, time
import xml.etree.ElementTree as ET
from pathlib import Path

API = 'https://api.openstreetmap.org/api/0.6'
BBOX = '44.44,42.44,44.56,42.54'          # lon0,lat0,lon1,lat1: the whole resort with the Kobi side
TRACE_BBOX = '44.46,42.46,44.52,42.56'
WANTED = re.compile(r'tatra\s*3|kobi\s*[23]|new\s*goo?daura\s*3|t-?bar|snou|ტატრა\s*3|კობი\s*[23]', re.I)
DRAG = {'drag_lift', 't-bar', 'j-bar', 'platter', 'rope_tow', 'magic_carpet'}
# Known on 13.12.2026 and not news: OSM calls the upper Kobi gondola "Kobi 2"; our Tatra 2 and Soliko 2 come
# from ways that were deleted from OSM in 2024 (research/missing-runs/).
BASELINE = {665084640: 'gondola named Kobi 2 in OSM', 158744056: 'Soliko 2, historical way', 668794706: 'Tatra 2, historical way'}
RUNS = Path(__file__).resolve().parents[2] / 'site' / 'data' / 'runs-and-lifts.json'


def fetch(url, tries=4):
    for i in range(tries):
        r = subprocess.run(['curl', '-s', '-m', '180', url], capture_output=True)
        if r.returncode == 0 and r.stdout[:5] == b'<?xml':
            return r.stdout
        time.sleep(3 * (i + 1))
    raise SystemExit(f'could not read {url}')


def known_ids():
    d = json.loads(RUNS.read_text(encoding='utf-8'))
    pistes = {s['id']: p.get('name') or p['key'] for p in d['pistes'] for s in p['segs'] if isinstance(s['id'], int)}
    lifts = {l['id']: l.get('name') or str(l['id']) for l in d['lifts'] if isinstance(l['id'], int)}
    return pistes, lifts


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--since', required=True, help='YYYY-MM-DD')
    ap.add_argument('--traces', action='store_true')
    ap.add_argument('--osm', help='use a saved map file instead of calling the API (tests)')
    ap.add_argument('--json')
    a = ap.parse_args()
    since = a.since
    pistes, lifts = known_ids()
    root = ET.fromstring(Path(a.osm).read_bytes() if a.osm else fetch(f'{API}/map?bbox={BBOX}'))
    alerts, changed, seen = [], [], set()
    for w in root.iter('way'):
        tags = {t.get('k'): t.get('v') for t in w.findall('tag')}
        wid, ver, ts = int(w.get('id')), w.get('version'), w.get('timestamp')[:10]
        ski = 'piste:type' in tags or 'aerialway' in tags
        line = f"way {wid} v{ver} {ts} " + ' '.join(f'{k}={v}' for k, v in tags.items()
                                                    if k in ('name', 'piste:type', 'piste:difficulty', 'aerialway', 'highway', 'lit', 'ref'))
        names = ' '.join(v for k, v in tags.items() if k == 'name' or k.startswith('name:') or k in ('ref', 'piste:name', 'alt_name', 'old_name'))
        if ski:
            seen.add(wid)
            if WANTED.search(names):
                alerts.append('NAME WE ARE LOOKING FOR: ' + line)
            if tags.get('aerialway') in DRAG and wid not in lifts:
                alerts.append('DRAG LIFT OR CARPET NOT IN OUR DATA: ' + line)
            elif wid not in pistes and wid not in lifts and tags.get('aerialway') not in ('pylon', 'station'):
                alerts.append('PISTE OR LIFT WAY NOT IN OUR DATA: ' + line)
        elif WANTED.search(names):
            alerts.append('NAME WE ARE LOOKING FOR (not tagged as a piste): ' + line)
        if ts >= since and (ski or tags.get('highway') in ('track', 'path')):
            changed.append(line)
    alerts = [x for x in alerts if not any(f'way {b} ' in x for b in BASELINE)]
    for wid, name in sorted({**pistes, **lifts}.items()):
        if wid not in seen and wid not in BASELINE:
            alerts.append(f'IN OUR DATA BUT NO LONGER A PISTE OR LIFT IN OSM: way {wid} ({name})')
    # run and lift names that live only in OSM history are found by tools/newruns/way_at.py, not here

    notes = []
    if not a.osm:
        nroot = ET.fromstring(fetch(f'{API}/notes?bbox={BBOX}&closed=-1&limit=500'))
        for n in nroot.iter('note'):
            dates = [c.findtext('date', '')[:10] for c in n.iter('comment')]
            if dates and max(dates) >= since:
                text = ' | '.join((c.findtext('text') or '').replace('\n', ' ')[:160] for c in n.iter('comment'))
                notes.append(f"note {n.findtext('id')} {max(dates)} {n.get('lat')},{n.get('lon')}: {text}")

    traces = {}
    if a.traces and not a.osm:
        page = 0
        while True:
            data = fetch(f'{API}/trackpoints?bbox={TRACE_BBOX}&page={page}')
            n = data.count(b'<trkpt')
            if n == 0:
                break
            cur = None
            for ev, el in ET.iterparse(__import__('io').BytesIO(data), events=('start', 'end')):
                tag = el.tag.rsplit('}', 1)[-1]
                if ev == 'end' and tag == 'url':
                    m = re.search(r'/traces/(\d+)', el.text or '')
                    cur = m.group(1) if m else None          # the trace id only, never the user name
                elif ev == 'start' and tag == 'trk':
                    cur = None
                elif ev == 'end' and tag == 'time' and el.text and el.text[:10] >= since:
                    k = cur or 'unidentified (private or trackable trace)'
                    traces[k] = max(traces.get(k, ''), el.text[:10])
            page += 1

    print(f'OSM watch for Gudauri since {since}')
    print(f'\nALERTS ({len(alerts)})')
    for x in alerts:
        print('  ' + x)
    print(f'\nPiste, lift, track and path ways edited since {since} ({len(changed)})')
    for x in sorted(changed):
        print('  ' + x)
    print(f'\nNotes opened or commented since {since} ({len(notes)})')
    for x in notes:
        print('  ' + x)
    if a.traces:
        print(f'\nPublic GPS traces with points since {since} ({len(traces)})')
        for k, v in sorted(traces.items()):
            print(f'  trace {k}, newest point {v}  https://www.openstreetmap.org/traces/{k}' if k.isdigit() else f'  {k}, newest point {v}')
    if a.json:
        Path(a.json).write_text(json.dumps({'since': since, 'alerts': alerts, 'changed': changed, 'notes': notes, 'traces': traces}, ensure_ascii=False, indent=1))
    return 2 if alerts or traces else 0


if __name__ == '__main__':
    sys.exit(main())
