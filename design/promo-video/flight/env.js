// Light of the flight: presets by hour (sun and moon direction and colour, sky, haze, exposure), blended by the timeline.
(function () {
'use strict';
const F = window.Flight = window.Flight || {};
const dir = (azDeg, elDeg) => { const a = azDeg * Math.PI / 180, e = elDeg * Math.PI / 180; return [Math.sin(a) * Math.cos(e), Math.sin(e), -Math.cos(a) * Math.cos(e)]; }; // az from north, clockwise; z is south
F.dir = dir;
const moon = dir(207, 7.5);
const P0 = { belt: 0, uMoonDir: moon, uLampCol: [1, .70, .40], cloud: 1760, cirrus: 1, tint: [1, 1, 1], shk: 26 };
const mk = o => Object.assign({}, P0, o);
F.ENV = {
  gold:   mk({ night: .7, uSunDir: dir(214, 3.4),  uSunCol: [3.4, 1.6, .6], uMoonCol: [0, 0, 0], uSkyZen: [.05, .12, .38], uSkyHor: [.58, .40, .34], uAmb: [.075, .12, .30], uFogCol: [.40, .30, .34], uGlowCol: [.8, .36, .13], fog: .000016, stars: 0, exp: .30, sat: 1.14, bloom: .26, thr: 1.0 }),
  gold2:  mk({ night: .2, uSunDir: dir(224, 5),  uSunCol: [3.4, 1.6, .6], uMoonCol: [0, 0, 0], uSkyZen: [.05, .12, .38], uSkyHor: [.58, .40, .34], uAmb: [.075, .12, .30], uFogCol: [.52, .42, .44], uGlowCol: [1.5, .66, .24], fog: .000035, stars: 0, exp: .38, sat: 1.08, bloom: .26, thr: 1.0 }),
  sunset: mk({ night: .35, uSunDir: dir(221, 2.6), uSunCol: [3.0, 1.12, .40], uMoonCol: [0, 0, 0], uSkyZen: [.035, .08, .30], uSkyHor: [.62, .30, .20], uAmb: [.07, .10, .27], uFogCol: [.50, .34, .34], uGlowCol: [1.8, .60, .18], fog: .00005, stars: 0, exp: .52, sat: 1.08, bloom: .28, thr: 1.0 }),
  sunset2:mk({ belt: .6, night: .45, uSunDir: dir(238, .6), uSunCol: [1.6, .50, .16], uMoonCol: [0, 0, 0], uSkyZen: [.03, .07, .27], uSkyHor: [.60, .28, .20], uAmb: [.10, .13, .31], uFogCol: [.42, .28, .32], uGlowCol: [1.7, .55, .18], fog: .00005, stars: .05, exp: .95, sat: 1.08, bloom: .3, thr: .9 }),
  blue:   mk({ belt: .3, night: .9, uSunDir: dir(243, -5),  uSunCol: [0, 0, 0], uMoonCol: [.012, .018, .03], uSkyZen: [.012, .028, .10], uSkyHor: [.16, .14, .22], uAmb: [.035, .055, .13], uFogCol: [.06, .07, .13], uGlowCol: [.5, .16, .08], fog: .00006, stars: .35, exp: 1.5, tint: [1, 1, 1.04], sat: 1.05, bloom: .34, thr: .5 }),
  night:  mk({ night: 1, uSunDir: dir(260, -30), uSunCol: [0, 0, 0], uMoonCol: [.05, .064, .095], uSkyZen: [.0008, .0016, .0055], uSkyHor: [.0035, .0055, .013], uAmb: [.0030, .0046, .011], uFogCol: [.006, .009, .02], uGlowCol: [0, 0, 0], fog: .00005, stars: 1, cirrus: .8, exp: 3.0, tint: [.96, 1, 1.08], sat: 1.0, bloom: .3, thr: .3}),
  dawn:   mk({ night: .7, uSunDir: dir(150, -3.5), uSunCol: [0, 0, 0], uMoonCol: [.008, .012, .02], uSkyZen: [.02, .045, .15], uSkyHor: [.46, .22, .20], uAmb: [.05, .065, .14], uFogCol: [.12, .10, .15], uGlowCol: [1.0, .34, .16], fog: .00006, stars: .25, exp: 1.4, tint: [1, 1, 1.02], sat: 1.06, bloom: .32, thr: .6 }),
  dawn2:  mk({ night: .7, uSunDir: dir(128, -3.5), uSunCol: [0, 0, 0], uMoonCol: [.008, .012, .02], uSkyZen: [.02, .045, .15], uSkyHor: [.42, .22, .22], uAmb: [.05, .065, .14], uFogCol: [.12, .10, .15], uGlowCol: [.9, .32, .16], fog: .00006, stars: .25, exp: 1.4, tint: [1, 1, 1.02], sat: 1.06, bloom: .32, thr: .6 }),
  sunrise:mk({ night: .05, uSunDir: dir(128, 4),  uSunCol: [3.3, 1.45, .62], uMoonCol: [0, 0, 0], uSkyZen: [.08, .18, .46], uSkyHor: [.70, .50, .44], uAmb: [.075, .12, .30], uFogCol: [.52, .44, .48], uGlowCol: [1.5, .62, .25], fog: .00004, stars: 0, exp: .50, sat: 1.08, bloom: .24, thr: 1.0 }),
  morning:mk({ night: 0, uSunDir: dir(128, 9), uSunCol: [3.4, 2.2, 1.3], uMoonCol: [0, 0, 0], uSkyZen: [.055, .17, .50], uSkyHor: [.56, .56, .66], uAmb: [.09, .16, .38], uFogCol: [.48, .57, .70], uGlowCol: [.9, .7, .45], fog: .00003, stars: 0, exp: .40, sat: 1.08, bloom: .2, thr: 1.2 }),
};
const norm = v => { const l = Math.hypot(...v); return v.map(x => x / l); };
F.mixEnv = (a, b, t) => { const A = F.ENV[a], B = F.ENV[b], o = {}; for (const k in A) { const x = A[k], y = B[k]; o[k] = Array.isArray(x) ? x.map((v, i) => v + (y[i] - v) * t) : x + (y - x) * t; }
  // exposure and light levels blend in log space so dusk does not flash
  for (const k of ['exp', 'fog']) o[k] = Math.exp(Math.log(A[k]) * (1 - t) + Math.log(B[k]) * t);
  o.uSunDir = norm(o.uSunDir); o.uMoonDir = norm(o.uMoonDir); return o; };
F.look = (cam, target, fovDeg, roll = 0) => { const f = norm(target.map((v, i) => v - cam[i])); let r = norm([-f[2], 0, f[0]]); let u = [r[1] * f[2] - r[2] * f[1], r[2] * f[0] - r[0] * f[2], r[0] * f[1] - r[1] * f[0]];
  if (roll) { const c = Math.cos(roll), s = Math.sin(roll); const r2 = r.map((v, i) => v * c + u[i] * s), u2 = u.map((v, i) => v * c - r[i] * s); r = r2; u = u2; }
  return { cam, fwd: f, right: r, up: u, tan: Math.tan(fovDeg * Math.PI / 360) }; };
})();
