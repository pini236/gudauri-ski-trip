/* Drawing kit for the court-card line sample (phase 1, design/games-yaniv/faces/line/README.md).
   Our own drawing; nothing traced. A figure is written in panel units: the court panel is 48 wide, its upper half
   65.5 tall (the joker uses the whole 131); the kit maps to card units (100 x 147) by adding the panel origin (26, 8).
   Output is absolute path data (M L C Z) with a role colour, the same shape as ../art.js, so phase 2 can feed CardArt.kt. */
'use strict';
const A = require('../art.js');
const f = n => (Math.round(n * 100) / 100).toString();
const OX = 26, OY = 8;
const pt = p => f(p[0] + OX) + ' ' + f(p[1] + OY);
const poly = (pts, close = true) => 'M' + pts.map(pt).join('L') + (close ? 'Z' : '');
/* a smooth line through the points (Catmull-Rom as cubics) */
function curve(pts, close = true, k = 1 / 6) {
  const n = pts.length, g = i => close ? pts[(i + n) % n] : pts[Math.max(0, Math.min(n - 1, i))];
  let d = 'M' + pt(pts[0]);
  for (let i = 0; i < (close ? n : n - 1); i++) {
    const p0 = g(i - 1), p1 = g(i), p2 = g(i + 1), p3 = g(i + 2);
    d += 'C' + pt([p1[0] + (p2[0] - p0[0]) * k, p1[1] + (p2[1] - p0[1]) * k]) + ' ' + pt([p2[0] - (p3[0] - p1[0]) * k, p2[1] - (p3[1] - p1[1]) * k]) + ' ' + pt(p2);
  }
  return d + (close ? 'Z' : '');
}
const ell = (cx, cy, rx, ry) => A.ell(cx + OX, cy + OY, rx, ry === undefined ? rx : ry);
const loz = (x, y, rx, ry) => poly([[x, y - ry], [x + rx, y], [x, y + ry], [x - rx, y]]);
const mir = pts => pts.map(([x, y]) => [48 - x, y]);
const pip = (s, x, y, h, flip) => A.pipD(s, x + OX, y + OY, h, flip);
const move = (d, dx, dy) => A.mapPath(d, (x, y) => [x + dx, y + dy]);
/* a star with n points */
function star(cx, cy, R, r, n = 8, rot = -90) {
  const p = []; for (let i = 0; i < n * 2; i++) { const a = (rot + i * 180 / n) * Math.PI / 180, q = i % 2 ? r : R; p.push([cx + Math.cos(a) * q, cy + Math.sin(a) * q]); }
  return p;
}
/* a small deterministic wobble on every vertex: the hand of the cutter */
function rough(pts, amp = .22, seed = 7) {
  let s = seed; const rnd = () => { s = (s * 16807) % 2147483647; return s / 2147483647 - .5; };
  return pts.map(([x, y]) => [x + rnd() * 2 * amp, y + rnd() * 2 * amp]);
}
/* flatten path data (card units) to rings of points */
function flatten(d) {
  const t = d.match(/[MLCZ]|-?\d*\.?\d+/g); const rings = []; let cur, i = 0, cmd;
  const num = () => +t[i++];
  while (i < t.length) {
    if (/[MLCZ]/.test(t[i])) { cmd = t[i++]; if (cmd === 'Z') continue; }
    if (cmd === 'M') { cur = [[num(), num()]]; rings.push(cur); cmd = 'L'; }
    else if (cmd === 'L') cur.push([num(), num()]);
    else if (cmd === 'C') { const p = cur[cur.length - 1], a = [num(), num()], b = [num(), num()], c = [num(), num()]; for (let s = 1; s <= 10; s++) { const u = s / 10, v = 1 - u; cur.push([v * v * v * p[0] + 3 * v * v * u * a[0] + 3 * v * u * u * b[0] + u * u * u * c[0], v * v * v * p[1] + 3 * v * v * u * a[1] + 3 * v * u * u * b[1] + u * u * u * c[1]]); } }
  }
  return rings;
}
/* parallel lines inside a closed shape, as path data: the engraver's hatch. No clip needed in the app. */
function hatch(d, ang, gap, phase = 0) {
  const c = Math.cos(ang * Math.PI / 180), s = Math.sin(ang * Math.PI / 180);
  const R = flatten(d).map(r => r.map(([x, y]) => [x * c + y * s, -x * s + y * c]));
  let lo = 1e9, hi = -1e9; R.forEach(r => r.forEach(p => { lo = Math.min(lo, p[1]); hi = Math.max(hi, p[1]); }));
  let out = '';
  for (let v = Math.ceil((lo - phase) / gap) * gap + phase + .01; v < hi; v += gap) {
    const xs = [];
    R.forEach(r => { for (let i = 0; i < r.length; i++) { const a = r[i], b = r[(i + 1) % r.length]; if ((a[1] > v) !== (b[1] > v)) xs.push(a[0] + (v - a[1]) * (b[0] - a[0]) / (b[1] - a[1])); } });
    xs.sort((a, b) => a - b);
    const p = u => f(u * c - v * s) + ' ' + f(u * s + v * c);
    for (let i = 0; i + 1 < xs.length; i += 2) if (xs[i + 1] - xs[i] > .3) out += 'M' + p(xs[i]) + 'L' + p(xs[i + 1]);
  }
  return out;
}
/* a layer list with short helpers: fill(d, role, opacity), line(d, role, width, opacity) */
function sheet() {
  const L = [];
  return {
    L,
    fill: (d, role, op) => L.push({ d, fill: role, op }),
    line: (d, role, sw, op) => L.push({ d, stroke: role, sw, op }),
    both: (d, role, stroke, sw) => L.push({ d, fill: role, stroke, sw }),
    clipped: (d, role, clip) => L.push({ d, fill: role, clip })
  };
}
/* the band that joins the two halves: a strip through the card's centre, the same after a half turn */
const sash = (t, k = .17) => poly([[-2, 65.5 + 26 * k - t], [50, 65.5 - 26 * k - t], [50, 65.5 - 26 * k + t], [-2, 65.5 + 26 * k + t]]);
module.exports = { f, OX, OY, poly, curve, ell, loz, mir, pip, move, star, rough, hatch, sheet, sash };
