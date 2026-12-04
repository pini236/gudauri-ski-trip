/* The cabin deck (the third Yaniv style, design/games-yaniv/third/README.md): 54 faces and the back, drawn as vector.
   Midnight stock; "snow" (white ink) for spades and clubs, "ember" for hearts and diamonds; two foils, silver and copper.
   One file for the prototype (browser) and for the export tool (node): NightDeck.face(code, o), .back(o), .file(code, o).
   o: { four: true (diamonds in gold, clubs in glacier blue), tilt: 0..1 (where the foil's band of light lies), id: a prefix for ids }.
   Nothing here needs a font: the numerals are outlines (glyphs-night.js, from Fraunces, SIL Open Font License).
   Every figure is drawn here, in code, for this deck; nothing is traced or taken from another deck. */
(function (root) {
  'use strict';
  var GL = (typeof module !== 'undefined' && module.exports) ? require('./glyphs-night.js') : root.NIGHT_GLYPHS;
  var W = 68, H = 100, RX = 4.6;
  function f(n) { return (Math.round(n * 100) / 100).toString(); }

  /* ---------- colours ---------- */
  var COL = { stock: '#0D1424', sky: '#121B31', snow: '#F5F3EC', shade: '#C3D0E6', ember: '#F2552C', emberD: '#B8341A', dusk: '#2B4372', duskL: '#4A6AA6', ice: '#9FB9DD', gold: '#E9B24A', glacier: '#63C7D8' };

  /* ---------- the four suits, each drawn in a 100 x 100 box ---------- */
  var SUIT = {
    S: 'M50 3C56 17 73 30 84 43C93 54 95 66 88 75C81 84 67 85 58 77C56 75 54 73 53 70C54 80 58 90 66 97L34 97C42 90 46 80 47 70C46 73 44 75 42 77C33 85 19 84 12 75C5 66 7 54 16 43C27 30 44 17 50 3Z',
    H: 'M50 96C44 86 30 76 19 64C8 52 4 42 5 31C6 17 16 7 28 7C38 7 46 13 50 23C54 13 62 7 72 7C84 7 94 17 95 31C96 42 92 52 81 64C70 76 56 86 50 96Z',
    D: 'M50 2C56 17 70 36 85 50C70 64 56 83 50 98C44 83 30 64 15 50C30 36 44 17 50 2Z',
    C: 'M50 4C62 4 71 13 71 25C71 32 68 38 63 42C68 39 73 38 78 38C90 38 98 47 98 58C98 70 89 79 78 79C68 79 59 73 55 64C55 76 58 88 66 97L34 97C42 88 45 76 45 64C41 73 32 79 22 79C11 79 2 70 2 58C2 47 10 38 22 38C27 38 32 39 37 42C32 38 29 32 29 25C29 13 38 4 50 4Z'
  };
  function suitCol(s, o) { if (o && o.four) { if (s === 'D') return 'gold'; if (s === 'C') return 'glacier'; } return (s === 'H' || s === 'D') ? 'ember' : 'snow'; }

  /* ---------- layers ----------
     Ink is painted in order. Each foil is stamped last, as on a press: one sheet of gradient, cut by a mask of every shape stamped in
     it. To keep an ordinary painter's order across inks and foils, a shape drawn later is also cut out of the foils under it. */
  var ID = '', L = null, ZO = false, UID = 0;
  function layers() { return { ink: '', ag: '', cu: '', defs: '' }; }
  function isFoil(p) { return p === 'silver' || p === 'copper'; }
  function fillOf(p) { return isFoil(p) ? '#fff' : (p === 'ember' ? 'url(#' + ID + 'em)' : (COL[p] || p)); }
  /* geom: an element without its paint and without the closing, e.g. '<path d="..."'. sw: a stroke width, or 0 for a fill. */
  function shape(geom, p, sw, extra) {
    function at(c) { return (sw ? ' fill="none" stroke="' + c + '" stroke-width="' + sw + '" stroke-linecap="round" stroke-linejoin="round"' : ' fill="' + c + '"'); }
    var main = geom + at(fillOf(p)) + (extra || '') + '/>', ko = geom + at('#000') + '/>';
    if (p === 'silver') { L.ag += main; if (ZO && L.cu) L.cu += ko; }
    else if (p === 'copper') { L.cu += main; if (ZO && L.ag) L.ag += ko; }
    else { L.ink += main; if (ZO) { if (L.ag) L.ag += ko; if (L.cu) L.cu += ko; } }
  }
  function P(d, p, extra) { shape('<path d="' + d + '"', p, 0, extra); }
  function S(d, p, w, extra) { shape('<path d="' + d + '"', p, w, extra); }
  function circ(cx, cy, r, p) { shape('<circle cx="' + f(cx) + '" cy="' + f(cy) + '" r="' + f(r) + '"', p, 0); }
  function ring(cx, cy, r, p, w) { shape('<circle cx="' + f(cx) + '" cy="' + f(cy) + '" r="' + f(r) + '"', p, w); }
  /* a line left open in a foil (the die does not touch there) */
  function K(d, foil, w) { var x = '<path d="' + d + '"' + (w ? ' fill="none" stroke="#000" stroke-width="' + w + '" stroke-linecap="round" stroke-linejoin="round"' : ' fill="#000"') + '/>'; if (foil === 'silver') L.ag += x; else L.cu += x; }
  /* a line in the stock's colour over whatever is there: over an ink it is drawn, in a foil it is left open */
  function D(d, w, over) { if (isFoil(over)) K(d, over, w); else L.ink += '<path d="' + d + '" fill="none" stroke="' + COL.stock + '" stroke-width="' + w + '" stroke-linecap="round" stroke-linejoin="round"/>'; }
  /* wrap everything fn draws in a group, in every layer */
  function G(attr, fn) {
    var a = L.ink.length, b = L.ag.length, c = L.cu.length; fn();
    function wrap(s, n) { return s.length > n ? s.slice(0, n) + '<g ' + attr + '>' + s.slice(n) + '</g>' : s; }
    L.ink = wrap(L.ink, a); L.ag = wrap(L.ag, b); L.cu = wrap(L.cu, c);
  }
  /* draw fn, and again mirrored left to right about the card's middle */
  function SYM(fn) {
    var a = L.ink.length, b = L.ag.length, c = L.cu.length; fn();
    function twice(s, n) { return s.length > n ? s + '<g transform="matrix(-1 0 0 1 68 0)">' + s.slice(n) + '</g>' : s; }
    L.ink = twice(L.ink, a); L.ag = twice(L.ag, b); L.cu = twice(L.cu, c);
  }
  function clip(d) { var id = ID + 'k' + (UID++); L.defs += '<clipPath id="' + id + '"><path d="' + d + '"/></clipPath>'; return 'clip-path="url(#' + id + ')"'; }

  /* a suit at (cx, cy), w wide, turned by rot degrees (true = upside down) */
  function pipG(s, cx, cy, w, rot) {
    var k = w / 100;
    return '<path d="' + SUIT[s] + '" transform="translate(' + f(cx) + ' ' + f(cy) + ')' + (rot ? ' rotate(' + (rot === true ? 180 : rot) + ')' : '') + ' scale(' + k.toFixed(4) + ') translate(-50 -50)"';
  }
  function pip(s, cx, cy, w, rot, p, sw) { shape(pipG(s, cx, cy, w, rot), p, sw || 0); }
  /* an outline numeral or letter: cap height h, centred on cx, baseline at by; sx squeezes it */
  function glyphG(ch, cx, by, h, sx) {
    var g = GL[ch], k = h / GL.cap, kx = k * (sx || 1), w = (g.x1 - g.x0) * kx;
    return '<path d="' + g.d + '" transform="translate(' + f(cx - w / 2 - g.x0 * kx) + ' ' + f(by) + ') scale(' + kx.toFixed(5) + ' ' + k.toFixed(5) + ')"';
  }
  function glyph(ch, cx, by, h, p, sx) { shape(glyphG(ch, cx, by, h, sx), p, 0); }
  /* the index: the numeral and its suit, top left, and again turned over, bottom right */
  var IX = 8.7, IH = 12.6;
  function index(r, s, o, p) {
    p = p || suitCol(s, o);
    function one() {
      if (r === 'T') {
        var k = IH / GL.cap, kx = k * 0.74, a = GL['1'], b = GL['0'], gap = 26, w = ((a.x1 - a.x0) + gap + (b.x1 - b.x0)) * kx, x = IX - w / 2;
        shape('<path d="' + a.d + '" transform="translate(' + f(x - a.x0 * kx) + ' 18.2) scale(' + kx.toFixed(5) + ' ' + k.toFixed(5) + ')"', p, 0);
        shape('<path d="' + b.d + '" transform="translate(' + f(x + ((a.x1 - a.x0) + gap - b.x0) * kx) + ' 18.2) scale(' + kx.toFixed(5) + ' ' + k.toFixed(5) + ')"', p, 0);
      } else glyph(r, IX, 18.2, IH, p, r === 'Q' || r === 'K' || r === 'A' ? 0.88 : 1);
      if (s) pip(s, IX, 27.2, 8.8, false, p);
    }
    one(); G('transform="rotate(180 34 50)"', one);
  }

  /* ---------- the foils: one gradient across the whole card, as real foil shows one band of light ---------- */
  function defs(o) {
    /* one band of light across each foil; it mirrors about the card's centre (spread reflect from the centre), so a court
       turned over catches the same light, and a tilt slides the band along its axis */
    var t = (o && o.tilt) || 0, sh = f(t * 26);
    function grad(id, stops) { return '<linearGradient id="' + ID + id + '" gradientUnits="userSpaceOnUse" x1="34" y1="50" x2="90" y2="50" gradientTransform="rotate(58 34 50) translate(' + sh + ' 0)" spreadMethod="reflect">' + stops.map(function (s) { return '<stop offset="' + s[0] + '" stop-color="' + s[1] + '"/>'; }).join('') + '</linearGradient>'; }
    return '<defs>' +
      grad('ag', [[0, '#8C99AC'], [0.22, '#B9C4D3'], [0.38, '#E9EEF5'], [0.46, '#FFFFFF'], [0.54, '#F1E6D6'], [0.68, '#A6B2C3'], [0.86, '#7B8AA0'], [1, '#6C7A8F']]) +
      grad('cu', [[0, '#A65C2E'], [0.22, '#C77A42'], [0.38, '#F0AE78'], [0.46, '#FFE3BE'], [0.54, '#F5B581'], [0.68, '#C0703A'], [0.86, '#96502A'], [1, '#864622']]) +
      '<linearGradient id="' + ID + 'em" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FF6E3C"/><stop offset="1" stop-color="#E9421E"/></linearGradient>' +
      '<linearGradient id="' + ID + 'st" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#131D33"/><stop offset="1" stop-color="#0A101D"/></linearGradient>' +
      L.defs + '</defs>';
  }
  function card(o) {
    var out = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 68 100" class="nf">' + defs(o) +
      '<rect width="68" height="100" rx="' + RX + '" fill="url(#' + ID + 'st)"/>' + L.ink;
    if (L.ag) out += '<mask id="' + ID + 'ma" maskUnits="userSpaceOnUse" x="0" y="0" width="68" height="100"><rect width="68" height="100" fill="#000"/>' + L.ag + '</mask><rect width="68" height="100" fill="url(#' + ID + 'ag)" mask="url(#' + ID + 'ma)"/>';
    if (L.cu) out += '<mask id="' + ID + 'mc" maskUnits="userSpaceOnUse" x="0" y="0" width="68" height="100"><rect width="68" height="100" fill="#000"/>' + L.cu + '</mask><rect width="68" height="100" fill="url(#' + ID + 'cu)" mask="url(#' + ID + 'mc)"/>';
    return out + '</svg>';
  }
  function frame(inset, r, w, p) { shape('<rect x="' + inset + '" y="' + inset + '" width="' + f(W - 2 * inset) + '" height="' + f(H - 2 * inset) + '" rx="' + r + '"', p, w); }

  /* ---------- number cards: the classic layouts ---------- */
  var XL = 22.3, XC = 34, XR = 45.7, Y1 = 19.4, Y5 = 80.6, YM = 50, YA = 39.8, YB = 60.2;
  var LAY = {
    '2': [[XC, Y1], [XC, Y5]],
    '3': [[XC, Y1], [XC, YM], [XC, Y5]],
    '4': [[XL, Y1], [XR, Y1], [XL, Y5], [XR, Y5]],
    '5': [[XL, Y1], [XR, Y1], [XC, YM], [XL, Y5], [XR, Y5]],
    '6': [[XL, Y1], [XR, Y1], [XL, YM], [XR, YM], [XL, Y5], [XR, Y5]],
    '7': [[XL, Y1], [XR, Y1], [XC, 34.7], [XL, YM], [XR, YM], [XL, Y5], [XR, Y5]],
    '8': [[XL, Y1], [XR, Y1], [XC, 34.7], [XL, YM], [XR, YM], [XC, 65.3], [XL, Y5], [XR, Y5]],
    '9': [[XL, Y1], [XR, Y1], [XL, YA], [XR, YA], [XC, YM], [XL, YB], [XR, YB], [XL, Y5], [XR, Y5]],
    'T': [[XL, Y1], [XR, Y1], [XC, 29.6], [XL, YA], [XR, YA], [XL, YB], [XR, YB], [XC, 70.4], [XL, Y5], [XR, Y5]]
  };
  function number(r, s, o) {
    var p = suitCol(s, o);
    LAY[r].forEach(function (q) { pip(s, q[0], q[1], 13.4, q[1] > 50.5, p); });
  }

  /* ---------- small ornaments ---------- */
  function rnd(seed) { var a = seed >>> 0; return function () { a |= 0; a = a + 0x6D2B79F5 | 0; var t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
  /* a snow crystal: six arms, each with paired branches */
  function crystalD(cx, cy, R, seed, o) {
    var r = rnd(seed), o2 = o || {}, br = [], n = o2.n || (3 + Math.floor(r() * 2)), i, d = '';
    for (i = 0; i < n; i++) br.push([0.26 + (i + 0.25 + r() * 0.3) * (0.62 / n), (0.42 - i * 0.07 + r() * 0.1) * (i === 0 && r() < 0.5 ? 0.7 : 1), r() < 0.35]);
    var tip = r() < 0.5;
    for (var a = 0; a < 6; a++) {
      var th = a * Math.PI / 3 - Math.PI / 2, ux = Math.cos(th), uy = Math.sin(th);
      d += 'M' + f(cx) + ' ' + f(cy) + 'L' + f(cx + ux * R) + ' ' + f(cy + uy * R);
      br.forEach(function (b) {
        [-1, 1].forEach(function (sg) {
          var t2 = th + sg * Math.PI / 3, px = cx + ux * R * b[0], py = cy + uy * R * b[0], qx = px + Math.cos(t2) * R * b[1], qy = py + Math.sin(t2) * R * b[1];
          d += 'M' + f(px) + ' ' + f(py) + 'L' + f(qx) + ' ' + f(qy);
          if (b[2]) { var mx = px + Math.cos(t2) * R * b[1] * 0.55, my = py + Math.sin(t2) * R * b[1] * 0.55; d += 'M' + f(mx) + ' ' + f(my) + 'L' + f(mx + ux * R * b[1] * 0.4) + ' ' + f(my + uy * R * b[1] * 0.4); }
        });
      });
      if (tip) { var tx = cx + ux * R * 0.9, ty = cy + uy * R * 0.9; [-1, 1].forEach(function (sg) { var t3 = th + sg * Math.PI / 3; d += 'M' + f(tx) + ' ' + f(ty) + 'L' + f(tx + Math.cos(t3) * R * 0.11) + ' ' + f(ty + Math.sin(t3) * R * 0.11); }); }
    }
    var hex = ''; for (a = 0; a < 6; a++) { var t4 = a * Math.PI / 3; hex += (a ? 'L' : 'M') + f(cx + Math.cos(t4) * R * 0.2) + ' ' + f(cy + Math.sin(t4) * R * 0.2); }
    return d + hex + 'Z';
  }
  function crystal(cx, cy, R, seed, sw, p, o) { S(crystalD(cx, cy, R, seed, o), p, sw); }
  /* a four-point sparkle */
  function sparkD(x, y, r) { var q = r * 0.16; return 'M' + f(x) + ' ' + f(y - r) + 'Q' + f(x + q) + ' ' + f(y - q) + ' ' + f(x + r) + ' ' + f(y) + 'Q' + f(x + q) + ' ' + f(y + q) + ' ' + f(x) + ' ' + f(y + r) + 'Q' + f(x - q) + ' ' + f(y + q) + ' ' + f(x - r) + ' ' + f(y) + 'Q' + f(x - q) + ' ' + f(y - q) + ' ' + f(x) + ' ' + f(y - r) + 'Z'; }
  function lozD(x, y, rx, ry) { return 'M' + f(x) + ' ' + f(y - ry) + 'L' + f(x + rx) + ' ' + f(y) + 'L' + f(x) + ' ' + f(y + ry) + 'L' + f(x - rx) + ' ' + f(y) + 'Z'; }

  var COURT = {};
  function court(r, s, o) { COURT[r](s, o); }

  /* ---------- faces ---------- */
  function face(code, o) {
    o = o || {}; ID = o.id || ''; L = layers(); UID = 0; ZO = false;
    var r = code.charAt(0), s = code.charAt(1);
    if (r === 'X') joker(s, o);
    else if (r === 'A') { index(r, s, o); ace(s, o); }
    else if ('JQK'.indexOf(r) >= 0) { index(r, s, o); court(r, s, o); }
    else { index(r, s, o); number(r, s, o); }
    ZO = false; frame(2.4, 3.0, 0.45, 'silver');
    return card(o);
  }
  /* ---------- aces ---------- */
  function sparkRing(r, n, k, p, a0) { for (var i = 0; i < n; i++) { var a = (a0 || 0) + i * 2 * Math.PI / n; P(sparkD(34 + Math.cos(a) * r, 50 + Math.sin(a) * r, k), p); } }
  function ace(s, o) {
    if (s === 'S') { aceS(o); return; }
    ZO = true;
    ring(34, 50, 22.2, 'silver', 0.36); ring(34, 50, 23.6, 'copper', 0.16);
    for (var i = 0; i < 24; i++) { var a = i * Math.PI / 12; circ(34 + Math.cos(a) * 20.4, 50 + Math.sin(a) * 20.4, i % 2 ? 0.22 : 0.36, 'copper'); }
    sparkRing(23.0, 4, 1.7, 'silver', Math.PI / 4);
    pip(s, 34, 50, 25, false, suitCol(s, o));
    crystal(34, 50, 3.6, 5, 0.32, 'snow', { n: 1 });
    if (s === 'H' || s === 'D') { G('', function () { D(crystalD(34, 50, 3.6, 5, { n: 1 }), 0.62, 'ember'); }); crystal(34, 50, 3.6, 5, 0.3, 'snow', { n: 1 }); }
  }
  /* the ace of spades: a large spade in silver with the night cut into it: a ridge, the moon, three stars */
  function aceS(o) {
    ZO = true;
    ring(34, 50, 25.4, 'copper', 0.4); ring(34, 50, 24.2, 'silver', 0.14);
    for (var i = 0; i < 12; i++) { var a = -Math.PI / 2 + i * Math.PI / 6; P(sparkD(34 + Math.cos(a) * 26.9, 50 + Math.sin(a) * 26.9, i % 3 ? 0.75 : 1.35), 'silver'); }
    pip('S', 34, 49.4, 36, false, 'silver');
    /* the night, engraved: a far ridge, a near ridge, a crescent and stars */
    K('M10 60.2L19.5 55.6L23.4 57.4L29.6 50.8L33.2 54.2L36.6 49.2L40.8 53.4L45.2 51.8L50.6 56.4L58 59', 'silver', 0.58);
    K('M29.6 50.8L31.6 55.6L30.2 58.4M36.6 49.2L37.6 53.8M45.2 51.8L44.4 55.4', 'silver', 0.26);
    K('M10 63L21 60.4L27.2 61.4L33.8 57.8L40.4 61.2L47.4 59.4L58 63', 'silver', 0.36);
    K('M41.6 45.2A3.3 3.3 0 1 1 38.0 40.8A2.6 2.6 0 1 0 41.6 45.2Z', 'silver', 0);
    K(sparkD(30.2, 40.6, 1.2), 'silver'); K(sparkD(34.0, 45.4, 0.75), 'silver'); K(sparkD(25.4, 45.8, 0.7), 'silver');
  }

  /* ---------- the jokers: the man in the moon in a jester's cap ---------- */
  function joker(s, o) {
    var one = s === '1', foil = one ? 'copper' : 'silver', alt = one ? 'silver' : 'copper', capA = one ? 'ember' : 'duskL', capB = one ? 'emberD' : 'ice';
    function jx() { glyph('0', IX, 18.2, IH, one ? 'ember' : 'snow'); P(sparkD(IX, 26.4, 3.4), alt); }
    jx(); G('transform="rotate(180 34 50)"', jx);
    ZO = true;
    /* the sky: a few stars, and a ring of tiny ones */
    [[16, 22, 1.4], [52, 25, 0.9], [55, 72, 1.3], [14.5, 76, 0.8], [47, 85, 0.7], [21, 86, 1.0], [56, 47, 0.7], [45.5, 15.5, 0.6]].forEach(function (q) { P(sparkD(q[0], q[1], q[2]), alt); });
    G('transform="translate(31.5 54) rotate(-8)"', function () {
      /* the crescent, its inner side the face in profile */
      var moon = 'M5.2 -17.1C-5.4 -20.4 -18.6 -12.6 -18.6 1.2C-18.6 13.6 -7.8 20.8 3.6 17.4' +
        'C1.6 16.2 -.6 14.6 -1.4 12.8C-2.0 11.6 -2.9 10.9 -3.9 10.4C-3.0 9.8 -2.1 9.3 -2.6 8.6C-3.4 8.2 -4.4 7.9 -4.4 7.3C-3.5 6.9 -2.7 6.4 -3.4 5.4' +
        'C-4.0 4.8 -4.9 4.6 -4.6 3.8C-3.2 3.6 -.6 3.4 .9 2.6C1.5 2.2 1.1 1.4 .1 .5C-1.6 -1.0 -3.6 -2.2 -5.0 -3.6' +
        'C-5.8 -4.4 -5.6 -5.2 -4.8 -6.0C-3.6 -7.4 -3.4 -9.2 -3.2 -10.8C-2.8 -13.4 .6 -15.8 5.2 -17.1Z';
      P(moon, foil);
      /* shading of the moon's far side, left open in the foil as fine hatching */
      var h = ''; for (var y = -14; y <= 14; y += 1.35) { var w = Math.sqrt(Math.max(0, 18.2 * 18.2 - y * y)); h += 'M' + f(-w + 1.2) + ' ' + f(y) + 'L' + f(-w + 3.4 + Math.abs(y) * 0.08) + ' ' + f(y); }
      K(h, foil, 0.22);
      /* the eye, shut and laughing; the cheek; the smile line */
      K('M-9.6 -3.2Q-7.6 -5.4 -5.8 -3.4', foil, 0.5); K('M-9.2 -4.6L-9.9 -5.6M-7.8 -5.0L-8.0 -6.2M-6.4 -4.5L-6.0 -5.6', foil, 0.24);
      circ(-8.2, 2.2, 1.9, 'ember');
      K('M-6.6 7.4Q-5.6 8.2 -4.4 7.3', foil, 0.36);
      /* the cap: a band, three tails with bells */
      P('M-17.4 -6.6C-14.2 -11.6 -8.8 -14.2 -3.6 -14.4L-2.4 -11.2C-7.2 -10.6 -12.4 -8.2 -15.2 -4.0Z', foil === 'copper' ? 'silver' : 'copper');
      K('M-16.3 -5.3C-13.4 -9.9 -8.4 -12.4 -3.0 -12.8', foil === 'copper' ? 'silver' : 'copper', 0.16);
      var tails = [
        ['M-15.6 -6.2C-21.6 -9.6 -25.4 -16.4 -22.8 -24.6C-21.6 -20.4 -18.2 -17.2 -13.0 -16.8C-12.4 -13.6 -13.6 -9.6 -15.6 -6.2Z', capA, [-22.8, -24.6]],
        ['M-11.8 -12.4C-12.8 -18.6 -10.0 -25.6 -2.6 -29.4C-4.6 -24.8 -4.0 -20.0 -.4 -16.6C-2.6 -14.0 -7.4 -12.8 -11.8 -12.4Z', capB, [-2.6, -29.4]],
        ['M-6.4 -13.8C-1.6 -18.8 6.0 -20.2 12.4 -16.6C14.8 -15.2 16.2 -12.6 16.0 -9.6C14.2 -12.2 10.6 -12.6 7.6 -11.6C3.4 -10.4 -1.0 -10.6 -3.4 -11.8Z', capA, [16.0, -9.6]]
      ];
      tails.forEach(function (t) { P(t[0], t[1]); });
      D('M-14.6 -8.2C-18.4 -12.0 -20.6 -17.4 -21.4 -21.8M-8.6 -13.4C-8.0 -18.6 -6.0 -23.4 -3.4 -26.6M-2.4 -13.8C2.6 -16.6 8.4 -16.8 13.4 -13.8', 0.22, 'stock');
      tails.forEach(function (t) { var b = t[2]; circ(b[0], b[1], 1.75, alt); K('M' + f(b[0] - 1.2) + ' ' + f(b[1] + 0.3) + 'H' + f(b[0] + 1.2), alt, 0.26); circ(b[0], b[1] + 0.9, 0.36, 'stock'); });
    });
  }

  /* ---------- the back: a fine lattice, a crystal medallion, a crescent above and below ---------- */
  function back(o) {
    o = o || {}; ID = o.id || ''; L = layers(); UID = 0; ZO = false;
    var field = clip('M6.2 6.2H61.8V93.8H6.2Z'), d = '', x;
    G(field, function () {
      for (x = -94; x < 70; x += 3.3) d += 'M' + f(x) + ' 6L' + f(x + 88) + ' 94M' + f(x + 88) + ' 6L' + f(x) + ' 94';
      S(d, 'silver', 0.1);
      var dots = ''; for (var yy = 6; yy < 95; yy += 3.3) for (var xx = 6 + ((Math.round((yy - 6) / 3.3) % 2) ? 1.65 : 0); xx < 63; xx += 3.3) dots += 'M' + f(xx - 0.2) + ' ' + f(yy) + 'a.2 .2 0 1 0 .4 0a.2 .2 0 1 0 -.4 0Z';
      P(dots, 'copper');
    });
    ZO = true;
    frame(3.2, 2.6, 0.7, 'silver'); frame(5.0, 1.6, 0.3, 'copper'); frame(6.2, 1.0, 0.14, 'silver');
    /* the medallion */
    circ(34, 50, 17.6, 'stock'); ring(34, 50, 16.6, 'copper', 0.55); ring(34, 50, 15.3, 'silver', 0.16);
    sparkRing(13.6, 12, 0.9, 'silver', -Math.PI / 2);
    crystal(34, 50, 10.6, 11, 0.62, 'silver');
    circ(34, 50, 1.05, 'ember');
    /* a crescent above, and the same turned over below */
    function moon() { circ(34, 22.4, 5.4, 'stock'); ring(34, 22.4, 4.6, 'copper', 0.22); P('M36.4 19.2A3.4 3.4 0 1 0 36.6 25.6A2.7 2.7 0 1 1 36.4 19.2Z', 'silver'); P(sparkD(29.6, 19.8, 0.7), 'silver'); }
    moon(); G('transform="rotate(180 34 50)"', moon);
    return card(o);
  }
  var X = { P: P, S: S, K: K, D: D, G: G, SYM: SYM, clip: clip, circ: circ, ring: ring, pip: pip, glyph: glyph, shape: shape, COL: COL, f: f, lozD: lozD, sparkD: sparkD, crystalD: crystalD, rnd: rnd, COURT: COURT, suitCol: suitCol,
    zo: function (v) { ZO = v; }, uid: function () { return ID + 'u' + (UID++); }, def: function (svg) { L.defs += svg; } };
  var API = { face: face, back: back, suit: SUIT, col: COL, W: W, H: H, _x: X,
    file: function (code, o) { var s = code === 'back' ? back(o) : face(code, o); return '<?xml version="1.0" encoding="UTF-8"?>\n' + s.replace(' class="nf"', ' width="272" height="400"'); } };
  if (typeof module !== 'undefined' && module.exports) { module.exports = API; require('./courts-night.js')(X); } else root.NightDeck = API;
})(typeof window !== 'undefined' ? window : this);
