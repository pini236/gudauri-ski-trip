#!/usr/bin/env python3
"""The shared test values of a descent that only a hole in the recording shows (analyze.py, _hole_descents; README step 11).

    python3 tools/dayrec/gap.py --write    rewrites tools/fixtures/dayrec-gap.json

Everything here is synthetic (mock): real places of the resort, made-up readings. Two kinds of case:
- built by hand: a skier who stands still on both sides of a hole, with exact heights, so a threshold is tested to the metre;
- a day of synth.py (noise, drift, a barometer) from which a range of readings is taken out.
`log` is the raw day file, one string per line. `expected` is what final() gives with holes on. `off` is true where the
result with holes off differs from it (then the hole descent is the only difference; test_gap.py checks that).
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import analyze, build, cases, rawlog, synth  # noqa: E402

OUT = os.path.join(HERE, '..', 'fixtures', 'dayrec-gap.json')
T0 = synth.T0


def pressure(h):
    return 1013.25 * (1 - h / 44330.77) ** (1 / 0.190263)


class Hand:
    """Readings by hand: stand(place, seconds, a=GPS altitude, p=height of the pressure), hole(seconds)."""

    def __init__(self, base):
        self.base, self.t, self.pts = base, T0, []

    def stand(self, xy, secs, a=None, p=None):
        la, lo = self.base.proj.ll(*xy)
        for _ in range(secs):
            self.pts.append({'t': self.t, 'la': round(la, 6), 'lo': round(lo, 6), 'a': a,
                             'p': None if p is None else round(pressure(p), 4), 's': 0.0, 'sa': 0.5, 'ha': 5.0, 'va': 5.0,
                             'b': None, 'm': 0.02})
            self.t += 1000
        return self

    def hole(self, secs):
        """The next reading is secs after the last one."""
        self.t += (secs - 1) * 1000
        return self


def log_of(pts, mode='day'):
    header = {'v': 1, 'tz': 'Asia/Tbilisi', 'resort': 'gudauri', 'device': 'synthetic', 'start': T0, 'mode': mode}
    end = pts[-1]['t'] if pts else T0 + 600000
    return synth.write_log(pts, header, [{'ev': 'start', 't': T0}, {'ev': 'stop', 't': end, 'reason': 'user'}])


def hand_cases(base):
    ln = synth.Day(base, 1).run_line(*cases.G1)
    top, mid, low = ln.at(200)[0], ln.at(900)[0], ln.at(1600)[0]
    new = lambda: Hand(base)
    n = 30

    def one(secs, drop, **src):
        """A hole of secs with a drop, from the sources given: gps, baro."""
        h = new()
        v = lambda x: {'a': x if src.get('gps', True) else None, 'p': x if src.get('baro') else None}
        return h.stand(top, n, **v(2700.0)).hole(secs).stand(low, n, **v(2700.0 - drop))
    yield 'clean hole, 120 m down, pressure', one(300, 120.0, baro=True), 'Five minutes without a reading; the pressure is 120 m lower after it.'
    yield 'clean hole, 120 m down, GPS altitude only', one(300, 120.0), 'The same with no barometer (every iPhone).'
    yield 'drop of 49 m', one(300, 49.0), 'Under the architect\'s 50 m: nothing.'
    yield 'drop of 50 m', one(300, 50.0), 'Exactly 50 m: a descent.'
    yield 'hole of 29 minutes', one(29 * 60, 120.0), 'Under 30 minutes: a descent.'
    yield 'hole of 30 minutes', one(30 * 60, 120.0), 'Not under 30 minutes: nothing.'
    yield 'hole of 31 minutes', one(31 * 60, 120.0), 'Over 30 minutes: nothing.'
    yield 'ten seconds are not a hole', one(10, 120.0), 'gap_s: a hole is more than 10 s.'
    yield 'pressure wins over GPS altitude', \
        new().stand(top, n, a=2700.0, p=2700.0).hole(300).stand(low, n, a=2600.0, p=2670.0), \
        'The GPS altitude says 100 m, the pressure 30 m: the pressure is right, nothing.'
    yield 'pressure on one side only', \
        new().stand(top, 60, a=2700.0, p=2700.0).hole(300).stand(low, n, a=2580.0), \
        'One source for both sides: the GPS altitude, 120 m. No calibrated heights (null).'
    yield 'no height on one side', new().stand(top, n, a=2700.0).hole(300).stand(low, n), 'Nothing to compare: nothing.'
    yield 'up, not down', one(300, -120.0), 'The height after the hole is higher: nothing.'
    yield 'two holes in a row, 120 m each', \
        new().stand(top, n, a=2700.0).hole(300).stand(mid, 40, a=2580.0).hole(240).stand(low, n, a=2460.0), \
        'Every hole is judged alone: two descents, with a stop between them.'
    yield 'two holes in a row, 30 m each', \
        new().stand(top, n, a=2700.0).hole(300).stand(mid, 40, a=2670.0).hole(240).stand(low, n, a=2640.0), \
        'Every hole is judged alone and none has 50 m: nothing, though 60 m in all.'
    yield 'one reading, then the hole', \
        new().stand(top, 1, a=2700.0).hole(300).stand(low, n, a=2580.0), 'The hole starts right after the first reading: a descent.'
    yield 'the hole, then one last reading', \
        new().stand(top, n, a=2700.0).hole(300).stand(low, 1, a=2580.0), 'The hole ends at the last reading: a descent.'
    yield 'no reading before the hole', new().hole(300).stand(low, n, a=2580.0), \
        'Reception came five minutes after the start: no height before it, nothing.'
    def one_at(second, gps=True, baro=False):
        v = lambda x: {'a': x if gps else None, 'p': x if baro else None}
        return new().stand(top, n, **v(2700.0)).hole(300).stand(second, n, **v(2650.0))
    away = lambda m: (top[0] + m, top[1])
    yield 'a 50 m jump at the same spot, GPS altitude only', one_at(top), \
        'An indoor break, then a bad height: nobody moved, so nobody skied. Nothing.'
    yield 'a 50 m jump at the same spot, pressure', one_at(top, baro=True), 'The same rule with a barometer: nothing.'
    yield '149 m away', one_at(away(149)), '50 m down but under the architect\'s 150 m on the ground: nothing.'
    yield '151 m away', one_at(away(151)), '50 m down and over 150 m on the ground: a descent.'
    yield 'no fix at all', new(), 'A recording with no reading: a kept day with no descents.'


def day_cases(base):
    """(name, day builder, seconds taken out as (first, last) functions of the day, options, about)."""
    G = 'Goodaura'

    def ski(d):
        cases.start(d, G).stand(30).ride(G).stand(40).ski(*cases.G1).stand(60)

    def two_rides(d):
        cases.start(d, 'Soliko').stand(30).ride('Soliko').stand(30).ski(*cases.S1).stand(30).ride('Soliko').stand(30)

    def times(d, act):
        return [r['t'] for r in d.rows if r['act'] == act]

    def whole_run(d):
        t = times(d, 'ski')
        return t[0] - 5000, t[-1] + 5000

    def end_of_run(d):
        t = times(d, 'ski')
        return t[len(t) // 2], t[-1] + 5000

    def end_of_run_standing(d):
        t = times(d, 'ski')
        return t[len(t) // 2], t[-1] + 20000

    def start_of_run(d):
        t = times(d, 'ski')
        return t[0] - 5000, t[len(t) // 2]

    def middle_of_run(d):
        t = times(d, 'ski')
        return t[len(t) // 3], t[2 * len(t) // 3]

    def part_of_ride(d):
        t = times(d, 'lift')
        return t[len(t) // 4], t[3 * len(t) // 4]

    def whole_ride(d):
        t = times(d, 'lift')
        return t[0] - 5000, t[-1] + 5000

    def down_and_up_again(d):
        a, b = d.rides[0], d.rides[1]
        return a['t0'] + int((a['t1'] - a['t0']) * .85), b['t0'] + int((b['t1'] - b['t0']) * .15)

    def middle_of_drive(d):
        t = times(d, 'drive')
        return t[len(t) // 3], t[2 * len(t) // 3]
    down = lambda d: d.at(*d.road(*cases.ROAD_DOWN).p[0]).stand(30).drive(d.road(*cases.ROAD_DOWN)).stand(60)
    yield 'a whole run without reception, pressure', ski, whole_run, {}, 'Goodaura up, then the whole run was not recorded: one descent with no name.'
    yield 'a whole run without reception, GPS altitude only', ski, whole_run, {'baro': False}, 'The same without a barometer.'
    yield 'the end of a run without reception', ski, end_of_run, {}, \
        'Skiing into the hole: the recorded descent already goes on to the first readings after it. Nothing is added.'
    yield 'the start of a run without reception', ski, start_of_run, {}, \
        'The first half is in the hole, the second is recorded from its first reading: one descent, named by what was recorded, with the hole as a part of it.'
    yield 'the end of a run without reception, back when standing', ski, end_of_run_standing, {}, \
        'Reception came back after the skier stopped: one descent, named by what was recorded, with the hole as a part of it.'
    yield 'a hole inside a recorded run', ski, middle_of_run, {}, 'Skiing on both sides: one descent, its drop already has the hole. Nothing is added.'
    yield 'a hole in the middle of a lift ride', ski, part_of_ride, {}, 'Up: one ride, nothing is added.'
    yield 'a hole over a whole lift ride', ski, whole_ride, {}, 'Up: nothing is added.'
    yield 'a hole from one ride to the next on the same lift', two_rides, down_and_up_again, {}, \
        'Near the top of the lift before the hole, near its bottom after it: two rides with a descent between them.'
    yield 'a hole inside a drive', down, middle_of_drive, {}, 'A car on both sides: not a descent.'


def result(a, log, holes=True):
    header, pts, events, _ = rawlog.read(log)
    return a.final(header, pts, events, holes=holes)


def fixture(base=None, P=None):
    P = P or build.params()
    base = base or build.load_base(P)
    a = analyze.Analyzer(base, P)
    out = []

    def add(name, about, log):
        fin = result(a, log)
        out.append({'name': name, 'about': about, 'log': log.rstrip('\n').split('\n'),
                    'off': fin != result(a, log, holes=False), 'expected': fin})
    for name, h, about in hand_cases(base):
        add(name, about, log_of(h.pts))
    for name, builder, cut, opts, about in day_cases(base):
        seed = build.seed_of(name)
        d = synth.Day(base, seed)
        builder(d)
        pts = synth.drop_range(synth.sense(base, d, seed + 1, baro=opts.get('baro', True)), *cut(d))
        add(name, about, log_of(pts))
    return {
        'schema': 1,
        'about': 'Test values of a descent that only a hole in the recording shows (tools/dayrec/gap.py, README step 11). All '
                 'synthetic. log: the raw day file, a string per line. expected: the final result, compared by the rules of '
                 'tools/dayrec/compare.py, and also: gap (true only on such a descent), gap_parts (only on a recorded descent that a hole joined; t0, t1, drop_m of each), and top_m and bottom_m both null or '
                 'neither. off: whether the result without the rule differs. same: every case of dayrec-cases.json must give '
                 'exactly the same result with the rule on and off.',
        'analysis': P['analysis'],
        'params': 'tools/fixtures/dayrec-params.json (hole)',
        'same': 'tools/fixtures/dayrec-cases.json',
        'cases': out,
    }


def text(fx=None):
    return json.dumps(fx or fixture(), ensure_ascii=False, separators=(',', ':')).replace('},{"name":', '},\n{"name":') + '\n'


if __name__ == '__main__':
    if sys.argv[1:] != ['--write']:
        sys.exit(__doc__)
    fx = fixture()
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text(fx))
    for c in fx['cases']:
        print('%-52s' % c['name'], c['off'], [(s['type'] + ('*' if s.get('gap') else '+' if s.get('gap_parts') else ''), (s['t1'] - s['t0']) // 1000, s.get('drop_m', s.get('rise_m'))) for s in c['expected']['segments']])
    print(os.path.getsize(OUT), 'bytes')
