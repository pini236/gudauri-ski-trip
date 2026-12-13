#!/usr/bin/env python3
"""Tests for the new-runs tools. Run: python3 tools/newruns/test_newruns.py

The GPX here is SYNTHETIC TEST DATA: a made-up day built from lines that are already in
site/data/runs-and-lifts.json (a ride up the Shino chair, a stop, a descent of Tatra 2 with GPS noise,
a second ride and a descent of Tatra 1). It is written to a temporary folder and never enters the
shipped data. It proves the tool's logic, not the position of any new run.
"""
import json, math, random, sys, tempfile, unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geo import Terrain, Resort, length, profile, resample, line_dist
import gpx_candidate as gc

T = Terrain()
R = Resort(T)


def walk(xy, speed, t0, noise=0.0, rnd=None):
    """Points every second along a line at a speed, with optional noise."""
    out, t = [], t0
    for p in resample(xy, speed):
        q = (p[0] + (rnd.gauss(0, noise) if noise else 0), p[1] + (rnd.gauss(0, noise) if noise else 0))
        out.append((q, t))
        t += timedelta(seconds=1)
    return out, t


def synthetic_day(path, with_time=True):
    rnd = random.Random(7)
    shino = next(l for l in R.lifts if l['name'] == 'Shino')
    t2 = max(R.piste('Tatra 2'), key=length)
    t1 = max(R.piste('Tatra 1'), key=length)
    up = [shino['bottom'], shino['top']]
    t = datetime(2026, 12, 21, 8, 0, tzinfo=timezone.utc)
    pts = []
    a, t = walk(up, 5.0, t); pts += a                                   # lift ride
    pts += [((up[1][0] + rnd.gauss(0, 1), up[1][1] + rnd.gauss(0, 1)), t + timedelta(seconds=i)) for i in range(120)]  # standing
    t += timedelta(seconds=120)
    a, t = walk([up[1]] + t2, 9.0, t, 3.0, rnd); pts += a                # descent of Tatra 2
    a, t = walk(up, 5.0, t); pts += a                                   # second ride
    a, t = walk([up[1]] + t1, 11.0, t, 3.0, rnd); pts += a               # descent of Tatra 1
    rows = []
    for (x, y), tt in pts:
        la, lo = T.latlon(x, y)
        tm = f'<time>{tt.strftime("%Y-%m-%dT%H:%M:%SZ")}</time>' if with_time else ''
        rows.append(f'<trkpt lat="{la:.7f}" lon="{lo:.7f}">{tm}</trkpt>')
    Path(path).write_text('<?xml version="1.0"?><gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1"><trk>'
                          '<name>SYNTHETIC TEST DATA</name><trkseg>' + ''.join(rows) + '</trkseg></trk></gpx>')
    return t2, t1


class Geo(unittest.TestCase):
    def test_projection_round_trip(self):
        la, lo = T.latlon(*T.xy(42.4925, 44.4942))
        self.assertAlmostEqual(la, 42.4925, 6)
        self.assertAlmostEqual(lo, 44.4942, 6)

    def test_known_run_passes_rule_4(self):
        t2 = max(R.piste('Tatra 2'), key=length)
        pr, c = gc.check(T, R, t2, 2649)   # MTA's length for Tatra 2
        self.assertTrue(c['descends']['ok'] and c['start']['ok'] and c['end']['ok'] and c['length']['ok'], c)
        self.assertEqual(c['new_share'], 0.0)

    def test_importable_check(self):
        import checks
        g = [list(T.latlon(*p)) for p in max(R.piste('Tatra 2'), key=length)]
        self.assertTrue(checks.check_latlon(g, 2649)['ok'])
        self.assertFalse(checks.check_latlon(g[::-1])['ok'])

    def test_uphill_line_fails(self):
        t2 = max(R.piste('Tatra 2'), key=length)
        _, c = gc.check(T, R, t2[::-1])
        self.assertFalse(c['descends']['ok'])


class Gpx(unittest.TestCase):
    def test_day_gives_two_descents_and_no_lift(self):
        with tempfile.TemporaryDirectory() as d:
            t2, t1 = synthetic_day(Path(d) / 'synthetic.gpx')
            cands, out = gc.build(Path(d) / 'synthetic.gpx', 'Tatra 2 (test)', 2649, T=T, R=R)
            self.assertEqual(len(out), 2, [o['profile'] for o in out])
            best = out[0]
            self.assertTrue(best['pass'], best['checks'])
            self.assertLess(abs(best['profile']['len'] - profile(T, t2)['len']) / profile(T, t2)['len'], 0.04)
            # the kept line stays on the run it was made from (noise 3 m), i.e. the lift ride is gone
            far = max(line_dist(p, t2) for p in cands[0]['xy'][1:])
            self.assertLess(far, 40)
            self.assertEqual(best['research']['conf'], 'low')
            self.assertEqual(best['research']['gps'], 1)
            # every candidate runs downhill
            for o in out:
                self.assertGreater(o['profile']['drop'], 400)
            gc.preview(T, R, cands, Path(d) / 'p.svg', 'test')
            self.assertIn('<svg', (Path(d) / 'p.svg').read_text())

    def test_no_times_is_flagged(self):
        with tempfile.TemporaryDirectory() as d:
            synthetic_day(Path(d) / 's.gpx', with_time=False)
            cands, out = gc.build(Path(d) / 's.gpx', 'x', T=T, R=R)
            self.assertTrue(all(not c['timed'] for c in cands))
            # a lift ride and two runs in one untimed line cannot pass the descent check
            self.assertFalse(out[0]['pass'])
            self.assertIn('Times missing', out[0]['research']['notes'])

    def test_data_untouched(self):
        d = json.loads((Path(__file__).resolve().parents[2] / 'site/data/runs-and-lifts.json').read_text())
        self.assertFalse(any('test' in (p.get('name') or '').lower() for p in d['pistes']))


if __name__ == '__main__':
    unittest.main(verbosity=1)
