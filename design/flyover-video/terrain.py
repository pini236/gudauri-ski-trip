"""The real mountain: Copernicus GLO-30 heights, Sentinel-2 winter ground cover, OSM run line. Detail finer than the data is procedural."""
import json, numpy as np, os
from scipy.ndimage import gaussian_filter, map_coordinates, gaussian_filter1d
from scipy.spatial import cKDTree
from lib import vnoise, fbm, ss
from geo import xy
D = os.environ.get('GDATA', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'data'))
APP = os.environ.get('GAPP', os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../site/data'))
G = np.load(D + '/geo.npz')
Zr = G['Z'].astype(float)
X0, Y0, R = -9000., -12000., 10.
RL = json.load(open(APP + '/runs-and-lifts.json'))


def samp(a, x, y, order=1):
    return map_coordinates(a, [(np.asarray(y) - Y0) / R, (np.asarray(x) - X0) / R], order=order, mode='nearest')


Zs = gaussian_filter(Zr, 1.4)
# --- ground cover: undo the light of the satellite's own sun, then dark = rock or trees
gy, gx = np.gradient(Zr, R)
n = 1 / np.sqrt(1 + gx * gx + gy * gy)
az, el = np.radians(158.6), np.radians(41.3)
cosi = (-gx * np.sin(az) * np.cos(el) - gy * np.cos(az) * np.cos(el) + np.sin(el)) * n
b8, b4 = G['mar08'].astype(float), G['mar04'].astype(float)
ref = b8 / (np.clip(cosi, .25, 1) / np.sin(el))
ndvi = (b8 - b4) / (b8 + b4 + 1)
BARE = ss(7300, 3700, ref)
_x, _y = np.meshgrid(X0 + R * np.arange(Zr.shape[1]), Y0 + R * np.arange(Zr.shape[0]))
_v = np.minimum(np.hypot(_x + 330, _y + 4470) / 430, np.hypot(_x + 120, _y + 4000) / 420)      # houses and cars of the village are not bare ground
BARE = BARE * ss(.9, 1.25, _v)
TREE = BARE * ss(.03, .16, ndvi)
SLOPE = np.hypot(gx, gy)

# --- the run: New Goodaura 1, then Goodaura 2 from their junction down to the village
def seg(key, i=0):
    return xy([p for p in RL['pistes'] if p['key'] == key][0]['segs'][i]['g'])


a, b = seg('New Goodaura'), seg('Goodaura 2')
j = int(np.argmin(np.hypot(*(b - a[-1]).T)))
P = np.concatenate([a, b[j + 1:-6]])
d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(P, axis=0).T))])
LEN = d[-1]
S = np.arange(0, LEN, 1.)
RX, RY = (gaussian_filter1d(np.interp(S, d, P[:, k]), 9, mode='nearest') for k in (0, 1))
TX, TY = np.gradient(RX), np.gradient(RY)
q = np.hypot(TX, TY); TX, TY = TX / q, TY / q
RZ = gaussian_filter1d(samp(Zs, RX, RY, 3), 14, mode='nearest')
CROSS = gaussian_filter1d((samp(Zs, RX - TY * 15, RY + TX * 15, 3) - samp(Zs, RX + TY * 15, RY - TX * 15, 3)) / 30, 20)
_t = cKDTree(np.stack([RX, RY], -1))


def su(x, y):
    """Along (s) and across (u, + is left) the run."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    dd, i = _t.query(np.stack([x.ravel(), y.ravel()], -1), workers=-1)
    dx, dy = x.ravel() - RX[i], y.ravel() - RY[i]
    s = S[i] + dx * TX[i] + dy * TY[i]
    u = -dx * TY[i] + dy * TX[i]
    u = np.where((i == 0) | (i == len(S) - 1), np.sign(u + 1e-9) * dd, u)
    return s.reshape(x.shape), u.reshape(x.shape)


HALF = 17.


def height(x, y, near=True, parts=False):
    if np.ndim(x) == 0:
        return height(np.array([x]), np.array([y]), near)[0]
    x, y = np.asarray(x, float), np.asarray(y, float)
    z = samp(Zs, x, y, 3)
    st = samp(SLOPE, x, y)
    bare = samp(BARE, x, y)
    rough = ss(.22, .75, st)
    z = z + rough * (fbm(x / 170, y / 170, 13, 4, True) * 13 + fbm(x / 60, y / 60, 3, 5, True) * 7 + fbm(x / 22, y / 22, 5, 3) * 1.6)
    g = np.zeros_like(z)
    s = u = g
    if near:
        s, u = su(x, y)
        w = fbm(x / 60, y / 60, 9, 3) * 4
        g = ss(HALF + 6 + w, HALF - 1 + w, np.abs(u))
        off = fbm(x / 24, y / 24, 21, 3) * .55 + fbm(x / 5.5 + y / 14, y / 5.5, 31, 4) * .13 + fbm(x / 1.7 + y / 5, y / 1.1, 41, 3) * .035
        zr = np.interp(s, S, RZ) + np.interp(s, S, CROSS) * u * .55 - .10 + fbm(x / 14, y / 14, 77, 2) * .05
        edge = .06 * np.exp(-((np.abs(u) - HALF - w - 1.5) / 1.1) ** 2) * (1 + fbm(x / 2, y / 2, 55, 3))
        z = (z + off) * (1 - g) + zr * g + edge
    return (z, g, s, u, bare) if parts else z


def far_height(x, y):
    """Anything outside the 18 km block, straight from the tile."""
    import rasterio
    from geo import inv
    lon, lat = inv(x, y)
    with rasterio.open(D + '/dem.tif') as f:
        q = f.read(1)[::4, ::4]
        t = f.transform
        return map_coordinates(q, [(lat - t.f) / t.e / 4, (lon - t.c) / t.a / 4], order=1, mode='nearest')


def tracks_png(path):
    """Snow surface of the groomed strip: ski grooves with thrown-up edges, scraped patches. 16 bit, 3 cm across, 8 cm along."""
    import cv2
    du, ds, W = .03, .08, 60.
    nu, ns = int(W / du), int(LEN / ds)
    h = np.zeros((ns, nu), np.float32)
    r = np.random.default_rng(4)
    s = np.arange(0, LEN, .4)
    for k in range(210):
        off = k > 165
        A, L = (r.uniform(1.2, 3.2), r.uniform(12, 24)) if off else (r.uniform(.8, 6.5), r.uniform(16, 52))
        c = r.uniform(19, 28) * r.choice([-1, 1]) if off else r.uniform(-13, 13)
        a0 = r.uniform(0, LEN - 60); a1 = a0 + r.uniform(120, 900)
        ph = r.uniform(0, 6.28) + np.cumsum(1 + .35 * vnoise(s / 40, s * 0 + k, 7)) * .4 / L * 2 * np.pi
        u = c + A * np.sin(ph) + 1.5 * vnoise(s / 70, s * 0 + k * 3.3, 8)
        m = (s > a0) & (s < a1)
        if m.sum() < 5: continue
        dep = r.uniform(.06, .12) if off else r.uniform(.018, .048)
        for sgn in (-1, 1):
            sp = r.uniform(.12, .22)
            p = np.stack([(u[m] + sgn * sp + W / 2) / du, s[m] / ds], -1)
            for dx, wd, v in ((-2.2, 2, .55), (2.2, 2, .55), (0, 3 if not off else 5, -1.)):
                lay = np.zeros((1, 1), np.float32)
                cv2.polylines(h, [np.int32((p + [dx * (1.6 if off else 1), 0]) * 16)], False, float(v * dep), wd, cv2.LINE_8, 4)
        if not off:                                   # skidded crescents at the turn ends
            for i in np.flatnonzero(np.diff(np.sign(np.cos(ph))) != 0):
                if m[i] and r.random() < .5:
                    cv2.ellipse(h, (int((u[i] + W / 2) / du), int(s[i] / ds)), (int(r.uniform(.25, .7) / du), int(r.uniform(1.5, 4) / ds)), 0, 0, 360, float(-r.uniform(.008, .02)), -1)
    h = cv2.GaussianBlur(h, (0, 0), .9, sigmaY=.7)
    v = np.clip(h / .24 + .5, 0, 1)
    cv2.imwrite(path, (v[::-1] * 65535).astype(np.uint16))      # row 0 is the top of the picture: flip so that v grows with s


if __name__ == '__main__':
    tracks_png(D + '/tracks.png')
    print('run length', LEN, 'drop', RZ[0] - RZ[-1])
    c = xy([l for l in RL['lifts'] if l['name'] == 'New Goodaura'][0]['g'])
    e = (c[1] - c[0]) / np.hypot(*(c[1] - c[0])); nrm = np.array([-e[1], e[0]])
    k = np.stack([RX, RY], -1) - c[0]
    dd = k @ nrm; i = np.flatnonzero(np.diff(np.sign(dd)))
    print('chair crossings at s', S[i], 'chairage', (k @ e)[i])
    for q in range(0, int(LEN), 100): print(q, round(RX[q]), round(RY[q]), round(RZ[q]), 'heading', round(np.degrees(np.arctan2(TX[q], TY[q])) % 360), 'grade', round((RZ[q] - RZ[min(q + 20, len(S) - 1)]) / 20 * 100), 'cross', round(CROSS[q], 2))
