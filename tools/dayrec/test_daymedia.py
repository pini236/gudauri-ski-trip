import copy
import json
import os
import unittest

import daymedia
import days
import dayscreen
import moments


class DayMedia(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.M = daymedia.params()
        cls.text = daymedia.text()
        cls.fx = json.loads(cls.text)

    def films(self):
        for c in self.fx['cases']:
            rs = dayscreen.in_day(c['recordings'])
            n = dayscreen.numbers([r for r in rs if r['state'] == 'ok'], c['results'])
            if daymedia.ready(rs, n):
                yield c, dayscreen.chart(rs), daymedia.Film(dayscreen.chart(rs), c['results'], n['max_at'])

    def test_fixture_is_current(self):
        with open(daymedia.OUT, encoding='utf-8') as f:
            self.assertEqual(f.read(), self.text, 'run: python3 tools/dayrec/daymedia.py --write')

    def test_the_moments_fixtures_did_not_change(self):
        # the choice and the theme moved out of moments.moments(): every recording has what it had
        with open(os.path.join(days.FIX, 'dayrec-moments.json'), encoding='utf-8') as f:
            seen = json.load(f)
        for c in seen['cases'] + seen['chain']:
            x = c['expected']
            self.assertEqual((x['items'], x['story'], x['share']), moments.choose(x['items'], self.M))

    def test_each_case_is_one_date_of_several(self):
        for c in self.fx['cases']:
            self.assertEqual(len(days.dates(c['recordings'])), 1, c['name'])
            self.assertGreaterEqual(len(dayscreen.in_day(c['recordings'])), 2, c['name'])
            self.assertEqual(sorted(c['saved']), sorted(c['results']), c['name'])

    def test_it_changes_nothing_that_it_is_given(self):
        for c in self.fx['cases']:
            had = copy.deepcopy(c)
            self.assertEqual(daymedia.media(c['recordings'], c['results'], c['saved'], self.M), c['want'], c['name'])
            self.assertEqual(c, had)

    def test_the_film(self):
        n = 0
        for c, parts, x in self.films():
            n += 1
            self.assertEqual((x.ms[0], x.ms[-1], x.ms), (0, 60000, sorted(x.ms)), c['name'])
            ts = [x.at(f) for f in range(0, 60001, 7)]
            self.assertEqual(ts, sorted(ts), c['name'])
            for p in parts:
                if p['kind'] == 'seam':
                    self.assertFalse([t for t in ts if p['from'] < t < p['to']], c['name'])
                    self.assertLessEqual(x.of(p['to']) - x.of(p['from']), 0, c['name'])
        self.assertGreater(n, 30)

    def test_every_moment_is_in_a_case_and_every_greatest_has_a_tie(self):
        keys = {m['key'] for c in self.fx['cases'] for s in c['saved'].values() if s for m in s['items']}
        self.assertEqual(keys, set(self.M['priority']))
        # of two equal ones the earlier recording's is told: the same case with the recordings' moments exchanged tells the other
        ties = [c for c in self.fx['cases'] if 'equal, the earlier recording' in c['name'] or 'at one time in two' in c['name']]
        self.assertEqual({m['key'] for c in ties for m in c['want']['story']['items']},
                         {'fastest', 'longest_descent', 'steepest', 'queue', 'first_color', 'new_runs', 'record', 'favorite'})
        for c in ties:
            first = c['saved']['a']['items'][0]
            self.assertEqual([(m['key'], m['t']) for m in c['want']['story']['items']], [(first['key'], first['t'])], c['name'])


if __name__ == '__main__':
    unittest.main()
