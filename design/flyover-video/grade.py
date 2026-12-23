"""Finishing: haze from distance, thrown snow, glints, bloom, AgX, grain, titles.  python grade.py EXRDIR PNGDIR FRAMES|all [clean]"""
import sys, os, numpy as np, cv2, OpenEXR
from multiprocessing import Pool
import terrain as T, ropes
from path import skier, FPS, W as OM, T0, T1
SUN_AZ, SUN_EL = np.radians(90 - 231), np.radians(12.)
SUN = np.array([np.cos(SUN_EL) * np.cos(SUN_AZ), np.cos(SUN_EL) * np.sin(SUN_AZ), np.sin(SUN_EL)])
Q = dict(np.load(T.D + '/track.npz')); L = dict(np.load(T.D + '/agx.npz'))     # read once: the open zip must not be shared by the workers
TANX = np.tan(np.radians(30))
EXPO = 0.02


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def agx(im):
    lut, lo, hi = L['lut'], float(L['lo']), float(L['hi']); n = lut.shape[0]
    x = (np.log2(np.maximum(im, 2. ** lo)) - lo) / (hi - lo) * (n - 1); x = np.clip(x, 0, n - 1.001); i = x.astype(int); f = (x - i).astype(np.float32)
    o = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2])
                o = o + w[..., None] * lut[i[..., 0] + a, i[..., 1] + b, i[..., 2] + c]
    return o


def load(p):
    f = OpenEXR.File(p, separate_channels=True); c = {k: v for q in f.parts for k, v in q.channels.items()}; g = {}
    for k in c:
        for e in ('Combined.R', 'Combined.G', 'Combined.B', 'Depth.Z', 'Depth.V'):
            if k.endswith(e): g[e] = np.asarray(c[k].pixels, np.float32)
    z = g.get('Depth.Z', g.get('Depth.V'))
    return np.stack([g['Combined.R'], g['Combined.G'], g['Combined.B']], -1), z


def basis(i, j=1):
    f, u = Q['look'][i, j], Q['up'][i, j]; return np.cross(f, u), u, f, Q['eye'][i, j]


def project(p, i, w, h, j=1):
    r, u, f, e = basis(i, j); d = p - e; z = d @ f; k = w / 2 / TANX
    return w / 2 + d @ r / np.maximum(z, .05) * k, h / 2 - d @ u / np.maximum(z, .05) * k, z, k


_E = {}
def emit():
    """Every grain thrown off the edges: birth, place, speed. The same in every frame."""
    if _E: return _E
    r = np.random.default_rng(1); n = 620000
    te = r.uniform(T0 - 3.5, T1 + 5, n); s = np.sin(OM * te + np.pi)          # + : leaning left
    k = r.random(n) < .10 + .90 * np.abs(s) ** 1.6; te, s = te[k], s[k]; n = len(te)
    o = np.argsort(te); te, s = te[o], s[o]
    p, f, nn, _ = skier(te); side = np.cross(nn, f)                          # left
    out = -np.sign(s)[:, None] * side                                        # snow leaves on the outside of the turn
    a = np.abs(s)[:, None]
    p = p + f * r.uniform(-.85, .35, (n, 1)) + out * r.uniform(-.05, .30, (n, 1)) + nn * .02
    g = r.gamma(2., .5, (n, 1))
    v = f * r.normal(9., 3.0, (n, 1)) + out * (r.gamma(2.2, 1.0, (n, 1)) * (.4 + 1.2 * a)) + nn * g * (.5 + 1.5 * a) + r.normal(0, .35, (n, 3))
    _E.update(te=te, p=p, v=v, a=a[:, 0], puff=r.random(n) < .16, w=(np.clip(np.interp(te, np.arange(-5, 25, .035), np.random.default_rng(9).gamma(1.1, 1., 858)[:len(np.arange(-5, 25, .035))]), .08, 3.2)), life=r.uniform(.35, 1.5, n), z=r.uniform(.5, 1.5, n), h=p[:, 2])
    return _E


def spray(i, w, h, Z):
    E = emit(); t = i / FPS
    col, alpha = np.zeros((h, w), np.float32), np.zeros((h, w), np.float32)
    lo, hi = np.searchsorted(E['te'], [t - 1.6, t]); sl = slice(lo, hi)
    age = t - E['te'][sl]; ok = age < E['life'][sl] * np.where(E['puff'][sl], 1.05, .8)
    if not ok.any(): return col, alpha
    p, v, age, pf, z0, life, wt = E['p'][sl][ok], E['v'][sl][ok], age[ok], E['puff'][sl][ok], E['z'][sl][ok], E['life'][sl][ok], E['w'][sl][ok]
    kd = np.where(pf, 3.2, 1.5)[:, None]; gr = np.where(pf, 1.0, 7.5)[:, None]
    def at(a):
        a = a[:, None]; return p + v * (1 - np.exp(-kd * a)) / kd + np.array([.5, -.2, 0]) * a * a - np.array([0, 0, 1.]) * gr * .5 * a * a
    P0, P1 = at(np.maximum(age - .25 / FPS, 0)), at(age + .25 / FPS)
    x0, y0, za, k = project(P0, i, w, h, 0); x1, y1, zb, _ = project(P1, i, w, h, 2)
    gd = P1[:, 2] > T.samp(T.Zs, P1[:, 0], P1[:, 1], 1) - 3
    ok = (za > .35) & (zb > .35) & gd & (x1 > -200) & (x1 < w + 200) & (y1 > -200) & (y1 < h + 200)
    fade = np.clip(1 - age / life, 0, 1)
    # soft cloud: big faint discs on a quarter-size layer
    q = 4; soft = np.zeros((h // q, w // q), np.float32); zl = cv2.resize(Z, (w // q, h // q), interpolation=cv2.INTER_AREA)
    for x, y, zz, a, f, zr, wg in zip(x1[ok & pf], y1[ok & pf], zb[ok & pf], age[ok & pf], fade[ok & pf], z0[ok & pf], wt[ok & pf]):
        rad = (.035 + .30 * a ** .8) * zr * k / zz / q; R = int(rad * 2.2) + 1
        if R > 140: continue
        cx, cy = x / q, y / q; xa, xb, ya, yb = max(0, int(cx) - R), min(w // q, int(cx) + R + 1), max(0, int(cy) - R), min(h // q, int(cy) + R + 1)
        if xa >= xb or ya >= yb: continue
        yy, xx = np.mgrid[ya:yb, xa:xb]; g = np.exp(-((xx - cx) ** 2 + (yy - cy) ** 2) / (rad * rad))
        soft[ya:yb, xa:xb] += g * .060 * wg * f ** 1.2 * min(1., .5 + zz / 8) * ss(-.2, .5, zl[ya:yb, xa:xb] - zz)
    soft = cv2.resize(soft, (w, h), interpolation=cv2.INTER_CUBIC).clip(0)
    # grains: short anti-aliased streaks
    fine = np.zeros((h, w), np.float32); g = ok & ~pf
    sz = np.clip(.0036 * z0[g] * k / zb[g], .10, 2.6)
    xi, yi = np.clip(x1[g], 0, w - 1).astype(int), np.clip(y1[g], 0, h - 1).astype(int); vis = Z[yi, xi] > zb[g] - .12
    lay = np.zeros((h, w), np.uint8)
    lev = fade[g] ** .6 * np.minimum(1, sz) * ss(1.2, 4.5, zb[g])
    for th in (1, 2, 3, 5, 8):
        m = vis & (np.clip(np.round(sz), 1, 8) >= th) & (np.clip(np.round(sz), 1, 8) < {1: 2, 2: 3, 3: 5, 5: 8, 8: 99}[th])
        for a, b, c, d, e in zip(x0[g][m], y0[g][m], x1[g][m], y1[g][m], lev[m]):
            lay[:] = 0 if False else lay
            cv2.line(fine, (int(a * 16), int(b * 16)), (int(c * 16), int(d * 16)), float(min(1., e * .42)), th, cv2.LINE_8, 4)
    fine = cv2.GaussianBlur(fine, (0, 0), .6)
    return fine, 1 - np.exp(-soft)


def titles(im, t, clean):
    if clean: return im
    from PIL import Image, ImageDraw, ImageFont
    h, w = im.shape[:2]; k = w / 1080
    F = lambda n, s: ImageFont.truetype(os.path.join(T.APP, '../../app/ios/Gudi/Resources/Fonts/', n), int(s * k), layout_engine=ImageFont.Layout.BASIC)
    he = lambda s: s[::-1]
    lay = Image.new('L', (w, h), 0); d = ImageDraw.Draw(lay)
    def put(txt, y, f, a):
        if a > 0: d.text((w / 2, y * k), he(txt), font=f, fill=int(255 * a), anchor='mm')
    a = float(ss(.25, .7, t) * (1 - ss(3.0, 3.5, t)))
    put('גודאורי, גאורגיה', 470, F('karantina_bold.ttf', 176), a)
    b = float(ss(16.9, 17.5, t))
    put('גודי', 520, F('karantina_bold.ttf', 300), b)
    put('אפליקציית הסקי לגודאורי, בעברית', 705, F('plex_hebrew_bold.ttf', 54), float(ss(17.3, 17.9, t)))
    m = np.asarray(lay, np.float32) / 255
    if m.max() == 0: return im
    sh = cv2.GaussianBlur(m, (0, 0), 16 * k)
    im = im * (1 - .42 * sh[..., None])
    return im * (1 - m[..., None]) + m[..., None] * np.array([1., 1., 1.])


def one(a):
    i, src, dst, clean = a
    im, Z = load(f'{src}/f{i:04d}.exr'); h, w = Z.shape; t = i / FPS
    r, u, f, e = basis(i); k = w / 2 / TANX
    X, Y = np.meshgrid((np.arange(w) + .5 - w / 2) / k, (h / 2 - np.arange(h) - .5) / k)
    d = X[..., None] * r + Y[..., None] * u + f; ln = np.linalg.norm(d, axis=-1); d = d / ln[..., None]
    skyp = Z > 80000; dist = np.where(skyp, 0, np.minimum(Z, 1e5) * (ln if False else 1)); mu = d @ SUN
    # --- glints: single crystals that happen to face the sun, anchored to the ground
    P = e + d * (dist * ln)[..., None]; lum = im.mean(-1)
    cell = np.exp2(np.round(np.log2(np.maximum(dist, .5) / k * 1.6)))
    c = np.floor(P / cell[..., None]).astype(np.int64)
    hsh = (c[..., 0] * 73856093 ^ c[..., 1] * 19349663 ^ c[..., 2] * 83492791 ^ (np.log2(cell) * 7).astype(np.int64) * 2654435761) & 0xFFFFFFFF
    hsh = ((hsh ^ (hsh >> 13)) * 1274126177) & 0xFFFFFFFF; rnd = ((hsh ^ (hsh >> 16)) & 0xFFFFFF) / float(0xFFFFFF)
    ph = np.sin(rnd * 9999 + (P - e) @ np.array([3.1, 2.3, 1.7]) / np.maximum(dist, 1) * 60) * .5 + .5
    g = (rnd > .9990 - .0022 * ss(.2, .95, mu)) * ph ** 3 * (~skyp) * ss(.35, .9, lum) * ss(140, 8, dist) * (im.min(-1) / (im.max(-1) + 1e-6) > .6)
    glint = cv2.GaussianBlur(g.astype(np.float32), (0, 0), .42)[..., None] * np.array([1., .95, .86], np.float32) * 3.2
    # --- air
    hgt = np.clip(1.15 - (P[..., 2] - 1500) / 2600, .35, 1.4)
    beta = np.array([1 / 42000., 1 / 34000., 1 / 25000.]) * 1.15
    tr = np.exp(-(dist * hgt)[..., None] * beta)
    hz = np.array([.50, .60, .76]) * .62 + (np.clip(mu, 0, 1) ** 6)[..., None] * np.array([.62, .46, .30]) * .9 + (np.clip(mu, 0, 1) ** 40)[..., None] * np.array([1., .74, .48]) * 1.1
    # blurred things have a dotted depth: there the air is averaged, or each dot gets its own haze
    lz = np.log(np.minimum(Z, 1e5) + .1).astype(np.float32); odd = (np.abs(cv2.medianBlur(lz, 5) - lz) > .7).astype(np.float32)
    dm = cv2.GaussianBlur(ss(.06, .16, cv2.blur(odd, (9, 9))).astype(np.float32), (0, 0), 2)
    even = lambda q: q * (1 - (dm if q.ndim == 2 else dm[..., None])) + cv2.GaussianBlur(q.astype(np.float32), (0, 0), 3) * (dm if q.ndim == 2 else dm[..., None])
    tr, sky = even(tr), even(skyp.astype(np.float32))
    im = im * tr + hz * (1 - tr)
    # --- sun: disc and glow
    s = (np.exp(-(1 - np.clip(mu, -1, 1)) * 26000) * 60 + np.exp(-(1 - np.clip(mu, -1, 1)) * 900) * 1.3 + np.exp(-(1 - np.clip(mu, -1, 1)) * 60) * .30)
    x_, y_, zz, _ = project((e + SUN * 1e5)[None], i, w, h)
    vis = 0.
    if zz[0] > 0 and -80 < x_[0] < w + 80 and -80 < y_[0] < h + 80:
        x, y = int(np.clip(x_[0], 6, w - 7)), int(np.clip(y_[0], 6, h - 7)); vis = float(skyp[y - 6:y + 7, x - 6:x + 7].mean())
    im = im + (s * (sky + (1 - sky) * .45 * vis))[..., None] * np.array([1., .80, .56]) + glint
    im = ropes.clean(im, Z, i, project)
    # --- thrown snow, lit from behind
    fine, soft = spray(i, w, h, Z)
    lit = np.array([1., .93, .84]) * 1.15 * (1 + 1.1 * np.clip(mu, 0, 1) ** 5)[..., None] + np.array([.16, .21, .30])
    thick = ss(.25, .95, soft)[..., None]
    pl = lit * (1.02 - .34 * thick) + np.array([-.05, -.01, .05]) * thick
    so = soft[..., None] * .80; im = im * (1 - so) + pl * so
    fa = np.clip(fine, 0, 1)[..., None] * .7; im = im * (1 - fa) + lit * 1.25 * fa
    # --- lens
    im = np.nan_to_num(im.astype(np.float32)) * 2 ** EXPO
    b = np.minimum(np.maximum(im - 1.4, 0), 12); bl = 0
    for sg, a in ((3, .30), (12, .20), (48, .14)):
        q = max(1, int(sg / 3)); z = cv2.resize(b, (max(1, w // q), max(1, h // q)), interpolation=cv2.INTER_AREA); bl = bl + a * cv2.resize(cv2.GaussianBlur(z, (0, 0), sg * w / 1080 / q), (w, h))
    im = im + bl * .6
    im = im * (1 - .20 * np.clip((X ** 2 + Y ** 2) / 1.5, 0, 1) ** 1.4)[..., None]
    o = agx(im).astype(np.float32)
    o = o + (o - cv2.GaussianBlur(o, (0, 0), 1.1)) * .22
    l = o.mean(-1, keepdims=True); o = l + (o - l) * 1.10
    if int(os.environ.get('UP', 0)) > w:                                  # delivery size first, so grain and titles are sharp
        W_ = int(os.environ['UP']); h, w = round(h * W_ / w / 2) * 2, W_
        o = np.clip(cv2.resize(o, (w, h), interpolation=cv2.INTER_LANCZOS4), 0, 1); l = o.mean(-1, keepdims=True)
    n = np.random.default_rng(i).normal(0, 1, (h, w, 1)).astype(np.float32); n = cv2.GaussianBlur(n, (0, 0), .7)[..., None]
    o = o + n * .012 * (1 - .6 * l)
    o = titles(np.clip(o, 0, 1), t, clean)
    cv2.imwrite(f'{dst}/p{i:04d}.png', (np.clip(o, 0, 1)[..., ::-1] * 255 + .5).astype(np.uint8)); return i


if __name__ == '__main__':
    src, dst, fr = sys.argv[1:4]; clean = len(sys.argv) > 4; os.makedirs(dst, exist_ok=True)
    ids = [int(f[1:5]) for f in sorted(os.listdir(src)) if f.endswith('.exr')] if fr == 'all' else [int(v) for v in fr.split(',')]
    ids = [i for i in ids if not os.path.exists(f'{dst}/p{i:04d}.png')]
    with Pool(4) as p:
        for i in p.imap_unordered(one, [(i, src, dst, clean) for i in ids]): pass
