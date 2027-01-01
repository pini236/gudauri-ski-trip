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
LIGHT.MOON = { az: 214.1, el: 24, t: 930 }; // young moon; its shadows reuse the minute when the sun stood in the same direction
// dusk and night, composed by hand in picture values (what reaches the film): the sky away from the sun at 1, 6, 13, 30 and 70 degrees, and flat snow
LIGHT.ART = [
  [-1.2, [.24, .19, .30], [.46, .27, .36], [.36, .27, .43], [.15, .155, .34], [.070, .090, .235], [.120, .112, .205]],
  [-2.9, [.115, .125, .25], [.235, .165, .30], [.19, .165, .345], [.080, .100, .27], [.036, .058, .185], [.062, .070, .155]],
  [-5.4, [.050, .075, .165], [.062, .080, .185], [.052, .076, .19], [.026, .050, .155], [.013, .029, .105], [.020, .034, .092]],
  [-8.8, [.024, .043, .108], [.020, .037, .097], [.015, .030, .085], [.009, .020, .064], [.0055, .0135, .048], [.0095, .0185, .050]],
  [-14, [.020, .036, .090], [.016, .030, .082], [.012, .025, .072], [.0075, .017, .055], [.0045, .0115, .042], [.008, .016, .044]]];
LIGHT.art = function (el) { const A = LIGHT.ART; el = Math.max(-14, Math.min(-1.2, el)); let i = 0; while (i < A.length - 2 && A[i + 1][0] > el) i++; const f = (A[i][0] - el) / (A[i][0] - A[i + 1][0]); return A[i].slice(1).map((c, k) => c.map((v, q) => v + (A[i + 1][k + 1][q] - v) * f)); };
LIGHT.at = function (m, glare) {
  const s = DATA.sky, p = LIGHT.sun(m), E = s.EL, el = Math.max(E[0], Math.min(E[E.length - 1] - 1e-6, p.el)); let i = 0; while (E[i + 1] <= el) i++; const f = (el - E[i]) / (E[i + 1] - E[i]), mix = (a, b) => a.map((v, k) => v + (b[k] - v) * f);
  // exposure: what a photographer would choose, by the height of the sun; after sunset it lets the evening fall
  const X = [26, 15, 10, 6.2, 3, 1, -.5, -2, -4, -6, -9, -14], Y = [2.32, 2.78, 3.22, 3.78, 4.40, 5.06, 5.9, 7.2, 8.3, 8.9, 9.1, 9.1]; let xa = 0; const eq = Math.max(-14, Math.min(26, p.el)); while (xa < X.length - 2 && X[xa + 1] > eq) xa++; const g2 = (X[xa] - eq) / (X[xa] - X[xa + 1]), ev = Y[xa] + (Y[xa + 1] - Y[xa]) * g2 - (glare || 0), EX = Math.pow(2, ev), sm = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); }, art = LIGHT.art(p.el), wa = sm(.8, -1.4, p.el), ws = .60 * wa + .40 * sm(-1.4, -3.2, p.el);
  const ir = mix(s.IR[i], s.IR[i + 1]); let key = []; for (let a = 0; a < 8; a++) key.push(mix(s.TR[i][a], s.TR[i + 1][a]).map(v => Math.max(v, 0)));
  const air = []; for (let a = 0; a < 24; a++) air.push(mix(s.AIR[i][a], s.AIR[i + 1][a]));
  // night: moon and starlight as a long exposure sees them
  const nt = Math.min(1, Math.max(0, (-p.el - 5) / 5)), mk = [.30, .43, .80].map(v => v / EX), night = [.045e-3, .10e-3, .23e-3];
  const O = { t: m, az: p.az, el: p.el, night: nt, ev, exp: EX }; const useMoon = p.el < -4.2; const k = useMoon ? Math.min(1, (-p.el - 4.2) / 4) : 1, bu = sm(560, 740, m) * (1 - sm(850, 1000, m)), D = useMoon ? LIGHT.vec(LIGHT.MOON.az, LIGHT.MOON.el) : LIGHT.vec(p.az + 56 * bu, Math.max(p.el, -1) - 8.5 * bu); // near noon the modelling light leans to the west, or the snow goes flat
  if (useMoon) key = key.map(() => mk.map(v => v * k)); O.keyMoon = useMoon; O.shadowT = useMoon ? LIGHT.MOON.t : m; O.L = D; O.key = new Float32Array(24); key.forEach((c, a) => O.key.set(c, a * 3));
  if (!useMoon) { const w = Math.min(1, Math.max(0, (6.5 - p.el) / 6)), v = w * w * (3 - 2 * w); key = key.map(c => [c[0] * (1 + .04 * v), c[1] * (1 - .20 * v), c[2] * (1 - .3 * v) + .27 * v * c[0]]); } // low sun: gold, then rose
  const nn = Math.min(1, Math.max(0, (-p.el - 1) / 7)); O.E0 = ir.slice(0, 3).map((v, a) => Math.max(v, 0) + night[a] * nn); O.Ex = ir.slice(3, 6).map(v => v); O.Em = ir.slice(6, 9).map((v, a) => Math.max(v, 0) + night[a] * 2 * nn);
  // open shade on snow is blue; the three-band model greys it a little, so its colour is restored here
  const blue = (c, k) => { const l = lum(c); return [l + (c[0] - l) * k, l + (c[1] - l) * k, l + (c[2] - l) * k].map(v => Math.max(v, 0)); }, bk = 1.02 + .78 * Math.min(1, Math.max(0, (13 - p.el) / 12)) * (1 - nt); const hw = Math.min(1, Math.max(0, (14 - p.el) / 12)), hue = c => [c[0] * (1.16 + .14 * hw), c[1] * (1.06 - .11 * hw), c[2] * (1.02 - .02 * hw)].map(v => v * (1.18 - .18 * hw)); O.E0 = hue(blue(O.E0, bk)).map(v => v * (1 - .26 * bu)); O.Em = hue(blue(O.Em, bk)).map(v => v * (1 - .26 * bu)); O.haze = 1 - .35 * bu;
  { const X0 = art[5].map(v => v * 3.14159 / .9 / EX); O.E0 = O.E0.map((v, q) => v + (X0[q] * .90 - v) * wa); O.Em = O.Em.map((v, q) => v + (X0[q] * 2.2 - v) * wa); }
  // cirrus at ten kilometres keeps the sun a quarter of an hour longer
  { const k2 = LIGHT.k2 || (LIGHT.k2 = (() => { let j = 0; while (E[j + 1] <= 2.5) j++; const g = (2.5 - E[j]) / (E[j + 1] - E[j]); return s.TR[j][7].map((v, q) => v + (s.TR[j + 1][7][q] - v) * g); })()), X = [-6.5, -5, -3.6, -2.4, -1.2, 0, 2.5], C = [[0, 0, 0], [.004, .001, .0016], [.075, .015, .020], [.32, .080, .074], [.68, .22, .145], [.95, .50, .32], [1, 1, 1]]; let j = 0; const x = Math.max(-6.5, Math.min(2.5 - 1e-6, p.el)); while (X[j + 1] <= x) j++; const g = (x - X[j]) / (X[j + 1] - X[j]); O.cir = p.el >= 2.5 ? key[7].map(v => v * .22) : k2.map((v, q) => v * (C[j][q] + (C[j + 1][q] - C[j][q]) * g) * .22); if (useMoon) O.cir = O.cir.map((v, q) => v + [.016, .024, .044][q] * k / EX); }
  const laz = LIGHT.vec(p.az, 0); O.laz = [laz[0], laz[1]];
  const S = DATA.skyTab, n = s.NA * s.NE * 3, B = LIGHT.buf; for (let a = 0; a < n; a++) { const u = S[i * n + a], v = S[(i + 1) * n + a]; B[a] = Math.max(u + (v - u) * f, 0); } for (let a = 0; a < n; a += 3) { B[a] += night[0] * .30 * nn; B[a + 1] += night[1] * .30 * nn; B[a + 2] += night[2] * .30 * nn; }
  { const row = e => { const v = (Math.sqrt(e / 90) * .5 + .5) * 63; return Math.round(v) * s.NA * 3; }, r1 = row(1), r5 = row(5), w = sm(5, -1, p.el) * sm(-10, -5, p.el); O.gl = [0, 1, 2].map(q => (B[r1 + q] + B[r5 + q]) * .5 * .22 * w * 3.14159 * [1.08, .92, .86][q]); }
  if (wa > 0) { if (!LIGHT.phi) { LIGHT.phi = Array.from({ length: s.NA }, (_, a) => Math.pow(a / (s.NA - 1), 1.6)); LIGHT.elev = Array.from({ length: s.NE }, (_, e) => { const v = e / (s.NE - 1) * 2 - 1; return v < 0 ? -v * v * 14 : v * v * 90; }); } const n2 = sm(-7, -11, p.el), st = [1, 6, 13, 30, 70];
    for (let e = 0; e < s.NE; e++) { const z = Math.max(1, Math.min(69.99, LIGHT.elev[e])); let j = 0; while (j < 3 && st[j + 1] <= z) j++; const f2 = sm(0, 1, (z - st[j]) / (st[j + 1] - st[j])); const c = [0, 1, 2].map(q => (art[j][q] + (art[j + 1][q] - art[j][q]) * f2) / EX); for (let a = 0; a < s.NA; a++) { const w = ws * Math.max(sm(.08, .52, LIGHT.phi[a]), n2), o = (e * s.NA + a) * 3; for (let q = 0; q < 3; q++) B[o + q] += (c[q] - B[o + q]) * w; } } }
  air.forEach((c, a) => { for (let q = 0; q < 3; q++) LIGHT.airB[a * 3 + q] = Math.max(c[q], 0) + night[q] * .30 * nn; });
  if (bu > 0) for (let e = 32; e < s.NE; e++) { const g = bu * sm(2, 16, ((e / (s.NE - 1) * 2 - 1) ** 2) * 90); for (let a = 0; a < s.NA; a++) { const o = (e * s.NA + a) * 3; B[o] *= 1 - .42 * g; B[o + 1] *= 1 - .30 * g; B[o + 2] *= 1 - .14 * g; } } // a polarising filter
  { const w = Math.min(1, Math.max(0, (3.5 - p.el) / 3.5)) * Math.min(1, Math.max(0, (p.el + 9) / 5)); if (w > 0) { const g = 1 - .13 * w, b = 1 + .22 * w; for (let a = 0; a < n; a += 3) { B[a + 1] *= g; B[a + 2] *= b; } for (let a = 0; a < 72; a += 3) { LIGHT.airB[a + 1] *= g; LIGHT.airB[a + 2] *= b; } } O.Ex = O.Ex.map(v => v * (1 + .7 * w)); }
  if (wa > 0) { const n2 = sm(-7, -11, p.el); for (let a = 0; a < 24; a++) { const w = ws * Math.max(sm(.08, .52, Math.pow(a / 23, 1.6)), n2); for (let q = 0; q < 3; q++) { const o = a * 3 + q; LIGHT.airB[o] += (art[0][q] * .92 / EX - LIGHT.airB[o]) * w; } } }
  const gl = GLX.gl; gl.activeTexture(gl.TEXTURE15); gl.bindTexture(gl.TEXTURE_2D, LIGHT.skyT.t); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, s.NA, s.NE, gl.RGB, gl.FLOAT, B); gl.bindTexture(gl.TEXTURE_2D, LIGHT.airT.t); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, 24, 1, gl.RGB, gl.FLOAT, LIGHT.airB);
  // height of the shadow that rises through the air at dusk and sinks at dawn
  const SX = [26, 10, 6, 3, 1, 0, -1, -1.4, -3], SY = [900, 1500, 1950, 2450, 2950, 3400, 4600, 4600, -2000]; let a = 0; const es = Math.max(-3, Math.min(26, p.el)); while (a < SX.length - 2 && SX[a + 1] > es) a++; O.sun = LIGHT.vec(p.az, p.el); O.sunC = [0, 1, 2].map(q => Math.max(O.keyMoon ? 0 : key[7][q], 0) * EX * sm(-1.6, -.3, p.el)); O.shade = [SY[a] + (SY[a + 1] - SY[a]) * (SX[a] - es) / (SX[a] - SX[a + 1]), 520]; return O;
};
LIGHT.uniforms = O => ({ uT: O.shadowT, uPen: O.keyMoon ? 5 : 3.6, uExp: O.exp, uKey: 1, uKeyC: O.key, uL: O.L, uE0: O.E0, uEx: O.Ex, uEm: O.Em, uGl: O.gl, uLaz: O.laz, uAir: LIGHT.airT, uHaze: O.haze || 1, uShade: O.shade });
