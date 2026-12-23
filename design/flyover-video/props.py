"""Chairlift, village, piste markers, distant forest."""
import json, numpy as np
from lib import *
import terrain as T
from geo import xy

LIFT = xy([l for l in T.RL['lifts'] if l['name'] == 'New Goodaura'][0]['g'])
LE = (LIFT[1] - LIFT[0]) / np.hypot(*(LIFT[1] - LIFT[0]))
LN = np.array([-LE[1], LE[0]])
LL = float(np.hypot(*(LIFT[1] - LIFT[0])))
GAUGE = 3.1                                     # half distance between the two ropes
PHASE = 11.8                                     # a full chair just ahead of the lens on the first frame
SPEED, PITCH = 5.0, 45.0                        # 5 m/s and 2,400 an hour on six seats: one chair every 9 s


def metal(name, col, rough=.4, m=.8):
    q, t = material(name)
    if t:
        n = t.noise(t.local, 6, 6, .65)
        t.out(t.principled(t.mix(n, [c * .8 for c in col], col), t.rng(n, .3, .8, rough * .7, rough * 1.4), None, Metallic=m))
    return q


def snowcap(name='snowcap'):
    m, t = material(name)
    if t:
        b = t.bump(t.noise(t.pos, 1.6, 6, .6), .06, .6)
        t.out(t.principled((.90, .925, .96), .55, b, Specular_IOR_Level=.25))
    return m


def glassy():
    m, t = material('bubble')
    if t:
        a = t.n('ShaderNodeBsdfTransparent', {0: (.30, .36, .42, 1)})
        g = t.n('ShaderNodeBsdfGlossy', {'Roughness': .06, 'Color': (.9, .95, 1, 1)})
        f = t.n('ShaderNodeFresnel', {'IOR': 1.45})
        t.out(t.n('ShaderNodeMixShader', {0: f, 1: a, 2: g}).outputs[0])
    return m


def chair_mesh(down):
    """Six seats, hanger, footrest, bubble. Origin at the rope grip, x along the rope, z up."""
    B = Build()
    st = [metal('galv', (.52, .54, .56)), plain('seat', (.018, .02, .025), .6), glassy(), metal('grip', (.10, .10, .11), .5)]
    B.box([-.35, -.09, -.12], [.35, .09, .10], 3)
    z = -3.3
    B.tube([[0, 0, -.05], [.03, 0, -1.0], [-.30, 0, -1.9], [-.50, 0, z + .75]], .048, 10, 0)
    B.tube([[-.50, -1.60, z + .72], [-.50, 1.60, z + .72]], .042, 10, 0)
    B.tube([[-.30, -1.55, z - .06], [-.30, 1.55, z - .06]], .036, 8, 0)
    for y in (-1.6, 1.6):
        B.tube([[-.50, y, z + .72], [-.42, y, z + .1], [-.28, y, z - .06], [.28, y, z - .05]], .034, 8, 0)
        B.tube([[-.45, y, z + .72], [.05, y * 1.01, z + .28], [.55, y * 1.01, z + .22]], .022, 8, 0)
    for i in range(6):
        y = -1.3 + .52 * i
        B.box([-.26, y - .235, z], [.24, y + .235, z + .075], 1)
        a = np.array([[-.27, y - .225, z + .10], [-.20, y - .225, z + .10], [-.20, y + .225, z + .10], [-.27, y + .225, z + .10],
                      [-.42, y - .205, z + .62], [-.35, y - .205, z + .62], [-.35, y + .205, z + .62], [-.42, y + .205, z + .62]])
        B.add(a, Build.BOX, 1)
        if down:
            B.tube([[.55, y, z + .22], [.62, y, z - .42]], .016, 6, 0)
            B.tube([[.62, y - .17, z - .42], [.62, y + .17, z - .42]], .02, 6, 0)
    B.tube([[.55, -1.6, z + .22], [.55, 1.6, z + .22]], .022, 8, 0)
    th = np.linspace(-.15, 1.75, 14) if down else np.linspace(1.35, 3.0, 14)
    c = np.array([-.42, z + .62])
    v = np.array([[[c[0] + 1.12 * np.cos(a), y, c[1] + .78 * np.sin(a)] for y in np.linspace(-1.68, 1.68, 9)] for a in th])
    B.add(v.reshape(-1, 3), grid_faces(14, 9), 2)
    for y in (-1.68, 1.68):
        B.tube([[c[0] + 1.12 * np.cos(a), y, c[1] + .78 * np.sin(a)] for a in th], .016, 6, 0)
    return B.mesh('chair%d' % down, st, True)


class Lift:
    """Rope heights, towers and moving chairs. The two stations are real points; the tower positions are an estimate."""
    def __init__(s):
        s.tow = np.array([18, 70, 165, 270, 372, 478, 590, 700, 806, 910, 1020, 1120, LL - 60, LL - 16.])
        g = T.height(*(LIFT[0][:, None] + LE[:, None] * s.tow))
        s.h = np.where((s.tow < 30) | (s.tow > LL - 30), 6.0, 11.5)
        s.h[1] = s.h[-2] = 9.5
        s.g, s.top = g, g + s.h
        d = np.arange(0, LL, 1.)
        z = np.interp(d, s.tow, s.top)
        for a, b in zip(s.tow[:-1], s.tow[1:]):
            m = (d >= a) & (d <= b)
            z[m] -= 4 * .014 * (b - a) * ((d[m] - a) / (b - a)) * (1 - (d[m] - a) / (b - a))
        s.d, s.z = d, z
        st = [metal('galv', (.52, .54, .56)), metal('grip', (.10, .10, .11), .5), plain('sheave', (.02, .02, .02), .6)]
        B = Build()
        E, N = np.array([*LE, 0]), np.array([*LN, 0])
        for k, (t, z0, z1) in enumerate(zip(s.tow, g, s.top)):
            c = np.array([*(LIFT[0] + LE * t), 0.])
            B.tube([c + [0, 0, z0 - 1], c + [0, 0, z0 + s.h[k] * .5], c + [0, 0, z1 + .55]], [.52, .43, .33], 20, 0)
            B.tube([c - N * (GAUGE + .7) + [0, 0, z1 + .55], c + N * (GAUGE + .7) + [0, 0, z1 + .55]], .19, 4, 0, cap=True)
            for sg in (-1, 1):
                q = c + N * GAUGE * sg
                sl = np.gradient(s.z)[min(int(t), len(z) - 1)]
                D = unit(E + [0, 0, sl])
                B.tube([q - D * 1.9 + [0, 0, z1 + .24], q + D * 1.9 + [0, 0, z1 + .24]], .07, 6, 1, cap=True)
                for w in np.linspace(-1.7, 1.7, 8):
                    B.tube([q + D * w + [0, 0, z1 - .20 + .0] - N * .045, q + D * w + [0, 0, z1 - .20] + N * .045], .17, 12, 2, cap=True)
                B.tube([q + N * .7 * sg - E * 2.1 + [0, 0, z1 + .15], q + N * .7 * sg + E * 2.1 + [0, 0, z1 + .15]], .03, 5, 0)
                for w in (-2.1, 0, 2.1):
                    B.tube([q + N * .7 * sg + E * w + [0, 0, z1 + .15], q + N * .7 * sg + E * w + [0, 0, z1 + 1.2]], .02, 5, 0)
                B.tube([q + N * .7 * sg - E * 2.1 + [0, 0, z1 + 1.2], q + N * .7 * sg + E * 2.1 + [0, 0, z1 + 1.2]], .02, 5, 0)
                e0 = c + E * .5
                B.tube([e0 + N * .2 * sg + [0, 0, z0 + 2], e0 + N * .2 * sg + [0, 0, z1 + .4]], .018, 5, 0)
            for r in np.arange(z0 + 2, z1 + .4, .3):
                B.tube([c + E * .5 - N * .2 + [0, 0, r], c + E * .5 + N * .2 + [0, 0, r]], .012, 4, 0)
        for sg in (-1, 1):
            p = np.stack([*(LIFT[0][:, None] + LE[:, None] * d + LN[:, None] * GAUGE * sg), z], -1)
            B.tube(p, .024, 6, 1)
        s.o = obj(B.mesh('lift', st, True))
        # padding on the lower tower
        s.up, s.dn = [], []

    def at(s, d, side):
        p = LIFT[0] + LE * d + LN * GAUGE * side - [-85., -3950.]
        return np.array([*p, np.interp(d, s.d, s.z) - 2000.])

    def chairs(s, riders):
        """riders: list of meshes of seated people. Downhill chairs are empty with the bubble open."""
        me = {0: chair_mesh(False), 1: chair_mesh(True)}
        r = np.random.default_rng(8)
        az = np.arctan2(LE[1], LE[0])
        n = int(LL / PITCH)
        for k in range(n):
            for side in (-1, 1):
                up = side == -1
                o = obj(me[int(up)], f'ch{side}_{k}', blur=True)
                o.rotation_euler = (0, 0, az + (0 if up else np.pi))
                L = [o]
                if up:
                    for y in np.flatnonzero(r.random(6) < .74):
                        q = obj(riders[r.integers(len(riders))], f'rd{k}_{y}', blur=True)
                        q.parent = o
                        q.location = (-.06, -1.3 + .52 * y, -3.3 + .06)
                        q.rotation_euler = (0, 0, r.uniform(-.06, .06))
                (s.up if up else s.dn).append((o, k * PITCH + (PHASE if up else 20.) + r.uniform(-.3, .3)))

    def set(s, t, fr, keys=(-.25, .25), fps=24):
        for L, side, sg in ((s.up, -1, 1), (s.dn, 1, -1)):
            for o, d0 in L:
                o.animation_data_clear()
                for u in keys:
                    d = (d0 + sg * SPEED * (t + u / fps)) % LL
                    o.location = s.at(d, side)
                    o.keyframe_insert('location', frame=fr + u)


def station(p, ang, big=True):
    """A modern detachable terminal: long rounded shell on two legs."""
    B = Build()
    st = [plain('shell', (.72, .74, .76), .3, .04), plain('shellg', (.03, .04, .05), .15), snowcap(), metal('galv', (.52, .54, .56))]
    L = 13. if big else 11.
    a = np.linspace(0, np.pi, 13)
    prof = np.stack([4.6 * np.sign(np.cos(a)) * np.abs(np.cos(a)) ** .5, 4.4 + 2.2 * np.sin(a) ** .6], -1)
    xs = np.array([-L, -L + .6, L - .6, L])
    k = np.array([.86, 1, 1, .86])
    v = np.stack([np.stack([np.full(13, x), prof[:, 0] * q, 4.4 + (prof[:, 1] - 4.4) * q], -1) for x, q in zip(xs, k)])
    B.add(v.reshape(-1, 3), grid_faces(4, 13), 0)
    B.boxes([[-L + .8, -4.66, 4.6], [-L + .8, 4.60, 4.6]], [[L - .8, -4.60, 5.5], [L - .8, 4.66, 5.5]], 1)
    B.box([-L + .2, -4.4, 4.2], [L - .2, 4.4, 4.42], 0)
    B.boxes([[-L * .55, -.7, -2], [L * .55, -.7, -2]], [[-L * .55 + 1.4, .7, 4.3], [L * .55 + 1.4, .7, 4.3]], 3)
    B.add(np.stack([np.stack([np.full(13, x), prof[:, 0] * .86, prof[:, 1] + .22 * np.sin(a)], -1) for x in (-L + .7, L - .7)]).reshape(-1, 3), grid_faces(2, 13), 2)
    B.box([-3, 5.6, -2], [1.6, 8.4, 2.9], 0); B.box([-2.6, 5.55, 1.2], [1.2, 5.6, 2.4], 1); B.box([-3.2, 5.4, 2.9], [1.8, 8.6, 3.25], 2)
    o = obj(B.mesh('station', st, False))
    o.location, o.rotation_euler = p, (0, 0, ang)
    return o


# ---------------------------------------------------------------- village
def hexc(h):
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    return tuple(np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4))


def window_mat():
    m, t = material('window')
    if t:
        cell = t.vm('FLOOR', t.vm('MULTIPLY', t.pos, (.37, .37, .33)))
        r = t.white(cell)
        lit = t.rng(r, .955, .965)
        glow = t.mix(t.noise(t.pos, 1.3, 2), (1., .50, .18), (1., .72, .38))
        t.out(t.principled(t.mix(r, (.02, .025, .03), (.05, .055, .06)), .07, None, Emission_Color=glow, Emission_Strength=t.m('MULTIPLY', lit, .45), Specular_IOR_Level=.8))
    return m


def wood(name, col):
    m, t = material(name)
    if t:
        x, y, z = t.xyz(t.pos)
        pl = t.white(t.vec(0, 0, t.m('FLOOR', t.m('MULTIPLY', z, 6.))))
        n = t.noise(t.vm('MULTIPLY', t.pos, (1.5, 1.5, 14)), 1., 5, .6)
        c = t.mix(t.m('ADD', t.m('MULTIPLY', pl, .4), t.m('MULTIPLY', n, .5)), [q * .55 for q in col], [min(1, q * 1.25) for q in col])
        t.out(t.principled(c, .7, t.bump(n, .01)))
    return m


def village():
    D = json.load(open(T.APP + '/buildings.json'))
    from pyproj import Transformer
    k = np.pi / 180 * 6371000
    lat = lambda p: np.array([[42.51 - q[1] / 111320., 44.495 + q[0] / (111320. * np.cos(np.radians(42.51)))] for q in p])
    glass, cap, rail = window_mat(), snowcap(), plain('rail', (.05, .04, .035), .5)
    r = np.random.default_rng(3)
    boxes = []
    for bi, b in enumerate(D['b']):
        p = xy(lat(b['p']))
        if len(p) < 3: continue
        area = .5 * np.sum(p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1])
        if area < 0: p = p[::-1]
        c = p.mean(0)
        g = T.height(p[:, 0], p[:, 1]); z0, base = g.min() - 1.5, g.mean()
        S = D['styles'].get(b['look'], D['styles']['chalet-a'])
        f = lambda n, d: hexc(S[n]) if isinstance(S.get(n), str) and S[n].startswith('#') else d
        M = [plain('bs%s' % b['look'], f('base', (.15, .14, .13)), .85, .12, 1.5), plain('wl%s' % b['look'], f('wall', (.7, .62, .5)), .85, .05, .7), wood('up%s' % b['look'], f('upper', f('wall', (.3, .17, .09)))),
             glass, wood('bl%s' % b['look'], f('bal', (.4, .25, .12))), cap, rail]
        B = Build()
        lv, H = max(1, int(b['lv'])), float(b['h'])
        fh = H / lv
        for e in range(len(p)):
            a, q = p[e], p[(e + 1) % len(p)]
            w = np.hypot(*(q - a))
            if w < .4: continue
            t, nr = (q - a) / w, np.array([(q - a)[1], -(q - a)[0]]) / w

            def slab(s0, s1, o0, o1, zz0, zz1, m):
                pts = np.array([a + t * s + nr * o for s, o in ((s0, o0), (s1, o0), (s1, o1), (s0, o1))])
                pts = pts[[0, 3, 2, 1]]
                B.add(np.concatenate([np.c_[pts, np.full(4, zz0)], np.c_[pts, np.full(4, zz1)]]), Build.BOX, m)
            nb = max(1, int(round(w / 3.4))); bw = w / nb
            for l in range(lv):
                za, zb = base + l * fh, base + (l + 1) * fh
                mt = 0 if l == 0 else (2 if l >= lv - 2 and lv > 2 else 1)
                if l == 0: slab(0, w, -.3, .0, z0, za, 0)
                if w < 2.2:
                    slab(0, w, -.3, 0, za, zb, mt); continue
                sill, head = (za + .15, zb - .5) if lv > 1 else (za + .9, zb - .6)
                slab(0, w, -.3, 0, za, sill, mt); slab(0, w, -.3, 0, head, zb, mt)
                slab(0, w, -.36, -.30, sill, head, 3)
                for i in range(nb + 1):
                    x = i * bw; hw = bw * (.24 if (i + l) % 3 else .30)
                    slab(max(0, x - hw), min(w, x + hw), -.3, 0, sill, head, mt)
                for i in range(nb):
                    xm = (i + .5) * bw
                    slab(xm - .04, xm + .04, -.29, -.2, sill, head, 6)
                    if l > 0 and w > 6 and (i + bi) % 4 != 3:
                        slab(xm - bw * .44, xm + bw * .44, 0, 1.25, za - .12, za + .04, 4)
                        slab(xm - bw * .44, xm + bw * .44, 1.18, 1.23, za + .92, za + 1.0, 4)
                        slab(xm - bw * .44, xm + bw * .44, .15, 1.2, za + .04, za + .04 + r.uniform(.05, .28), 5)
                        for z in np.linspace(xm - bw * .43, xm + bw * .43, 9): slab(z - .02, z + .02, 1.19, 1.22, za, za + .94, 4)
        top = base + H
        rh = float(b.get('rh') or 0)
        n = len(p)
        def off(o):                               # polygon pushed out by o
            m = []
            for i in range(n):
                e0, e1 = unit(p[i] - p[i - 1]), unit(p[(i + 1) % n] - p[i])
                n0, n1 = np.array([e0[1], -e0[0]]), np.array([e1[1], -e1[0]])
                v = n0 + n1; v = v / max(.35, v @ v) * 2
                m.append(p[i] + v * o)
            return np.array(m)
        def roof(rings, m):
            v = np.concatenate([np.c_[q, np.full(n, z)] for q, z in rings])
            B.add(v, grid_faces(len(rings), n, True)[:, ::-1] * 1, m)
            k = len(v) - n
            tri = np.array([[k + i, k + (i + 1) % n, len(v)] for i in range(n)])
            B.add(np.concatenate([v, [[*rings[-1][0].mean(0), rings[-1][1]]]]), tri, m)
        sc = lambda s, q=p: c + (q - c) * s
        eave, sn = (1.1, .42) if rh else (.15, .40)
        E = off(eave)
        if rh:
            roof([(off(0), top - .02), (E, top - .25), (E, top)], 2)
            roof([(E, top), (off(eave + .05), top + sn * .8), (c + (E - c) * .55, top + sn + rh * .55), (c + (E - c) * .12, top + sn + rh)], 5)
        else:
            roof([(off(0), top - .02), (E, top), (E, top + .35)], 1)
            roof([(off(.05), top + .3), (off(-.1), top + .3 + sn), (sc(.5), top + .42 + sn)], 5)
        if H > 9:
            for _ in range(3):
                q = c + (p[r.integers(n)] - c) * r.uniform(.2, .5)
                hh = top + (rh * .8 if rh else 0)
                B.box([q[0] - .4, q[1] - .4, hh - 1], [q[0] + .4, q[1] + .4, hh + 1.6], 0); B.box([q[0] - .5, q[1] - .5, hh + 1.6], [q[0] + .5, q[1] + .5, hh + 1.95], 5)
        obj(B.mesh(f'house{bi}', M))
        boxes.append((c, H + rh))
    return D, lat


def cars_and_lamps(D, lat):
    r = np.random.default_rng(5)
    B = Build(); m = [plain('car%d' % i, c, .25, .02) for i, c in enumerate([(.7, .7, .7), (.03, .03, .035), (.3, .02, .02), (.05, .09, .2), (.35, .36, .38)])] + [plain('cglass', (.02, .025, .03), .05), snowcap(), plain('tyre', (.01, .01, .01), .8), metal('galv', (.52, .54, .56))]
    pts = []
    for rd in D['roads']:
        p = xy(lat(rd['p'])); d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        for s in np.arange(6, d[-1] - 6, 6.2):
            if r.random() < .34:
                i = np.searchsorted(d, s) - 1; t = unit(p[i + 1] - p[i]); q = p[i] + t * (s - d[i])
                pts.append((q + np.array([-t[1], t[0]]) * (rd['w'] / 2 - .6) * r.choice([-1, 1]), t))
    for q, t in pts:
        z = float(T.height(q[0], q[1])); nn = np.array([-t[1], t[0]]); c = r.integers(5)
        def bx(x0, x1, w0, z0, z1, k, tx=0., tw=0.):
            v = []
            for zz, sh, ww in ((z0, 0, 0), (z1, tx, tw)):
                for x, y in ((x0 + sh, -w0 + ww), (x1 - sh, -w0 + ww), (x1 - sh, w0 - ww), (x0 + sh, w0 - ww)):
                    v.append([*(q + t * x + nn * y), z + zz])
            B.add(np.array(v), Build.BOX, k)
        bx(-2.2, 2.2, .9, .35, .98, c); bx(-1.9, 1.1, .84, .98, 1.55, 5, .45, .12); bx(-1.42, .62, .70, 1.55, 1.62 + r.uniform(.05, .2), 6)
        for x in (-1.4, 1.4):
            for y in (-.85, .85):
                w = q + t * x + nn * y
                B.tube([[*(w - nn * .1), z + .33], [*(w + nn * .1), z + .33]], .33, 12, 7, cap=True)
    for a in D['deco']:
        if a['t'] == 'lamp':
            q = xy(lat([[a['x'], a['y']]]))[0]; z = float(T.height(q[0], q[1]))
            B.tube([[*q, z - .5], [*q, z + 6.]], [.08, .05], 8, 8); B.box([q[0] - .3, q[1] - .12, z + 6], [q[0] + .3, q[1] + .12, z + 6.12], 8)
    obj(B.mesh('cars', m))


def markers():
    """Edge poles of the run: blue below, orange tip."""
    B = Build(); m = [plain('mk', (.02, .10, .42), .5, .05), plain('mko', (.85, .22, .02), .5, .05)]
    s = np.arange(10, T.LEN - 10, 24.)
    for sg in (-1, 1):
        i = s.astype(int); u = sg * (T.HALF + 1.2)
        x, y = T.RX[i] - T.TY[i] * u, T.RY[i] + T.TX[i] * u
        z = T.height(x, y)
        for a, b, c in zip(x, y, z):
            B.tube([[a, b, c - .3], [a, b, c + 1.45]], .022, 8, 0); B.tube([[a, b, c + 1.45], [a, b, c + 1.85]], .023, 8, 1, cap=True)
    obj(B.mesh('markers', m))
