#!/usr/bin/env python3
"""The reference rules of the trip by dates (docs/handoff/2026-12-24-trip-summary-once/BRIEF.md): a day of the trip is a
date, not a recording, and the end-of-trip summary is shown once.

    python3 tools/dayrec/tripdays.py --write    rewrites tools/fixtures/dayrec-moments-days.json

1. The date of a recording is the date it BEGAN, in the time zone of its header line (summary.day_of, the rule of
   dayrec_day_put). A recording that crosses midnight, or was cut and resumed later, keeps the date it began.
2. trip_key: what the moments engine gets as `trip`: {start: the first ski day, last: this date is the last ski day,
   day: this date}; None outside the ski days or without a trip.
3. The engine (moments._trip_add) counts a date once, and a run once per date (the text says "on N of your D ski days").
   The drop adds up over every recording.
4. summary_shown, when a story is shown (the stored moments are never rewritten): the `trip` moment of a recording is
   shown unless a recording that began later on the same date has a `trip` moment of its own. A later recording without one
   (no descent in it, a single run, not analysed yet) does not take the summary away, or it would be shown nowhere.
5. shown: hiding takes the item itself out of `items` (the story page lists every item outside `story` under "more from
   today", so an index taken out of `story` alone would bring it back there), and renumbers `story` and `share`.
6. The day count the summary says is not counted here: it is days.trip (days-by-date.json, the ONE count, architect follow-up
   12) over the recordings on the phone when the moment is made, passed to the engine as trip['days']. A saved moment keeps
   its number. trip.days and by_day in the history stay as the running totals of the other parts.

Every recording here is synthetic (the finals of dayrec-cases.json placed at chosen start times).
"""
import datetime
import json
import os
import sys
from zoneinfo import ZoneInfo

import build
import days
import moments
from summary import day_of

OUT = os.path.join(build.FIX, 'dayrec-moments-days.json')
TZ = 'Asia/Tbilisi'
SKI_DAYS = {'first': '2027-01-11', 'last': '2027-01-14'}


def trip_key(start_ms, tz, ski_days):
    if not ski_days:
        return None
    day = day_of(start_ms, tz)
    if not ski_days['first'] <= day <= ski_days['last']:
        return None
    return {'start': ski_days['first'], 'last': day == ski_days['last'], 'day': day}


def has_trip(m):
    return m is not None and any(x['key'] == 'trip' for x in m['items'])


def summary_shown(rec, recs):
    """rec and recs: {start, tz, moments (None when there are none yet)}."""
    return has_trip(rec['moments']) and not any(
        o['start'] > rec['start'] and day_of(o['start'], o['tz']) == day_of(rec['start'], rec['tz']) and has_trip(o['moments'])
        for o in recs)


def shown(rec, recs):
    """{items, story, share} as the screens get them."""
    m = rec['moments']
    keep = [i for i, x in enumerate(m['items']) if x['key'] != 'trip' or summary_shown(rec, recs)]
    to = {i: n for n, i in enumerate(keep)}
    return {'items': [m['items'][i] for i in keep], 'story': [to[i] for i in m['story'] if i in to], 'share': to.get(m['share'])}


def at(text, tz=TZ):
    return int(datetime.datetime.fromisoformat(text).replace(tzinfo=ZoneInfo(tz or TZ)).timestamp() * 1000)


# (name, history before or None, [(final of dayrec-cases.json, when it began, header time zone)] in the order they ended)
OLD = {'start': '2027-01-11', 'days': 2, 'drop_m': 1000.0, 'runs': {'Tatra 2': 2}, 'first': {}}
SCENARIOS = [
    ('one recording a day', None, [('shared_tatra', '2027-01-11T09:00', TZ), ('run_single', '2027-01-12T09:00', TZ), ('full_day', '2027-01-14T09:00', TZ)]),
    ('two recordings on the last day', None, [('shared_tatra', '2027-01-13T09:00', TZ), ('full_day', '2027-01-14T09:00', TZ), ('run_single', '2027-01-14T13:30', TZ)]),
    ('three recordings on the last day', None, [('shared_tatra', '2027-01-13T09:00', TZ), ('run_single', '2027-01-14T09:00', TZ), ('full_day', '2027-01-14T11:00', TZ), ('run_single', '2027-01-14T15:00', TZ)]),
    ('a lunch break in the middle of the trip is one day', None, [('full_day', '2027-01-12T09:00', TZ), ('run_single', '2027-01-12T13:30', TZ), ('shared_tatra', '2027-01-14T09:00', TZ)]),
    ('only one date: two recordings do not make two days, so no summary', None, [('full_day', '2027-01-14T09:00', TZ), ('run_single', '2027-01-14T13:30', TZ)]),
    ('a later recording with no descent does not hide the summary', None, [('shared_tatra', '2027-01-13T09:00', TZ), ('full_day', '2027-01-14T09:00', TZ), ('lift_basic', '2027-01-14T16:00', TZ)]),
    ('a later single run does not hide the summary', None, [('shared_tatra', '2027-01-13T09:00', TZ), ('full_day', '2027-01-14T09:00', TZ), ('run_from_middle', '2027-01-14T16:00', TZ)]),
    ('a cut recording that was resumed, then another one', None, [('shared_tatra', '2027-01-13T09:00', TZ), ('crash_resume', '2027-01-14T09:00', TZ), ('run_single', '2027-01-14T14:00', TZ)]),
    ('a cut recording closed after a later one ended', None, [('shared_tatra', '2027-01-13T09:00', TZ), ('run_single', '2027-01-14T14:00', TZ), ('crash_resume', '2027-01-14T09:00', TZ)]),
    ('across midnight into the last day: it belongs to the day before', None, [('run_single', '2027-01-13T09:00', TZ), ('shared_tatra', '2027-01-13T23:55', TZ), ('full_day', '2027-01-14T09:00', TZ)]),
    ('across midnight out of the last day: it is the last recording of the trip', None, [('shared_tatra', '2027-01-13T09:00', TZ), ('full_day', '2027-01-14T09:00', TZ), ('run_single', '2027-01-14T23:59', TZ)]),
    ('no time zone in the header: the mountain\'s', None, [('shared_tatra', '2027-01-13T09:00', None), ('full_day', '2027-01-14T00:00', None), ('run_single', '2027-01-14T23:59', None)]),
    ('after the trip: no trip moment and nothing counted', None, [('shared_tatra', '2027-01-13T09:00', TZ), ('full_day', '2027-01-14T09:00', TZ), ('run_single', '2027-01-15T09:00', TZ)]),
    ('totals an older version wrote: kept, then counted by date', OLD, [('full_day', '2027-01-13T09:00', TZ), ('run_single', '2027-01-13T13:30', TZ), ('shared_tatra', '2027-01-14T09:00', TZ)]),
]
DATES = [('2027-01-14T00:00', TZ), ('2027-01-14T23:59', TZ), ('2027-01-15T00:00', TZ), ('2027-01-13T23:59', TZ), ('2027-01-14T09:00', None), ('2027-01-14T23:59', 'Asia/Jerusalem'), ('2027-01-11T00:00', TZ), ('2027-01-10T23:59', TZ)]


def on_phone(i, final, start, tz):
    """A recording as days.py knows it, from its result; these finals are all in Gudauri."""
    return days.rec_of(str(i), start, tz, final)


# the recordings behind OLD: the phone that wrote those totals has them
OLD_RECORDINGS = [('shared_tatra', '2027-01-11T09:00', TZ), ('run_single', '2027-01-12T09:00', TZ)]


def play(old, recs, finals, runs, M):
    """The recordings one after another, as they end: [{..., trip, totals, summary, shown}]; shown: the names (indexes) of
    the recordings that show the summary once this one has been added."""
    h = moments.empty_history()
    if old:
        h['trip'] = old
    phone = [on_phone('old%d' % i, finals[f], at(b, z), z) for i, (f, b, z) in enumerate(OLD_RECORDINGS)] if old else []
    done, out = [], []
    for final, began, tz in recs:
        start = at(began, tz)
        trip = trip_key(start, tz, SKI_DAYS)
        phone.append(on_phone(len(done), finals[final], start, tz))
        n = days.trip(phone, SKI_DAYS)['days']
        o = moments.moments(finals[final], h, runs, M, dict(trip, days=n) if trip else None)
        h = o['history']
        done.append({'start': start, 'tz': tz, 'moments': o})
        out.append({'final': final, 'start': start, 'tz': tz, 'trip': trip, 'days': n, 'totals': h['trip'],
                    'summary': next((x['p'] for x in o['items'] if x['key'] == 'trip'), None),
                    'shown': [i for i, r in enumerate(done) if summary_shown(r, done)]})
    for r, x in zip(done, out):
        v = shown(r, done)
        x['view'] = {'keys': [i['key'] for i in v['items']], 'story': v['story'], 'share': v['share']}
    return out


def fixture():
    P = build.params()
    with open(os.path.join(build.FIX, 'dayrec-cases.json'), encoding='utf-8') as f:
        finals = {c['name']: c['expected']['final'] for c in json.load(f)['cases']}
    base = build.load_base(P)
    return {
        'schema': 1,
        'about': 'The trip by dates and the end-of-trip summary shown once. Written by tools/dayrec/tripdays.py --write; the '
                 'rules are in its head. All synthetic. scenarios: recordings in the order they ended, each the final result of '
                 'a case of dayrec-cases.json with the start and time zone given here (the times inside the final are not used '
                 'for the date), from the empty history with old_trip as its trip when there is one. trip: what the engine gets (with days added: the one count, days.py, '
                 'over what is on the phone then, the old_recordings of older totals included); '
                 'totals: history.trip after it; summary: the parameters of its trip moment, or null; shown: the recordings (by '
                 'index) that show the summary once this one has been added; view: what the screens get after the last '
                 'recording: the keys of the items, and the indexes of story and share into them.',
        'ski_days': SKI_DAYS,
        'dates': [{'start': at(t, z), 'tz': z, 'trip': trip_key(at(t, z), z, SKI_DAYS)} for t, z in DATES],
        'scenarios': [{'name': n, 'old_trip': old, **({'old_recordings': [{'final': f, 'start': at(b, z), 'tz': z} for f, b, z in OLD_RECORDINGS]} if old else {}), 'recordings': play(old, recs, finals, base.runs, P['moments'])} for n, old, recs in SCENARIOS],
    }


def text():
    return json.dumps(fixture(), ensure_ascii=False, indent=1) + '\n'


if __name__ == '__main__':
    if sys.argv[1:] != ['--write']:
        sys.exit(__doc__)
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text())
    print(OUT, os.path.getsize(OUT), 'bytes')
