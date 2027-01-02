// One finger: up and down is the time of day, sideways goes around the mountain. Two fingers come closer. A tap lights the runs.
'use strict';
const UI = { auto: 0, wait: 0, vt: 0, vh: 0, head: 7, tu: 492, pts: new Map(), calm: matchMedia('(prefers-reduced-motion: reduce)').matches, jump: null, lx: 0, ly: 0, map: 0, on: false, sway: 0, frames: [], lvl: 0, gid: 0, idle: 0, dv: null };
const COL = { green: '#2FBF5B', blue: '#2F7BFF', red: '#FF3B30', black: '#1B1F27' };
UI.curve = (x, X, Y) => { let i = 0; while (i < X.length - 2 && X[i + 1] < x) i++; const f = clamp((x - X[i]) / (X[i + 1] - X[i]), 0, 1); return Y[i] + (Y[i + 1] - Y[i]) * f; };
UI.rate = t => UI.curve(t, [0, 370, 440, 492, 505, 560, 600, 690, 900, 980, 1020, 1050, 1090, 1125, 1190, 1270, 1440], [70, 60, 28, 8, 4.2, 4.6, 12, 28, 28, 14, 6, 3, 3, 8, 16, 55, 70]); // minutes of the day per second
UI.MAGIC = [[524, 7], [545, 20], [780, 312], [1022, 7], [1053, 232], [1062, 7], [1092, 7], [1190, 9]]; // the minute and the side it is seen from
UI.fmt = m => { m = Math.floor(((m % 1440) + 1440) % 1440); return String(m / 60 | 0).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0'); };
UI.step = function (dt) {
  const t = ((UI.tu % 1440) + 1440) % 1440, down = UI.pts.size > 0;
  if (UI.intro !== undefined && UI.intro < 90) UI.auto = 0;
  if (UI.jump) { const j = UI.jump; j.k = Math.min(1, j.k + dt / j.d); const e = j.k * j.k * j.k * (j.k * (j.k * 6 - 15) + 10); UI.tu = j.a + (j.b - j.a) * e; UI.head = j.h + (j.g - j.h) * e; if (j.k >= 1) { UI.jump = null; UI.wait = 2.2; } }
  else if (!down) {
    UI.tu += UI.vt * dt; UI.vt *= Math.exp(-dt * 2.6); if (UI.wait > 0) UI.wait -= dt; const goal = UI.calm || UI.wait > 0 ? 0 : UI.sel >= 0 ? .16 : 1; UI.auto += (goal - UI.auto) * Math.min(1, dt * (goal > UI.auto ? .55 : 4)); UI.tu += UI.rate(t) * UI.auto * dt / Math.pow(APP.zoom, .8);
  } else UI.auto *= Math.exp(-dt * 8);
  if (!down) { UI.head += UI.vh * dt; UI.vh *= Math.exp(-dt * 2.2); }
  const lim = 1 - 1 / APP.zoom; UI.lx = clamp(UI.lx, -15.5 * lim, 15.5 * lim); UI.ly = clamp(UI.ly, -13 * lim, 6 * lim);
  if (!down && !UI.dv && APP.zoom > 5) { const X = APP.canvas.clientWidth / 2, Y = APP.canvas.clientHeight / 2, r = UI.reach(X, Y); if (APP.zoom > r * 1.03) UI.zoomAt(APP.zoom + (r - APP.zoom) * Math.min(1, dt * 2.5), X, Y); }
  UI.film(dt, t); UI.sway += dt * UI.auto * (UI.calm ? 0 : 1) / (APP.zoom * APP.zoom); APP.head = UI.head + Math.sin(UI.sway * .13) * 2.4; APP.lookX = UI.lx; APP.lookY = UI.ly; APP.tu = UI.tu; APP.t = ((UI.tu % 1440) + 1440) % 1440;
  APP.sel = UI.sel === undefined ? -1 : UI.sel; APP.map += ((UI.on ? 1 : 0) - APP.map) * Math.min(1, dt * 5); if (!UI.on && APP.map < .004) APP.map = 0;
  if (UI.cut) { const c = UI.cut, k0 = c.k; c.k = Math.min(1, c.k + dt / c.d); if (k0 < .40 && c.k >= .40) { UI.tu = c.tu; UI.head = c.head; } if (c.k > .40 && !UI.calm) { UI.head = c.head - 5 * sstep(.40, 1, c.k); } UI.wait = Math.max(UI.wait, .4); APP.mist = c.k < .40 ? Math.pow(sstep(0, .38, c.k), .8) : Math.pow(1 - sstep(.42, 1, c.k), 1.1); if (c.k >= 1) { UI.cut = null; APP.mist = 0; UI.wait = 1.6; } }
  if (UI.intro !== undefined) UI.opening(dt);
};
// the opening: inside a cloud, up through it into the first light, and Kazbek comes round the corner of the picture
UI.opening = function (dt) {
  const s = UI.intro += dt, end = UI.calm ? 1.4 : 13; if (down0() && s > 1.2 && !UI.calm) { UI.intro = Math.max(s, 90); }
  if (UI.intro >= 90) { APP.mist = Math.max(0, APP.mist - dt * 1.6); APP.lift *= Math.exp(-dt * 5); APP.veil0 = Math.min(APP.veil0, APP.mist); if (APP.mist <= 0 && Math.abs(APP.lift) < 2) UI.settle(); return; }
  if (UI.calm) { APP.mist = Math.pow(1 - sstep(.1, 1, s / end), 1.1); APP.veil0 = APP.mist; APP.lift = 0; if (s >= end) UI.settle(); return; }
  UI.tu = 503 + 27 * sstep(-3, end + 3, s); UI.head = 7 + 7.5 * Math.pow(1 - sstep(-1, end, s), 1.25); APP.lift = -1480 * Math.pow(1 - sstep(.4, 9.6, s), 1.35); APP.mist = Math.pow(1 - sstep(.5, 7.4, s), 1.10); APP.veil0 = 1 - sstep(.6, 4.2, s);
  if (s >= end) UI.settle();
};
const down0 = () => UI.pts.size > 0 || UI.jump || UI.cut;
UI.settle = function () { UI.intro = undefined; APP.mist = APP.lift = APP.veil0 = 0; UI.wait = .2; UI.auto = .25; setTimeout(() => { $('#src').classList.add('off'); $('#cc').hidden = false; }, 1500); };
UI.paint = function () {
  const t = APP.t, s = UI.fmt(t); if (s !== UI.lastS) { UI.lastS = s; $('#time').textContent = s; }
  const O = APP.O, day = O.el > -1.2, k = day ? clamp((t - 511) / (1077 - 511), 0, 1) : clamp((((t - 1077 + 1440) % 1440)) / (1440 - 566), 0, 1), a = Math.PI * (1 - k), n = O.el < -2.5; $('#sun').setAttribute('cx', (22 + 18 * Math.cos(a)).toFixed(2)); $('#sun').setAttribute('cy', (20 - 16 * Math.sin(a)).toFixed(2)); $('#sun').setAttribute('fill', day ? '#FFD27A' : '#B79CFF');
  { const v = UI.intro !== undefined && APP.mist > .16; if (v !== UI.bare) { UI.bare = v; document.body.classList.toggle('bare', v); } } // nothing but the picture until the mountain is out
  if (n !== UI.night) { UI.night = n; document.documentElement.classList.toggle('night', n); }
  if (UI.sel >= 0) $('#now').style.left = clamp((t - 480) / 620, 0, 1) * 100 + '%';
  UI.labels();
};
UI.project = function (x, y, z) { const c = APP.cam, V = c.vp, d = [x - c.eye[0], y - c.eye[1], z - c.eye[2]]; d[2] -= (d[0] * d[0] + d[1] * d[1]) * 6.828e-8; const w = V[3] * d[0] + V[7] * d[1] + V[11] * d[2]; if (w < 1) return null; return [((V[0] * d[0] + V[4] * d[1] + V[8] * d[2]) / w * .5 + .5) * APP.canvas.clientWidth, (.5 - (V[1] * d[0] + V[5] * d[1] + V[9] * d[2]) / w * .5) * APP.canvas.clientHeight, w]; };
UI.seen = function (x, y, z) { const e = APP.cam.eye; for (let i = 1; i < 40; i++) { const f = i / 40, h = DATA.ground(e[0] + (x - e[0]) * f, e[1] + (y - e[1]) * f); if (h > e[2] + (z - e[2]) * f + 14) return false; } return true; };
UI.runPts = function () { if (UI.rp) return UI.rp; UI.rp = LIFE.S.runs.map((r, i) => { const o = []; r.rows.forEach(k => { const R = LIFE.rows[k]; for (let q = 0; q < 256; q += 6) o.push([R[q * 4], R[q * 4 + 1], DATA.ground(R[q * 4], R[q * 4 + 1]) + 2]); }); return o; }); return UI.rp; };
UI.pick = function (X, Y) { let b = 34, k = -1; UI.runPts().forEach((p, i) => { for (const q of p) { const s = UI.project(q[0], q[1], q[2]); if (!s) continue; const d = Math.hypot(s[0] - X, s[1] - Y); if (d < b && LIFE.S.runs[i].n && UI.seen(q[0], q[1], q[2])) { b = d; k = i; } } }); return k; };
UI.labels = function () {
  const box = $('#names'); if (!UI.names) { UI.names = LIFE.S.runs.map((r, i) => { if (!r.n) return null; const e = document.createElement('span'), c = document.createElement('i'); c.style.background = COL[r.c]; if (r.c === 'black') c.className = 'k'; e.append(c, r.n); box.append(e); return { e, i, L: r.L, w: 0 }; }).filter(Boolean).sort((a, b) => b.L - a.L); }
  if (!UI.on) { if (UI.shown) { UI.names.forEach(n => n.e.classList.remove('on')); UI.shown = false; } return; } UI.shown = true;
  UI.tick = (UI.tick || 0) + 1; const re = UI.tick % 12 === 1, used = [], W = APP.canvas.clientWidth, H = APP.canvas.clientHeight, P = UI.runPts();
  for (const n of UI.names) {
    if (re || !n.p) { n.ok = false; const p = P[n.i], m = p.length; for (const f of UI.sel === n.i ? [.02, .12, .3, .5, .7] : [.42, .6, .28, .78, .14]) { const q = p[Math.floor(f * (m - 1))], s = UI.project(q[0], q[1], q[2]); if (s && s[0] > 34 && s[0] < W - 34 && s[1] > 80 && s[1] < H - (UI.sel >= 0 ? 240 : 110) && UI.seen(q[0], q[1], q[2])) { n.p = q; n.ok = true; break; } } }
    let on = false; if (n.ok && n.p) { const s = UI.project(n.p[0], n.p[1], n.p[2]); if (s) { if (!n.w) n.w = n.e.offsetWidth || 80; const x = clamp(s[0] - n.w / 2, 6, W - n.w - 6), y = s[1] - 34; on = (UI.sel < 0 || UI.sel === undefined || UI.sel === n.i) && !used.some(u => x < u[0] + u[2] + 5 && x + n.w + 5 > u[0] && Math.abs(y - u[1]) < 27); if (on) used.push([x, y, n.w]); n.e.style.transform = `translate(${x.toFixed(1)}px,${y.toFixed(1)}px)`; } } n.e.classList.toggle('on', on);
  }
};
UI.choose = function (i) {
  UI.sel = i; const c = $('#card'), was = !c.hidden; if (i < 0) { c.hidden = true; document.body.classList.remove('open'); return; } const r = LIFE.S.runs[i]; UI.on = true; $('#runs').setAttribute('aria-pressed', 'true');
  $('#rn').textContent = r.n; $('#dot').style.background = COL[r.c]; $('#rl').textContent = (r.L / 1000).toFixed(1) + ' ק״מ'; $('#rd').textContent = r.drop + ' מ׳'; $('#rs').textContent = r.sun ? UI.fmt(r.sun[0]) + '–' + UI.fmt(r.sun[1]) : '–'; const a = r.sun ? (r.sun[0] - 480) / 620 : 0, b = r.sun ? (r.sun[1] - 480) / 620 : 0; $('#lit').style.left = a * 100 + '%'; $('#lit').style.width = (b - a) * 100 + '%';
  c.hidden = false; document.body.classList.add('open'); if (!was) { c.style.animation = 'none'; void c.offsetWidth; c.style.animation = ''; }
};
UI.toggle = function (on) { UI.on = on; $('#runs').setAttribute('aria-pressed', String(on)); if (!on) UI.choose(-1); };
UI.next = function () { UI.dv = null; const t = ((UI.tu % 1440) + 1440) % 1440; let m = UI.MAGIC.find(v => v[0] > t + 6); if (!m) m = [UI.MAGIC[0][0] + 1440, UI.MAGIC[0][1]]; const d = m[0] - t, h = ((m[1] - UI.head) % 360 + 540) % 360 - 180; UI.vt = UI.vh = UI.auto = 0; UI.cut = UI.jump = null; if (Math.abs(h) > 48) UI.cut = { k: 0, d: UI.calm ? .9 : 3.1, tu: UI.tu + d, head: m[1] + (UI.calm ? 0 : 5) }; else UI.jump = { a: UI.tu, b: UI.tu + d, h: UI.head, g: UI.head + h, k: 0, d: UI.calm ? .01 : Math.max(clamp(1.6 + d / 260, 1.8, 4.6), Math.abs(h) / 11) }; if (APP.zoom > 1.02) UI.glide(1, APP.canvas.clientWidth / 2, APP.canvas.clientHeight / 2); };
UI.ray = function (X, Y) { const c = APP.cam, k = c.zoom / APP.zoom, a = (X / APP.canvas.clientWidth * 2 - 1) * c.tan[0] * k, b = (1 - Y / APP.canvas.clientHeight * 2) * c.tan[1] * k, d = [0, 1, 2].map(i => c.F[i] + a * c.Rt[i] + b * c.U[i]), l = Math.hypot(d[0], d[1], d[2]), e = c.eye, at = s => e[2] + d[2] / l * s + s * s * 6.8e-8 - DATA.ground(e[0] + d[0] / l * s, e[1] + d[1] / l * s); for (let s = 500; s < 80000; s *= 1.03) if (at(s) < 0) { let p = s / 1.03, q = s; for (let i = 0; i < 9; i++) { const m = (p + q) / 2; if (at(m) < 0) q = m; else p = m; } return [e[0] + d[0] / l * q, e[1] + d[1] / l * q, q]; } return null; };
// how close one may come: as long as the ground under the fingers stays sharp. In the resort that is all the way down to one skier
UI.reach = function (X, Y) { const p = UI.ray(X, Y); if (!p) return 5; const core = Math.max(Math.abs(p[0]), Math.abs(p[1])) < 6100, mid = Math.abs(p[0]) < 20000 && p[1] > -16400 && p[1] < 24400; return clamp(.0057 * p[2] / (core ? 3 : mid ? 10 : 80), 5, core ? 18 : 9); };
UI.zoomAt = function (z, X, Y) { const c = APP.cam, q = c.zoom / APP.zoom, W = APP.canvas.clientWidth, H = APP.canvas.clientHeight; z = clamp(z, 1, z > APP.zoom ? Math.max(UI.zmax || UI.reach(X, Y), APP.zoom) : 99); const f = z / APP.zoom, a = (X / W * 2 - 1) * c.tan[0] * q, b = (1 - Y / H * 2) * c.tan[1] * q, D = 180 / Math.PI; UI.lx += (Math.atan(a) - Math.atan(a / f)) * D; UI.ly += (Math.atan(b) - Math.atan(b / f)) * D; APP.zoom = z; };
UI.bind = function () {
  const c = APP.canvas, P = UI.pts; let mode = '', st = null, last = null, moved = 0, tapT = 0, lastTap = 0, was = null;
  const two = () => { const [a, b] = [...P.values()]; return { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2, d: Math.hypot(a.x - b.x, a.y - b.y) }; };
  c.addEventListener('pointerdown', e => { if (!$('#srcs').hidden) $('#cc').click(); try { c.setPointerCapture(e.pointerId); } catch (_) { } UI.leave(); P.set(e.pointerId, { x: e.clientX, y: e.clientY }); UI.jump = null; if (UI.cut && UI.cut.k > .42) { UI.cut = null; APP.mist = 0; } UI.vt = UI.vh = 0; if (P.size === 1) { mode = ''; moved = 0; st = { x: e.clientX, y: e.clientY, t: e.timeStamp }; last = { x: e.clientX, y: e.clientY, t: e.timeStamp }; } else if (P.size === 2) { mode = 'pinch'; last = two(); moved = 99; } });
  c.addEventListener('pointermove', e => {
    if (!P.has(e.pointerId)) return; P.set(e.pointerId, { x: e.clientX, y: e.clientY }); const now = e.timeStamp;
    if (mode === 'pinch') { if (P.size < 2) return; const q = two(); UI.zoomAt(APP.zoom * q.d / Math.max(last.d, 1), q.x, q.y); UI.pan(q.x - last.x, q.y - last.y); last = q; return; }
    const dx = e.clientX - last.x, dy = e.clientY - last.y, dt = Math.max(1, now - last.t) / 1000; moved = Math.max(moved, Math.hypot(e.clientX - st.x, e.clientY - st.y)); if (moved < 7) return;
    if (!mode) { mode = APP.zoom > 1.18 && !UI.home ? 'pan' : Math.abs(e.clientY - st.y) > Math.abs(e.clientX - st.x) ? 'time' : 'ring'; }
    if (mode === 'time') { if (!UI.held) { UI.held = true; $('#clock').classList.add('hold'); } const k = UI.rate(APP.t) * .052, d = -dy * k; UI.tu += d; UI.vt = UI.vt * .6 + (d / dt) * .4; }
    else if (mode === 'ring') { const d = -dx * .17; UI.head += d; UI.vh = UI.vh * .6 + (d / dt) * .4; }
    else UI.pan(dx, dy);
    last = { x: e.clientX, y: e.clientY, t: now };
  });
  const up = e => {
    if (!P.has(e.pointerId)) return; P.delete(e.pointerId); const now = e.timeStamp; if (P.size === 1) { const [q] = [...P.values()]; mode = 'pan'; if (APP.zoom <= 1.18) mode = 'done'; last = { x: q.x, y: q.y, t: now }; return; } if (P.size) return; if (UI.held) { UI.held = false; $('#clock').classList.remove('hold'); }
    if (now - last.t > 90) UI.vt = UI.vh = 0; UI.vt = clamp(UI.vt, -900, 900); UI.vh = clamp(UI.vh, -160, 160); if (UI.calm) UI.vt = UI.vh = 0; UI.wait = mode === 'time' ? 1.6 : .8;
    if (moved < 7 && now - st.t < 450 && e.type === 'pointerup') { if (now - lastTap < 300) { clearTimeout(tapT); if (was) { UI.choose(was[1]); UI.toggle(was[0]); was = null; } /* a slow second tap: what the first one did is undone */ lastTap = 0; const z = APP.zoom, r = z < 1.5 ? 3.6 : z < 8 ? Math.min(14, UI.reach(e.clientX, e.clientY)) : 1; UI.glide(r > z * 1.25 ? r : 1, e.clientX, e.clientY); } else { lastTap = now; was = null; const x = e.clientX, y = e.clientY; tapT = setTimeout(() => { was = [UI.on, UI.sel >= 0 ? UI.sel : -1]; UI.tap(x, y); }, 230); } } mode = '';
  };
  c.addEventListener('pointerup', up); c.addEventListener('pointercancel', up);
  c.addEventListener('wheel', e => { e.preventDefault(); UI.wait = 1.6; UI.jump = null; if (e.ctrlKey) UI.zoomAt(APP.zoom * Math.exp(-e.deltaY * .01), e.clientX, e.clientY); else if (Math.abs(e.deltaX) > Math.abs(e.deltaY)) UI.head += e.deltaX * .06; else UI.tu += e.deltaY * UI.rate(APP.t) * .02; }, { passive: false });
  c.addEventListener('keydown', e => { const k = e.key; if (k === 'ArrowLeft') UI.head -= 4; else if (k === 'ArrowRight') UI.head += 4; else if (k === 'ArrowUp') UI.tu += UI.rate(APP.t) * .8; else if (k === 'ArrowDown') UI.tu -= UI.rate(APP.t) * .8; else if (k === '+' || k === '=') UI.zoomAt(APP.zoom * 1.25, c.clientWidth / 2, c.clientHeight / 2); else if (k === '-') UI.zoomAt(APP.zoom / 1.25, c.clientWidth / 2, c.clientHeight / 2); else if (k === 'Enter') UI.toggle(!UI.on); else if (k === 'Escape') UI.choose(-1); else return; e.preventDefault(); UI.wait = 2; UI.jump = null; });
  ['gesturestart', 'gesturechange'].forEach(n => document.addEventListener(n, e => e.preventDefault()));
  // the clock can be pulled too, at any zoom
  const k = $('#clock'); let q = null; k.addEventListener('pointerdown', e => { try { k.setPointerCapture(e.pointerId); } catch (_) { } q = { x: e.clientX, y: e.clientY, m: 0 }; UI.jump = null; }); k.addEventListener('pointermove', e => { if (!q) return; const d = (e.clientX - q.x) - (e.clientY - q.y); q.m += Math.abs(d); if (q.m > 6) { UI.tu += d * UI.rate(APP.t) * .06; UI.wait = 1.8; UI.auto = 0; } q.x = e.clientX; q.y = e.clientY; }); k.addEventListener('pointerup', () => { if (q && q.m > 6) UI.drag = performance.now(); q = null; }); k.addEventListener('pointercancel', () => { q = null; });
  k.addEventListener('click', () => { if (APP.ready && performance.now() - (UI.drag || 0) > 250) UI.next(); }); $('#runs').addEventListener('click', () => UI.toggle(!UI.on)); $('#close').addEventListener('click', () => UI.choose(-1)); $('#cc').addEventListener('click', () => { const e = $('#srcs'); e.hidden = !e.hidden; document.body.classList.toggle('src', !e.hidden); });
};
UI.pan = function (dx, dy) { const c = APP.cam, D = 180 / Math.PI * c.zoom / APP.zoom; UI.lx -= dx / APP.canvas.clientWidth * 2 * c.tan[0] * D; UI.ly += dy / APP.canvas.clientHeight * 2 * c.tan[1] * D; };
// two taps: closer to that place, which comes to the middle; twice again: all the way down; and then back out
UI.glide = function (z, X, Y, sec) { const a = APP.zoom, id = ++UI.gid, W = APP.canvas.clientWidth, H = APP.canvas.clientHeight, d = (sec || (z > 5 ? 1.25 : .7)) * 1000, t0 = performance.now(); let p = 0, x = X, y = Y; const f = () => { if (id !== UI.gid) return; const k = UI.calm ? 1 : Math.min(1, (performance.now() - t0) / d), e = k * k * k * (k * (k * 6 - 15) + 10); UI.zoomAt(a * Math.pow(z / a, e), x, y); if (z > a) { const q = e - p, sx = (W / 2 - X) * q, sy = (H / 2 - Y) * q; UI.pan(sx, sy); x += sx; y += sy; } p = e; if (k < 1) requestAnimationFrame(f); else UI.home = false; }; f(); };
// left alone, the day comes closer twice: to the skiers at noon and to the lit windows in the evening. A finger ends it at once
UI.DIVE = [[684, 790, -623, -4231, 10.5], [1116, 1180, -296, -4600, 10.5]];
UI.aim = function (v, look) { const e = APP.cam.eye, dx = v[2] - e[0], dy = v[3] - e[1], l = Math.hypot(dx, dy), g = DATA.ground(v[2], v[3]) + 12, D = 180 / Math.PI; if (look) for (let s = 400; s < l - 120; s *= 1.02) if (e[2] + (g - e[2]) * s / l < DATA.ground(e[0] + dx * s / l, e[1] + dy * s / l) + 4) return null; const q = APP.ring(APP.head)[4], x = ((Math.atan2(dx, dy) * D - APP.head) % 360 + 540) % 360 - 180, y = Math.atan2(g - e[2] - l * l * 6.8e-8, l) * D - q; return Math.abs(x) < 13 && y > -11 && y < 5 ? [x, y] : null; };
UI.film = function (dt, t) {
  const D = UI.dv; if (!D) { if (UI.calm || UI.auto < .9 || UI.on || UI.sel >= 0 || APP.zoom > 1.01 || UI.cut || UI.jump || UI.intro !== undefined) { UI.idle = Math.min(UI.idle, 0); return; } UI.idle += dt; if (UI.idle < 3) return; const v = UI.DIVE.find(v => t > v[0] && t < v[1]); if (v && UI.aim(v, true)) UI.dv = { v, k: 0 }; return; }
  D.k += dt / 30; const q = UI.aim(D.v) || [UI.lx, UI.ly], e = sstep(0, .46, D.k) * (1 - sstep(.70, 1, D.k)), z = Math.pow(D.v[4], e * e * (3 - 2 * e) * .35 + e * .65) * (1 + .10 * sstep(.3, .8, D.k) * e), w = 1 - Math.pow(z, -1.7); APP.zoom = Math.max(1, z); UI.lx = q[0] * w; UI.ly = q[1] * w; if (D.k >= 1) { UI.dv = null; APP.zoom = 1; UI.lx = UI.ly = 0; UI.idle = -25; }
};
UI.leave = function () { UI.gid++; UI.home = false; if (UI.dv) { UI.dv = null; UI.home = true; UI.glide(1, APP.canvas.clientWidth / 2, APP.canvas.clientHeight / 2, .8); } };
UI.tap = function (x, y) { const k = UI.pick(x, y); if (k >= 0) UI.choose(k); else if (UI.sel >= 0) UI.choose(-1); else UI.toggle(!UI.on); };
// frame time decides the sharpness: a slow phone draws fewer pixels, and decides quickly when it is very slow
UI.LVL = [1, .86, .74, .62, .52, .44];
UI.pace = function (dt) {
  const F = UI.frames; F.push(dt); const slow = F.length === 14 && F.reduce((a, b) => a + b, 0) / 14 > .055; if (F.length < 40 && !slow) return; const m = F.slice().sort((a, b) => a - b)[F.length >> 1]; F.length = 0; if (UI.hold > 0) { UI.hold--; return; }
  if (m > .0245 && UI.lvl < UI.LVL.length - 1) { UI.lvl = Math.min(UI.LVL.length - 1, UI.lvl + (m > .060 ? 3 : m > .036 ? 2 : 1)); UI.hold = 1; UI.bad = (UI.bad || 0) + 1; } else if (m < .0135 && UI.lvl > 0 && (UI.bad || 0) < 3) { UI.lvl--; UI.hold = 2; } else return; APP.q = UI.LVL[UI.lvl]; APP.tpx = 14 - UI.lvl * 1.1; };
