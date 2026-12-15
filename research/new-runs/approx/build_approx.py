"""Approximate routes for the 2026/27 runs and lifts that have no measured source yet.

Pini allowed this on 13.12.2026: look at MTA's map pictures to understand where each new run or lift lies,
then draw our OWN coarse line on our terrain model. Nothing from MTA is stored or read here: every corridor
below is written as a ground offset in metres from our own lines and lift stations (site/data), as read by eye
from MTA's viewer. Method, control points and uncertainty: README.md in this folder.

    python3 research/new-runs/approx/build_approx.py            # writes approx-routes.json and .geojson
    python3 research/new-runs/approx/build_approx.py --png      # also the previews (needs numpy and matplotlib)

Read only towards site/data: it never writes there.
"""
import json, math, sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(ROOT / 'tools' / 'newruns'))
from geo import Terrain, line_dist  # noqa: E402
from checks import check_latlon  # noqa: E402

T = Terrain()
D = json.loads((ROOT / 'site' / 'data' / 'runs-and-lifts.json').read_text(encoding='utf-8'))


# ---------- helpers on our own lines (site metres: x east, y south) ----------
def seg(key, i=0):
    p = next(p for p in D['pistes'] if p['key'] == key)
    return np.array([T.xy(*q) for q in p['segs'][i]['g']])


def lift(name):
    l = next(l for l in D['lifts'] if l.get('name') == name)
    g = np.array([T.xy(*q) for q in l['g']])
    return g[::-1] if T.elev_xy(*g[0]) > T.elev_xy(*g[-1]) else g  # bottom to top


def cum(xy):
    return np.r_[0, np.cumsum(np.hypot(*np.diff(xy, axis=0).T))]


def at(xy, s):
    d = cum(xy)
    s = np.clip(np.asarray(s, float), 0, d[-1])
    return np.array([np.interp(s, d, xy[:, 0]), np.interp(s, d, xy[:, 1])]).T


def nearest_s(xy, p):
    d = cum(xy)
    best = (1e9, 0.0)
    for i in range(len(xy) - 1):
        a, b = xy[i], xy[i + 1]
        v = b - a
        L2 = v @ v
        f = 0.0 if L2 == 0 else float(np.clip((p - a) @ v / L2, 0, 1))
        e = float(np.hypot(*(p - (a + f * v))))
        if e < best[0]:
            best = (e, d[i] + f * math.sqrt(L2))
    return best[1]


def cut(xy, s0, s1, step=10):
    return at(xy, np.linspace(s0, s1, max(2, int(abs(s1 - s0) / step) + 1)))


def chaikin(xy, it=2):
    for _ in range(it):
        q = [xy[0]]
        for a, b in zip(xy[:-1], xy[1:]):
            q += [0.75 * a + 0.25 * b, 0.25 * a + 0.75 * b]
        q.append(xy[-1])
        xy = np.array(q)
    return xy


def dp(guide, W=80, step=30, ostep=10, wclimb=60, wsmooth=3, wdev=0.004, fixed=()):
    """Choose the path on OUR terrain inside the corridor: each station of the guide may move sideways up to
    +-W m; dynamic programming keeps the descent (counter-climb costs most), stays smooth and near the guide.
    `fixed` arc ranges keep offset 0 (the parts shared with our existing lines)."""
    d = cum(guide)
    S = np.r_[np.arange(0, d[-1], step), d[-1]]
    P = at(guide, S)
    tg = np.gradient(P, axis=0)
    tg /= np.linalg.norm(tg, axis=1)[:, None]
    N = np.c_[-tg[:, 1], tg[:, 0]]
    O = np.arange(-W, W + 1, ostep)
    pts = P[:, None, :] + O[None, :, None] * N[:, None, :]
    H = np.array([[T.elev_xy(*q) for q in row] for row in pts])
    ok = np.ones(H.shape, bool)
    for i, s in enumerate(S):
        if i in (0, len(S) - 1) or any(a - 1e-6 <= s <= b + 1e-6 for a, b in fixed):
            ok[i] = O == 0
    C = np.full(H.shape, 1e18)
    C[0][ok[0]] = 0
    BK = np.zeros(H.shape, int)
    for i in range(1, len(S)):
        for j in range(len(O)):
            if not ok[i, j]:
                continue
            q = pts[i, j]
            hm = np.array([T.elev_xy(*m) for m in (pts[i - 1] + q) / 2])
            climb = np.maximum(0, hm - H[i - 1]) + np.maximum(0, H[i, j] - hm)
            c = C[i - 1] + wclimb * climb + wsmooth * ((O - O[j]) / ostep) ** 2 + wdev * O[j] ** 2
            k = int(np.argmin(c))
            C[i, j], BK[i, j] = c[k], k
    j = int(np.argmin(C[-1]))
    out = []
    for i in range(len(S) - 1, -1, -1):
        out.append(pts[i, j])
        j = BK[i, j]
    return np.array(out[::-1])


def finish(xy, maxv=40, minstep=30):
    """Smooth (Chaikin) and resample to at most `maxv` evenly spaced vertices."""
    xy = chaikin(xy, 2)
    L = cum(xy)[-1]
    n = int(round(L / max(minstep, L / (maxv - 1)))) + 1
    return at(xy, np.linspace(0, L, n))


def ll(xy):
    return [[round(a, 6), round(b, 6)] for a, b in (T.latlon(*p) for p in xy)]


def axis_frame(top, bottom):
    """Unit vector top->bottom and the unit vector to the east of it."""
    ax = bottom - top
    L = float(np.linalg.norm(ax))
    ax = ax / L
    e = np.array([ax[1], -ax[0]])
    return ax, (e if e[0] > 0 else -e), L


# ---------- the routes ----------
def tatra3():
    """Between our Tatra 1 (west) and Tatra 2 (east): shares their top from the hub and their bottom to the
    Shino bottom station. In MTA's viewer the middle line sits about 0.4 of the way from Tatra 1 to Tatra 2."""
    t1, t2 = seg('Tatra 1'), seg('Tatra 2')
    split, junc = t1[9], t1[25]          # where our Tatra 1 and 2 part and meet again (shared top and bottom)
    s1a, s1b = nearest_s(t1, split), nearest_s(t1, junc)
    s2a, s2b = nearest_s(t2, split), nearest_s(t2, junc)
    u = np.linspace(0, 1, 120)
    A, B = at(t1, s1a + u * (s1b - s1a)), at(t2, s2a + u * (s2b - s2a))
    f = 0.4 * np.clip(u / 0.15, 0, 1)  # leaves Tatra 1 over the first 15 %, then 0.4 of the gap
    mid = A + f[:, None] * (B - A)
    top, bot = cut(t1, 0, s1a), cut(t1, s1b, cum(t1)[-1])
    guide = np.vstack([top, mid[1:], bot[1:]])
    L1, L2 = cum(top)[-1], cum(np.vstack([top, mid[1:]]))[-1]
    line = finish(dp(guide, W=70, fixed=[(0, L1), (L2, 1e9)]))
    return line, {'sharedTopM': round(L1), 'sharedBottomM': round(cum(t1)[-1] - s1b)}


KOBI_NODE = (42.51555, 44.49335)   # where our Kobi already branches (segment 1259783835), about 0.21 down the gondola


def kobi_variant(profile, t_rejoin):
    """A variant of our Kobi: same top station, leaves our Kobi at its branch node, runs at the given
    (fraction down the gondola, metres east of the gondola) points, rejoins our Kobi and ends at the bottom station."""
    k = seg('Kobi', 0)
    g = lift('Kobi')
    gt = g[-1]
    ax, east, Lg = axis_frame(g[-1], g[0])
    node = np.array(T.xy(*KOBI_NODE))
    sn = nearest_s(k, node)
    S = cum(k)
    ts = np.array([((p - gt) @ ax) / Lg for p in at(k, S)])
    sj = float(np.interp(t_rejoin, ts, S))
    pts = [at(k, [sn])[0]] + [gt + t * Lg * ax + o * east for t, o in profile] + [at(k, [sj])[0]]
    midg = chaikin(np.array(pts), 3)
    top, bot = cut(k, 0, sn), cut(k, sj, S[-1])
    guide = np.vstack([top, midg[1:], bot[1:]])
    L1, L2 = cum(top)[-1], cum(np.vstack([top, midg[1:]]))[-1]
    line = finish(dp(guide, W=80, fixed=[(0, L1), (L2, 1e9)]))
    return line, {'sharedTopM': round(L1), 'sharedBottomM': round(S[-1] - sj)}


def new_goodaura3():
    """Along the New Goodaura chair, from its top to its bottom in the village; west of the chair in the middle
    (up to about 65 m), crossing to its east side just above the bottom."""
    g = lift('New Goodaura')
    gb, gt = g[0], g[-1]
    ax, east, Lg = axis_frame(gt, gb)
    prof = [(0.15, -33), (0.3, -33), (0.4, -51), (0.5, -67), (0.6, -51), (0.7, -21), (0.8, 18), (0.9, 33)]  # metres east (+) / west (-)
    pts = [gt] + [gt + t * Lg * ax + o * east for t, o in prof] + [gb]
    line = finish(dp(chaikin(np.array(pts), 3), W=60), maxv=30)
    return line, {}


def tatra_tbar():
    """The new 600 m T-bar west of the hub ('No Name' drag lift on MTA's map): along the green area just north of
    the shared top of our Tatra 1 and 2, bottom to the west, top about 130 m west of the hub. Straight line."""
    t1 = seg('Tatra 1')
    hub = lift('Shino')[-1]
    s_top = nearest_s(t1, hub) + 130

    def north40(s):
        a, b = at(t1, [s - 5])[0], at(t1, [s + 5])[0]
        v = (b - a) / np.linalg.norm(b - a)
        n = np.array([v[1], -v[0]])
        return at(t1, [s])[0] + 40 * (n if n[1] < 0 else -n)

    top, far = north40(s_top), north40(s_top + 600)
    bottom = top + 600 * (far - top) / np.linalg.norm(far - top)
    return np.array([bottom, top]), {}


def snowpark_tbar():
    """MTA lists SNOW PARK as a drag lift and draws it on the same line as our old Snow Park chair (kept on the map
    by Pini's rule). The approximate line is that line, bottom to top."""
    return lift('Snow Park'), {}


def covered_carpet():
    """The 200 m covered carpet, rising to the north-north-east (bearing 23 degrees).
    15.12.2026 (docs/handoff/2026-12-15-new-items-vs-mta/REPORT.md): MTA's map draws it higher than first read,
    between our Firni gondola and our Snow Park line; registered to our ground its middle is about 143 m east and
    407 m north of the hub (the first reading, 80 to 280 m north of the hub, was about 250 m short). Centred there."""
    hub = lift('Shino')[-1]
    b = math.radians(23)
    dv = np.array([math.sin(b), -math.cos(b)])
    c = hub + np.array([143.0, -407.0])  # site metres: x east, y south
    return np.array([c - 100 * dv, c + 100 * dv]), {}


ROUTES = [
    # id, name, colour, kind, builder, MTA length, uncertainty m, confidence, start, end, method, notes
    ('tatra-3', 'Tatra 3', 'blue', 'run', tatra3, 3000, 80, 'medium',
     'Goodaura/Shino/Firni hub (shared start of Tatra 1 and 2)', 'Shino bottom station (shared end of Tatra 1 and 2)',
     'MTA viewer: middle of three Tatra lines, about 0.4 of the way from Tatra 1 to Tatra 2; '
     'blend of our Tatra 1 and 2, path chosen on our terrain',
     'The shared top (hub to the split) and bottom (junction to the Shino bottom) are our Tatra 1 line exactly.'),
    ('kobi-3', 'Kobi 3', 'blue', 'run', lambda: kobi_variant([(0.44, 65), (0.55, 80), (0.66, 125), (0.77, 110), (0.86, 95)], 0.91),
     3000, 150, 'low', 'Kobi gondola top station', 'Kobi gondola bottom station',
     "MTA viewer inset: leaves Kobi about a quarter of the way down, east of the gondola, between the gondola and "
     "Kobi; rejoins Kobi above the bottom; path on our terrain",
     'Drawn from the top station to the bottom station; the top and bottom parts are our Kobi line. '
     "MTA's 3,000 m does not fit the corridor the picture shows (ours is about 2,330 m): one of the two is wrong."),
    ('kobi-2', 'Kobi 2', 'blue', 'run', lambda: kobi_variant([(0.44, 150), (0.55, 195), (0.66, 275), (0.77, 240), (0.88, 110)], 0.93),
     2345, 150, 'low', 'Kobi gondola top station', 'Kobi gondola bottom station',
     "MTA viewer inset: leaves Kobi at the same point as Kobi 3, swings farthest east of the three, rejoins Kobi "
     "near the bottom; path on our terrain",
     "Our existing piste 'Kobi' is NOT Kobi 2: in MTA's inset 'Kobi' and 'Kobi 2' are two separate lines and our "
     "Kobi's shape (close to the gondola at the top, swinging east in the middle) is MTA's 'Kobi'. "
     'The top and bottom parts of this line are our Kobi line.'),
    ('new-goodaura-3', 'New Goodaura 3', 'blue', 'run', new_goodaura3, None, 70, 'medium',
     'New Goodaura chair top station', 'New Goodaura chair bottom station (village, by the Goodaura gondola base)',
     'MTA viewer: night-lit and snowmaking line along the New Goodaura chair from its top to the village; '
     'offsets from the chair line, path on our terrain',
     'No MTA length is published for this run. Night lighting and snowmaking per MTA\'s inventory flags.'),
    ('tbar-tatra', 'T-bar (Tatra)', None, 'lift', tatra_tbar, 600, 150, 'low',
     'bottom: west, above the Tatra 1 and 2 split', 'top: about 130 m west of the hub',
     "MTA viewer: 'No Name' drag lift along the green area just north of the shared top of Tatra 1 and 2; "
     'length from MTA\'s catalogue; straight line',
     'Identity inferred (research REPORT section 3: catalogue `Tatra` drag lift, 600 m). Our terrain gives about '
     '80 m of rise; the catalogue says 139 m, so the bottom may lie lower to the west.'),
    ('tbar-snowpark', 'T-bar (Snow Park)', None, 'lift', snowpark_tbar, 800, 60, 'medium',
     'hub, the old Snow Park chair bottom', 'the old Snow Park chair top',
     "MTA viewer: the SNOW PARK drag lift is drawn on the same line as our old Snow Park chair",
     'Same geometry as the old chair (840 m, catalogue 800 m). Pini\'s rule keeps the old chair as it is until '
     'its removal is seen; this entry only records that the new T-bar uses that line.'),
    ('carpet-covered', 'Covered carpet', None, 'lift', covered_carpet, 200, 100, 'low',
     'about 330 m north of the hub, between the Firni gondola and the Snow Park line', '200 m further north-north-east',
     "MTA viewer: 'No Name' magic carpet north of the hub, between the Firni gondola and the Snow Park line "
     '(position re-measured 15.12.2026); length from MTA\'s news and catalogue; straight line',
     'Could equally be drawn as a zone (beginner area) of about 100 m radius around the line.'),
]


def main(png=False):
    out = []
    feats = []
    lines = {}
    for rid, name, color, kind, fn, mta, unc, conf, start, end, method, notes in ROUTES:
        xy, extra = fn()
        g = ll(xy)
        lines[rid] = g
        if kind == 'run':
            r = check_latlon(g, expect_len=mta)
            c = r['checks']
            checks = {'counterClimbM': c['descends']['counter_climb_m'], 'endsOk': bool(c['start']['ok'] and c['end']['ok']),
                      'lenWithin15pct': (bool(c['length']['ok']) if 'length' in c else None),
                      'descends': bool(c['descends']['ok']), 'newShare': c['new_share'],
                      'startNear': c['start']['stations'][:2] + c['start']['runs'][:2],
                      'endNear': c['end']['stations'][:2] + c['end']['runs'][:2]}
            pr = r['profile']
        else:
            h0, h1 = T.elev(*g[0]), T.elev(*g[-1])
            pr = {'len': round(sum(math.hypot(*(np.subtract(T.xy(*g[i + 1]), T.xy(*g[i])))) for i in range(len(g) - 1))),
                  'bottom': round(h0), 'top': round(h1)}
            checks = {'counterClimbM': None, 'endsOk': None,
                      'lenWithin15pct': (abs(pr['len'] - mta) / mta <= 0.15) if mta else None,
                      'riseM': round(h1 - h0)}
        rec = {'id': rid, 'name': name, 'color': color, 'kind': kind, 'line': g, 'lenM': pr['len'], 'mtaLenM': mta,
               'topM': pr.get('top'), 'bottomM': pr.get('bottom'),
               'uncertaintyM': unc, 'confidence': conf, 'start': start, 'end': end, 'checks': checks,
               'method': method, 'notes': notes}
        rec.update(extra)
        out.append(rec)
        feats.append({'type': 'Feature', 'properties': {k: v for k, v in rec.items() if k != 'line'},
                      'geometry': {'type': 'LineString', 'coordinates': [[b, a] for a, b in g]}})
    doc = {'schema': 1, 'kind': 'approx',
           'note': 'APPROXIMATE routes, not measured. Our own coarse lines chosen on our terrain model inside the corridor '
                   "understood from MTA's map viewer (looked at, never traced or stored), with Pini's approval of "
                   '13.12.2026. To be shown only with a visibly different "approximate route" look, and replaced by a '
                   'measured line (GPS recording or OSM) as soon as one exists. Coordinates are [lat, lon]. Not in site/data.',
           'generated': '2026-12-13', 'routes': out}
    (HERE / 'approx-routes.json').write_text(json.dumps(doc, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    (HERE / 'approx-routes.geojson').write_text(json.dumps({'type': 'FeatureCollection', 'features': feats},
                                                           ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    for r in out:
        print(f"{r['id']:15s} {r['lenM']:5d} m  MTA {r['mtaLenM']}  +-{r['uncertaintyM']} m  {r['confidence']:6s} {r['checks']}")
    if png:
        previews(out)


def previews(routes):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    H = np.array(T.H, float).reshape(T.ny, T.nx)
    gy, gx = np.gradient(H, T.sy, T.sx)
    slope, aspect = np.arctan(np.hypot(gx, gy)), np.arctan2(-gx, gy)
    az, alt = math.radians(315), math.radians(45)
    hs = math.sin(alt) * np.cos(slope) + math.cos(alt) * np.sin(slope) * np.cos(az - aspect)
    X, Y = np.linspace(T.x0, T.x1, T.nx), np.linspace(T.y0, T.y1, T.ny)
    COL = {'green': '#2e9d4a', 'blue': '#2a5bd7', 'red': '#d33', 'black': '#111'}

    def base(ax, box, label=True):
        ax.imshow(hs, cmap='gray', extent=[T.x0, T.x1, T.y1, T.y0], vmin=-0.2, vmax=1.1, alpha=0.8)
        cs = ax.contour(X, Y, H, levels=range(1800, 3400, 50), colors='#8a6d3b', linewidths=0.35, alpha=0.6)
        ax.clabel(cs, levels=range(2000, 3400, 200), fontsize=5, fmt='%d')
        for p in D['pistes']:
            for s in p['segs']:
                xy = np.array([T.xy(*q) for q in s['g']])
                ax.plot(xy[:, 0], xy[:, 1], color=COL.get(p['color'], 'k'), lw=1.3, alpha=0.75)
            if label and p.get('name'):
                s = max(p['segs'], key=lambda s: len(s['g']))
                x, y = T.xy(*s['g'][len(s['g']) // 2])
                ax.text(x, y, p['name'], fontsize=6, color=COL.get(p['color'], 'k'), clip_on=True)
        for l in D['lifts']:
            xy = np.array([T.xy(*q) for q in l['g']])
            ax.plot(xy[:, 0], xy[:, 1], color='k', lw=0.9, ls='--')
            ax.plot(xy[[0, -1], 0], xy[[0, -1], 1], 'ks', ms=2.5)
            if label and l.get('name'):
                ax.text(*xy[-1], l['name'], fontsize=6, clip_on=True)
        (la0, la1, lo0, lo1) = box
        x0, y0 = T.xy(la1, lo0)
        x1, y1 = T.xy(la0, lo1)
        ax.set_xlim(x0, x1)
        ax.set_ylim(y1, y0)
        ax.set_aspect('equal')
        ax.set_xticks([])
        ax.set_yticks([])

    def draw_route(ax, r, big=True):
        xy = np.array([T.xy(*q) for q in r['line']])
        col = '#e6007e' if r['kind'] == 'run' else '#ff7a00'
        ax.plot(xy[:, 0], xy[:, 1], color='white', lw=5 if big else 4, alpha=0.8)
        ax.plot(xy[:, 0], xy[:, 1], color=col, lw=2.4 if big else 2, ls=(0, (4, 2)))
        if big:
            ax.plot(xy[:, 0], xy[:, 1], 'o', color=col, ms=2.5)
        ax.text(*xy[len(xy) // 2], ' ' + r['name'] + ' (approx.)', fontsize=8 if big else 7, color=col, weight='bold', clip_on=True)

    def box_of(r, pad=450):
        xy = np.array([T.xy(*q) for q in r['line']])
        (x0, y0), (x1, y1) = xy.min(0) - pad, xy.max(0) + pad
        la0, lo0 = T.latlon(x0, y1)
        la1, lo1 = T.latlon(x1, y0)
        return (la0, la1, lo0, lo1)

    for r in routes:
        fig, ax = plt.subplots(figsize=(8, 9))
        base(ax, box_of(r))
        draw_route(ax, r)
        ax.set_title(f"{r['name']}: APPROXIMATE, {r['lenM']} m, +-{r['uncertaintyM']} m, {r['confidence']}\n"
                     'our hillshade, contours (50 m) and runs; dashed pink/orange = approximate line', fontsize=9)
        fig.savefig(HERE / f"preview-{r['id']}.png", dpi=90, bbox_inches='tight')
        plt.close(fig)
    fig, axs = plt.subplots(1, 2, figsize=(16, 11), gridspec_kw={'width_ratios': [1.35, 0.65]})
    base(axs[0], (42.466, 42.500, 44.474, 44.512))
    base(axs[1], (42.505, 42.536, 44.484, 44.502))
    for ax in axs:
        for r in routes:
            draw_route(ax, r, big=False)
    axs[0].set_title('Gudauri side: approximate 2026/27 routes (dashed) over our runs and lifts', fontsize=10)
    axs[1].set_title('Kobi side (north up; top station at the bottom)', fontsize=10)
    fig.suptitle('Our data only (terrain.json, runs-and-lifts.json); nothing from MTA is drawn here', fontsize=10)
    fig.savefig(HERE / 'overview.png', dpi=85, bbox_inches='tight')
    plt.close(fig)


if __name__ == '__main__':
    main(png='--png' in sys.argv)
