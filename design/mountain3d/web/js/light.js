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
LIGHT.init = function () { const gl = GLX.gl, s = DATA.sky; LIGHT.buf = new Float32Array(s.NA * s.NE * 3); LIGHT.skyT = GLX.tex(s.NA, s.NE, { i: gl.RGB16F, f: gl.RGB, t: gl.FLOAT }, LIGHT.buf); LIGHT.airB = new Float32Array(24 * 3); LIGHT.airT = GLX.tex(24, 1, { i: gl.RGB16F, f: gl.RGB, t: gl.FLOAT }, LIGHT.airB); LIGHT.last = null; };
LIGHT.MOON = { az: 226.5, el: 17, t: 990 }; // young moon; its shadows reuse the minute when the sun stood in the same direction
// The grade of the day, composed in the colours that are seen and turned back into light by bake/grade.py (values that reach the film):
// snow that faces the sun, and snow in open shade, by the height of the sun
LIGHT.SNOW = [
  [26, [1.68, 1.71, 1.62], [.104, .153, .276]],
  [15, [1.76, 1.61, 1.29], [.103, .15, .269]],
  [10, [1.9, 1.25, .688], [.0986, .141, .254]],
  [6.5, [1.9, .934, .393], [.0946, .131, .239]],
  [4, [1.76, .666, .263], [.092, .123, .226]],
  [2.5, [1.64, .501, .202], [.0881, .115, .213]],
  [1.2, [1.47, .382, .175], [.0843, .108, .199]],
  [0, [.938, .254, .164], [.0792, .0981, .184]],
  [-1.2, [.425, .157, .165], [.0708, .0915, .165]],
  [-2.9, [0, 0, 0], [.0541, .0746, .138]],
  [-5.4, [0, 0, 0], [.0406, .0588, .107]],
  [-8.8, [0, 0, 0], [.0307, .045, .0753]],
  [-14, [0, 0, 0], [.025, .037, .0624]]];
// the sky away from the sun at 0.6, 3.4, 8.5, 28 and 70 degrees
LIGHT.SKY = [
  [14, [.58, .704, .796], [.402, .544, .737], [.218, .352, .592], [.0894, .181, .376], [.0488, .102, .223]],
  [8, [.94, .694, .485], [.678, .594, .524], [.249, .354, .567], [.0951, .181, .376], [.048, .0956, .209]],
  [5, [1.02, .566, .359], [.867, .511, .399], [.269, .336, .548], [.0986, .173, .358], [.0483, .0904, .196]],
  [2.5, [.846, .42, .334], [.978, .415, .348], [.291, .303, .496], [.0993, .161, .331], [.0485, .0852, .183]],
  [0.5, [.391, .307, .368], [.857, .329, .321], [.29, .268, .45], [.0944, .147, .3], [.0487, .0802, .172]],
  [-1.2, [.17, .19, .271], [.429, .238, .289], [.18, .202, .343], [.0821, .121, .242], [.0446, .0717, .144]],
  [-2.9, [.0945, .123, .189], [.173, .153, .224], [.105, .132, .225], [.0581, .0896, .18], [.0311, .0536, .118]],
  [-5.4, [.0568, .0775, .129], [.0661, .0837, .145], [.0564, .0745, .141], [.0358, .0526, .109], [.02, .0331, .0745]],
  [-8.8, [.0423, .0558, .0818], [.0365, .0498, .0779], [.0285, .0416, .0694], [.0192, .03, .0545], [.0132, .0218, .0413]],
  [-14, [.0389, .0511, .0734], [.032, .044, .0673], [.0251, .037, .0614], [.0168, .0265, .0479], [.0119, .0194, .037]]];
// and toward the sun at 0.6, 3.4, 8.5 and 28 degrees
LIGHT.SUNS = [
  [14, [1.33, 1.09, .747], [1.08, .988, .791], [.581, .691, .744], [.186, .294, .486]],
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
LIGHT.at = function (m, glare) {
  const s = DATA.sky, p = LIGHT.sun(m), E = s.EL, el = Math.max(E[0], Math.min(E[E.length - 1] - 1e-6, p.el)); let i = 0; while (E[i + 1] <= el) i++; const f = (el - E[i]) / (E[i + 1] - E[i]), mix = (a, b) => a.map((v, k) => v + (b[k] - v) * f), sm = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
  // exposure: what a photographer would choose, by the height of the sun; after sunset it lets the evening fall. Into the sun the picture closes a little
  const X = [26, 15, 10, 6.2, 3, 1, -.5, -2, -4, -6, -9, -14], Y = [2.72, 3.02, 3.32, 3.78, 4.40, 5.06, 5.9, 7.2, 8.3, 8.9, 9.1, 9.1]; let xa = 0; const eq = Math.max(-14, Math.min(26, p.el)); while (xa < X.length - 2 && X[xa + 1] > eq) xa++; const ev0 = Y[xa] + (Y[xa + 1] - Y[xa]) * (X[xa] - eq) / (X[xa] - X[xa + 1]), ev = ev0 - (glare || 0), EX = Math.pow(2, ev), ES = Math.pow(2, ev0 - .55 * (glare || 0)), PI = Math.PI;
  const moon = p.el < -4.2, mk = moon ? Math.min(1, (-p.el - 4.2) / 4) : 0, nt = Math.min(1, Math.max(0, (-p.el - 5) / 5)), nn = Math.min(1, Math.max(0, (-p.el - 1) / 7)), night = [.066e-3, .108e-3, .200e-3], bu = sm(560, 740, m) * (1 - sm(850, 1000, m)), ir = mix(s.IR[i], s.IR[i + 1]), SN = LIGHT.row(LIGHT.SNOW, p.el), SK = LIGHT.row(LIGHT.SKY, p.el), SU = LIGHT.row(LIGHT.SUNS, p.el), ws = .86 * sm(19, 13, p.el) + .14 * sm(-1.4, -3.2, p.el), wu = .72 * sm(16, 9, p.el) + .28 * sm(-1.4, -3.2, p.el);
  // near noon the modelling light leans to the west, or the snow goes flat
  const O = { t: m, az: p.az, el: p.el, night: nt, ev, exp: EX, keyMoon: moon, mk, shadowT: moon ? LIGHT.MOON.t : m, haze: 1 - .45 * bu, L: moon ? LIGHT.vec(LIGHT.MOON.az, LIGHT.MOON.el) : LIGHT.vec(p.az + 50 * bu, Math.max(p.el, -1) - 7 * bu) };
  // the sun: colour from the table at 3000 m, and from the air between the heights
  const k0 = []; for (let a = 0; a < 8; a++) k0.push(mix(s.TR[i][a], s.TR[i + 1][a]).map(v => Math.max(v, 0)));
  const fade = sm(-2.9, -1.1, p.el), face = [0, 1, 2].map(q => Math.max(SN[0][q] - .7 * SN[1][q], 0) * PI / .9 / ES); let key = k0.map(c => face.map((v, q) => v * Math.pow(k0[4][q] > 1e-6 ? Math.max(.42, Math.min(1.45, c[q] / k0[4][q])) : 1, .75) * fade)); const ks = key[7].map(v => v);
  if (moon) key = key.map(() => [.0400, .0550, .0960].map(v => v * PI / .9 / EX * mk)); O.key = new Float32Array(24); key.forEach((c, a) => O.key.set(c, a * 3));
  // the sky on snow: up, mean, and the difference between the side of the sun and the other
  const sh = SN[1].map(v => v * PI / .9 / (p.el > -1 ? ES : EX)), e0 = ir.slice(0, 3).map((v, q) => Math.max(v, 1e-9)); O.E0 = sh.map(v => v * .90); O.Em = sh.map(v => v * 2.2); O.Ex = ir.slice(3, 6).map((v, q) => v * Math.min(2, sh[q] / e0[q]) * (1 + .8 * sm(4, 0, p.el) * sm(-9, -5, p.el)) * .8);
  // cirrus at ten kilometres keeps the sun a quarter of an hour longer
  { const X = [-6.5, -5, -3.6, -2.4, -1.2, 0, 2.5], C = [[0, 0, 0], [.004, .002, .004], [.060, .018, .026], [.34, .100, .110], [.95, .30, .27], [1.35, .50, .38], [1.35, .62, .42]], c = p.el >= 2.5 ? null : (() => { let j = 0; const x = Math.max(-6.5, p.el); while (j < 5 && X[j + 1] <= x) j++; const g = (x - X[j]) / (X[j + 1] - X[j]); return C[j].map((v, q) => v + (C[j + 1][q] - v) * g); })(), w = sm(2.5, 5, p.el), hi = ks.map(v => v * .26), lo = (c || C[6]).map(v => v / EX); O.cir = lo.map((v, q) => v + (hi[q] - v) * w); if (moon) O.cir = O.cir.map((v, q) => v + [.016, .022, .036][q] * mk / EX); }
  const laz = LIGHT.vec(p.az, 0); O.laz = [laz[0], laz[1]];
  const S = DATA.skyTab, n = s.NA * s.NE * 3, B = LIGHT.buf, A = LIGHT.airB; for (let a = 0; a < n; a++) { const u = S[i * n + a], v = S[(i + 1) * n + a]; B[a] = Math.max(u + (v - u) * f, 0) + night[a % 3] * .30 * nn; }
  { const row = e => { const v = (Math.sqrt(e / 90) * .5 + .5) * 63; return Math.round(v) * s.NA * 3; }, r1 = row(1), r5 = row(5), w = sm(5, -1, p.el) * sm(-10, -5, p.el); const gk = Math.min(1, SU[0][0] / .99) ** 1.25; O.gl = [.170, .088, .098].map(v => v * w * gk * 3.14159 / .9 / EX); }
  if (!LIGHT.phi) { LIGHT.phi = Array.from({ length: s.NA }, (_, a) => Math.pow(a / (s.NA - 1), 1.6)); LIGHT.elev = Array.from({ length: s.NE }, (_, e) => { const v = e / (s.NE - 1) * 2 - 1; return v < 0 ? -v * v * 14 : v * v * 90; }); }
  const st = [.6, 3.4, 8.5, 28, 70], side = x => sm(.06, .56, x), at = (T, z) => { let j = 0; while (j < T.length - 2 && st[j + 1] <= z) j++; const g = sm(0, 1, (z - st[j]) / (st[j + 1] - st[j])); return [0, 1, 2].map(q => (T[j][q] + (T[j + 1][q] - T[j][q]) * g) / EX); };
  for (let e = 0; e < s.NE; e++) { const z0 = LIGHT.elev[e], z = Math.max(.6, Math.min(69.99, z0)), c = at(SK, z), u = at(SU, Math.min(z, 27.99)), g = bu * sm(2, 16, z0), hi = 1 - sm(24, 60, z0);
    for (let a = 0; a < s.NA; a++) { const d = side(LIGHT.phi[a]), o = (e * s.NA + a) * 3, w = wu * hi * (1 - d) + ws * d; for (let q = 0; q < 3; q++) { const v = B[o + q] * (1 - [.42, .30, .14][q] * g); B[o + q] = v + (u[q] + (c[q] - u[q]) * (1 - (1 - d) * hi) - v) * w; } } }
  const nA = sm(-5, -10, p.el), nC = [.84, 1, 1.30]; for (let e = 0; e < s.NE; e++) { const g = nA * (1 - sm(.3, 13, LIGHT.elev[e])); if (g > 0) for (let a = 0; a < s.NA; a++) for (let q = 0; q < 3; q++) B[(e * s.NA + a) * 3 + q] *= 1 + (nC[q] - 1) * g; }
  for (let a = 0; a < 24; a++) { const d = side(Math.pow(a / 23, 1.6)), w = wu * (1 - d) + ws * d; for (let q = 0; q < 3; q++) { const o = a * 3 + q, v = Math.max(s.AIR[i][a][q] + (s.AIR[i + 1][a][q] - s.AIR[i][a][q]) * f, 0) + night[q] * .30 * nn; A[o] = (v + ((SU[0][q] + (SK[0][q] - SU[0][q]) * d) / EX - v) * w) * (1 + (nC[q] - 1) * nA); } }
  const gl = GLX.gl; gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, LIGHT.skyT.t); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, s.NA, s.NE, gl.RGB, gl.FLOAT, B); gl.bindTexture(gl.TEXTURE_2D, LIGHT.airT.t); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 24, 1, gl.RGB, gl.FLOAT, A);
  // height of the shadow that rises through the air at dusk and sinks at dawn
  const SX = [26, 10, 6, 3, 1, 0, -1, -1.4, -3], SY = [900, 1500, 1950, 2450, 2950, 3400, 4600, 4600, -2000]; let a = 0; const es = Math.max(-3, Math.min(26, p.el)); while (a < SX.length - 2 && SX[a + 1] > es) a++; O.sun = LIGHT.vec(p.az, p.el); O.sunC = [0, 1, 2].map(q => Math.max(moon ? 0 : k0[7][q], 0) * EX * sm(-1.6, -.3, p.el)); O.shade = [SY[a] + (SY[a + 1] - SY[a]) * (SX[a] - es) / (SX[a] - SX[a + 1]), 520]; return O;
};
LIGHT.uniforms = O => ({ uT: O.shadowT, uPen: O.keyMoon ? 6 : 2.1 * (1 + .34 * Math.log2(Math.max(1, APP.zoom))), uExp: O.exp, uKey: 1, uKeyC: O.key, uL: O.L, uE0: O.E0, uEx: O.Ex, uEm: O.Em, uGl: O.gl, uLaz: O.laz, uAir: LIGHT.airT, uHaze: O.haze || 1, uShade: O.shade });
