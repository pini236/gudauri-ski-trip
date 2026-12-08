/* Yaniv card faces, "printed cloth" deck (design/games-yaniv/faces/README.md). Our own drawing, nothing traced from any deck.
   Coordinates: a card is 100 x 147. Every shape is absolute path data (M L C Q Z only) with a role colour, so the same data
   draws the stills page (SVG) and the app (Compose PathParser, generated into CardArt.kt by build-kotlin.js).
   Roles: suit (the suit's ink), tint (the suit's ink on paper, light), ink, paper, gold, skin, gold2 (darker gold), red (the joker). */
'use strict';
const f = n => (Math.round(n * 100) / 100).toString();
/* map every coordinate pair of an absolute path */
function mapPath(d, fn) {
  const t = d.match(/[MLCQZ]|-?\d*\.?\d+(?:e-?\d+)?/g); let out = '', nums = [];
  const flush = () => { for (let i = 0; i < nums.length; i += 2) { const [x, y] = fn(nums[i], nums[i + 1]); out += f(x) + ' ' + f(y) + ' '; } nums = []; };
  for (const k of t) { if (/[MLCQZ]/.test(k)) { flush(); out += k; } else nums.push(+k); }
  flush(); return out.trim();
}
const mirX = (d, cx = 50) => mapPath(d, (x, y) => [2 * cx - x, y]);
const move = (d, dx, dy) => mapPath(d, (x, y) => [x + dx, y + dy]);
const scaleAt = (d, cx, cy, k) => mapPath(d, (x, y) => [cx + (x - cx) * k, cy + (y - cy) * k]);
/* a circle / ellipse as four cubic arcs */
function ell(cx, cy, rx, ry) {
  ry = ry === undefined ? rx : ry; const k = 0.5523;
  return `M${f(cx + rx)} ${f(cy)}C${f(cx + rx)} ${f(cy + ry * k)} ${f(cx + rx * k)} ${f(cy + ry)} ${f(cx)} ${f(cy + ry)}C${f(cx - rx * k)} ${f(cy + ry)} ${f(cx - rx)} ${f(cy + ry * k)} ${f(cx - rx)} ${f(cy)}C${f(cx - rx)} ${f(cy - ry * k)} ${f(cx - rx * k)} ${f(cy - ry)} ${f(cx)} ${f(cy - ry)}C${f(cx + rx * k)} ${f(cy - ry)} ${f(cx + rx)} ${f(cy - ry * k)} ${f(cx + rx)} ${f(cy)}Z`;
}
const rect = (x, y, w, h) => `M${f(x)} ${f(y)}L${f(x + w)} ${f(y)}L${f(x + w)} ${f(y + h)}L${f(x)} ${f(y + h)}Z`;
const loz = (x, y, rx, ry) => `M${f(x)} ${f(y - ry)}L${f(x + rx)} ${f(y)}L${f(x)} ${f(y + ry)}L${f(x - rx)} ${f(y)}Z`;
/* the suits in a 24-unit box centred on 12,12 */
const SUIT = {
  S: 'M12 1.6C9.2 6.2 3.2 9.4 3.2 14.2C3.2 17.2 5.5 19 8 19C9.4 19 10.6 18.4 11.2 17.6L9.8 22.4L14.2 22.4L12.8 17.6C13.4 18.4 14.6 19 16 19C18.5 19 20.8 17.2 20.8 14.2C20.8 9.4 14.8 6.2 12 1.6Z',
  H: 'M12 21.8C6.8 17.2 2.4 13.6 2.4 8.4C2.4 5.4 4.6 3.2 7.4 3.2C9.4 3.2 11.2 4.4 12 6.2C12.8 4.4 14.6 3.2 16.6 3.2C19.4 3.2 21.6 5.4 21.6 8.4C21.6 13.6 17.2 17.2 12 21.8Z',
  D: 'M12 1.4L19.6 12L12 22.6L4.4 12Z',
  C: 'M12 2.2C9.6 2.2 7.8 4.1 7.8 6.4C7.8 7.5 8.2 8.4 8.8 9.2C8.3 9 7.8 8.9 7.3 8.9C4.9 8.9 3 10.8 3 13.2C3 15.6 4.9 17.5 7.3 17.5C8.9 17.5 10.2 16.7 11 15.5L9.8 22.2L14.2 22.2L13 15.5C13.8 16.7 15.1 17.5 16.7 17.5C19.1 17.5 21 15.6 21 13.2C21 10.8 19.1 8.9 16.7 8.9C16.2 8.9 15.7 9 15.2 9.2C15.8 8.4 16.2 7.5 16.2 6.4C16.2 4.1 14.4 2.2 12 2.2Z'
};
/* a suit pip of height h centred at x,y (flip: upside down) */
const pipD = (s, x, y, h, flip) => mapPath(SUIT[s], (px, py) => { const k = h / 22; let X = (px - 12) * k, Y = (py - 12) * k; if (flip) { X = -X; Y = -Y; } return [x + X, y + Y]; });

/* ---------- pip layouts: the field is x 33..67, y 29..118, clear of the corner indices (x < 24 at the top, x > 76 at the bottom) ---------- */
const CX = [35.5, 50, 64.5];
function pipRows(n) {
  const T = 30, B = 117, M = 73.5, q = (B - T) / 3;
  // 9 and 10 sit in from the corner index (corners.js): their outer columns at 38 and 62
  const L = n >= 9 ? 38 : CX[0], C = CX[1], R = n >= 9 ? 62 : CX[2];
  switch (n) {
    case 2: return [[C, T], [C, B]];
    case 3: return [[C, T], [C, M], [C, B]];
    case 4: return [[L, T], [R, T], [L, B], [R, B]];
    case 5: return [[L, T], [R, T], [C, M], [L, B], [R, B]];
    case 6: return [[L, T], [R, T], [L, M], [R, M], [L, B], [R, B]];
    case 7: return [[L, T], [R, T], [C, (T + M) / 2], [L, M], [R, M], [L, B], [R, B]];
    case 8: return [[L, T], [R, T], [C, (T + M) / 2], [L, M], [R, M], [C, (M + B) / 2], [L, B], [R, B]];
    case 9: return [[L, T], [R, T], [L, T + q], [R, T + q], [C, M], [L, B - q], [R, B - q], [L, B], [R, B]];
    case 10: return [[L, T], [R, T], [C, T + q / 2], [L, T + q], [R, T + q], [L, B - q], [R, B - q], [C, B - q / 2], [L, B], [R, B]];
  }
  return [];
}
const pipSize = n => n >= 9 ? 14 : n >= 7 ? 16.5 : 18;

/* ---------- court figures: the UPPER half only, inside the frame x 23..77, y 8..73.5; drawn again turned over ---------- */
const FRAME = { x: 23, y: 8, w: 54, h: 131 };
const L = []; // collector
function P(d, fill, stroke, sw) { L.push({ d, fill: fill || null, stroke: stroke || null, sw: sw || 0 }); }
const INK = 'ink';
/* scale every layer drawn since [mark] about cx,cy by k, then move by dx,dy (strokes scale too) */
function grow(mark, cx, cy, k, dx = 0, dy = 0) { for (let i = mark; i < L.length; i++) { L[i].d = mapPath(L[i].d, (x, y) => [cx + (x - cx) * k + dx, cy + (y - cy) * k + dy]); L[i].sw *= k; } }
/* a face: oval, eyes, brows, nose, mouth; cx,cy the centre between the eyes */
function face(cx, cy, o = {}) {
  const rx = o.rx || 5.6, top = cy - (o.up || 6.2), bot = cy + (o.down || 8.6);
  P(`M${f(cx - rx)} ${f(cy - 1)}C${f(cx - rx)} ${f(top + 1)} ${f(cx - rx * .55)} ${f(top)} ${f(cx)} ${f(top)}C${f(cx + rx * .55)} ${f(top)} ${f(cx + rx)} ${f(top + 1)} ${f(cx + rx)} ${f(cy - 1)}C${f(cx + rx)} ${f(cy + 4)} ${f(cx + rx * .6)} ${f(bot - 1)} ${f(cx)} ${f(bot)}C${f(cx - rx * .6)} ${f(bot - 1)} ${f(cx - rx)} ${f(cy + 4)} ${f(cx - rx)} ${f(cy - 1)}Z`, 'skin', INK, .7);
  // brows
  P(`M${f(cx - 4)} ${f(cy - 1.9)}Q${f(cx - 2.4)} ${f(cy - 3)} ${f(cx - .8)} ${f(cy - 2)}`, null, INK, .65);
  P(`M${f(cx + 4)} ${f(cy - 1.9)}Q${f(cx + 2.4)} ${f(cy - 3)} ${f(cx + .8)} ${f(cy - 2)}`, null, INK, .65);
  // eyes: a lid line and a pupil
  for (const s of [-1, 1]) {
    const ex = cx + s * 2.3;
    P(`M${f(ex - 1.3)} ${f(cy + .2)}Q${f(ex)} ${f(cy - .9)} ${f(ex + 1.3)} ${f(cy + .2)}`, null, INK, .55);
    P(ell(ex, cy + .25, .55, .6), INK);
  }
  // nose
  P(`M${f(cx + .2)} ${f(cy - .6)}L${f(cx + .9)} ${f(cy + 3.4)}Q${f(cx + .2)} ${f(cy + 4.1)} ${f(cx - .7)} ${f(cy + 3.6)}`, null, INK, .55);
  if (o.mouth !== false) P(`M${f(cx - 1.6)} ${f(cy + 5.6)}Q${f(cx)} ${f(cy + (o.smile ? 6.8 : 6.1))} ${f(cx + 1.6)} ${f(cy + 5.6)}`, null, INK, .6);
  if (o.lips) P(`M${f(cx - 1.4)} ${f(cy + 5.5)}Q${f(cx)} ${f(cy + 4.9)} ${f(cx + 1.4)} ${f(cy + 5.5)}Q${f(cx)} ${f(cy + 6.9)} ${f(cx - 1.4)} ${f(cy + 5.5)}Z`, 'suit');
  if (o.cheeks) { P(ell(cx - 3.6, cy + 3.2, 1.1, .7), 'tint'); P(ell(cx + 3.6, cy + 3.2, 1.1, .7), 'tint'); }
}
/* a row of gold studs along a quadratic edge from a to b bending through c */
function studs(ax, ay, cx, cy, bx, by, n, r) { for (let i = 1; i < n; i++) { const t = i / n, u = 1 - t; P(ell(u * u * ax + 2 * u * t * cx + t * t * bx, u * u * ay + 2 * u * t * cy + t * t * by, r, r), 'gold', INK, .25); } }
/* ink hatching inside the band x0..x1, y0..y1 (shading on the side away from the light) */
function hatch(x0, y0, x1, y1, step) { let d = ''; for (let x = x0 - (y1 - y0); x < x1; x += step) { const xa = Math.max(x, x0), ya = y1 - (xa - x), xb = Math.min(x + (y1 - y0), x1), yb = y1 - (xb - x); if (xb > xa) d += `M${f(xa)} ${f(ya)}L${f(xb)} ${f(yb)}`; } if (d) P(d, null, INK, .3); }
/* the frame's ornament: a thin double rule; the band where the halves meet */
function belt() {
  P(rect(23, 72.3, 54, 2.4), 'gold', INK, .5);
  for (let x = 26; x < 76; x += 4) P(loz(x, 73.5, 1.1, .8), INK);
}

const COURTS = {
  K(s) {
    L.length = 0;
    let m = 0;
    // the robe: shoulders to the frame, the suit's ink, a gold placket with lozenges
    P('M23 52C28 47.5 35 45.2 41 44.6L59 44.6C65 45.2 72 47.5 77 52L77 73.5L23 73.5Z', 'suit', INK, .7);
    hatch(23, 54, 38, 73.5, 1.8);
    P('M45.5 45L54.5 45L56 73.5L44 73.5Z', 'gold', INK, .6);
    for (let y = 50; y < 72; y += 5) P(loz(50, y, 2.2, 2.1), 'suit', INK, .4);
    P('M40.6 58L40.6 73.5M59.4 58L59.4 73.5', null, 'gold', 1.1);
    // ermine cape over the shoulders: paper with ink tails
    P('M27 50.5C32 46.4 37.5 44.2 42 43.8L58 43.8C62.5 44.2 68 46.4 73 50.5L71 55.4C66.5 52.4 61.6 50.8 57 50.4L43 50.4C38.4 50.8 33.5 52.4 29 55.4Z', 'paper', INK, .65);
    for (const [x, y] of [[32, 50], [37.5, 47.6], [62.5, 47.6], [68, 50], [44, 46.8], [56, 46.8]]) P(`M${x} ${y - 1.4}C${x + .8} ${y - .2} ${x + .6} ${y + .9} ${x} ${y + 1.5}C${x - .6} ${y + .9} ${x - .8} ${y - .2} ${x} ${y - 1.4}Z`, INK);
    grow(0, 50, 73.5, 1, 0, 9);
    m = L.length;
    // the beard (ink, with a few paper strokes) under the face
    P('M43.4 34.2C43 39 45.4 44.4 50 47.6C54.6 44.4 57 39 56.6 34.2C55 36.2 52.6 37.2 50 37.2C47.4 37.2 45 36.2 43.4 34.2Z', INK);
    P('M47.4 39.6L48.6 44.2M50 39.8L50 45.6M52.6 39.6L51.4 44.2', null, 'paper', .45);
    // hair at the sides
    P('M43.6 24.6C41.2 26.4 40.6 30.4 41.6 34.8C42.2 32 43 30 44.2 28.8ZM56.4 24.6C58.8 26.4 59.4 30.4 58.4 34.8C57.8 32 57 30 55.8 28.8Z', INK);
    face(50, 29.6, { rx: 5.8, mouth: false });
    // the moustache
    P('M50 35C48.4 34.2 46.2 34.4 44.6 36C46.6 35.8 48.4 36.4 50 36.2C51.6 36.4 53.4 35.8 55.4 36C53.8 34.4 51.6 34.2 50 35Z', INK);
    // the crown: a gold band, five points with pearls, a jewel of the suit's ink
    P('M42.6 23.8L42 16.4L45.6 19.6L47.8 13.6L50 18.6L52.2 13.6L54.4 19.6L58 16.4L57.4 23.8Z', 'gold', INK, .65);
    P(rect(42.4, 21.6, 15.2, 2.8), 'gold2', INK, .5);
    for (const [x, y] of [[42, 15.6], [47.8, 12.8], [52.2, 12.8], [58, 15.6]]) P(ell(x, y, 1, 1), 'paper', INK, .45);
    P(loz(50, 23, 1.3, 1.1), 'suit');
    grow(m, 50, 12.6, 1.32, 0, -2.6);
    // the sceptre in his hand, at the start side of the figure: a gold rod and an orb with a cross
    P('M65.6 25L67.2 25L67.8 74L65 74Z', 'gold', INK, .55);
    P(ell(66.4, 22.2, 2.8, 2.8), 'gold', INK, .6);
    P('M66.4 15.6L66.4 19.4M64.8 17.2L68 17.2', null, INK, .8);
    P('M64.6 21.2Q66.4 20.2 68.2 21.2', null, INK, .4);
    // the hand holding it
    m = L.length;
    P('M62.2 54.6C62.4 52 64.6 50.8 67.4 51.2C69.6 51.6 70.4 53.8 69.8 56C69.2 57.8 66.8 58.6 64.6 58.2C62.8 57.8 62 56.4 62.2 54.6Z', 'skin', INK, .6);
    P('M63.6 53.4L68.6 53.8M63.4 55.4L68.8 55.8', null, INK, .4);
    grow(m, 66, 54.6, 1.2, 0, 8);
    // the suit, small, by his head (as printed decks do)
    P(pipD(s, 30.4, 17, 9), 'suit');
    belt();
    return L.slice();
  },
  Q(s) {
    L.length = 0;
    // the gown: a square neckline, gold trim, the suit's ink
    P('M23 54C28.6 49.2 35 46.6 41.4 46L58.6 46C65 46.6 71.4 49.2 77 54L77 73.5L23 73.5Z', 'suit', INK, .7);
    hatch(23, 55, 37, 73.5, 1.8);
    P('M27 73.5C29 64 32 58 37 54.6M73 73.5C71 64 68 58 63 54.6', null, 'gold', 1.1);
    P('M41.4 46L58.6 46L57.2 55.4C54 57 46 57 42.8 55.4Z', 'skin', INK, .6);
    P('M42.8 55.4C46 57 54 57 57.2 55.4L58.2 58.4C54.6 60.2 45.4 60.2 41.8 58.4Z', 'gold', INK, .5);
    for (let x = 44; x <= 56; x += 3) P(ell(x, 58.3, .7, .7), 'paper', INK, .3);
    // the necklace with a drop
    P('M44 49.6Q50 53.6 56 49.6', null, 'gold2', .8); P(loz(50, 53.2, 1, 1.4), 'gold', INK, .35);
    // a gold stomacher with the suit's lozenges below the neckline
    P('M44.2 60L55.8 60L52.6 73.5L47.4 73.5Z', 'gold', INK, .5);
    for (let y = 63; y < 73; y += 4) P(loz(50, y, 1.6, 1.6), 'suit');
    grow(0, 50, 73.5, 1, 0, 7);
    const m = L.length;
    // hair: long, ink, falling to the shoulders on both sides of the face
    P('M50 19.6C43.2 19.6 40.2 24.2 40.4 30.4C40.6 35.4 40 39.4 38.4 42.6C41.4 43.6 44.4 42.6 45.6 40.6C45 38.6 44.6 36.4 44.6 34.2L44.6 27.4C46.4 26.2 48.2 25.4 50 25.4C51.8 25.4 53.6 26.2 55.4 27.4L55.4 34.2C55.4 36.4 55 38.6 54.4 40.6C55.6 42.6 58.6 43.6 61.6 42.6C60 39.4 59.4 35.4 59.6 30.4C59.8 24.2 56.8 19.6 50 19.6Z', 'gold2', INK, .5);
    P('M42.6 30C42.4 34 42 37.6 40.6 40.6M57.4 30C57.6 34 58 37.6 59.4 40.6', null, INK, .35);
    face(50, 31, { rx: 5.3, up: 6, down: 8.4, lips: true, mouth: false, cheeks: true });
    // the neck
    P('M47.8 39L52.2 39L52.6 46.2L47.4 46.2Z', 'skin', INK, .5);
    // a fringe of hair on the forehead
    P('M44.4 27.6C46 24.2 49 23.2 52 23.6C54.4 24 55.8 25.4 55.8 27.6C53.6 26 51.4 25.8 49.4 26.4C47.6 27 46 27.6 44.4 27.6Z', 'gold2', INK, .4);
    // the diadem: a low gold arc with three points and pearls
    P('M43.4 22.8C44.6 20.8 47 19.8 50 19.8C53 19.8 55.4 20.8 56.6 22.8L55 24.4C53.6 23.2 52 22.8 50 22.8C48 22.8 46.4 23.2 45 24.4Z', 'gold', INK, .55);
    P('M46.4 20.6L47.6 16.8L49 20M51 20L52.4 16.8L53.6 20.6', 'gold', INK, .5);
    P('M48.6 20L50 14.4L51.4 20Z', 'gold', INK, .5);
    for (const [x, y] of [[47.6, 16.4], [50, 13.8], [52.4, 16.4]]) P(ell(x, y, .85, .85), 'paper', INK, .4);
    grow(m, 50, 13, 1.32, 0, -2.4);
    const m2 = L.length;
    // the flower she holds: an edelweiss (six felted petals, a gold heart) on a stem, at the end side
    P('M33.6 33L33.6 56', null, 'ink', .8);
    P('M33.6 46Q30 44.4 29.4 41.4Q32.6 42 33.6 45', 'tint', INK, .45);
    for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 - Math.PI / 2; const x = 33.6 + Math.cos(a) * 3.6, y = 29 + Math.sin(a) * 3.6;
      P(mapPath('M0 -2.6C1.2 -1.6 1.2 1.2 0 2.6C-1.2 1.2 -1.2 -1.6 0 -2.6Z', (px, py) => { const c = Math.cos(a + Math.PI / 2), sn = Math.sin(a + Math.PI / 2); return [x + px * c - py * sn, y + px * sn + py * c]; }), 'paper', INK, .5); }
    P(ell(33.6, 29, 1.6, 1.6), 'gold', INK, .45);
    // her hand under the flower
    P('M30.4 50.4C30.6 48.4 32.6 47.4 35 47.8C37 48.2 37.6 50 37.2 51.8C36.6 53.4 34.6 54 32.6 53.6C31 53.2 30.2 52 30.4 50.4Z', 'skin', INK, .6);
    grow(m2, 33.6, 29, 1.25, -1.6, 6);
    P(pipD(s, 69.6, 17, 9), 'suit');
    belt();
    return L.slice();
  },
  J(s) {
    L.length = 0;
    // the doublet: the suit's ink with gold slashes, a white collar
    P('M23 55C28 50.2 34 47.8 40.6 47.2L59.4 47.2C66 47.8 72 50.2 77 55L77 73.5L23 73.5Z', 'suit', INK, .7);
    hatch(23, 56, 29, 73.5, 1.8);
    for (const x of [30, 36, 64, 70]) P(`M${x} ${53 + Math.abs(x - 50) * .02}L${x + 1.6} ${53}L${x + 1.6} 72L${x} 72Z`, 'gold', INK, .35);
    P('M41 47.2L59 47.2L56.6 52.6L50 50.6L43.4 52.6Z', 'paper', INK, .6);
    P('M50 50.6L50 73.5', null, INK, .5);
    for (let y = 55; y < 72; y += 4.2) P(ell(50, y, .9, .9), 'gold', INK, .35);
    grow(0, 50, 73.5, 1, 0, 6);
    const m = L.length;
    // curls at the neck
    P('M43 33.8C40.6 35.4 40.4 39.4 42.6 41.6C42 39.4 43 37.6 44.4 37ZM57 33.8C59.4 35.4 59.6 39.4 57.4 41.6C58 39.4 57 37.6 55.6 37Z', INK);
    // the neck
    P('M47.6 40.6L52.4 40.6L52.6 47.4L47.4 47.4Z', 'skin', INK, .5);
    face(50, 32, { rx: 5.4, up: 6, down: 8.4, smile: true });
    // the cap: a soft beret of the suit's ink, tipped, with a gold band
    P('M41.4 27.6C40.2 22.2 45 17.6 52.4 17.8C59.6 18 62.8 22.4 59.2 27.4C55.2 25.6 46 25.6 41.4 27.6Z', 'suit', INK, .7);
    P('M41.4 27.6C46 25.6 55.2 25.6 59.2 27.4L58.8 29.4C54.6 27.8 46 27.8 41.8 29.6Z', 'gold', INK, .5);
    P(ell(55.6, 27.6, 1.2, 1.1), 'paper', INK, .4);
    // the feather: a long plume sweeping back over the cap
    P('M55 26.4C58.4 21.2 63.4 16.4 70 13.8C71.4 13.2 72.4 13.8 71.6 14.8C67.6 18.6 63 23 57.4 27.6Z', 'paper', INK, .55);
    P('M56.2 27C60.6 22 65.4 17.6 71 14.2', null, INK, .45);
    for (let i = 0; i < 6; i++) { const t = i / 6; const x = 57.6 + t * 11.4, y = 24.8 - t * 9.4; P(`M${f(x)} ${f(y)}L${f(x + 1.4)} ${f(y + 1.6)}`, null, INK, .3); }
    grow(m, 50, 17.8, 1.3, -1, -.6);
    // the staff (a halberd), held at the end side: an ink shaft, a gold head
    P('M32.2 22L33.8 22L34.2 74L31.8 74Z', 'gold2', INK, .45);
    P('M33 12.6L35 18.4L33 22.6L31 18.4Z', 'gold', INK, .5);
    P('M33.8 18.6C37.6 17.6 39 19.6 38.6 22.4C37.6 21.4 35.8 21.2 33.8 21.4Z', 'gold', INK, .5);
    P('M32.2 18.6C29.6 18.4 28.6 20 28.8 21.4C30 20.8 31.2 20.8 32.2 21.4Z', 'gold', INK, .5);
    // his hand on the shaft
    const mh = L.length;
    P('M30 52.8C30.2 50.8 32.2 49.8 34.6 50.2C36.6 50.6 37.2 52.4 36.8 54.2C36.2 55.8 34.2 56.4 32.2 56C30.6 55.6 29.8 54.4 30 52.8Z', 'skin', INK, .6);
    grow(mh, 33.4, 53, 1.2, 0, 7);
    P(pipD(s, 30, 40, 8), 'suit');
    belt();
    return L.slice();
  }
};

/* ---------- the joker: a jester, one way up, the whole card ---------- */
function jester(v) {
  L.length = 0;
  const A = v === '2' ? 'blue' : 'red', B = 'gold';
  // the diamond pattern of his coat, in the lower half, inside the frame
  P('M24 99C30 90 39 86.4 50 86.4C61 86.4 70 90 76 99L76 138L24 138Z', A, INK, .7);
  for (let r = 0; r < 6; r++) for (let c = 0; c < 6; c++) { const x = 26 + c * 10 + (r % 2 ? 5 : 0), y = 97 + r * 8; if (x > 24 && x < 76) P(loz(x, y, 5, 4), (r + c) % 2 ? B : 'paper', INK, .35); }
  P('M24 99C30 90 39 86.4 50 86.4C61 86.4 70 90 76 99', null, INK, .8);
  // the ruff: a zig-zag collar of alternating colours
  const ruff = []; for (let i = 0; i <= 12; i++) { const a = Math.PI + i * Math.PI / 12; ruff.push([50 + Math.cos(a) * 20, 84 + Math.sin(a) * -6]); }
  for (let i = 0; i < 12; i++) { const [x0, y0] = ruff[i], [x1, y1] = ruff[i + 1]; const mx = (x0 + x1) / 2, my = (y0 + y1) / 2 + 7;
    P(`M${f(x0)} ${f(y0)}L${f(x1)} ${f(y1)}L${f(mx)} ${f(my)}Z`, i % 2 ? A : 'paper', INK, .5); }
  for (let i = 0; i < 12; i++) { const [x0, y0] = ruff[i], [x1, y1] = ruff[i + 1]; P(ell((x0 + x1) / 2, (y0 + y1) / 2 + 7.4, 1, 1), B, INK, .35); }
  // the face: a big grin, rosy cheeks
  P('M37.4 62C37.4 52.4 43 46.4 50 46.4C57 46.4 62.6 52.4 62.6 62C62.6 72 57.4 80.6 50 80.6C42.6 80.6 37.4 72 37.4 62Z', 'skin', INK, .8);
  P(ell(41.8, 68.6, 2.6, 1.7), 'tint2'); P(ell(58.2, 68.6, 2.6, 1.7), 'tint2');
  // eyes: laughing arcs, with a diamond painted under one
  P('M40.6 61Q43.4 57.8 46.2 61', null, INK, 1.1); P('M53.8 61Q56.6 57.8 59.4 61', null, INK, 1.1);
  P('M40.4 57.2Q43.2 54.8 46.4 56.4', null, INK, .8); P('M53.6 56.4Q56.8 54.8 59.6 57.2', null, INK, .8);
  P(loz(56.6, 65, 1.4, 2.2), A, INK, .35);
  // the nose: round, red
  P(ell(50, 66.4, 2.6, 2.4), 'red', INK, .6); P(ell(49.2, 65.6, .7, .6), 'paper');
  // the grin
  P('M42.4 70.4C45 76.6 55 76.6 57.6 70.4C55 72.6 45 72.6 42.4 70.4Z', 'ink');
  P('M44.6 72.2C47.4 73.6 52.6 73.6 55.4 72.2L54.8 73.6C52.4 74.6 47.6 74.6 45.2 73.6Z', 'paper');
  // the cap: a band and three floppy points, each with a gold bell
  P('M36.6 56.4C38 49.4 43.4 45.2 50 45.2C56.6 45.2 62 49.4 63.4 56.4C58.6 53.6 41.4 53.6 36.6 56.4Z', B, INK, .7);
  for (let x = 40; x <= 60; x += 4) P(loz(x, 52.4, 1.2, 1.2), A);
  const tails = [
    ['M37.4 52.6C32 49 27.6 41.4 28.2 30.6C29.2 34.6 32.6 38.6 37.4 39.6C40.6 40.2 43.2 43.2 43.4 46.6Z', A, [28.2, 29.4]],
    ['M43.6 46.4C42.2 37.6 44.4 26.2 50.2 18.4C49.8 24.6 51.6 31 55.8 35.8C57.4 37.8 57.6 42.6 56.6 46.4Z', 'paper', [50.2, 17.2]],
    ['M56.4 46.6C56.6 43.2 59.4 40.2 62.6 39.6C67.4 38.6 70.8 34.6 71.8 30.6C72.4 41.4 68 49 62.6 52.6Z', A, [71.8, 29.4]]
  ];
  for (const t of tails) P(t[0], t[1], INK, .7);
  for (const t of tails) { const [x, y] = t[2]; P(ell(x, y, 2.6, 2.6), B, INK, .6); P(`M${f(x - 2)} ${f(y + .5)}L${f(x + 2)} ${f(y + .5)}`, null, INK, .4); P(ell(x, y + 1.4, .55, .55), INK); }
  // the bauble stick he holds (a marotte): a small head with the same cap, at the end side
  P('M70.6 112L72.2 112L71.6 84L70.6 84Z', 'gold2', INK, .4);
  P(ell(71.2, 80.4, 3.6, 3.6), 'skin', INK, .5);
  P('M67.8 78.6C68.4 74.6 70 72.8 71.2 71.6C72.4 72.8 74 74.6 74.6 78.6C72.4 77.6 70 77.6 67.8 78.6Z', A, INK, .45);
  P(ell(71.2, 70.8, 1.2, 1.2), B, INK, .35);
  P('M69.6 81.4Q71.2 83 72.8 81.4', null, INK, .45);
  // stars round his head
  for (const [x, y, r] of [[30, 20, 2.6], [70, 18, 2], [66, 41, 1.6], [33, 42, 1.4]]) P(mapPath('M0 -1C.16 -.16 .16 -.16 1 0C.16 .16 .16 .16 0 1C-.16 .16 -.16 .16 -1 0C-.16 -.16 -.16 -.16 0 -1Z', (px, py) => [x + px * r, y + py * r]), B, null, 0);
  return L.slice();
}

/* the panel's printed ground: a fine diagonal lattice (drawn under the figure) */
function lattice() { let d = ''; for (let x = -131; x < 77; x += 4.2) d += `<path d="M${f(x)} 8L${f(x + 131)} 139M${f(x + 131)} 8L${f(x)} 139"/>`; return d; }
/* the same lattice as one path (the app draws it as a single stroke) */
function latticeD() { let d = ''; for (let x = -131; x < 77; x += 4.2) d += `M${f(x)} 8L${f(x + 131)} 139M${f(x + 131)} 8L${f(x)} 139`; return d; }
module.exports = { latticeD, lattice, SUIT, pipD, pipRows, pipSize, CX, COURTS, jester, FRAME, ell, rect, loz, mapPath, f };
