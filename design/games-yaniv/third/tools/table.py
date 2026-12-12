#!/usr/bin/env python3
"""The table of the third Yaniv style ("the cabin"): old brushed softwood planks, lit by a fire from the lower left and by
moonlight through a frosted window from the upper right. Everything is computed: a growth-ring model per plank, a height
field, normals, two lights. Writes a base picture (ambient + moon + fire) and a 'fire extra' picture that is screened on
top with a flickering opacity.   python3 table.py <out prefix> [W H scale] """
import sys, math, numpy as np
from PIL import Image
from scipy import ndimage as ndi

def vnoise(h, w, sy, sx, rng, order=3):
    """smooth value noise, feature size (sy, sx) pixels, range about -1..1"""
    gh, gw = int(h / sy) + 4, int(w / sx) + 4
    g = rng.standard_normal((gh, gw)).astype(np.float32)
    z = ndi.zoom(g, (h / (gh - 3) , w / (gw - 3)), order=order, mode='reflect', grid_mode=False)
    oy, ox = rng.integers(0, max(1, z.shape[0] - h + 1)), rng.integers(0, max(1, z.shape[1] - w + 1))
    z = z[oy:oy + h, ox:ox + w]
    if z.shape != (h, w):
        z = np.pad(z, ((0, h - z.shape[0]), (0, w - z.shape[1])), mode='edge')
    return z * 0.6

def fbm(h, w, sy, sx, rng, octs=4, gain=0.5):
    out = np.zeros((h, w), np.float32); a = 1.0; tot = 0
    for o in range(octs):
        out += a * vnoise(h, w, max(1.0, sy / 2 ** o), max(1.0, sx / 2 ** o), rng); tot += a; a *= gain
    return out / tot

def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def build(W=390, H=844, S=3, seed=7, tone='larch', fire=(-80.0, 1080.0, 300.0), light=True):
    rng = np.random.default_rng(seed)
    w, h = int(W * S), int(H * S)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    X, Y = xx / S, yy / S                                   # points
    # ---- planks (grain along x) ----
    edges = [-60.0]
    while edges[-1] < H + 40: edges.append(edges[-1] + rng.uniform(150, 186))
    edges = np.array(edges) + 22
    alb_t = np.zeros((h, w), np.float32)                    # 0 = earlywood, 1 = latewood
    hgt = np.zeros((h, w), np.float32)
    tint = np.zeros((h, w), np.float32)
    knotmask = np.zeros((h, w), np.float32)
    kcr = np.zeros((h, w), np.float32)
    grime = np.zeros((h, w), np.float32)
    seam = np.ones((h, w), np.float32)
    knots_all = []
    for i in range(len(edges) - 1):
        y0, y1 = edges[i], edges[i + 1]
        m = (Y >= y0) & (Y < y1)
        if not m.any(): continue
        r0, r1 = int(max(0, y0 * S)), int(min(h, y1 * S)); ph = r1 - r0
        if ph <= 0: continue
        u = X[r0:r1]; v = Y[r0:r1] - (y0 + y1) / 2
        pr = np.random.default_rng(seed * 100 + i)
        v0 = pr.uniform(-60, 60)                             # where the pith passes under the board
        d0 = pr.uniform(22, 60); slope = pr.choice([-1, 1]) * pr.uniform(0.035, 0.10)
        wob = fbm(ph, w, 9999, 520 * S, pr, 2)[0:1, :] * 9   # the trunk is never straight
        depth = np.maximum(9.0, d0 + slope * (u - W / 2) + wob)
        # knots: the grain flows around them
        nk = 0
        vv = v.copy(); kn = []
        for k in range(nk):
            ku, kv, ks = pr.uniform(20, W - 20), pr.uniform(-(y1 - y0) / 2 + 30, (y1 - y0) / 2 - 30), pr.uniform(6.5, 10.5)
            kn.append((ku, kv, ks)); knots_all.append((ku, kv + (y0 + y1) / 2, ks))
            du, dv = (u - ku), (v - kv)
            g = np.exp(-(du * du / (ks * 6.5) ** 2 + dv * dv / (ks * 3.0) ** 2))
            vv = vv + np.tanh(dv / (ks * 0.7)) * ks * 3.0 * g
        warp = fbm(ph, w, 40 * S, 520 * S, pr, 3) * 3.4 + fbm(ph, w, 7 * S, 150 * S, pr, 3) * 0.75 + vnoise(ph, w, 1.6 * S, 60 * S, pr) * 0.22
        R = np.sqrt((vv - v0) ** 2 + depth ** 2) + warp
        rw = pr.uniform(3.0, 4.4)                            # ring width, points
        rings = R / rw
        rings = rings + 0.42 * np.sin(rings * 0.83 + pr.uniform(0, 6)) + 0.25 * np.sin(rings * 0.31 + pr.uniform(0, 6))   # wide and narrow years
        p = rings - np.floor(rings)
        aa = 0.6 / (rw * S)                                  # one pixel of ring phase, to soften the jump
        late = (0.30 * smooth(p, 0.05, 0.9) + 0.70 * smooth(p, 0.58, 0.97) ** 1.6) * (1 - smooth(p, 1 - 2.5 * aa, 1.0))
        fade = 0.62 + 0.38 * np.clip(fbm(ph, w, 14 * S, 120 * S, pr, 2) * 1.6 + 0.5, 0, 1)   # a ring is never the same strength all along
        late = late * fade
        t = late
        hh = late * 1.0
        for (ku, kv, ks) in kn:                              # the knot itself: tight dark rings, a crack
            du, dv = (u - ku), (v - kv)
            rr = np.sqrt((du / 1.45) ** 2 + dv ** 2) * (1 + 0.10 * np.sin(np.arctan2(dv, du) * 3 + ks))
            inside = 1 - smooth(rr, ks * 0.82, ks * 1.05)
            kr = (rr / 1.25 + fbm(ph, w, 3 * S, 3 * S, pr, 2) * 0.5)
            kp = kr - np.floor(kr)
            ktone = 0.35 + 0.35 * smooth(kp, 0.35, 0.95) + 0.5 * smooth(rr, ks * 0.62, ks * 0.9)
            t = t * (1 - inside) + ktone * inside
            halo = np.exp(-(rr / (ks * 1.9)) ** 2) * (1 - inside)
            t = t + halo * 0.28
            crack = np.zeros_like(rr)
            for q_ in range(pr.integers(2, 5)):
                th = pr.uniform(0, math.pi)
                dd = np.abs(-math.sin(th) * du + math.cos(th) * dv)
                al = (math.cos(th) * du + math.sin(th) * dv)
                crack = np.maximum(crack, np.exp(-(dd / 0.13) ** 2) * (al > 0) * (al < ks * pr.uniform(0.35, 0.8)))
            crack = crack * inside
            kcr[r0:r1] = np.maximum(kcr[r0:r1], crack)
            hh = hh * (1 - inside) + (0.6 + 0.4 * kp) * inside
            knotmask[r0:r1] = np.maximum(knotmask[r0:r1], inside)
        alb_t[r0:r1] = t
        hgt[r0:r1] = hh
        tint[r0:r1] = pr.uniform(-1, 1)
        # the plank's rounded edges and the gap between planks
        de = np.minimum(Y[r0:r1] - y0, y1 - Y[r0:r1])
        hgt[r0:r1] -= 2.2 * (1 - smooth(de, 0.0, 2.2))
        seam[r0:r1] = smooth(de, 0.15, 0.75)
        grime[r0:r1] = (1 - smooth(de, 0.0, 9.0)) * (0.55 + 0.45 * np.clip(fbm(ph, w, 6 * S, 40 * S, pr, 2) * 2 + 0.5, 0, 1))
    # ---- fibre, pores, blotches ----
    fibre = vnoise(h, w, 0.45 * S, 150 * S, rng) * 0.9 + vnoise(h, w, 0.8 * S, 60 * S, rng) * 0.6 + vnoise(h, w, 0.7 * S, 14 * S, rng) * 0.35
    blotch = fbm(h, w, 60 * S, 200 * S, rng, 3)
    pores = smooth(vnoise(h, w, 1.0, 9 * S, rng, order=1) + vnoise(h, w, 1.3, 22 * S, rng) * 0.6, 0.62, 0.9)
    # ---- wear: scratches (fine grooves), dents ----
    scr = np.zeros((h, w), np.float32)
    from PIL import ImageDraw
    im = Image.new('F', (w, h), 0.0); dr = ImageDraw.Draw(im)
    for k in range(int(46 * W * H / (390 * 844))):
        x0, y0 = rng.uniform(0, w), rng.uniform(0, h)
        ang = rng.normal(0.0, 0.5) if rng.random() < 0.6 else rng.uniform(0, math.pi)
        ln = rng.uniform(14, 120) * S * (0.5 if rng.random() < 0.5 else 1)
        cur = rng.normal(0, 0.0009)
        pts = []
        for s_ in np.linspace(0, 1, 12):
            a2 = ang + cur * ln * s_
            pts.append((x0 + math.cos(a2) * ln * s_, y0 + math.sin(a2) * ln * s_))
        dr.line(pts, fill=float(rng.uniform(0.25, 1.0)), width=1 if rng.random() < 0.8 else 2)
    scr = ndi.gaussian_filter(np.array(im, np.float32), 0.6)
    dents = np.zeros((h, w), np.float32)
    for k in range(int(22 * W * H / (390 * 844))):
        cx, cy, r = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(1.2, 3.6) * S * 0.5
        y0_, y1_, x0_, x1_ = int(max(0, cy - 4 * r)), int(min(h, cy + 4 * r)), int(max(0, cx - 4 * r)), int(min(w, cx + 4 * r))
        if y1_ <= y0_ or x1_ <= x0_: continue
        gy, gx = np.mgrid[y0_:y1_, x0_:x1_]
        dents[y0_:y1_, x0_:x1_] += np.exp(-(((gx - cx) / (r * rng.uniform(1, 2.6))) ** 2 + ((gy - cy) / r) ** 2))
    # ---- albedo ----
    tones = {
        'larch': ((0.66, 0.40, 0.185), (0.235, 0.108, 0.042)),
        'pale': ((0.80, 0.555, 0.30), (0.44, 0.235, 0.105)),
        'honey': ((0.86, 0.64, 0.36), (0.56, 0.33, 0.15)),
        'walnut': ((0.50, 0.32, 0.19), (0.20, 0.105, 0.055)),
        'smoke': ((0.40, 0.29, 0.21), (0.13, 0.085, 0.06)),
    }
    early, lat = [np.array(c, np.float32) for c in tones[tone]]
    t = np.clip(alb_t + pores * 0.22, 0, 1.0)
    alb = early[None, None, :] * (1 - t[..., None]) + lat[None, None, :] * t[..., None]
    alb *= (1 + 0.26 * fibre[..., None] + 0.05 * vnoise(h, w, 1.0, 6 * S, rng, order=1)[..., None])   # the long fibres
    wear = fbm(h, w, 120 * S, 160 * S, rng, 2)
    alb *= (1 + 0.15 * blotch[..., None] + 0.10 * wear[..., None])
    hue = (tint * 0.05 + blotch * 0.03)[..., None] * np.array((1.0, 0.0, -1.2), np.float32)[None, None, :]
    alb *= (1 + hue)                                          # some boards are redder, some yellower
    kcol = np.array((0.20, 0.075, 0.03), np.float32)
    km = knotmask[..., None]
    alb = alb * (1 - km * 0.8) + kcol[None, None, :] * km * 0.8 * (0.5 + 2.6 * (1 - t[..., None]))
    alb *= (1 - 0.6 * kcr[..., None])
    alb *= (1 - 0.42 * grime[..., None])                      # years of hands and dust settle along the joints
    alb *= (1 - 0.30 * np.clip(dents, 0, 1)[..., None])
    alb *= (1 + 0.22 * scr[..., None])                       # a fresh scratch is paler than the oiled surface
    alb *= (0.25 + 0.75 * seam[..., None])
    # warm-brown patina in the grooves
    # ---- height and normals ----
    hf = hgt * 0.20 + ndi.gaussian_filter(fibre, (0.5 * S, 0)) * 0.50 - scr * 0.9 - np.clip(dents, 0, 1) * 1.6 - pores * 0.5 - kcr * 1.5
    hf = ndi.gaussian_filter(hf, (0.42 * S, 0.3 * S))
    gy, gx = np.gradient(hf)
    kN = 0.42 * S / 3
    nx, ny, nz = -gx * kN * 3, -gy * kN * 3, np.ones_like(hf)
    nl = np.sqrt(nx * nx + ny * ny + nz * nz); nx, ny, nz = nx / nl, ny / nl, nz / nl
    if not light:
        return alb, (nx, ny, nz), dict(X=X, Y=Y, S=S, knots=knots_all)
    # ---- the fire: a warm light low in the lower left ----
    fx, fy, fz = fire
    lx, ly, lz = fx - X, fy - Y, np.full_like(X, fz)
    d = np.sqrt(lx * lx + ly * ly + lz * lz); lx, ly, lz = lx / d, ly / d, lz / d
    att = 1.0 / (1.0 + (d / 330.0) ** 2.7)
    ndl = np.clip(nx * lx + ny * ly + nz * lz, 0, 1)
    hx, hy, hz = lx, ly, lz + 1.0
    hl = np.sqrt(hx * hx + hy * hy + hz * hz); hx, hy, hz = hx / hl, hy / hl, hz / hl
    ndh = np.clip(nx * hx + ny * hy + nz * hz, 0, 1)
    gloss = 1 - 0.75 * t                                     # the worn earlywood between the ridges holds the oil
    spec_f = (ndh ** 30) * 0.9 * gloss + (ndh ** 8) * 0.16
    e0 = float((np.clip(lz, 0, 1) * att).max())
    fire_d = ndl * att / e0
    fire_s = spec_f * att / e0 * 0.55
    warm = np.array((1.0, 0.70, 0.42), np.float32)
    warm_s = np.array((1.0, 0.80, 0.56), np.float32)
    # ---- the moon through the window: a slanted patch of panes, frost in the corners ----
    return alb, (nx, ny, nz), dict(X=X, Y=Y, S=S, fire_d=fire_d, fire_s=fire_s, warm=warm, warm_s=warm_s, t=t, gloss=gloss, rng=rng, knots=knots_all)

def moon_patch(X, Y, S, rng, quad=None, cols=3, rows=2, blur=4.5):
    """quad: top y, bottom y, top x0, top x1, shear (how far left the bottom is)"""
    h, w = X.shape
    ty, by, tx0, tx1, sh = quad or (84.0, 448.0, 168.0, 430.0, 126.0)
    f = (Y - ty) / (by - ty)                                 # 0 at the top edge of the patch, 1 at the bottom
    xs = X + sh * f                                          # un-shear
    g = (xs - tx0) / (tx1 - tx0)
    inside = (f > 0) & (f < 1) & (g > 0) & (g < 1)
    m = inside.astype(np.float32)
    bar_c = 0.017 * 3 / cols; bar_r = 0.021
    for c in range(1, cols): m *= (np.abs(g - c / cols) > bar_c)
    for r in range(1, rows): m *= (np.abs(f - r / rows) > bar_r)
    # frost: it grows from the lower corners and the bottom edge of every pane
    pf = (f * rows) % 1.0; pg = (g * cols) % 1.0
    n1 = fbm(h, w, 7 * S, 7 * S, rng, 4); n2 = fbm(h, w, 2.2 * S, 2.2 * S, rng, 3); n3 = fbm(h, w, 24 * S, 24 * S, rng, 2)
    corner = np.maximum(0, 1 - np.sqrt((np.minimum(pg, 1 - pg) * 2.1) ** 2 + ((1 - pf) * 1.25) ** 2))
    edge = np.clip(1 - (1 - pf) * 5.5, 0, 1) * 0.7 + np.clip(1 - np.minimum(pg, 1 - pg) * 9, 0, 1) * 0.35 + np.clip(1 - pf * 12, 0, 1) * 0.2
    frost = np.clip(corner * 1.7 + edge * 1.25 + n1 * 0.6 + n3 * 0.3 - 0.36, 0, 1)
    frost = smooth(frost + n2 * 0.3, 0.14, 0.56)
    m = m * (1 - 0.80 * frost) * (1 - 0.25 * smooth(n2, 0.0, 0.5) * frost)
    m *= (0.86 + 0.14 * np.clip(n3 * 1.5 + 0.5, 0, 1))        # old glass is never even
    m = ndi.gaussian_filter(m, blur * S * 0.5)
    m = 0.6 * m + 0.4 * ndi.gaussian_filter(m, blur * S * 2.2)   # light that has crossed a room is never crisp
    return m, dict(ty=ty, by=by, tx0=tx0, tx1=tx1, sh=sh, cols=cols, rows=rows)

def tonemap(c):
    c = np.clip(c, 0, None)
    c = c / (1 + c * 0.25)                                    # a soft shoulder
    g = np.clip(c, 0, 1) ** (1 / 2.2)
    return np.clip(g + 0.10 * np.sin((g - 0.5) * 2 * math.pi) * -0.5 * 0.0 + (g * g * (3 - 2 * g) - g) * 0.55, 0, 1)   # a little S for depth

def render(prefix, W=390, H=844, S=3, seed=7, tone='larch', fire=(-80.0, 1080.0, 300.0), quad=None, moon_k=1.0, fire_k=1.0, q=88):
    alb, (nx, ny, nz), o = build(W, H, S, seed, tone, fire)
    X, Y = o['X'], o['Y']
    m, geo = moon_patch(X, Y, S, np.random.default_rng(seed + 5), quad)
    ml = np.array((0.42, -0.50, 0.76), np.float32); ml /= np.linalg.norm(ml)
    ndl = np.clip(nx * ml[0] + ny * ml[1] + nz * ml[2], 0, 1)
    hv = ml + np.array((0, 0, 1), np.float32); hv /= np.linalg.norm(hv)
    ndh = np.clip(nx * hv[0] + ny * hv[1] + nz * hv[2], 0, 1)
    cool = np.array((0.20, 0.44, 1.0), np.float32) * 1.45
    moon_d = ndl * m * 0.27 * moon_k
    moon_s = (ndh ** 26) * m * 0.06 * o['gloss'] * moon_k
    amb = np.array((0.010, 0.009, 0.014), np.float32)
    sky = (0.016 * np.clip(1 - Y / H, 0, 1) ** 1.5)[..., None] * cool[None, None, :]   # the cold end of the room
    fd, fs = o['fire_d'] * fire_k, o['fire_s'] * fire_k
    FK = 1.05
    base = alb * (amb[None, None, :] + sky + moon_d[..., None] * cool[None, None, :] + FK * 0.80 * fd[..., None] * o['warm'][None, None, :]) \
        + moon_s[..., None] * cool[None, None, :] + FK * 0.80 * fs[..., None] * o['warm_s'][None, None, :]
    full = base + alb * (FK * 0.20 * fd[..., None] * o['warm'][None, None, :]) + FK * 0.20 * fs[..., None] * o['warm_s'][None, None, :]
    hot = base + alb * (FK * 0.75 * fd[..., None] * o['warm'][None, None, :]) + FK * 0.75 * fs[..., None] * o['warm_s'][None, None, :]
    b8, f8, h8 = tonemap(base), tonemap(full), tonemap(hot)
    # 'screen' of base and extra gives full:  1-(1-b)(1-e) = f  ->  e = 1-(1-f)/(1-b)
    e8 = np.clip(1 - (1 - h8) / np.maximum(1e-3, 1 - b8), 0, 1)
    def save(a, name, qq=q):
        Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(name, quality=qq, subsampling=0 if name.endswith('.jpg') else None)
    save(b8, prefix + '-base.jpg'); save(e8, prefix + '-fire.jpg', 80); save(f8, prefix + '-full.jpg')
    Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8)).save(prefix + '-moon.png')
    return geo

if __name__ == '__main__':
    pre = sys.argv[1]
    a = sys.argv[2:]
    W, H, S = (int(a[0]), int(a[1]), float(a[2])) if len(a) >= 3 else (390, 844, 3)
    tone = a[3] if len(a) > 3 else 'larch'
    print(render(pre, W, H, S, tone=tone))
