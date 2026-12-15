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

F.Scene = function (R, ter, T, RL, NR, WN, BD, NZ) {
  const P = F.proj(T), el0 = ter.elev;
  // the same ground detail as the shader's det(), so poles and towers stand on the drawn snow
  const nz = (x, y, ch) => { x = ((x % 1) + 1) % 1 * 512 - .5; y = ((y % 1) + 1) % 1 * 512 - .5; const x0 = Math.floor(x), y0 = Math.floor(y), fx = x - x0, fy = y - y0, g = (i, j) => NZ[((((j % 512) + 512) % 512) * 512 + (((i % 512) + 512) % 512)) * 4 + ch] / 255;
    return (g(x0, y0) * (1 - fx) + g(x0 + 1, y0) * fx) * (1 - fy) + (g(x0, y0 + 1) * (1 - fx) + g(x0 + 1, y0 + 1) * fx) * fy; };
  const rdg = v => { v = 1 - Math.min(Math.abs(v - .5) * 4.6, 1); return v * v; }, sst = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
  const slope = (x, z) => { const gx = (ter.x1 - ter.x0) / (ter.W - 1), c = Math.max(0, Math.min(ter.W - 1, Math.round((x - ter.x0) / gx))), r = Math.max(0, Math.min(ter.H - 1, Math.round((z - ter.y0) / gx))); return ter.data[(r * ter.W + c) * 4 + 2]; };
  const el = (x, z) => { const ax = x / 1900, az = z / 1900, bx = x / 430 + .23, bz = z / 430 + .23, st = sst(.5, 1, slope(x, z) + (nz(ax, az, 3) - .5) * .3);
    return el0(x, z) + st * ((rdg(nz(ax, az, 0)) - .35) * 20 * (.35 + .65 * rdg(nz(bx, bz, 1))) + (rdg(nz(bx, bz, 0)) - .35) * 7); };
  const path = pts => { const cum = [0]; for (let i = 1; i < pts.length; i++) cum.push(cum[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]));
    const at = s => { s = Math.max(0, Math.min(cum[cum.length - 1], s)); let i = 1; while (i < cum.length - 1 && cum[i] < s) i++; const u = (s - cum[i - 1]) / Math.max(1e-6, cum[i] - cum[i - 1]); return [lerp(pts[i - 1][0], pts[i][0], u), lerp(pts[i - 1][1], pts[i][1], u)]; };
    return { pts, len: cum[cum.length - 1], at, at3: (s, up = 0) => { const p = at(s); return [p[0], el(p[0], p[1]) + up, p[1]]; }, dir: s => { const a = at(s - 4), b = at(s + 4), l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [(b[0] - a[0]) / l, (b[1] - a[1]) / l]; } }; };
  const route = id => { const r = NR.routes.find(r => r.id === id); return (r.g || RL.lifts.find(l => l.id === r.onLift).g).map(P); };
  const piste = key => RL.pistes.find(p => p.key === key).segs.map(s => s.g.map(P));
  const uphill = pts => el0(pts[0][0], pts[0][1]) > el0(pts[pts.length - 1][0], pts[pts.length - 1][1]) ? pts.slice().reverse() : pts;
  const BLUE = [.07, .33, 1], GOLD = [1, .74, .30], ICE = [.75, .9, 1.1];
  // the new lines, in the approximate look (hollow line, hollow cable)
  const tatra = path(route('tatra-3')), kobi = path(route('kobi-3')), lit = path(NR.litLines.find(l => l.id === 'new-goodaura-3').g.map(P));
  const L = { tatra: R.addLine(tatra.pts, 1, 11, BLUE), kobi: R.addLine(kobi.pts, 1, 11, BLUE),
    tb1: R.addLine(uphill(route('tbar-tatra')), 2, 6, GOLD), tb2: R.addLine(uphill(route('tbar-snowpark')), 2, 6, GOLD), carpet: R.addLine(uphill(route('carpet-covered')), 2, 5, GOLD) };
  const snowRefs = WN.items.find(i => i.id === 'snow').refs, bands = [], bandPaths = [];
  snowRefs.forEach(k => piste(k).forEach(s => { const u = uphill(s); bands.push(R.addLine(u, 3, 20, ICE)); bandPaths.push(Object.assign(path(u), { key: k })); }));
  const order = [L.tatra, L.kobi, L.tb1, L.tb2, L.carpet, ...bands];
  // lamps of the lit line, from the bottom up, on one side of the run
  const lamps = []; { const n = Math.round(lit.len / 46); for (let i = 0; i <= n; i++) { const s = lit.len * (1 - i / n), a = lit.at(s), d = lit.dir(s), side = i % 2 ? 1 : -1, x = a[0] - d[1] * 17 * side, z = a[1] + d[0] * 17 * side; lamps.push([x, z, el(x, z)]); } }
  // snow guns along one side of the snowmaking runs
  const guns = []; bandPaths.forEach((p, bi) => { for (let s = 30; s < p.len; s += 58) { const a = p.at(s), d = p.dir(s), x = a[0] - d[1] * 22, z = a[1] + d[0] * 22; guns.push({ x, z, y: el(x, z), s: s / p.len, band: bi, dx: d[1], dz: -d[0], ux: d[0], uz: d[1], ph: (guns.length * .618) % 1 }); } });
  const dec = a => { const o = []; for (let i = 0; i < a.length; i += 2) o.push([a[i], a[i + 1]]); return o; };
  // the map mask: groomed runs (R), roads (G), village (B)
  { const cv = document.createElement('canvas'); cv.width = cv.height = 2048; const c = cv.getContext('2d'); c.fillStyle = '#000'; c.fillRect(0, 0, 2048, 2048); c.globalCompositeOperation = 'lighter';
    const X = x => (x - ter.x0) / (ter.x1 - ter.x0) * 2048, Y = y => (y - ter.y0) / (ter.y1 - ter.y0) * 2048, mpp = (ter.x1 - ter.x0) / 2048;
    const stroke = (pts, w, col, blur) => { c.filter = `blur(${blur}px)`; c.strokeStyle = col; c.lineWidth = w / mpp; c.lineCap = c.lineJoin = 'round'; c.beginPath(); pts.forEach((p, i) => i ? c.lineTo(X(p[0]), Y(p[1])) : c.moveTo(X(p[0]), Y(p[1]))); c.stroke(); };
    RL.pistes.forEach(p => p.segs.forEach(s => stroke(s.g.map(P), 46, '#f00', 2.2)));
    T.env.roads.forEach(r => stroke(dec(r[1]), r[0] === 'primary' || r[0] === 'trunk' ? 13 : 8, '#0f0', .8));
    c.filter = 'blur(1.5px)'; c.fillStyle = '#00f'; T.env.village.forEach(v => { const pts = dec(v); c.beginPath(); pts.forEach((p, i) => i ? c.lineTo(X(p[0]), Y(p[1])) : c.moveTo(X(p[0]), Y(p[1]))); c.closePath(); c.fill(); });
    R.setMask(cv); }
  // buildings as height (red: metres / 40, green: an id for the wall tone): New Gudauri's real footprints and heights
  // (site/data/buildings.json), small houses inside the other village outlines of the map
  { const X0 = -2450, Z0 = 2250, SZ = 4096, cv = document.createElement('canvas'); cv.width = cv.height = 2048; const c = cv.getContext('2d'), k = 2048 / SZ; c.fillStyle = '#000'; c.fillRect(0, 0, 2048, 2048);
    const poly = pts => { c.beginPath(); pts.forEach((p, i) => i ? c.lineTo((p[0] - X0) * k, (p[1] - Z0) * k) : c.moveTo((p[0] - X0) * k, (p[1] - Z0) * k)); c.closePath(); };
    let id = 1; const rr = i => { const x = Math.sin(i * 12.9898) * 43758.5453; return x - Math.floor(x); };
    T.env.village.forEach((v, vi) => { const pts = dec(v), xs = pts.map(p => p[0]), zs = pts.map(p => p[1]); if (Math.max(...xs) < X0 || Math.min(...xs) > X0 + SZ || Math.max(...zs) < Z0 || Math.min(...zs) > Z0 + SZ) return;
      c.save(); poly(pts); c.clip();
      for (let x = Math.min(...xs); x < Math.max(...xs); x += 30) for (let z = Math.min(...zs); z < Math.max(...zs); z += 30) { const q = vi * 977 + x * 3.1 + z * 7.7; if (rr(q) < .35 || BD.b.some(b => Math.hypot(b.p[0][0] - x, b.p[0][1] - z) < 70)) continue;
        const w = 9 + 7 * rr(q + 1), d = 8 + 4 * rr(q + 2), a = rr(vi) * 3 + (rr(q + 3) - .5) * .5, cx = x + 10 * rr(q + 4), cz = z + 10 * rr(q + 5), ca = Math.cos(a), sa = Math.sin(a);
        c.fillStyle = `rgb(${Math.round((6 + 5 * rr(q + 6)) / 40 * 255)},${(id++ * 37) % 256},0)`; poly([[-w / 2, -d / 2], [w / 2, -d / 2], [w / 2, d / 2], [-w / 2, d / 2]].map(([u, v]) => [cx + u * ca - v * sa, cz + u * sa + v * ca])); c.fill(); }
      c.restore(); });
    BD.b.forEach(b => { c.fillStyle = `rgb(${Math.round(Math.min(39, (b.h || 9) + (b.rh || 0) * .4) / 40 * 255)},${(id++ * 37) % 256},0)`; poly(b.p); c.fill(); });
    R.setBuildings(cv, X0, Z0, SZ); }
  // thin geometry: 13 floats a vertex (two ends, end/side/half width, colour)
  const mkSegs = n => ({ data: new Float32Array(n * 78), n: 0 });
  const addSeg = (S, a, b, hw, col, al = 1) => { for (const [e, sd] of [[0, -1], [0, 1], [1, 1], [0, -1], [1, 1], [1, -1]]) { S.data.set([a[0], a[1], a[2], b[0], b[1], b[2], e, sd, hw, col[0], col[1], col[2], al], S.n * 13); S.n++; } };
  // the existing lifts (real lines of runs-and-lifts.json; towers and carriers are placed by rule, not surveyed).
  // Khada and the old Snow Park chair are left out: the new T-bars stand in their place.
  const STEEL = [.36, .38, .42], CABLE = [.13, .14, .16], CAB = [.20, .22, .26], lifts = [], base = mkSegs(6000);
  RL.lifts.forEach(l => { if (/Khada|Snow Park/.test(l.name || '') || l.kind === 'magic_carpet') return; const p = path(l.g.map(P)), gond = l.kind === 'gondola', drag = l.kind === 'drag_lift', H = gond ? 17 : drag ? 7 : 11, n = Math.max(2, Math.round(p.len / (gond ? 130 : 85))), tops = [];
    for (let i = 0; i <= n; i++) { const s = p.len * i / n, g = p.at3(s, 0), top = [g[0], g[1] + H, g[2]]; tops.push({ s, top }); addSeg(base, g, top, gond ? .55 : .32, STEEL); const d = p.dir(s); addSeg(base, [top[0] - d[1] * 2.6, top[1], top[2] + d[0] * 2.6], [top[0] + d[1] * 2.6, top[1], top[2] - d[0] * 2.6], .3, STEEL); }
    for (let i = 0; i < n; i++) for (const sd of [-1, 1]) { const d = p.dir(tops[i].s + 5), o = [-d[1] * 2.4 * sd, 0, d[0] * 2.4 * sd]; addSeg(base, tops[i].top.map((v, k) => v + o[k]), tops[i + 1].top.map((v, k) => v + o[k]), .07, CABLE); }
    const cab = s => { let i = 1; while (i < tops.length - 1 && tops[i].s < s) i++; const u = (s - tops[i - 1].s) / (tops[i].s - tops[i - 1].s); return lerp3(tops[i - 1].top, tops[i].top, u); };
    lifts.push({ p, gond, drag, cab, gap: gond ? 150 : 62, v: gond ? 5 : 2.4 }); });
  const night1 = mkSegs(lamps.length + 1); lamps.forEach(p => addSeg(night1, [p[0], p[2], p[1]], [p[0], p[2] + 11, p[1]], .14, STEEL));
  const gun1 = mkSegs(guns.length * 2 + 1); guns.forEach(g => { addSeg(gun1, [g.x, g.y, g.z], [g.x, g.y + 8.5, g.z], .16, STEEL); addSeg(gun1, [g.x, g.y + 8.5, g.z], [g.x - g.dx * 1.6, g.y + 9.3, g.z - g.dz * 1.6], .32, [.55, .5, .2]); });

  const G = (x, z, up) => [x, el(x, z) + up, z];
  const chase = (p, sc, back, up, ahead, side, dropT = 0) => { const a = p.at(sc), d = p.dir(sc); return { cam: [a[0] - d[0] * back - d[1] * side, el(a[0], a[1]) + up, a[1] - d[1] * back + d[0] * side], tgt: p.at3(sc + ahead, dropT) }; };
  const snowP = bandPaths.filter(p => p.key === 'Kikilo 1').sort((a, b) => b.len - a.len)[0];
  // camera of each beat: u is 0..1 inside the beat
  const CAM = {
    cover: u => ({ cam: lerp3([310, 3035, 1190], [235, 2990, 1390], ease(u)), tgt: [-1500, 2230, 3900], fov: 58 }),
    tatra: u => Object.assign(chase(tatra, 60 + 700 * ease(u), 520, 250 + 130 * ease(u), 560 + 240 * ease(u), -40, 0), { fov: 46, roll: .03 * Math.sin(u * 3.1) }),
    lifts: u => ({ cam: lerp3([-1650, 3060, 3000], [-1050, 3130, 3300], ease(u)), tgt: [-40, 2760, 1780], fov: 34 }),
    night: u => Object.assign(chase(lit, 40 + 150 * ease(u), 470, 215 - 30 * ease(u), 640, 30, 40), { fov: 42 }),
    snow: u => { const s = snowP.len - 140 + 190 * ease(u), c = chase(snowP, s, 0, 26 + 150 * ease(u), -430 - 150 * ease(u), -34); c.tgt[1] += 30 - 60 * ease(u); return Object.assign(c, { fov: 48 }); },
    kobi: u => Object.assign(chase(kobi, 60 + 700 * ease(u), 520, 250 + 130 * ease(u), 560 + 240 * ease(u), 40, 0), { fov: 46, roll: -.03 * Math.sin(u * 3.1) }),
    cams: u => ({ cam: lerp3([2050, 3330, 2350], [1850, 3380, 2050], ease(u)), tgt: [560, 2960, 700], fov: 40 }),
    end: u => ({ cam: lerp3([-260, 3560, -900], [-300, 3760, -1500], ease(u)), tgt: [-420, 2250, 4300], fov: 48 }),
  };
  const ENVS = { cover: ['gold', 'gold', 0, 0], tatra: ['gold2', 'sunset', .3, 1], lifts: ['sunset2', 'blue', .0, .55], night: ['blue', 'night', .35, 1], snow: ['night', 'dawn', .0, .8], kobi: ['dawn2', 'sunrise', .3, 1], cams: ['sunrise', 'morning', .1, .45], end: ['sunrise', 'morning', .45, .6] };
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
    else if (name === 'tatra') ln[0].drawn = Math.max(.01, L.tatra.len * eio(seg(u, .05, .8)) + (u > .8 ? 1 : 0));
    else if (name === 'lifts') { full(L.tatra); [[L.tb1, .08, .5], [L.tb2, .22, .64], [L.carpet, .4, .74]].forEach(([l, a, b]) => { const k = seg(u, a, b); ln[order.indexOf(l)].drawn = k <= 0 ? 0 : l.len * eio(k) + (k >= 1 ? 1 : .01); }); }
    else if (name === 'night') { front(); ln.forEach(x => x.gain *= .5); }
    else if (name === 'snow') { front(); bands.forEach((b, i) => { const k = seg(u, .04 + .03 * i, .62 + .03 * i), o = ln[order.indexOf(b)]; o.drawn = k <= 0 ? 0 : b.len * eio(k) + (k >= 1 ? 1 : .01); o.gain = .07 / Math.pow(E.exp / 3.0, .6); }); }
    else if (name === 'kobi') { front(); ln[1].drawn = Math.max(.01, L.kobi.len * eio(seg(u, .06, .8)) + (u > .8 ? 1 : 0)); }
    else { front(); full(L.kobi); }
    S.lines = ln;
    // thin geometry: towers and cables, carriers that move, poles of the beat
    const sg = mkSegs(base.n / 6 + 6000); sg.data.set(base.data.subarray(0, base.n * 13)); sg.n = base.n; spr.n = 0;
    lifts.forEach((l, li) => { if (l.drag) return; const n = Math.floor(l.p.len / l.gap); for (let i = 0; i < n; i++) for (const sd of [-1, 1]) { let s = (i * l.gap + sd * t * l.v + li * 17) % l.p.len; if (s < 0) s += l.p.len; if (s < 12 || s > l.p.len - 12) continue;
      const q = l.cab(s), d = l.p.dir(s), x = q[0] - d[1] * 2.4 * sd, z = q[2] + d[0] * 2.4 * sd; addSeg(sg, [x, q[1], z], [x, q[1] - 2.6, z], .06, CABLE);
      if (l.gond) { addSeg(sg, [x, q[1] - 2.4, z], [x, q[1] - 4.7, z], 1.15, CAB); if (E.night > .3) push(x, q[1] - 3.5, z, 1.6, [1, .8, .5], .5 * E.night, 0); } else addSeg(sg, [x, q[1] - 2.5, z], [x, q[1] - 3.4, z], 1.2, CAB); } });
    S.lamps = [];
    if (name === 'night') { sg.data.set(night1.data.subarray(0, night1.n * 13), sg.n * 13); sg.n += night1.n;
      lamps.forEach((p, i) => { const k0 = .1 + .55 * i / lamps.length, on = ease(seg(u, k0, k0 + .05)) * (1 + .6 * Math.exp(-Math.pow((u - k0 - .05) / .03, 2))); if (on > 0) { S.lamps.push([p[0], p[1], .05 * on, p[2] + 11]); push(p[0], p[2] + 11, p[1], 5, [1, .66, .32], .05 * on, 2); } }); }
    // snow guns: a lance on a pole throws a long cone of fine snow across the run; it drifts and settles
    if (name === 'snow') { sg.data.set(gun1.data.subarray(0, gun1.n * 13), sg.n * 13); sg.n += gun1.n;
      const lightC = [E.uAmb[0] * 2.2 + E.uMoonCol[0] * 5 + E.uGlowCol[0] * .05 + .008, E.uAmb[1] * 2.2 + E.uMoonCol[1] * 5 + E.uGlowCol[1] * .05 + .009, E.uAmb[2] * 2.2 + E.uMoonCol[2] * 5 + E.uGlowCol[2] * .05 + .011];
      guns.forEach((gn, gi) => { if (Math.hypot(gn.x - c.cam[0], gn.z - c.cam[2]) > 1500) return; const k = seg(u, .04 + .03 * gn.band, .62 + .03 * gn.band), on = ease(seg(eio(k), gn.s - .03, gn.s + .05)); if (on <= 0) return;
        const y0 = gn.y + 9.3, x0 = gn.x - gn.dx * 1.6, z0 = gn.z - gn.dz * 1.6, N = 150;
        for (let j = 0; j < N; j++) { const life = 4.2, a = ((t / life + rnd(gi * 91 + j) + gn.ph) % 1), tt = a * life, sv = rnd(j * 13 + gi * 3), sp = rnd(j * 7 + gi) - .5;
          const v0 = 21 * (1 + .25 * sp), vx = -gn.dx * v0 + gn.ux * 9 * (rnd(j + 5) - .5), vz = -gn.dz * v0 + gn.uz * 9 * (rnd(j + 5) - .5), vy = 9 + 6 * sv, dr = 1 - Math.exp(-tt * .9);
          const x = x0 + vx * dr / .9 + 2.2 * tt * gn.ux, z = z0 + vz * dr / .9 + 2.2 * tt * gn.uz, y = Math.max(gn.y + .4, y0 + vy * dr / .9 - 1.9 * tt * tt * .5 - .6 * tt);
          push(x, y, z, .5 + 4.2 * Math.pow(a, .8), lightC, .085 * on * Math.pow(1 - a, 1.2) * Math.min(1, a * 30), 1); } }); }
    S.segs = sg; S.ovLight = [0, 1, 2].map(i => E.uSunCol[i] * .3 + E.uAmb[i] * .9 + E.uMoonCol[i] * .8);
    S.sprites = spr.n ? { data: spr.data.slice(0, spr.n * 9), n: spr.n } : null;
    S.post = { exp: E.exp, vig: .42, sat: E.sat, bloom: E.bloom, tint: E.tint, thr: E.thr };
    return S;
  };
  const JIT = [[0, 0], [.33, -.33], [-.33, .33], [.4, .4]];
  this.render = (t, quality = 1) => { const [name] = this.beatAt(t), n = quality < 1 ? 1 : (SUBS[name] || 2), subs = [];
    for (let i = 0; i < n; i++) subs.push(this.state(t + i / n * .5 / F.FPS, JIT[i]));       // a half-frame shutter
    R.render(subs, subs[0].post); };
  this.tile = id => ({ soliko: { cam: G(366, 2275, 14), tgt: [-900, 2150, 4700], fov: 58 }, kudebi: { cam: G(1062, 1475, 14), tgt: [-300, 2500, 2900], fov: 58 } })[id];
  this.renderView = (v, envName, linesOn) => { const E = F.ENV[envName]; R.render(JIT.slice(0, 3).map(j => Object.assign(F.look(v.cam, v.tgt, v.fov), { env: E, time: 0, jit: j, lines: order.map((l, i) => ({ drawn: linesOn && i !== 1 && i < 5 ? l.len + 1 : 0, gain: .55 / Math.pow(E.exp, .75) })), lamps: [], sprites: null, segs: base, ovLight: [0, 1, 2].map(i => E.uSunCol[i] * .3 + E.uAmb[i] * .9) })), { exp: E.exp, vig: .2, sat: E.sat, bloom: E.bloom, tint: E.tint, thr: E.thr }); };
};
})();
