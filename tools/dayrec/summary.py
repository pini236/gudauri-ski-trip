#!/usr/bin/env python3
"""The reference rule of the day summary (the light ski-day recordings; server/CONTRACT.md, "Ski-day day summaries").

In: the analysis result (ResultJson, or None when there is none), the reason the recording ended (the day file's
`stop` reason, "full", or None; `running` for a checkpoint, a day that has not ended) and, only when there is no result, the day file's point count and mode.
Out: the `summary` object of `dayrec_day_put`. Nothing with a position or a time of day comes out.

    python3 tools/dayrec/summary.py --write    rewrites tools/fixtures/dayrec-summary.json

The Android and iPhone code match that file (DaySummary.kt and its iPhone twin); test_summary.py checks it is current.

The rules, where the contract leaves a choice:
- Every number is rounded half up (floor(x + 0.5)); coverage keeps two decimals the same way. Bounds: seconds and
  points 0..86400, counts 0..10000, metres 0..200000, max_kmh 0..200 (a value outside is set to the bound).
- `seq`: one item per segment, in order; a descent is one `run` item per leg (no legs: one `run` item with no key).
  `n`: a lift's id; a run leg's keys (at most 8, only keys the server's patterns take); everything else has none.
- `cut`: the item touches a recording gap (gap.t0 <= item.t1 and gap.t1 >= item.t0), or it is the last item of a
  recording that did not end by `user` or `auto` (`auto` is a single descent that stopped by itself at the bottom).
  So in a checkpoint (`running`) the last item, the one still going on, is cut, and the ones before it are not.
- At most 200 items and at most 12,000 bytes of the summary as compact JSON: items are dropped from the start of the
  day and `seq_more` is true (the key is absent otherwise).
- Sent at all (`disclosure`, architect follow-ups 27 and 28): only after the recording card was accepted on this phone, at
  the card's version in force or a newer one, and only a recording that STARTED at or after the acceptance; summaries and
  checkpoints alike, before any request and before an identity is made. The accepted version goes along as the action's
  top-level `disclosure`. Otherwise the recording waits on the phone: no request, no failure, no event.
- No result: `health.analysis` is `no_points` (no reading) or `failed`, `totals` is empty and `seq` is empty.
"""
import datetime
import json
import math
import os
import re
import sys
from zoneinfo import ZoneInfo

HERE = os.path.dirname(os.path.abspath(__file__))
FIXTURES = os.path.join(HERE, '..', 'fixtures')
OUT = os.path.join(FIXTURES, 'dayrec-summary.json')
# the analysis version the synthetic finals carry is the shared one (raised in dayrec-params.json, never typed here)
PARAMS = json.load(open(os.path.join(FIXTURES, 'dayrec-params.json'), encoding='utf-8'))

ENDS = ('user', 'idle', 'outside', 'crash_recovery', 'full', 'auto', 'running')
CLEAN_ENDS = ('user', 'auto')
# the server's own patterns (dayrec_allow.mjs): a key it would refuse is left out, so the rest of the day still arrives
LIFT = re.compile(r'[0-9]{1,12}')
PISTE = re.compile(r'[A-Za-z0-9][A-Za-z0-9 .-]{0,39}')
SECONDS, COUNT, METRES, KMH = 86400, 10000, 200000, 200
MAX_ITEMS, MAX_KEYS, MAX_BYTES = 200, 8, 12000


def whole(x, top):
    return min(max(int(math.floor(x + 0.5)), 0), top)


def seconds(t0, t1):
    return whole((t1 - t0) / 1000.0, SECONDS)


def keys(names, pattern=PISTE):
    return [n for n in names if isinstance(n, str) and pattern.fullmatch(n)][:MAX_KEYS]


def items(result):
    """(kind, keys, t0, t1) of the whole day, in order."""
    for s in result.get('segments', []):
        t = s['type']
        if t == 'lift':
            yield 'lift', keys([s.get('lift')], LIFT), s['t0'], s['t1']
        elif t == 'descent':
            legs = s.get('legs') or [{'t0': s['t0'], 't1': s['t1'], 'runs': []}]
            for leg in legs:
                yield 'run', keys(leg.get('runs', [])), leg['t0'], leg['t1']
        elif t == 'stop':
            kind = s.get('kind')
            yield kind if kind in ('rest', 'queue', 'long') else 'rest', [], s['t0'], s['t1']
        elif t in ('walk', 'ascent', 'drive'):
            yield t, [], s['t0'], s['t1']


def totals(result):
    out = {}
    stats = result.get('stats') or {}
    for name, top in (('descents', COUNT), ('lifts', COUNT), ('ski_dist_m', METRES), ('drop_m', METRES),
                      ('ski_s', SECONDS), ('lift_s', SECONDS), ('lift_rise_m', METRES)):
        if stats.get(name) is not None:
            out[name] = whole(stats[name], top)
    if 'max_kmh' in stats:
        out['max_kmh'] = None if stats['max_kmh'] is None else whole(stats['max_kmh'], KMH)
    out['falls'] = whole(len(result.get('falls', [])), COUNT)
    segs = result.get('segments', [])
    out['stops'] = {k: whole(sum(1 for s in segs if s['type'] == 'stop' and s.get('kind') == k), COUNT)
                    for k in ('rest', 'queue', 'long')}
    off = [o for s in segs if s['type'] == 'descent' for o in s.get('offpiste', [])]
    out['offpiste'] = {'n': whole(len(off), COUNT), 'drop_m': whole(sum(o['drop_m'] for o in off), METRES),
                       'dist_m': whole(sum(o['dist_m'] for o in off), METRES)}
    return out


def size(summary):
    return len(json.dumps(summary, separators=(',', ':'), ensure_ascii=False).encode('utf-8'))


def summarize(result, end, points=None, mode=None):
    end = end if end in ENDS else 'unknown'
    health = {'end': end}
    if result is None:
        health['analysis'] = 'no_points' if not points else 'failed'
        health['points'] = whole(points or 0, SECONDS)
        if mode in ('day', 'run'):
            health['mode'] = mode
        return {'v': 1, 'health': health, 'totals': {}, 'seq': []}
    gaps = result.get('gaps', [])
    ms = [g['t1'] - g['t0'] for g in gaps]
    health.update({
        'rec_s': seconds(result['start'], result['end']),
        'points': whole(result['points'], SECONDS),
        'coverage': min(max(math.floor(result['coverage'] * 100 + 0.5) / 100.0, 0.0), 1.0),
        'gaps': {'n': whole(len(ms), COUNT), 'total_s': whole(sum(ms) / 1000.0, SECONDS),
                 'max_s': whole(max(ms, default=0) / 1000.0, SECONDS)},
        'baro': bool(result['baro']),
        'analysis': 'ok',
    })
    if result.get('mode') in ('day', 'run'):
        health['mode'] = result['mode']

    all_items = list(items(result))
    seq = []
    for i, (k, n, t0, t1) in enumerate(all_items):
        item = {'k': k, 'n': n, 's': seconds(t0, t1)}
        last = i == len(all_items) - 1
        if any(g['t0'] <= t1 and g['t1'] >= t0 for g in gaps) or (last and end not in CLEAN_ENDS):
            item['cut'] = True
        seq.append(item)
    out = {'v': 1, 'health': health, 'totals': totals(result), 'seq': seq[-MAX_ITEMS:]}
    if len(seq) > MAX_ITEMS:
        out['seq_more'] = True
    while out['seq'] and size(out) > MAX_BYTES:
        out['seq'] = out['seq'][1:]
        out['seq_more'] = True
    return out


def day_of(start_ms, tz):
    """The `day` of `dayrec_day_put`: the date the recording began, in the day file's own time zone (the mountain's)."""
    return datetime.datetime.fromtimestamp(start_ms / 1000.0, ZoneInfo(tz or 'Asia/Tbilisi')).date().isoformat()


DISCLOSURE = 1  # the recording card's version in force; raised when its line, or what is sent, changes


def sends(accepted, start_ms, version=DISCLOSURE):
    """The `disclosure` a recording is sent with, or None: it stays on the phone. `accepted`: {version, at} or None."""
    if accepted is None or accepted['version'] < version or start_ms < accepted['at']:
        return None
    return accepted['version']


# --- the fixture ----------------------------------------------------------------------------------------------------

T = 1_800_000_000_000


def seg(type_, a, b, **more):
    return dict({'type': type_, 't0': T + a * 1000, 't1': T + b * 1000}, **more)


def leg(a, b, runs, kind='run'):
    return {'t0': T + a * 1000, 't1': T + b * 1000, 'dist_m': 100.0, 'kind': kind, 'runs': runs}


def result(segments, end_s, gaps=(), falls=0, coverage=1.0, mode='day', stats=None):
    return {'analysis': PARAMS['analysis'], 'v': 1, 'resort': 'gudauri', 'mode': mode, 'points': end_s + 1, 'start': T,
            'end': T + end_s * 1000, 'baro': False, 'coverage': coverage,
            'gaps': [{'t0': T + a * 1000, 't1': T + b * 1000} for a, b in gaps],
            'falls': [{'t': T + 1000 * i, 'lat': 42.47, 'lon': 44.48} for i in range(falls)],
            'segments': segments, 'stats': stats if stats is not None else {}}


def built_cases():
    descent = seg('descent', 400, 700, legs=[leg(400, 500, ['Kudebi 1']), leg(500, 600, [], 'off'),
                                              leg(600, 700, ['Soliko 1', 'Soliko 2'])],
                  offpiste=[{'t0': T + 500000, 't1': T + 600000, 'drop_m': 40.5, 'dist_m': 210.4}], stops=[],
                  max_at={'t': T, 'lat': 42.47, 'lon': 44.48})
    plain = [seg('stop', 0, 90, kind='queue', lat=42.47, lon=44.48), seg('lift', 91, 399, lift='158744059'), descent]
    yield 'a day that ends by the user', result(plain, 700), 'user'
    yield 'the same day, the app was killed: the last leg is cut', result(plain, 700), 'crash_recovery'
    yield 'a single run that stopped by itself is not cut', result(plain, 700, mode='run'), 'auto'
    yield 'a gap inside a leg, and one between two segments', result(plain, 700, gaps=((91, 92), (510, 570))), 'user'
    yield 'no stop reason, two falls, half up', result(
        [seg('walk', 0, 10, dist_m=5.0), seg('ascent', 11, 20, rise_m=3.0), seg('drive', 21, 30), seg('stop', 31, 62, kind='long')],
        62, falls=2, coverage=0.875,
        stats={'descents': 0, 'lifts': 0, 'ski_dist_m': 1234.5, 'drop_m': 0.0, 'ski_s': 0, 'lift_s': 0,
               'lift_rise_m': 2.4, 'max_kmh': None, 'max_at': None}), None
    yield 'out of range numbers go to the bound, odd keys go', result(
        [seg('descent', 0, 100, legs=[leg(0, 100, ['Zuma', 'שם', 'x' * 41] + ['u%d' % i for i in range(9)])])], 100,
        stats={'descents': 20000, 'lifts': 0, 'ski_dist_m': 900000.0, 'drop_m': -3.0, 'ski_s': 100, 'lift_s': 0,
               'lift_rise_m': 0.0, 'max_kmh': 412.0}), 'user'
    yield 'a part longer than a day goes to the bound', result([seg('walk', 0, 90000)], 90000), 'user'
    yield 'a descent with no legs', result([seg('descent', 0, 60, legs=[])], 60), 'idle'
    yield 'more than 200 items: the last 200', result(
        [seg('stop', i * 10, i * 10 + 9, kind='rest') for i in range(205)], 2049), 'user'
    yield 'too long for 12,000 bytes: more items go from the start', result(
        [seg('descent', i * 10, i * 10 + 9, legs=[leg(i * 10, i * 10 + 9, ['New Goodaura', 'u1259783829', 'Sportuli 2'])])
         for i in range(200)], 1999), 'user'


def cases():
    with open(os.path.join(FIXTURES, 'dayrec-cases.json'), encoding='utf-8') as f:
        ref = json.load(f)
    out = []
    for c in ref['cases']:
        if c['name'] in ('full_day', 'falls', 'signal_loss', 'offpiste', 'queue_and_hut', 'run_single', 'crash_resume', 'drive_up'):
            end = 'auto' if c['name'] == 'run_single' else 'user'
            out.append({'name': 'analyzer: ' + c['name'], 'result': c['expected']['final'], 'end': end})
    out += [{'name': n, 'result': r, 'end': e} for n, r, e in built_cases()]
    out.append({'name': 'no result and no reading', 'result': None, 'end': 'user', 'points': 0, 'mode': 'day'})
    out.append({'name': 'no result though there are readings', 'result': None, 'end': 'crash_recovery', 'points': 320, 'mode': 'run'})
    for c in out:
        c['summary'] = summarize(c['result'], c['end'], c.get('points'), c.get('mode'))
    return out


def running_cases():
    """Checkpoints (24.12.2026): the day so far, `end` running. Their own list, so a client without checkpoints reads `cases` as before."""
    lift = seg('lift', 0, 300, lift='158744059')
    half = seg('descent', 301, 420, legs=[leg(301, 380, ['Kudebi 1']), leg(380, 420, ['Soliko 1'])], offpiste=[], stops=[])
    whole_run = seg('descent', 301, 600, legs=[leg(301, 600, ['Kudebi 1'])], offpiste=[], stops=[])
    out = [
        {'name': 'running in the middle of a descent: the leg going on is cut', 'result': result([lift, half], 420), 'end': 'running'},
        {'name': 'running between two items: the descent before is whole, the wait going on is cut',
         'result': result([lift, whole_run, seg('stop', 601, 640, kind='rest')], 640), 'end': 'running'},
        {'name': 'running, no reading yet', 'result': None, 'end': 'running', 'points': 0, 'mode': 'day'},
        {'name': 'running, readings and no result yet', 'result': None, 'end': 'running', 'points': 45, 'mode': 'run'},
    ]
    for c in out:
        c['summary'] = summarize(c['result'], c['end'], c.get('points'), c.get('mode'))
    return out


def disclosure_cases():
    """When a recording may leave the phone. Their own list, so a client without the card reads the others as before."""
    ok = {'version': 1, 'at': T}
    out = [
        {'name': 'not accepted: nothing is sent', 'accepted': None, 'version': 1, 'start': T},
        {'name': 'started a moment before the acceptance: stays on the phone', 'accepted': ok, 'version': 1, 'start': T - 1},
        {'name': 'started days before the acceptance: stays on the phone', 'accepted': ok, 'version': 1, 'start': T - 3 * 86_400_000},
        {'name': 'started at the acceptance: sent', 'accepted': ok, 'version': 1, 'start': T},
        {'name': 'started after the acceptance: sent', 'accepted': ok, 'version': 1, 'start': T + 60_000},
        {'name': 'the card has a newer version than the accepted one: nothing until it is accepted again', 'accepted': ok, 'version': 2, 'start': T + 60_000},
        {'name': 'accepted at the newer version: sent with it', 'accepted': {'version': 2, 'at': T}, 'version': 2, 'start': T + 60_000},
    ]
    for c in out:
        c['disclosure'] = sends(c['accepted'], c['start'], c['version'])
    return out


def fixture():
    days = [(1_799_645_400_000, 'Asia/Tbilisi'), (1_799_697_599_000, 'Asia/Tbilisi'), (1_799_697_600_000, 'Asia/Tbilisi'),
            (1_799_697_600_000, None)]
    return {
        'schema': 1,
        'note': 'The day summary of dayrec_day_put, from the analysis result and the stop reason. Written by '
                'tools/dayrec/summary.py --write; the rules are in its head.',
        'days': [{'start': s, 'tz': z, 'day': day_of(s, z)} for s, z in days],
        'cases': cases(),
        'running': running_cases(),
        'disclosure': disclosure_cases(),
    }


def text():
    return json.dumps(fixture(), ensure_ascii=False, separators=(',', ':')).replace('},{"name":', '},\n{"name":').replace('],"running":', '],\n"running":').replace('],"disclosure":', '],\n"disclosure":') + '\n'


if __name__ == '__main__':
    if sys.argv[1:] != ['--write']:
        sys.exit(__doc__)
    with open(OUT, 'w', encoding='utf-8') as f:
        f.write(text())
    print(OUT, os.path.getsize(OUT), 'bytes')
