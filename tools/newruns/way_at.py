#!/usr/bin/env python3
"""Rebuild the geometry of one version of an OSM way (its nodes as they were at that version's time).

Read only, OSM API only. Used to read a run that exists only in OSM history (a way that was later
re-tagged or deleted), the same kind of source as our Tatra 2 (research/missing-runs/tatra-2.json).
Usage: python3 tools/newruns/way_at.py 170360729 7 [--out way.json]
Prints the rule 4 numbers against site/data/terrain.json; writes [lat, lon] points with --out.
"""
import argparse, json, subprocess, sys, time
import xml.etree.ElementTree as ET
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geo import Terrain, Resort, profile

API = 'https://api.openstreetmap.org/api/0.6'


def get(url):
    for i in range(4):
        r = subprocess.run(['curl', '-s', '-m', '60', url], capture_output=True, text=True)
        if r.returncode == 0 and r.stdout.startswith('<?xml'):
            return ET.fromstring(r.stdout)
        time.sleep(2 * (i + 1))
    raise SystemExit(f'failed: {url}')


def way_version(wid, ver):
    """(tags, timestamp, changeset, [[lat, lon], ...]) of version `ver`, nodes as they were until the next version."""
    hist = get(f'{API}/way/{wid}/history').findall('way')
    w = next(x for x in hist if x.get('version') == str(ver))
    nxt = next((x for x in hist if x.get('version') == str(int(ver) + 1)), None)
    until = nxt.get('timestamp') if nxt is not None else '9999'
    refs = [n.get('ref') for n in w.findall('nd')]
    pos = {}
    todo = sorted(set(refs))
    for i in range(0, len(todo), 1):
        ref = todo[i]
        best = None
        for n in get(f'{API}/node/{ref}/history').findall('node'):
            # the last node version before the way's next version, i.e. the shape this way version ended with
            if n.get('timestamp') < until and n.get('lat'):
                best = (float(n.get('lat')), float(n.get('lon')))
        if best:
            pos[ref] = best
    tags = {t.get('k'): t.get('v') for t in w.findall('tag')}
    return tags, w.get('timestamp'), int(w.get('changeset')), [list(pos[r]) for r in refs if r in pos], len(refs)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('way', type=int)
    ap.add_argument('version', type=int)
    ap.add_argument('--out')
    a = ap.parse_args()
    tags, ts, cs, ll, n = way_version(a.way, a.version)
    T = Terrain()
    R = Resort(T)
    xy = [T.xy(*p) for p in ll]
    if T.elev_xy(*xy[0]) < T.elev_xy(*xy[-1]):
        xy.reverse()
        ll.reverse()
    print(f'way {a.way} v{a.version} {ts} changeset {cs} tags {tags} nodes {len(ll)}/{n}')
    print('profile', profile(T, xy))
    print('start near', R.near_stations(xy[0]), R.near_pistes(xy[0]))
    print('end near', R.near_stations(xy[-1]), R.near_pistes(xy[-1]))
    print('share farther than 30 m from every piste in our data', round(R.off_piste_share(xy), 2))
    if a.out:
        Path(a.out).write_text(json.dumps({'way': a.way, 'version': a.version, 'timestamp': ts, 'changeset': cs,
                                           'tags': tags, 'g': ll}, ensure_ascii=False))


if __name__ == '__main__':
    main()
