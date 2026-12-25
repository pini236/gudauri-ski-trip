import json
import unittest

import awaymoments


class AwayMoments(unittest.TestCase):
    def test_outside_sets_no_best_and_the_next_day_has_its_records(self):
        text = awaymoments.text()
        with open(awaymoments.OUT, encoding='utf-8') as f:
            self.assertEqual(f.read(), text, 'run: python3 tools/dayrec/awaymoments.py --write')
        for c in json.loads(text)['chains']:
            before = {}
            for s in c['steps']:
                best = s['expected']['history']['best']
                if not s['inside']:
                    self.assertEqual(best, before, c['name'])
                before = best
            away = next(s for s in c['steps'] if not s['inside'])
            records = {m['p']['what'] for m in c['steps'][-1]['expected']['items'] if m['key'] == 'record'}
            self.assertIn('drop_m', records, c['name'])
            self.assertIn('longest_m', records, c['name'])
            if away['final']['mode'] == 'day':  # it was really bigger than the day that has the record
                self.assertGreater(away['final']['stats']['drop_m'], c['steps'][-1]['final']['stats']['drop_m'])
        self.assertEqual(json.loads(text)['chains'][1]['steps'][0]['expected']['history']['best'], {})


if __name__ == '__main__':
    unittest.main()
