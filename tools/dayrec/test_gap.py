import json
import os
import unittest

import analyze
import build
import gap
import rawlog


class GapFixture(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.P = build.params()
        cls.a = analyze.Analyzer(build.load_base(cls.P), cls.P)
        with open(gap.OUT, encoding='utf-8') as f:
            cls.text = f.read()
        cls.cases = {c['name']: c['expected'] for c in json.loads(cls.text)['cases']}

    def test_fixture_is_current(self):
        self.assertEqual(self.text, gap.text(), 'run: python3 tools/dayrec/gap.py --write')

    def test_the_architects_numbers(self):
        self.assertEqual((self.P['hole']['min_drop_m'], self.P['hole']['min_move_m'], self.P['hole']['max_s']), (50.0, 150.0, 1800))

    def test_what_each_case_must_give(self):
        """By hand, not from the code: the drops of the descents that only a hole shows."""
        want = {
            'clean hole, 120 m down, pressure': [120.0], 'clean hole, 120 m down, GPS altitude only': [120.0],
            'drop of 49 m': [], 'drop of 50 m': [50.0], 'hole of 29 minutes': [120.0], 'hole of 30 minutes': [],
            'hole of 31 minutes': [], 'ten seconds are not a hole': [], 'pressure wins over GPS altitude': [],
            'pressure on one side only': [120.0], 'no height on one side': [], 'up, not down': [],
            'two holes in a row, 120 m each': [120.0, 120.0], 'two holes in a row, 30 m each': [],
            'one reading, then the hole': [120.0], 'the hole, then one last reading': [120.0],
            'no reading before the hole': [], 'no fix at all': [], 'the end of a run without reception': [],
            'a hole inside a recorded run': [], 'a hole in the middle of a lift ride': [], 'a hole over a whole lift ride': [],
            'a hole inside a drive': [], 'the start of a run without reception': [],
            'the end of a run without reception, back when standing': [],
            'a 50 m jump at the same spot, GPS altitude only': [], 'a 50 m jump at the same spot, pressure': [],
            '149 m away': [], '151 m away': [50.0],
        }
        close = {'a whole run without reception, pressure': 544, 'a whole run without reception, GPS altitude only': 544,
                 'a hole from one ride to the next on the same lift': 380}
        self.assertEqual(set(want) | set(close), set(self.cases))
        for name, r in self.cases.items():
            got = [s['drop_m'] for s in r['segments'] if s.get('gap')]
            if name in want:
                self.assertEqual(got, want[name], name)
            else:
                self.assertEqual(len(got), 1, name)
                self.assertAlmostEqual(got[0], close[name], delta=8, msg=name)

    def test_a_run_partly_in_a_hole_is_one_descent(self):
        """Lost at its start, in its middle or at its end: one descent of about 545 m with the name of the recorded part."""
        parts = {'the start of a run without reception': 1, 'a hole inside a recorded run': 0, 'the end of a run without reception': 0,
                 'the end of a run without reception, back when standing': 1}
        for name, n in parts.items():
            r = self.cases[name]
            (s,) = [s for s in r['segments'] if s['type'] == 'descent']
            self.assertEqual(r['stats']['descents'], 1, name)
            self.assertNotIn('gap', s, name)
            self.assertIn('Goodaura 1', s['legs'][0]['runs'], name)
            self.assertAlmostEqual(s['drop_m'], 545, delta=8, msg=name)
            self.assertAlmostEqual(s['top_m'] - s['bottom_m'], s['drop_m'], delta=8, msg=name)
            self.assertEqual(len(s.get('gap_parts', [])), n, name)
            for g in s.get('gap_parts', []):
                self.assertIn({'t0': g['t0'], 't1': g['t1']}, r['gaps'], name)
                self.assertTrue(s['t0'] <= g['t0'] and g['t1'] <= s['t1'], name)
        self.assertEqual({c for c, r in self.cases.items() for s in r['segments'] if s.get('gap_parts')}, {c for c, n in parts.items() if n})

    def test_never_a_guessed_run(self):
        for name, r in self.cases.items():
            for s in r['segments']:
                if s.get('gap'):
                    self.assertEqual((s['legs'], s['dist_m'], s['moving_s'], s['max_kmh']), ([], 0.0, 0, None), name)

    def test_days_of_the_other_fixture_are_exactly_as_before(self):
        """The step changes nothing in a day whose descents were recorded, holes included."""
        for name in sorted(os.listdir(build.LOGS)):
            with open(os.path.join(build.LOGS, name), encoding='utf-8') as f:
                header, pts, events, _ = rawlog.read(f.read())
            self.assertEqual(self.a.final(header, pts, events, holes=True), self.a.final(header, pts, events, holes=False), name)

    def test_without_the_step_only_the_hole_is_missing(self):
        """Taking the hole descents out of a result, everything outside the pieces that were cut is the same."""
        for c in json.loads(self.text)['cases']:
            header, pts, events, _ = rawlog.read('\n'.join(c['log']))
            off, on = self.a.final(header, pts, events, holes=False), c['expected']
            self.assertFalse(any(s.get('gap') or 'gap_parts' in s for s in off['segments']), c['name'])
            self.assertEqual(off != on, c['off'], c['name'])
            self.assertEqual((off['gaps'], off['falls'], off['points']), (on['gaps'], on['falls'], on['points']), c['name'])
            holes = [s for s in on['segments'] if s.get('gap')] + [g for s in on['segments'] for g in s.get('gap_parts', [])]
            far = lambda r: [s for s in r['segments'] if not s.get('gap')
                             and not any(s['t0'] <= g['t1'] and s['t1'] >= g['t0'] for g in holes)]
            self.assertEqual(far(off), far(on), c['name'])


if __name__ == '__main__':
    unittest.main()
