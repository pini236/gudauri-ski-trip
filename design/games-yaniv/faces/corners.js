/* The corner index and the frame it sits beside (Pini, 8.12.2026: "the corner number or letter is pushed against the frame").
   Card units: 100 x 147. The rank is the app's Rubik as outlines (glyphs.js), so its ink box is known exactly:
   - the rank's ink starts MARGIN from the card's left edge and MARGIN below its top edge (equal on both sides);
   - the suit pip under it is centred on the rank's ink, GAP below it;
   - the court and joker panel starts at PANEL.x, and the pips of 9 and 10 sit in from it, so every corner glyph keeps at
     least MIN from the edges, the panel frame and the nearest pip (checked by check.js and CardIndexTest.kt).
   No inner rule on the face: the index has nothing to crowd against but the edge. */
'use strict';
const G = require('./glyphs.js');
const A = require('./art.js');
const MARGIN = 5.5, MIN = 5, GAP = 3;
const PANEL = { x: 26, y: 8, w: 48, h: 131 };
const OLD = { x: 23, w: 54 };
const PANEL_K = PANEL.w / OLD.w; // the court and joker art, drawn for the old 54-wide panel, scaled about the card's centre
const RANK = 21, TEN = 19.5, TEN_GAP = .8, PIP = 10, JOKER_LETTER = 7.2, JOKER_GAP = 1.5;
const f = A.f;
const place = (g, s, x, base) => A.mapPath(g.d, (px, py) => [x + px * s / 1000, base + py * s / 1000]);
const box = (g, s, x, base) => [x + g.box[0] * s / 1000, base + g.box[1] * s / 1000, x + g.box[2] * s / 1000, base + g.box[3] * s / 1000];
const union = bs => [Math.min(...bs.map(b => b[0])), Math.min(...bs.map(b => b[1])), Math.max(...bs.map(b => b[2])), Math.max(...bs.map(b => b[3]))];
/* a run of glyphs whose ink starts at x0 with its cap top at top; returns paths and ink boxes */
function run(keys, s, x0, top, gap) {
  const base = top + 700 * s / 1000; // the cap height of Rubik is 700 units
  let x = x0; const out = [];
  for (const k of keys) { const g = G[k]; const gx = x - g.box[0] * s / 1000; out.push({ d: place(g, s, gx, base), box: box(g, s, gx, base) }); x = out[out.length - 1].box[2] + gap; }
  return out;
}
/* the top-left corner of a card: [{d, role, box}] in card units */
function corner(code) {
  const r = code[0], s = code[1];
  if (r === 'X') {
    const zero = run(['0'], RANK, MARGIN, MARGIN, 0)[0];
    const cx = (zero.box[0] + zero.box[2]) / 2;
    const out = [{ d: zero.d, role: 'gold2', box: zero.box }];
    let y = zero.box[3] + GAP + .5;
    for (const ch of 'JOKER') {
      const g = G['j' + ch], w = (g.box[2] - g.box[0]) * JOKER_LETTER / 1000;
      const l = run(['j' + ch], JOKER_LETTER, cx - w / 2, y, 0)[0];
      out.push({ d: l.d, role: 'red', box: l.box }); y = l.box[3] + JOKER_GAP;
    }
    return out;
  }
  const ten = r === 'T';
  const glyphs = ten ? run(['1', '0'], TEN, MARGIN, MARGIN, TEN_GAP) : run([r], RANK, MARGIN, MARGIN, 0);
  const ink = union(glyphs.map(g => g.box));
  const cx = (ink[0] + ink[2]) / 2, pipTop = ink[3] + GAP;
  const pd = A.pipD(s, cx, pipTop + PIP / 2, PIP);
  const pb = pathBox(pd);
  const dy = pipTop - pb[1]; // the suit's own box is not centred on its 24-unit square: pin its ink top
  const pip = A.mapPath(pd, (x, y) => [x, y + dy]);
  return glyphs.map(g => ({ d: g.d, role: 'suit', box: g.box })).concat([{ d: pip, role: 'suit', box: pathBox(pip) }]);
}
/* control-point box (a safe outer bound for the ink of M L C Q paths) */
function pathBox(d) {
  const n = d.match(/-?\d*\.?\d+/g).map(Number); const xs = [], ys = [];
  for (let i = 0; i < n.length; i += 2) { xs.push(n[i]); ys.push(n[i + 1]); }
  return [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)];
}
/* the court and joker art moved into the narrower panel */
const toPanel = layers => layers.map(l => Object.assign({}, l, { d: A.mapPath(l.d, (x, y) => [50 + (x - 50) * PANEL_K, 73.5 + (y - 73.5) * PANEL_K]), sw: l.sw * PANEL_K }));
/* the smallest distance from any corner glyph to the card's edges, the panel frame or a pip (rect to rect) */
function margins(code) {
  const c = corner(code), out = { left: 1e9, top: 1e9, inner: 1e9 };
  const r = code[0];
  const others = [];
  if ('JQKX'.includes(r)) others.push([PANEL.x, PANEL.y, PANEL.x + PANEL.w, PANEL.y + PANEL.h]);
  else if (r !== 'A') { const n = r === 'T' ? 10 : +r, h = A.pipSize(n); for (const [x, y] of A.pipRows(n)) others.push(pathBox(A.pipD(code[1], x, y, h, y > 73.6))); }
  else others.push(pathBox(A.pipD(code[1], 50, 73.5, 34)));
  for (const g of c) {
    out.left = Math.min(out.left, g.box[0]); out.top = Math.min(out.top, g.box[1]);
    for (const o of others) { const dx = Math.max(o[0] - g.box[2], g.box[0] - o[2], 0), dy = Math.max(o[1] - g.box[3], g.box[1] - o[3], 0); out.inner = Math.min(out.inner, Math.hypot(dx, dy)); }
  }
  return out;
}
module.exports = { corner, margins, toPanel, pathBox, PANEL, PANEL_K, MARGIN, MIN, RANK, TEN, PIP };
