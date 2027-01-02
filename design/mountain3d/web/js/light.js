// The sun, sky and exposure of any minute of 12 January 2027 at Gudauri
'use strict';
const LIGHT = {};
LIGHT.sun = function (m) { // local minutes -> azimuth (from north, clockwise) and elevation with refraction, degrees
  const R = Math.PI / 180, S = x => Math.sin(x * R), C = x => Math.cos(x * R), jd = 2461417.5 + (m / 60 - 4) / 24, T = (jd - 2451545) / 36525;
  const L = (280.46646 + T * 36000.76983) % 360, M = 357.52911 + T * 35999.05029, e = .016708634, Cq = S(M) * 1.9146 + S(2 * M) * .02 + S(3 * M) * .000289, lam = L + Cq - .00569, ep = 23.4359, dec = Math.asin(S(ep) * S(lam)) / R;
  const y = Math.tan(ep / 2 * R) ** 2, eq = 4 / R * (y * S(2 * L) - 2 * e * S(M) + 4 * e * y * S(M) * C(2 * L) - .5 * y * y * S(4 * L) - 1.25 * e * e * S(2 * M));
  const ts = (m + eq + 4 * 44.495 - 240 + 2880) % 1440, ha = ts / 4 - 180, la = 42.51, el = Math.asin(S(la) * S(dec) + C(la) * C(dec) * C(ha)) / R, az = (Math.atan2(S(ha), C(ha) * S(la) - Math.tan(dec * R) * C(la)) / R + 540) % 360;
  const k = Math.max(el, -1.2); return { az, el: el + (el > -1.2 ? 1.02 / Math.tan((k + 10.3 / (k + 5.11)) * R) / 60 * .72 : .72 * .45) };
};
LIGHT.vec = (az, el) => { const R = Math.PI / 180; return [Math.sin(az * R) * Math.cos(el * R), Math.cos(az * R) * Math.cos(el * R), Math.sin(el * R)]; };
const lum = c => .25 * c[0] + .65 * c[1] + .10 * c[2];
LIGHT.init = function () { const gl = GLX.gl, s = DATA.sky; LIGHT.NE = 2 * s.NE; LIGHT.buf = new Float32Array(s.NA * LIGHT.NE * 3); LIGHT.skyT = GLX.tex(s.NA, LIGHT.NE, { i: gl.RGB16F, f: gl.RGB, t: gl.FLOAT }, LIGHT.buf); LIGHT.airB = new Float32Array(24 * 3); LIGHT.airT = GLX.tex(24, 1, { i: gl.RGB16F, f: gl.RGB, t: gl.FLOAT }, LIGHT.airB); LIGHT.last = null; };
LIGHT.MOON = { az: 226.5, el: 17, sky: 3.9, t: 990 }; // young moon; its shadows reuse the minute when the sun stood in the same direction
// The grade of the day, composed in the colours that are seen and turned back into light by bake/grade.py (values that reach the film):
// snow that faces the sun, and snow in open shade, by the height of the sun
LIGHT.SNOW = [
  [26, [1.68, 1.71, 1.62], [.104, .153, .276]],
  [15, [1.76, 1.61, 1.29], [.103, .15, .269]],
  [10, [1.9, 1.25, .688], [.0986, .141, .254]],
  [6.5, [1.9, .934, .393], [.114, .145, .247]],
  [4, [1.76, .666, .263], [.115, .142, .236]],
  [2.5, [1.64, .501, .202], [.105, .127, .22]],
  [1.2, [1.47, .382, .175], [.0924, .114, .202]],
  [0, [.938, .254, .164], [.0792, .0981, .184]],
  [-1.2, [.425, .157, .165], [.0708, .0915, .165]],
  [-2.9, [0, 0, 0], [.0612, .0797, .143]],
  [-5.4, [0, 0, 0], [.0509, .0685, .121]],
  [-8.8, [0, 0, 0], [.042, .0578, .0978]],
  [-14, [0, 0, 0], [.0363, .0519, .0887]]];
// the sky away from the sun at 0.6, 3.4, 6, 9.5, 28 and 70 degrees: a violet shadow low down, the rose band above it, then blue
LIGHT.SKY = [
  [26, [.486, .622, .751], [.304, .453, .65], [.203, .343, .569], [.152, .275, .5], [.0764, .164, .353], [.0431, .0967, .217]],
  [14, [.472, .568, .673], [.306, .427, .602], [.214, .335, .551], [.164, .272, .487], [.0793, .162, .345], [.0444, .0955, .213]],
  [8, [.487, .439, .471], [.333, .367, .506], [.263, .328, .513], [.206, .287, .487], [.085, .161, .337], [.0445, .0901, .204]],
  [5, [.428, .35, .391], [.3, .29, .429], [.299, .289, .453], [.238, .274, .467], [.0881, .155, .325], [.0447, .0849, .193]],
  [2.5, [.272, .249, .343], [.277, .236, .351], [.433, .275, .37], [.263, .255, .44], [.0913, .147, .31], [.045, .0812, .181]],
  [0.8, [.204, .203, .299], [.24, .207, .322], [.563, .284, .341], [.238, .231, .418], [.0889, .138, .291], [.0452, .0775, .171]],
  [-1.2, [.13, .153, .238], [.161, .16, .259], [.359, .217, .291], [.176, .19, .333], [.0769, .115, .236], [.0423, .0692, .142]],
  [-2.9, [.0889, .113, .184], [.105, .119, .195], [.185, .148, .226], [.12, .13, .225], [.057, .0869, .176], [.0311, .0536, .118]],
  [-5.4, [.0544, .0748, .129], [.059, .0785, .138], [.0661, .0824, .145], [.0588, .0758, .141], [.0358, .0526, .109], [.02, .0331, .0745]],
  [-8.8, [.0388, .0534, .0805], [.0343, .0486, .0755], [.0297, .0439, .0706], [.0262, .0393, .0659], [.018, .0288, .0533], [.0131, .0206, .0402]],
  [-14, [.0297, .0417, .0649], [.0251, .037, .0592], [.0217, .0336, .0546], [.0192, .0289, .0501], [.0144, .023, .0414], [.0106, .017, .0338]]];
// and toward the sun at 0.6, 3.4, 8.5 and 28 degrees
LIGHT.SUNS = [
  [26, [.743, .851, .848], [.626, .77, .84], [.379, .535, .719], [.131, .243, .451]],
  [14, [1.32, 1.04, .68], [1.01, .916, .719], [.504, .612, .705], [.173, .28, .476]],
  [8, [1.62, .842, .366], [1.51, .91, .452], [.856, .758, .608], [.212, .296, .462]],
  [5, [1.63, .589, .215], [1.68, .67, .276], [1.1, .635, .418], [.223, .269, .422]],
  [2.5, [1.5, .423, .151], [1.56, .486, .193], [1.05, .472, .308], [.213, .233, .375]],
  [0.5, [1.27, .287, .107], [1.32, .332, .142], [.78, .325, .242], [.181, .193, .326]],
  [-1.2, [.993, .214, .0857], [.882, .244, .125], [.463, .216, .205], [.136, .152, .265]],
  [-2.9, [.583, .157, .086], [.465, .174, .128], [.222, .143, .18], [.0804, .104, .194]],
  [-5.4, [.231, .121, .0946], [.15, .103, .123], [.0685, .0772, .139], [.0324, .0514, .108]],
  [-8.8, [.0719, .0707, .0914], [.0549, .0606, .0882], [.033, .0451, .0741], [.0192, .0299, .0555]],
  [-14, [.0389, .0511, .0734], [.032, .044, .0673], [.0251, .037, .0614], [.0168, .0265, .0479]]];
LIGHT.row = (A, el) => { el = Math.max(A[A.length - 1][0], Math.min(A[0][0], el)); let i = 0; while (i < A.length - 2 && A[i + 1][0] > el) i++; const f = (A[i][0] - el) / (A[i][0] - A[i + 1][0]); return A[i].slice(1).map((c, k) => c.map((v, q) => v + (A[i + 1][k + 1][q] - v) * f)); };
// a smooth curve through the colours at the given heights (never past them), as a function of the height in degrees
LIGHT.curve = (Z, C) => { const n = Z.length, X = Z.map(Math.sqrt), D = [0, 1, 2].map(q => { const s = []; for (let j = 0; j < n - 1; j++) s.push((C[j + 1][q] - C[j][q]) / (X[j + 1] - X[j])); return Array.from({ length: n }, (_, j) => { const a = s[Math.max(0, j - 1)], b = s[Math.min(n - 2, j)]; return a * b <= 0 ? 0 : 2 * a * b / (a + b); }); });
  return z => { const x = Math.sqrt(Math.max(Z[0], Math.min(Z[n - 1], z))); let j = 0; while (j < n - 2 && X[j + 1] <= x) j++; const h = X[j + 1] - X[j], t = (x - X[j]) / h, t2 = t * t, t3 = t2 * t; return [0, 1, 2].map(q => (2 * t3 - 3 * t2 + 1) * C[j][q] + (t3 - 2 * t2 + t) * h * D[q][j] + (3 * t2 - 2 * t3) * C[j + 1][q] + (t3 - t2) * h * D[q][j + 1]); }; };
// where the moon is seen: in the direction its light comes from, low enough to stand in the picture over the cloud sea; a fifth of it is lit, as on that evening
LIGHT.moon = O => { const F = LIGHT.vec(LIGHT.MOON.az, LIGHT.MOON.sky), R = LIGHT.vec(LIGHT.MOON.az + 90, 0), U = [R[1] * F[2] - R[2] * F[1], R[2] * F[0] - R[0] * F[2], R[0] * F[1] - R[1] * F[0]], e = 52 * Math.PI / 180, k = Math.hypot(.80, -.60); return { uMF: F, uMR: R, uMU: U, uMS: [Math.sin(e) * .80 / k, -Math.sin(e) * .60 / k, -Math.cos(e)], uMoon: (x => x * x * (3 - 2 * x))(Math.min(1, Math.max(0, (-1.6 - O.el) / 2.6))) }; };
LIGHT.at = function (m, glare, back, lean) { // back: how much the camera looks toward the sun, 0 to 1; then the shade is a dark shape against the sky
  const s = DATA.sky, p = LIGHT.sun(m), E = s.EL, el = Math.max(E[0], Math.min(E[E.length - 1] - 1e-6, p.el)); let i = 0; while (E[i + 1] <= el) i++; const f = (el - E[i]) / (E[i + 1] - E[i]), mix = (a, b) => a.map((v, k) => v + (b[k] - v) * f), sm = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
  // exposure: what a photographer would choose, by the height of the sun; after sunset it lets the evening fall. Into the sun the picture closes a little
  const X = [26, 15, 10, 6.2, 3, 1, -.5, -2, -4, -6, -9, -14], Y = [2.72, 3.02, 3.32, 3.78, 4.40, 5.06, 5.9, 7.2, 8.3, 8.9, 9.1, 9.1]; let xa = 0; const eq = Math.max(-14, Math.min(26, p.el)); while (xa < X.length - 2 && X[xa + 1] > eq) xa++; const ev0 = Y[xa] + (Y[xa + 1] - Y[xa]) * (X[xa] - eq) / (X[xa] - X[xa + 1]), ev = ev0 - (glare || 0), EX = Math.pow(2, ev), ES = Math.pow(2, ev0 - .55 * (glare || 0)), PI = Math.PI;
  const moon = p.el < -4.2, mk = moon ? Math.min(1, (-p.el - 4.2) / 4) : 0, nt = Math.min(1, Math.max(0, (-p.el - 5) / 5)), nn = Math.min(1, Math.max(0, (-p.el - 1) / 7)), night = [.066e-3, .108e-3, .200e-3], bu = sm(560, 740, m) * (1 - sm(850, 1000, m)), ir = mix(s.IR[i], s.IR[i + 1]), SN = LIGHT.row(LIGHT.SNOW, p.el), SK = LIGHT.row(LIGHT.SKY, p.el), SU = LIGHT.row(LIGHT.SUNS, p.el), ws = .86 + .14 * sm(-1.4, -3.2, p.el), wu = .72 + .28 * sm(-1.4, -3.2, p.el);
  // near noon the modelling light leans to the west, or the snow goes flat
  const O = { t: m, az: p.az, el: p.el, night: nt, ev, exp: EX, keyMoon: moon, mk, mw: moon ? sm(0, .5, mk) : 1, evw: moon ? 0 : sm(-4.2, -2.7, p.el), shadowT: moon ? LIGHT.MOON.t : m, haze: 1 - .45 * bu, L: moon ? LIGHT.vec(LIGHT.MOON.az, LIGHT.MOON.el) : LIGHT.vec(p.az + 50 * bu, Math.max(p.el, -1) - 7 * bu) };
  // and where the eye has the sun to its side already, the land is drawn by the true one
  O.Lt = moon ? O.L : LIGHT.vec(p.az + 50 * bu * (lean === undefined ? 1 : lean), Math.max(p.el, -1) - 7 * bu * (lean === undefined ? 1 : .35 + .65 * lean));
  // the sun: colour from the table at 3000 m, and from the air between the heights
  const k0 = []; for (let a = 0; a < 8; a++) k0.push(mix(s.TR[i][a], s.TR[i + 1][a]).map(v => Math.max(v, 0)));
  const fade = sm(-2.9, -1.1, p.el), face = [0, 1, 2].map(q => Math.max(SN[0][q] - .7 * SN[1][q], 0) * PI / .9 / ES); let key = k0.map(c => face.map((v, q) => v * Math.pow(k0[4][q] > 1e-6 ? Math.max(.42, Math.min(1.45, c[q] / k0[4][q])) : 1, .75) * fade)); const ks = key[7].map(v => v);
  if (moon) key = key.map(() => [.0840, .0935, .1300].map(v => v * (APP.mn1 || 1.2) * PI / .9 / EX * mk)); O.key = new Float32Array(24); key.forEach((c, a) => O.key.set(c, a * 3));
  // the sky on snow: up, mean, and the difference between the side of the sun and the other
  O.dark = 1 - .46 * (back || 0) * sm(13, 6, p.el) * sm(-3.2, -.6, p.el); const sh = SN[1].map(v => v * O.dark * PI / .9 / (p.el > -1 ? ES : EX)), e0 = ir.slice(0, 3).map((v, q) => Math.max(v, 1e-9)); O.E0 = sh.map(v => v * .90); O.Em = sh.map(v => v * 2.2); O.Ex = ir.slice(3, 6).map((v, q) => v * Math.min(2, sh[q] / e0[q]) * (1 + (APP.du5 === undefined ? 1.1 : APP.du5) * sm(4, 0, p.el) * sm(-9, -5, p.el)) * .8);
  // cirrus at ten kilometres keeps the sun a quarter of an hour longer
  { const X = [-6.5, -5, -3.6, -2.4, -1.2, 0, 2.5], C = [[0, 0, 0], [.004, .002, .004], [.060, .018, .026], [.34, .100, .110], [.95, .30, .27], [1.35, .50, .38], [1.35, .62, .42]], c = p.el >= 2.5 ? null : (() => { let j = 0; const x = Math.max(-6.5, p.el); while (j < 5 && X[j + 1] <= x) j++; const g = (x - X[j]) / (X[j + 1] - X[j]); return C[j].map((v, q) => v + (C[j + 1][q] - v) * g); })(), w = sm(2.5, 5, p.el), hi = ks.map(v => v * .26), lo = (c || C[6]).map(v => v / EX); O.cir = lo.map((v, q) => v + (hi[q] - v) * w); if (moon) O.cir = O.cir.map((v, q) => v + [.016, .022, .036][q] * mk / EX); }
  const laz = LIGHT.vec(p.az, 0); O.laz = [laz[0], laz[1]];
  const S = DATA.skyTab, NE = LIGHT.NE, w3 = s.NA * 3, n = w3 * s.NE, B = LIGHT.buf, A = LIGHT.airB; for (let e = 0; e < NE; e++) { const y = e / (NE - 1) * (s.NE - 1), y0 = Math.min(s.NE - 2, Math.floor(y)), g = y - y0; for (let a = 0; a < w3; a++) { const o = y0 * w3 + a, u = S[i * n + o] * (1 - g) + S[i * n + o + w3] * g, v = S[(i + 1) * n + o] * (1 - g) + S[(i + 1) * n + o + w3] * g; B[e * w3 + a] = Math.max(u + (v - u) * f, 0) + night[a % 3] * .30 * nn; } }
  { const w = sm(5, -1, p.el) * sm(-10, -5, p.el); const gk = Math.min(1, SU[0][0] / .99) ** (APP.du4 === undefined ? .85 : APP.du4), g2 = APP.du3 === undefined ? 1.25 : APP.du3; O.gl = [.170, .088, .098].map(v => v * w * g2 * gk * 3.14159 / .9 / EX); }
  if (!LIGHT.phi) { LIGHT.phi = Array.from({ length: s.NA }, (_, a) => Math.pow(a / (s.NA - 1), 1.6)); LIGHT.elev = Array.from({ length: NE }, (_, e) => { const v = e / (NE - 1) * 2 - 1; return v < 0 ? -v * v * 14 : v * v * 90; }); }
  const side = x => sm(.06, .56, x), cs = LIGHT.curve([.6, 3.4, 6, 9.5, 28, 70], SK), cu = LIGHT.curve([.6, 3.4, 8.5, 28], SU);
  for (let e = 0; e < NE; e++) { const z0 = LIGHT.elev[e], c = cs(z0), u = cu(z0), g = bu * sm(2, 16, z0), hi = 1 - sm(24, 60, z0);
    for (let a = 0; a < s.NA; a++) { const d = side(LIGHT.phi[a]), o = (e * s.NA + a) * 3, w = wu * hi * (1 - d) + ws * d; for (let q = 0; q < 3; q++) { const v = B[o + q] * (1 - [.42, .30, .14][q] * g), k = c[q] / EX, l = u[q] / EX; B[o + q] = v + (l + (k - l) * (1 - (1 - d) * hi) - v) * w; } } }
  const nA = sm(-5, -10, p.el), nC = [.84, 1, 1.30]; for (let e = 0; e < NE; e++) { const g = nA * (1 - sm(.3, 13, LIGHT.elev[e])); if (g > 0) for (let a = 0; a < s.NA; a++) for (let q = 0; q < 3; q++) B[(e * s.NA + a) * 3 + q] *= 1 + (nC[q] - 1) * g; }
  for (let a = 0; a < 24; a++) { const d = side(Math.pow(a / 23, 1.6)), w = wu * (1 - d) + ws * d; for (let q = 0; q < 3; q++) { const o = a * 3 + q, v = Math.max(s.AIR[i][a][q] + (s.AIR[i + 1][a][q] - s.AIR[i][a][q]) * f, 0) + night[q] * .30 * nn; A[o] = (v + ((SU[0][q] + (SK[0][q] - SU[0][q]) * d) / EX - v) * w) * (1 + (nC[q] - 1) * nA); } }
  const gl = GLX.gl; gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, LIGHT.skyT.t); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, s.NA, NE, gl.RGB, gl.FLOAT, B); gl.bindTexture(gl.TEXTURE_2D, LIGHT.airT.t); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 24, 1, gl.RGB, gl.FLOAT, A);
  // height of the shadow that rises through the air at dusk and sinks at dawn
  const SX = [26, 10, 6, 3, 1, 0, -1, -1.4, -3], SY = [900, 1500, 1950, 2450, 2950, 3400, 4600, 4600, -2000]; let a = 0; const es = Math.max(-3, Math.min(26, p.el)); while (a < SX.length - 2 && SX[a + 1] > es) a++; O.sun = LIGHT.vec(p.az, p.el); O.sunC = [0, 1, 2].map(q => Math.max(moon ? 0 : k0[7][q], 0) * EX * sm(-1.6, -.3, p.el)); O.shade = [SY[a] + (SY[a + 1] - SY[a]) * (SX[a] - es) / (SX[a] - SX[a + 1]), 520]; return O;
};
LIGHT.uniforms = O => ({ uT: O.shadowT, uAirZ: 1 - .42 * sstep(1.3, 5, APP.zoom || 1), uPen: O.keyMoon ? 6 : 3.2, uExp: O.exp, uKey: 1, uKeyC: O.key, uL: O.L, uE0: O.E0, uEx: O.Ex, uEm: O.Em, uGl: O.gl, uLaz: O.laz, uAir: LIGHT.airT, uHaze: O.haze || 1, uShade: O.shade });
