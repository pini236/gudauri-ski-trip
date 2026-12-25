#!/usr/bin/env python3
"""The reference rules of "my days" by date (design/handoff/2026-12-24-days-by-date/README.md, part A1; architect follow-up 11).

    python3 tools/dayrec/days.py --write    rewrites tools/fixtures/days-by-date.json

What a phone knows of one recording (the input):
  id, start (epoch ms, the header's), first and end (its first and last reading, or null when there is none), tz (the
  header's, or null),
  state: ok (analysed) | pending (not analysed yet, or waiting to be analysed again) | failed | running (being recorded now),
  inside: at least one of its READINGS is inside the resort's area (the same test as the end screen's "In Gudauri"),
  descents (with the ones that had no signal), drop_m, dist_m, max_kmh: of its result; 0 and null when it is not `ok`,
  cut_at: the time of its last reading when it has no closing line, else null,  record: it holds the top speed record.

1. The date of a recording is the date it BEGAN in its own header's time zone (summary.day_of, the server's rule), never the
   phone's. It keeps it across midnight.
2. dates(): one card per date, the newest first; its recordings by start (then id). A1 hides nothing: every recording is in
   its date, whatever its state, its descents or its place.
3. The numbers of a date are the sums over its `ok` recordings, and the highest top speed. from/to: the hour of the first
   recording's first reading (as the card says today; of its start when there is none) and of the last end; to_date: the date of that end when it is another date, else null.
   show: numbers (there are descents), none (all analysed, no descents), hours (nothing to say yet: something of the date is
   not analysed and there are no descents in the rest). A recording that is not analysed is never "no descents".
4. tags: one recording: the record wins over the cut (my-days.json `tag`). Several: both can show. The cut is the first
   recording's that was cut. A recording being made now is not cut.
5. counts() and trip(): THE trip count, for the list, the menu and "Me": the distinct dates with an `ok` recording inside
   Gudauri that has a descent. The trip card's sums and its one bar per date are of those recordings only, so the four numbers
   speak of the same days. The end-of-trip summary says the same count, of the trip's ski days, when it is made (tripdays.py);
   a saved summary keeps its number (`summary` below: recordings added and deleted, one after the other).
   mode (day | run, a recording of one descent) is given but changes nothing: any mode counts.

Part A2, the hide rule (its cases are in `hide`; every case of A1 has `shown` and `other` too, the ids only):
6. hidden(): ONLY a recording that is `ok` and either has no descent or was not in Gudauri. A descent with no signal is a
   descent. Not analysed, waiting to be analysed again, failed and being recorded now are never hidden: they stay in their date
   and are not counted. A closed recording whose whole log was read and holds no location at all is `ok` with first null: it
   says "no location"; a log that could not be read whole is `failed`.
7. The list is dates() of the recordings that are not hidden (a date's sums, hours, tags and "2 recordings" are of those only),
   and one entry with the number of the hidden ones, none when there are none. trip() is the same before and after hiding.
8. other(): the hidden ones, flat, the newest start first (then id, the same way): the date it began, where (in | out | none: no
   location received, whatever else), the descents, from/to/to_date as on a card, minutes: whole ones from its first reading to
   its last, never 0. With no reading: from its start to its closing line (stop_at, given only where it matters).

9. records() (Pini, 24.12.2026: "biggest day" by date): the metres down, the descents and the km "in a day" are of a date: the
   sums of its card in the list (7). It is the biggest one, the first when equal. best: the history's record of one recording,
   which stays after a delete: when it is bigger than every date (its day was deleted) it stays the record, with no date here.
   fresh ("New"): the date is the newest in the list, and the only one or bigger than every other.
   Speed, the longest descent and the steepest are of a descent and are not summed.
10. Records are only from Gudauri (Pini, 25.12.2026), all six of them. The history was kept without this rule and is never
   written again; it is read so (here()): the larger of the history's record and the greatest of the recordings from Gudauri. The
   history's is left out when an analysed recording outside Gudauri on the phone has exactly that value (own(), as stored, no
   rounding) and none from Gudauri has it: then it was set there. The history keeps no date of a record, so only the value is
   compared. A record that no recording on the phone has stays (9): of a deleted day, or, the accepted limit, of a deleted
   recording outside Gudauri.
   `of_descent` in the fixture: the three of one descent, by recording: the earliest with that value, id null when it was deleted.

Every recording here is synthetic.
"""
import datetime
import json
import os
import sys
from zoneinfo import ZoneInfo

from summary import day_of

FIX = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'fixtures')
OUT = os.path.join(FIX, 'days-by-date.json')
TZ = 'Asia/Tbilisi'


def hm(ms, tz):
    return datetime.datetime.fromtimestamp(ms / 1000.0, ZoneInfo(tz or TZ)).strftime('%H:%M')


def r1(v):
    return round(v + 0.0, 1)


def counts(r):
    """Whether a recording makes its date a day of the trip."""
    return r['state'] == 'ok' and r['inside'] and r['descents'] > 0


def by_date(recs):
    out = {}
    for r in sorted(recs, key=lambda r: (r['start'], r['id'])):
        out.setdefault(day_of(r['start'], r['tz']), []).append(r)
    return out


def tags(rs):
    record = any(r['record'] for r in rs)
    cut = next((r['cut_at'] for r in rs if r['cut_at'] is not None and r['state'] != 'running'), None)
    if len(rs) == 1 and record:
        cut = None
    return {'record': record, 'cut_at': cut}


def card(date, rs):
    ok = [r for r in rs if r['state'] == 'ok']
    n = sum(r['descents'] for r in ok)
    last = max((r for r in rs if r['end'] is not None), key=lambda r: r['end'], default=None)
    to_date = day_of(last['end'], last['tz']) if last else date
    return {
        'date': date, 'ids': [r['id'] for r in rs],
        'show': 'numbers' if n else 'none' if len(ok) == len(rs) else 'hours',
        'descents': n, 'drop_m': r1(sum(r['drop_m'] for r in ok)), 'dist_m': r1(sum(r['dist_m'] for r in ok)),
        'max_kmh': max((r['max_kmh'] for r in ok if r['max_kmh'] is not None), default=None),
        'from': hm(rs[0]['start'] if rs[0]['first'] is None else rs[0]['first'], rs[0]['tz']), 'to': hm(last['end'], last['tz']) if last else None,
        'to_date': to_date if to_date != date else None,
        **tags(rs),
    }


def dates(recs):
    return [card(d, rs) for d, rs in sorted(by_date(recs).items(), reverse=True)]


def trip(recs, ski=None):
    """ski: {first, last}, only those dates (the end-of-trip summary)."""
    days = by_date([r for r in recs if counts(r) and (ski is None or ski['first'] <= day_of(r['start'], r['tz']) <= ski['last'])])
    mine = [r for rs in days.values() for r in rs]
    return {'days': len(days), 'dates': sorted(days), 'descents': sum(r['descents'] for r in mine),
            'drop_m': r1(sum(r['drop_m'] for r in mine)), 'dist_m': r1(sum(r['dist_m'] for r in mine)),
            'bars': [r1(sum(r['drop_m'] for r in days[d])) for d in sorted(days)]}


def hidden(r):
    return r['state'] == 'ok' and not (r['inside'] and r['descents'] > 0)


def shown(recs):
    return dates([r for r in recs if not hidden(r)])


def other(recs):
    out = []
    for r in sorted((r for r in recs if hidden(r)), key=lambda r: (r['start'], r['id']), reverse=True):
        a = r['start'] if r['first'] is None else r['first']
        b = r['end'] if r['end'] is not None else r.get('stop_at')
        date = day_of(r['start'], r['tz'])
        to_date = day_of(b, r['tz']) if b is not None else date
        out.append({'id': r['id'], 'date': date, 'where': 'none' if r['first'] is None else 'in' if r['inside'] else 'out', 'descents': r['descents'],
                    'from': hm(a, r['tz']), 'to': hm(b, r['tz']) if b is not None else None, 'to_date': to_date if to_date != date else None,
                    'minutes': max(1, (b - a) // 60000) if b is not None else None})
    return out


PER_DAY = {'drop_m': 'drop_m', 'descents': 'descents', 'ski_dist_m': 'dist_m'}  # the history's key -> the card's


RUN = ('max_kmh', 'longest_m', 'steep_deg')  # of one descent; the others are of a day


def own(r, what):
    """What a recording could have written in the history under a key; a recording of one descent writes no "in a day"."""
    if r['state'] != 'ok' or (what not in RUN and r['mode'] != 'day'):
        return None
    return r.get(PER_DAY.get(what, what))


def near(a, b):
    return abs(a - b) < 0.05 * max(1.0, abs(b) / 1000.0)


def here(recs, best):
    """The history's records as they are read: without what was set outside Gudauri."""
    out = {}
    for what, old in best.items():
        ours = [v for v in (own(r, what) for r in recs if not hidden(r)) if v is not None and v > 0]
        away = [v for v in (own(r, what) for r in recs if hidden(r) and not r['inside']) if v is not None]
        if old in away and old not in ours:
            old = None
        out[what] = max(ours + ([] if old is None else [old]), default=None)
    return out


def of_descent(recs, best):
    out = {}
    for what, v in here(recs, best).items():
        rs = sorted((r for r in recs if not hidden(r)), key=lambda r: (r['start'], r['id']))
        out[what] = {'value': v, 'id': next((r['id'] for r in rs if v is not None and own(r, what) is not None and near(own(r, what), v)), None)}
    return out


def records(recs, best):
    best = here(recs, best)
    cards = [c for c in reversed(shown(recs)) if c['descents'] > 0]
    out = {}
    for what, k in PER_DAY.items():
        top = max(cards, key=lambda c: c[k], default=None)
        old = best.get(what)
        if top is None or top[k] <= 0 or (old is not None and old > top[k] + 0.05):
            out[what] = {'value': old, 'date': None, 'fresh': False}
        else:
            newest = top is cards[-1] and all(c[k] < top[k] for c in cards[:-1])
            out[what] = {'value': top[k], 'date': top['date'], 'fresh': newest}
    return out


# --- the fixture ----------------------------------------------------------------------------------------------------

def at(text, tz=TZ):
    return int(datetime.datetime.fromisoformat(text).replace(tzinfo=ZoneInfo(tz or TZ)).timestamp() * 1000)


def rec(id, start, end, n=0, drop=0.0, dist=0.0, kmh=None, tz=TZ, state='ok', inside=True, cut=False, record=False, wait_s=0, mode='day'):
    e = at(end, tz) if end else None
    return {'id': id, 'start': at(start, tz), 'first': at(start, tz) + wait_s * 1000 if end else None, 'end': e, 'tz': tz, 'state': state, 'inside': inside, 'descents': n,
            'drop_m': drop, 'dist_m': dist, 'max_kmh': kmh, 'cut_at': e if cut else None, 'record': record, 'mode': mode}


def rec_of(id, start, tz, result, inside=True):
    """A recording from its analysis result, placed at start."""
    st = result.get('stats', {})
    return {'id': id, 'start': start, 'first': start, 'end': start, 'tz': tz, 'state': 'ok', 'inside': inside, 'descents': st.get('descents', 0),
            'drop_m': st.get('drop_m', 0.0), 'dist_m': st.get('ski_dist_m', 0.0), 'max_kmh': st.get('max_kmh'), 'cut_at': None, 'record': False,
            'mode': result.get('mode', 'day')}


D = '2027-01-1'
MORNING = dict(n=4, drop=1210.4, dist=8120.0, kmh=61.2)
NOON = dict(n=5, drop=1490.3, dist=9480.5, kmh=54.0)
CASES = [
    ('nothing recorded', []),
    ('one recording', [rec('a', D + '1T09:30', D + '1T12:58', **MORNING)]),
    ('the first reading came after a minute: its hour is shown', [rec('a', D + '1T09:29', D + '1T12:58', wait_s=75, **MORNING)]),
    ('two recordings with a break: one date', [rec('a', D + '1T09:30', D + '1T11:04', **MORNING), rec('b', D + '1T11:39', D + '1T12:58', **NOON)]),
    ('three recordings, given in another order, beside another date', [
        rec('c', D + '2T15:00', D + '2T16:10', 1, 300.0, 2000.0, 70.5), rec('z', D + '1T09:00', D + '1T10:00', **MORNING),
        rec('a', D + '2T09:00', D + '2T11:00', **MORNING), rec('b', D + '2T12:00', D + '2T14:00', **NOON)]),
    ('across midnight: the date it began', [rec('a', D + '2T16:20', D + '3T00:35', **MORNING)]),
    ('across midnight, and another that began after it', [rec('a', D + '2T23:50', D + '3T00:35', **MORNING), rec('b', D + '3T00:40', D + '3T01:00', 1, 100.0, 900.0, 30.0)]),
    ('one minute before midnight and at midnight', [rec('a', D + '3T23:59', D + '3T23:59', **MORNING), rec('b', D + '4T00:00', D + '4T00:30', **NOON)]),
    ("no time zone in the header: the mountain's", [rec('a', D + '4T00:00', D + '4T09:00', tz=None, **MORNING), rec('b', D + '4T23:59', None, tz=None, state='failed')]),
    ('a header of another zone: its own date', [rec('a', D + '3T23:30', D + '3T23:50', tz='Asia/Jerusalem', **MORNING), rec('b', D + '4T09:00', D + '4T10:00', **NOON)]),
    ('not analysed yet: in its date, not counted', [rec('a', D + '2T09:00', D + '2T10:00', state='pending')]),
    ('the analysis failed: in its date, not counted', [rec('a', D + '2T09:00', D + '2T10:00', state='failed')]),
    ('one analysed and one not: the numbers known', [rec('a', D + '2T09:00', D + '2T10:00', **MORNING), rec('b', D + '2T11:00', D + '2T12:00', state='pending')]),
    ('no descents in one and the other not analysed: not "no descents"', [rec('a', D + '2T09:00', D + '2T09:10'), rec('b', D + '2T11:00', D + '2T12:00', state='failed')]),
    ('no reading at all: only when it began', [rec('a', D + '2T09:00', None, state='failed', inside=False)]),
    ('no descents: in the list, not counted', [rec('a', D + '2T09:00', D + '2T10:00'), rec('b', D + '3T09:00', D + '3T10:00', **MORNING)]),
    ('no descents beside a recording with: one date', [rec('a', D + '2T09:00', D + '2T09:20'), rec('b', D + '2T10:00', D + '2T12:00', **MORNING)]),
    ('outside Gudauri with descents: in the list, not counted', [rec('a', D + '2T09:00', D + '2T10:00', 6, 1800.0, 12000.0, 66.0, inside=False), rec('b', D + '3T09:00', D + '3T10:00', **MORNING)]),
    ('outside and inside on one date: the date counts, the trip sums only what was here', [rec('a', D + '2T09:00', D + '2T10:00', 6, 1800.0, 12000.0, 66.0, inside=False), rec('b', D + '2T13:00', D + '2T15:00', **MORNING)]),
    ('descents only with no signal: a day like any other', [rec('a', D + '2T09:00', D + '2T10:00', 1, 410.0, 0.0, None)]),
    ('being recorded now: today, not counted, not cut', [rec('a', D + '2T09:00', D + '2T10:00', state='running', cut=True)]),
    ('recording now after a finished one', [rec('a', D + '2T09:00', D + '2T10:00', **MORNING), rec('b', D + '2T11:00', D + '2T11:05', state='running', cut=True)]),
    ('one recording, a record and cut: the record wins', [rec('a', D + '2T09:00', D + '2T10:00', cut=True, record=True, **MORNING)]),
    ('several, a record and cuts: both, the first cut', [rec('a', D + '2T09:00', D + '2T10:00', cut=True, **MORNING), rec('b', D + '2T11:00', D + '2T12:00', cut=True, record=True, **NOON)]),
    ('the clock went back: they overlap, the last end is the later one', [rec('a', D + '2T09:00', D + '2T12:30', **MORNING), rec('b', D + '2T12:00', D + '2T12:20', **NOON)]),
    ('the same start: by id', [rec('b', D + '2T09:00', D + '2T10:00', **NOON), rec('a', D + '2T09:00', D + '2T10:00', **MORNING)]),
    ('six recordings in a date', [rec('r%d' % i, D + '4T%02d:00' % (9 + i), D + '4T%02d:40' % (9 + i), 2, 500.5, 3000.0, 50.0 + i) for i in range(6)]),
]


def none(id, start, stop):
    """A closed recording that never received a location: its log was read whole."""
    return dict(rec(id, start, None, inside=False), stop_at=at(stop))


FAR = dict(inside=False)
SIX = dict(n=6, drop=1840.0, dist=12000.0, kmh=66.0)
HOLE = dict(n=1, drop=410.0, dist=0.0, kmh=None)
HIDE = [
    ('in Gudauri with no descents: other', [rec('a', D + '2T08:41', D + '2T08:53')]),
    ('outside Gudauri with no descents: other', [rec('a', D + '0T21:10', D + '0T21:34', **FAR)]),
    ('outside Gudauri with descents: other, with their number', [rec('a', '2026-12-20T10:15', '2026-12-20T13:20', **SIX, **FAR)]),
    ('no location received: other, from its start to its closing line', [none('a', '2026-12-23T16:02', '2026-12-23T16:09')]),
    ('only a descent with no signal: a ski day, shown and counted', [rec('a', D + '2T09:00', D + '2T10:00', **HOLE)]),
    ('only a descent with no signal, outside Gudauri: other', [rec('a', D + '2T09:00', D + '2T10:00', **HOLE, **FAR)]),
    ('not analysed yet: shown, never "no descents"', [rec('a', D + '2T09:00', D + '2T10:00', state='pending')]),
    ('waiting to be analysed again, beside one with no descents', [rec('a', D + '2T09:00', D + '2T10:00', state='pending'), rec('b', D + '2T11:00', D + '2T11:12')]),
    ('the analysis failed: shown', [rec('a', D + '2T09:00', D + '2T10:00', state='failed')]),
    ('the analysis failed, and no reading in Gudauri: shown all the same', [rec('a', D + '2T09:00', D + '2T10:00', state='failed', **FAR)]),
    ('the log could not be read: shown', [rec('a', D + '2T09:00', None, state='failed', **FAR)]),
    ('being recorded now, no descents yet: today, not hidden', [rec('a', D + '2T09:00', D + '2T09:05', state='running')]),
    ('being recorded now, no location yet, on a date whose other recording is hidden', [rec('a', D + '2T08:41', D + '2T08:53'), rec('b', D + '2T09:00', None, state='running', **FAR)]),
    ('a date with a ski recording and one with no descents: the date is of the first only', [rec('a', D + '2T08:41', D + '2T08:53', cut=True), rec('b', D + '2T10:00', D + '2T12:00', **MORNING)]),
    ('a date with two ski recordings and two others: "2 recordings"', [
        rec('a', D + '2T07:50', D + '2T08:20', **FAR), rec('b', D + '2T09:30', D + '2T11:04', **MORNING), rec('c', D + '2T11:39', D + '2T12:58', **NOON), rec('d', D + '2T21:00', D + '3T00:10')]),
    ('a date whose recordings are all hidden leaves the list, the others stay', [
        rec('a', D + '1T09:00', D + '1T10:00', **MORNING), rec('b', D + '2T08:41', D + '2T08:53'), rec('c', D + '2T15:00', D + '2T16:00', **SIX, **FAR), rec('d', D + '3T09:00', D + '3T10:00', **NOON)]),
    ('no ski days, only others: an empty list and the entry', [rec('a', D + '2T08:41', D + '2T08:53'), rec('b', D + '0T21:10', D + '0T21:34', **FAR)]),
    ('the list of the board: four, the newest first, given in another order', [
        rec('d', '2026-12-20T10:15', '2026-12-20T13:20', **SIX, **FAR), rec('a', D + '2T08:41', D + '2T08:53'), none('c', '2026-12-23T16:02', '2026-12-23T16:09'), rec('b', D + '0T21:10', D + '0T21:34', **FAR)]),
    ('another after midnight, and lengths of under a minute, an hour and more', [
        rec('a', D + '2T23:52', D + '3T00:52'), rec('b', D + '3T09:00', D + '3T09:00:50', wait_s=20), rec('c', D + '3T10:00', D + '3T10:59')]),
    ('the same start: by id, the last first', [rec('a', D + '2T09:00', D + '2T10:00'), rec('b', D + '2T09:00', D + '2T10:00', **FAR)]),
]

BIG = dict(n=8, drop=2500.0, dist=16000.0, kmh=58.0)
NOBEST = {'drop_m': None, 'descents': None, 'ski_dist_m': None}
RECORDS = [  # (name, the recordings, the history's records of one recording)
    ('nothing yet', [], NOBEST),
    ('one recording: its own numbers, as before', [rec('a', D + '1T09:30', D + '1T12:58', **MORNING)], {'drop_m': 1210.4, 'descents': 4, 'ski_dist_m': 8120.0}),
    ('two recordings of a date are together the biggest day', [
        rec('a', D + '1T09:00', D + '1T12:00', **BIG), rec('b', D + '2T09:30', D + '2T11:04', **MORNING), rec('c', D + '2T11:39', D + '2T12:58', **NOON)],
     {'drop_m': 2500.0, 'descents': 8, 'ski_dist_m': 16000.0}),
    ('the biggest day is not the newest: not new', [rec('a', D + '1T09:00', D + '1T12:00', **BIG), rec('b', D + '2T09:00', D + '2T12:00', **MORNING)], {'drop_m': 2500.0, 'descents': 8, 'ski_dist_m': 16000.0}),
    ('two equal days: the first, not new', [rec('a', D + '1T09:00', D + '1T12:00', **BIG), rec('b', D + '2T09:00', D + '2T12:00', **BIG)], {'drop_m': 2500.0, 'descents': 8, 'ski_dist_m': 16000.0}),
    ('the record day was deleted: it stays the record, with no date', [rec('b', D + '2T09:00', D + '2T12:00', **MORNING)], {'drop_m': 2500.0, 'descents': 8, 'ski_dist_m': 16000.0}),
    ('a hidden recording of the date adds nothing', [
        rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '1T14:00', D + '1T16:00', n=2, drop=600.0, dist=3000.0, kmh=40.0, inside=False)], {'drop_m': 1210.4, 'descents': 4, 'ski_dist_m': 8120.0}),
    ('bigger outside Gudauri: it is no record, the biggest date here is', [
        rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '2T09:00', D + '2T12:00', n=9, drop=3000.0, dist=20000.0, kmh=60.0, inside=False)], {'drop_m': 3000.0, 'descents': 9, 'ski_dist_m': 20000.0}),
    ('a recording of the date is not analysed: the numbers known', [rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '1T13:00', D + '1T14:00', state='pending')], {'drop_m': 1210.4, 'descents': 4, 'ski_dist_m': 8120.0}),
    ('only a descent with no signal: metres and descents, no km', [rec('a', D + '2T09:00', D + '2T10:00', n=1, drop=410.0)], {'drop_m': 410.0, 'descents': 1, 'ski_dist_m': None}),
    ('only outside Gudauri: no record at all', [rec('a', D + '2T09:00', D + '2T12:00', **SIX, **FAR)], {'drop_m': 1840.0, 'descents': 6, 'ski_dist_m': 12000.0}),
    ('a date with a bigger recording outside: only what was here', [
        rec('a', D + '2T09:00', D + '2T10:00', **MORNING), rec('b', D + '2T11:00', D + '2T12:00', **NOON), rec('c', D + '2T14:00', D + '2T17:00', n=12, drop=4000.0, dist=30000.0, kmh=80.0, inside=False)],
     {'drop_m': 4000.0, 'descents': 12, 'ski_dist_m': 30000.0}),
    ('the same day here and outside: the one here', [rec('a', D + '1T09:00', D + '1T12:00', **BIG), rec('b', D + '2T09:00', D + '2T12:00', **BIG, **FAR)], {'drop_m': 2500.0, 'descents': 8, 'ski_dist_m': 16000.0}),
    ('a deleted day was bigger than the one outside: it stays, with no date', [
        rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '2T09:00', D + '2T12:00', **SIX, **FAR)], {'drop_m': 2500.0, 'descents': 8, 'ski_dist_m': 16000.0}),
    ('one descent recorded alone outside has the metres of a deleted day: it set no "in a day", so the record stays', [
        rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '2T09:00', D + '2T09:10', n=1, drop=2500.0, dist=9000.0, kmh=70.0, inside=False, mode='run')], {'drop_m': 2500.0, 'descents': 8, 'ski_dist_m': 16000.0}),
]


def fast(id, day, kmh, longest, deg, **kw):
    """A recording with what its descents give: its top speed, its longest descent and its steepest run."""
    return dict(rec(id, D + day + 'T09:00', D + day + 'T12:00', n=4, drop=1210.4, dist=8120.0, kmh=kmh, **kw), longest_m=longest, steep_deg=deg)


OF_DESCENT = [
    ('here: as in the history', [fast('a', '1', 61.2, 2900.0, 21), fast('b', '2', 55.0, 3100.0, 24)], {'max_kmh': 61.2, 'longest_m': 3100.0, 'steep_deg': 24}),
    ('faster, longer and steeper outside Gudauri: the greatest here', [
        fast('a', '1', 61.2, 2900.0, 21), fast('b', '2', 92.0, 6400.0, 33, inside=False), fast('c', '3', 58.0, 3100.0, 24)], {'max_kmh': 92.0, 'longest_m': 6400.0, 'steep_deg': 33}),
    ('only one of them was set outside', [fast('a', '1', 61.2, 2900.0, 21), fast('b', '2', 70.0, 1200.0, 12, inside=False)], {'max_kmh': 70.0, 'longest_m': 2900.0, 'steep_deg': 21}),
    ('only outside: none', [fast('a', '1', 92.0, 6400.0, 33, inside=False)], {'max_kmh': 92.0, 'longest_m': 6400.0, 'steep_deg': 33}),
    ('one descent recorded alone outside sets them too, and is no record', [fast('a', '1', 61.2, 2900.0, 21), fast('b', '2', 92.0, 6400.0, 33, inside=False, mode='run')], {'max_kmh': 92.0, 'longest_m': 6400.0, 'steep_deg': 33}),
    ('of a deleted day: they stay, with no recording', [fast('a', '1', 61.2, 2900.0, 21), fast('b', '2', 70.0, 3300.0, 25, inside=False)], {'max_kmh': 77.0, 'longest_m': 4000.0, 'steep_deg': 29}),
    ('the same here and outside: the one here', [fast('a', '1', 70.0, 2900.0, 21, inside=False), fast('b', '2', 70.0, 2900.0, 21)], {'max_kmh': 70.0, 'longest_m': 2900.0, 'steep_deg': 21}),
    ('of a deleted recording outside Gudauri: it cannot be told from a deleted day, and stays', [fast('a', '1', 61.2, 2900.0, 21)], {'max_kmh': 92.0, 'longest_m': 6400.0, 'steep_deg': 33}),
    ('almost the same outside: not its value, so it stays', [fast('a', '1', 61.2, 2900.0, 21), fast('b', '2', 77.01, 4000.1, 28, inside=False)], {'max_kmh': 77.0, 'longest_m': 4000.0, 'steep_deg': 29}),
    ('a recording here has more than the history: its own', [fast('a', '1', 71.5, 3300.0, 25)], {'max_kmh': 70.0, 'longest_m': None, 'steep_deg': 21}),
    ('one here is not analysed yet: the greatest of the rest', [
        fast('a', '1', 92.0, 6400.0, 33, inside=False), dict(rec('b', D + '2T09:00', D + '2T12:00', state='pending'), longest_m=None, steep_deg=None), fast('c', '3', 58.0, 3100.0, 24)],
     {'max_kmh': 92.0, 'longest_m': 6400.0, 'steep_deg': 33}),
]

SKI = {'first': '2027-01-11', 'last': '2027-01-14'}
ONE = dict(n=1, drop=300.0, dist=1500.0, kmh=48.0)
SUMMARY = [  # (name, the recordings on the phone one after the other: a recording added, or the id of one deleted)
    ('a date with only a recording of one descent is a day', [
        rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '2T09:00', D + '2T09:10', mode='run', **ONE), rec('c', D + '4T09:00', D + '4T12:00', **NOON)]),
    ('descents outside Gudauri are not a day', [
        rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '2T09:00', D + '2T12:00', inside=False, **NOON), rec('c', D + '4T09:00', D + '4T12:00', **NOON)]),
    ('a recording deleted after the summary was saved: the list drops, the summary stays', [
        rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '3T09:00', D + '3T12:00', **NOON), rec('c', D + '4T09:00', D + '4T12:00', **NOON), 'b']),
    ('deleted before the summary is made: neither counts it', [
        rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '3T09:00', D + '3T12:00', **NOON), 'b', rec('c', D + '4T09:00', D + '4T12:00', **NOON)]),
    ('one of two recordings of a date deleted: still a day', [
        rec('a', D + '1T09:00', D + '1T12:00', **MORNING), rec('b', D + '1T13:00', D + '1T14:00', **NOON), 'b', rec('c', D + '4T09:00', D + '4T12:00', **NOON)]),
]


def steps(moves):
    phone, out, saved = [], [], None
    for m in moves:
        if isinstance(m, str):
            phone = [r for r in phone if r['id'] != m]
        else:
            phone = phone + [m]
            if day_of(m['start'], m['tz']) == SKI['last']:
                saved = trip(phone, SKI)['days']
        out.append({'delete': m} if isinstance(m, str) else {'add': m})
        out[-1].update(list_days=trip(phone)['days'], summary_days=saved)
    return out


def fixture():
    with open(os.path.join(FIX, 'dayrec-summary.json'), encoding='utf-8') as f:
        server = json.load(f)['days']
    return {
        'schema': 1,
        'about': 'My days by date, part A1. Written by tools/dayrec/days.py --write; the rules and the fields are in its head. '
                 'All synthetic. day_of: the date rule (the cases of dayrec-summary.json, the server\'s). cases: recordings in any '
                 'order, then dates (the cards, the newest first) and trip (the one count for the list, the menu and "Me"). '
                 'summary: recordings added and deleted; list_days: the count in the list after each step, summary_days: the number '
                 'in the end-of-trip summary saved so far (null: none), made when a recording of the last ski day is added. '
                 'hide (part A2): dates are the cards that stay in the list, other the rows behind its entry, count its number (0: no entry); '
                 'shown and other in cases: the ids (shown as given). records: the numbers "in a day" by date. '
                 'of_descent: the records of one descent, only from Gudauri (rule 10). Run them with the phone in more than one time zone: nothing may move. Metres to 0.05.',
        'day_of': server,
        'cases': [{'name': n, 'recordings': rs, 'dates': dates(rs), 'trip': trip(rs),
                   'shown': [r['id'] for r in rs if not hidden(r)], 'other': [r['id'] for r in other(rs)]} for n, rs in CASES],
        'hide': [{'name': n, 'recordings': rs, 'dates': shown(rs), 'count': len(other(rs)), 'other': other(rs), 'trip': trip(rs)} for n, rs in HIDE],
        'records': [{'name': n, 'recordings': rs, 'best': b, 'expect': records(rs, b)} for n, rs, b in RECORDS],
        'of_descent': [{'name': n, 'recordings': rs, 'best': b, 'expect': of_descent(rs, b)} for n, rs, b in OF_DESCENT],
        'ski_days': SKI,
        'summary': [{'name': n, 'steps': steps(ms)} for n, ms in SUMMARY],
    }


def text():
    return json.dumps(fixture(), ensure_ascii=False, indent=1) + '\n'


if __name__ == '__main__':
    if sys.argv[1:] != ['--write']:
        sys.exit(__doc__)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text())
    print(OUT, os.path.getsize(OUT), 'bytes')
