"""A skier from signed distances: posed bones, fused, with cloth folds, one mesh per material. Local frame: x forward, y left, z up, origin between the feet on the snow."""
import numpy as np
from skimage.measure import marching_cubes
from lib import unit, mesh, material, NT, grid_faces, Build


def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def cone(p, a, b, ra, rb, flat=None):
    """Distance to a round cone a-b; also the parameter along it."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    q = p - a - t[..., None] * ab
    if flat is not None:                      # squash along an axis: wider than deep
        ax, k = flat
        ax = unit(ax)
        q = q + (q @ ax)[..., None] * ax * (k - 1)
    return np.linalg.norm(q, axis=-1) - (ra + (rb - ra) * t), t


def vn3(p, seed=0):
    """Cheap smooth 3D noise from sines, good enough for cloth."""
    r = np.random.default_rng(seed)
    v = 0
    for i in range(7):
        k = unit(r.normal(size=3)) * r.uniform(.7, 1.6)
        v = v + np.sin(p @ k + r.uniform(0, 6.3) + 1.3 * np.sin(p @ unit(r.normal(size=3)) * .8 + i))
    return v / 3.2


def folds(p, amp, scale, seed, axis=None):
    q = p * scale
    if axis is not None:                      # folds run around the limb: compress along the bone
        axis = unit(axis)
        q = q + (q @ axis)[..., None] * axis * 1.6
    f = vn3(q, seed)
    return amp * (1 - 2 * np.abs(f)) + amp * .5 * vn3(q * 2.1, seed + 1)


def surf(f, lo, hi, h):
    n = np.ceil((np.array(hi) - lo) / h).astype(int) + 1
    ax = [lo[i] + np.arange(n[i]) * h for i in range(3)]
    p = np.stack(np.meshgrid(*ax, indexing='ij'), -1)
    d = f(p)
    v, fc, nr, _ = marching_cubes(d.astype(np.float32), 0., spacing=(h,) * 3)
    return v + lo, fc[:, ::-1]


def pose(phase, amp=1., lean=.62, flex=0., sit=False, tuck=0.):
    """Joints for a carved turn. phase 0..2pi: sin is the edge angle, + leans left."""
    c, s = np.sin(phase) * amp, np.cos(phase)
    J = {}
    if sit:
        J['foot'] = {1: np.array([.52, .13, -.42]), -1: np.array([.50, -.14, -.42])}
        H = np.array([0., 0, .08]); up = unit([-.12, 0, 1.]); L = 0.
        kn = {k: np.array([.44, .15 * k, .10]) for k in (1, -1)}
    else:
        L = lean * c
        f = .16 + .05 * abs(c)
        J['foot'] = {1: np.array([.05 * c, f, 0.]), -1: np.array([-.05 * c, -f, 0.])}
        hh = .74 - .17 * abs(c) + .05 * flex - .1 * tuck
        H = np.array([-.17, np.sin(L) * hh * 1.02, np.cos(L) * hh])
        up = unit([.56 + .35 * tuck, np.sin(L * .42) * .8, 1.])
        kn = {}
        for k in (1, -1):
            a = J['foot'][k] + [.03, np.sin(L) * .1, .10]
            h = H + [0, .10 * k, 0]
            m, v = (a + h) / 2, h - a
            ln = np.linalg.norm(v)
            bend = np.sqrt(max(.455 ** 2 - (ln / 2) ** 2, .0004))
            fw = unit(np.array([1., .35 * c, 0.]) - v / ln * (v[0] / ln + .35 * c * v[1] / ln))
            kn[k] = m + fw * bend
    J['hip'], J['up'], J['knee'], J['lean'] = H, up, kn, L
    side = unit(np.cross(up, [1., 0, 0])); side = side if side[1] > 0 else -side
    side = unit(side + np.array([-.10 * s, 0, -.25 * np.sin(L)]) * (0 if sit else 1))
    fwd = np.cross(side, up)
    C = H + up * .50
    J['side'], J['fwd'], J['chest'] = side, fwd, C
    J['head'] = C + up * .20 + fwd * .075 + np.array([.03, 0, .05])
    J['sh'], J['el'], J['hand'] = {}, {}, {}
    for k in (1, -1):
        sh = C + side * .185 * k - up * .02
        r = s * k * .10 * (0 if sit else 1)
        el = sh + side * .17 * k - up * (.20 - r * .3) + fwd * (.12 + r * .4)
        ha = el + fwd * (.21 + r * .3) + side * .03 * k + np.array([.05, 0, .06 + r * .5])
        if sit:
            el = sh + side * .07 * k - up * .25 + fwd * .06
            ha = el + np.array([.24, -.05 * k, .02])
        J['sh'][k], J['el'][k], J['hand'][k] = sh, el, ha
    return J


def body(J, h=.011, seed=0, sit=False, pack=True):
    """dict material -> (v, faces)."""
    H, up, C, side, fwd = J['hip'], J['up'], J['chest'], J['side'], J['fwd']
    out = {}
    allp = np.array([H, C, J['head'], *J['sh'].values(), *J['el'].values(), *J['hand'].values(), *J['knee'].values(), *J['foot'].values()])

    def box(pts, m=.24):
        pts = np.array(pts)
        return pts.min(0) - m, pts.max(0) + m

    def jacket(p):
        d, t = cone(p, H - up * .13 - fwd * .012, C - up * .03, .205, .160, (fwd, 1.20))
        d2, _ = cone(p, C - side * .13 + up * .015, C + side * .13 + up * .015, .108, .108)
        d = smin(d, d2, .10)
        d = np.maximum(d, -((p - H) @ up) - .085)          # the hem
        d = d + folds(p, .0065, 15, seed, up) + folds(p, .0025, 38, seed + 3, up)
        for k in (1, -1):
            a, ta = cone(p, J['sh'][k], J['el'][k], .078, .060)
            b, tb = cone(p, J['el'][k], J['hand'][k] - unit(J['hand'][k] - J['el'][k]) * .07, .062, .050)
            a = smin(a + folds(p, .008, 20, seed + 5 + k, J['el'][k] - J['sh'][k]), b + folds(p, .008, 22, seed + 9 + k, J['hand'][k] - J['el'][k]), .035)
            d = smin(d, a, .05)
        hood, _ = cone(p, C + up * .10 - fwd * .075, C + up * .13 - fwd * .06, .088, .075, (up, 1.35))
        col, _ = cone(p, C + up * .06, C + up * .135 + fwd * .03, .085, .078)
        return smin(smin(d, hood, .03), col, .03)
    out['jacket'] = surf(jacket, *box([H, C, *J['sh'].values(), *J['el'].values(), *J['hand'].values()]), h)

    def pants(p):
        d, _ = cone(p, H - side * .04, H + side * .04, .122, .122)
        for k in (1, -1):
            hp, kn = H + side * .09 * k - up * .03, J['knee'][k]
            an = J['foot'][k] + unit(kn - J['foot'][k]) * .10 + np.array([-.045, 0, 0])
            a, _ = cone(p, hp, kn, .100, .078)
            b, _ = cone(p, kn, an, .080, .100)
            a = smin(a + folds(p, .008, 16, seed + 20 + k, kn - hp), b + folds(p, .009, 19, seed + 24 + k, kn - an), .04)
            d = smin(d, a, .05)
        return d
    out['pants'] = surf(pants, *box([H, *J['knee'].values(), *J['foot'].values()]), h)

    he = J['head']
    hf = unit(np.array([1., 0, -.12]) + .25 * fwd)
    hu = unit(np.array([0, .25 * np.sin(J['lean']), 1.]) - hf * (np.array([0, .25 * np.sin(J['lean']), 1.]) @ hf))
    hs = np.cross(hu, hf)

    def loc(p):
        q = p - he
        return np.stack([q @ hf, q @ hs, q @ hu], -1)

    def helmet(p):
        q = loc(p)
        d = (np.linalg.norm(q / np.array([.138, .118, .128]), axis=-1) - 1) * .12
        cut = np.maximum(-(q[..., 2] + .055 - .02 * np.sign(q[..., 0])), (q[..., 0] - .075) * .9 - (q[..., 2] - .035) * 1.1)
        for v in (-.05, 0, .05):               # vents
            d = np.maximum(d, -(np.linalg.norm((q - [-.02, v, .125]) / np.array([.05, .009, .02]), axis=-1) - 1) * .01)
        return np.maximum(d, cut)
    hb = (he - .19, he + .19)
    out['helmet'] = surf(helmet, *hb, min(h, .007))

    def face(p):                              # neck tube and face mask
        q = loc(p)
        d = (np.linalg.norm((q - [.012, 0, -.03]) / np.array([.098, .078, .108]), axis=-1) - 1) * .09
        n_, _ = cone(p, C + up * .08, he - hu * .05, .066, .064)
        return smin(d, n_, .03) + folds(p, .003, 40, seed + 40)
    out['mask'] = surf(face, *hb, min(h, .009))

    def gog(p):
        q = loc(p)
        d = (np.linalg.norm((q - [.055, 0, .018]) / np.array([.075, .088, .048]), axis=-1) - 1) * .05
        st = np.maximum(np.abs((np.linalg.norm(q / np.array([.142, .122, .132]), axis=-1) - 1) * .12) - .0025, np.abs(q[..., 2] - .018) - .019)
        return np.minimum(np.maximum(d, .04 - q[..., 0]), np.maximum(st, q[..., 0] - .07))
    out['goggles'] = surf(gog, *hb, min(h, .007))

    def gloves(p):
        d = 9.
        for k in (1, -1):
            w = unit(J['hand'][k] - J['el'][k])
            a, _ = cone(p, J['hand'][k] - w * .085, J['hand'][k] - w * .02, .062, .050)
            b, _ = cone(p, J['hand'][k] - w * .01, J['hand'][k] + w * .035, .050, .046)
            c, _ = cone(p, J['hand'][k], J['hand'][k] + w * .03 - side * .05 * k, .022, .018)
            d = np.minimum(d, smin(smin(a, b, .02), c, .015))
        return d + folds(p, .003, 45, seed + 60)
    out['gloves'] = surf(gloves, *box([*J['hand'].values()], .15), h)

    if pack:
        def bag(p):
            q = p - (C - fwd * .215 - up * .13)
            q = np.stack([q @ fwd, q @ side, q @ up], -1)
            b = np.abs(q) - np.array([.045, .095, .17])
            d = np.linalg.norm(np.maximum(b, 0), axis=-1) + np.minimum(b.max(-1), 0) - .045
            d2 = np.abs(q - np.array([-.09, 0, -.05])) - np.array([.012, .075, .08])
            d2 = np.linalg.norm(np.maximum(d2, 0), axis=-1) + np.minimum(d2.max(-1), 0) - .02
            return smin(d, d2, .012) + folds(p, .004, 24, seed + 70)
        out['pack'] = surf(bag, *box([C - fwd * .2 - up * .13], .34), h)

    def boots(p):
        d = 9.
        for k in (1, -1):
            f, sh = J['foot'][k], unit(J['knee'][k] - J['foot'][k])
            a, _ = cone(p, f + [-.09, 0, .065], f + [.13, 0, .055], .056, .050)
            b, _ = cone(p, f + [-.05, 0, .07], f + np.array([-.035, 0, .05]) + sh * .17, .058, .060)
            d = np.minimum(d, smin(a, b, .02))
        return d
    out['boots'] = surf(boots, *box([*J['foot'].values()], .30), max(h, .010))
    return out


def ski(foot, edge, n=40):
    """A carving ski as a bent, side-cut plank rolled onto its edge."""
    t = np.linspace(-1, 1, n)
    x = t * .86 + .06
    w = .036 + .022 * np.abs(t) ** 2.2
    w = w * np.sqrt(np.clip(1 - np.clip((t - .90) / .10, 0, 1) ** 2, .02, 1)) * np.sqrt(np.clip(1 - np.clip((-t - .95) / .05, 0, 1) ** 2, .1, 1))
    z = .012 + .13 * np.clip((t - .74) / .26, 0, 1) ** 2 + .02 * np.clip((-t - .88) / .12, 0, 1) ** 2 - .012 * (1 - t * t) * abs(np.sin(edge))
    th = .004 + .009 * (1 - t * t)
    v = np.stack([np.stack([x, sy * w, z + (th if up_ else 0 * th)], -1) for sy, up_ in ((-1, 0), (1, 0), (1, 1), (-1, 1))], 1)
    c, s = np.cos(edge), np.sin(edge)
    y, zz = v[..., 1].copy(), v[..., 2].copy()
    v[..., 1], v[..., 2] = y * c + zz * s, -y * s + zz * c
    v = v + foot
    v[..., 2] += .036 * abs(s) - .015
    return v.reshape(-1, 3), np.concatenate([grid_faces(n, 4, True), [[0, 1, 2, 3], [4 * n - 1, 4 * n - 2, 4 * n - 3, 4 * n - 4]]])


def kit(J, sit=False, planted=0.):
    """Skis and poles: dict material -> (v, faces) with quads."""
    B, P = Build(), Build()
    for k in (1, -1):
        e = -J['lean'] * 1.05
        v, f = ski(J['foot'][k] + ([0, 0, -.06] if sit else [0, 0, 0]), e)
        B.add(v, f)
        h = J['hand'][k]
        dr = unit([-.62, .10 * k, -.78]) if not sit else unit([.25, 0, -.97])
        P.tube([h - dr * .10, h, h + dr * .55, h + dr * 1.05], [.015, .014, .0085, .0065], 8, cap=True)
        c = h + dr * .97
        P.tube([c - dr * .006, c + dr * .006], [.045, .03], 12, cap=True)
    return {'ski': B, 'pole': P}


KITS = [dict(jacket=(.62, .03, .02), pants=(.012, .014, .02), helmet=(.75, .75, .75), pack=(.02, .022, .03), ski=(.75, .28, .02)),
        dict(jacket=(.02, .10, .33), pants=(.05, .05, .06), helmet=(.02, .02, .02), pack=(.1, .1, .1), ski=(.05, .3, .5)),
        dict(jacket=(.70, .42, .02), pants=(.03, .05, .10), helmet=(.02, .02, .02), pack=(.1, .1, .1), ski=(.6, .6, .6)),
        dict(jacket=(.02, .23, .19), pants=(.28, .22, .15), helmet=(.7, .7, .7), pack=(.1, .1, .1), ski=(.6, .05, .05)),
        dict(jacket=(.55, .55, .53), pants=(.02, .02, .02), helmet=(.4, .02, .02), pack=(.1, .1, .1), ski=(.02, .02, .02)),
        dict(jacket=(.33, .05, .24), pants=(.42, .42, .43), helmet=(.65, .65, .65), pack=(.1, .1, .1), ski=(.1, .4, .3)),
        dict(jacket=(.02, .02, .025), pants=(.10, .12, .07), helmet=(.03, .03, .03), pack=(.1, .1, .1), ski=(.7, .5, .05))]


def cloth(name, col, rough=.62, weave=1.):
    m, t = material(name)
    if t:
        n = t.noise(t.local, 9, 4, .6)
        snow = t.rng(t.noise(t.local, 60, 5, .75), .60, .74)
        c = t.mix(n, [q * .78 for q in col], [min(1, q * 1.18) for q in col])
        c = t.mix(t.m('MULTIPLY', snow, .55 * weave), c, (.8, .84, .9))
        b = t.bump(t.noise(t.local, 420, 2, .5), .0006, .5)
        t.out(t.principled(c, rough, b, Sheen_Weight=.25, Specular_IOR_Level=.35))
    return m


def hard(name, col, rough=.25, metal=0., coat=.6):
    m, t = material(name)
    if t:
        t.out(t.principled(t.mix(t.noise(t.local, 14, 3), [q * .85 for q in col], col), rough, None, Metallic=metal, Coat_Weight=coat, Coat_Roughness=.08))
    return m


def mats(i):
    K = KITS[i % len(KITS)]
    return dict(jacket=cloth(f'jk{i}', K['jacket']), pants=cloth(f'pt{i}', K['pants'], .7), helmet=hard(f'he{i}', K['helmet'], .35), pack=cloth(f'pk{i}', K['pack'], .6),
                gloves=cloth('glove', (.016, .016, .018), .55), mask=cloth('mask', (.03, .03, .035), .8, .3), goggles=hard('gog', (.02, .02, .025), .06, 0., 1.),
                boots=hard(f'bt{i % 2}', ((.03, .03, .035), (.06, .06, .065))[i % 2], .35), ski=hard(f'sk{i}', K['ski'], .22), pole=hard('pole', (.09, .09, .1), .3, .7, .2))


def figure(name, phase=0., kit_i=0, h=.011, sit=False, amp=1., pack=True, seed=0, lean=.62, tuck=0.):
    """One joined mesh with material slots."""
    J = pose(phase, amp, lean, sit=sit, tuck=tuck)
    M = mats(kit_i)
    v, tri, quad, mt, mq, n, ml = [], [], [], [], [], 0, []
    for k, (a, f) in body(J, h, seed, sit, pack).items():
        v.append(a); tri.append(f + n); mt.append(np.full(len(f), len(ml))); ml.append(M[k]); n += len(a)
    for k, B in kit(J, sit).items():
        a, f, _ = B.arrays()
        for g in f:
            (quad if g.shape[1] == 4 else tri).append(g + n); (mq if g.shape[1] == 4 else mt).append(np.full(len(g), len(ml)))
        v.append(a); ml.append(M[k]); n += len(a)
    fs = [np.concatenate(tri), np.concatenate(quad)]
    return mesh(name, np.concatenate(v), fs, ml, mat_index=np.concatenate(mt + mq), smooth=True), J
