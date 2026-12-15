// Light of the flight: presets by hour (sun and moon direction and colour, sky, haze, exposure), blended by the timeline.
(function () {
'use strict';
const F = window.Flight = window.Flight || {};
const dir = (azDeg, elDeg) => { const a = azDeg * Math.PI / 180, e = elDeg * Math.PI / 180; return [Math.sin(a) * Math.cos(e), Math.sin(e), -Math.cos(a) * Math.cos(e)]; }; // az from north, clockwise; z is south
F.dir = dir;
const moon = dir(300, 24);
F.ENV = {
  gold:   { night: 0, uSunDir: dir(232, 9),  uSunCol: [2.0, 1.25, .66], uMoonDir: moon, uMoonCol: [0, 0, 0], uSkyZen: [.06, .15, .42], uSkyHor: [.46, .42, .44], uAmb: [.20, .30, .52], uFogCol: [.52, .50, .56], uGlowCol: [1.2, .62, .25], uLampCol: [1, .82, .58], fog: .000035, stars: 0, cloud: 1760, cirrus: 1, exp: .62, tint: [1, 1, 1], sat: 1.06, bloom: .22, thr: 1.1 },
  sunset: { night: 0.12, uSunDir: dir(238, 2.2), uSunCol: [2.3, .92, .36], uMoonDir: moon, uMoonCol: [0, 0, 0], uSkyZen: [.035, .08, .30], uSkyHor: [.60, .30, .22], uAmb: [.14, .19, .40], uFogCol: [.50, .36, .38], uGlowCol: [1.7, .60, .18], uLampCol: [1, .82, .58], fog: .00005, stars: 0, cloud: 1760, cirrus: 1, exp: .80, tint: [1, 1, 1], sat: 1.08, bloom: .26, thr: 1.0 },
  blue:   { night: 0.85, uSunDir: dir(243, -5),  uSunCol: [0, 0, 0], uMoonDir: moon, uMoonCol: [.012, .018, .03], uSkyZen: [.012, .028, .10], uSkyHor: [.16, .14, .22], uAmb: [.035, .055, .13], uFogCol: [.06, .07, .13], uGlowCol: [.5, .16, .08], uLampCol: [1, .8, .55], fog: .00006, stars: .35, cloud: 1760, cirrus: 1, exp: 1.5, tint: [1, 1, 1.04], sat: 1.05, bloom: .34, thr: .5 },
  night:  { night: 1, uSunDir: dir(260, -30), uSunCol: [0, 0, 0], uMoonDir: moon, uMoonCol: [.042, .056, .088], uSkyZen: [.0008, .0016, .0055], uSkyHor: [.0035, .0055, .013], uAmb: [.0028, .0044, .011], uFogCol: [.006, .009, .02], uGlowCol: [0, 0, 0], uLampCol: [1, .70, .40], fog: .00005, stars: 1, cloud: 1760, cirrus: .8, exp: 3.0, tint: [.96, 1, 1.08], sat: 1.0, bloom: .42, thr: .12 },
  dawn:   { night: 0.7, uSunDir: dir(122, -3.5), uSunCol: [0, 0, 0], uMoonDir: moon, uMoonCol: [.008, .012, .02], uSkyZen: [.02, .045, .15], uSkyHor: [.42, .22, .22], uAmb: [.05, .065, .14], uFogCol: [.12, .10, .15], uGlowCol: [.9, .32, .16], uLampCol: [1, .8, .55], fog: .00006, stars: .25, cloud: 1760, cirrus: 1, exp: 1.4, tint: [1, 1, 1.02], sat: 1.06, bloom: .32, thr: .6 },
  sunrise:{ night: 0.05, uSunDir: dir(128, 5),  uSunCol: [2.2, 1.15, .58], uMoonDir: moon, uMoonCol: [0, 0, 0], uSkyZen: [.09, .19, .47], uSkyHor: [.70, .50, .44], uAmb: [.18, .26, .50], uFogCol: [.55, .46, .50], uGlowCol: [1.5, .62, .25], uLampCol: [1, .82, .58], fog: .00004, stars: 0, cloud: 1760, cirrus: 1, exp: .66, tint: [1, 1, 1], sat: 1.08, bloom: .24, thr: 1.0 },
  morning:{ night: 0, uSunDir: dir(140, 14), uSunCol: [2.3, 1.85, 1.4], uMoonDir: moon, uMoonCol: [0, 0, 0], uSkyZen: [.08, .20, .52], uSkyHor: [.50, .60, .74], uAmb: [.22, .34, .58], uFogCol: [.50, .58, .70], uGlowCol: [.9, .7, .45], uLampCol: [1, .82, .58], fog: .00003, stars: 0, cloud: 1760, cirrus: 1, exp: .56, tint: [1, 1, 1], sat: 1.08, bloom: .2, thr: 1.2 },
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
