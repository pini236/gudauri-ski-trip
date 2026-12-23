"""The whole performance in one file: camera, skier, everybody else. Picture, finishing and sound read track.npz."""
import numpy as np, sys
from scipy.interpolate import CubicHermiteSpline, CubicSpline
from scipy.ndimage import gaussian_filter1d
from lib import ss, unit, vnoise
import terrain as T
from geo import xy
FPS, DUR = 24, 20.
NF = int(FPS * DUR)
T0, T1 = 4.6, 15.0                               # chase from, to
V, TURN, U0 = 20.5, 3.0, 2.1                      # m/s, seconds per pair of turns, metres to each side
S0 = 1036 - V * (12.2 - T0)                       # reaches the chairlift at 12.2 s
W = 2 * np.pi / TURN


def run_xyz(s, u):
    s = np.clip(s, 0, len(T.S) - 1.001)
    f = lambda a: np.interp(s, T.S, a)
    x, y = f(T.RX) - f(T.TY) * u, f(T.RY) + f(T.TX) * u
    return np.stack([x, y, T.height(x, y)], -1)


def ski_su(t):
    return S0 + V * (t - T0), U0 * np.sin(W * t)


def skier(t):
    s, u = ski_su(t)
    p = run_xyz(s, u)
    q = run_xyz(*ski_su(t + .04))
    f = unit(q - p)
    x, y = p[..., 0], p[..., 1]
    e = 1.2
    n = unit(np.stack([T.height(x - e, y) - T.height(x + e, y), T.height(x, y - e) - T.height(x, y + e), np.full_like(x, 2 * e)], -1))
    n = unit(n - (n * f).sum(-1, keepdims=True) * f)
    return p, f, n, (W * t + np.pi) % (2 * np.pi)


def bake():
    dt = 1 / FPS / 8                              # fine time line, then sampled
    t = np.arange(-1, DUR + 1, dt)
    ps, fs, ns, _ = skier(t)
    # --- chase camera
    s, _ = ski_su(t)
    u = U0 * .55 * np.sin(W * (t - .42))
    back = 5.0 + .8 * np.sin(t * .8)
    c = run_xyz(s - back, u)
    c[:, 2] = gaussian_filter1d(c[:, 2], .12 / dt) + 1.75 + .25 * np.sin(t * 1.1 + 1)
    for k in range(3):
        c[:, k] += .05 * vnoise(t * 1.7, t * 0 + k, 5) + .015 * vnoise(t * 6, t * 0 + k, 6)
    c = gaussian_filter1d(c, .05 / dt, axis=0)
    look = unit(ps + fs * 5 + [0, 0, .95] - c)
    vel = np.gradient(c, dt, axis=0)
    i0, i1 = np.searchsorted(t, T0), np.searchsorted(t, T1)
    # --- the dive in and the climb out: a fixed curve, travelled with a smooth speed
    vil = np.array([*xy([42.4700, 44.4913]), 2150.])

    def along(pts, d):
        q = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
        cs = CubicSpline(q, pts, bc_type=((1, unit(pts[1] - pts[0])), (1, unit(pts[-1] - pts[-2]))))
        x = np.linspace(0, q[-1], 6000); c_ = cs(x)
        a_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c_, axis=0), axis=1))])
        return np.stack([np.interp(d, a_, c_[:, k]) for k in range(3)], -1), a_[-1]
    v0 = np.linalg.norm(vel[i0]); v1 = np.linalg.norm(vel[i1])
    sp = v0 + 46 * ss(T0, 2.9, t) - 34 * ss(2.2, .1, t)          # metres per second on the way in
    din = np.cumsum(sp[::-1])[::-1] * dt; din = din - din[i0]
    h0, h1 = unit(vel[i0]), unit(vel[i1])
    lf = xy([l for l in T.RL['lifts'] if l['name'] == 'New Goodaura'][0]['g'])            # beside the chairs, over the rope, down to the skier
    e_ = unit(lf[0] - lf[1]); east = np.array([-e_[1], e_[0]])
    qd = np.arange(0, 1200, 5.); gl = gaussian_filter1d(T.height(*(lf[1] + e_ * qd[:, None]).T), 9)

    def by(d, e, dz):
        return [*(lf[1] + e_ * d + east * e), float(np.interp(d, qd, gl)) + 10.8 + dz]
    A = np.array([by(d, e, dz) for d, e, dz in ((440, 9.0, -1.9), (490, 9.0, -1.9), (545, 8.8, -1.6), (590, 7.0, .8), (622, -2, 5.2), (655, -22, 4.5))]
                 + [list(c[i0] - h0 * 52 + [0, 0, 11.]), list(c[i0] - h0 * 18 + [0, 0, 2.2]), list(c[i0] - h0 * 2), list(c[i0])])
    _, La = along(A, np.zeros(1))
    dive, _ = along(A, np.clip(La - din, 0, La))
    so = v1 + (82 - v1) * ss(T1, T1 + 2.6, t) - 50 * ss(T1 + 2.4, DUR + .5, t)
    do = np.cumsum(so) * dt; do = do - do[i1]
    Bp = np.array([c[i1], c[i1] + h1 * 2, c[i1] + h1 * 22 + [0, 0, 4], c[i1] + h1 * 70 + [0, 0, 20], [-150, -4200, 2222.], [-215, -4310, 2236.], [-300, -4450, 2240.]])
    out, _ = along(Bp, np.clip(do, 0, None))
    eye = np.where((t < T0)[:, None], dive, np.where((t > T1)[:, None], out, c))
    # --- where it looks
    lv = unit(vil - eye)
    sky = unit(np.array([-.50, -.86, -.13]))
    w = ss(2.0, 4.4, t)[:, None]
    ls = unit(ps + fs * 5 + [0, 0, .95] - eye)
    L = unit(lv + [0, 0, .10]) * (1 - w) + ls * w
    w2 = ss(T1 - .5, T1 + 1.9, t)[:, None]
    L = L * (1 - w2) + unit(sky) * w2
    L = unit(gaussian_filter1d(unit(L), .10 / dt, axis=0))
    side = unit(np.cross(L, [0, 0, 1.]))
    yaw = np.unwrap(np.arctan2(L[:, 1], L[:, 0]))
    roll = -np.clip(gaussian_filter1d(np.gradient(yaw, dt), .22 / dt) * .32, -.30, .30)
    roll += .10 * np.cos(W * (t - .3)) * (ss(T0 - .5, T0 + 1, t) - ss(T1 - .8, T1, t)) + .012 * vnoise(t * 1.3, t * 0, 9)
    up = np.cross(side, L)
    r = side * np.cos(roll)[:, None] + up * np.sin(roll)[:, None]
    up = np.cross(r, L)
    # sample three shutter moments, 180 degree shutter
    f = np.arange(NF)
    ts = f[:, None] / FPS + np.array([-.25, 0, .25]) / FPS
    g = lambda a: np.stack([np.interp(ts, t, a[:, k]) for k in range(3)], -1)
    out = dict(t=ts, eye=g(eye), look=unit(g(L)), up=unit(g(up)))
    p, fw, n, ph = skier(ts)
    ground = T.height(out['eye'][:, 1, 0], out['eye'][:, 1, 1])
    v = np.linalg.norm(np.gradient(out['eye'][:, 1], axis=0), axis=1) * FPS
    out.update(sk=p, sf=fw, sn=n, phase=ph[:, 1], speed=v, clear=out['eye'][:, 1, 2] - ground)
    np.savez(T.D + '/track.npz', **out)
    print('dive length %.0f of %.0f, start' % (din[np.searchsorted(t, 0)], La), out['eye'][0, 1].round(), 'east', east)
    print('clearance min %.2f' % out['clear'].min(), 'speed', [int(v[int(q * FPS)]) for q in np.arange(0, 20, 1)], 'clear', [round(float(out['clear'][int(q * FPS)]), 1) for q in np.arange(0, 20, 1)])


if __name__ == '__main__':
    bake()
