#!/usr/bin/env python3
"""Build site/data/new-routes.json from research/new-runs/approx/approx-routes.json (decision 110).

Approximate routes only: our own coarse lines routed on our terrain model inside the corridor read from
MTA's map (never traced, no MTA image or pixel stored). This file is the ONLY place a line for a new
2026/27 run or lift may live (tools/check-map-data.py enforces it). Every route carries
`approximate: true`, `confidence`, `mtaLenM` (MTA's published length or null), a source note, the rule 4
check result and `replacedBy` (a pistes[] key once a real line arrives, else null).
Our own computed length is deliberately NOT copied: the apps show only MTA's length.

    python3 tools/build-new-routes.py          # write site/data/new-routes.json
    python3 tools/build-new-routes.py --check  # exit 1 if the file differs from what it would write
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'research/new-runs/approx/approx-routes.json'
OUT = ROOT / 'site/data/new-routes.json'
MTA_MAP = 'https://mta.ski/en/resorts/gudauri-kobi/maps'
# Pini, 14.12.2026 (tour round 5): only the six MTA-announced items carry an approximate line. Kobi 2 was on the
# 2025/26 MTA map and New Goodaura 3 is not proven new, so their research routes are never published as runs
# (New Goodaura 3 ships only as a lit line, LIT_LINES below).
NOT_NEW = {'kobi-2', 'new-goodaura-3'}
# Architect 15.12.2026 (docs/handoff/2026-12-15-night-litlines/BRIEF.md): MTA lights New Goodaura 3, so its research
# route is published ONLY as a lit line (litLines[]): the night glow, lamps and night-stop framing, never a drawn run.
LIT_LINES = {'new-goodaura-3'}
SNOW_PARK_CHAIR = 158744055  # our lift id of the old Snow Park chair (OSM way)


def build():
    src = json.loads(SRC.read_text(encoding='utf-8'))
    routes = []
    lit = []
    for r in src['routes']:
        if r['id'] in LIT_LINES:
            c = r.get('checks') or {}
            lit.append({
                'id': r['id'], 'name': r['name'], 'approximate': True, 'conf': r['confidence'],
                'uncertaintyM': r.get('uncertaintyM'), 'use': ['light'],
                'src': {'url': MTA_MAP,
                        'note': "Approximate route (decision 110): our own line on our terrain model inside the corridor "
                                "read from MTA's map viewer; never traced, no MTA image stored. MTA's map lights this "
                                "trail at night; used only for the night glow, its lamps and the night stop's framing."},
                'check': {k: c.get(k) for k in ('descends', 'counterClimbM', 'endsOk') if k in c},
                'g': [[round(a, 6), round(b, 6)] for a, b in r['line']],
            })
            continue
        if r['id'] in NOT_NEW:
            continue
        line = [[round(a, 6), round(b, 6)] for a, b in r['line']]
        c = r.get('checks') or {}
        out = {
            'id': r['id'], 'name': r['name'], 'kind': r['kind'], 'color': r.get('color'),
            # architect 14.12.2026: a run's route is keyed by its missing[] name (lifts are never in missing[])
            **({'key': r['name']} if r['kind'] == 'run' else {}),
            'approximate': True, 'confidence': r['confidence'], 'mtaLenM': r.get('mtaLenM'),
            'uncertaintyM': r.get('uncertaintyM'), 'new': '2026-27',
            'source': 'Approximate route (decision 110): our own line on our terrain model inside the corridor '
                      "read from MTA's map viewer; never traced, no MTA image stored. " + r.get('method', ''),
            'srcUrl': MTA_MAP,
            'check': {k: c.get(k) for k in ('descends', 'counterClimbM', 'endsOk', 'lenWithin15pct', 'riseM') if k in c},
            'replacedBy': None, 'g': line,
        }
        if r['id'] == 'tbar-snowpark':
            # Pini: the Snow Park T-bar is only a tag on the old Snow Park chair line, never a second line
            del out['g']
            out['onLift'] = SNOW_PARK_CHAIR
        routes.append(out)
    return {'schema': 1, 'rev': 4, 'season': '2026-27', 'generated': src.get('generated'),
            'note': 'APPROXIMATE routes, not measured (decision 110). Show only in the approximate look; '
                    'never compute a length, drop, slope or profile from them; replaced when a real line arrives.',
            'mta': {'url': MTA_MAP}, 'routes': routes,
            # lit lines: NOT runs; a reader that does not know this key ignores it (architect condition 1)
            'litLines': lit}


def main(argv):
    d = build()
    text = json.dumps(d, ensure_ascii=False, indent=1) + '\n'
    if '--check' in argv:
        if OUT.read_text(encoding='utf-8') != text:
            print('new-routes.json is stale: run python3 tools/build-new-routes.py')
            return 1
        return 0
    OUT.write_text(text, encoding='utf-8')
    print(f'wrote {OUT.relative_to(ROOT)}: {len(d["routes"])} routes, {len(d["litLines"])} lit lines')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
