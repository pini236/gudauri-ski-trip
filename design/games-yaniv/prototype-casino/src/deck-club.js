/* The second deck of Yaniv, "the card room" (design/games-yaniv/casino/README.md). One generator for all 54 faces and the back:
   the prototype draws its cards with it, and casino/tools/export_faces.js writes the same drawings as stand-alone SVG files.
   A face is 68 x 100 units with a corner radius of 4; nothing is printed nearer than 3.2 units to the edge. The face carries no rim and no body:
   the page draws the paper, its edge, the gloss and the shadow. The index numerals are outlines of Besley (SIL Open Font License 1.1), narrowed by
   casino/tools/glyphs.py (glyphs-club.js), so a face needs no font. Suits, courts, jokers, the maker's ace and the back are original drawings made here.
   Inks: the suit ink is var(--k). The courts are printed in four fixed inks, var(--c-ink), var(--c-red), var(--c-blue), var(--c-gold), on var(--paper);
   each has a default, so the page may leave them alone. A stand-alone file gets plain colours.
   Points only: nothing on a card is a chip, a coin or a stake. */
(function (root) {
  'use strict';
  var GL = root.CLUB_GLYPHS || (typeof require === 'function' ? require('./glyphs-club.js') : {});

  /* ---------- numbers and paths ---------- */
  function f(n) { return (Math.round(n * 100) / 100).toString(); }
  function f3(n) { return (Math.round(n * 1000) / 1000).toString(); }
  /* a path as a list of [command, numbers...]; only absolute M L C Q Z are written here */
  function parse(d) {
    var out = [], re = /([MLCQZ])([^MLCQZ]*)/g, m;
    while ((m = re.exec(d))) { var n = m[2].trim() ? m[2].trim().split(/[\s,]+/).map(Number) : []; out.push([m[1]].concat(n)); }
    return out;
  }
  function xf(segs, a, b, c, d, e, g) {                     // x' = a x + c y + e, y' = b x + d y + g
    return segs.map(function (s) { var o = [s[0]]; for (var i = 1; i < s.length; i += 2) o.push(a * s[i] + c * s[i + 1] + e, b * s[i] + d * s[i + 1] + g); return o; });
  }
  function str(segs) { return segs.map(function (s) { return s[0] + s.slice(1).map(f).join(' '); }).join(''); }

  /* ---------- the four suits, on a 24 x 24 grid: drawn for even weight, and unmistakable without colour ---------- */
  /* the foot that the spade and the club stand on: from the left lobe down to the base, across, and up to the right lobe */
  var FOOT = 'C10.95 19.3 10 21.2 8 22.75L16 22.75C14 21.2 13.05 19.3 12.85 16.2', FOOTR = 'C13.05 19.3 14 21.2 16 22.75L8 22.75C10 21.2 10.95 19.3 11.15 16.2';
  /* part of a circle as cubic curves, clockwise on the page from angle a0 to a1 (radians) */
  function arc(cx, cy, r, a0, a1) {
    var n = Math.ceil((a1 - a0) / (Math.PI / 2) - 1e-9), da = (a1 - a0) / n, k = 4 / 3 * Math.tan(da / 4), d = '', i, a, b;
    for (i = 0; i < n; i++) { a = a0 + i * da; b = a + da;
      d += 'C' + f(cx + r * (Math.cos(a) - k * Math.sin(a))) + ' ' + f(cy + r * (Math.sin(a) + k * Math.cos(a))) + ' ' + f(cx + r * (Math.cos(b) + k * Math.sin(b))) + ' ' + f(cy + r * (Math.sin(b) - k * Math.cos(b))) + ' ' + f(cx + r * Math.cos(b)) + ' ' + f(cy + r * Math.sin(b)); }
    return d;
  }
  /* the club: three round lobes that just bite into each other, on the same foot as the spade */
  function clubPath() {
    var r = 4.95, T = [12, 6.1], L = [6.8, 14.2], R = [17.2, 14.2];
    function meet(A, B) {                                   // the outer meeting point of two lobes (the one farther from the middle), as an angle on each
      var dx = B[0] - A[0], dy = B[1] - A[1], dd = Math.sqrt(dx * dx + dy * dy), h = Math.sqrt(r * r - dd * dd / 4), mx = (A[0] + B[0]) / 2, my = (A[1] + B[1]) / 2;
      var p1 = [mx - dy / dd * h, my + dx / dd * h], p2 = [mx + dy / dd * h, my - dx / dd * h], c = [12, 11.5];
      var p = (Math.pow(p1[0] - c[0], 2) + Math.pow(p1[1] - c[1], 2)) > (Math.pow(p2[0] - c[0], 2) + Math.pow(p2[1] - c[1], 2)) ? p1 : p2;
      return { p: p, a: Math.atan2(p[1] - A[1], p[0] - A[0]), b: Math.atan2(p[1] - B[1], p[0] - B[0]) };
    }
    var tr = meet(T, R), lt = meet(L, T), PI2 = Math.PI * 2;
    var aR = Math.atan2(16.2 - R[1], 12.85 - R[0]), aL = Math.atan2(16.2 - L[1], 11.15 - L[0]);
    function up(a, from) { while (a < from) a += PI2; return a; }
    var d = 'M' + f(lt.p[0]) + ' ' + f(lt.p[1]) + arc(T[0], T[1], r, lt.b, up(tr.a, lt.b));
    d += arc(R[0], R[1], r, tr.b, up(aR, tr.b)) + FOOTR + arc(L[0], L[1], r, aL, up(lt.a, aL)) + 'Z';
    return d;
  }
  var SUIT = {
    S: 'M12 1.1C10.5 4.7 2.1 9.3 2.1 14C2.1 16.7 4.2 18.7 6.8 18.7C8.7 18.7 10.3 17.7 11.15 16.2' + FOOT + 'C13.7 17.7 15.3 18.7 17.2 18.7C19.8 18.7 21.9 16.7 21.9 14C21.9 9.3 13.5 4.7 12 1.1Z',
    H: 'M12 22.3C9.6 18.4 1.9 14.2 1.9 8.2C1.9 5 4.3 2.5 7.3 2.5C9.4 2.5 11.1 3.7 12 5.7C12.9 3.7 14.6 2.5 16.7 2.5C19.7 2.5 22.1 5 22.1 8.2C22.1 14.2 14.4 18.4 12 22.3Z',
    D: 'M12 0.9C13.6 5 16.5 9 20.5 12C16.5 15 13.6 19 12 23.1C10.4 19 7.5 15 3.5 12C7.5 9 10.4 5 12 0.9Z',
    C: clubPath()
  };
  var SUITSEG = {}; ['S', 'H', 'D', 'C'].forEach(function (s) { SUITSEG[s] = parse(SUIT[s]); });
  var STAR8 = 'M12 1l2.7 6.4 6.4-2.5-2.5 6.4L25 14l-6.4 2.7 2.5 6.4-6.4-2.5L12 27l-2.7-6.4-6.4 2.5 2.5-6.4L-1 14l6.4-2.7L2.9 4.9l6.4 2.5z';   // 26 x 26 around (12, 14)
  /* a suit as path data, centred on (cx, cy), size units high and wide (the grid's 24); flip turns it over */
  function suitD(s, cx, cy, size, flip) { var k = size / 24 * (flip ? -1 : 1); return str(xf(SUITSEG[s], k, 0, 0, k, cx - 12 * k, cy - 12 * k)); }

  /* ---------- inks: CSS variables in the page, plain colours in a file ---------- */
  var PLAIN = { ink: '#16120F', red: '#B5121B', blue: '#1F4B7A', gold: '#D2A32C', paper: '#FBF8EF', gi: '#A97F2B', gi2: '#D2AE57' };
  function inks(k) {
    if (k) return { css: false, k: k, ink: PLAIN.ink, red: PLAIN.red, blue: PLAIN.blue, gold: PLAIN.gold, paper: PLAIN.paper, gi: PLAIN.gi, gi2: PLAIN.gi2 };
    return { css: true, k: 'var(--k)', ink: 'var(--c-ink,#16120F)', red: 'var(--c-red,#B5121B)', blue: 'var(--c-blue,#1F4B7A)', gold: 'var(--c-gold,#D2A32C)', paper: 'var(--paper,#FBF8EF)', gi: 'var(--gi,#A97F2B)', gi2: 'var(--gi2,#D2AE57)' };
  }
  /* paint attributes: o = {f: fill, s: stroke, w: stroke width, cap, join, o: opacity} */
  function paint(I, o) {
    var p = [['fill', o.f || 'none']];
    if (o.s) { p.push(['stroke', o.s], ['stroke-width', o.w]); if (o.cap) p.push(['stroke-linecap', o.cap]); if (o.join) p.push(['stroke-linejoin', o.join]); }
    if (o.o !== undefined) p.push(['opacity', o.o]);
    if (I.css) return ' style="' + p.map(function (a) { return a[0] + ':' + a[1]; }).join(';') + '"';
    return p.map(function (a) { return ' ' + a[0] + '="' + a[1] + '"'; }).join('');
  }
  function P(I, d, o) { return '<path d="' + d + '"' + paint(I, o) + '/>'; }

  /* one numeral or letter: cap height in units, cx the centre, base the baseline; returns [markup, width] */
  function glyph(I, key, x, base, cap, col) {
    var g = GL[key], s = cap / 700;
    return '<path d="' + g.d + '" transform="translate(' + f(x - g.x0 * s) + ' ' + f(base) + ') scale(' + f3(s) + ')"' + paint(I, { f: col }) + '/>';
  }
  function gw(key, cap) { var g = GL[key]; return (g.x1 - g.x0) * cap / 700; }
  function word(I, txt, cx, base, cap, gap, col, pre) {            // small capitals, centred
    var ks = txt.split('').map(function (c) { return (pre || 's') + c; }), w = ks.reduce(function (a, k) { return a + gw(k, cap); }, 0) + gap * (ks.length - 1), x = cx - w / 2, h = '';
    ks.forEach(function (k) { h += glyph(I, k, x, base, cap, col); x += gw(k, cap) + gap; });
    return h;
  }
  function twice(inner) { return inner + '<g transform="rotate(180 34 50)">' + inner + '</g>'; }

  /* ---------- the corner index: a jumbo numeral with its suit under it, top left and again, turned, bottom right ---------- */
  var IX = 10.5, IBASE = 22.2, ICAP = 17;
  function index(I, r, s) {
    var h, w;
    if (r === 'T') { var w1 = gw('T1', ICAP), w0 = gw('T0', ICAP), gap = 0.85; w = w1 + gap + w0; h = glyph(I, 'T1', IX - w / 2, IBASE, ICAP, I.k) + glyph(I, 'T0', IX - w / 2 + w1 + gap, IBASE, ICAP, I.k); }
    else { w = gw(r, ICAP); h = glyph(I, r, IX - w / 2 + (r === 'J' ? -0.3 : 0), IBASE, ICAP, I.k); }
    return twice(h + P(I, suitD(s, IX, r === 'Q' ? 32.3 : 31.1, 10.6), { f: I.k }));
  }

  /* ---------- number cards: the classic layouts, the lower pips turned over ---------- */
  var COLS = { L: 25.7, C: 34, R: 42.3 }, YT = 20.9, YB = 79.1, Y4 = [YT, YT + (YB - YT) / 3, YB - (YB - YT) / 3, YB];
  function pips(I, n, s) {
    var p = [], d = '', i;
    function side(ys) { ys.forEach(function (y) { p.push(['L', y], ['R', y]); }); }
    if (n === 2) p = [['C', YT], ['C', YB]];
    if (n === 3) p = [['C', YT], ['C', 50], ['C', YB]];
    if (n === 4) side([YT, YB]);
    if (n === 5) { side([YT, YB]); p.push(['C', 50]); }
    if (n === 6) side([YT, 50, YB]);
    if (n === 7) { side([YT, 50, YB]); p.push(['C', (YT + 50) / 2]); }
    if (n === 8) { side([YT, 50, YB]); p.push(['C', (YT + 50) / 2], ['C', (YB + 50) / 2]); }
    if (n === 9) { side(Y4); p.push(['C', 50]); }
    if (n === 10) { side(Y4); p.push(['C', (Y4[0] + Y4[1]) / 2], ['C', (Y4[2] + Y4[3]) / 2]); }
    for (i = 0; i < p.length; i++) d += suitD(s, COLS[p[i][0]], p[i][1], n > 8 ? 11.2 : 11.7, p[i][1] > 50.5);
    return P(I, d, { f: I.k });
  }

  /* ---------- engine turning: rosettes and bands computed from curves (the maker's ace and the back) ---------- */
  /* a polyline in relative steps between rounded points (no drift, about half the text of absolute coordinates) */
  function poly(pts, close) {
    var r = function (v) { return Math.round(v * 100); }, px = r(pts[0][0]), py = r(pts[0][1]), d = 'M' + f(px / 100) + ' ' + f(py / 100) + 'l', i, x, y, s;
    for (i = 1; i < pts.length; i++) { x = r(pts[i][0]); y = r(pts[i][1]); s = f((x - px) / 100) + (y - py < 0 ? '' : ' ') + f((y - py) / 100); d += (i > 1 && (x - px) >= 0 ? ' ' : '') + s; px = x; py = y; }
    return d + (close ? 'Z' : '');
  }
  /* a rose: r = R + a cos(n t + ph), one closed line */
  function rose(cx, cy, R, a, n, ph, steps, ky) {
    var pts = [], i, t, r; steps = steps || Math.max(90, n * 14); ky = ky || 1;
    for (i = 0; i < steps; i++) { t = i / steps * Math.PI * 2; r = R + a * Math.cos(n * t + (ph || 0)); pts.push([cx + r * Math.cos(t), cy + r * Math.sin(t) * ky]); }
    return poly(pts, true);
  }
  /* a hypotrochoid family: the looped ring of a lathe; p loops, the pen at distance h from a small wheel */
  function loops(cx, cy, R, h, p, q, steps, ky) {
    var pts = [], i, t, n = steps || p * 40; ky = ky || 1;
    for (i = 0; i < n; i++) { t = i / n * Math.PI * 2 * q; pts.push([cx + R * Math.cos(t) + h * Math.cos(t * (p / q + 1)), cy + (R * Math.sin(t) + h * Math.sin(t * (p / q + 1))) * ky]); }
    return poly(pts, true);
  }

  /* ---------- aces ---------- */
  function ace(I, s) {
    if (s !== 'S') return P(I, suitD(s, 34, 50, s === 'D' ? 31 : 29.5), { f: I.k });
    /* the maker's ace: a large spade cut with engine turning, a ribbon with the word under it */
    var h = '', d = '', i, cx = 34, cy = 45.5, big = 43;
    h += P(I, suitD('S', cx, cy, big), { f: I.k });
    h += P(I, suitD('S', cx, cy + 0.2, big - 5.4), { s: I.paper, w: 0.42, join: 'round' });
    /* a lathe rosette: eleven looped petals inside a scalloped ring, the ring of a banknote rather than a cog */
    d = loops(cx, 48.6, 3.5, 2.3, 11, 1, 660) + loops(cx, 48.6, 3.5, 2.3, 11, 1, 660).replace(/M/, 'M');
    h += P(I, loops(cx, 48.6, 3.4, 2.35, 11, 1, 660), { s: I.paper, w: 0.2 });
    h += P(I, loops(cx, 48.6, 3.4, -2.35, 11, 1, 660), { s: I.paper, w: 0.14 });
    h += P(I, rose(cx, 48.6, 6.6, 0.32, 24, 0, 480) + rose(cx, 48.6, 7.2, 0.32, 24, Math.PI, 480), { s: I.paper, w: 0.16 });
    h += '<circle cx="34" cy="48.6" r="0.75"' + paint(I, { f: I.paper }) + '/>';
    d = ''; for (i = -4; i <= 4; i++) d += 'M' + f(cx + i * 1.05) + ' ' + f(40.4 - (4 - Math.abs(i)) * 1.7 + 0.2) + 'L' + f(cx + i * 0.5) + ' ' + f(34.2 + Math.abs(i) * 0.25 - (4 - Math.abs(i)) * 1.15);
    h += P(I, d, { s: I.paper, w: 0.22, cap: 'round' });
    /* the ribbon */
    h += P(I, 'M19.6 76.2C24 74.4 29 73.7 34 73.7C39 73.7 44 74.4 48.4 76.2L48.4 81.6C44 79.8 39 79.1 34 79.1C29 79.1 24 79.8 19.6 81.6Z', { f: I.paper, s: I.k, w: 0.42, join: 'round' });
    h += P(I, 'M19.6 76.2L16.6 75.6L18.2 78.7L16.6 82.2L19.6 81.6M48.4 76.2L51.4 75.6L49.8 78.7L51.4 82.2L48.4 81.6', { f: I.k, s: I.k, w: 0.42, join: 'round' });
    'YANIV'.split('').forEach(function (c, j) { var a = (j - 2) * 0.052, x = 34 + (j - 2) * 4.9, y = 78.25 + Math.abs(j - 2) * Math.abs(j - 2) * 0.17, w = gw('s' + c, 3.1); h += '<g transform="translate(' + f(x) + ' ' + f(y) + ') rotate(' + f(a * 57.3) + ')">' + glyph(I, 's' + c, -w / 2, 0, 3.1, I.k) + '</g>'; });
    h += P(I, 'M27.4 69.6C29.6 70.9 31.8 71.4 34 71.4C36.2 71.4 38.4 70.9 40.6 69.6M30.4 71.6L34 72.9L37.6 71.6', { s: I.gi, w: 0.4, cap: 'round', join: 'round' });
    return h;
  }

  /* ---------- courts and jokers: see FIGURES below ---------- */
  function court(I, r, s, uid) { return FIG.court(I, r, s, uid); }
  function joker(I, which, uid) { return FIG.joker(I, which, uid); }

  /*FIGURES*/
  var FIG = (function () {
    /* The courts and the jokers: original double-ended half figures in the four inks of a printed court (ink, red, blue, gold) on the
       unprinted paper. Every figure is drawn once, as the upper half of its card, in units of the card with the origin at the top middle of
       the picture (x from -15.6 to 15.6, y from 0 at the top rule down to 39.5 at the belt); the lower half is the same drawing turned over.
       A figure that looks the other way is the same drawing mirrored. Nothing here is traced or copied from a published deck: the conventions
       (the king's sword and crown, the queen's flower, the jack's pike and cap, the double-ended cut) are centuries old and public. */
    var W2 = 15.6, HB = 39.5, FX = 34, FY = 8.4;
    /* a smooth line through points; a point marked 1 is a corner */
    function sm(pts, closed, k) {
      var n = pts.length, d = 'M' + f(pts[0][0]) + ' ' + f(pts[0][1]), i, last = closed ? n : n - 1; k = k === undefined ? 1 : k;
      function at(j) { return closed ? pts[(j + n) % n] : pts[Math.max(0, Math.min(n - 1, j))]; }
      for (i = 0; i < last; i++) {
        var p0 = at(i - 1), p1 = at(i), p2 = at(i + 1), p3 = at(i + 2), a, b, c, e;
        if (p1[2]) { a = p1[0] + (p2[0] - p1[0]) / 3; b = p1[1] + (p2[1] - p1[1]) / 3; } else { a = p1[0] + (p2[0] - p0[0]) / 6 * k; b = p1[1] + (p2[1] - p0[1]) / 6 * k; }
        if (p2[2]) { c = p2[0] - (p2[0] - p1[0]) / 3; e = p2[1] - (p2[1] - p1[1]) / 3; } else { c = p2[0] - (p3[0] - p1[0]) / 6 * k; e = p2[1] - (p3[1] - p1[1]) / 6 * k; }
        d += 'C' + f(a) + ' ' + f(b) + ' ' + f(c) + ' ' + f(e) + ' ' + f(p2[0]) + ' ' + f(p2[1]);
      }
      return d + (closed ? 'Z' : '');
    }
    function mir(pts) { return pts.map(function (p) { return [-p[0], p[1], p[2]]; }).reverse(); }
    function mv(pts, dx, dy) { return pts.map(function (p) { return [p[0] + dx, p[1] + dy, p[2]]; }); }
    function circ(x, y, r) { var k = r * 0.5523; return 'M' + f(x - r) + ' ' + f(y) + 'C' + [x - r, y - k, x - k, y - r, x, y - r].map(f).join(' ') + 'C' + [x + k, y - r, x + r, y - k, x + r, y].map(f).join(' ') + 'C' + [x + r, y + k, x + k, y + r, x, y + r].map(f).join(' ') + 'C' + [x - k, y + r, x - r, y + k, x - r, y].map(f).join(' ') + 'Z'; }
    function ell(x, y, rx, ry) { var a = rx * 0.5523, b = ry * 0.5523; return 'M' + f(x - rx) + ' ' + f(y) + 'C' + [x - rx, y - b, x - a, y - ry, x, y - ry].map(f).join(' ') + 'C' + [x + a, y - ry, x + rx, y - b, x + rx, y].map(f).join(' ') + 'C' + [x + rx, y + b, x + a, y + ry, x, y + ry].map(f).join(' ') + 'C' + [x - a, y + ry, x - rx, y + b, x - rx, y].map(f).join(' ') + 'Z'; }
    function seg(a, b, c, d) { return 'M' + f(a) + ' ' + f(b) + 'L' + f(c) + ' ' + f(d); }
    function poly2(pts, close) { var d = '', i; for (i = 0; i < pts.length; i++) d += (i ? 'L' : 'M') + f(pts[i][0]) + ' ' + f(pts[i][1]); return d + (close ? 'Z' : ''); }
    function lozenge(x, y, w, h) { return 'M' + f(x) + ' ' + f(y - h) + 'L' + f(x + w) + ' ' + f(y) + 'L' + f(x) + ' ' + f(y + h) + 'L' + f(x - w) + ' ' + f(y) + 'Z'; }

    /* a drawing: an ordered list of painted paths; lines of one pen are gathered into one path */
    function Pic(I, uid) { this.I = I; this.uid = uid; this.a = []; this.defs = ''; this.n = 0; }
    Pic.prototype.add = function (d, o) { var k = JSON.stringify(o), l = this.a[this.a.length - 1]; if (l && !l.raw && l.k === k && !o.f) l.d += d; else this.a.push({ d: d, o: o, k: k }); return this; };
    Pic.prototype.raw = function (h) { this.a.push({ raw: h }); return this; };
    Pic.prototype.html = function () { var I = this.I; return this.a.map(function (x) { return x.raw || P(I, x.d, x.o); }).join(''); };
    Pic.prototype.fill = function (d, c) { return this.add(d, { f: c }); };
    Pic.prototype.shape = function (d, c, w) { return this.add(d, { f: c, s: this.I.ink, w: w || 0.4, join: 'round' }); };
    Pic.prototype.line = function (d, w, c, o) { return this.add(d, { s: c || this.I.ink, w: w || 0.28, cap: 'round', join: 'round', o: o }); };
    Pic.prototype.clip = function (d) { var id = this.uid + 'k' + (this.n++); this.defs += '<clipPath id="' + id + '"><path d="' + d + '"/></clipPath>'; return id; };
    /* a field: the outline filled, the pattern painted inside it, the outline inked over it */
    Pic.prototype.field = function (d, c, pat, w) { this.fill(d, c); if (pat) this.raw('<g clip-path="url(#' + this.clip(d) + ')">' + pat + '</g>'); return this.line(d, w || 0.4); };
    function lines(x0, y0, x1, y1, gap, ang) {                                // parallel hatching over a box, at an angle in degrees
      var cx = (x0 + x1) / 2, cy = (y0 + y1) / 2, r = Math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0)) / 2 + 1, a = ang * Math.PI / 180, ux = Math.cos(a), uy = Math.sin(a), d = '', t;
      for (t = -r; t <= r; t += gap) d += seg(cx - uy * t - ux * r, cy + ux * t - uy * r, cx - uy * t + ux * r, cy + ux * t + uy * r);
      return d;
    }
    function dots(x0, y0, x1, y1, gx, gy, r, stag) { var d = '', x, y, j = 0; for (y = y0; y <= y1; y += gy, j++) for (x = x0 + (stag && j % 2 ? gx / 2 : 0); x <= x1; x += gx) d += circ(x, y, r); return d; }

    /* ---------- the garment patterns: each a string of painted paths over a box, clipped by the field it is put in ---------- */
    function PAT(I, kind, c) {
      var K = I.ink, G = I.gold, Wp = I.paper, d = '', x, y, j;
      if (kind === 'lattice') return P(I, lines(-16, 14, 16, 40, 2.3, 45) + lines(-16, 14, 16, 40, 2.3, -45), { s: Wp, w: 0.14, o: 0.8 }) + P(I, dots(-16.3, 15.06, 16, 40, 3.253, 1.626, 0.22, true), { f: G });
      if (kind === 'stripes') return P(I, lines(-16, 12, 16, 40, 1.1, 90), { s: K, w: 0.14, o: 0.6 });
      if (kind === 'hatch') return P(I, lines(-16, 12, 16, 40, 0.75, 90), { s: K, w: 0.1, o: 0.45 });
      if (kind === 'roundels') { for (y = 14, j = 0; y < 41; y += 3.1, j++) for (x = -16 + (j % 2 ? 1.6 : 0); x < 17; x += 3.2) d += circ(x, y, 0.95); return P(I, d, { f: 'none', s: G, w: 0.34 }) + P(I, dots(-16, 14, 17, 41, 3.2, 3.1, 0.24, true), { f: G }); }
      if (kind === 'lozenges') { for (y = 13, j = 0; y < 41; y += 2.6, j++) for (x = -16 + (j % 2 ? 1.5 : 0); x < 17; x += 3) d += lozenge(x, y, 0.75, 0.95); return P(I, d, { f: c || I.red }); }
      if (kind === 'chevrons') { for (y = 12; y < 42; y += 1.7) { d += 'M-17 ' + f(y + 1); for (x = -17; x < 17; x += 1.6) d += 'L' + f(x + 0.8) + ' ' + f(y) + 'L' + f(x + 1.6) + ' ' + f(y + 1); } return P(I, d, { s: c || K, w: 0.2, o: 0.8 }); }
      if (kind === 'quatre') { for (y = 13, j = 0; y < 41; y += 3, j++) for (x = -16 + (j % 2 ? 1.6 : 0); x < 17; x += 3.2) d += circ(x - 0.5, y, 0.42) + circ(x + 0.5, y, 0.42) + circ(x, y - 0.5, 0.42) + circ(x, y + 0.5, 0.42); return P(I, d, { f: c || G }); }
      if (kind === 'ermine') return '';
      return '';
    }
    /* ermine: the white fur with its black tails */
    function ermine(p, outline, spots) {
      var I = p.I, d = '';
      p.field(outline, I.paper, null);
      spots.forEach(function (q) { d += 'M' + f(q[0]) + ' ' + f(q[1] - 0.7) + 'C' + f(q[0] + 0.5) + ' ' + f(q[1] - 0.2) + ' ' + f(q[0] + 0.28) + ' ' + f(q[1] + 0.45) + ' ' + f(q[0]) + ' ' + f(q[1] + 0.9) + 'C' + f(q[0] - 0.28) + ' ' + f(q[1] + 0.45) + ' ' + f(q[0] - 0.5) + ' ' + f(q[1] - 0.2) + ' ' + f(q[0]) + ' ' + f(q[1] - 0.7) + 'Z' + circ(q[0] - 0.42, q[1] - 0.95, 0.17) + circ(q[0] + 0.42, q[1] - 0.95, 0.17) + circ(q[0], q[1] - 1.25, 0.17); });
      p.fill(d, I.ink);
    }

    /* ---------- parts of a head (drawn looking to the right; a figure looking left is mirrored whole) ---------- */
    function eye(p, x, y, w, o) {
      o = o || {}; var I = p.I, h = w / 2, lk = o.look || 0, open = o.open === undefined ? 1 : o.open, ir = (o.iris || 0.56) * (o.far ? 0.88 : 1);
      var lid = [[x - h, y + 0.16, 1], [x - h * 0.3, y - 0.6 * open], [x + h * 0.45, y - 0.52 * open], [x + h, y + 0.08, 1], [x + h * 0.3, y + 0.56 * open], [x - h * 0.45, y + 0.54 * open]];
      p.fill(sm(lid, true), I.paper);
      p.raw('<g clip-path="url(#' + p.clip(sm(lid, true)) + ')">' + P(I, circ(x + lk, y - 0.04, ir), { f: I.ink }) + '</g>');
      p.fill(circ(x + lk + 0.18, y - 0.22, 0.14), I.paper);
      p.line(sm([[x - h - 0.12, y + 0.22], [x - h * 0.3, y - 0.64 * open], [x + h * 0.45, y - 0.56 * open], [x + h + 0.14, y + 0.12]]), o.lid || 0.42);
      p.line(sm([[x - h * 0.55, y + 0.62 * open], [x, y + 0.74 * open], [x + h * 0.65, y + 0.5 * open]]), 0.13);
      if (o.crease !== false) p.line(sm([[x - h * 0.6, y - 0.95 * open], [x, y - 1.12 * open], [x + h * 0.6, y - 0.95 * open]]), 0.12);
    }
    function brow(p, x0, y0, x1, y1, lift, w) { p.line('M' + f(x0) + ' ' + f(y0) + 'Q' + f((x0 + x1) / 2) + ' ' + f(Math.min(y0, y1) - lift) + ' ' + f(x1) + ' ' + f(y1), w || 0.5); }
    /* the face, three-quarter to the right. o: dy moves it, w its width, chin how far the chin reaches, young (no lines), skin */
    function face(p, o) {
      var dy = o.dy || 0, s = o.w || 1, ch = o.chin || 19.4;
      var pts = [[-4.3 * s, 8.3 + dy, 1], [-4.72 * s, 11.4 + dy], [-4.5 * s, 14.2 + dy], [-3.45 * s, 16.6 + dy], [-1.3 * s, ch - 0.45 + dy], [0.6 * s, ch + dy], [2.3 * s, ch - 0.7 + dy], [3.55 * s, 16.5 + dy], [4.22 * s, 14.2 + dy], [4.0 * s, 12.7 + dy], [4.22 * s, 11.2 + dy], [3.9 * s, 8.3 + dy, 1]];
      p.shape(sm(pts, true), o.skin || p.I.paper, 0.42);
      return pts;
    }
    function features(p, o) {
      var dy = o.dy || 0, I = p.I;
      eye(p, -1.55, 12.9 + dy, o.ew || 2.4, { look: o.look === undefined ? 0.28 : o.look, open: o.open, iris: o.iris });
      eye(p, 2.5, 12.85 + dy, (o.ew || 2.4) * 0.76, { look: (o.look === undefined ? 0.28 : o.look) * 0.8, far: true, open: o.open, iris: o.iris });
      brow(p, -3.15, 11.6 + dy, -0.35, 11.5 + dy, o.arch || 0.55, o.bw || 0.58); brow(p, 1.65, 11.45 + dy, 3.7, 11.62 + dy, (o.arch || 0.55) * 0.75, (o.bw || 0.58) * 0.92);
      /* the nose: one line down from the far brow, the tip, the wing */
      p.line(sm([[0.95, 11.9 + dy], [1.3, 13.6 + dy], [1.75, 14.95 + dy], [2.2, 15.5 + dy], [1.6, 15.9 + dy], [0.95, 15.85 + dy]]) + sm([[0.35, 15.45 + dy], [0.1, 15.8 + dy], [0.4, 16.02 + dy]]), 0.3);
      if (o.mouth !== false) {
        var my = (o.my || 17.35) + dy;
        p.fill(sm([[-0.55, my, 1], [0.4, my - 0.32], [1.2, my - 0.18], [2.0, my - 0.3], [2.5, my - 0.02, 1], [1.4, my + 0.52], [0.5, my + 0.48]], true), o.lips || I.red);
        p.line(sm([[-0.7, my + 0.02], [0.4, my - 0.08], [1.3, my + 0.06], [2.6, my - 0.06]]), 0.24);
        if (!o.young) p.line(sm([[-1.5, my - 1.1], [-1.1, my - 0.2], [-0.95, my + 0.4]]), 0.12);
      }
      if (o.cheek) p.line(sm([[-3.6, 14.4 + dy], [-3.0, 15.4 + dy], [-2.2, 15.9 + dy]]), 0.12);
    }
    /* a hand closed round an upright staff: x the staff, y the top of the fist */
    function fist(p, x, y, c) {
      /* the fingers wrap the staff toward the viewer: four knuckles on the right, the thumb over the top */
      var I = p.I, pts = [[x - 2.3, y + 0.6], [x - 0.4, y - 0.05], [x + 1.6, y + 0.15], [x + 2.45, y + 0.75], [x + 2.2, y + 1.3], [x + 2.6, y + 1.85], [x + 2.35, y + 2.45], [x + 2.6, y + 3.0], [x + 2.3, y + 3.6], [x + 1.6, y + 4.25], [x - 0.3, y + 4.4], [x - 2.2, y + 3.9], [x - 2.75, y + 2.2]];
      p.shape(sm(pts, true), c || I.paper);
      p.line(sm([[x - 0.2, y + 1.3], [x + 1.0, y + 1.25], [x + 2.25, y + 1.32]]) + sm([[x - 0.1, y + 2.4], [x + 1.1, y + 2.4], [x + 2.4, y + 2.45]]) + sm([[x - 0.2, y + 3.5], [x + 1.0, y + 3.55], [x + 2.2, y + 3.6]]), 0.15);
      p.line(sm([[x - 2.1, y + 0.7], [x - 0.6, y + 0.55], [x + 0.6, y + 0.85], [x + 1.3, y + 1.25]]), 0.22);   // the thumb over the fingers
      p.line(sm([[x - 2.5, y + 2.6], [x - 1.6, y + 3.4], [x - 0.6, y + 3.7]]), 0.12);
    }
    /* a hand laid flat on the chest, fingers to the left: x, y its middle */
    function palm(p, x, y, c) {
      var I = p.I, pts = [[x + 2.0, y - 1.0, 1], [x - 0.6, y - 1.45], [x - 2.6, y - 1.0], [x - 2.95, y - 0.2], [x - 2.7, y + 0.55], [x - 1.4, y + 1.2], [x + 0.6, y + 1.25], [x + 2.1, y + 1.0, 1]];
      p.shape(sm(pts, true), c || I.paper);
      p.line(sm([[x - 2.9, y - 0.3], [x - 1.2, y - 0.4], [x + 0.4, y - 0.55]]) + sm([[x - 2.6, y + 0.45], [x - 1.0, y + 0.35], [x + 0.6, y + 0.3]]), 0.14);
      p.line(sm([[x - 0.3, y - 1.4], [x - 1.4, y - 2.0], [x - 2.4, y - 2.05]]), 0.3);                 // the thumb up the chest
      p.line(sm([[x - 0.3, y - 1.4], [x - 1.35, y - 1.95], [x - 2.35, y - 2.0]]), 0.9, I.paper);
      p.line(sm([[x - 0.2, y - 1.55], [x - 1.4, y - 2.2], [x - 2.5, y - 2.2], [x - 2.7, y - 1.8], [x - 1.6, y - 1.55]]), 0.22);
    }
    /* a sleeve from the shoulder to a cuff: the arm hangs on the left (x0) side and the cuff sits at y1 */
    function sleeve(p, pts, c, pat, cuff, cc) {
      p.field(sm(pts, true), c, pat);
      if (cuff) p.shape(sm(cuff, true), cc || p.I.gold, 0.34);
    }

    /* ---------- the things they hold ---------- */
    var HOLD = {
      sword: function (p, x, top, grip) {
        var I = p.I;
        p.shape(poly2([[x, top], [x + 1.1, top + 2.3], [x + 1.1, grip - 0.05], [x - 1.1, grip - 0.05], [x - 1.1, top + 2.3]], true), I.paper, 0.36);
        p.line(seg(x, top + 2.1, x, grip - 0.4), 0.18);
        p.line(seg(x + 0.55, top + 3.4, x + 0.55, grip - 1.2), 0.1, I.ink, 0.6);
        p.shape(sm([[x - 3.6, grip, 1], [x + 3.6, grip, 1], [x + 3.95, grip + 0.9], [x + 3.6, grip + 1.8, 1], [x - 3.6, grip + 1.8, 1], [x - 3.95, grip + 0.9]], true), I.gold, 0.34);
        p.fill(circ(x - 3.6, grip + 0.9, 0.35) + circ(x + 3.6, grip + 0.9, 0.35), I.red);
        p.shape(poly2([[x - 0.85, grip + 1.8], [x + 0.85, grip + 1.8], [x + 0.85, grip + 7.4], [x - 0.85, grip + 7.4]], true), I.ink, 0.3);
        p.shape(circ(x, grip + 8.5, 1.2), I.gold, 0.34); p.fill(circ(x, grip + 8.5, 0.45), I.red);
        return grip + 2.1;
      },
      sceptre: function (p, x, top, grip) {
        var I = p.I, y = top + 6.2;
        p.shape(poly2([[x - 0.55, y], [x + 0.55, y], [x + 0.55, grip + 7.6], [x - 0.55, grip + 7.6]], true), I.gold, 0.3);
        p.line(seg(x - 0.55, y + 3, x + 0.55, y + 3.6) + seg(x - 0.55, y + 7, x + 0.55, y + 7.6) + seg(x - 0.55, y + 11, x + 0.55, y + 11.6) + seg(x - 0.55, y + 15, x + 0.55, y + 15.6), 0.14);
        /* a lily on a knop */
        p.shape(ell(x, y - 0.4, 1.4, 0.9), I.gold, 0.32);
        p.shape(sm([[x, top, 1], [x + 0.95, top + 2.2], [x + 0.55, top + 4.4], [x, top + 5.2, 1], [x - 0.55, top + 4.4], [x - 0.95, top + 2.2]], true), I.gold, 0.32);
        p.shape(sm([[x + 0.5, top + 4.9, 1], [x + 1.6, top + 3.2], [x + 3.0, top + 2.7], [x + 3.4, top + 3.9], [x + 2.4, top + 4.0], [x + 1.8, top + 4.8], [x + 1.5, top + 5.6, 1]], true), I.gold, 0.3);
        p.shape(sm(mv(mir([[0.5, top + 4.9, 1], [1.6, top + 3.2], [3.0, top + 2.7], [3.4, top + 3.9], [2.4, top + 4.0], [1.8, top + 4.8], [1.5, top + 5.6, 1]]), x, 0), true), I.gold, 0.3);
        p.shape(poly2([[x - 1.8, top + 5.2], [x + 1.8, top + 5.2], [x + 1.6, top + 6.0], [x - 1.6, top + 6.0]], true), I.red, 0.3);
        p.fill(circ(x, grip + 8.3, 0.95), I.gold); p.line(circ(x, grip + 8.3, 0.95), 0.3);
        return grip;
      },
      axe: function (p, x, top, grip) {
        var I = p.I;
        p.shape(poly2([[x - 0.6, top + 1.5], [x + 0.6, top + 1.5], [x + 0.6, grip + 8.2], [x - 0.6, grip + 8.2]], true), I.gold, 0.3);
        p.line(sm([[x - 0.2, top + 6], [x + 0.1, top + 11], [x - 0.15, top + 16]]) + sm([[x + 0.25, top + 13], [x, top + 18], [x + 0.2, top + 23]]), 0.1);
        /* the head: a broad bearded blade toward the figure, a short beak outward, a spike on top */
        p.shape(sm([[x + 0.6, top + 3.6, 1], [x + 2.4, top + 2.6], [x + 4.6, top + 1.4, 1], [x + 5.3, top + 4.2], [x + 5.2, top + 7.4], [x + 4.4, top + 10.4, 1], [x + 2.6, top + 8.3], [x + 0.6, top + 7.6, 1]], true), I.paper, 0.36);
        p.line(sm([[x + 4.1, top + 2.3], [x + 4.6, top + 5.6], [x + 3.9, top + 9.2]]), 0.14);
        p.line(sm([[x + 2.0, top + 4.4], [x + 2.3, top + 5.6], [x + 1.9, top + 6.7]]), 0.12);
        p.shape(poly2([[x - 0.6, top + 4.4], [x - 2.4, top + 5.3], [x - 0.6, top + 6.6]], true), I.paper, 0.32);
        p.shape(poly2([[x - 0.6, top + 1.6], [x, top - 0.6], [x + 0.6, top + 1.6]], true), I.paper, 0.3);
        p.shape(poly2([[x - 0.95, top + 3.3], [x + 0.95, top + 3.3], [x + 0.95, top + 7.9], [x - 0.95, top + 7.9]], true), I.ink, 0.3);
        p.fill(circ(x, top + 4.5, 0.28) + circ(x, top + 6.7, 0.28), I.gold);
        return grip;
      },
      pike: function (p, x, top, grip) {
        var I = p.I;
        p.shape(poly2([[x - 0.5, top + 6.5], [x + 0.5, top + 6.5], [x + 0.5, grip + 8.2], [x - 0.5, grip + 8.2]], true), I.gold, 0.28);
        p.line(sm([[x - 0.15, top + 12], [x + 0.12, top + 18], [x - 0.12, top + 24]]), 0.1);
        p.shape(sm([[x, top, 1], [x + 1.45, top + 3.4], [x + 0.75, top + 6.0, 1], [x - 0.75, top + 6.0, 1], [x - 1.45, top + 3.4]], true), I.paper, 0.34);
        p.line(seg(x, top + 0.9, x, top + 5.6), 0.14);
        p.shape(poly2([[x - 0.9, top + 6.0], [x + 0.9, top + 6.0], [x + 0.75, top + 7.0], [x - 0.75, top + 7.0]], true), I.gold, 0.28);
        /* a red tassel under the head */
        p.shape(sm([[x - 0.5, top + 7.0, 1], [x - 1.9, top + 8.6], [x - 2.3, top + 11.2], [x - 1.2, top + 10.4], [x - 0.5, top + 11.6], [x + 0.4, top + 10.4], [x + 1.6, top + 11.0], [x + 1.4, top + 8.6], [x + 0.5, top + 7.0, 1]], true), I.red, 0.3);
        p.line(sm([[x - 0.9, top + 8.2], [x - 1.4, top + 10.2]]) + sm([[x + 0.1, top + 8.2], [x - 0.1, top + 10.4]]) + sm([[x + 0.8, top + 8.2], [x + 1.0, top + 10.2]]), 0.12);
        return grip;
      },
      halberd: function (p, x, top, grip) {
        var I = p.I;
        p.shape(poly2([[x - 0.5, top + 4.5], [x + 0.5, top + 4.5], [x + 0.5, grip + 8.2], [x - 0.5, grip + 8.2]], true), I.gold, 0.28);
        p.line(sm([[x - 0.15, top + 12], [x + 0.12, top + 18], [x - 0.12, top + 24]]), 0.1);
        p.shape(poly2([[x - 0.55, top + 4.6], [x, top - 0.3], [x + 0.55, top + 4.6]], true), I.paper, 0.3);
        p.shape(sm([[x + 0.5, top + 4.3, 1], [x + 3.0, top + 3.6], [x + 4.7, top + 3.0, 1], [x + 4.3, top + 5.6], [x + 4.6, top + 8.4, 1], [x + 2.9, top + 7.7], [x + 0.5, top + 7.6, 1]], true), I.paper, 0.34);
        p.line(sm([[x + 3.9, top + 3.8], [x + 3.6, top + 5.7], [x + 3.9, top + 7.6]]), 0.13);
        p.shape(sm([[x - 0.5, top + 4.6, 1], [x - 2.2, top + 4.4], [x - 3.4, top + 3.0, 1], [x - 3.0, top + 5.0], [x - 1.5, top + 6.6], [x - 0.5, top + 7.2, 1]], true), I.paper, 0.32);
        p.shape(poly2([[x - 0.85, top + 7.6], [x + 0.85, top + 7.6], [x + 0.75, top + 9.0], [x - 0.75, top + 9.0]], true), I.red, 0.28);
        return grip;
      },
      leaf: function (p, x, top, grip) {
        var I = p.I, cx = x - 0.4;
        p.line(sm([[x + 0.2, grip + 7.8], [x, grip], [x - 0.2, top + 14], [cx, top + 9]]), 0.75, I.ink);
        p.line(sm([[x + 0.2, grip + 7.8], [x, grip], [x - 0.2, top + 14], [cx, top + 9]]), 0.35, I.gold);
        var L = [[cx, top + 0.2, 1], [cx + 2.0, top + 2.6], [cx + 2.8, top + 6.0], [cx + 2.3, top + 9.6], [cx + 0.9, top + 12.6], [cx, top + 14.2, 1], [cx - 1.2, top + 12.4], [cx - 2.6, top + 9.4], [cx - 3.0, top + 5.8], [cx - 2.2, top + 2.6]];
        p.shape(sm(L, true), I.gold, 0.36);
        var d = sm([[cx, top + 1.4], [cx + 0.1, top + 7], [cx, top + 13.4]]), i;
        for (i = 0; i < 5; i++) { var yy = top + 3.2 + i * 2.0; d += sm([[cx + 0.05, yy + 1.4], [cx + 1.1, yy + 0.4], [cx + 2.0 - Math.abs(i - 2) * 0.25, yy - 0.5]]) + sm([[cx, yy + 1.4], [cx - 1.2, yy + 0.4], [cx - 2.2 + Math.abs(i - 2) * 0.25, yy - 0.5]]); }
        p.line(d, 0.15);
        return grip;
      },
      arrow: function (p, x, top, grip) {
        var I = p.I;
        p.shape(poly2([[x - 0.4, top + 3.2], [x + 0.4, top + 3.2], [x + 0.4, grip + 8.4], [x - 0.4, grip + 8.4]], true), I.gold, 0.26);
        p.shape(poly2([[x, top], [x + 1.25, top + 3.6], [x, top + 3.0], [x - 1.25, top + 3.6]], true), I.paper, 0.3);
        /* the fletching under the hand, three feathers in red and paper */
        var y = grip + 4.2;
        p.shape(sm([[x - 0.35, y, 1], [x - 1.7, y + 0.8], [x - 1.8, y + 3.4, 1], [x - 0.35, y + 2.6, 1]], true), I.red, 0.26);
        p.shape(sm([[x + 0.35, y, 1], [x + 1.7, y + 0.8], [x + 1.8, y + 3.4, 1], [x + 0.35, y + 2.6, 1]], true), I.red, 0.26);
        return grip;
      },
      rose: function (p, x, top, grip) {
        var I = p.I, fy = top + 3.2;
        p.line(sm([[x + 0.3, grip + 5.2], [x, grip], [x - 0.6, top + 12], [x - 0.3, fy + 2.2]]), 0.7, I.ink);
        p.line(sm([[x + 0.3, grip + 5.2], [x, grip], [x - 0.6, top + 12], [x - 0.3, fy + 2.2]]), 0.3, I.gold);
        p.shape(sm([[x - 0.5, top + 11.2, 1], [x - 2.6, top + 9.6], [x - 3.6, top + 10.4], [x - 2.4, top + 11.8], [x - 0.6, top + 11.9, 1]], true), I.gold, 0.28);
        p.line(seg(x - 0.6, top + 11.5, x - 3.0, top + 10.4), 0.12);
        p.shape(sm([[x - 0.4, top + 14.6, 1], [x + 1.8, top + 13.0], [x + 3.0, top + 13.6], [x + 1.9, top + 15.0], [x - 0.3, top + 15.3, 1]], true), I.gold, 0.28);
        p.shape(circ(x - 0.3, fy, 2.65), I.red, 0.36);
        p.line(sm([[x - 2.2, fy - 0.2], [x - 1.2, fy - 1.6], [x + 0.4, fy - 1.5], [x + 1.3, fy - 0.3], [x + 0.6, fy + 1.1], [x - 0.9, fy + 1.0], [x - 1.2, fy - 0.2], [x - 0.3, fy - 0.8], [x + 0.3, fy + 0.1]]), 0.2);
        p.shape(sm([[x - 2.0, fy + 1.4, 1], [x - 0.3, fy + 2.4], [x + 1.4, fy + 1.4, 1], [x + 0.6, fy + 3.2], [x - 1.2, fy + 3.2]], true), I.gold, 0.26);
        return grip;
      },
      tulip: function (p, x, top, grip) {
        var I = p.I, fy = top + 2.6;
        p.line(sm([[x + 0.3, grip + 5.2], [x, grip], [x - 0.3, top + 10], [x, fy + 3.4]]), 0.7, I.ink);
        p.line(sm([[x + 0.3, grip + 5.2], [x, grip], [x - 0.3, top + 10], [x, fy + 3.4]]), 0.3, I.gold);
        p.shape(sm([[x - 0.3, top + 15.6, 1], [x - 2.0, top + 12.0], [x - 2.2, top + 8.6], [x - 1.0, top + 11.4], [x - 0.2, top + 13.8, 1]], true), I.gold, 0.26);
        p.shape(sm([[x - 2.5, fy - 1.6, 1], [x - 1.3, fy - 0.4], [x, fy - 2.4, 1], [x + 1.3, fy - 0.4], [x + 2.5, fy - 1.6, 1], [x + 2.4, fy + 1.6], [x, fy + 3.6], [x - 2.4, fy + 1.6]], true), I.blue, 0.34);
        p.line(sm([[x, fy - 2.2], [x + 0.3, fy + 0.6], [x, fy + 3.4]]) + sm([[x - 1.3, fy - 0.3], [x - 1.0, fy + 1.6], [x - 0.3, fy + 3.2]]), 0.14);
        return grip;
      },
      fan: function (p, x, top, grip) {
        var I = p.I, cx = x, cy = top + 11.6, R = 6.6, i, d = '', a0 = -Math.PI * 0.86, a1 = -Math.PI * 0.14, n = 9, pts = [[cx, cy]];
        for (i = 0; i <= 24; i++) { var a = a0 + (a1 - a0) * i / 24; pts.push([cx + Math.cos(a) * R, cy + Math.sin(a) * R]); }
        p.field(poly2(pts, true), I.red, P(I, (function () { var s = ''; for (var j = 1; j < n; j++) { var b = a0 + (a1 - a0) * j / n; s += seg(cx, cy, cx + Math.cos(b) * R, cy + Math.sin(b) * R); } return s; })(), { s: I.gold, w: 0.3 }) + P(I, (function () { var s = ''; for (var j = 0; j <= 24; j++) { var b = a0 + (a1 - a0) * j / 24; s += (j ? 'L' : 'M') + f(cx + Math.cos(b) * R * 0.8) + ' ' + f(cy + Math.sin(b) * R * 0.8); } return s; })(), { s: I.gold, w: 0.22 }), 0.36);
        for (i = 0; i <= n; i++) { var b = a0 + (a1 - a0) * i / n; d += circ(cx + Math.cos(b) * (R + 0.05), cy + Math.sin(b) * (R + 0.05), 0.32); }
        p.fill(d, I.gold);
        p.shape(poly2([[cx - 0.55, cy], [cx + 0.55, cy], [cx + 0.5, grip + 5], [cx - 0.5, grip + 5]], true), I.gold, 0.28);
        p.shape(circ(cx, cy, 0.7), I.gold, 0.28);
        return grip;
      },
      orb: function (p, x, top) {
        var I = p.I, cy = top + 6.2, r = 2.9;
        p.shape(poly2([[x - 0.45, cy - r - 2.8], [x + 0.45, cy - r - 2.8], [x + 0.45, cy - r - 1.9], [x + 1.4, cy - r - 1.9], [x + 1.4, cy - r - 1.1], [x + 0.45, cy - r - 1.1], [x + 0.45, cy - r + 0.2], [x - 0.45, cy - r + 0.2], [x - 0.45, cy - r - 1.1], [x - 1.4, cy - r - 1.1], [x - 1.4, cy - r - 1.9], [x - 0.45, cy - r - 1.9]], true), I.gold, 0.28);
        p.field(circ(x, cy, r), I.gold, P(I, 'M' + f(x - r) + ' ' + f(cy) + 'H' + f(x + r) + 'M' + f(x) + ' ' + f(cy) + 'V' + f(cy + r), { s: I.ink, w: 0.9 }) + P(I, 'M' + f(x - r) + ' ' + f(cy) + 'H' + f(x + r) + 'M' + f(x) + ' ' + f(cy) + 'V' + f(cy + r), { s: I.red, w: 0.45 }) + P(I, circ(x - 1.1, cy - 1.2, 0.5), { f: I.paper, o: 0.7 }), 0.36);
        return top + 8.6;
      }
    };

    /* ---------- the picture's frame and belt, and the two halves ---------- */
    function card(I, uid, half, defs, dir) {
      var id = uid, h = '<defs><clipPath id="' + id + 'c"><path d="M18.4 ' + f(FY + HB + 0.2) + 'V9.8Q18.4 8.4 19.8 8.4H48.2Q49.6 8.4 49.6 9.8V' + f(FY + HB + 0.2) + 'Z"/></clipPath>' + defs + '</defs>';
      h += '<g id="' + id + '" clip-path="url(#' + id + 'c)"><g transform="translate(' + FX + ' ' + FY + ')' + (dir < 0 ? ' scale(-1 1)' : '') + '">' + half + '</g></g>';
      h += '<use href="#' + id + '"' + (I.css ? '' : ' xlink:href="#' + id + '"') + ' transform="rotate(180 34 50)"/>';
      var y0 = FY + HB, y1 = 100 - y0, d = '', x;
      h += '<rect x="18.4" y="' + f(y0) + '" width="31.2" height="' + f(y1 - y0) + '"' + paint(I, { f: I.ink }) + '/>';
      h += '<rect x="18.4" y="' + f(y0 + 0.55) + '" width="31.2" height="' + f(y1 - y0 - 1.1) + '"' + paint(I, { f: I.gold }) + '/>';
      for (x = 20.0; x < 48.6; x += 2.9) d += lozenge(x + 1.45, 50, 0.85, 0.85);
      h += P(I, d, { f: I.red, s: I.ink, w: 0.18 });
      h += '<rect x="18.4" y="8.4" width="31.2" height="83.2" rx="1.4"' + paint(I, { s: I.ink, w: 0.48 }) + '/>';
      return h;
    }
    function pip(p, s, x, y, size) { p.fill(suitD(s, x, y, size || 7), p.I.k); }

    /* ---------- the king ---------- */
    function king(I, uid, s, o) {
      var p = new Pic(I, uid), K = I.ink, G = I.gold, Wp = I.paper;
      var C1 = I[o.mantle], C2 = I[o.tunic];
      /* mantle, both sides */
      var mL = [[-16.2, 24.2, 1], [-10, 22.4], [-4.9, 21.2, 1], [-2.3, 24.6, 1], [-6.9, 40, 1], [-16.2, 40, 1]];
      p.field(sm(mL, true) + sm(mir(mL), true), C1, PAT(I, o.mantlePat, o.mantlePatC && I[o.mantlePatC]));
      /* tunic between the trims */
      var tu = [[-2.3, 24.6, 1], [2.3, 24.6, 1], [6.9, 40, 1], [-6.9, 40, 1]];
      p.field(sm(tu, true), C2, PAT(I, o.tunicPat, o.tunicPatC && I[o.tunicPatC]));
      /* gold trims down the front, with studs */
      var trL = [[-4.9, 21.2, 1], [-2.3, 24.6, 1], [-6.9, 40, 1], [-9.3, 40, 1], [-4.75, 24.9, 1], [-6.6, 21.6, 1]];
      p.shape(sm(trL, true) + sm(mir(trL), true), G);
      var d = '', i; for (i = 0; i < 6; i++) { var ty = 26.4 + i * 2.5, txx = 3.55 + (ty - 24.6) * 0.3 + 0.45; d += circ(-txx, ty, 0.36) + circ(txx, ty, 0.36); } p.fill(d, K);
      /* the arm that does not hold: a hand on the trim (or the orb) */
      sleeve(p, [[15.8, 26.4, 1], [11.2, 26.6], [8.0, 28.4], [6.6, 30.8, 1], [9.6, 33.4, 1], [15.8, 32.6, 1]], C1, PAT(I, o.mantlePat, o.mantlePatC && I[o.mantlePatC]), [[6.1, 30.4, 1], [7.4, 29.4, 1], [10.6, 32.6, 1], [9.6, 34.0, 1]], G);
      palm(p, 4.6, 31.6);
      /* ermine cape over the shoulders */
      var er = [[-16.2, 21.4, 1], [-9.5, 20.0], [-4.6, 19.6, 1], [0, 23.4, 1], [4.6, 19.6, 1], [9.5, 20.0], [16.2, 21.4, 1], [16.2, 27.4, 1], [11.4, 26.5], [6.6, 27.2], [2.6, 28.6], [0, 30.2, 1], [-2.6, 28.6], [-6.6, 27.2], [-11.4, 26.5], [-16.2, 27.4, 1]];
      ermine(p, sm(er, true), [[-13.2, 23.6], [-9.6, 22.6], [-6.2, 24.1], [-11.4, 25.3], [-3.4, 26.0], [-14.6, 26.0], [-7.8, 26.0], [13.2, 23.6], [9.6, 22.6], [6.2, 24.1], [11.4, 25.3], [3.4, 26.0], [14.6, 26.0], [7.8, 26.0], [0, 27.6]]);
      /* hair behind the face */
      var hc = I[o.hair] || K, hl = o.hair === 'ink' ? Wp : K;
      var hairL = [[-4.6, 8.6, 1], [-6.5, 9.8], [-7.3, 12.6], [-7.2, 15.6], [-7.9, 18.2], [-8.6, 20.2], [-6.9, 21.2], [-5.0, 20.2], [-4.4, 17.0], [-4.3, 12, 1]];
      var hairR = [[4.2, 8.6, 1], [5.6, 9.9], [6.1, 12.8], [6.0, 15.6], [6.6, 18.0], [7.0, 19.8], [5.6, 20.6], [4.3, 19.4], [4.0, 16], [4.0, 12, 1]];
      p.shape(sm(hairL, true) + sm(hairR, true), hc);
      p.line(sm([[-5.6, 10.2], [-6.2, 13], [-6.0, 16], [-6.6, 18.6], [-7.0, 20.2]]) + sm([[-5.0, 12], [-5.2, 15], [-5.6, 18], [-5.8, 20]]) + sm([[5.0, 10.6], [5.2, 13.4], [5.1, 16], [5.6, 18.4], [5.7, 19.8]]), 0.16, hl);
      face(p, {});
      /* the beard: long and pointed, round and curled, forked, or short */
      var bc = I[o.beardC] || K, bl = o.beardC === 'ink' ? Wp : K, beard;
      if (o.beard === 'long') beard = [[-4.7, 13.6, 1], [-5.1, 16.4], [-4.5, 19.6], [-2.6, 22.6], [0.6, 25.0, 1], [3.0, 22.4], [4.3, 19.4], [4.5, 15.4, 1], [3.5, 16.2], [2.9, 17.6], [1.9, 18.3], [0.8, 18.5], [-0.6, 18.3], [-2.2, 17.6], [-3.4, 16.0]];
      else if (o.beard === 'round') beard = [[-4.7, 13.6, 1], [-5.3, 16.6], [-4.8, 19.4], [-3.0, 21.4], [-0.6, 22.3], [1.8, 21.9], [3.6, 20.2], [4.5, 17.8], [4.5, 15.4, 1], [3.5, 16.2], [2.9, 17.6], [1.9, 18.3], [0.8, 18.5], [-0.6, 18.3], [-2.2, 17.6], [-3.4, 16.0]];
      else if (o.beard === 'fork') beard = [[-4.7, 13.6, 1], [-5.1, 16.8], [-4.2, 20.0], [-2.4, 23.4], [-0.9, 25.6, 1], [-0.2, 23.2], [0.6, 22.4, 1], [1.4, 23.6], [2.6, 25.4, 1], [3.1, 22.4], [4.3, 19.4], [4.5, 15.4, 1], [3.5, 16.2], [2.9, 17.6], [1.9, 18.3], [0.8, 18.5], [-0.6, 18.3], [-2.2, 17.6], [-3.4, 16.0]];
      else beard = [[-4.5, 14.8, 1], [-4.6, 17.0], [-3.4, 19.4], [-1.0, 20.6], [1.4, 20.4], [3.3, 19.0], [4.3, 16.4, 1], [3.5, 16.6], [2.9, 17.6], [1.9, 18.3], [0.8, 18.5], [-0.6, 18.3], [-2.2, 17.6], [-3.4, 16.4]];
      p.shape(sm(beard, true), bc);
      if (o.beard === 'round') p.line(sm([[-4.0, 17.6], [-3.3, 18.6], [-3.8, 19.6]]) + sm([[-2.2, 19.0], [-1.4, 20.0], [-2.0, 21.0]]) + sm([[0.0, 19.6], [0.8, 20.5], [0.2, 21.5]]) + sm([[2.0, 19.2], [2.8, 20.1], [2.2, 20.9]]) + sm([[3.6, 17.6], [4.0, 18.6], [3.5, 19.4]]), 0.16, bl);
      else if (o.beard === 'short') p.line(sm([[-3.6, 17.6], [-2.6, 19.2], [-1.2, 19.9]]) + sm([[3.4, 17.6], [2.6, 18.9], [1.4, 19.6]]), 0.16, bl);
      else p.line(sm([[-3.9, 17.2], [-3.2, 20.2], [-1.4, 22.6]]) + sm([[-2.2, 18.8], [-1.4, 21.2], [0.0, 23.2]]) + sm([[3.6, 17.6], [2.9, 20.6], [1.6, 22.6]]) + sm([[0.6, 19.4], [0.6, 21.6]]) + sm([[2.2, 19.2], [1.8, 21.2], [1.2, 22.6]]), 0.16, bl);
      var mo = [[1.1, 16.25, 1], [-0.6, 16.5], [-2.4, 17.3], [-3.5, 17.2], [-3.9, 16.5, 1], [-3.0, 17.9], [-1.4, 18.0], [0.4, 17.4], [1.1, 17.3, 1], [1.9, 17.4], [3.0, 17.7], [3.9, 17.1], [4.0, 16.4, 1], [3.3, 17.0], [2.4, 16.9], [1.6, 16.4]];
      p.shape(sm(mo, true), bc, 0.3);
      p.fill(sm([[0.2, 18.05], [1.0, 18.35], [1.9, 18.0], [1.0, 18.75]], true), I.red);
      features(p, { mouth: false, arch: 0.6 });
      p.line(seg(-4.0, 9.4, -3.2, 9.4) + seg(-4.1, 10.0, -3.5, 10.0), 0.13);
      /* the crown */
      var cr = [[-5.4, 8.9, 1], [-6.4, 3.6, 1], [-3.5, 6.0, 1], [-2.4, 2.6, 1], [0, 5.4, 1], [2.4, 2.6, 1], [3.5, 6.0, 1], [6.4, 3.6, 1], [5.4, 8.9, 1]];
      p.shape(sm(cr, true), G);
      p.shape('M-5.65 6.9H5.65V8.95H-5.65Z', G);
      p.line(seg(-5.4, 7.35, 5.4, 7.35) + seg(-5.4, 8.5, 5.4, 8.5), 0.12);
      p.fill(lozenge(-2.9, 7.92, 0.62, 0.62) + lozenge(2.9, 7.92, 0.62, 0.62), I.red); p.fill(lozenge(0, 7.92, 0.62, 0.62), I.blue);
      p.shape(circ(-6.4, 3.2, 0.62) + circ(-2.4, 2.2, 0.62) + circ(2.4, 2.2, 0.62) + circ(6.4, 3.2, 0.62), Wp, 0.3);
      p.fill(lozenge(0, 4.6, 0.42, 0.62), I.red);
      /* the left arm and what it holds */
      sleeve(p, [[-16.2, 26.2, 1], [-10.4, 26.4, 1], [-9.6, 31.6, 1], [-16.2, 32.2, 1]], C2, PAT(I, o.tunicPat, o.tunicPatC && I[o.tunicPatC]), [[-15.9, 30.6, 1], [-9.8, 30.4, 1], [-9.6, 32.2, 1], [-15.9, 32.4, 1]], G);
      if (o.hold === 'orb') { HOLD.orb(p, -12.2, 17.6); fist(p, -12.2, 26.2); }
      else { HOLD[o.hold](p, -12.5, o.top || 2.0, 28.3); fist(p, -12.5, 30.6); }
      pip(p, s, o.pipX || 11.3, 6.1, 7.4);
      return card(I, uid, p.html(), p.defs, o.dir);
    }

    /* ---------- the queen ---------- */
    function queen(I, uid, s, o) {
      var p = new Pic(I, uid), K = I.ink, G = I.gold, Wp = I.paper, C1 = I[o.gown], C2 = I[o.bodice], d, i;
      /* the veil, behind everything of the head */
      var veil = [[-5.6, 6.4, 1], [-8.6, 9.6], [-10.2, 15.0], [-11.0, 21.0], [-12.6, 25.6, 1], [-6.0, 24.4, 1], [6.0, 24.4, 1], [12.4, 25.4, 1], [10.6, 20.4], [9.6, 14.6], [8.2, 9.4], [5.4, 6.4, 1]];
      p.field(sm(veil, true), Wp, P(I, sm([[-8.4, 11], [-9.4, 16], [-10.0, 21], [-11.2, 24.6]]) + sm([[-7.2, 12], [-8.0, 17], [-8.6, 22.4]]) + sm([[7.4, 11], [8.4, 16], [9.0, 21], [10.4, 24.6]]) + sm([[6.4, 12.6], [7.0, 17], [7.6, 22.4]]), { s: K, w: 0.14 }));
      /* the gown: shoulders and the sleeves' tops */
      var gw = [[-16.2, 26.0, 1], [-11.0, 23.6], [-5.6, 22.2, 1], [0, 21.6, 1], [5.6, 22.2, 1], [11.0, 23.6], [16.2, 26.0, 1], [16.2, 40, 1], [-16.2, 40, 1]];
      p.field(sm(gw, true), C1, PAT(I, o.gownPat, o.gownPatC && I[o.gownPatC]));
      /* the bodice: a panel down the front, gold-edged */
      var bd = [[-5.2, 23.0, 1], [5.2, 23.0, 1], [3.6, 40, 1], [-3.6, 40, 1]];
      p.field(sm(bd, true), C2, PAT(I, o.bodicePat, o.bodicePatC && I[o.bodicePatC]));
      p.line(sm([[-5.2, 23.0], [-4.4, 31.4], [-3.6, 40]]) + sm([[5.2, 23.0], [4.4, 31.4], [3.6, 40]]), 0.9, G);
      p.line(sm([[-5.6, 23.0], [-4.85, 31.4], [-4.1, 40]]) + sm([[-4.8, 23.0], [-3.95, 31.4], [-3.1, 40]]) + sm([[5.6, 23.0], [4.85, 31.4], [4.1, 40]]) + sm([[4.8, 23.0], [3.95, 31.4], [3.1, 40]]), 0.16);
      /* the hand at rest on the bodice */
      sleeve(p, [[16.2, 27.4, 1], [11.4, 27.6], [8.2, 29.6], [6.6, 32.2, 1], [9.8, 34.6, 1], [16.2, 33.6, 1]], C1, PAT(I, o.gownPat, o.gownPatC && I[o.gownPatC]), [[6.2, 31.8, 1], [7.4, 30.8, 1], [10.6, 33.8, 1], [9.6, 35.2, 1]], G);
      palm(p, 4.4, 33.0);
      /* the neckline: bare shoulders above it, a gold necklace with a pendant */
      var nk = [[-8.6, 23.2, 1], [-4.4, 21.0], [-1.8, 19.4, 1], [2.0, 19.4, 1], [4.6, 21.0], [8.6, 23.2, 1], [5.0, 24.6], [0.2, 26.4], [-4.8, 24.6]];
      p.shape(sm(nk, true), Wp, 0.4);
      p.line(sm([[-1.5, 19.6], [-1.6, 21.0], [-1.2, 22.0]]), 0.14);
      d = ''; for (i = 0; i <= 12; i++) { var t = i / 12, nx = -5.4 + t * 10.8, ny = 22.9 + Math.sin(t * Math.PI) * 1.9; d += circ(nx, ny, 0.36); }
      p.shape(d, G, 0.2);
      p.shape(lozenge(0.0, 25.8, 0.9, 1.25), I[o.jewel || 'red'], 0.26);
      /* hair, gathered under the veil, waved */
      var hc = I[o.hair] || K, hl = o.hair === 'ink' ? Wp : K;
      var hL = [[-3.8, 8.0, 1], [-6.0, 9.2], [-6.9, 12.2], [-6.5, 15.4], [-7.2, 18.0], [-6.2, 20.0], [-4.6, 19.6], [-4.0, 16.8], [-4.4, 13.6], [-4.1, 10.6, 1]];
      var hR = [[3.6, 8.0, 1], [5.6, 9.4], [6.2, 12.2], [5.8, 15.0], [6.3, 17.6], [5.4, 19.2], [4.1, 18.6], [3.8, 16.2], [4.0, 13.6], [3.9, 10.6, 1]];
      p.shape(sm(hL, true) + sm(hR, true), hc);
      p.line(sm([[-5.0, 10.0], [-5.8, 12.4], [-5.3, 15.0], [-6.0, 17.6]]) + sm([[-4.6, 12.0], [-5.0, 14.4], [-4.8, 16.8], [-5.4, 18.8]]) + sm([[4.6, 10.4], [5.2, 12.6], [4.8, 15.0], [5.4, 17.2]]), 0.16, hl);
      var fp = face(p, { w: 0.93, dy: 0.4, chin: 18.8 });
      /* the hair over the brow, parted */
      p.shape(sm([[-4.1, 8.6, 1], [-3.6, 10.9], [-2.4, 11.3], [-0.6, 10.0], [0.2, 9.2, 1], [1.2, 10.0], [2.8, 11.0], [3.7, 10.6], [3.7, 8.6, 1]], true), hc, 0.32);
      p.line(sm([[-0.4, 9.4], [-1.6, 10.3], [-3.0, 10.6]]) + sm([[0.8, 9.6], [2.0, 10.4], [3.2, 10.4]]), 0.13, hl);
      features(p, { dy: 0.45, ew: 2.35, my: 17.2, arch: 0.7, bw: 0.42, young: true, look: 0.3 });
      /* the coronet */
      var cr = [[-4.6, 8.9, 1], [-4.9, 5.4, 1], [-3.2, 6.6, 1], [-1.6, 4.0, 1], [0, 6.0, 1], [1.6, 4.0, 1], [3.2, 6.6, 1], [4.9, 5.4, 1], [4.6, 8.9, 1]];
      p.shape(sm(cr, true), G, 0.34);
      p.shape('M-4.85 7.4H4.85V9.05H-4.85Z', G, 0.34);
      p.fill(circ(-2.4, 8.22, 0.42) + circ(2.4, 8.22, 0.42), I.red); p.fill(circ(0, 8.22, 0.48), I.blue);
      p.shape(circ(-4.9, 4.9, 0.5) + circ(-1.6, 3.5, 0.5) + circ(1.6, 3.5, 0.5) + circ(4.9, 4.9, 0.5), Wp, 0.26);
      p.fill(lozenge(0, 5.0, 0.36, 0.55), I.red);
      /* the left arm, raised to hold the flower (or the sceptre, or the fan) */
      sleeve(p, [[-16.2, 27.0, 1], [-10.6, 27.0, 1], [-9.6, 32.0, 1], [-16.2, 32.6, 1]], C2, PAT(I, o.bodicePat, o.bodicePatC && I[o.bodicePatC]), [[-15.9, 31.0, 1], [-9.8, 30.8, 1], [-9.6, 32.6, 1], [-15.9, 32.8, 1]], G);
      HOLD[o.hold](p, -12.4, o.top || 6.4, 28.6);
      fist(p, -12.4, 30.9);
      pip(p, s, o.pipX || 11.4, 6.1, 7.2);
      return card(I, uid, p.html(), p.defs, o.dir);
    }

    /* ---------- the jack ---------- */
    function jack(I, uid, s, o) {
      var p = new Pic(I, uid), K = I.ink, G = I.gold, Wp = I.paper, C1 = I[o.coat], C2 = I[o.vest], d, i;
      /* the coat: shoulders and sleeves */
      var ct = [[-16.2, 25.0, 1], [-10.8, 22.6], [-5.2, 21.6, 1], [5.2, 21.6, 1], [10.8, 22.6], [16.2, 25.0, 1], [16.2, 40, 1], [-16.2, 40, 1]];
      p.field(sm(ct, true), C1, PAT(I, o.coatPat, o.coatPatC && I[o.coatPatC]));
      /* the doublet down the middle, buttoned */
      var vs = [[-4.6, 23.0, 1], [4.6, 23.0, 1], [5.8, 40, 1], [-5.8, 40, 1]];
      p.field(sm(vs, true), C2, PAT(I, o.vestPat, o.vestPatC && I[o.vestPatC]));
      p.line(seg(0, 24, 0, 40), 0.3);
      d = ''; for (i = 0; i < 6; i++) d += circ(0, 26.2 + i * 2.5, 0.42); p.shape(d, G, 0.2);
      /* the hand on the belt of the doublet */
      sleeve(p, [[16.2, 26.6, 1], [11.4, 27.0], [8.4, 29.4], [7.0, 32.0, 1], [10.0, 34.4, 1], [16.2, 33.4, 1]], C1, PAT(I, o.coatPat, o.coatPatC && I[o.coatPatC]), [[6.6, 31.6, 1], [7.8, 30.6, 1], [11.0, 33.6, 1], [10.0, 35.0, 1]], G);
      palm(p, 4.9, 33.0);
      /* the collar: a wide flat collar with a scalloped edge */
      var cl = [[-9.6, 21.4, 1], [-4.6, 19.6], [0, 20.6, 1], [4.6, 19.6], [9.6, 21.4, 1], [8.4, 23.4], [6.0, 24.6], [3.0, 24.4], [0, 25.6, 1], [-3.0, 24.4], [-6.0, 24.6], [-8.4, 23.4]];
      p.shape(sm(cl, true), Wp, 0.38);
      d = ''; for (i = 0; i < 7; i++) { var a = -8.2 + i * 2.7; d += circ(a, 22.9 + Math.abs(a) * -0.06 + (Math.abs(a) < 2 ? 1.0 : 0.4), 0.34); }
      p.fill(d, I[o.collarDots || 'red']);
      p.line(sm([[-8.2, 22.2], [-4.6, 21.0], [0, 22.0], [4.6, 21.0], [8.2, 22.2]]), 0.14);
      /* hair: a bob of curls to the jaw */
      var hc = I[o.hair] || K, hl = o.hair === 'ink' ? Wp : K;
      var hb = [[-4.4, 8.4, 1], [-6.2, 9.6], [-6.9, 12.2], [-7.2, 15.0], [-6.6, 17.6], [-7.4, 19.0], [-5.8, 19.6], [-4.5, 18.6], [-4.4, 16.6], [-4.2, 12, 1], [4.0, 12, 1], [4.2, 16.4], [4.6, 18.2], [5.8, 18.8], [6.6, 17.6], [6.0, 15.4], [6.2, 12.4], [5.6, 9.8], [3.8, 8.4, 1]];
      p.shape(sm(hb, true), hc);
      d = ''; [[-6.4, 11.6], [-6.6, 14.2], [-6.4, 16.8], [-6.2, 18.8], [5.6, 11.8], [5.6, 14.4], [5.6, 17.0]].forEach(function (q) { d += 'M' + f(q[0] - 0.6) + ' ' + f(q[1] - 0.5) + 'Q' + f(q[0] + 0.5) + ' ' + f(q[1] - 0.7) + ' ' + f(q[0] + 0.4) + ' ' + f(q[1] + 0.3) + 'Q' + f(q[0] + 0.2) + ' ' + f(q[1] + 0.8) + ' ' + f(q[0] - 0.5) + ' ' + f(q[1] + 0.6); });
      p.line(d, 0.16, hl);
      face(p, { w: 0.95, dy: 0.6, chin: 18.9 });
      features(p, { dy: 0.6, ew: 2.3, my: 17.15, arch: 0.5, bw: 0.48, young: true, look: 0.32 });
      if (o.tache) p.shape(sm([[1.0, 16.75, 1], [-0.6, 16.95], [-1.9, 17.5], [-2.3, 17.1, 1], [-1.4, 17.85], [0.4, 17.7], [1.0, 17.55, 1], [1.8, 17.6], [3.0, 17.75], [3.3, 17.1, 1], [2.7, 17.25], [1.6, 16.8]], true), I[o.hair] || K, 0.24);
      /* the cap: a soft crown over a turned-up brim, and a feather */
      var cap = [[-6.2, 9.0, 1], [-7.0, 6.2], [-5.6, 3.6], [-2.0, 2.4], [2.6, 2.6], [6.2, 4.0], [7.2, 6.6], [6.2, 9.0, 1]];
      p.field(sm(cap, true), I[o.capC || 'red'], PAT(I, o.capPat || null), 0.38);
      p.line(sm([[-4.6, 7.6], [-4.2, 4.6], [-2.2, 3.2]]) + sm([[3.4, 7.4], [4.6, 5.0], [3.6, 3.4]]), 0.14);
      p.shape(sm([[-6.6, 8.4, 1], [6.6, 8.4, 1], [6.9, 9.4], [6.6, 10.4, 1], [-6.6, 10.4, 1], [-6.9, 9.4]], true), I[o.brimC || 'gold'], 0.36);
      p.line(seg(-6.4, 9.4, 6.4, 9.4), 0.12);
      d = ''; for (i = 0; i < 6; i++) d += lozenge(-5.2 + i * 2.08, 9.4, 0.45, 0.55); p.fill(d, I[o.brimDots || 'red']);
      if (o.feather) {
        var fc = I[o.feather], fe = [[5.4, 4.2, 1], [8.2, 1.2], [11.6, -0.6], [14.2, -0.4, 1], [12.0, 1.2], [10.0, 3.2], [8.0, 5.4], [6.4, 6.8, 1]];
        p.shape(sm(fe, true), fc, 0.32);
        d = ''; for (i = 0; i < 5; i++) { var t2 = 0.18 + i * 0.15, fx = 6.0 + t2 * 7.6, fy = 5.5 - t2 * 5.8; d += sm([[fx, fy], [fx + 0.5, fy + 0.45], [fx + 0.7, fy + 1.0]]) + sm([[fx, fy], [fx - 0.25, fy - 0.55], [fx - 0.1, fy - 1.05]]); }
        p.raw('<g clip-path="url(#' + p.clip(sm(fe, true)) + ')">' + P(I, d, { s: o.feather === 'ink' ? Wp : K, w: 0.11, cap: 'round' }) + '</g>');
        p.line(sm([[6.0, 5.6], [9.0, 2.8], [13.6, -0.3]]), 0.14, o.feather === 'ink' ? Wp : K);
      }
      /* the left arm and what it holds */
      sleeve(p, [[-16.2, 26.6, 1], [-10.6, 26.6, 1], [-9.6, 31.8, 1], [-16.2, 32.4, 1]], C1, PAT(I, o.coatPat, o.coatPatC && I[o.coatPatC]), [[-15.9, 30.8, 1], [-9.8, 30.6, 1], [-9.6, 32.4, 1], [-15.9, 32.6, 1]], G);
      HOLD[o.hold](p, -12.5, o.top || 0.6, 28.6);
      fist(p, -12.5, 30.8);
      pip(p, s, o.pipX || -9.6, o.pipY || 2.8, 6.2);
      return card(I, uid, p.html(), p.defs, o.dir);
    }

    /* ---------- the joker: a jester, double-ended like the courts ---------- */
    function jester(I, uid, o) {
      var p = new Pic(I, uid), K = I.ink, G = I.gold, Wp = I.paper, A = I[o.a], B = I[o.b], d, i;
      /* motley: the body in halves of two colours */
      p.field(sm([[-16.2, 25.4, 1], [-9.0, 22.4], [0, 21.8, 1], [0, 40, 1], [-16.2, 40, 1]], true), A, null);
      p.field(sm([[0, 21.8, 1], [9.0, 22.4], [16.2, 25.4, 1], [16.2, 40, 1], [0, 40, 1]], true), B, null);
      d = ''; for (i = 0; i < 6; i++) d += lozenge(i % 2 ? -5.5 : -10.5, 26 + i * 2.6, 1.2, 1.3) + lozenge(i % 2 ? 10.5 : 5.5, 26 + i * 2.6, 1.2, 1.3);
      p.shape(d, G, 0.24);
      /* the collar of points with bells */
      var pts = [[-11.2, 21.2, 1]], n = 9;
      for (i = 0; i <= n; i++) { var x = -11.2 + 22.4 * i / n; pts.push([x, 20.4 + (i % 2 ? 6.0 - Math.abs(x) * 0.12 : 0), 1]); }
      pts.push([11.2, 21.2, 1], [6.0, 19.2], [-6.0, 19.2]);
      p.shape(sm(pts, true), Wp, 0.36);
      d = ''; for (i = 1; i <= n; i += 2) { var bx = -11.2 + 22.4 * i / n; d += circ(bx, 20.4 + 6.0 - Math.abs(bx) * 0.12 + 0.7, 0.72); }
      p.shape(d, G, 0.28);
      /* the hand on the chest */
      sleeve(p, [[16.2, 27.4, 1], [11.4, 27.6], [8.2, 29.6], [6.6, 32.2, 1], [9.8, 34.6, 1], [16.2, 33.6, 1]], B, null, [[6.2, 31.8, 1], [7.4, 30.8, 1], [10.6, 33.8, 1], [9.6, 35.2, 1]], G);
      palm(p, 4.4, 33.0);
      face(p, { w: 0.95, dy: 0.8, chin: 19.0 });
      features(p, { dy: 0.8, ew: 2.3, my: 17.0, arch: 0.9, bw: 0.45, young: true, look: 0.4 });
      p.line(sm([[-0.9, 17.55], [0.6, 18.1], [2.6, 17.55]]), 0.22);                    // the grin
      /* the hood and its three points with bells */
      var hood = [[-5.0, 18.6, 1], [-6.4, 14.4], [-6.2, 10.2], [-4.6, 8.4], [4.6, 8.4], [6.2, 10.2], [6.4, 14.4], [5.2, 18.4, 1], [4.3, 15.4], [4.4, 12.0], [3.9, 9.6], [-4.1, 9.6], [-4.6, 12.0], [-4.4, 15.4]];
      p.field(sm(hood, true), A, null, 0.38);
      p.field(sm([[-4.6, 8.6, 1], [-8.4, 6.4], [-12.2, 6.6], [-14.0, 9.4, 1], [-11.4, 8.6], [-8.4, 9.4], [-6.0, 10.4, 1]], true), B, null, 0.36);
      p.field(sm([[-2.0, 8.6, 1], [-2.4, 4.0], [-0.6, 0.6], [1.8, -0.6, 1], [1.0, 2.4], [1.6, 5.4], [2.2, 8.6, 1]], true), A === I.ink ? I.red : I.ink, null, 0.36);
      p.field(sm([[4.6, 8.6, 1], [8.4, 6.0], [12.0, 6.2], [14.0, 8.8, 1], [11.4, 8.4], [8.6, 9.4], [6.0, 10.6, 1]], true), B, null, 0.36);
      p.shape(sm([[-6.2, 8.2, 1], [6.2, 8.2, 1], [6.5, 9.2], [6.2, 10.2, 1], [-6.2, 10.2, 1], [-6.5, 9.2]], true), G, 0.34);
      p.shape(circ(-14.0, 9.9, 1.0) + circ(1.8, -0.4, 1.0) + circ(14.0, 9.3, 1.0), G, 0.3);
      /* the bauble: a stick with a small jester's head */
      sleeve(p, [[-16.2, 27.0, 1], [-10.6, 27.0, 1], [-9.6, 32.0, 1], [-16.2, 32.6, 1]], A, null, [[-15.9, 31.0, 1], [-9.8, 30.8, 1], [-9.6, 32.6, 1], [-15.9, 32.8, 1]], G);
      var bx2 = -12.4;
      p.shape(poly2([[bx2 - 0.5, 18.4], [bx2 + 0.5, 18.4], [bx2 + 0.5, 37.2], [bx2 - 0.5, 37.2]], true), G, 0.28);
      p.shape(sm([[bx2 - 2.6, 18.6, 1], [bx2 - 2.8, 15.6], [bx2 - 1.6, 13.6], [bx2 + 1.6, 13.6], [bx2 + 2.8, 15.6], [bx2 + 2.6, 18.6, 1], [bx2, 19.6]], true), Wp, 0.34);
      p.shape(sm([[bx2 - 2.4, 14.4, 1], [bx2 - 4.4, 11.2], [bx2 - 2.0, 9.8], [bx2, 12.6, 1], [bx2 + 2.0, 9.8], [bx2 + 4.4, 11.2], [bx2 + 2.4, 14.4, 1]], true), B, 0.32);
      p.shape(circ(bx2 - 4.5, 10.8, 0.62) + circ(bx2 + 4.5, 10.8, 0.62), G, 0.24);
      p.fill(circ(bx2 - 0.9, 16.2, 0.32) + circ(bx2 + 0.9, 16.2, 0.32), K);
      p.line(sm([[bx2 - 1.0, 17.6], [bx2, 18.2], [bx2 + 1.0, 17.6]]), 0.16);
      fist(p, bx2, 30.9);
      return card(I, uid, p.html(), p.defs, o.dir);
    }

    /* the twelve: who looks where, what they hold, the cut of their clothes */
    var DRAW = {
      KS: function (I, u, s) { return king(I, u, s, { dir: 1, hold: 'sword', top: 1.6, mantle: 'blue', mantlePat: 'lattice', tunic: 'red', tunicPat: 'stripes', hair: 'ink', beard: 'long', beardC: 'ink' }); },
      KH: function (I, u, s) { return king(I, u, s, { dir: -1, hold: 'sceptre', top: 1.2, mantle: 'red', mantlePat: 'quatre', tunic: 'blue', tunicPat: 'roundels', hair: 'gold', beard: 'round', beardC: 'gold' }); },
      KD: function (I, u, s) { return king(I, u, s, { dir: -1, hold: 'axe', top: 1.0, mantle: 'gold', mantlePat: 'lozenges', mantlePatC: 'red', tunic: 'blue', tunicPat: 'stripes', hair: 'paper', beard: 'fork', beardC: 'paper' }); },
      KC: function (I, u, s) { return king(I, u, s, { dir: 1, hold: 'orb', mantle: 'red', mantlePat: 'chevrons', tunic: 'gold', tunicPat: 'hatch', hair: 'ink', beard: 'short', beardC: 'ink' }); },
      QS: function (I, u, s) { return queen(I, u, s, { dir: 1, hold: 'sceptre', top: 1.0, gown: 'blue', gownPat: 'quatre', bodice: 'red', bodicePat: 'stripes', hair: 'ink', jewel: 'blue' }); },
      QH: function (I, u, s) { return queen(I, u, s, { dir: -1, hold: 'rose', top: 8.0, gown: 'red', gownPat: 'roundels', bodice: 'gold', bodicePat: 'hatch', hair: 'gold', jewel: 'red' }); },
      QD: function (I, u, s) { return queen(I, u, s, { dir: -1, hold: 'fan', top: 8.4, gown: 'gold', gownPat: 'lozenges', gownPatC: 'blue', bodice: 'red', bodicePat: 'quatre', hair: 'red', jewel: 'blue' }); },
      QC: function (I, u, s) { return queen(I, u, s, { dir: 1, hold: 'tulip', top: 8.6, gown: 'red', gownPat: 'chevrons', bodice: 'blue', bodicePat: 'roundels', hair: 'ink', jewel: 'red' }); },
      JS: function (I, u, s) { return jack(I, u, s, { dir: 1, hold: 'pike', top: 0.4, coat: 'blue', coatPat: 'lattice', vest: 'gold', vestPat: 'hatch', hair: 'gold', capC: 'red', feather: 'paper', pipX: 11.4, pipY: 14.4 }); },
      JH: function (I, u, s) { return jack(I, u, s, { dir: -1, hold: 'leaf', top: 4.2, coat: 'red', coatPat: 'quatre', vest: 'blue', vestPat: 'stripes', hair: 'ink', capC: 'blue', brimDots: 'blue', feather: null, pipX: 11.4, pipY: 6.1 }); },
      JD: function (I, u, s) { return jack(I, u, s, { dir: -1, hold: 'halberd', top: 0.4, coat: 'gold', coatPat: 'lozenges', coatPatC: 'red', vest: 'red', vestPat: 'stripes', hair: 'red', capC: 'blue', tache: true, feather: 'gold', pipX: 11.4, pipY: 14.4 }); },
      JC: function (I, u, s) { return jack(I, u, s, { dir: 1, hold: 'arrow', top: 0.6, coat: 'red', coatPat: 'roundels', vest: 'blue', vestPat: 'quatre', hair: 'ink', capC: 'ink', brimC: 'red', brimDots: 'gold', feather: 'red', pipX: 11.4, pipY: 14.4 }); }
    };
    return {
      court: function (I, r, s, uid) { return DRAW[r + s](I, uid, s); },
      joker: function (I, which, uid) { return which === 'X1' ? jester(I, uid, { dir: 1, a: 'red', b: 'gold' }) : jester(I, uid, { dir: -1, a: 'ink', b: 'blue' }); }
    };
  })();
  /*/FIGURES*/

  function jokerIndex(I) {
    var w = gw('0', ICAP);
    return twice(glyph(I, '0', IX - w / 2, IBASE, ICAP, I.k) + '<path d="' + STAR8 + '" transform="translate(' + IX + ' 31.2) scale(.42) translate(-12 -14)"' + paint(I, { f: I.k }) + '/>');
  }

  var uidN = 0;
  function isJoker(code) { return code.charAt(0) === 'X'; }
  function inner(I, code) {
    var uid = 'cf' + (uidN++);
    if (isJoker(code)) return jokerIndex(I) + joker(I, code, uid);
    var r = code.charAt(0), s = code.charAt(1), n = r === 'T' ? 10 : +r;
    return index(I, r, s) + (r === 'A' ? ace(I, s) : 'JQK'.indexOf(r) >= 0 ? court(I, r, s, uid) : pips(I, n, s));
  }
  function face(code) { return '<svg class="cf" viewBox="0 0 68 100" aria-hidden="true">' + inner(inks(null), code) + '</svg>'; }

  /* ---------- the back: deep red, cut with engine turning; the same either way up, inside a white margin ---------- */
  var BACK = null;
  function backInner() {
    if (BACK) return BACK;
    var RED = '#A3121A', DEEP = '#7D0B12', W = '#FBF8EF', h = '', d, i, j, t, pts;
    var x0 = 3.4, y0 = 3.4, x1 = 64.6, y1 = 96.6, cx = 34, cy = 50;
    h += '<defs><clipPath id="bkp"><rect x="9.6" y="9.6" width="48.8" height="80.8" rx="1.2"/></clipPath></defs>';
    h += '<rect x="' + x0 + '" y="' + y0 + '" width="' + (x1 - x0) + '" height="' + (y1 - y0) + '" rx="2.3" fill="' + RED + '"/>';
    /* the field: wavy rays from the middle crossed by wavy rings, as on a turned watch dial */
    d = ''; var NR = 150;
    for (i = 0; i < NR; i++) {
      pts = []; var th = i / NR * Math.PI * 2;
      for (j = 0; j <= 23; j++) { var r = 6 + j * 2.5, a = th + 0.07 * Math.sin(r * 0.62) ; pts.push([cx + r * Math.cos(a), cy + r * Math.sin(a)]); }
      d += poly(pts);
    }
    h += '<g clip-path="url(#bkp)"><path d="' + d + '" fill="none" stroke="' + W + '" stroke-width=".11" opacity=".62"/>';
    d = ''; for (i = 0; i < 34; i++) d += rose(cx, cy, 17 + i * 1.32, 0.42, 36, i % 2 ? Math.PI : 0, 216);
    h += '<path d="' + d + '" fill="none" stroke="' + W + '" stroke-width=".11" opacity=".5"/>';
    /* quarter fans in the corners of the panel */
    d = ''; [[9.6, 9.6], [58.4, 9.6], [9.6, 90.4], [58.4, 90.4]].forEach(function (c) { for (i = 1; i <= 7; i++) d += rose(c[0], c[1], i * 1.25, 0.26, 16, i % 2 ? Math.PI : 0, 96); });
    h += '<path d="' + d + '" fill="' + RED + '" stroke="' + W + '" stroke-width=".16"/></g>';
    /* the border band: three interlaced waves between rules */
    h += '<rect x="5.1" y="5.1" width="57.8" height="89.8" rx="1.5" fill="none" stroke="' + W + '" stroke-width=".3"/>';
    h += '<rect x="9.6" y="9.6" width="48.8" height="80.8" rx="1.2" fill="none" stroke="' + W + '" stroke-width=".34"/>';
    d = '';
    function band(ax, ay, bx, by, n) {                                      // a braid along a straight run: n whole waves
      var len = Math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay)), ux = (bx - ax) / len, uy = (by - ay) / len, k, s, m = n * 10;
      for (k = 0; k < 3; k++) { pts = []; for (s = 0; s <= m; s++) { var u = s / m, o = 1.42 * Math.sin(u * n * Math.PI * 2 + k * Math.PI * 2 / 3); pts.push([ax + ux * len * u - uy * o, ay + uy * len * u + ux * o]); } d += poly(pts); }
    }
    band(10.2, 7.35, 57.8, 7.35, 12); band(10.2, 92.65, 57.8, 92.65, 12); band(7.35, 10.2, 7.35, 89.8, 20); band(60.65, 10.2, 60.65, 89.8, 20);
    h += '<path d="' + d + '" fill="none" stroke="' + W + '" stroke-width=".17"/>';
    d = ''; [[7.35, 7.35], [60.65, 7.35], [7.35, 92.65], [60.65, 92.65]].forEach(function (c) { d += rose(c[0], c[1], 1.25, 0.42, 8, 0, 96) + rose(c[0], c[1], 1.25, 0.42, 8, Math.PI, 96); });
    h += '<path d="' + d + '" fill="' + RED + '" stroke="' + W + '" stroke-width=".17"/>';
    /* the medallion: a looped ring, a rosette inside it, a small star at the centre */
    h += '<circle cx="34" cy="50" r="15.6" fill="' + RED + '"/><circle cx="34" cy="50" r="15.6" fill="none" stroke="' + W + '" stroke-width=".34"/>';
    h += '<path d="' + loops(cx, cy, 12.4, 2.5, 48, 1, 48 * 24) + '" fill="none" stroke="' + W + '" stroke-width=".15"/>';
    h += '<circle cx="34" cy="50" r="9.5" fill="' + DEEP + '" stroke="' + W + '" stroke-width=".28"/>';
    d = ''; for (i = 0; i < 8; i++) d += rose(cx, cy, 6.1, 2.9, 8, i * Math.PI / 4 / 8 * 2, 160);
    h += '<path d="' + d + '" fill="none" stroke="' + W + '" stroke-width=".14"/>';
    d = ''; for (i = 0; i < 4; i++) d += rose(cx, cy, 2.6, 0.9, 12, i * Math.PI / 2 / 12 * 2, 120);
    h += '<path d="' + d + '" fill="none" stroke="' + W + '" stroke-width=".13"/>';
    h += '<path d="' + STAR8 + '" transform="translate(34 50) scale(.17) translate(-12 -14)" fill="' + W + '"/>';
    /* two small rosettes, above and below */
    [24.2, 75.8].forEach(function (y) {
      h += '<circle cx="34" cy="' + y + '" r="5.6" fill="' + RED + '" stroke="' + W + '" stroke-width=".28"/>';
      var dd = ''; for (i = 0; i < 6; i++) dd += rose(cx, y, 3.3, 1.5, 6, i * Math.PI / 3 / 6 * 2, 96);
      h += '<path d="' + dd + '" fill="none" stroke="' + W + '" stroke-width=".13"/><circle cx="34" cy="' + y + '" r=".7" fill="' + W + '"/>';
    });
    BACK = h; return h;
  }
  function back() { return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 68 100">' + backInner() + '</svg>'; }

  /* ---------- stand-alone files: the card's own body and plain colours. four = the four-colour option ---------- */
  var INK = { S: '#16120F', H: '#B5121B', D: '#B5121B', C: '#16120F', X1: '#B5121B', X2: '#16120F' }, INK4 = { D: '#1D4FB8', C: '#0E7A45' };
  function body() { return '<rect x=".2" y=".2" width="67.6" height="99.6" rx="4" fill="#FBF8EF" stroke="#D9D2C0" stroke-width=".4"/>'; }
  function file(code, four) {
    var h;
    if (code === 'back') h = body() + backInner();
    else h = body() + inner(inks(isJoker(code) ? INK[code] : ((four && INK4[code.charAt(1)]) || INK[code.charAt(1)])), code);
    return '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="272" height="400" viewBox="0 0 68 100">' + h + '</svg>\n';
  }
  var API = { face: face, back: back, file: file, suit: SUIT, star: STAR8 };
  if (typeof module !== 'undefined' && module.exports) module.exports = API; else root.ClubDeck = API;
})(typeof window !== 'undefined' ? window : this);
