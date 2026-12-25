import json
import unittest

import summary


class SummaryFixture(unittest.TestCase):
    def test_fixture_is_current(self):
        with open(summary.OUT, encoding='utf-8') as f:
            self.assertEqual(f.read(), summary.text(), 'run: python3 tools/dayrec/summary.py --write')

    def test_nothing_with_a_position_or_a_clock_time(self):
        for case in summary.cases() + summary.running_cases():
            text = json.dumps(case['summary'])
            for word in ('"lat"', '"lon"', '"t0"', '"t1"', '"t"', '"start"', '"end": 1', '"max_at"', '18000000', '17996'):
                self.assertNotIn(word, text, case['name'])
            self.assertLessEqual(summary.size(case['summary']), summary.MAX_BYTES, case['name'])

    def test_a_checkpoint_cuts_only_the_item_going_on(self):
        for case in summary.running_cases():
            s = case['summary']
            self.assertEqual('running', s['health']['end'], case['name'])
            self.assertEqual([i == len(s['seq']) - 1 for i in range(len(s['seq']))], [i.get('cut', False) for i in s['seq']], case['name'])


    def test_nothing_leaves_before_the_acceptance(self):
        got = {c['name'].split(':')[0]: c['disclosure'] for c in summary.disclosure_cases()}
        self.assertEqual([None, None, None, 1, 1, None, 2], list(got.values()))


if __name__ == '__main__':
    unittest.main()
