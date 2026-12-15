// Terrain prep for the season flight: decodes the site's elevation model (site/data/terrain.json), resamples it
// bicubically and bakes sky visibility and slope, all in map metres (x east, y south; the site's projection).
// Nothing here is drawn from any picture: the only inputs are the repo's own data files.
(function () {
'use strict';
const F = window.Flight = window.Flight || {};

F.b64 = (s, T) => { const bin = atob(s), u = new Uint8Array(bin.length); for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i); return new T(u.buffer); };

F.proj = T => { const la0 = T.proj.lat0, lo0 = T.proj.lon0, kx = 111320 * Math.cos(la0 * Math.PI / 180); return ([la, lo]) => [(lo - lo0) * kx, -(la - la0) * 111320]; };

// Catmull-Rom weights
const cr = t => [((-t + 2) * t - 1) * t / 2, ((3 * t - 5) * t * t + 2) / 2, ((-3 * t + 4) * t + 1) * t / 2, (t - 1) * t * t / 2];

F.prepTerrain = function (T, UP) {
  const d = T.dem, nx = d.nx, ny = d.ny, H = Float32Array.from(F.b64(d.b64, Int16Array));
  // the model stores whole metres on a 40 m grid: on gentle ground those steps tilt the surface by a degree or more, and a low
  // sun turns them into a plaid of light and dark. Two light binomial passes take the steps out (ridges move by well under a metre).
  for (let pass = 0; pass < 2; pass++) { const t = Float32Array.from(H), g = (c, r) => t[Math.max(0, Math.min(ny - 1, r)) * nx + Math.max(0, Math.min(nx - 1, c))];
    for (let r = 0; r < ny; r++) for (let c = 0; c < nx; c++) H[r * nx + c] = (4 * g(c, r) + 2 * (g(c - 1, r) + g(c + 1, r) + g(c, r - 1) + g(c, r + 1)) + g(c - 1, r - 1) + g(c + 1, r - 1) + g(c - 1, r + 1) + g(c + 1, r + 1)) / 16; }
  const sx = (d.x1 - d.x0) / (nx - 1), sy = (d.y1 - d.y0) / (ny - 1);
  const at = (c, r) => H[Math.max(0, Math.min(ny - 1, r)) * nx + Math.max(0, Math.min(nx - 1, c))];
  // sky visibility on the source grid: 16 directions, horizon angle within 2.4 km
  const AO = new Float32Array(nx * ny), ND = 16, RS = [1, 2, 3, 5, 7, 10, 14, 19, 26, 36, 48, 60];
  for (let r = 0; r < ny; r++) for (let c = 0; c < nx; c++) {
    const h0 = H[r * nx + c]; let vis = 0;
    for (let k = 0; k < ND; k++) {
      const a = k / ND * 2 * Math.PI, dx = Math.cos(a), dy = Math.sin(a); let mx = 0;
      for (const s of RS) { const t = (at(Math.round(c + dx * s), Math.round(r + dy * s)) - h0) / (s * sx); if (t > mx) mx = t; }
      vis += 1 - mx / Math.sqrt(1 + mx * mx);          // 1 - sin(horizon)
    }
    AO[r * nx + c] = vis / ND;
  }
  // bicubic upsample of height and sky visibility
  const W = (nx - 1) * UP + 1, Hh = (ny - 1) * UP + 1, out = new Float32Array(W * Hh * 4);
  const tmpH = new Float32Array(W * ny), tmpA = new Float32Array(W * ny);
  for (let r = 0; r < ny; r++) for (let X = 0; X < W; X++) {
    const u = X / UP, c = Math.floor(u), w = cr(u - c); let h = 0, a = 0;
    for (let k = 0; k < 4; k++) { const cc = Math.max(0, Math.min(nx - 1, c - 1 + k)); h += w[k] * H[r * nx + cc]; a += w[k] * AO[r * nx + cc]; }
    tmpH[r * W + X] = h; tmpA[r * W + X] = a;
  }
  for (let Y = 0; Y < Hh; Y++) { const v = Y / UP, r = Math.floor(v), w = cr(v - r);
    for (let X = 0; X < W; X++) { let h = 0, a = 0;
      for (let k = 0; k < 4; k++) { const rr = Math.max(0, Math.min(ny - 1, r - 1 + k)); h += w[k] * tmpH[rr * W + X]; a += w[k] * tmpA[rr * W + X]; }
      const i = (Y * W + X) * 4; out[i] = h; out[i + 1] = Math.max(0, Math.min(1, a));
    } }
  // slope (tan) from the upsampled height
  const gx = sx / UP, gy = sy / UP;
  for (let Y = 0; Y < Hh; Y++) for (let X = 0; X < W; X++) {
    const i = (Y * W + X) * 4, xl = out[(Y * W + Math.max(0, X - 1)) * 4], xr = out[(Y * W + Math.min(W - 1, X + 1)) * 4];
    const yu = out[(Math.max(0, Y - 1) * W + X) * 4], yd = out[(Math.min(Hh - 1, Y + 1) * W + X) * 4];
    out[i + 2] = Math.hypot((xr - xl) / (2 * gx), (yd - yu) / (2 * gy)); out[i + 3] = 1;
  }
  const elev = (x, y) => {
    let c = (x - d.x0) / gx, r = (y - d.y0) / gy; c = Math.max(0, Math.min(W - 1.0001, c)); r = Math.max(0, Math.min(Hh - 1.0001, r));
    const c0 = c | 0, r0 = r | 0, fc = c - c0, fr = r - r0, i = (r0 * W + c0) * 4;
    return (out[i] * (1 - fc) + out[i + 4] * fc) * (1 - fr) + (out[i + W * 4] * (1 - fc) + out[i + W * 4 + 4] * fc) * fr;
  };
  return { W, H: Hh, data: out, x0: d.x0, y0: d.y0, x1: d.x1, y1: d.y1, elev };
};

// tileable value-noise fbm, four independent channels (for the snow and rock detail)
F.noiseTex = function (N) {
  const out = new Uint8Array(N * N * 4);
  let seed = 1234567; const rnd = () => (seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296;
  for (let ch = 0; ch < 4; ch++) {
    const acc = new Float32Array(N * N); let amp = 1, tot = 0;
    for (let oct = 0, cells = 8; oct < 6; oct++, cells *= 2, amp *= .55) {
      const g = new Float32Array(cells * cells); for (let i = 0; i < g.length; i++) g[i] = rnd();
      const s = cells / N;
      for (let y = 0; y < N; y++) { const fy = y * s, y0 = fy | 0, ty = fy - y0, wy = ty * ty * (3 - 2 * ty), y1 = (y0 + 1) % cells;
        for (let x = 0; x < N; x++) { const fx = x * s, x0 = fx | 0, tx = fx - x0, wx = tx * tx * (3 - 2 * tx), x1 = (x0 + 1) % cells;
          acc[y * N + x] += amp * ((g[y0 * cells + x0] * (1 - wx) + g[y0 * cells + x1] * wx) * (1 - wy) + (g[y1 * cells + x0] * (1 - wx) + g[y1 * cells + x1] * wx) * wy); } }
      tot += amp;
    }
    for (let i = 0; i < N * N; i++) out[i * 4 + ch] = Math.max(0, Math.min(255, acc[i] / tot * 255));
  }
  return out;
};
})();
