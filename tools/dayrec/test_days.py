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

    def test_known_difference_a_date_with_only_a_one_descent_recording(self):
        # OPEN, asked of the manager (24.12.2026), with the architect: the summary's engine (moments.update) adds nothing for a
        # recording of one descent (mode `run`); the approved design counts every date with a descent in Gudauri. It also counts
        # descents outside Gudauri, and its running total does not go down when a recording is deleted.
        P = build.params()
        with open(os.path.join(build.FIX, 'dayrec-cases.json'), encoding='utf-8') as f:
            res = next(c['expected']['final'] for c in json.load(f)['cases'] if c['name'] == 'run_from_middle')
        self.assertEqual(res['mode'], 'run')
        start = days.at('2027-01-12T09:00')
        h = moments.update(moments.empty_history(), res, build.load_base(P).runs, P['moments'], tripdays.trip_key(start, None, tripdays.SKI_DAYS))
        self.assertIsNone(h['trip'])
        self.assertEqual(days.trip([days.rec('a', '2027-01-12T09:00', '2027-01-12T09:10', 1, 300.0)])['days'], 1)


if __name__ == '__main__':
    unittest.main()
