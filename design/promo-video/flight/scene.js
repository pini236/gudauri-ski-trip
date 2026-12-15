// The season flight's scene: what is on the mountain and where the camera flies, second by second.
// Everything placed here comes from the repo's data: the elevation model, the existing runs, lifts, roads and village
// outlines (site/data/terrain.json, runs-and-lifts.json), the APPROXIMATE new routes and the lit line of decision 110
// (site/data/new-routes.json) and the snowmaking runs of site/data/whats-new.json. Nothing is traced from any picture.
(function () {
'use strict';
const F = window.Flight;
const ease = u => u < 0 ? 0 : u > 1 ? 1 : u * u * (3 - 2 * u), eio = u => u < 0 ? 0 : u > 1 ? 1 : u < .5 ? 4 * u * u * u : 1 - Math.pow(-2 * u + 2, 3) / 2, eout = u => 1 - Math.pow(1 - Math.min(1, Math.max(0, u)), 3);
const lerp = (a, b, u) => a + (b - a) * u, lerp3 = (a, b, u) => a.map((v, i) => v + (b[i] - v) * u), seg = (t, a, b) => Math.min(1, Math.max(0, (t - a) / (b - a)));
F.ease = ease; F.seg = seg; F.eout = eout;

// the beats (seconds). Every cut sits on a half second so a sound added later can land on it.
F.BEATS = [['cover', 0, 3], ['tatra', 3, 7], ['lifts', 7, 10], ['night', 10, 13.5], ['snow', 13.5, 17], ['kobi', 17, 20.5], ['cams', 20.5, 23.5], ['end', 23.5, 26]];
F.DUR = 26; F.FPS = 30;

F.Scene = function (R, ter, T, RL, NR, WN) {
  const P = F.proj(T), el = ter.elev;
  const path = pts => { const cum = [0]; for (let i = 1; i < pts.length; i++) cum.push(cum[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]));
    const at = s => { s = Math.max(0, Math.min(cum[cum.length - 1], s)); let i = 1; while (i < cum.length - 1 && cum[i] < s) i++; const u = (s - cum[i - 1]) / Math.max(1e-6, cum[i] - cum[i - 1]); return [lerp(pts[i - 1][0], pts[i][0], u), lerp(pts[i - 1][1], pts[i][1], u)]; };
    return { pts, len: cum[cum.length - 1], at, at3: (s, up = 0) => { const p = at(s); return [p[0], el(p[0], p[1]) + up, p[1]]; } }; };
  const route = id => { const r = NR.routes.find(r => r.id === id); return (r.g || RL.lifts.find(l => l.id === r.onLift).g).map(P); };
  const piste = key => RL.pistes.find(p => p.key === key).segs.map(s => s.g.map(P));
  const uphill = pts => el(pts[0][0], pts[0][1]) > el(pts[pts.length - 1][0], pts[pts.length - 1][1]) ? pts.slice().reverse() : pts;
  const BLUE = [.07, .33, 1], GOLD = [1, .74, .30], ICE = [.75, .9, 1.1];
  // the new lines, in the approximate look (hollow line, hollow cable)
  const tatra = path(route('tatra-3')), kobi = path(route('kobi-3')), lit = path(NR.litLines.find(l => l.id === 'new-goodaura-3').g.map(P));
  const L = { tatra: R.addLine(tatra.pts, 1, 11, BLUE), kobi: R.addLine(kobi.pts, 1, 11, BLUE),
    tb1: R.addLine(uphill(route('tbar-tatra')), 2, 6, GOLD), tb2: R.addLine(uphill(route('tbar-snowpark')), 2, 6, GOLD), carpet: R.addLine(uphill(route('carpet-covered')), 2, 5, GOLD) };
  const snowRefs = WN.items.find(i => i.id === 'snow').refs, bands = [];
  snowRefs.forEach(k => piste(k).forEach(s => bands.push(R.addLine(uphill(s), 3, 20, ICE))));
  const order = [L.tatra, L.kobi, L.tb1, L.tb2, L.carpet, ...bands];
  // lamps of the lit line, from the bottom up, alternating sides
  const lamps = []; { const n = Math.round(lit.len / 60); for (let i = 0; i <= n; i++) { const s = lit.len * (1 - i / n), a = lit.at(s), b = lit.at(Math.max(0, s - 8)), dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy) || 1, side = i % 2 ? 1 : -1; lamps.push([a[0] - dy / l * 16 * side, a[1] + dx / l * 16 * side]); } }
  // snow guns along the snowmaking runs
  const guns = []; bands.forEach((b, bi) => { const p = path(R.linesPts ? [] : (function () { const o = []; for (let i = 0; i < b.n; i++) o.push([R.lbuf[(b.start + i) * 4], R.lbuf[(b.start + i) * 4 + 1]]); return o; })());
    for (let s = 40; s < p.len; s += 105) { const a = p.at(s), c = p.at(s + 6), dx = c[0] - a[0], dy = c[1] - a[1], l = Math.hypot(dx, dy) || 1, side = (guns.length % 2 ? 1 : -1); guns.push({ x: a[0] - dy / l * 24 * side, z: a[1] + dx / l * 24 * side, s: s / p.len, band: bi, dx: dy / l * side, dz: -dx / l * side, ph: (guns.length * .618) % 1 }); } });
  // the map mask: groomed runs (R), roads (G), village (B)
  { const cv = document.createElement('canvas'); cv.width = cv.height = 2048; const c = cv.getContext('2d'); c.fillStyle = '#000'; c.fillRect(0, 0, 2048, 2048); c.globalCompositeOperation = 'lighter';
    const X = x => (x - ter.x0) / (ter.x1 - ter.x0) * 2048, Y = y => (y - ter.y0) / (ter.y1 - ter.y0) * 2048, mpp = (ter.x1 - ter.x0) / 2048;
    const stroke = (pts, w, col, blur) => { c.filter = `blur(${blur}px)`; c.strokeStyle = col; c.lineWidth = w / mpp; c.lineCap = c.lineJoin = 'round'; c.beginPath(); pts.forEach((p, i) => i ? c.lineTo(X(p[0]), Y(p[1])) : c.moveTo(X(p[0]), Y(p[1]))); c.stroke(); };
    RL.pistes.forEach(p => p.segs.forEach(s => stroke(s.g.map(P), 46, '#f00', 2.2)));
    const dec = a => { const o = []; for (let i = 0; i < a.length; i += 2) o.push([a[i], a[i + 1]]); return o; };
    T.env.roads.forEach(r => stroke(dec(r[1]), r[0] === 'primary' || r[0] === 'trunk' ? 13 : 8, '#0f0', .8));
    c.filter = 'blur(1.5px)'; c.fillStyle = '#00f'; T.env.village.forEach(v => { const pts = dec(v); c.beginPath(); pts.forEach((p, i) => i ? c.lineTo(X(p[0]), Y(p[1])) : c.moveTo(X(p[0]), Y(p[1]))); c.closePath(); c.fill(); });
    R.setMask(cv); }

  const G = (x, z, up) => [x, el(x, z) + up, z];
  // camera of each beat: u is 0..1 inside the beat
  const CAM = {
    cover: u => ({ cam: lerp3([-2900, 3080, 7900], [-2450, 3020, 7250], ease(u)), tgt: [-200, 2440, 3050], fov: 30 }),
    tatra: u => { const sc = 60 + 820 * ease(u), a = tatra.at(sc), b = tatra.at(sc + 60), dx = b[0] - a[0], dz = b[1] - a[1], l = Math.hypot(dx, dz) || 1;
      const back = 420 + 140 * u, up = 190 + 300 * ease(u), cx = a[0] - dx / l * back + dz / l * 90, cz = a[1] - dz / l * back - dx / l * 90;
      return { cam: [cx, el(a[0], a[1]) + up, cz], tgt: tatra.at3(sc + 620 + 900 * ease(u), 0), fov: 44, roll: .05 * Math.sin(u * 3.1) }; },
    lifts: u => ({ cam: lerp3([-1750, 3130, 3150], [-950, 3230, 3550], ease(u)), tgt: [40, 2735, 1830], fov: 30 }),
    night: u => ({ cam: lerp3([1300, 2580, 4450], [880, 2470, 4020], ease(u)), tgt: lerp3([-100, 2300, 3650], [0, 2270, 3720], u), fov: 38 }),
    snow: u => ({ cam: lerp3([-1550, 2760, 3500], [-1220, 2700, 3250], ease(u)), tgt: lerp3([200, 2470, 3150], [300, 2520, 2900], u), fov: 40 }),
    kobi: u => ({ cam: lerp3([-820, 3420, 900], [-420, 3270, -150], ease(u)), tgt: lerp3([-150, 2800, -1100], [-140, 2640, -1700], ease(u)), fov: 42 }),
    cams: u => ({ cam: lerp3([-1150, 3330, 3500], [-800, 3380, 3050], ease(u)), tgt: [680, 2800, 1850], fov: 34 }),
    end: u => ({ cam: lerp3([-2500, 3850, 8600], [-3300, 4350, 10400], ease(u)), tgt: [-100, 2480, 2600], fov: 32 }),
  };
  const ENVS = { cover: ['gold', 'sunset', 0, .3], tatra: ['gold', 'sunset', .45, 1], lifts: ['sunset', 'blue', .05, .6], night: ['blue', 'night', .35, 1], snow: ['night', 'dawn', .0, .75], kobi: ['dawn', 'sunrise', .35, 1], cams: ['sunrise', 'morning', .3, 1], end: ['morning', 'morning', 0, 0] };
  const SUBS = { tatra: 3, kobi: 3 };
  const spr = { data: new Float32Array(9 * 40000), n: 0 };
  const push = (x, y, z, r, col, a, kind) => { const d = spr.data, i = spr.n * 9; d[i] = x; d[i + 1] = y; d[i + 2] = z; d[i + 3] = r; d[i + 4] = col[0]; d[i + 5] = col[1]; d[i + 6] = col[2]; d[i + 7] = a; d[i + 8] = kind; spr.n++; };
  const rnd = i => { const x = Math.sin(i * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };

  this.beatAt = t => F.BEATS.find(b => t < b[2]) || F.BEATS[F.BEATS.length - 1];
  // the full state of one sub-frame at time t
  this.state = (t, jit) => {
    const [name, t0, t1] = this.beatAt(t), u = (t - t0) / (t1 - t0), ev = ENVS[name], E = F.mixEnv(ev[0], ev[1], lerp(ev[2], ev[3], u));
    const c = CAM[name](u), S = Object.assign(F.look(c.cam, c.tgt, c.fov, c.roll || 0), { env: E, time: t, jit, name, u });
    const g = .55 / Math.pow(E.exp, .75), ln = order.map(l => ({ drawn: 0, gain: g }));
    const full = l => { ln[order.indexOf(l)].drawn = l.len + 1; };
    const front = () => [L.tatra, L.tb1, L.tb2, L.carpet].forEach(full);
    if (name === 'cover') front();
    else if (name === 'tatra') ln[0].drawn = Math.max(.01, L.tatra.len * eio(seg(u, .04, .78)) + (u > .78 ? 1 : 0));
    else if (name === 'lifts') { full(L.tatra); [[L.tb1, .08, .5], [L.tb2, .22, .64], [L.carpet, .4, .74]].forEach(([l, a, b]) => { const k = seg(u, a, b); ln[order.indexOf(l)].drawn = k <= 0 ? 0 : l.len * eio(k) + (k >= 1 ? 1 : .01); }); }
    else if (name === 'night') { front(); ln.forEach(x => x.gain *= .5); }
    else if (name === 'snow') { front(); bands.forEach((b, i) => { const k = seg(u, .04 + .03 * i, .62 + .03 * i), o = ln[order.indexOf(b)]; o.drawn = k <= 0 ? 0 : b.len * eio(k) + (k >= 1 ? 1 : .01); o.gain = .09 / Math.pow(E.exp / 3.0, .6); }); }
    else if (name === 'kobi') { front(); ln[1].drawn = Math.max(.01, L.kobi.len * eio(seg(u, .06, .76)) + (u > .76 ? 1 : 0)); }
    else { front(); full(L.kobi); }
    S.lines = ln;
    // lamps
    S.lamps = []; spr.n = 0;
    if (name === 'night') lamps.forEach((p, i) => { const on = ease(seg(u, .12 + .5 * i / lamps.length, .2 + .5 * i / lamps.length)) * (1 + .5 * Math.exp(-Math.pow((u - (.2 + .5 * i / lamps.length)) / .03, 2))); if (on > 0) { S.lamps.push([p[0], p[1], .24 * on]);
      push(p[0], el(p[0], p[1]) + 13, p[1], 24, E.uLampCol, .045 * on, 2); } });
    // snow guns: plumes of fine snow thrown across the run, lit by a work light at each gun
    if (name === 'snow') { const light = [E.uAmb[0] * 1.6 + E.uMoonCol[0] * 4 + .012, E.uAmb[1] * 1.6 + E.uMoonCol[1] * 4 + .014, E.uAmb[2] * 1.6 + E.uMoonCol[2] * 4 + .017];
      guns.forEach((gn, gi) => { const k = seg(u, .04 + .03 * gn.band, .62 + .03 * gn.band), on = ease(seg(eio(k), gn.s - .03, gn.s + .05)); if (on <= 0) return;
        const y0 = el(gn.x, gn.z) + 7; push(gn.x, y0, gn.z, 9, [.9, .95, 1], .05 * on, 0);
        for (let j = 0; j < 46; j++) { const life = 3.4, a = ((t / life + rnd(gi * 91 + j) + gn.ph) % 1), tt = a * life, sp = .25 * (rnd(j * 7 + gi) - .5), sv = rnd(j * 13 + gi * 3);
          const vx = -gn.dx * 17 * (1 + sp) + 5 * (rnd(j + 5) - .5), vz = -gn.dz * 17 * (1 + sp) + 5 * (rnd(j + 9) - .5), vy = 12 + 5 * sv;
          const dr = Math.exp(-tt * .5), x = gn.x + vx * (1 - dr) / .5 + 6 * tt, z = gn.z + vz * (1 - dr) / .5, y = y0 + vy * (1 - dr) / .5 - 2.2 * tt * tt * .5 - 1.2 * tt;
          push(x, y, z, 2.2 + 5.5 * a, light, .34 * on * Math.sin(Math.PI * Math.pow(a, .6)) , 1); } }); }
    S.sprites = spr.n ? { data: spr.data.slice(0, spr.n * 9), n: spr.n } : null;
    S.post = { exp: E.exp, vig: .42, sat: E.sat, bloom: E.bloom, tint: E.tint, thr: E.thr };
    return S;
  };
  const JIT = [[0, 0], [.33, -.33], [-.33, .33], [.4, .4]];
  this.render = (t, quality = 1) => { const [name] = this.beatAt(t), n = quality < 1 ? 1 : (SUBS[name] || 2), subs = [];
    for (let i = 0; i < n; i++) subs.push(this.state(t + i / n * .5 / F.FPS, JIT[i]));       // a half-frame shutter
    R.render(subs, subs[0].post); };
  this.tile = id => ({ soliko: { cam: G(326, 2259, 9), tgt: [-900, 2150, 4700], fov: 58 }, kudebi: { cam: G(1025, 1443, 9), tgt: [-300, 2500, 2900], fov: 58 } })[id];
  this.renderView = (v, envName) => { const E = F.ENV[envName]; R.render(JIT.slice(0, 3).map(j => Object.assign(F.look(v.cam, v.tgt, v.fov), { env: E, time: 0, jit: j, lines: order.map(() => ({ drawn: 0, gain: 0 })), lamps: [], sprites: null })), { exp: E.exp, vig: .2, sat: E.sat, bloom: E.bloom, tint: E.tint, thr: E.thr }); };
};
})();
