#!/usr/bin/env python3
"""The reference rules of the day screen over several recordings of one date (design/handoff/2026-12-24-days-by-date/README.md,
"The day screen", boards DD50 to DD67; architect follow-up 11, conditions 2 to 4, and follow-up 21).

    python3 tools/dayrec/dayscreen.py --write    rewrites tools/fixtures/day-screen.json

It only reads: one date's recordings and their analysis results, put together to be shown. Which date a recording belongs to,
its order in it, the date's sums and the trip count are NOT here: they are days.py and days-by-date.json.

In: `recordings` (the fields of days.py, one date) and `results` (by id: the analysis result of each `ok` one, tools/dayrec/README.md).
Out, the screen:

1. ids: the recordings that are in the day, in order: the ones that make their date a day of the trip (days.counts) and every one
   that is not analysed (it is never "no descents"). page: one -> today's screen of that recording, untouched (a branch, not this
   rule fed one item; only its numbers are given here, to compare); merged -> two or more; closed -> none left.
2. numbers, of the `ok` recordings (null when there are none): descents, drop_m, dist_m: sums. max_kmh: the highest, max_id and
   max_at: whose and when, the earlier recording on a tie; one pin, one bubble. hole_only: every descent was in a hole (DD64).
   time_ms: the time covered by their spans (first reading to last), so an overlap counts once and the time between never does.
   hours: time_ms in hours, one decimal, half up. where: today's DayTimelineRules.where over the recordings: skiing (moving_s, else
   the length; not a hole), lifts, queues, in seconds, and the rest up to time_ms; scaled down together when they pass it.
3. whole: false while a recording waits for its analysis: film, story and share wait. A failed or a running one does not hold them.
   They also need a line to show: numbers, and not hole_only.
4. rows: each recording's own rows first, exactly as today's timeline makes them for it alone (rows_of below, a port of
   DayTimelineRules.rows): so a queue, a break or a hole never sees another recording. Then all by time, equal times by recording.
   Not analysed: one row, `pending` | `failed` | `running`, with its hours (running: only when it began).
   Time with no recording has NO row (Pini, 25.12.2026). A gap is the time between the end of what came before (the latest end
   so far) and the next recording's beginning, at least a minute. Two kinds of row can come from it:
   cut: at the gap's beginning, when the recording that ended there had no closing line; only its tag, "cut off at" (DD54).
   unrec: a recording that lies in the gap, even in part, and has nothing to show (DD67): at its own start, with its hours (to: null
   when no end is known) and why: `no_location` (it never received one: app.md_loc_none) or `no_descents` (app.md_rec_none). One
   row each. A recording outside Gudauri WITH descents worked, so it has no row, and neither has one that lies before the first or
   after the last recording of the day. A failed one is of the day and always has its row (`failed`: no reason, only hours).
5. heads: `morning` before 12:00 and `noon` from 12:00 on the day's date; before the first row of a later date a head with that
   date, and no morning or noon after it. A head comes when it changes; its count is the descents under it.
   `alone` in the fixture: the same heads on the page of ONE recording, so what came after midnight is last there too, not under
   "morning" at the top (Pini, 25.12.2026). One that does not cross midnight has the page it had: its morning, then its noon.
6. chart, recorded time only: `block` (recordings that touch, overlap or are less than a minute apart are one block) and `seam`
   between two blocks. Only analysed recordings are on it. min: the seam's minutes; null when a recording that is not analysed
   lies there (its time was recorded, so no length is said).
   axis: x of a time, in a chart `w` wide with seams of `seam` (40 the chart, 14 the small strip); all the seams together take at
   most 0.6 of the width; the rest is shared by the blocks by their time. Inside a seam x runs evenly between its two sides.
7. list ("Recordings of the day", from two): each with its hours (to_date: when it ended on another date), its own numbers (null: not
   analysed) and whether it can be deleted (never the one being recorded now).
8. after: the same date after each of `delete`, one after the other. Everything is computed again from what is left.

Hours are of each recording's own time zone. Every recording here is synthetic.
"""
import json
import math
import os
import sys

import days
from days import at, hm, r1, rec
from summary import day_of

OUT = os.path.join(days.FIX, 'day-screen.json')
MIN = 60000
QUEUE_MIN, QUEUE_JOIN_MS, WALK_M, REST_MIN = 3, 3 * MIN, 150.0, 10  # DayModel, DayTimelineRules
NOON = 12
SEAM_SHARE = 0.6
NOT_ANALYSED = ('pending', 'failed', 'running')


def half_up(x):
    return int(math.floor(x + 0.5))


def span(r):
    a = r['start'] if r['first'] is None else r['first']
    return a, a if r['end'] is None else max(a, r['end'])


def in_day(recs):
    return [r for r in sorted(recs, key=lambda r: (r['start'], r['id'])) if r['state'] != 'ok' or days.counts(r)]


def why(recs, a, b):
    """The recordings with nothing to show that lie, even in part, between two times: (its start, its end or None, it, the reason)."""
    out = []
    for r in sorted(recs, key=lambda r: (r['start'], r['id'])):
        if not days.hidden(r) or (r['first'] is not None and r['descents'] > 0):
            continue
        x = span(r)[0]
        y = r['end'] if r['end'] is not None else r.get('stop_at')
        if x < b and (x if y is None else y) > a:
            out.append((x, y, r, 'no_location' if r['first'] is None else 'no_descents'))
    return out


def rows_of(res):
    """Today's rows of one recording."""
    segs, all_ = res['segments'], []
    for i, s in enumerate(segs):
        t, n = s['type'], (s['t1'] - s['t0']) // MIN
        if t == 'lift':
            all_.append({'kind': 'lift', 't': s['t0'], 'name': s['name'], 'min': n, 'queue': 0})
        elif t == 'descent':
            all_.append({'kind': 'descent', 't': s['t0'], 'gap': s.get('gap', False)})
        elif t == 'stop' and s['kind'] == 'queue' and n >= QUEUE_MIN:
            all_.append({'kind': 'queue', 't': s['t0'], 'min': n})
        elif t == 'stop' and s['kind'] == 'long' and n >= REST_MIN:
            all_.append({'kind': 'break', 't': s['t0'], 'min': n})
        elif t == 'walk' and s['dist_m'] >= WALK_M:
            all_.append({'kind': 'walk', 't': s['t0']})
    out, last = [], None
    for x in all_:
        if x['kind'] == 'lift':
            if out and out[-1]['kind'] == 'queue' and x['t'] - (out[-1]['t'] + out[-1]['min'] * MIN) <= QUEUE_JOIN_MS:
                q = out.pop()
                x = dict(x, t=q['t'], queue=q['min'])
            last = x['name']
        elif x['kind'] == 'break':
            x = dict(x, after_lift=last)
        out.append(x)
    return out


def covered(spans):
    total, end = 0, None
    for a, b in sorted(spans):
        total += max(0, b - (a if end is None else max(a, end)))
        end = b if end is None else max(end, b)
    return total


def numbers(ok, results):
    if not ok:
        return None
    top = None
    for r in ok:
        if r['max_kmh'] is not None and (top is None or r['max_kmh'] > top['max_kmh']):
            top = r
    ms = covered([span(r) for r in ok])
    segs = [s for r in ok for s in results[r['id']]['segments']]
    downs = [s for s in segs if s['type'] == 'descent']

    def secs(xs):
        return sum((s['t1'] - s['t0']) / 1000.0 for s in xs)
    ski = sum(s['moving_s'] if s['moving_s'] > 0 else secs([s]) for s in downs if not s.get('gap'))
    lift = secs(s for s in segs if s['type'] == 'lift')
    queue = secs(s for s in segs if s['type'] == 'stop' and s['kind'] == 'queue')
    used, total = ski + lift + queue, ms / 1000.0
    k = total / used if used > total else 1.0
    return {
        'descents': sum(r['descents'] for r in ok), 'drop_m': r1(sum(r['drop_m'] for r in ok)), 'dist_m': r1(sum(r['dist_m'] for r in ok)),
        'max_kmh': top and top['max_kmh'], 'max_id': top and top['id'], 'max_at': top and results[top['id']]['stats']['max_at']['t'],
        'hole_only': all(s.get('gap', False) for s in downs),
        'time_ms': ms, 'hours': '%d.%d' % divmod(half_up(ms / 360000.0), 10),
        'where': {'ski_s': r1(ski * k), 'lift_s': r1(lift * k), 'queue_s': r1(queue * k), 'rest_s': r1(max(0.0, total - used * k))},
    }


def rows(date, rs, results, nums, recs):
    out, before, said = [], None, set()  # before: the recording with the latest end so far
    for k, r in enumerate(rs):
        a, b = span(r)
        if before is not None:
            e = span(before)[1]
            if a - e >= MIN:
                if before['cut_at'] is not None and before['state'] != 'running':
                    out.append((e, k, {'kind': 'cut', 't': e, 'at': hm(e, before['tz']), 'tz': before['tz']}))
                for x, y, h, reason in why(recs, e, a):
                    if h['id'] not in said:
                        said.add(h['id'])
                        out.append((x, k, {'kind': 'unrec', 'id': h['id'], 'reason': reason, 't': x, 'at': hm(x, h['tz']),
                                           'to': None if y is None else hm(y, h['tz']), 'tz': h['tz']}))
        if r['state'] in NOT_ANALYSED:
            out.append((a, k, {'kind': r['state'], 'id': r['id'], 't': a, 'at': hm(a, r['tz']),
                               'to': None if r['state'] == 'running' or r['end'] is None else hm(b, r['tz']), 'tz': r['tz']}))
        else:
            for x in rows_of(results[r['id']]):
                x = dict(x, id=r['id'], at=hm(x['t'], r['tz']), tz=r['tz'])
                if x['kind'] == 'descent':
                    seg = next(s for s in results[r['id']]['segments'] if s['type'] == 'descent' and s['t0'] == x['t'])
                    x['top'] = r['id'] == nums['max_id'] and seg.get('max_at') is not None and seg['max_at']['t'] == nums['max_at']
                out.append((x['t'], k, x))
        if before is None or b > span(before)[1]:
            before = r
    # by time; at one time the earlier recording's rows, then the gap's (added first of the next one's), then the next one's
    out = [x for _, _, x in sorted(out, key=lambda e: (e[0], e[1]))]
    done, head = [], None
    for x in out:
        tz = x.pop('tz')
        d = day_of(x['t'], tz)
        key = {'date': d} if d > date else {'part': 'morning' if int(hm(x['t'], tz)[:2]) < NOON else 'noon'}
        if head is None or any(head.get(k) != v for k, v in key.items()):
            head = {'kind': 'head', **key, 'descents': 0}
            done.append(head)
        head['descents'] += x['kind'] == 'descent'
        done.append(x)
    return done


def chart(rs):
    out = []
    for r in (r for r in rs if r['state'] == 'ok'):
        a, b = span(r)
        cur = out[-1] if out else None
        if cur is None or a - cur['to'] >= MIN:
            if cur is not None:
                hidden = any(x['state'] != 'ok' and span(x)[0] < a and span(x)[1] >= cur['to'] for x in rs)
                out.append({'kind': 'seam', 'from': cur['to'], 'to': a, 'min': None if hidden else half_up((a - cur['to']) / MIN)})
            out.append({'kind': 'block', 'from': a, 'to': b, 'ids': [r['id']]})
        else:
            cur['to'] = max(cur['to'], b)
            cur['ids'].append(r['id'])
    return out


def x_of(parts, t, w, seam):
    n = sum(p['kind'] == 'seam' for p in parts)
    s = min(seam, SEAM_SHARE * w / n) if n else 0.0
    k = (w - n * s) / max(1, sum(p['to'] - p['from'] for p in parts if p['kind'] == 'block'))
    x = 0.0
    for p in parts:
        size = s if p['kind'] == 'seam' else (p['to'] - p['from']) * k
        if t <= p['to']:
            return x + size * max(0, t - p['from']) / max(1, p['to'] - p['from'])
        x += size
    return float(w)


def axis(parts):
    if not parts:
        return []
    ts = sorted({t for p in parts for t in (p['from'], (p['from'] + p['to']) // 2, p['to'])})
    return [{'w': w, 'seam': s, 'x': [[t, round(x_of(parts, t, w, s), 2)] for t in ts]} for w, s in ((379, 40), (320, 40), (359, 14))]


def listed(r, date):
    a, b = span(r)
    ends = r['state'] != 'running' and r['end'] is not None
    to_date = day_of(b, r['tz']) if ends else date
    ok = r['state'] == 'ok'
    return {'id': r['id'], 'from': hm(a, r['tz']), 'to': hm(b, r['tz']) if ends else None, 'to_date': to_date if to_date != date else None,
            'descents': r['descents'] if ok else None, 'drop_m': r['drop_m'] if ok else None, 'deletes': r['state'] != 'running'}


def screen(recs, results):
    rs = in_day(recs)
    if not rs:
        return {'page': 'closed', 'ids': []}
    nums = numbers([r for r in rs if r['state'] == 'ok'], results)
    head = {'page': 'one' if len(rs) == 1 else 'merged', 'ids': [r['id'] for r in rs], 'numbers': nums}
    if len(rs) == 1:
        return head
    date = day_of(rs[0]['start'], rs[0]['tz'])
    parts = chart(rs)
    return {**head, 'whole': all(r['state'] != 'pending' for r in rs), 'rows': rows(date, rs, results, nums, recs), 'chart': parts, 'axis': axis(parts),
            'list': [listed(r, date) for r in rs]}


# --- the fixture ----------------------------------------------------------------------------------------------------

def result(a, b, segs, gaps=()):
    downs = [s for s in segs if s['type'] == 'descent']
    fast = max((s for s in downs if s.get('max_at')), key=lambda s: s['max_kmh'], default=None)
    return {'start': a, 'end': b, 'gaps': [{'t0': x, 't1': y} for x, y in gaps], 'segments': segs, 'stats': {
        'descents': len(downs), 'lifts': sum(s['type'] == 'lift' for s in segs), 'ski_dist_m': r1(sum(s['dist_m'] for s in downs)),
        'drop_m': r1(sum(s['drop_m'] for s in downs)), 'max_kmh': fast and fast['max_kmh'], 'max_at': fast and dict(fast['max_at'])}}


def lift(a, b, name='Goodaura'):
    return {'type': 'lift', 't0': a, 't1': b, 'lift': '1', 'name': name, 'rise_m': 540.0}


def down(a, b, kmh=48.0, drop=300.0, dist=1500.0, run='Tatra 1'):
    return {'type': 'descent', 't0': a, 't1': b, 'legs': [{'t0': a, 't1': b, 'dist_m': dist, 'kind': 'run', 'runs': [run]}], 'dist_m': dist, 'drop_m': drop,
            'moving_s': (b - a) // 1000 - 20, 'max_kmh': kmh, 'max_at': {'t': (a + b) // 2 // 1000 * 1000, 'lat': 42.48, 'lon': 44.49}, 'stops': [], 'offpiste': []}


def hole(a, b, drop=410.0):
    return {'type': 'descent', 't0': a, 't1': b, 'legs': [], 'dist_m': 0.0, 'drop_m': drop, 'moving_s': 0, 'max_kmh': None, 'max_at': None, 'stops': [],
            'offpiste': [], 'gap': True}


def stop(kind, a, b):
    return {'type': 'stop', 't0': a, 't1': b, 'lat': 42.48, 'lon': 44.49, 'kind': kind}


def filled(r):
    """A result for a recording of days-by-date.json: its descents one after the other, each after a lift, and its own numbers."""
    a, b = span(r)
    n = r['descents']
    if not n:
        return result(a, b, [])
    step, segs = (b - a) // n // 1000 * 1000, []
    for i in range(n):
        t = a + i * step
        segs += [lift(t, t + step * 2 // 5), down(t + step // 2, t + step * 9 // 10, r['max_kmh'] - (0 if i == n // 2 else 7), r['drop_m'] / n, r['dist_m'] / n)]
    res = result(a, b, segs)
    res['stats'].update(drop_m=r['drop_m'], ski_dist_m=r['dist_m'])
    return res


def own(id, start, end, segs=(), gaps=(), **kw):
    """A recording and its result, from segments given as (maker, minutes from the start, minutes to, *more)."""
    r = rec(id, start, end, **kw)
    if r['state'] != 'ok':
        return r, None
    a, b = span(r)
    res = result(a, b, [f(a + int(x * MIN), a + int(y * MIN), *more) for f, x, y, *more in segs], [(a + x * MIN, a + y * MIN) for x, y in gaps])
    st = res['stats']
    r.update(descents=st['descents'], drop_m=st['drop_m'], dist_m=st['ski_dist_m'], max_kmh=st['max_kmh'])
    return r, res


def nowhere(id, start, stop):
    """A closed recording that never received a location (stop None: no closing time in its log)."""
    return dict(rec(id, start, None, inside=False), stop_at=at(stop) if stop else None), None


def queue(a, b):
    return stop('queue', a, b)


def long_stop(a, b):
    return stop('long', a, b)


D = '2027-01-1'
RIDE = [(lift, 0, 7), (down, 9, 16)]
SHARED = [  # (the case of days-by-date.json, its date)
    ('one recording', D + '1'),
    ('two recordings with a break: one date', D + '1'),
    ('six recordings in a date', D + '4'),
    ('one analysed and one not: the numbers known', D + '2'),
    ('no descents beside a recording with: one date', D + '2'),
    ('several, a record and cuts: both, the first cut', D + '2'),
    ('the clock went back: they overlap, the last end is the later one', D + '2'),
    ('recording now after a finished one', D + '2'),
]
OWN = [  # groups that days-by-date.json does not have; test_dayscreen.py checks that days.py puts each on one date
    ('three recordings, the middle one cut; then deleted one by one', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE + [(lift, 20, 27), (down, 29, 38, 61.5)]),
        own('b', D + '1T10:35', D + '1T11:20', RIDE, cut=True),
        own('c', D + '1T12:10', D + '1T13:00', [(lift, 0, 7), (down, 9, 16, 55.0)])], ['b', 'a', 'c']),
    ('the second goes past midnight: a head with the date', [
        own('a', D + '2T16:32', D + '2T17:20', RIDE + [(lift, 32, 38), (down, 40, 47)]),
        own('b', D + '2T23:40', D + '3T00:35', [(lift, 0, 6), (down, 8, 15), (lift, 32, 38), (down, 41, 48, 52.0)])], []),
    ('a seam that ends after midnight', [
        own('a', D + '2T22:00', D + '2T23:50', RIDE), own('b', D + '2T23:55', D + '3T00:20', [(lift, 10, 16), (down, 17, 23)])], []),
    ('less than a minute between them: no seam, and the queue of one is not of the lift of the other', [
        own('a', D + '1T09:00', D + '1T09:30', RIDE + [(queue, 24, 30)]), own('b', D + '1T09:30:40', D + '1T10:10', [(lift, 0, 7), (long_stop, 8, 25), (down, 26, 33)])], []),
    ('a minute between them: a seam', [
        own('a', D + '1T09:00', D + '1T09:30', RIDE), own('b', D + '1T09:31', D + '1T10:10', RIDE)], []),
    ('they touch: two descents, never one', [
        own('a', D + '1T09:00', D + '1T09:20', [(lift, 0, 7), (down, 9, 20, 44.0)]), own('b', D + '1T09:20', D + '1T09:40', [(down, 0, 6, 44.0)])], []),
    ('a break after the break in the recording: it follows no lift of the other', [
        own('a', D + '1T09:00', D + '1T09:20', RIDE), own('b', D + '1T11:00', D + '1T12:10', [(long_stop, 0, 40), (lift, 42, 49), (down, 50, 58)])], []),
    ('they overlap in part: the time counts once', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE), own('b', D + '1T09:40', D + '1T10:30', [(lift, 5, 12), (down, 13, 21)])], []),
    ('one that failed between two: no length on the chart, its hours in the rows', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE), own('b', D + '1T10:20', D + '1T11:00', state='failed'), own('c', D + '1T11:30', D + '1T12:30', RIDE)], []),
    ('one that waits first, two that are ready', [
        own('a', D + '1T09:00', D + '1T10:00', state='pending'), own('b', D + '1T10:20', D + '1T11:00', RIDE), own('c', D + '1T11:30', D + '1T12:30', RIDE)], ['a']),
    ('nothing is analysed: only hours', [
        own('a', D + '1T09:00', D + '1T10:00', state='failed'), own('b', D + '1T10:20', None, state='failed')], []),
    ('only a descent with no signal, inside a day: its metres count, not its speed or km', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE), own('b', D + '1T11:00', D + '1T11:30', [(lift, 0, 7), (hole, 10, 16)], [(9, 17)])], ['a']),
    ('every descent of both had no signal', [
        own('a', D + '1T09:00', D + '1T09:30', [(hole, 10, 16)], [(9, 17)]), own('b', D + '1T11:00', D + '1T11:30', [(hole, 10, 14, 220.0)], [(9, 15)])], []),
    ('the same top speed: the earlier one has the pin', [
        own('a', D + '1T09:00', D + '1T09:30', RIDE), own('b', D + '1T11:00', D + '1T11:30', RIDE)], []),
    ('a header of another zone: its own hours', [
        own('a', D + '1T09:00', D + '1T09:30', RIDE, tz='Asia/Jerusalem'), own('b', D + '1T12:00', D + '1T12:30', RIDE)], []),
    ('a recording with no descents inside the gap: the gap says so, and not once it is deleted', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE), own('b', D + '1T10:20', D + '1T10:40', []), own('c', D + '1T11:30', D + '1T12:30', RIDE)], ['b']),
    ('a recording outside Gudauri that lies in the gap only in part', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE), own('b', D + '1T09:30', D + '1T10:20', RIDE, inside=False), own('c', D + '1T11:30', D + '1T12:30', RIDE)], []),
    ('a recording that received no location inside the gap', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE), nowhere('b', D + '1T10:20', D + '1T10:45'), own('c', D + '1T11:30', D + '1T12:30', RIDE)], ['c']),
    ('no location, and its end is not known: only when it began', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE), nowhere('b', D + '1T10:20', None), own('c', D + '1T11:30', D + '1T12:30', RIDE)], []),
    ('outside Gudauri inside the gap: with descents no row, without them a row', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE), own('b', D + '1T10:10', D + '1T10:40', RIDE, inside=False), own('c', D + '1T10:50', D + '1T11:10', [], inside=False),
        own('d', D + '1T11:30', D + '1T12:30', RIDE)], []),
    ('before the first and after the last there is no row', [
        own('a', D + '1T08:00', D + '1T08:20', []), own('b', D + '1T09:00', D + '1T10:00', RIDE), own('c', D + '1T11:30', D + '1T12:30', RIDE), nowhere('d', D + '1T13:00', D + '1T13:05')], []),
    ('the first was cut, and two in the gap have nothing to show: the tag and two rows', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE, cut=True), own('b', D + '1T10:05', D + '1T10:15', [], cut=True), nowhere('c', D + '1T10:20', D + '1T10:30'),
        own('d', D + '1T11:30', D + '1T12:30', RIDE)], ['a']),
    ('the first was cut, and one with no descents had begun before it ended', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE, cut=True), own('b', D + '1T09:50', D + '1T10:10', []), own('c', D + '1T11:30', D + '1T12:30', RIDE)], []),
    ('one that failed, was cut, and has no descents after it: hours, the tag, the reason', [
        own('a', D + '1T09:00', D + '1T10:00', RIDE), own('b', D + '1T10:20', D + '1T10:40', state='failed', cut=True), own('c', D + '1T10:50', D + '1T11:00', []),
        own('d', D + '1T11:30', D + '1T12:30', RIDE)], []),
]
ALONE = [  # one recording: the heads of its own page
    ('it does not cross midnight: morning, then noon', own('a', D + '1T11:30', D + '1T12:40', RIDE + [(lift, 32, 38), (down, 40, 47, 52.0)])),
    ('from the evening past midnight: what came after is last, under its date', own('a', D + '2T23:40', D + '3T00:35', RIDE + [(lift, 32, 38), (down, 41, 48, 52.0)])),
    ('from the morning past midnight: morning, noon, the date', own('a', D + '2T11:30', D + '3T01:00', RIDE + [(lift, 60, 66), (down, 70, 77), (lift, 760, 766), (down, 770, 777, 52.0)])),
    ('it began after midnight: the new day, in its morning', own('a', D + '3T00:12', D + '3T01:00', RIDE)),
    ('it began before midnight and every row is after it: the date only', own('a', D + '2T23:58', D + '3T00:40', [(lift, 5, 12), (down, 14, 21)])),
    ('left on until the next noon: one head for the new date', own('a', D + '2T22:00', D + '3T12:30', RIDE + [(lift, 600, 607), (down, 610, 617), (lift, 850, 856), (down, 860, 867)])),
    ("a header of another zone: its own midnight", own('a', D + '2T23:40', D + '3T00:35', RIDE + [(lift, 32, 38), (down, 41, 48, 52.0)], tz='Asia/Jerusalem')),
]


def shared(name, date):
    with open(days.OUT, encoding='utf-8') as f:
        c = next(c for c in json.load(f)['cases'] if c['name'] == name)
    ids = next(d['ids'] for d in c['dates'] if d['date'] == date)
    recs = [next(r for r in c['recordings'] if r['id'] == i) for i in ids]
    return recs, {r['id']: filled(r) for r in recs if r['state'] == 'ok'}


def case(name, recs, results, delete, group=None):
    after, left = [], recs
    for i in delete:
        left = [r for r in left if r['id'] != i]
        after.append(screen(left, results))
    return {'name': name, 'group': group, 'recordings': recs, 'results': results, 'screen': screen(recs, results), 'delete': delete, 'after': after}


def alone(name, pair):
    r, res = pair
    return {'name': name, 'recording': r, 'result': res,
            'rows': rows(day_of(r['start'], r['tz']), [r], {r['id']: res}, numbers([r], {r['id']: res}), [r])}


def fixture():
    cases = [case(n, *shared(n, d), [], {'case': n, 'date': d}) for n, d in SHARED]
    cases += [case(n, [r for r, _ in xs], {r['id']: s for r, s in xs if s}, dl) for n, xs, dl in OWN]
    return {
        'schema': 1,
        'about': 'The day screen over the recordings of one date (step B). Written by tools/dayrec/dayscreen.py --write; the rules and the '
                 'fields are in its head. All synthetic. group: the case and the date of days-by-date.json that the recordings are of (null: it '
                 'has no such group). results: the analysis result by id, only the fields the screen reads. screen: what is shown; after: the '
                 'same after each delete. page `one` is today\'s screen of that recording; alone: only the heads and rows of such a page. Metres and seconds to 0.05, x to 0.05.',
        'tol': 0.05,
        'cases': cases,
        'alone': [alone(n, x) for n, x in ALONE],
    }


def dump(v, ind=0):
    # one line per recording, result, row and axis: the file is read by people too
    flat = json.dumps(v, ensure_ascii=False)
    if len(flat) <= 170 or not isinstance(v, (dict, list)):
        return flat
    pad = '\n' + ' ' * (ind + 1)
    items = [json.dumps(k, ensure_ascii=False) + ': ' + dump(x, ind + 1) for k, x in v.items()] if isinstance(v, dict) else [dump(x, ind + 1) for x in v]
    o, c = '{}' if isinstance(v, dict) else '[]'
    return o + pad + (',' + pad).join(items) + '\n' + ' ' * ind + c


def text():
    return dump(fixture()) + '\n'


if __name__ == '__main__':
    if sys.argv[1:] != ['--write']:
        sys.exit(__doc__)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text())
    print(OUT, os.path.getsize(OUT), 'bytes')
