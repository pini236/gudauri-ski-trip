#!/usr/bin/env python3
"""The map-data gate (architect 13.12.2026, docs/ARCHITECTURE.md rows e16a9c16 and 2ae5fefb).

Fails when the map data could put an invented line on a phone. Old app versions draw whatever is in
`segs`, so this check, run in tests.yml and by the manager before every manual deploy, is the real guarantee.

    python3 tools/check-map-data.py                    # check site/data (exit 1 on any error)
    python3 tools/check-map-data.py --write-baseline   # only on a reviewed commit: record today's pistes
    python3 tools/check-map-data.py --write-fixture    # rewrite tools/fixtures/map-lines.json

Rules:
 1. Every piste has a real source (accuracy rule 1): each segment carries an OSM way id, or `research`
    names OSM ids, a GPS recording or a measurement. MTA's map alone is never a source (rule 2).
 2. `missing[]` holds runs only, with `name` and `color`, optional `new`, `from`/`to` or `near`
    (`{lift, end}`) and `len`, and nothing else: never coordinates.
 3. Rule 4 (descends with at most ~10 m counter-climb, ends near a lift or a run) on a piste's segments
    joined in order, only for a piste that is new or whose geometry changed against the committed baseline
    (tools/fixtures/map-baseline.json). Known misses stay recorded there, by name.
 4. `site/data/whats-new.json` (when present): schema 1, and an item may offer a map line only for a run
    that is in `pistes[]` with segments; every station it names exists.
 5. Every lift's `g` runs bottom to top (station `end: "top"` is the last point), checked against terrain.
 6. `site/data/new-routes.json` (decision 110) is the ONLY file where a line for a new 2026/27 run or lift
    may live, and only for an MTA-announced item of `whats-new.json` (every route is used by one, and an
    unannounced item carries none; Pini, 14.12.2026), and only as an approximate route: `approximate: true`, `confidence`, `mtaLenM` (MTA's number or
    null), a source note, the rule 4 check result, `replacedBy` (null or the pistes[] key that replaced it).
    Runs must pass rule 4 against terrain; no computed length is shipped (`lenM` is forbidden); a route
    named like a piste must name it in `replacedBy`; the Snow Park T-bar is a tag on a lift (`onLift`), never
    a second line. whats-new items may point at routes (`map: route`, `routes[]`).
"""
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'tools' / 'newruns'))

RUNS = ROOT / 'site/data/runs-and-lifts.json'
WHATS_NEW = ROOT / 'site/data/whats-new.json'
NEW_ROUTES = ROOT / 'site/data/new-routes.json'
BASELINE = ROOT / 'tools/fixtures/map-baseline.json'
FIXTURE = ROOT / 'tools/fixtures/map-lines.json'

COLORS = {'green', 'blue', 'red', 'black'}
SEASON_RE = re.compile(r'^\d{4}-\d{2}$')
MISSING_KEYS = {'name', 'color', 'new', 'from', 'to', 'near', 'len'}
KINDS = {'run', 'lift', 'place', 'service', 'app', 'night', 'snow', 'service-info'}
SECS = {'runs', 'lifts', 'more'}
MAPS = {'line', 'ends', 'pin', 'area', 'refs', 'route', 'none'}
CONF = {'low', 'medium', 'high'}
ROUTE_KEYS = {'id', 'key', 'name', 'kind', 'color', 'approximate', 'confidence', 'mtaLenM', 'uncertaintyM', 'new', 'source',
              'srcUrl', 'check', 'replacedBy', 'g', 'onLift', 'lit', 'snow'}
# architect 15.12.2026 (docs/handoff/2026-12-15-night-litlines/BRIEF.md): a lit line is not a run; its only use is light
LIT_KEYS = {'id', 'name', 'approximate', 'conf', 'uncertaintyM', 'use', 'src', 'check', 'g'}
LANGS = ('he', 'en', 'ru', 'ka')
CLIMB_MAX = 10.0  # rule 4, the same limit as tools/newruns/checks.py
# what counts as a real source in research.sources text (rule 1); MTA's picture never does
SOURCE_RE = re.compile(r'openstreetmap|\bosm\b|\bway\b|gps|gpx|recording|measure', re.I)


def geom_hash(p):
    """A hash of a piste's geometry only (segment ids and points), stable across key order."""
    g = [[s.get('id'), [[round(a, 6), round(b, 6)] for a, b in s.get('g', [])]] for s in p.get('segs', [])]
    return hashlib.sha256(json.dumps(g, separators=(',', ':')).encode()).hexdigest()[:16]


def has_source(p):
    segs = p.get('segs') or []
    if segs and all(isinstance(s.get('id'), int) and s['id'] > 0 for s in segs):
        return True  # every segment is an OSM way
    r = p.get('research') or {}
    if r.get('osmIds') or r.get('gps'):
        return True
    return any(SOURCE_RE.search(str(x)) for x in r.get('sources') or [])


def rule4_joined(T, p, check_latlon):
    """Rule 4 on a piste as one run, not per segment (architect 13.12.2026).

    Each segment is turned top to bottom; the counter-climb is summed inside the segments (the gaps between
    pieces of one piste are not a route, so they never add climb); the start and end tests use the piste's
    highest and lowest point, so inner segment ends need not sit at a lift.
    """
    from geo import profile
    climb, pts = 0.0, []
    for s in p.get('segs', []):
        g = [tuple(x) for x in s.get('g', [])]
        if len(g) < 2:
            continue
        if T.elev(*g[0]) < T.elev(*g[-1]):
            g.reverse()
        climb += profile(T, [T.xy(*x) for x in g])['climb']
        pts += g
    top = max(pts, key=lambda x: T.elev(*x))
    bottom = min(pts, key=lambda x: T.elev(*x))
    res = check_latlon([list(top), list(bottom)], exclude=(p['key'], p.get('name')))
    c = {'descends': {'ok': climb <= CLIMB_MAX, 'counter_climb_m': round(climb, 1), 'limit_m': CLIMB_MAX},
         'start': res['checks']['start'], 'end': res['checks']['end']}
    return {'ok': all(v['ok'] for v in c.values()), 'checks': c}


def has_coords(v):
    """True when a value holds anything that looks like a point or a line."""
    if isinstance(v, dict):
        return any(k in ('g', 'segs', 'lat', 'lon', 'coords', 'points', 'geometry', 'line') or has_coords(x)
                   for k, x in v.items())
    if isinstance(v, list):
        if len(v) >= 2 and all(isinstance(x, (int, float)) and not isinstance(x, bool) for x in v):
            return True
        return any(has_coords(x) for x in v)
    return False


class Gate:
    def __init__(self, runs, whats_new=None, baseline=None, terrain=None, routes=None):
        self.d, self.wn, self.base, self.nr = runs, whats_new, baseline or {'pistes': {}}, routes
        self.routes = {r.get('id'): r for r in (routes or {}).get('routes', []) if isinstance(r, dict)}
        self.lit = {r.get('id'): r for r in (routes or {}).get('litLines', []) or [] if isinstance(r, dict)}
        self.errors, self.notes = [], []
        self._terrain = terrain
        self.lifts = {l['id']: l for l in runs.get('lifts', [])}
        self.keys = {p['key'] for p in runs.get('pistes', [])}
        self.missing = {m.get('name') for m in runs.get('missing', []) if isinstance(m, dict)}

    def terrain(self):
        if self._terrain is None:
            from geo import Terrain
            self._terrain = Terrain()
        return self._terrain

    def err(self, msg):
        self.errors.append(msg)

    def station(self, where, ref):
        if not isinstance(ref, dict) or set(ref) != {'lift', 'end'}:
            return self.err(f'{where}: a station is {{lift, end}}, got {ref!r}')
        if ref['lift'] not in self.lifts:
            self.err(f'{where}: no lift {ref["lift"]}')
        if ref['end'] not in ('top', 'bottom'):
            self.err(f'{where}: end must be top or bottom, got {ref["end"]!r}')

    # rule 1 and 3
    def pistes(self, rule4):
        base = self.base.get('pistes', {})
        for p in self.d.get('pistes', []):
            k = p['key']
            if not p.get('segs'):
                self.err(f'piste {k}: no segments (a run without a line belongs in missing[])')
                continue
            if not has_source(p):
                self.err(f'piste {k}: segments without a real source (OSM ids, GPS or a measurement; rule 1)')
            for f in ('new',):
                if f in p and not SEASON_RE.match(str(p[f])):
                    self.err(f'piste {k}: {f} must look like 2026-27')
            if 'snow' in p and p['snow'] is not True:
                self.err(f'piste {k}: snow is true or absent')
            b = base.get(k)
            h = geom_hash(p)
            if b and b.get('hash') == h:
                if b.get('known'):
                    self.notes.append(f'piste {k}: known rule 4 miss, unchanged ({b["known"]})')
                continue
            why = 'new piste' if not b else 'geometry changed'
            if rule4 is None:
                self.err(f'piste {k}: {why}; rule 4 not run (--no-terrain)')
                continue
            res = rule4(p)
            if not res['ok']:
                bad = {n: c for n, c in res['checks'].items() if isinstance(c, dict) and not c.get('ok')}
                self.err(f'piste {k}: {why} and fails rule 4 on its joined line: {json.dumps(bad, ensure_ascii=False)}')
            else:
                self.notes.append(f'piste {k}: {why}, passes rule 4; record it with --write-baseline on review')
        for k in base:
            if k not in self.keys:
                self.notes.append(f'baseline piste {k} is no longer in pistes[] (moved or removed)')

    # rule 2
    def missing_runs(self):
        names = set()
        for i, m in enumerate(self.d.get('missing', [])):
            w = f'missing[{i}]'
            if not isinstance(m, dict) or not m.get('name'):
                self.err(f'{w}: needs a name')
                continue
            w = f'missing {m["name"]}'
            extra = set(m) - MISSING_KEYS
            if extra:
                self.err(f'{w}: fields not allowed in missing[] {sorted(extra)}')
            if has_coords({k: v for k, v in m.items()}):
                self.err(f'{w}: carries coordinates; a run without a real line never has any (rule 1)')
            if m.get('color') not in COLORS:
                self.err(f'{w}: missing[] is runs only, each with a colour')
            if 'new' in m and not SEASON_RE.match(str(m['new'])):
                self.err(f'{w}: new must look like 2026-27')
            if 'len' in m and not (isinstance(m['len'], int) and m['len'] > 0):
                self.err(f'{w}: len is MTA metres, a positive whole number')
            if 'near' in m and ('from' in m or 'to' in m):
                self.err(f'{w}: either from and to, or near')
            if ('from' in m) != ('to' in m):
                self.err(f'{w}: from and to go together')
            for f in ('from', 'to', 'near'):
                if f in m:
                    self.station(f'{w} {f}', m[f])
            if m['name'] in self.keys:
                self.err(f'{w}: also in pistes[]; a run that got its line leaves missing[]')
            if m['name'] in names:
                self.err(f'{w}: twice in missing[]')
            names.add(m['name'])

    # rule 4
    def whats_new(self):
        wn = self.wn
        if wn is None:
            return
        if wn.get('schema') != 1:
            return self.err(f'whats-new: schema must be 1, got {wn.get("schema")!r}')
        if not isinstance(wn.get('rev'), int):
            self.err('whats-new: rev is a whole number, raised on every change')
        if has_coords(wn):
            self.err('whats-new: carries coordinates; points come only from lift stations')
        seen = set()
        for it in wn.get('items', []):
            i = it.get('id')
            w = f'whats-new {i}'
            if not i or i in seen:
                self.err(f'{w}: needs a unique id')
            seen.add(i)
            if it.get('kind') not in KINDS:
                self.err(f'{w}: kind must be one of {sorted(KINDS)}')
            if it.get('sec') not in SECS:
                self.err(f'{w}: sec must be one of {sorted(SECS)}')
            for l in LANGS:
                t = (it.get('text') or {}).get(l) or {}
                if not t.get('title'):
                    self.err(f'{w}: text.{l}.title missing')
            mp = it.get('map', 'none')
            if mp not in MAPS:
                self.err(f'{w}: map must be one of {sorted(MAPS)}')
            ref = it.get('ref')
            if not isinstance(it.get('announced'), bool):
                self.err(f'{w}: announced must be true or false (the mark counts only MTA-announced items)')
            if it.get('routes') and it.get('announced') is not True:
                self.err(f'{w}: only an MTA-announced item may carry an approximate line (Pini, 14.12.2026)')
            for r in it.get('routes') or []:
                if r not in self.routes:
                    self.err(f'{w}: route {r!r} not in new-routes.json')
            # a lit line is used only for light: named in a night item's own litLines, never as a route, ref or refs
            for r in [*(it.get('routes') or []), it.get('ref'), *(it.get('refs') or [])]:
                if r is not None and r in self.lit:
                    self.err(f'{w}: lit line {r!r} may be used only for light (the night item\'s litLines)')
            ll = it.get('litLines')
            if ll is not None:
                if it.get('kind') != 'night':
                    self.err(f'{w}: only the night item may carry litLines')
                if not (isinstance(ll, list) and ll):
                    self.err(f'{w}: litLines is a non-empty list of new-routes litLines ids')
                for r in ll if isinstance(ll, list) else []:
                    if r not in self.lit:
                        self.err(f'{w}: lit line {r!r} not in new-routes.json litLines')
                if not str(it.get('place', '')).strip():
                    self.err(f'{w}: an item with litLines needs place (the name its card prints)')
                if not it.get('refs'):
                    self.err(f'{w}: refs stay as the fallback for readers without litLines')
            elif 'place' in it:
                self.err(f'{w}: place goes only with litLines')
            if mp == 'route' and not it.get('routes'):
                self.err(f'{w}: map route needs routes[]')
            if it.get('kind') == 'run':
                if ref not in self.keys and ref not in self.missing and ref not in self.routes:
                    self.err(f'{w}: run {ref!r} is in neither pistes[] nor missing[]')
            elif ref is not None and ref not in self.keys and ref not in self.missing:
                self.err(f'{w}: ref {ref!r} not found')
            if mp == 'line' and ref not in self.keys:
                self.err(f'{w}: offers a map line for {ref!r}, which has no line in pistes[]')
            if mp == 'ends' and not ('from' in it and 'to' in it):
                self.err(f'{w}: map ends needs from and to')
            if mp in ('pin', 'area') and 'near' not in it:
                self.err(f'{w}: map {mp} needs near')
            if mp == 'refs':
                if not it.get('refs'):
                    self.err(f'{w}: map refs needs refs[]')
                for r in it.get('refs') or []:
                    if r not in self.keys and r not in self.missing:
                        self.err(f'{w}: refs {r!r} not found')
            for f in ('from', 'to', 'near'):
                if f in it:
                    self.station(f'{w} {f}', it[f])
            src = it.get('src') or {}
            if not str(src.get('url', '')).startswith('https://'):
                self.err(f'{w}: src.url must be an https link')
        url = (wn.get('mta') or {}).get('url', '')
        if not url.startswith('https://'):
            self.err('whats-new: mta.url must be an https link')

    # rule 6 (decision 110)
    def new_routes(self, r4=None):
        nr = self.nr
        if nr is None:
            return
        if nr.get('schema') != 1:
            return self.err(f'new-routes: schema must be 1, got {nr.get("schema")!r}')
        if not isinstance(nr.get('rev'), int):
            self.err('new-routes: rev is a whole number, raised on every change')
        names = {p.get('name') or p['key'] for p in self.d.get('pistes', [])} | self.keys
        seen = set()
        for r in nr.get('routes', []):
            i = r.get('id')
            w = f'new-routes {i}'
            if not i or i in seen:
                self.err(f'{w}: needs a unique id')
            seen.add(i)
            extra = set(r) - ROUTE_KEYS
            if extra:
                self.err(f'{w}: fields not allowed {sorted(extra)} (no computed length, drop or slope is shipped)')
            if r.get('approximate') is not True:
                self.err(f'{w}: approximate must be true')
            if r.get('confidence') not in CONF:
                self.err(f'{w}: confidence must be one of {sorted(CONF)}')
            m = r.get('mtaLenM')
            if not (m is None or (isinstance(m, int) and m > 0)):
                self.err(f'{w}: mtaLenM is MTA\'s published metres or null')
            if not str(r.get('source', '')).strip():
                self.err(f'{w}: needs a source note')
            if not str(r.get('srcUrl', '')).startswith('https://'):
                self.err(f'{w}: srcUrl must be an https link')
            if not isinstance(r.get('check'), dict):
                self.err(f'{w}: needs the rule 4 check result')
            rb = r.get('replacedBy')
            if rb is not None and rb not in self.keys:
                self.err(f'{w}: replacedBy {rb!r} is not in pistes[]')
            if rb is None and r.get('name') in names:
                self.err(f'{w}: a piste named {r.get("name")!r} has a line; set replacedBy or remove the route')
            g = r.get('g')
            if r.get('kind') == 'run':
                if r.get('color') not in COLORS:
                    self.err(f'{w}: a run needs a colour')
                if 'onLift' in r:
                    self.err(f'{w}: onLift is for lifts only')
                if r.get('key') not in self.missing:
                    self.err(f'{w}: a run route is keyed by its missing[] name (key {r.get("key")!r} not in missing[])')
                if not (isinstance(g, list) and len(g) >= 2):
                    self.err(f'{w}: a run route needs a line')
                elif r4 is not None:
                    res = r4({'key': r.get('name'), 'name': r.get('name'), 'segs': [{'g': g}]})
                    if not res['ok']:
                        bad = {k: v for k, v in res['checks'].items() if not v['ok']}
                        self.err(f'{w}: fails rule 4: {json.dumps(sorted(bad))}')
                    if r.get('check', {}).get('descends') is not True or r.get('check', {}).get('endsOk') is not True:
                        self.err(f'{w}: the recorded rule 4 check must pass (descends, endsOk)')
            elif r.get('kind') == 'lift':
                if 'key' in r:
                    self.err(f'{w}: lifts are never in missing[]; no key')
                if 'onLift' in r:
                    if g is not None:
                        self.err(f'{w}: a tag on an existing lift carries no line of its own')
                    if r['onLift'] not in self.lifts:
                        self.err(f'{w}: onLift {r["onLift"]} is not a lift')
                elif not (isinstance(g, list) and len(g) >= 2):
                    self.err(f'{w}: a lift route needs a line or onLift')
            else:
                self.err(f'{w}: kind must be run or lift')
            if r.get('use') is not None or i in self.lit:
                self.err(f'{w}: a lit-only line goes in litLines[], never in routes[] (every reader draws routes[] as a new run)')
        lit_seen = set()
        for r in nr.get('litLines', []) or []:
            i = r.get('id')
            w = f'new-routes litLines {i}'
            if not i or i in lit_seen:
                self.err(f'{w}: needs a unique id')
            lit_seen.add(i)
            extra = set(r) - LIT_KEYS
            if extra:
                self.err(f'{w}: fields not allowed {sorted(extra)}')
            if r.get('use') != ['light']:
                self.err(f'{w}: use must be exactly ["light"]; a lit line is never drawn, tapped, marked or measured')
            if r.get('approximate') is not True:
                self.err(f'{w}: approximate must be true')
            if r.get('conf') not in CONF:
                self.err(f'{w}: conf must be one of {sorted(CONF)}')
            src = r.get('src') or {}
            if not str(src.get('url', '')).startswith('https://') or not str(src.get('note', '')).strip():
                self.err(f'{w}: src needs an https url and a note')
            if r.get('name') in names:
                self.err(f'{w}: a piste named {r.get("name")!r} has a line; light that piste through refs')
            g = r.get('g')
            if not (isinstance(g, list) and len(g) >= 2):
                self.err(f'{w}: needs a line')
            elif r4 is not None:
                res = r4({'key': r.get('name'), 'name': r.get('name'), 'segs': [{'g': g}]})
                if not res['ok']:
                    bad = {k: v for k, v in res['checks'].items() if not v['ok']}
                    self.err(f'{w}: fails rule 4: {json.dumps(sorted(bad))}')
            c = r.get('check') or {}
            if c.get('descends') is not True or c.get('endsOk') is not True:
                self.err(f'{w}: the recorded rule 4 check must pass (descends, endsOk)')
        used = {x for it in (self.wn or {}).get('items', []) for x in it.get('litLines') or []}
        for i in lit_seen - used if self.wn is not None else ():
            self.err(f'new-routes litLines {i}: no item lights it')

    # rule 6, round 5 (Pini, 14.12.2026): an approximate line exists only for an MTA-announced item
    def routes_used(self):
        if self.nr is None or self.wn is None:
            return
        used = {r for it in self.wn.get('items', []) if it.get('announced') is True for r in it.get('routes') or []}
        for r in self.nr.get('routes', []):
            if r.get('id') not in used:
                self.err(f'new-routes {r.get("id")}: no MTA-announced item uses it; only announced items carry a line')

    # rule 5
    def lift_direction(self):
        T = self.terrain()
        for l in self.d.get('lifts', []):
            g = l.get('g') or []
            if len(g) < 2:
                self.err(f'lift {l["id"]}: needs a line')
                continue
            lo, hi = T.elev(*g[0]), T.elev(*g[-1])
            if not hi > lo:
                self.err(f'lift {l["id"]} {l.get("name")}: g must run bottom to top (first {lo:.0f} m, last {hi:.0f} m)')

    def run(self, rule4=True):
        r4 = None
        if rule4:
            from checks import check_latlon

            def r4(p):
                return rule4_joined(self.terrain(), p, check_latlon)
        self.pistes(r4)
        self.missing_runs()
        self.whats_new()
        self.new_routes(r4)
        self.routes_used()
        if rule4:
            self.lift_direction()
        return not self.errors


def load():
    d = json.loads(RUNS.read_text())
    wn = json.loads(WHATS_NEW.read_text()) if WHATS_NEW.exists() else None
    base = json.loads(BASELINE.read_text()) if BASELINE.exists() else {'pistes': {}}
    return d, wn, base


def load_routes():
    return json.loads(NEW_ROUTES.read_text()) if NEW_ROUTES.exists() else None


def write_baseline(d):
    """Record every piste's geometry hash; those failing rule 4 today are recorded as known misses."""
    g = Gate(d, None, {'pistes': {}})
    g.run()
    fails = {}
    for e in g.errors:
        m = re.match(r'piste (.+?): new piste and fails rule 4 on its joined line: (.*)$', e)
        if m:
            fails[m.group(1)] = ', '.join(sorted(json.loads(m.group(2))))
    out = {'note': 'Written by tools/check-map-data.py --write-baseline on a reviewed commit, never by hand. '
                   'A piste whose hash matches is grandfathered; "known" records a rule 4 miss of the joined line '
                   'that predates the gate (architect 13.12.2026). A new or changed piste must pass rule 4.',
           'pistes': {p['key']: ({'hash': geom_hash(p), 'known': fails[p['key']]} if p['key'] in fails
                                 else {'hash': geom_hash(p)}) for p in d['pistes']}}
    BASELINE.write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n')
    return out


def main(argv):
    d, wn, base = load()
    if '--write-baseline' in argv:
        out = write_baseline(d)
        known = {k: v['known'] for k, v in out['pistes'].items() if 'known' in v}
        print(f'baseline: {len(out["pistes"])} pistes, {len(known)} known rule 4 misses')
        for k, v in known.items():
            print(f'  known: {k}: {v}')
        return 0
    if '--write-fixture' in argv:
        import map_lines_fixture
        map_lines_fixture.write(FIXTURE)
        print(f'wrote {FIXTURE.relative_to(ROOT)}')
        return 0
    g = Gate(d, wn, base, routes=load_routes())
    ok = g.run(rule4='--no-terrain' not in argv)
    for n in g.notes:
        print('note', n)
    for e in g.errors:
        print('ERROR', e)
    print(f'map data: {len(d["pistes"])} pistes, {len(d.get("missing", []))} missing, '
          f'{"whats-new " + str(len(wn["items"])) + " items" if wn else "no whats-new.json"}, {len(g.errors)} errors')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    sys.exit(main(sys.argv[1:]))
