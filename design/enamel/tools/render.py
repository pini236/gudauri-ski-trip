"""Renders the enamel art: cells and wires -> a height field (round wires, enamel pooled up against them) -> normals ->
lit by a small studio (two soft boxes and a sky), with engraving under the glass. Pure numpy; run: python3 render.py <name|all> <out dir> [px]"""
import sys, io, numpy as np, cairosvg
from PIL import Image
from scipy import ndimage as nd
from art import ART, ICON
SS = 3
def raster(cells, px, wire, box=200, ground=None):
    n = px*SS
    def svg(body): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {box} {box}" width="{n}" height="{n}">{body}</svg>'
    g = lambda s: np.asarray(Image.open(io.BytesIO(cairosvg.svg2png(bytestring=s.encode(), output_width=n, output_height=n))).convert('RGBA'), np.float32)/255
    # painter's order: a later cell covers the wires of an earlier one, so the wire map is painted in the same order
    f = ''.join(f'<path d="{d}" fill="{c}"/>' for t, d, c in cells if t == 'p')
    st = f'stroke-width="{wire}" stroke-linejoin="round" stroke-linecap="round"'
    w = ''.join(f'<path d="{d}" fill="{"#000" if t=="p" else "none"}" stroke="#fff" {st}/>' for t, d, c in cells)
    F, Wm = g(svg(f)), g(svg(w))
    return F, Wm[..., 0]*Wm[..., 3], np.maximum(F[..., 3], Wm[..., 3])
def lin(c): return np.where(c <= .04045, c/12.92, ((c+.055)/1.055)**2.4)
def srgb(c): c = np.clip(c, 0, 1); return np.where(c <= .0031308, c*12.92, 1.055*c**(1/2.4)-.055)
def studio(R):
    x, y, z = R[..., 0], R[..., 1], R[..., 2]
    def box(cx, cy, w, h, s): return 1/(1+np.exp((np.abs(x-cx)-w)*s))/(1+np.exp((np.abs(y-cy)-h)*s))
    sky = .20+.34*np.clip(-y*.6+.4, 0, 1)
    e = np.stack([sky*.86, sky*.97, sky*1.08], -1)
    e += (3.0*box(-.42, -.52, .26, .17, 26))[..., None]*np.array([1, .98, .94]) + (1.0*box(.62, .30, .07, .42, 24))[..., None]*np.array([.82, .95, 1.])
    return e
def shade(F, wm, a, px, wire, box=200, metal=(.93, .95, .95), engrave=True, dome=16.):
    n = px*SS; u = n/box
    mask = wm > .5; r = wire*u/2
    din = nd.distance_transform_edt(mask); dout = nd.distance_transform_edt(~mask)
    t = np.clip(din/r, 0, 1); hw = r*(.35+.95*np.sqrt(np.clip(1-(1-t)**2, 0, 1)))
    he = r*(.32*np.exp(-dout/(2.4*u)) + .16*np.exp(-dout/(8*u)))
    H = np.where(mask, hw, he); H = nd.gaussian_filter(H, .55*SS)
    H += nd.gaussian_filter((a > .5).astype(np.float32), 15*u)*dome*u # the whole piece is slightly domed, so the light sweeps it
    rng = np.random.default_rng(7); H += nd.gaussian_filter(rng.standard_normal((n, n)), 7*u/1.0)*r*1.5
    gy, gx = np.gradient(H); N = np.stack([-gx, -gy, np.ones_like(H)], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True)
    V = np.array([0, 0, 1.]); R = 2*N[..., 2:3]*N-V
    env = studio(R); fres = .075+.925*(1-np.clip(N[..., 2], 0, 1))**5
    col = lin(np.where(F[..., 3:] > 0, F[..., :3], 0))
    yy, xx = np.mgrid[0:n, 0:n]/u
    if engrave: # rays cut in the metal under the glass, seen through it
        ang = np.arctan2(yy-box*.98, xx-box*.5); d = np.hypot(yy-box*.98, xx-box*.5)
        e = .5+.5*np.sin(ang*88+.22*np.sin(d*.35)*2); col = col*(.86+.22*e[..., None])
    edge = np.exp(-dout/(3.2*u))[..., None]; col = col*(1-.38*edge)*(1.08-.16*(yy/box)[..., None])
    Ld = np.array([-.42, -.62, .66]); Ld /= np.linalg.norm(Ld); dif = np.clip((N*Ld).sum(-1), 0, 1)[..., None]
    en = col*(.42+.86*dif) + env*fres[..., None]*1.0 + np.clip(env-1.1, 0, None)*.05
    m = np.array(metal)**1.6; me = m*(env*1.05+.13) + m*dif**2*.22
    out = np.where(mask[..., None], me, en)
    out = nd.zoom(srgb(out).reshape(px, SS, px, SS, 3).mean((1, 3)), (1, 1, 1)); al = a.reshape(px, SS, px, SS).mean((1, 3))
    return Image.fromarray((np.dstack([out, al])*255+.5).astype(np.uint8), 'RGBA')
def piece(name, px, wire=4.2):
    F, w, a = raster(ART[name], px, wire); return shade(F, w, a, px, wire)
def icon(px, wire=3.6):
    F, w, a = raster(ICON, px, wire); return shade(F, w, a, px, wire, dome=0.).convert('RGB')
if __name__ == '__main__':
    import os; names = list(ART) if sys.argv[1] == 'all' else sys.argv[1].split(','); px = int(sys.argv[3]) if len(sys.argv) > 3 else 384
    os.makedirs(sys.argv[2], exist_ok=True)
    from concurrent.futures import ProcessPoolExecutor
    def go(k): piece(k, px).save(f'{sys.argv[2]}/{k}.webp', quality=88, method=6); return k
    import multiprocessing as mp
    with mp.get_context('fork').Pool(4) as p: print(*p.map(go, names)) if False else [print(go(k), end=' ', flush=True) for k in names]
