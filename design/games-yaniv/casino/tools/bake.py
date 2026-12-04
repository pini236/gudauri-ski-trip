#!/usr/bin/env python3
"""Bakes the card room's materials into small pictures: design/games-yaniv/prototype-casino/tex/.

Nothing here is a photograph. Every surface is a height field and an albedo computed from noise, then lit per pixel by ONE light,
the lamp over the table, the way a renderer would: felt (fibres, nap, wear, the print sunk into it), the rail (mahogany under
varnish, a brass inlay, a stitched leather pad), the light itself
(a pool with a soft edge and a cool dark room), and the card stock (paper tooth, the embossed finish that breaks the gloss).

A build ships these pictures as they are (or re-bakes them per screen class): this is the "baked texture" half of the look.
The moving half (shadows, gloss, the reflection on brass) is in club.css and mat-club.js.

Usage: python3 design/games-yaniv/casino/tools/bake.py [felt rail light small debug]   (no argument = everything)
Needs numpy and Pillow. All sizes are in points of the 390 x 844 stage; pictures are baked at 2 pixels to the point.
"""
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
OUT = os.path.join(R, 'prototype-casino', 'tex')
os.makedirs(OUT, exist_ok=True)
S = 2                      # pixels to the point
SW, SH = 390, 844          # the stage, in points
LAMP = (195.0, 440.0, 300.0)   # where the bulb is: x, y on the stage and its height over the felt, in points
POOL = (232.0, 452.0)      # the shade cuts the light: full inside the first radius, the room's own dimness beyond the second
rng = np.random.default_rng(11)

# ---------------------------------------------------------------- small tools
def lin(c):                # sRGB 0..255 -> linear 0..1
    c = np.asarray(c, dtype=np.float64) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)

def srgb(x):               # linear 0..1 -> sRGB 0..1
    x = np.clip(x, 0, 1)
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(x, 1 / 2.4) - 0.055)

def to8(x, dither=True):
    x = srgb(x) * 255.0
    if dither: x = x + rng.uniform(-0.5, 0.5, x.shape)
    return np.clip(np.round(x), 0, 255).astype(np.uint8)

def freqs(shape):
    return np.fft.fftfreq(shape[0])[:, None], np.fft.rfftfreq(shape[1])[None, :]

def noise(shape, flt, seed=None):
    """white noise through a filter given in cycles per pixel; periodic, zero mean, unit deviation"""
    g = np.random.default_rng(seed) if seed is not None else rng
    F = np.fft.rfft2(g.standard_normal(shape))
    fy, fx = freqs(shape)
    F *= flt(fy, fx); F[0, 0] = 0
    o = np.fft.irfft2(F, s=shape)
    return o / (o.std() + 1e-12)

def band(f0, w):           # a ring in the spectrum: features about 1/f0 pixels across
    return lambda fy, fx: np.exp(-((np.hypot(fx, fy) - f0) / w) ** 2)

def low(fc):
    return lambda fy, fx: np.exp(-(np.hypot(fx, fy) / fc) ** 2)

def streak(theta, sl, ss, hp=0.0):
    """long along theta (sl pixels), short across (ss pixels): fibres, brush marks, grain"""
    c, s = math.cos(theta), math.sin(theta)
    def f(fy, fx):
        p = fx * c + fy * s; q = -fx * s + fy * c
        g = np.exp(-2 * math.pi ** 2 * ((sl * p) ** 2 + (ss * q) ** 2))
        if hp: g = g * (1 - np.exp(-(np.hypot(fx, fy) / hp) ** 2))
        return g
    return f

def blur(a, sigma):
    """gaussian blur, periodic (pad first when the edges matter)"""
    if sigma <= 0: return a
    fy, fx = freqs(a.shape[:2])
    g = np.exp(-2 * math.pi ** 2 * sigma ** 2 * (fx ** 2 + fy ** 2))
    if a.ndim == 2: return np.fft.irfft2(np.fft.rfft2(a) * g, s=a.shape)
    return np.stack([np.fft.irfft2(np.fft.rfft2(a[..., i]) * g, s=a.shape[:2]) for i in range(a.shape[2])], -1)

def blur_pad(a, sigma):
    p = int(sigma * 3) + 2
    pad = [(p, p), (p, p)] + ([(0, 0)] if a.ndim == 3 else [])
    return blur(np.pad(a, pad, mode='edge'), sigma)[p:-p, p:-p]

def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def normals(h, k):
    gy, gx = np.gradient(h)
    n = np.stack([-k * gx, -k * gy, np.ones_like(h)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True)

def light_dir(xs, ys, z=0.0):
    """unit vector from every surface point to the lamp, and the distance on the felt (points)"""
    dx, dy, dz = LAMP[0] - xs, LAMP[1] - ys, LAMP[2] - z
    d = np.sqrt(dx * dx + dy * dy + dz * dz)
    return np.stack([dx / d, dy / d, dz / d], -1), np.hypot(dx, dy)

def lamp_level(xs, ys):
    """how much of the lamp reaches a point of the table, 0..1, linear: inverse square, the cosine, and the shade's cut"""
    d2 = (xs - LAMP[0]) ** 2 + (ys - LAMP[1]) ** 2
    f = (LAMP[2] ** 2 / (LAMP[2] ** 2 + d2)) ** 1.5
    return f * (1 - sstep(POOL[0], POOL[1], np.sqrt(d2)))

def grid(w, h, x0=0.0, y0=0.0, s=S):
    ys, xs = np.mgrid[0:h, 0:w]
    return x0 + (xs + 0.5) / s, y0 + (ys + 0.5) / s

def save(name, arr, q=80, lossless=False):
    im = Image.fromarray(arr)
    p = os.path.join(OUT, name)
    if name.endswith('.webp'): im.save(p, 'WEBP', quality=q, method=6, lossless=lossless)
    elif name.endswith('.jpg'): im.save(p, 'JPEG', quality=q, optimize=True)
    else: im.save(p, optimize=True)
    print('%-18s %4d x %-4d %6.1f KB' % (name, arr.shape[1], arr.shape[0], os.path.getsize(p) / 1024))
    return p

# the inner edge of the rail, where the felt ends: the table is an oval, so both edges bow away from the middle
def rail_top(x):  return 27.0 + 15.0 * ((x - 195.0) / 195.0) ** 2
def rail_bot(x):  return 815.0 - 13.0 * ((x - 195.0) / 195.0) ** 2

# ---------------------------------------------------------------- the felt
SUITS = None
def suit_paths():
    """the four suits for the print, read from the deck generator so the table and the cards agree"""
    global SUITS
    if SUITS is None:
        import re
        src = open(os.path.join(R, 'prototype-casino', 'src', 'deck-club.js'), encoding='utf-8').read()
        SUITS = {}
        m = re.search(r'var SUIT = \{(.*?)\};', src, re.S)
        if m:
            for k, d in re.findall(r"([SHDC]):\s*'([^']+)'", m.group(1)): SUITS[k] = d
    return SUITS

def path_poly(d, n=10):
    """a tiny SVG path flattener (M L H V C S Z, absolute and relative, arcs as lines): enough for the suit shapes"""
    import re
    tok = re.findall(r'[MmLlHhVvCcSsQqTtAaZz]|-?\d*\.?\d+(?:e-?\d+)?', d)
    i, cmd, pts, polys, x, y, sx, sy, px, py = 0, None, [], [], 0.0, 0.0, 0.0, 0.0, None, None
    def num():
        nonlocal i
        v = float(tok[i]); i += 1; return v
    while i < len(tok):
        if re.match(r'[A-Za-z]', tok[i]): cmd = tok[i]; i += 1
        rel = cmd.islower(); c = cmd.upper()
        if c == 'Z':
            if pts: polys.append(pts)
            pts = []; x, y = sx, sy; px = None; continue
        if c == 'M':
            if pts: polys.append(pts)
            nx, ny = num(), num(); x, y = (x + nx, y + ny) if rel else (nx, ny); sx, sy = x, y; pts = [(x, y)]; cmd = 'l' if rel else 'L'; px = None
        elif c == 'L':
            nx, ny = num(), num(); x, y = (x + nx, y + ny) if rel else (nx, ny); pts.append((x, y)); px = None
        elif c == 'H':
            nx = num(); x = x + nx if rel else nx; pts.append((x, y)); px = None
        elif c == 'V':
            ny = num(); y = y + ny if rel else ny; pts.append((x, y)); px = None
        elif c in 'CS':
            if c == 'C': x1, y1 = num(), num()
            x2, y2, x3, y3 = num(), num(), num(), num()
            if rel:
                if c == 'C': x1 += x; y1 += y
                x2 += x; y2 += y; x3 += x; y3 += y
            if c == 'S': x1, y1 = (2 * x - px, 2 * y - py) if px is not None else (x, y)
            for t in np.linspace(0, 1, n + 1)[1:]:
                u = 1 - t
                pts.append((u ** 3 * x + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t ** 3 * x3, u ** 3 * y + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t ** 3 * y3))
            px, py = x2, y2; x, y = x3, y3
        elif c in 'QT':
            if c == 'Q': x1, y1 = num(), num()
            x3, y3 = num(), num()
            if rel:
                if c == 'Q': x1 += x; y1 += y
                x3 += x; y3 += y
            if c == 'T': x1, y1 = (2 * x - px, 2 * y - py) if px is not None else (x, y)
            for t in np.linspace(0, 1, n + 1)[1:]:
                u = 1 - t; pts.append((u * u * x + 2 * u * t * x1 + t * t * x3, u * u * y + 2 * u * t * y1 + t * t * y3))
            px, py = x1, y1; x, y = x3, y3
        elif c == 'A':
            num(); num(); num(); num(); num(); nx, ny = num(), num(); x, y = (x + nx, y + ny) if rel else (nx, ny); pts.append((x, y)); px = None
    if pts: polys.append(pts)
    return polys

def print_mask(ss=3):
    """what is printed on the cloth, as coverage 0..1 at S pixels to the point: a fine double ring where the cards meet with the four
    suits at its points, the box where the deck lies, and a line that follows the rail"""
    k = S * ss
    im = Image.new('L', (SW * k, SH * k), 0); d = ImageDraw.Draw(im)
    cx, cy, rx, ry = 195, 372, 172, 140
    def oval(ax, ay, w, v=255): d.ellipse([(cx - ax) * k, (cy - ay) * k, (cx + ax) * k, (cy + ay) * k], outline=v, width=max(1, round(w * k)))
    oval(rx, ry, 1.15); oval(rx - 4.4, ry - 4.4, 0.45, 150)
    ends = (('S', cx, cy - ry), ('H', cx + rx, cy), ('C', cx, cy + ry), ('D', cx - rx, cy))
    for s_, x, y in ends: d.ellipse([(x - 13.5) * k, (y - 13.5) * k, (x + 13.5) * k, (y + 13.5) * k], fill=0)     # the oval opens for the four suits
    sp = suit_paths()
    for s_, x, y in ends:
        if s_ not in sp: continue
        sc = 17.0 / 24
        for poly in path_poly(sp[s_]): d.polygon([((x + (px - 12) * sc) * k, (y + (py - 12) * sc) * k) for px, py in poly], fill=235)
    def rrect(x0, y0, x1, y1, r, w, v):
        d.rounded_rectangle([x0 * k, y0 * k, x1 * k, y1 * k], radius=r * k, outline=v, width=max(1, round(w * k)))
    rrect(54.5, 327.5, 117.5, 416.5, 5, 0.8, 150)                    # where the deck lies
    xs = np.linspace(-10, 400, 400)                                  # the line that follows the rail, 11 points in
    for f, off, w, v in ((rail_top, 11.5, 1.0, 230), (rail_top, 14.6, 0.4, 140), (rail_bot, -11.5, 1.0, 230), (rail_bot, -14.6, 0.4, 140)):
        d.line([(x * k, (f(x) + off) * k) for x in xs], fill=v, width=max(1, round(w * k)))
    im = im.resize((SW * S, SH * S), Image.LANCZOS)
    return np.asarray(im, dtype=np.float64) / 255.0

def wear_map(xs, ys):
    """where hands and cards have polished the nap: in front of each player, where the cards are thrown, under the deck"""
    def spot(cx, cy, rx, ry, a): return a * np.exp(-(((xs - cx) / rx) ** 2 + ((ys - cy) / ry) ** 2))
    w = spot(195, 655, 175, 62, .85) + spot(236, 368, 62, 50, .6) + spot(86, 372, 30, 44, .5) + spot(195, 170, 185, 34, .45)
    w = w + spot(195, 520, 150, 60, .25)                              # the sweep between the pile and the hand
    brk = noise(xs.shape, low(0.006), 5) * 0.5 + noise(xs.shape, streak(math.radians(78), 90, 7), 6) * 0.5
    return np.clip(w * (0.72 + 0.34 * brk), 0, 1)

def felt():
    h, w = SH * S, SW * S
    xs, ys = grid(w, h)
    # the nap: short fibres lying every way, a finer fuzz over them, clumps under them
    fib = None
    for i in range(8):
        f = noise((h, w), streak(math.pi * i / 8 + rng.uniform(-.12, .12), rng.uniform(2.4, 4.2), 0.5, hp=0.05))
        fib = f if fib is None else np.maximum(fib, f)
    fib = (fib - fib.mean()) / fib.std()
    fuzz = noise((h, w), band(0.36, 0.13))
    clump = noise((h, w), band(0.07, 0.045))
    blotch = noise((h, w), low(0.016))
    drift = noise((h, w), low(0.0035))
    brush = noise((h, w), streak(math.radians(64), 150, 9))            # the last time someone brushed the cloth
    wear = wear_map(xs, ys)
    height = (0.62 * fib + 0.34 * fuzz + 0.5 * clump) * (1 - 0.45 * wear)
    n = normals(height, 0.36)
    L, dist = light_dir(xs, ys)
    shade = np.clip((n * L).sum(-1) / L[..., 2], 0.25, 2.2)            # 1 where the cloth is flat: only the relief, not the fall-off
    # colour: a deep baize green, each tuft a little different
    g0, gy, gb = lin([21, 98, 62]), lin([30, 103, 55]), lin([15, 91, 68])
    t = np.clip(0.5 + 0.20 * blotch + 0.16 * clump, 0, 1)[..., None]
    alb = g0 * (1 - np.abs(2 * t - 1)) + np.where(t > 0.5, gy, gb) * np.abs(2 * t - 1) * 0.5 + g0 * np.abs(2 * t - 1) * 0.5
    lum = 1 + 0.075 * fib + 0.05 * fuzz + 0.030 * clump + 0.014 * blotch + 0.03 * drift + 0.03 * brush
    alb = alb * lum[..., None]
    worn = lin([92, 132, 88])                                         # worn nap is paler, flatter and catches more light
    alb = alb * (1 - 0.30 * wear[..., None]) + worn * (0.30 * wear[..., None]) * (1 + 0.05 * fuzz[..., None])
    # the print sinks into the nap: ink sits on the fibre tips, and it is rubbed thin where hands rest
    pm = print_mask()
    cov = pm * np.clip(0.50 + 0.26 * fib + 0.14 * fuzz, 0.12, 1) * (1 - 0.72 * np.clip(wear * 1.25, 0, 1))
    ink = lin([226, 196, 120])
    alb = alb * (1 - 0.86 * cov[..., None]) + ink * (0.86 * cov[..., None])
    # lint and dust: a few pale hairs, a few specks
    li = Image.new('L', (w, h), 0); d = ImageDraw.Draw(li)
    for _ in range(80):
        x, y, a = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(0, 6.28); pts = [(x, y)]
        for _s in range(int(rng.integers(3, 9))):
            a += rng.uniform(-.7, .7); x += math.cos(a) * 1.5; y += math.sin(a) * 1.5; pts.append((x, y))
        d.line(pts, fill=int(rng.uniform(50, 150)), width=1)
    for _ in range(300):
        x, y = rng.uniform(0, w), rng.uniform(0, h); d.point((x, y), fill=int(rng.uniform(50, 170)))
    lint = blur_pad(np.asarray(li, dtype=np.float64) / 255.0, 0.55)
    alb = alb + lint[..., None] * lin([150, 170, 140]) * 0.5
    col = alb * shade[..., None]
    save('felt.webp', to8(col), q=82)
    return col

# ---------------------------------------------------------------- the rail
def wood_tex(h, w, seed):
    """mahogany: long grain, darker figure, open pores, a ribbon stripe; returns albedo (h, w, 3) linear and a small relief"""
    sh = (h, w)
    grain = noise(sh, streak(0.0, 60, 1.2), seed)
    fine = noise(sh, streak(0.0, 16, 0.55, hp=0.08), seed + 1)
    fig = noise(sh, streak(0.05, 220, 9), seed + 2)
    ribbon = noise(sh, streak(math.radians(86), 26, 60), seed + 3)                # the shimmer across the grain
    pores = noise(sh, streak(0.0, 7, 0.45, hp=0.2), seed + 4)
    pores = np.clip(pores - 1.25, 0, None)
    t = np.clip(0.5 + 0.20 * grain + 0.10 * fine + 0.26 * fig + 0.07 * ribbon, 0, 1)[..., None]
    dark, mid, lightc = lin([74, 26, 12]), lin([142, 60, 24]), lin([196, 104, 44])
    alb = np.where(t < 0.5, dark + (mid - dark) * (t * 2), mid + (lightc - mid) * (t * 2 - 1))
    alb = alb * (1 - 0.55 * np.clip(pores, 0, 1)[..., None])
    return alb, 0.02 * fine - 0.05 * np.clip(pores, 0, 1)

def leather_tex(h, w, seed):
    """a fine-grained hide: the grain is at the edge of what the eye resolves, with slow wrinkles under it"""
    n1 = noise((h, w), band(0.20, 0.09), seed); n2 = noise((h, w), band(0.42, 0.1), seed + 1); wr = noise((h, w), streak(0.25, 30, 5), seed + 2)
    relief = 0.5 * n1 + 0.3 * n2 + 0.8 * wr
    alb = lin([34, 15, 12]) * (1 + 0.06 * n1[..., None] + 0.08 * noise((h, w), low(0.02), seed + 3)[..., None])
    return alb, relief

def ggx(nh, rough):
    a = rough * rough; a2 = a * a
    return a2 / (math.pi * ((nh * nh) * (a2 - 1) + 1) ** 2)

def rail(which):
    """one rail, far ('top') or near ('bot'), as two pictures: what the lamp lights evenly (goes under the light) and what glints
    (goes over it). From the felt outwards: a shadow line, a brass inlay, mahogany under varnish, a seam with stitches, the leather pad.
    Computed at twice the size and reduced, so the long shallow curves have no steps."""
    top = which == 'top'; ss = 2; k = S * ss
    y0, hh = (0.0, 62.0) if top else (786.0, 58.0)
    w, h = SW * k, int(hh * k)
    xs, ys = grid(w, h, 0.0, y0, k)
    edge = rail_top(xs) if top else rail_bot(xs)
    slope = (30.0 if top else -26.0) * (xs - 195.0) / 195.0 ** 2
    d = ((edge - ys) if top else (ys - edge)) / np.sqrt(1 + slope ** 2)   # points into the rail, across it
    u = xs
    B0, B1, W0, W1, SE = 0.9, 3.3, 4.0, 20.5, 22.0
    is_gap = (d >= 0) & (d < B0) | (d >= B1) & (d < W0)
    is_brass = (d >= B0) & (d < B1)
    is_wood = (d >= W0) & (d < W1)
    is_seam = (d >= W1) & (d < SE)
    is_pad = d >= SE
    # heights in points: the wood is a crowned band that rolls down to the felt, the pad swells up behind the seam
    tw = np.clip((d - W0) / (W1 - W0), 0, 1)
    z_wood = 2.6 * (1 - (1 - np.clip(tw / 0.42, 0, 1)) ** 2.2) - 0.9 * np.clip((tw - 0.42) / 0.58, 0, 1) ** 2
    tb = np.clip((d - B0) / (B1 - B0), 0, 1)
    z_brass = 0.55 + 0.30 * np.sin(tb * math.pi) ** 0.5
    tp = np.clip((d - SE) / 26.0, 0, 1)
    z_pad = 1.2 + 9.5 * np.sqrt(np.clip(1 - (1 - tp) ** 2, 0, 1))
    z = np.where(is_wood, z_wood, np.where(is_brass, z_brass, np.where(is_pad, z_pad, 0.0)))
    z = np.where(is_seam, 0.9 - 0.9 * np.sin(np.clip((d - W1) / (SE - W1), 0, 1) * math.pi), z)
    walb, wrel = wood_tex(h, w, 21 if top else 31)
    lalb, lrel = leather_tex(h, w, 41 if top else 51)
    peel = noise((h, w), low(0.018), 61 if top else 71) * 0.05 + noise((h, w), streak(0, 80, 10), 62 if top else 72) * 0.03     # the varnish is never flat
    zz = z + np.where(is_wood, wrel * 0.5 + peel, 0) + np.where(is_pad, lrel * 0.035, 0)
    gy, gx = np.gradient(zz * k)                                       # heights in pixels
    n = np.stack([-gx, -gy, np.ones_like(zz)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    zc = z + np.where(is_wood, peel, 0)                                 # the varnish has its own smooth surface over the grain
    gy2, gx2 = np.gradient(zc * k); nc = np.stack([-gx2, -gy2, np.ones_like(zz)], -1); nc /= np.linalg.norm(nc, axis=-1, keepdims=True)
    L, dist = light_dir(xs, ys, z)
    V = np.array([0.0, 0.10, 0.995])                                    # the camera sits a little towards the player
    Hh = L + V; Hh /= np.linalg.norm(Hh, axis=-1, keepdims=True)
    # what goes UNDER the light picture: colour as if the lamp reached everything evenly
    even = np.clip((n * L).sum(-1) / np.clip(L[..., 2], 0.2, 1), 0, 2.0)
    brass_c = lin([200, 152, 62])
    base = np.zeros((h, w, 3))
    base = np.where(is_wood[..., None], walb * (0.62 + 0.5 * even[..., None]), base)
    base = np.where(is_pad[..., None], lalb * (0.35 + 0.6 * even[..., None]), base)
    base = np.where(is_brass[..., None], brass_c * (0.34 + 0.4 * even[..., None]), base)
    base = np.where(is_seam[..., None], lalb * 0.25, base)
    base = np.where(is_gap[..., None], lin([6, 5, 4]), base)
    # stitches: a pale waxed thread along the seam, each stitch a short slanted bar with a lit side
    st_u = (u + (3.0 if top else 1.2)) % 5.2
    st_d = (d - (W1 + SE) / 2)
    on = (np.abs(st_d - (st_u - 2.0) * 0.13) < 0.42) & (st_u > 0.55) & (st_u < 3.75) & is_seam
    thread = lin([196, 170, 124]) * (0.55 + 0.5 * np.clip(1 - np.abs(st_d) * 1.5, 0, 1))[..., None]
    base = np.where(on[..., None], thread, base)
    hole = (((st_u < 0.55) | (st_u > 3.75)) & (np.abs(st_d) < 0.5) & is_seam)
    base = np.where(hole[..., None], lin([10, 6, 5]), base)
    # ambient occlusion: the foot of the pad, the seam, the lip where the felt goes under
    ao = 1 - 0.55 * np.exp(-np.clip(d - SE, 0, None) / 2.2) * is_pad - 0.35 * np.exp(-np.clip(W1 - d, 0, None) / 1.6) * is_wood
    base = base * np.clip(ao, 0, 1)[..., None]
    alpha = np.where(d >= 0, 1.0, 0.62 * np.exp(d / 2.4) + 0.2 * np.exp(d / 9.0))          # and the felt darkens as it runs under the rail
    def down(a):                                                        # box filter back to S pixels to the point
        return a.reshape(a.shape[0] // ss, ss, a.shape[1] // ss, ss, *a.shape[2:]).mean((1, 3))
    rgba = np.dstack([to8(down(base)), np.clip(np.round(down(alpha) * 255), 0, 255).astype(np.uint8)])
    save('rail-%s.webp' % which, rgba, q=88)
    # what goes OVER the light: the lamp mirrored in varnish, hide and brass, with the lamp's real level at that place
    nh_c = np.clip((nc * Hh).sum(-1), 0, 1); nh = np.clip((n * Hh).sum(-1), 0, 1)
    warm = np.array([1.0, 0.80, 0.50])
    sp_w = (ggx(nh_c, 0.05) * 0.0022 + ggx(nh_c, 0.2) * 0.022) * is_wood
    sp_l = (ggx(nh, 0.42) * 0.006 + ggx(nh, 0.7) * 0.004) * is_pad
    sp_b = (ggx(nh, 0.2) * 0.012 + ggx(nh, 0.45) * 0.10) * is_brass
    sp_t = ggx(nh, 0.5) * 0.015 * on
    e = ((LAMP[2] ** 2 / (LAMP[2] ** 2 + dist ** 2)) ** 1.5 * (1 - 0.86 * sstep(POOL[0], POOL[1] + 60, dist)) + 0.012)[..., None]     # a mirror shows the bulb itself, a little past the shade's cut
    spec = (sp_w[..., None] * warm + sp_l[..., None] * warm * np.array([1.0, .9, .8]) + sp_b[..., None] * warm * np.array([1.0, 0.82, 0.45]) + sp_t[..., None] * warm) * e * 22.0
    spec = 1 - np.exp(-spec * 1.25)                                    # film shoulder: highlights burn out softly
    spec = down(spec)
    spec = blur_pad(spec, 0.45) * 0.85 + blur_pad(spec, 3.2) * 0.30     # a little bloom
    save('rail-%s-glint.webp' % which, to8(np.clip(spec, 0, 1)), q=84)
    return base, alpha, spec

# ---------------------------------------------------------------- the light
def light():
    """the lamp as a picture to multiply over the table: a warm pool with a soft edge, a cool dim room. Half a pixel to the point,
    and wider than the stage so it can swing. Its box on the stage: left -90, top -260, 570 x 1164 points."""
    s = 0.5; x0, y0, wp, hp = -90.0, -260.0, 570.0, 1164.0
    w, h = int(wp * s), int(hp * s)
    xs, ys = grid(w, h, x0, y0, s)
    lvl = lamp_level(xs, ys)
    lvl = (1 - np.exp(-1.25 * lvl)) / (1 - math.exp(-1.25))             # the exposure is set for the cards: the middle of the pool sits on the shoulder
    warm = np.array([1.0, 0.955, 0.86]); cool = np.array([0.42, 0.64, 0.86])       # the picture is balanced for the lamp: whites stay white under it, the room goes blue
    amb = 0.020
    lin_l = lvl[..., None] * warm * 1.05 + amb * cool
    lin_l = lin_l * (1 + 0.012 * noise((h, w), low(0.02), 3)[..., None])
    m = np.clip(lin_l, 0, 1) ** (1 / 2.2)                              # multiply happens on display values
    arr = np.clip(np.round(m * 255 + rng.uniform(-0.5, 0.5, m.shape)), 0, 255).astype(np.uint8)
    save('light.jpg', arr, q=90)
    return m

# ---------------------------------------------------------------- small things: grain, paper, the card finish, the deck's edge
def small():
    g = noise((128, 128), band(0.30, 0.2), 9) * 0.5 + noise((128, 128), band(0.12, 0.08), 10) * 0.35
    arr = np.clip(np.round(128 + g * 26), 0, 255).astype(np.uint8)
    save('grain.png', np.dstack([arr, arr, arr]))
    # card stock: an ivory board with the faintest tooth and cloudiness (136 x 200 = one card at 2x; tiles in both directions)
    h, w = 200, 136
    tooth = noise((h, w), band(0.3, 0.16), 12); cloud = noise((h, w), low(0.03), 13); fibre = noise((h, w), streak(0.4, 9, 0.6, hp=0.12), 14)
    lum = 1 + 0.010 * tooth + 0.012 * cloud + 0.006 * fibre
    col = lin([251, 248, 238])[None, None, :] * lum[..., None] * (1 + 0.006 * cloud[..., None] * np.array([1.0, 0.2, -1.4]))
    save('paper.webp', to8(col), q=92)
    # the embossed ("linen", "air cushion") finish: a fine cross weave pressed into the board. It only shows where the lamp glares,
    # so it is baked as a small tile of how much each dimple mirrors the lamp: used as the mask of the gloss.
    n_ = 48; yy, xx = np.mgrid[0:n_, 0:n_]
    p = 3.0                                                            # pitch in pixels at 2x: 1.5 points is coarse for a real card (0.25 mm), finer would alias
    wv = 0.5 + 0.5 * np.cos(2 * math.pi * (xx + yy) / (p * 2)) * np.cos(2 * math.pi * (xx - yy) / (p * 2))
    wv = 0.74 + 0.26 * wv + 0.05 * noise((n_, n_), band(0.3, 0.2), 15)
    a = np.clip(np.round(wv * 255), 0, 255).astype(np.uint8)
    save('linen.png', np.dstack([np.full_like(a, 255), np.full_like(a, 255), np.full_like(a, 255), a]))
    # the side of the deck: 54 gilt edges, slightly uneven, lit from above (one column, stretched across the deck's width)
    hgt = 40
    e = np.zeros((hgt, 64, 3)); g2 = np.random.default_rng(16)
    for i in range(hgt):
        tone = 0.5 + 0.5 * math.sin(i * math.pi) if False else (0.62 if i % 2 else 1.0)
        e[i] = lin([222, 178, 86]) * tone * (0.82 + 0.3 * g2.random())
    e = e * (1 + 0.10 * noise((hgt, 64), streak(0, 20, 0.6), 17)[..., None])
    save('deckside.png', to8(np.clip(e, 0, 1)))

# ---------------------------------------------------------------- a look at everything together, without a browser
def debug():
    f = np.asarray(Image.open(os.path.join(OUT, 'felt.webp')).convert('RGB'), dtype=np.float64) / 255.0
    Lm = Image.open(os.path.join(OUT, 'light.jpg')).convert('RGB').resize((570 * S, 1164 * S), Image.BICUBIC)
    Lm = np.asarray(Lm, dtype=np.float64)[260 * S:(260 + SH) * S, 90 * S:(90 + SW) * S] / 255.0
    img = f.copy()
    for which, y0 in (('top', 0), ('bot', 786)):
        r = np.asarray(Image.open(os.path.join(OUT, 'rail-%s.webp' % which)).convert('RGBA'), dtype=np.float64) / 255.0
        hh = r.shape[0]; a = r[..., 3:4]
        img[y0 * S:y0 * S + hh] = img[y0 * S:y0 * S + hh] * (1 - a) + r[..., :3] * a
    img = img * Lm
    for which, y0 in (('top', 0), ('bot', 786)):
        g = np.asarray(Image.open(os.path.join(OUT, 'rail-%s-glint.webp' % which)).convert('RGB'), dtype=np.float64) / 255.0
        hh = g.shape[0]; img[y0 * S:y0 * S + hh] = 1 - (1 - img[y0 * S:y0 * S + hh]) * (1 - g)
    gr = np.asarray(Image.open(os.path.join(OUT, 'grain.png')).convert('L'), dtype=np.float64) / 255.0
    gr = np.tile(gr, (SH * S // 128 + 1, SW * S // 128 + 1))[:SH * S, :SW * S]
    img = np.clip(img + (gr[..., None] - 0.5) * 0.05, 0, 1)
    p = os.path.join(OUT, '..', '..', 'casino', 'previews', 'bake-debug.png')
    Image.fromarray(np.round(img * 255).astype(np.uint8)).save(p)
    print('debug ->', os.path.normpath(p))

if __name__ == '__main__':
    what = sys.argv[1:] or ['felt', 'rail', 'light', 'small', 'debug']
    if 'felt' in what: felt()
    if 'rail' in what: rail('top'); rail('bot')
    if 'light' in what: light()
    if 'small' in what: small()
    if 'debug' in what: debug()
