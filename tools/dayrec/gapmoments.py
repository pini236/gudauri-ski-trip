#!/usr/bin/env python3
"""The moments of a day with a descent that only a GPS hole shows (a `descent` segment with `gap`: true, distance 0, no speed).

    python3 tools/dayrec/gapmoments.py --write    rewrites tools/fixtures/dayrec-moments-gap.json

Such a descent counts as a descent and its drop counts, but its distance is not known: it is never the longest descent, and a day
with no recorded descent leaves `longest_m` and `ski_dist_m` of the history as they were (a stored 0 would stay for good and
make a false record of the next day). Synthetic finals, written in the shape of dayrec-gap.json.
"""
import copy
import json
import os
import sys

import build
import moments

OUT = os.path.join(build.FIX, 'dayrec-moments-gap.json')


def hole(t0, drop=120.0):
    return {'type': 'descent', 'gap': True, 't0': t0, 't1': t0 + 300000, 'legs': [], 'dist_m': 0.0, 'drop_m': drop, 'moving_s': 0,
            'avg_kmh': None, 'max_kmh': None, 'stops': [], 'offpiste': [], 'top_m': None, 'bottom_m': None}


def hole_only(real):
    t = real['start']
    return dict({k: real[k] for k in ('analysis', 'v', 'resort', 'mode', 'baro')}, points=60, start=t, end=t + 358000, coverage=0.1671,
                gaps=[{'t0': t + 29000, 't1': t + 329000}], falls=[], segments=[hole(t + 29000)],
                stats={'descents': 1, 'lifts': 0, 'ski_dist_m': 0.0, 'drop_m': 120.0, 'ski_s': 0, 'lift_s': 0, 'lift_rise_m': 0,
                       'max_kmh': None, 'max_at': None})


def with_hole(real):
    r = copy.deepcopy(real)
    r['segments'].append(hole(r['end']))
    r['gaps'].append({'t0': r['end'], 't1': r['end'] + 300000})
    r['end'] += 301000
    r['stats']['descents'] += 1
    r['stats']['drop_m'] = round(r['stats']['drop_m'] + 120.0, 1)
    return r


def cases():
    P = build.params()
    base = build.load_base(P)
    with open(os.path.join(build.FIX, 'dayrec-cases.json'), encoding='utf-8') as f:
        real = next(c['expected']['final'] for c in json.load(f)['cases'] if c['name'] == 'run_single')
    M, none = P['moments'], moments.empty_history()
    after = moments.moments(real, none, base.runs, M)['history']
    hole_first = moments.moments(hole_only(real), none, base.runs, M)['history']
    return [{'name': n, 'final': r, 'history': h, 'expected': moments.moments(r, h, base.runs, M)} for n, r, h in (
        ('the only descent is a hole, the first day ever', hole_only(real), none),
        ('the only descent is a hole, after a day of skiing', hole_only(real), after),
        ('a hole and a recorded descent', with_hole(real), none),
        ('a recorded descent after a day that was only a hole', real, hole_first))]


def text():
    return json.dumps({'schema': 1, 'about': 'The moments of a day with a descent that only a GPS hole shows. Written by '
                       'tools/dayrec/gapmoments.py --write; the rule is in its head. Each case as in dayrec-moments.json, with the '
                       'final result inline.', 'cases': cases()}, ensure_ascii=False, indent=1) + '\n'


if __name__ == '__main__':
    if sys.argv[1:] != ['--write']:
        sys.exit(__doc__)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text())
    print(OUT, os.path.getsize(OUT), 'bytes')
