import json
import unittest

import days
import dayscreen
from summary import day_of


class DayScreen(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.text = dayscreen.text()
        cls.fx = json.loads(cls.text)
        cls.by = {c['name']: c for c in cls.fx['cases']}
        with open(days.OUT, encoding='utf-8') as f:
            cls.dates = {c['name']: c for c in json.load(f)['cases']}

    def screens(self):
        for c in self.fx['cases']:
            for s in [c['screen']] + c['after']:
                yield c, s

    def test_fixture_is_current(self):
        with open(dayscreen.OUT, encoding='utf-8') as f:
            self.assertEqual(f.read(), self.text, 'run: python3 tools/dayrec/dayscreen.py --write')

    def test_the_group_is_days_by_dates(self):
        for c in self.fx['cases']:
            self.assertEqual(len(days.dates(c['recordings'])), 1, c['name'])
            if c['group']:
                src = self.dates[c['group']['case']]
                card = next(d for d in src['dates'] if d['date'] == c['group']['date'])
                self.assertEqual([r['id'] for r in c['recordings']], card['ids'], c['name'])
                self.assertTrue(all(r in src['recordings'] for r in c['recordings']), c['name'])

    def test_the_numbers_are_the_cards(self):
        for c in self.fx['cases']:
            # the card of the recordings that the day shows (part A2 takes the others off the card)
            n, card = c['screen']['numbers'], days.dates(dayscreen.in_day(c['recordings']))[0]
            if n:
                self.assertEqual([n[k] for k in ('descents', 'drop_m', 'dist_m', 'max_kmh')], [card[k] for k in ('descents', 'drop_m', 'dist_m', 'max_kmh')], c['name'])

    def test_one_recording_has_its_own_numbers(self):
        seen = 0
        for c, s in self.screens():
            if s['page'] != 'one':
                continue
            seen += 1
            r = next(r for r in c['recordings'] if r['id'] == s['ids'][0])
            st, n = c['results'][r['id']]['stats'], s['numbers']
            self.assertEqual((n['descents'], n['drop_m'], n['dist_m'], n['max_kmh'], n['time_ms']), (st['descents'], st['drop_m'], st['ski_dist_m'], st['max_kmh'], r['end'] - r['first']))
            self.assertNotIn('rows', s)
        self.assertGreaterEqual(seen, 4)

    def test_rows_are_each_recordings_own(self):
        # what the merged day shows of a recording is what its own page shows: nothing joined, dropped or changed by a neighbour
        for c, s in self.screens():
            for i, res in c['results'].items():
                if s['page'] == 'merged' and i in s['ids']:
                    mine = [{k: v for k, v in r.items() if k not in ('id', 'at', 'top')} for r in s['rows'] if r.get('id') == i]
                    self.assertEqual(mine, dayscreen.rows_of(res), c['name'])

    def test_time_is_counted_once_and_the_seams_never(self):
        for c, s in self.screens():
            if s['page'] != 'merged' or not s['numbers']:
                continue
            n = s['numbers']
            self.assertAlmostEqual(sum(n['where'].values()), n['time_ms'] / 1000.0, delta=0.21)
            blocks = [p for p in s['chart'] if p['kind'] == 'block']
            between = sum(p['to'] - p['from'] for p in s['chart'] if p['kind'] == 'seam')
            wall = blocks[-1]['to'] - blocks[0]['from']
            self.assertTrue(0 <= wall - between - n['time_ms'] < dayscreen.MIN, c['name'])

    def test_heads_and_order(self):
        for c, s in self.screens():
            if s['page'] != 'merged':
                continue
            rows = [r for r in s['rows'] if r['kind'] != 'head']
            self.assertEqual([r['t'] for r in rows], sorted(r['t'] for r in rows), c['name'])
            heads = [r for r in s['rows'] if r['kind'] == 'head']
            self.assertEqual(sum(h['descents'] for h in heads), s['numbers']['descents'] if s['numbers'] else 0, c['name'])
            self.assertEqual(len({(h.get('part'), h.get('date')) for h in heads}), len(heads), c['name'])
            dated = [k for k, h in enumerate(heads) if 'date' in h]
            self.assertEqual(dated, list(range(len(heads)))[len(heads) - len(dated):], c['name'])
            self.assertLessEqual(sum(r.get('top', False) for r in rows), 1, c['name'])

    def test_the_axis(self):
        for c, s in self.screens():
            for a in s.get('axis', []):
                xs = [x for _, x in a['x']]
                self.assertEqual((xs[0], xs[-1], xs), (0.0, float(a['w']), sorted(xs)), c['name'])
        two = self.by['two recordings with a break: one date']['screen']
        seam = next(p for p in two['chart'] if p['kind'] == 'seam')
        x = dict(map(tuple, two['axis'][0]['x']))
        self.assertAlmostEqual(x[seam['to']] - x[seam['from']], 40, places=1)

    def gap(self, s):
        """The rows that are not of an analysed recording."""
        return [('cut', r['at']) if r['kind'] == 'cut' else (r.get('reason', r['kind']), r['at'], r['to']) for r in s['rows'] if r['kind'] in ('cut', 'unrec', 'failed')]

    def test_one_recording_over_midnight(self):
        heads = {c['name']: [(r.get('part') or r['date'], r['descents']) for r in c['rows'] if r['kind'] == 'head'] for c in self.fx['alone']}
        self.assertEqual(list(heads.values()), [
            [('morning', 1), ('noon', 1)], [('noon', 1), ('2027-01-13', 1)], [('morning', 1), ('noon', 1), ('2027-01-13', 1)], [('morning', 1)],
            [('2027-01-13', 1)], [('noon', 1), ('2027-01-13', 2)], [('noon', 1), ('2027-01-13', 1)]])
        for c in self.fx['alone']:
            ts = [r['t'] for r in c['rows'] if r['kind'] != 'head']
            self.assertEqual(ts, sorted(ts), c['name'])
            self.assertEqual([{k: v for k, v in r.items() if k not in ('id', 'at', 'top')} for r in c['rows'] if r['kind'] != 'head'], dayscreen.rows_of(c['result']), c['name'])

    def test_what_a_person_would_say(self):
        two = self.by['two recordings with a break: one date']['screen']
        self.assertEqual((two['numbers']['hours'], [p['min'] for p in two['chart'] if p['kind'] == 'seam']), ('2.9', [35]))
        self.assertEqual({r['kind'] for r in two['rows']}, {'head', 'lift', 'descent'}, 'time with no recording has no row')
        night = [r for r in self.by['the second goes past midnight: a head with the date']['screen']['rows']]
        k = next(k for k, r in enumerate(night) if r.get('date') == '2027-01-13')
        self.assertEqual((night[k - 1]['at'], night[k + 1]['at']), ('23:48', '00:12'))
        c = self.by['three recordings, the middle one cut; then deleted one by one']
        self.assertEqual([s['page'] for s in c['after']], ['merged', 'one', 'closed'])
        self.assertEqual(self.gap(c['screen']), [('cut', '11:20')])
        c = self.by['a recording with no descents inside the gap: the gap says so, and not once it is deleted']
        self.assertEqual([self.gap(s) for s in [c['screen']] + c['after']], [[('no_descents', '10:20', '10:40')], []])
        self.assertEqual(c['screen']['ids'], ['a', 'c'])
        for name, want in {
            'a minute between them: a seam': [],
            'a recording outside Gudauri that lies in the gap only in part': [],
            'a recording that received no location inside the gap': [('no_location', '10:20', '10:45')],
            'no location, and its end is not known: only when it began': [('no_location', '10:20', None)],
            'outside Gudauri inside the gap: with descents no row, without them a row': [('no_descents', '10:50', '11:10')],
            'before the first and after the last there is no row': [],
            'the first was cut, and two in the gap have nothing to show: the tag and two rows': [('cut', '10:00'), ('no_descents', '10:05', '10:15'), ('no_location', '10:20', '10:30')],
            'the first was cut, and one with no descents had begun before it ended': [('no_descents', '09:50', '10:10'), ('cut', '10:00')],
            'one that failed between two: no length on the chart, its hours in the rows': [('failed', '10:20', '11:00')],
            'one that failed, was cut, and has no descents after it: hours, the tag, the reason': [('failed', '10:20', '10:40'), ('cut', '10:40'), ('no_descents', '10:50', '11:00')],
        }.items():
            self.assertEqual(self.gap(self.by[name]['screen']), want, name)
        self.assertEqual([p['min'] for p in self.by['a recording outside Gudauri that lies in the gap only in part']['screen']['chart'] if p['kind'] == 'seam'], [90])
        self.assertFalse(self.by['one analysed and one not: the numbers known']['screen']['whole'])
        for c in self.fx['cases']:
            for r in c['recordings']:
                if r['state'] in dayscreen.NOT_ANALYSED:
                    self.assertIn(r['id'], c['screen']['ids'])
                self.assertEqual(day_of(r['start'], r['tz']), days.dates(c['recordings'])[0]['date'])


if __name__ == '__main__':
    unittest.main()
