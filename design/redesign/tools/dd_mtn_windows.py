"""Renders the mountain pictures of boards DD98 to DD106 (assets/dd/mtn-*.jpg): the iPhone's own frame rule (MyDaysRules.frame, 25% margin,
never under the covering scale) on our painted mountain, with the sample day's descents that the front picture can see (the one on
the Kobi side is behind the ridge). Usage: python3 dd_mtn_windows.py <out dir>, then screenshot each div of mtn.html at scale 2.5.
Prints where the top speed is in each window. Importing md_boards writes old boards into canvas2/project: remove those untracked files."""
import sys, io, contextlib, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
with contextlib.redirect_stdout(io.StringIO()):
    import md_boards as M
D, P, VH = M.D, M.P, M.VH
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets') + '/'
DAY = ['#CFC2F4', '#A98BEE', '#7C4FE0', '#B02FC4', '#E0246E']; NIGHT = ['#5B46A8', '#8A6BE6', '#B99CFF', '#F3A6F0', '#FFF2FA']
F = ''.join('<path d="%s"/>' % P.pathd(ch) for p in P.PISTES for sg in p['segs'] for ch in P.chunks(*P.project(VH, sg)[:3]))
DS = M.DESC; FRONT = DS[:5] + DS[6:]
SETS = dict(all=FRONT, first=DS[:5], bare=[])
W, H = 370, 462; out = ''
for k, ds in SETS.items():
    for mode in ('day', 'night'):
        cover = max(W / VH['W'], H / VH['H'])
        if ds:
            pts = np.array([M.ll_of(t) for d in ds for t in np.linspace(d['t0'], d['t1'], 60)]); (x0, y0), (x1, y1) = pts.min(0), pts.max(0)
            sc = max(cover, min(W / ((x1 - x0) * 1.5), H / ((y1 - y0) * 1.5)))
            ox = min(max(W / 2 - (x0 + x1) / 2 * sc, W - VH['W'] * sc), 0); oy = min(max(H / 2 - (y0 + y1) / 2 * sc, H - VH['H'] * sc), 0)
        else: sc = cover; ox, oy = (W - VH['W'] * sc) / 2, (H - VH['H'] * sc) / 2
        s = '<g stroke="#fff" stroke-opacity=".38" stroke-width="%.2f">%s</g>' % (1.1 / sc, F) if ds else ''
        cs = seg = ''
        for d in ds:
            n = 90; q = [M.ll_of(z) for z in np.linspace(d['t0'], d['t1'], n)]
            cs += '<path stroke="%s" stroke-width="%.2f" d="M%s"/>' % ('#fff' if mode == 'day' else '#050A16', 4.8 / sc, 'L'.join('%.1f %.1f' % tuple(z) for z in q))
            a, b = D.idx(d['t0'], d['t1'])
            for i in range(n - 1):
                v = float(np.mean(D.KMH[a + (b - a) * i // n:max(a + (b - a) * (i + 1) // n, a + (b - a) * i // n + 1)]))
                seg += '<path stroke="%s" stroke-width="%.2f" d="M%.1f %.1fL%.1f %.1f"/>' % ((DAY if mode == 'day' else NIGHT)[D.band(v)], 3 / sc, *q[i], *q[i + 1])
        if ds and mode == 'day':
            i = max((i for d in ds for i in range(*D.idx(d['t0'], d['t1']))), key=lambda i: D.KMH[i]); m = M.ll_of(D.T[i] if hasattr(D, 'T') else i)
            print(k, 'scale %.2f' % sc, 'top speed at %.0f, %.0f' % (ox + m[0] * sc, oy + m[1] * sc), float(D.KMH[i]))
        if ds and mode == 'day': print(k, 'lines y %.0f to %.0f, x %.0f to %.0f' % (oy + y0 * sc, oy + y1 * sc, ox + x0 * sc, ox + x1 * sc))
        out += '<div id="%s-%s" style="width:%dpx;height:%dpx;overflow:hidden;margin:4px"><svg width="%d" height="%d" viewBox="%.2f %.2f %.2f %.2f" fill="none" stroke-linecap="round"><image href="file://%spk-hero-%s.jpg" x="0" y="0" width="%d" height="%d"/>%s</svg></div>' % (
            k, mode, W, H, W, H, -ox / sc, -oy / sc, W / sc, H / sc, A, 'noon' if mode == 'day' else 'night', VH['W'], VH['H'], s + cs + seg)
open(sys.argv[1] + '/mtn.html', 'w').write('<body style="margin:0;display:flex;flex-wrap:wrap;width:800px">' + out)
