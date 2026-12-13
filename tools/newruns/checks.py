"""The accuracy rule 4 checks for one line, in one importable place.

Used by gpx_candidate.py and meant to be imported by the data gate (tools/check-map-data.py):

    import sys; sys.path.insert(0, 'tools/newruns')
    from checks import check_latlon
    result = check_latlon([[lat, lon], ...], expect_len=3000)   # result['ok'], result['checks'], result['profile']

A line passes when it descends continuously (accumulated counter-climb up to CLIMB_MAX against
site/data/terrain.json), starts and ends within STATION_M of a lift station or PISTE_M of a run in
site/data/runs-and-lifts.json, and, when a length is expected, is within LEN_TOL of it.
`exclude` lists the piste names to leave out of the "near a run" test (the line's own key, when the line
is already in the data).
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geo import Terrain, Resort, line_dist, profile, resample

CLIMB_MAX = 10.0     # rule 4: accumulated counter-climb, metres
STATION_M = 200.0    # rule 4: an end within this of a lift station
PISTE_M = 60.0       # rule 4: or within this of a run
LEN_TOL = 0.15       # length against the official one


def check(T, R, xy, expect_len=None, exclude=()):
    """(profile, checks) for a line in site metres, ordered top to bottom."""
    pr = profile(T, xy)
    s_st, e_st = R.near_stations(xy[0], STATION_M), R.near_stations(xy[-1], STATION_M)
    s_pi = [x for x in R.near_pistes(xy[0], PISTE_M) if x[1] not in exclude]
    e_pi = [x for x in R.near_pistes(xy[-1], PISTE_M) if x[1] not in exclude]
    c = {
        'descends': {'ok': pr['climb'] <= CLIMB_MAX, 'counter_climb_m': pr['climb'], 'limit_m': CLIMB_MAX},
        'start': {'ok': bool(s_st or s_pi), 'stations': [f'{n} {w} {d} m' for d, n, w in s_st[:4]],
                  'runs': [f'{n} {d} m' for d, n in s_pi[:4]]},
        'end': {'ok': bool(e_st or e_pi), 'stations': [f'{n} {w} {d} m' for d, n, w in e_st[:4]],
                'runs': [f'{n} {d} m' for d, n in e_pi[:4]]},
    }
    if expect_len:
        off = (pr['len'] - expect_len) / expect_len
        c['length'] = {'ok': abs(off) <= LEN_TOL, 'len_m': pr['len'], 'expected_m': expect_len, 'off_pct': round(off * 100, 1)}
    c['new_share'] = round(R.off_piste_share(xy), 2)  # share farther than 30 m from every run already in the data
    return pr, c


_cache = {}


def check_latlon(g, expect_len=None, exclude=()):
    """The same checks for [[lat, lon], ...]. Returns {'ok', 'profile', 'checks'}."""
    if 'T' not in _cache:
        _cache['T'] = Terrain()
        _cache['R'] = Resort(_cache['T'])
    T, R = _cache['T'], _cache['R']
    pr, c = check(T, R, [T.xy(*p) for p in g], expect_len, exclude)
    return {'ok': all(v['ok'] for v in c.values() if isinstance(v, dict)), 'profile': pr, 'checks': c}
