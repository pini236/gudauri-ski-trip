import json
import os
import unittest

import build
import days
import moments
import tripdays
from summary import day_of


class Days(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.text = days.text()
        cls.fx = json.loads(cls.text)
        cls.by = {c['name']: c for c in cls.fx['cases']}

    def test_fixture_is_current(self):
        with open(days.OUT, encoding='utf-8') as f:
            self.assertEqual(f.read(), self.text, 'run: python3 tools/dayrec/days.py --write')

    def test_the_date_is_the_servers(self):
        for d in self.fx['day_of']:
            self.assertEqual(day_of(d['start'], d['tz']), d['day'])
            r = days.rec('a', '2027-01-11T09:00', None)
            self.assertEqual(days.dates([dict(r, start=d['start'], tz=d['tz'])])[0]['date'], d['day'])

    def test_nothing_is_hidden_and_nothing_twice(self):
        for c in self.fx['cases']:
            ids = [i for d in c['dates'] for i in d['ids']]
            self.assertEqual(sorted(ids), sorted(r['id'] for r in c['recordings']), c['name'])
            self.assertEqual([d['date'] for d in c['dates']], sorted({d['date'] for d in c['dates']}, reverse=True), c['name'])
            self.assertLessEqual(set(c['trip']['dates']), {d['date'] for d in c['dates']}, c['name'])

    def test_what_a_person_would_say(self):
        two = self.by['two recordings with a break: one date']
        self.assertEqual((len(two['dates']), two['trip']['days'], two['dates'][0]['descents'], two['dates'][0]['drop_m']), (1, 1, 9, 2700.7))
        self.assertEqual((two['dates'][0]['from'], two['dates'][0]['to']), ('09:30', '12:58'))
        night = self.by['across midnight: the date it began']['dates'][0]
        self.assertEqual((night['date'], night['to'], night['to_date']), ('2027-01-12', '00:35', '2027-01-13'))
        for n in ('not analysed yet: in its date, not counted', 'the analysis failed: in its date, not counted', 'being recorded now: today, not counted, not cut'):
            self.assertEqual((self.by[n]['dates'][0]['show'], self.by[n]['trip']['days'], self.by[n]['dates'][0]['descents']), ('hours', 0, 0), n)

    def test_a_ski_day_is_never_hidden(self):
        for c in self.fx['cases'] + self.fx['hide']:
            recs = {r['id']: r for r in c['recordings']}
            a1 = 'shown' in c
            out = c['other'] if a1 else [o['id'] for o in c['other']]
            kept = c['shown'] if a1 else [i for d in c['dates'] for i in d['ids']]
            self.assertEqual(sorted(out + kept), sorted(recs), c['name'])
            for i in out:
                r = recs[i]
                self.assertEqual(r['state'], 'ok', c['name'])
                self.assertFalse(days.counts(r), c['name'])
            # hiding never changes the trip count, and every day of the trip is a card
            self.assertEqual(days.trip([recs[i] for i in kept]), c['trip'], c['name'])
            if not a1:
                self.assertEqual(c['count'], len(out), c['name'])
                self.assertLessEqual(set(c['trip']['dates']), {d['date'] for d in c['dates']}, c['name'])
        states = {r['state'] for c in self.fx['hide'] for r in c['recordings']}
        self.assertEqual(states, {'ok', 'pending', 'failed', 'running'})

    def test_what_the_rows_say(self):
        by = {c['name']: c for c in self.fx['hide']}
        four = by['the list of the board: four, the newest first, given in another order']['other']
        self.assertEqual([(o['where'], o['descents'], o['from'], o['to'], o['minutes']) for o in four],
                         [('in', 0, '08:41', '08:53', 12), ('out', 0, '21:10', '21:34', 24), ('none', 0, '16:02', '16:09', 7), ('out', 6, '10:15', '13:20', 185)])
        mixed = by['a date with two ski recordings and two others: "2 recordings"']
        self.assertEqual((mixed['dates'][0]['ids'], mixed['dates'][0]['from'], mixed['dates'][0]['to'], mixed['count']), (['b', 'c'], '09:30', '12:58', 2))

    def test_the_biggest_day_is_a_date(self):
        by = {c['name']: c['expect'] for c in self.fx['records']}
        two = by['two recordings of a date are together the biggest day']
        self.assertEqual(two['drop_m'], {'value': 2700.7, 'date': '2027-01-12', 'fresh': True})
        self.assertEqual(two['ski_dist_m'], {'value': 17600.5, 'date': '2027-01-12', 'fresh': True})
        self.assertEqual(by['the record day was deleted: it stays the record, with no date']['drop_m'], {'value': 2500.0, 'date': None, 'fresh': False})
        for c in self.fx['records']:
            for what, e in c['expect'].items():
                if c['best'][what] is not None:
                    kept = days.here(c['recordings'], c['best'])[what]  # a record goes down only when it was set outside Gudauri
                    if kept is not None:
                        self.assertGreaterEqual(e['value'], kept - 0.05, c['name'])

    def test_the_count_is_the_one_of_the_trip_summary(self):
        # tripdays.py (the end-of-trip summary) and this count, over the same recordings, as each one ends
        with open(os.path.join(build.FIX, 'dayrec-cases.json'), encoding='utf-8') as f:
            finals = {c['name']: c['expected']['final'] for c in json.load(f)['cases']}
        lo, hi = tripdays.SKI_DAYS['first'], tripdays.SKI_DAYS['last']
        with open(tripdays.OUT, encoding='utf-8') as f:
            scenarios = json.load(f)['scenarios']
        seen, differ = 0, set()
        for s in scenarios:
            if s['old_trip']:
                continue
            recs = []
            for i, r in enumerate(s['recordings']):
                res = finals[r['final']]
                if lo <= day_of(r['start'], r['tz']) <= hi:
                    recs.append(dict(days.rec(str(i), '2027-01-11T09:00', None), start=r['start'], tz=r['tz'],
                                     descents=sum(x['type'] == 'descent' for x in res['segments'])))
                if days.trip(recs)['days'] == (r['totals'] or {'days': 0})['days']:
                    seen += 1
                else:
                    differ.add((r['final'], res.get('mode', 'day')))
        self.assertGreater(seen, 25)
        self.assertEqual(differ, set())

    def test_the_summary_says_the_lists_count(self):
        # the real engine over each step: what its summary says is the list's count when it was made, and no delete changes it
        P = build.params()
        runs = build.load_base(P).runs
        with open(os.path.join(build.FIX, 'dayrec-cases.json'), encoding='utf-8') as f:
            finals = {c['name']: c['expected']['final'] for c in json.load(f)['cases']}
        for c in self.fx['summary']:
            h, phone, saved = moments.empty_history(), [], None
            for s in c['steps']:
                if 'delete' in s:
                    phone = [r for r in phone if r['id'] != s['delete']]
                else:
                    r = s['add']
                    phone.append(r)
                    t = tripdays.trip_key(r['start'], r['tz'], tripdays.SKI_DAYS)
                    final = finals['run_from_middle' if r['mode'] == 'run' else 'full_day']
                    o = moments.moments(final, h, runs, P['moments'], dict(t, days=days.trip(phone, tripdays.SKI_DAYS)['days']))
                    h = o['history']
                    said = next((x['p']['days'] for x in o['items'] if x['key'] == 'trip'), None)
                    if said is not None:
                        saved = said
                        self.assertEqual(said, s['list_days'], c['name'])
                self.assertEqual((days.trip(phone)['days'], saved), (s['list_days'], s['summary_days']), c['name'])
        last = {c['name']: (c['steps'][-1]['list_days'], c['steps'][-1]['summary_days']) for c in self.fx['summary']}
        self.assertEqual(list(last.values()), [(3, 3), (2, 2), (2, 3), (2, 2), (2, 2)])

    def test_records_are_only_from_gudauri(self):
        for c in self.fx['records'] + self.fx['of_descent']:
            away = [r['id'] for r in c['recordings'] if days.hidden(r)]
            for what, e in c['expect'].items():
                if not away: # the history is read as it is
                    self.assertGreaterEqual(days.here(c['recordings'], c['best'])[what] or 0, c['best'][what] or 0, c['name'])
                self.assertNotIn(e.get('id'), away or ['-'], c['name'])
                self.assertEqual(e['value'] is None, e.get('date', e.get('id')) is None and not (e['value'] or 0), c['name'])


if __name__ == '__main__':
    unittest.main()
