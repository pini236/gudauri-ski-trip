import copy
import json
import os
import unittest

import build
import moments
import tripdays


class TripDays(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.text = tripdays.text()
        cls.fx = json.loads(cls.text)
        cls.by = {s['name']: s['recordings'] for s in cls.fx['scenarios']}

    def test_fixture_is_current(self):
        with open(tripdays.OUT, encoding='utf-8') as f:
            self.assertEqual(f.read(), self.text, 'run: python3 tools/dayrec/tripdays.py --write')

    def test_a_trip_with_one_recording_a_day_is_the_same_as_before(self):
        # the whole output of dayrec-moments.json's trip_chain (made without `day`), with only by_day added to the history
        P = build.params()
        base = build.load_base(P)
        fx = json.load(open(os.path.join(build.FIX, 'dayrec-moments.json'), encoding='utf-8'))
        finals = {c['name']: c['expected']['final'] for c in json.load(open(os.path.join(build.FIX, 'dayrec-cases.json'), encoding='utf-8'))['cases']}
        h = moments.empty_history()
        for i, c in enumerate(fx['trip_chain']):
            o = moments.moments(finals[c['final']], h, base.runs, P['moments'], dict(c['trip'], day='2027-01-1%d' % (i + 1)))
            h = o['history']
            was = copy.deepcopy(o)
            self.assertEqual(len(was['history']['trip'].pop('by_day')), i + 1)
            self.assertEqual(was, c['expected'])

    def test_the_summary_is_shown_once_on_the_last_recording(self):
        want = {'one recording a day': [2], 'two recordings on the last day': [2], 'three recordings on the last day': [3],
                'a lunch break in the middle of the trip is one day': [2],
                'only one date: two recordings do not make two days, so no summary': [],
                'a later recording with no descent does not hide the summary': [1],
                'a later single run does not hide the summary': [1],
                'a cut recording that was resumed, then another one': [2],
                'a cut recording closed after a later one ended': [1],
                'across midnight into the last day: it belongs to the day before': [2],
                'across midnight out of the last day: it is the last recording of the trip': [2],
                "no time zone in the header: the mountain's": [2],
                'after the trip: no trip moment and nothing counted': [1],
                'totals an older version wrote: kept, then counted by date': [2]}
        self.assertEqual({n: r[-1]['shown'] for n, r in self.by.items()}, want)

    def test_days_are_dates(self):
        days = {n: r[-1]['totals']['days'] for n, r in self.by.items()}
        self.assertEqual(days['two recordings on the last day'], 2)
        self.assertEqual(days['three recordings on the last day'], 2)
        self.assertEqual(days['a lunch break in the middle of the trip is one day'], 2)
        self.assertEqual(days['across midnight into the last day: it belongs to the day before'], 2)
        self.assertEqual(days['totals an older version wrote: kept, then counted by date'], 4)
        for n, recs in self.by.items():
            for r in recs:
                t = r['totals']
                self.assertTrue(all(k <= t['days'] for k in t['runs'].values()), n)  # "on N of your D days"
                self.assertTrue(all(f['day_n'] <= t['days'] for f in t['first'].values()), n)

    def test_hiding_takes_out_only_the_trip(self):
        items = [{'key': k} for k in ('fastest', 'trip', 'tomorrow')]
        a = {'start': 1, 'tz': None, 'moments': {'items': items, 'story': [0, 1, 2], 'share': 2}}
        b = dict(a, start=2)
        self.assertEqual(tripdays.shown(a, [a]), a['moments'])
        self.assertEqual(tripdays.shown(b, [a, b]), a['moments'])
        self.assertEqual(tripdays.shown(a, [a, b]), {'items': [items[0], items[2]], 'story': [0, 1], 'share': 1})
        self.assertEqual(tripdays.shown(a, [a, dict(b, moments=None)]), a['moments'])  # not analysed yet
        for n, recs in self.by.items():
            for i, r in enumerate(recs):
                self.assertEqual('trip' in r['view']['keys'], i in recs[-1]['shown'], n)


if __name__ == '__main__':
    unittest.main()
