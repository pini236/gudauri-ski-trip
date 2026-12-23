import json
import unittest

import summary


class SummaryFixture(unittest.TestCase):
    def test_fixture_is_current(self):
        with open(summary.OUT, encoding='utf-8') as f:
            self.assertEqual(f.read(), summary.text(), 'run: python3 tools/dayrec/summary.py --write')

    def test_nothing_with_a_position_or_a_clock_time(self):
        for case in summary.cases():
            text = json.dumps(case['summary'])
            for word in ('"lat"', '"lon"', '"t0"', '"t1"', '"t"', '"start"', '"end": 1', '"max_at"', '18000000', '17996'):
                self.assertNotIn(word, text, case['name'])
            self.assertLessEqual(summary.size(case['summary']), summary.MAX_BYTES, case['name'])


if __name__ == '__main__':
    unittest.main()
