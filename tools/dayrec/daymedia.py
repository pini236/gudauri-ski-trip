#!/usr/bin/env python3
"""The reference rules of the film, the story and the share picture of a date with several recordings
(design/handoff/2026-12-24-days-by-date/README.md, boards DD51, DD55, DD56; docs/ARCHITECTURE.md, dayrec follow-up 16).

    python3 tools/dayrec/daymedia.py --write    rewrites tools/fixtures/day-media.json

media(recordings, results, saved, M) is a pure function: no clock, no locale, no file, no history, nothing written. The app reads
the files and passes them in. M: the `moments` section of dayrec-params.json.

In: `recordings` and `results` as in dayscreen.py. `saved`: by recording id, the content of its saved moments (`.moments.json`),
or null when it has none. Only their `items` are read: the moments' counters are never run for a date.
Which recordings are in the day, their order (start, then id), the numbers and the seams are dayscreen.py's (in_day, numbers,
chart). A date with one recording never comes here: it keeps its own film and story.

1. ready: film, story and share are offered. No recording of the day waits for its analysis or is being recorded now: each is
   analysed or failed. A failed one holds nothing. There is a line to show: at least one is analysed, and not every descent was
   in a hole. When not ready, film and story are null.

2. film, "the day in a minute", over the analysed recordings. T0 is the first reading, T1 the last. n = (T1 - T0) // 1000 + 1
   seconds, second k begins at T0 + k * 1000. The weight of a second, a later line over an earlier one:
     1   any second
     4   of a descent, from the second that has its beginning up to, not with, the second that has its end; not a descent that was
         in a hole, and not the seconds of the recording's own `gaps` (counted the same way): nothing is drawn there
     12  at most 6000 ms from the date's top speed (numbers.max_at), before or after
     0   any part of it is in a seam: from the second that has its beginning up to the first that begins at its end or later
   (The weights are 0.25, 1 and 3 times four.) S is the sum of all but the last second's. With S = 0 there is no film.
   ms[k], the film's place at second k, is a whole number of ms: 60000 * (the sum of the weights before k) / S, half up. The place
   is rounded, not each second's length, so nothing is left over at the end: ms[n - 1] is 60000, for any number of recordings.
     at(f), the day's time at film ms f: T0 for f <= 0, T0 + (n - 1) * 1000 from the end on; else, with lo the last second whose
       place is not after f and hi = lo + 1: T0 + lo * 1000 + (f - ms[lo]) * 1000 // (ms[hi] - ms[lo]). It is never inside a seam.
     of(t), the film ms at the day's time t: s = t - T0 kept in 0 .. (n - 1) * 1000, i = min(s // 1000, n - 2):
       ms[i] + (ms[i + 1] - ms[i]) * (s - i * 1000) // 1000. All of a seam is one place.

3. story: null when an analysed recording has no saved moments (it was cut and not closed): "of the day" could be false.
   A saved moment speaks of one recording, here it speaks of the date. Recordings are taken in order; when two are equal in any of
   the rules below ("the greatest", "the earliest") the earlier recording's is taken. "End" is the latest end of the day's
   recordings. Seconds and minutes are rounded as the engine does: to the nearest, a half to the even one.
     fall, offpiste          every one
     all_color               once a colour
     fastest                 the one of the recording that has the date's top speed (numbers.max_id). When it has nth: nth and of
                             over the date's descents, when again from them (early: 2 * nth <= of)
     longest_descent         the greatest dist_m
     queue                   the greatest s; total_s and count over the date's queues
     steepest                the greatest deg; ever: any of that deg has it
     first_color             by colour the earliest; first_ever: any; n: the sum; day_n: the least
     new_runs                the earliest; runs: each once, in order; done: the greatest
     record                  max_kmh and longest_m, by what: the greatest value, before: the least
     drop_compare            when any has it: the first reference that the date's drop is in range of, times to one decimal; at the
                             end. No reference in range: none
     time_split              when any has it: the sums of the results' ski_s and lift_s and of the queues, in minutes; at the end
     favorite                counted over the date, the greatest count of the runs that were a favourite, at its first descent;
                             none under favorite_share of the date's descents
     queue_pattern           only when all the date's queues are in one recording
     tomorrow                the last that was said, only if it is still true of the date, at the end. A run that it names was
                             skied in no recording of the date (so in no later one), and for new_run its lift is still the one
                             ridden most; early_lift as queue_pattern. When it is not true, none: not an earlier one
     trip                    the last that has it, at the end
     not told                record of drop_m, descents and ski_dist_m, vs_day, flow: one recording against others, maybe of the
                             same date. Never made again: that needs the history
   The seed of each is moments.seed(key, its time here). Then moments.choose, the engine's own choice, and moments.theme over what
   is told and the day-sum records that are not told, with the number of the date's descents.
   With nothing to tell the story has no items and still has its theme; it is shown as the page of one recording with none is.

Every recording and every saved moment here is synthetic, and written by hand: a case says one thing.
"""
import json
import os
import sys

import dayscreen as ds
import moments
from days import at
from dayscreen import MIN, down, hole, lift, own, queue

OUT = os.path.join(os.path.dirname(ds.OUT), 'day-media.json')
FILM_MS, SLOW_MS = 60000, 6000
PLAIN, DESCENT, TOP = 1, 4, 12
DAY_RECORDS = ('drop_m', 'descents', 'ski_dist_m')
DROPPED = ('vs_day', 'flow')


def ready(rs, nums):
    return all(r['state'] in ('ok', 'failed') for r in rs) and nums is not None and not nums['hole_only']


# --- the film -------------------------------------------------------------------------------------------------------

class Film:
    def __init__(self, parts, results, max_at):
        self.t0, t1 = parts[0]['from'], parts[-1]['to']
        n = (t1 - self.t0) // 1000 + 1
        w = [PLAIN] * n

        def secs(a, b):
            return range(max(0, (a - self.t0) // 1000), min(n, (b - self.t0) // 1000))
        for i in (i for p in parts if p['kind'] == 'block' for i in p['ids']):
            dark = {k for g in results[i]['gaps'] for k in secs(g['t0'], g['t1'])}
            for s in results[i]['segments']:
                if s['type'] == 'descent' and not s.get('gap'):
                    for k in secs(s['t0'], s['t1']):
                        if k not in dark:
                            w[k] = DESCENT
        if max_at is not None:
            for k in range(n):
                if abs(self.t0 + k * 1000 - max_at) <= SLOW_MS:
                    w[k] = TOP
        for p in parts:
            if p['kind'] == 'seam':
                for k in secs(p['from'], p['to'] + 999):
                    w[k] = 0
        total, acc, self.ms = sum(w[:-1]), 0, []
        for k in range(n):
            self.ms.append((2 * FILM_MS * acc + total) // (2 * total) if total else 0)
            acc += w[k]

    def at(self, f):
        ms = self.ms
        if f <= 0:
            return self.t0
        if f >= ms[-1]:
            return self.t0 + (len(ms) - 1) * 1000
        lo = max(k for k, v in enumerate(ms) if v <= f)
        return self.t0 + lo * 1000 + (f - ms[lo]) * 1000 // (ms[lo + 1] - ms[lo])

    def of(self, t):
        ms = self.ms
        if len(ms) < 2:
            return 0
        s = min(max(t - self.t0, 0), (len(ms) - 1) * 1000)
        i = min(s // 1000, len(ms) - 2)
        return ms[i] + (ms[i + 1] - ms[i]) * (s - i * 1000) // 1000


def film(rs, results, nums):
    """A few points of the film, enough to hold it: every 7.5 s, and both sides of each seam."""
    parts = ds.chart(rs)
    x = Film(parts, results, nums['max_at'])
    if not x.ms[-1]:
        return None
    seams = [p for p in parts if p['kind'] == 'seam']
    fs = {k * FILM_MS // 8 for k in range(9)} | {x.of(p['from']) + d for p in seams for d in (-1, 0, 1)}
    ts = {x.t0, parts[-1]['to']} | {t for p in seams for t in (p['from'], (p['from'] + p['to']) // 2, p['to'])}
    ts |= {s[k] for r in results.values() for s in r['segments'] if s['type'] == 'descent' for k in ('t0', 't1')}
    if nums['max_at'] is not None:
        ts |= {nums['max_at'] + d for d in (-SLOW_MS, 0, SLOW_MS)}
    return {'length_ms': x.ms[-1], 'at': [[f, x.at(f)] for f in sorted(fs)], 'of': [[t, x.of(t)] for t in sorted(ts)]}


# --- the story ------------------------------------------------------------------------------------------------------

def story(rs, results, saved, nums, M):
    ok = [r for r in rs if r['state'] == 'ok']
    if any(saved.get(r['id']) is None for r in ok):
        return None
    had = [(k, m) for k, r in enumerate(ok) for m in saved[r['id']]['items']]  # (the recording's place, the item)
    segs = [results[r['id']]['segments'] for r in ok]
    downs = [s for x in segs for s in x if s['type'] == 'descent']
    queues = [[s for s in x if s['type'] == 'stop' and s['kind'] == 'queue'] for x in segs]
    queue_s = [round((s['t1'] - s['t0']) / 1000.0) for x in queues for s in x]
    one_queued = sum(1 for x in queues if x) <= 1
    end = max(ds.span(r)[1] for r in rs)
    out = []

    def of(key):
        return [m for _, m in had if m['key'] == key]

    def add(m, t=None, **change):
        t = m['t'] if t is None else t
        out.append({'key': m['key'], 't': t, 'seed': moments.seed(m['key'], t), 'p': dict(m['p'], **change)})

    def groups(key, by):
        g = {}
        for m in of(key):
            g.setdefault(m['p'][by], []).append(m)
        return g.items()

    def best(ms, k):  # max() and min() keep the first of equal ones
        return max(ms, key=lambda m: m['p'][k])

    def first(ms):
        return min(ms, key=lambda m: m['t'])

    for k in ('fall', 'offpiste'):
        for m in of(k):
            add(m)
    for _, ms in groups('all_color', 'color'):
        add(ms[0])

    for k, m in had:
        if m['key'] == 'fastest' and ok[k]['id'] == nums['max_id']:
            if 'nth' in m['p']:
                nth, n = m['p']['nth'] + sum(s['type'] == 'descent' for x in segs[:k] for s in x), len(downs)
                add(m, nth=nth, of=n, when='early' if 2 * nth <= n else 'late')
            else:
                add(m)
            break
    if of('longest_descent'):
        add(best(of('longest_descent'), 'dist_m'))
    if of('queue'):
        add(best(of('queue'), 's'), total_s=sum(queue_s), count=len(queue_s))
    if of('steepest'):
        m = best(of('steepest'), 'deg')
        add(m, ever=any(x['p']['ever'] for x in of('steepest') if x['p']['deg'] == m['p']['deg']))

    for _, ms in groups('first_color', 'color'):
        add(first(ms), first_ever=any(m['p']['first_ever'] for m in ms), n=sum(m['p']['n'] for m in ms), day_n=min(m['p']['day_n'] for m in ms))
    if of('new_runs'):
        ms = of('new_runs')
        add(first(ms), runs=list(dict.fromkeys(r for m in ms for r in m['p']['runs'])), done=max(m['p']['done'] for m in ms))
    for what, ms in groups('record', 'what'):
        if what not in DAY_RECORDS:
            add(best(ms, 'value'), before=min(m['p']['before'] for m in ms))

    if of('drop_compare'):
        drop, (lo, hi) = nums['drop_m'], M['drop_times']
        ref = next((r for r in M['drop_refs'] if lo <= drop / r['m'] <= hi), None)
        if ref:
            add(of('drop_compare')[0], end, ref=ref['id'], times=round(drop / ref['m'] * 10) / 10.0, drop_m=drop)
    if of('time_split'):
        ski, up = (sum(results[r['id']]['stats'].get(k, 0) for r in ok) for k in ('ski_s', 'lift_s'))
        add(of('time_split')[0], end, ski=round(ski / 60.0), lift_min=round(up / 60.0), queue=round(sum(queue_s) / 60.0))
    if of('favorite'):
        mine = [(m, [s['t0'] for s in downs if moments._main_runs(s, 1)[:1] == [m['p']['run']]]) for m in of('favorite')]
        m, ts = max(mine, key=lambda x: len(x[1]))
        if ts and len(ts) >= M['insights']['favorite_share'] * len(downs):
            add(m, min(ts), n=len(ts), of=len(downs))

    if of('queue_pattern') and one_queued:
        add(of('queue_pattern')[0])
    if of('tomorrow'):
        m = of('tomorrow')[-1]
        p = m['p']
        done = {r for s in downs for lg in s['legs'] for r in lg['runs']}
        rides = {}
        for s in (s for x in segs for s in x if s['type'] == 'lift' and s['name']):
            rides[s['name']] = rides.get(s['name'], 0) + 1
        if p['kind'] == 'new_run':
            true = p['run'] not in done and p['lift'] in rides and rides[p['lift']] == max(rides.values())
        elif p['kind'] == 'finish_color':
            true = not done & set(p['runs'])
        else:
            true = one_queued
        if true:
            add(m, end)
    if of('trip'):
        add(of('trip')[-1], end)

    items, told, share = moments.choose(out, M)
    quiet = [m for m in of('record') if m['p']['what'] in DAY_RECORDS]
    return {'items': items, 'story': told, 'share': share, 'theme': moments.theme(items + quiet, len(downs), M)}


def media(recs, results, saved, M):
    rs = ds.in_day(recs)
    nums = ds.numbers([r for r in rs if r['state'] == 'ok'], results)
    if not ready(rs, nums):
        return {'ready': False, 'film': None, 'story': None}
    return {'ready': True, 'film': film(rs, results, nums), 'story': story(rs, results, saved, nums, M)}


# --- the fixture ----------------------------------------------------------------------------------------------------

D = ds.D
A, B, C = D + '1T09:00', D + '1T11:00', D + '1T14:00'  # the beginnings; each recording is an hour unless a case says else
AE, BE, CE = D + '1T10:00', D + '1T12:00', D + '1T15:00'
RIDE = [(lift, 0, 7), (down, 9, 16)]
TWO = RIDE + [(lift, 20, 27), (down, 29, 36)]
THREE = TWO + [(lift, 40, 47), (down, 49, 56)]


def item(key, t, **p):
    t = at(t)
    return {'key': key, 't': t, 'seed': moments.seed(key, t), 'p': p}


def say(*items):
    """The content of a `.moments.json`: only the items are read, and the rest is empty here on purpose."""
    return {'moments': 2, 'items': list(items), 'story': [], 'share': None, 'theme': None}


def stats(pair, **kw):
    pair[1]['stats'].update(kw)
    return pair


def fast(t, kmh, nth, n, **p):
    return item('fastest', t, kmh=kmh, at={'lat': 42.48, 'lon': 44.49}, nth=nth, of=n, **p)


def long_one(t, dist, run):
    return item('longest_descent', t, t1=at(t) + 7 * MIN, dist_m=dist, drop_m=300.0, moving_s=400, runs=[run], stops=0)


def rq(t, s, name, n=1):
    return item('queue', t, s=s, lift=name, total_s=s, count=n)


def steep(t, deg, run, ever=False):
    return item('steepest', t, run=run, deg=deg, ever=ever)


def red(t, run, ever, n, day_n, color='red'):
    return item('first_color', t, color=color, run=run, first_ever=ever, day_n=day_n, n=n)


def new(t, runs, done):
    return item('new_runs', t, runs=runs, done=done, total=24)


def rcd(t, what, value, before):
    return item('record', t, what=what, value=value, before=before)


def fav(t, run, n, of):
    return item('favorite', t, run=run, n=n, of=of)


def trip(t, days, drop):
    return item('trip', t, days=days, drop=drop, done=6, first={'drop_m': 1210.4, 'descents': 4, 'ski_dist_m': 8120.0}, run='Tatra 1', n=5)


PATTERN = dict(lift='Goodaura', split='11:00', early=3, late=12)


def cases():
    a, b, c = own('a', A, AE, TWO), own('b', B, BE, TWO), own('c', C, CE, RIDE)
    one, pair = own('a', A, AE, RIDE), own('b', B, BE, RIDE)
    none = say()
    runs = lambda *rs: [(f, x, y, 48.0, 300.0, 1500.0, r) for (f, x, y), r in zip([s for s in THREE if s[0] is down], rs)]
    waits = [(queue, 0, 4), (lift, 4, 11), (down, 13, 20), (queue, 22, 27), (lift, 27, 34), (down, 36, 43)]
    seven = [x for k in range(7) for x in ((lift, k * 8, k * 8 + 4), (down, k * 8 + 4, k * 8 + 8, 40.0))]
    out = []

    def add(name, xs, saved=None, delete=()):
        out.append((name, xs, {r['id']: saved[k] if saved and k < len(saved) else none for k, (r, s) in enumerate(xs) if s}, list(delete)))

    # the film
    add('film: two recordings and a break of 35 minutes', [own('a', A, D + '1T10:04', TWO), own('b', D + '1T10:39', D + '1T11:30', TWO)])
    add('film: six recordings, two pairs overlap: a minute as of one', [
        own('a', D + '1T08:00', D + '1T08:40', RIDE), own('b', D + '1T08:30', D + '1T09:10', RIDE), own('c', D + '1T09:30', D + '1T10:10', RIDE),
        own('d', D + '1T10:00', D + '1T10:50', RIDE), own('e', D + '1T10:50:30', D + '1T11:20', RIDE), own('f', D + '1T12:00', D + '1T12:40', RIDE)])
    add('film: 59 seconds between them take time', [own('a', A, D + '1T09:30', RIDE), own('b', D + '1T09:30:59', D + '1T10:00:59', RIDE)])
    add('film: a minute between them takes none', [own('a', A, D + '1T09:30', RIDE), own('b', D + '1T09:31', D + '1T10:01', RIDE)])
    slow = own('a', A, D + '1T09:16', [(lift, 0, 7), (down, 9, 16, 70.0)])
    for x in (slow[1]['stats'], slow[1]['segments'][1]):
        x['max_at'] = dict(x['max_at'], t=at(D + '1T09:15:57'))
    add('film: the top speed three seconds before a seam: the slow part stops there', [slow, own('b', D + '1T09:20', D + '1T09:40', [(down, 0, 6)])])
    add('film: a time that is not a whole second', [own('a', D + '1T09:00:00.400', D + '1T09:20:00.900', RIDE), own('b', D + '1T09:25:00.250', D + '1T09:45:00.750', RIDE)])
    add('film: no signal inside a descent, and a descent in a hole: neither is slowed for', [
        own('a', A, D + '1T09:30', RIDE, [(11, 13)]), own('b', B, D + '1T11:40', RIDE + [(hole, 25, 31)], [(24, 32)])])

    # ready
    add('one waits for its analysis: nothing is offered', [a, own('b', B, BE, state='pending')])
    add('one is being recorded: nothing is offered', [a, own('b', B, BE, state='running')])
    add('one failed: it holds nothing', [a, own('b', B, BE, state='failed')], [say(long_one(D + '1T09:09', 1500.0, 'Tatra 1'))])
    add('both failed: nothing to show', [own('a', A, AE, state='failed'), own('b', B, BE, state='failed')])
    add('every descent was in a hole: nothing to show', [own('a', A, AE, [(hole, 10, 16)], [(9, 17)]), own('b', B, BE, [(hole, 10, 14)], [(9, 15)])])
    add('one was cut and has no saved moments: the film, and no story', [a, own('b', B, BE, TWO, cut=True)], [none, None])

    # the best of the day, once; and each with its tie
    f1 = fast(D + '1T09:12:30', 48.0, 1, 2, when='early')
    add('fastest: the greater is in the second, counted over the date', [a, own('b', B, BE, [(lift, 0, 7), (down, 9, 16, 55.0)])],
        [say(f1), say(fast(D + '1T11:12:30', 55.0, 1, 1))])
    add('fastest: equal, the earlier recording', [a, b], [say(f1), say(fast(D + '1T11:12:30', 48.0, 1, 2, when='early'))])
    add('fastest: the date\'s top speed has no saved moment: none, not a lower one', [a, own('b', B, BE, [(down, 9, 16, 55.0)])], [say(f1), none])
    add('longest, steepest and queue: the greatest of each, and the queues of the date', [own('a', A, AE, waits), own('b', B, BE, waits)], [
        say(long_one(D + '1T09:13', 1500.0, 'Tatra 1'), steep(D + '1T09:14', 24, 'Tatra 1', True), rq(D + '1T09:22', 300, 'Goodaura')),
        say(long_one(D + '1T11:36', 2100.0, 'Soliko 1'), steep(D + '1T11:37', 27, 'Kudebi 1'), rq(D + '1T11:00', 240, 'Pirveli'))])
    add('longest: equal, the earlier recording', [a, b], [say(long_one(D + '1T09:29', 1500.0, 'Tatra 1')), say(long_one(D + '1T11:09', 1500.0, 'Soliko 1'))])
    add('steepest: equal, the earlier recording, and "ever" of either', [a, b], [say(steep(D + '1T09:30', 27, 'Tatra 1')), say(steep(D + '1T11:10', 27, 'Kudebi 1', True))])
    add('queue: equal, the earlier recording', [own('a', A, AE, waits), own('b', B, BE, waits)], [say(rq(D + '1T09:22', 300, 'Goodaura')), say(rq(D + '1T11:22', 300, 'Pirveli'))])

    # the first of the day
    add('the first red in both: the earliest, and a black of the second', [a, b], [
        say(red(D + '1T09:29', 'Kudebi 1', False, 1, 4)), say(red(D + '1T11:09', 'Soliko 1', True, 2, 3), red(D + '1T11:29', 'Firni 2', True, 1, 3, 'black'))])
    over = own('b', D + '1T09:20', D + '1T10:20', TWO)
    add('the first red at one time in two that overlap: the earlier recording', [a, over], [say(red(D + '1T09:29', 'Kudebi 1', False, 1, 3)), say(red(D + '1T09:29', 'Soliko 1', False, 1, 3))])
    add('the first red: the later recording says the earlier time', [a, over], [say(red(D + '1T09:35', 'Kudebi 1', False, 1, 3)), say(red(D + '1T09:29', 'Soliko 1', False, 1, 3))])
    add('new runs in both: each once', [a, b], [say(new(D + '1T09:09', ['Tatra 1', 'Tatra 2'], 7)), say(new(D + '1T11:09', ['Tatra 2', 'Soliko 1'], 8))])
    add('new runs at one time in two that overlap: the earlier recording\'s run is the first', [a, over], [say(new(D + '1T09:29', ['Tatra 1'], 7)), say(new(D + '1T09:29', ['Soliko 1'], 7))])
    add('all of a colour, said twice: once', [a, b], [say(item('all_color', D + '1T09:29', color='blue', n=9)), say(item('all_color', D + '1T11:09', color='blue', n=9), item('all_color', D + '1T11:29', color='red', n=8))])

    # records
    add('a speed record in both: the greatest, against what was before the date', [a, b], [say(rcd(D + '1T09:12:30', 'max_kmh', 65.0, 60.0)), say(rcd(D + '1T11:12:30', 'max_kmh', 70.0, 65.0), rcd(D + '1T11:09', 'longest_m', 2100.0, 1900.0))])
    add('a record: equal, the earlier recording', [a, b], [say(rcd(D + '1T09:12:30', 'max_kmh', 65.0, 60.0)), say(rcd(D + '1T11:12:30', 'max_kmh', 65.0, 60.0))])
    add('day records, against another day and the two halves: not told, and the theme knows', [a, b], [
        none, say(rcd(BE, 'drop_m', 600.0, 550.0), item('vs_day', BE, vs='prev', what='drop_m', value=600.0, before=400.0, times=1.5), item('flow', D + '1T11:29', am=4, am_n=3, pm=1, pm_n=3))])

    # the sums of the date
    def tall(id, x, y, drop):
        return own(id, x, y, [(lift, 0, 7), (down, 9, 16, 48.0, drop)])

    def dc(t, ref, times, drop):
        return item('drop_compare', t, ref=ref, times=times, drop_m=drop)
    add('the drop: the date\'s own number and reference', [tall('a', A, AE, 2000.0), tall('b', B, BE, 2300.0)], [say(dc(AE, 'azrieli', 10.7, 2000.0)), say(dc(BE, 'azrieli', 12.3, 2300.0))])
    add('the drop: no reference in range of the date', [tall('a', A, AE, 5000.0), tall('b', B, BE, 4000.0)], [say(dc(AE, 'eiffel', 15.2, 5000.0)), none])
    split = item('time_split', AE, ski=20, lift_min=22, queue=9)
    add('where the day went: the sums, a half minute to the even one', [stats(own('a', A, AE, waits), ski_s=1230, lift_s=1500), stats(own('b', B, BE, waits), ski_s=720, lift_s=1110)], [say(split), none])
    x, y = own('a', A, AE, [RIDE[0]] + runs('Tatra 1', 'Tatra 1', 'Tatra 1')), own('b', B, BE, seven)
    for s in y[1]['segments']:
        if s['type'] == 'descent':
            s['legs'][0]['runs'] = ['Soliko 1' if s['t0'] < at(D + '1T11:30') else 'Kudebi 1']
    add('a favourite of the first that is not one of the date', [x, y], [say(fav(D + '1T09:09', 'Tatra 1', 3, 3)), none])
    add('a favourite of the date: counted over it, from its first descent', [x, own('b', B, BE, [RIDE[0]] + runs('Soliko 1', 'Tatra 1', 'Soliko 1'))], [none, say(fav(D + '1T11:09', 'Tatra 1', 3, 3))])
    add('two favourites: equal, the earlier recording', [x, own('b', B, BE, runs('Soliko 1', 'Soliko 1', 'Soliko 1'))], [say(fav(D + '1T09:09', 'Tatra 1', 3, 3)), say(fav(D + '1T11:09', 'Soliko 1', 3, 3))])

    # when the queues are short, tomorrow, the trip
    early = item('tomorrow', BE, kind='early_lift', lift='Goodaura', split='11:00')
    add('short queues: all the queues are in one recording', [a, own('b', B, BE, waits)], [none, say(item('queue_pattern', BE, **PATTERN), early)])
    add('short queues: there are queues in both', [own('a', A, AE, waits), own('b', B, BE, waits)], [none, say(item('queue_pattern', BE, **PATTERN), early)])

    def run_tomorrow(t, run, name='Goodaura'):
        return item('tomorrow', t, kind='new_run', run=run, color='blue', lift=name)
    add('tomorrow: a run that no recording of the date skied', [a, b], [none, say(run_tomorrow(BE, 'Tatra 2'))])
    add('tomorrow: said by the first, skied in the later one', [a, own('b', B, BE, [(lift, 0, 7), (down, 9, 16, 48.0, 300.0, 1500.0, 'Tatra 2')])], [say(run_tomorrow(AE, 'Tatra 2')), none])
    add('tomorrow: the last said is not true, and the earlier one is not told in its place', [a, b], [say(run_tomorrow(AE, 'Tatra 2')), say(run_tomorrow(BE, 'Tatra 1'))])
    add('tomorrow: its lift is not the one ridden most over the date', [a, own('b', B, BE, [(lift, 0, 7, 'Soliko'), (down, 9, 16)])], [none, say(run_tomorrow(BE, 'Soliko 1', 'Soliko'))])
    add('tomorrow: what is left of a colour, one of it skied in the other', [a, b], [none, say(item('tomorrow', BE, kind='finish_color', color='blue', n=2, runs=['Tatra 1', 'Tatra 2']))])
    add('tomorrow: what is left of a colour', [a, b], [none, say(item('tomorrow', BE, kind='finish_color', color='blue', n=2, runs=['Tatra 2', 'Zuma']))])
    add('the end of the trip in two, with a third after them; then deleted', [a, b, c], [say(trip(AE, 3, 5100)), say(trip(BE, 3, 5700)), none], ['b'])

    # what is about its own moment, and the choice
    fall = item('fall', D + '1T09:31', at={'lat': 42.48, 'lon': 44.49}, kind='run', run='Tatra 1')
    add('a fall and off the runs: all of them, and a fall is never the shared one', [a, b], [
        say(fall, item('offpiste', D + '1T09:13', t1=at(D + '1T09:14'), drop_m=60.0, dist_m=210.0)), say(item('offpiste', D + '1T11:13', t1=at(D + '1T11:14'), drop_m=40.0, dist_m=150.0), long_one(D + '1T11:09', 1500.0, 'Tatra 1'))])
    add('nothing to tell: no items, no shared moment, the theme by the descents', [a, own('b', B, BE, TWO)])
    return out


def params():
    with open(os.path.join(os.path.dirname(OUT), 'dayrec-params.json'), encoding='utf-8') as f:
        return json.load(f)['moments']


def case(name, xs, saved, delete, M):
    recs, results = [r for r, _ in xs], {r['id']: s for r, s in xs if s}
    after, left = [], recs
    for i in delete:
        left = [r for r in left if r['id'] != i]
        after.append(media(left, results, saved, M))
    return {'name': name, 'recordings': recs, 'results': results, 'saved': saved, 'want': media(recs, results, saved, M), 'delete': delete, 'after': after}


def fixture():
    M = params()
    return {
        'schema': 1,
        'about': 'The film, the story and the share picture of a date with several recordings. Written by tools/dayrec/daymedia.py --write; '
                 'the rules are in its head. All synthetic; `saved` (the content of each .moments.json, null: it has none) is written by '
                 'hand. want: what is offered; after: the same after each delete. A pure function of recordings, results, saved and the '
                 '`moments` section of dayrec-params.json. ready: every recording of the day is analysed or failed; a failed one holds '
                 'nothing. Every film number is a whole number of ms and must be equal; tol is only for the story\'s metres and times. '
                 'The film\'s place at each second is 60000 * (weight before it) / (all the weight), rounded half up. When two are equal, '
                 'the earlier recording (start, then id). tomorrow is kept only if its run is skied in no later recording of the date '
                 '(checked over the whole date) and its lift is still the one ridden most.',
        'tol': 1e-6,
        'cases': [case(*c, M) for c in cases()],
    }


def text():
    return ds.dump(fixture()) + '\n'


if __name__ == '__main__':
    if sys.argv[1:] != ['--write']:
        sys.exit(__doc__)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text())
    print(OUT, os.path.getsize(OUT), 'bytes')
