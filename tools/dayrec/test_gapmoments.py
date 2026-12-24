import json
import unittest

import gapmoments


class GapMoments(unittest.TestCase):
    def test_fixture_is_current_and_a_hole_is_never_the_longest(self):
        text = gapmoments.text()
        with open(gapmoments.OUT, encoding='utf-8') as f:
            self.assertEqual(f.read(), text, 'run: python3 tools/dayrec/gapmoments.py --write')
        first, after, both, real = json.loads(text)['cases']
        keys = [[m['key'] for m in c['expected']['items']] for c in (first, after, both, real)]
        self.assertNotIn('longest_descent', keys[0] + keys[1])
        best = first['expected']['history']['best']
        self.assertNotIn('longest_m', best)
        self.assertNotIn('ski_dist_m', best)
        self.assertEqual((best['descents'], best['drop_m']), (1, 120.0))  # it is a descent, and its drop counts
        for k in ('longest_m', 'ski_dist_m'):
            self.assertEqual(after['expected']['history']['best'][k], after['history']['best'][k])
        long = next(m['p'] for m in both['expected']['items'] if m['key'] == 'longest_descent')
        self.assertEqual(long['dist_m'], max(s['dist_m'] for s in real['final']['segments'] if s['type'] == 'descent'))
        records = {m['p']['what'] for m in real['expected']['items'] if m['key'] == 'record'}
        self.assertFalse(records & {'longest_m', 'ski_dist_m'})  # no record against a distance that was never known


if __name__ == '__main__':
    unittest.main()
