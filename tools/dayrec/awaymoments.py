#!/usr/bin/env python3
"""The moments' history and a recording outside Gudauri: it sets no personal best (Pini, 25.12.2026; architect follow-up 25).

    python3 tools/dayrec/awaymoments.py --write    rewrites tools/fixtures/dayrec-moments-away.json

`inside` is the one of days.py: at least one reading of the recording is in the resort's area. The app gives it to the engine with
the result. false: the history's `best` (the steepest run too) stays exactly as it was; the count of days, the first times and the
trip are written as for any day, and the day's own moments do not change. So a bigger day outside does not take the "new record"
of the next day in Gudauri. What was written before this rule stays; the records page reads it through days.here(). Each chain is
one skier's recordings, one after the other, from an empty history. Synthetic finals.
"""
import copy
import json
import os
import sys

import build
import moments

OUT = os.path.join(build.FIX, 'dayrec-moments-away.json')


def bigger(final, k=1.5):
    r = copy.deepcopy(final)
    for s in r['segments']:
        if s['type'] == 'descent':
            for f in ('dist_m', 'drop_m', 'max_kmh'):
                s[f] = round(s[f] * k, 1)
    for f in ('ski_dist_m', 'drop_m', 'max_kmh'):
        r['stats'][f] = round(r['stats'][f] * k, 1)
    return r


def chains():
    P = build.params()
    base = build.load_base(P)
    with open(os.path.join(build.FIX, 'dayrec-cases.json'), encoding='utf-8') as f:
        ex = {c['name']: c['expected']['final'] for c in json.load(f)['cases']}
    small, day = ex['run_single'], ex['full_day']
    away = bigger(day)
    out = []
    for name, recs in (
            ('a bigger day outside, then a day in Gudauri: its records are new', [(small, True), (away, False), (day, True)]),
            ('the first recording ever is outside: the next one is the first with a best', [(away, False), (small, True), (day, True)]),
            ('one descent recorded alone outside', [(small, True), (dict(bigger(small), mode='run'), False), (day, True)])):
        h, steps = moments.empty_history(), []
        for final, inside in recs:
            o = moments.moments(final, h, base.runs, P['moments'], inside=inside)
            steps.append({'inside': inside, 'final': final, 'expected': o})
            h = o['history']
        out.append({'name': name, 'steps': steps})
    return out


def text():
    return json.dumps({'schema': 1, 'about': 'A recording outside Gudauri sets no personal best in the history of the moments. Written by '
                       'tools/dayrec/awaymoments.py --write; the rule is in its head. chains: the steps of one history, from an empty one; '
                       'expected as in dayrec-moments.json, with the final result inline.', 'chains': chains()}, ensure_ascii=False, indent=1) + '\n'


if __name__ == '__main__':
    if sys.argv[1:] != ['--write']:
        sys.exit(__doc__)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text())
    print(OUT, os.path.getsize(OUT), 'bytes')
