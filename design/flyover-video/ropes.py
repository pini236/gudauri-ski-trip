"""The lift ropes in the picture. A 5 cm rope under motion blur comes out dotted at low sample counts: average it along its own line.
Heights follow the same rule as props.Lift (props needs Blender, finishing must not)."""
import numpy as np, cv2, terrain as T
from scipy.spatial import cKDTree
from geo import xy
P = xy([l for l in T.RL['lifts'] if l['name'] == 'New Goodaura'][0]['g'])
LL = float(np.hypot(*(P[1] - P[0]))); E = (P[1] - P[0]) / LL; N = np.array([-E[1], E[0]]); GAUGE = 3.1
_t = np.array([18, 70, 165, 270, 372, 478, 590, 700, 806, 910, 1020, 1120, LL - 60, LL - 16.])
_h = np.where((_t < 30) | (_t > LL - 30), 6.0, 11.5); _h[1] = _h[-2] = 9.5
_z = T.height(*(P[0][:, None] + E[:, None] * _t)) + _h


def line(side, d):
    k = np.clip(np.searchsorted(_t, d) - 1, 0, len(_t) - 2); a, b = _t[k], _t[k + 1]; f = np.clip((d - a) / (b - a), 0, 1)
    z = _z[k] + (_z[k + 1] - _z[k]) * f - 4 * .014 * (b - a) * f * (1 - f)
    return np.column_stack([P[0] + E * d[:, None] + N * GAUGE * side, z])


def clean(im, Z, i, project):
    h, w = Z.shape
    near = cv2.dilate(Z, np.ones((5, 5), np.uint8))                      # no background showing in 5 x 5 px: a chair, a grip, a tower
    d = np.arange(0, LL, .05); im = im.astype(np.float32)
    for side in (-1, 1):
        p = line(side, d); x, y, z, k = project(p, i, w, h); x0, y0, *_ = project(p, i, w, h, 0); x2, y2, *_ = project(p, i, w, h, 2)
        ok = (z > 1.) & (z < 170) & (x > -60) & (x < w + 60) & (y > -60) & (y < h + 60)
        if ok.sum() < 8: continue
        for g in np.split(np.flatnonzero(ok), np.flatnonzero(np.diff(np.flatnonzero(ok)) > 1) + 1):
            if len(g) < 8: continue
            s = np.r_[0, np.cumsum(np.hypot(np.diff(x[g]), np.diff(y[g])))]
            if s[-1] < 12: continue
            u = np.arange(0, s[-1], .5); X, Y, D = (np.interp(u, s, q[g]) for q in (x, y, z))
            tx, ty = np.gradient(X), np.gradient(Y); l = np.hypot(tx, ty) + 1e-9; nx, ny = -ty / l, tx / l
            mv = np.abs((np.interp(u, s, x2[g] - x0[g])) * nx + np.interp(u, s, y2[g] - y0[g]) * ny)
            half = np.clip(mv / 2 + .024 * k / D + 2., 2.5, 45); W = int(half.max()) + 3; v = np.arange(-W, W + 1.)
            mx, my = (X + v[:, None] * nx).astype(np.float32), (Y + v[:, None] * ny).astype(np.float32)
            if mx.shape[1] > 32000: continue
            st = cv2.remap(im, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
            zn = cv2.remap(near, mx, my, cv2.INTER_NEAREST, borderMode=cv2.BORDER_REPLICATE)
            wt = (zn > D * 1.25 + 4).astype(np.float32)                   # background is visible here
            wt = cv2.erode(wt, np.ones((9, 25), np.uint8))
            bl = lambda q: cv2.GaussianBlur(q, (0, 0), sigmaX=24, sigmaY=.35, borderType=cv2.BORDER_REPLICATE)
            ww = bl(wt); sm = bl(st * wt[..., None]) / np.maximum(ww, 1e-3)[..., None]
            al = wt * np.clip(ww * 4, 0, 1) * np.clip(half - np.abs(v)[:, None] + 1, 0, 1) * np.clip((170 - D) / 50, 0, 1)
            # houses behind the rope must not be drawn out along it: leave it alone where the picture beside it is busy
            busy = 0
            for sg in (-1, 1):
                q = cv2.remap(im, (X + sg * (half + 2) * nx).astype(np.float32)[None], (Y + sg * (half + 2) * ny).astype(np.float32)[None], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)[0].mean(-1)[None]
                m1 = cv2.GaussianBlur(q, (0, 0), 24); busy = np.maximum(busy, np.sqrt(np.maximum(cv2.GaussianBlur(q * q, (0, 0), 24) - m1 * m1, 0))[0] / (m1[0] + .05))
            al = al * (1 - np.clip((cv2.GaussianBlur(busy[None].astype(np.float32), (0, 0), 10)[0] - .12) / .14, 0, 1))
            B = np.zeros((h, w), np.uint8); m = (X > -50) & (X < w + 50) & (Y > -50) & (Y < h + 50)
            for a, b, r in zip(X[m][::6], Y[m][::6], half[m][::6]): cv2.circle(B, (int(a), int(b)), int(r) + 3, 1, -1)
            yy, xx = np.nonzero(B)
            if not len(yy): continue
            _, j = cKDTree(np.column_stack([X, Y])).query(np.column_stack([xx, yy]))
            vv = (xx - X[j]) * nx[j] + (yy - Y[j]) * ny[j] + W
            f = lambda q: cv2.remap(q, j.astype(np.float32)[None], vv.astype(np.float32)[None], cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)[0] if len(j) < 32000 else np.concatenate([cv2.remap(q, jj.astype(np.float32)[None], vj.astype(np.float32)[None], cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)[0] for jj, vj in zip(np.array_split(j, len(j) // 30000 + 1), np.array_split(vv, len(j) // 30000 + 1))])
            A = f(al.astype(np.float32))[:, None]; im[yy, xx] = im[yy, xx] * (1 - A) + f(sm.astype(np.float32)) * A
    return im
