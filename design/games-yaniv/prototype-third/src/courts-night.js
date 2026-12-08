/* The twelve court figures of the cabin deck ("Midnight"), drawn in code for this deck (design/games-yaniv/third/README.md).
   King: an ermine mantle and a sceptre topped with a snow crystal. Queen: an edelweiss. Jack: a Georgian chokha with its
   cartridge rows (gazyri), a Svan felt cap and a lantern. Each card is one half-figure, drawn once and turned over.
   Nothing is traced or taken from another deck. Loaded after deck-night.js. */
(function (root) {
  'use strict';
  function install(X) {
    var P = X.P, S = X.S, K = X.K, D = X.D, G = X.G, circ = X.circ, ring = X.ring, f = X.f;
    var PANEL = 'M14 7.5H54V92.5H14Z', HALF = 'M13.5 7H54.5V50H13.5Z';

    /* the upper half, clipped to the panel, then the same turned over */
    function halves(fn, flip) {
      var cp = X.clip(HALF);
      function one() { G(cp, function () { if (flip) G('transform="matrix(-1 0 0 1 68 0)"', fn); else fn(); }); }
      one(); G('transform="rotate(180 34 50)"', one);
    }
    function stars(list) { list.forEach(function (q) { if (q[2] > 0.5) P(X.sparkD(q[0], q[1], q[2]), 'silver'); else circ(q[0], q[1], q[2], 'silver'); }); }
    function SYM0(fn) { fn(); G('transform="scale(-1 1)"', fn); }
    /* an ermine tail: a small dark tear with two specks */
    function tail(x, y, k, rot) { G('transform="translate(' + f(x) + ' ' + f(y) + ') rotate(' + (rot || 0) + ') scale(' + (k || 1) + ')"', function () { P('M0 -.95C.5 -.25 .42 .55 0 1.05C-.42 .55 -.5 -.25 0 -.95Z', 'stock'); circ(-0.55, -0.85, 0.16, 'stock'); circ(0.55, -0.85, 0.16, 'stock'); }); }
    /* the band where the two halves meet */
    function belt(foil, gem) {
      P('M14 48.6H54V51.4H14Z', foil);
      for (var x = 16; x < 53; x += 3) K(X.lozD(x, 50, 0.95, 0.62), foil);
      K('M14 49.1H54M14 50.9H54', foil, 0.12);
      P(X.lozD(34, 50, 2.7, 2.7), 'stock'); P(X.lozD(34, 50, 2.15, 2.15), foil); P(X.lozD(34, 50, 1.25, 1.25), gem);
    }
    function panelFrame() { X.zo(false); X.shape('<rect x="14" y="7.5" width="40" height="85" rx="1.4"', 'copper', 0.5); X.shape('<rect x="14.9" y="8.4" width="38.2" height="83.2" rx=".9"', 'silver', 0.18); }

    /* ---------- the head: local coordinates, the origin between the eyes; t turns it a little to the right (+) or left (-) ---------- */
    function facePath(t, o) {
      var n = 0.16 * t, c = 0.3 * t, w = o.narrow ? 0.93 : 1, ch = o.chin || 7.9;
      return 'M' + f((-4.75 + n) * w) + ' -4.6C' + f((-5.05 + n) * w) + ' -1.2 ' + f((-4.8 + n) * w) + ' 2.6 ' + f((-3.5 + n) * w) + ' ' + f(ch - 2.9) + 'C' + f((-2.6 + c) * w) + ' ' + f(ch - 1.2) + ' ' + f((-1.2 + c) * w) + ' ' + f(ch) + ' ' + f(c) + ' ' + f(ch) + 'C' + f((1.2 + c) * w) + ' ' + f(ch) + ' ' + f((2.6 + c) * w) + ' ' + f(ch - 1.2) + ' ' + f((3.5 + n) * w) + ' ' + f(ch - 2.9) + 'C' + f((4.8 + n) * w) + ' 2.6 ' + f((5.05 + n) * w) + ' -1.2 ' + f((4.75 + n) * w) + ' -4.6Z';
    }
    function eye(w, t, o) {
      S('M' + f(-w) + ' .26C' + f(-w * 0.55) + ' -.6 ' + f(w * 0.5) + ' -.68 ' + f(w) + ' .04', 'stock', o.lid || 0.34);
      if (o.lash) S('M' + f(w * 0.72) + ' -.28L' + f(w + 0.55) + ' -.72M' + f(w * 0.25) + ' -.5L' + f(w * 0.42) + ' -1.02', 'stock', 0.17);
      circ(0.13 * t, 0.06, 0.43, 'stock'); circ(0.13 * t + 0.15, -0.1, 0.12, 'snow');
      S('M' + f(-w * 0.7) + ' .66Q0 .94 ' + f(w * 0.75) + ' .56', 'stock', 0.11);
    }
    function head(t, o) {
      var dx = 0.5 * t, sg = t >= 0 ? 1 : -1, ch = o.chin || 7.9;
      P(facePath(t, o), 'snow');
      /* the cheek away from the light */
      P('M' + f(4.75 * sg + 0.16 * t) + ' -4.6C' + f(5.05 * sg + 0.16 * t) + ' -1.2 ' + f(4.8 * sg + 0.16 * t) + ' 2.6 ' + f(3.5 * sg + 0.16 * t) + ' ' + f(ch - 2.9) + 'C' + f(2.6 * sg + 0.3 * t) + ' ' + f(ch - 1.2) + ' ' + f(1.2 * sg + 0.3 * t) + ' ' + f(ch) + ' ' + f(0.3 * t) + ' ' + f(ch) + 'C' + f(1.7 * sg + 0.3 * t) + ' ' + f(ch - 1) + ' ' + f(3.0 * sg) + ' ' + f(ch - 3.3) + ' ' + f(3.45 * sg) + ' 2C' + f(3.8 * sg) + ' -.4 ' + f(3.7 * sg) + ' -2.8 ' + f(3.5 * sg) + ' -4.6Z', 'shade');
      var bw = o.brow || 0.42, by = o.browY || 0;
      S('M' + f(-2.25 + dx - 1.55) + ' ' + f(-1.15 + by) + 'C' + f(-2.25 + dx - 0.8) + ' ' + f(-1.95 + by) + ' ' + f(-2.25 + dx + 0.6) + ' ' + f(-2.0 + by) + ' ' + f(-2.25 + dx + 1.5) + ' ' + f(-1.45 + by), 'stock', bw);
      S('M' + f(2.25 + dx + 1.55) + ' ' + f(-1.15 + by) + 'C' + f(2.25 + dx + 0.8) + ' ' + f(-1.95 + by) + ' ' + f(2.25 + dx - 0.6) + ' ' + f(-2.0 + by) + ' ' + f(2.25 + dx - 1.5) + ' ' + f(-1.45 + by), 'stock', bw);
      G('transform="translate(' + f(-2.25 + dx) + ' 0)"', function () { eye(1.15 * (t > 0 ? 1 : 1 - 0.12 * -t), t, o); });
      G('transform="translate(' + f(2.25 + dx) + ' 0) scale(-1 1)"', function () { eye(1.15 * (t < 0 ? 1 : 1 - 0.12 * t), -t, o); });
      /* the nose: the bridge on the far side, the tip, one wing */
      G(sg < 0 ? 'transform="scale(-1 1)"' : 'transform="scale(1 1)"', function () {
        var a = Math.abs(dx);
        S('M' + f(0.5 + a * 0.4) + ' -.6C' + f(0.78 + a) + ' .9 ' + f(1.0 + a) + ' 2.1 ' + f(1.08 + a) + ' 2.9C' + f(1.14 + a) + ' 3.5 ' + f(0.5 + a) + ' 3.66 ' + f(-0.1 + a) + ' 3.42', 'stock', 0.26);
        S('M' + f(-0.9 + a) + ' 3.3Q' + f(-1.22 + a) + ' 2.98 ' + f(-0.96 + a) + ' 2.66', 'stock', 0.17);
      });
      if (o.mouth !== false) {
        var mx = 0.3 * t, my = o.mouthY || 5.05;
        if (o.lips) {
          P('M' + f(mx - 1.1) + ' ' + f(my + 0.05) + 'Q' + f(mx - 0.5) + ' ' + f(my - 0.45) + ' ' + f(mx) + ' ' + f(my - 0.15) + 'Q' + f(mx + 0.5) + ' ' + f(my - 0.45) + ' ' + f(mx + 1.1) + ' ' + f(my + 0.05) + 'Q' + f(mx) + ' ' + f(my + 0.25) + ' ' + f(mx - 1.1) + ' ' + f(my + 0.05) + 'Z', o.lips);
          P('M' + f(mx - 0.9) + ' ' + f(my + 0.2) + 'Q' + f(mx) + ' ' + f(my + 1.1) + ' ' + f(mx + 0.9) + ' ' + f(my + 0.2) + 'Q' + f(mx) + ' ' + f(my + 0.4) + ' ' + f(mx - 0.9) + ' ' + f(my + 0.2) + 'Z', o.lips);
        } else {
          S('M' + f(mx - 1.1) + ' ' + f(my) + 'Q' + f(mx) + ' ' + f(my + (o.smile || 0.45)) + ' ' + f(mx + 1.1) + ' ' + f(my), 'stock', 0.26);
          S('M' + f(mx - 0.5) + ' ' + f(my + 1.0) + 'Q' + f(mx) + ' ' + f(my + 1.22) + ' ' + f(mx + 0.5) + ' ' + f(my + 1.0), 'stock', 0.15);
        }
      }
    }
    function neck(o) { var w = o && o.thin ? 2.1 : 2.5; P('M' + f(-w) + ' 6.2L' + f(-w - 0.35) + ' 11L' + f(w + 0.35) + ' 11L' + f(w) + ' 6.2Z', 'snow'); P('M' + f(-w) + ' 6.2C' + f(-w * 0.6) + ' 8 ' + f(w * 0.6) + ' 8 ' + f(w) + ' 6.2L' + f(w + 0.2) + ' 9C' + f(w * 0.55) + ' 9.9 ' + f(-w * 0.55) + ' 9.9 ' + f(-w - 0.2) + ' 9Z', 'shade'); }
    /* a fist around a vertical rod at x, y the top of the fist; the forearm in a sleeve goes down and out */
    function fist(x, y, sleeve, cuff, out) {
      var o = out || -1;
      P('M' + f(x - 2.0) + ' ' + f(y + 3.4) + 'L' + f(x + 2.4) + ' ' + f(y + 3.4) + 'L' + f(x + 2.4 + o * -0.2) + ' 50.5L' + f(x - 2.4 + o * 4.5) + ' 50.5Z', sleeve);
      S('M' + f(x - 2.0) + ' ' + f(y + 3.4) + 'L' + f(x - 2.4 + o * 4.5) + ' 50.5M' + f(x + 2.4) + ' ' + f(y + 3.4) + 'L' + f(x + 2.4 + o * -0.2) + ' 50.5', cuff, 0.2);
      P('M' + f(x - 2.5) + ' ' + f(y + 3.0) + 'L' + f(x + 2.8) + ' ' + f(y + 3.0) + 'L' + f(x + 2.9) + ' ' + f(y + 4.6) + 'L' + f(x - 2.6) + ' ' + f(y + 4.6) + 'Z', cuff);
      K('M' + f(x - 2.4) + ' ' + f(y + 3.8) + 'H' + f(x + 2.8), cuff, 0.12);
      /* four fingers curled round the rod, knuckles to the front, the thumb over them */
      P('M' + f(x - 2.0) + ' ' + f(y + 0.4) + 'C' + f(x - 2.0) + ' ' + f(y - 0.5) + ' ' + f(x - 1.3) + ' ' + f(y - 0.9) + ' ' + f(x - 0.5) + ' ' + f(y - 0.8) + 'L' + f(x + 1.6) + ' ' + f(y - 0.55) + 'C' + f(x + 2.4) + ' ' + f(y - 0.45) + ' ' + f(x + 2.7) + ' ' + f(y + 0.2) + ' ' + f(x + 2.55) + ' ' + f(y + 0.8) + 'L' + f(x + 2.6) + ' ' + f(y + 2.4) + 'C' + f(x + 2.6) + ' ' + f(y + 3.0) + ' ' + f(x + 2.1) + ' ' + f(y + 3.2) + ' ' + f(x + 1.4) + ' ' + f(y + 3.15) + 'L' + f(x - 1.3) + ' ' + f(y + 3.1) + 'C' + f(x - 1.9) + ' ' + f(y + 3.0) + ' ' + f(x - 2.2) + ' ' + f(y + 2.6) + ' ' + f(x - 2.1) + ' ' + f(y + 2.0) + 'Z', 'snow');
      P('M' + f(x + 2.55) + ' ' + f(y + 0.8) + 'L' + f(x + 2.6) + ' ' + f(y + 2.4) + 'C' + f(x + 2.6) + ' ' + f(y + 3.0) + ' ' + f(x + 2.1) + ' ' + f(y + 3.2) + ' ' + f(x + 1.4) + ' ' + f(y + 3.15) + 'L' + f(x + 0.2) + ' ' + f(y + 3.12) + 'C' + f(x + 1.3) + ' ' + f(y + 2.7) + ' ' + f(x + 1.9) + ' ' + f(y + 1.8) + ' ' + f(x + 2.55) + ' ' + f(y + 0.8) + 'Z', 'shade');
      D('M' + f(x + 0.9) + ' ' + f(y + 0.85) + 'Q' + f(x + 2.1) + ' ' + f(y + 0.75) + ' ' + f(x + 2.5) + ' ' + f(y + 1.15) + 'M' + f(x + 0.9) + ' ' + f(y + 1.8) + 'Q' + f(x + 2.1) + ' ' + f(y + 1.75) + ' ' + f(x + 2.55) + ' ' + f(y + 2.1) + 'M' + f(x + 0.9) + ' ' + f(y + 2.65) + 'Q' + f(x + 1.9) + ' ' + f(y + 2.65) + ' ' + f(x + 2.4) + ' ' + f(y + 2.95), 0.13, 'snow');
      /* the thumb */
      P('M' + f(x - 2.0) + ' ' + f(y + 0.5) + 'C' + f(x - 1.4) + ' ' + f(y - 0.45) + ' ' + f(x + 0.4) + ' ' + f(y - 0.45) + ' ' + f(x + 1.25) + ' ' + f(y + 0.25) + 'C' + f(x + 1.55) + ' ' + f(y + 0.55) + ' ' + f(x + 1.35) + ' ' + f(y + 1.05) + ' ' + f(x + 0.9) + ' ' + f(y + 1.0) + 'C' + f(x + 0.1) + ' ' + f(y + 0.9) + ' ' + f(x - 1.1) + ' ' + f(y + 1.2) + ' ' + f(x - 2.05) + ' ' + f(y + 1.7) + 'Z', 'snow');
      D('M' + f(x - 2.0) + ' ' + f(y + 1.7) + 'C' + f(x - 1.1) + ' ' + f(y + 1.2) + ' ' + f(x + 0.1) + ' ' + f(y + 0.9) + ' ' + f(x + 0.9) + ' ' + f(y + 1.0) + 'C' + f(x + 1.35) + ' ' + f(y + 1.05) + ' ' + f(x + 1.55) + ' ' + f(y + 0.55) + ' ' + f(x + 1.25) + ' ' + f(y + 0.25), 0.13, 'snow');
    }

    /* ---------- hair, beards, crowns ---------- */
    var BEARD = {
      point: ['M-4.9 .6C-5.25 3.4 -4.45 6.6 -3.05 9C-2.05 10.7 -.8 12.2 0 13.7C.8 12.2 2.05 10.7 3.05 9C4.45 6.6 5.25 3.4 4.9 .6C4.3 2.6 3.3 3.7 2.2 3.9C1.5 4 .9 3.7 0 3.7C-.9 3.7 -1.5 4 -2.2 3.9C-3.3 3.7 -4.3 2.6 -4.9 .6Z',
        function (i) { var a = Math.abs(i); return 'M' + f(i * 1.22) + ' ' + f(4.9 + a * 0.5) + 'Q' + f(i * 1.05) + ' 8.6 ' + f(i * 0.36) + ' ' + f(12.5 - a * 1.0); }, [-3, -2, -1, 0, 1, 2, 3]],
      fork: ['M-4.9 .6C-5.3 3.6 -4.7 7 -3.6 9.4C-3 10.9 -2.3 12.2 -1.7 13.5C-1.3 12.1 -.7 11 0 10.3C.7 11 1.3 12.1 1.7 13.5C2.3 12.2 3 10.9 3.6 9.4C4.7 7 5.3 3.6 4.9 .6C4.3 2.6 3.3 3.7 2.2 3.9C1.5 4 .9 3.7 0 3.7C-.9 3.7 -1.5 4 -2.2 3.9C-3.3 3.7 -4.3 2.6 -4.9 .6Z',
        function (i) { var a = Math.abs(i), sg = i < 0 ? -1 : 1; return 'M' + f(i * 1.25) + ' ' + f(4.9 + a * 0.5) + 'Q' + f(i * 1.2) + ' 8.4 ' + f(sg * 1.7 + (i - sg * 2) * 0.32) + ' ' + f(12.3 - Math.abs(a - 2) * 1.2); }, [-3, -2, -1, 1, 2, 3]],
      square: ['M-4.9 .6C-5.4 3.8 -5.2 7 -4.5 9.6C-3.9 10.9 -3 10.7 -2.7 9.9C-2.4 11.3 -1.2 11.5 -.9 10.4C-.5 11.4 .5 11.4 .9 10.4C1.2 11.5 2.4 11.3 2.7 9.9C3 10.7 3.9 10.9 4.5 9.6C5.2 7 5.4 3.8 4.9 .6C4.3 2.6 3.3 3.7 2.2 3.9C1.5 4 .9 3.7 0 3.7C-.9 3.7 -1.5 4 -2.2 3.9C-3.3 3.7 -4.3 2.6 -4.9 .6Z',
        function (i) { var a = Math.abs(i); return 'M' + f(i * 1.25) + ' ' + f(4.9 + a * 0.5) + 'Q' + f(i * 1.3) + ' 7.6 ' + f(i * 1.2) + ' ' + f(9.9 - a * 0.25); }, [-3, -2, -1, 0, 1, 2, 3]]
    };
    function beard(kind, p) {
      var b = BEARD[kind]; P(b[0], p);
      b[2].forEach(function (i) { D(b[1](i), 0.15, p); });
      P('M-.95 5.15Q0 5.95 .95 5.15Q0 5.5 -.95 5.15Z', 'stock'); P('M-.6 5.85Q0 6.3 .6 5.85Q0 6.05 -.6 5.85Z', 'shade');
      P('M0 3.75C-.8 3.3 -2.2 3.5 -3.3 4.9C-3.6 5.3 -3.95 5.42 -4.3 5.3C-3.2 6.05 -1.3 5.6 0 4.5C1.3 5.6 3.2 6.05 4.3 5.3C3.95 5.42 3.6 5.3 3.3 4.9C2.2 3.5 .8 3.3 0 3.75Z', p);
      D('M0 3.9V4.4M-.6 4.2Q-2 4.2 -3.3 5.2M.6 4.2Q2 4.2 3.3 5.2', 0.13, p);
    }
    function sideHair(p) {
      SYM0(function () {
        P('M-4.55 -4.6C-6.1 -3.5 -6.75 -.6 -6.3 2.2C-6.05 4.2 -6.6 5.9 -7.9 6.9C-6.25 7.5 -4.55 6.7 -4.15 4.7C-5 2.6 -5.1 -1 -4.55 -4.6Z', p);
        D('M-5.4 -3.2C-6.1 -.8 -5.6 2.4 -5.4 3.6C-5.3 4.9 -5.9 5.9 -6.6 6.5M-4.95 -2.4C-5.4 0 -5 2.6 -4.75 4.2', 0.14, p);
      });
    }
    function kingCrown(foil, cap, gem) {
      P('M-5.7 -6.2C-5.5 -11 5.5 -11 5.7 -6.2Z', cap);
      var pts = [[-5.75, -10.4, -6.8], [-2.95, -11.8, -3.15], [0, -13.1, 0], [2.95, -11.8, 3.15], [5.75, -10.4, 6.8]];
      pts.forEach(function (q, i) {
        var bx = q[0], ty = q[1], tx = q[2], w = i === 2 ? 1.45 : 1.25;
        P('M' + f(bx - w) + ' -6.1C' + f(bx - w * 0.9) + ' ' + f((ty - 6.1) / 2 - 1.2) + ' ' + f(tx - 0.5) + ' ' + f(ty + 2) + ' ' + f(tx) + ' ' + f(ty) + 'C' + f(tx + 0.5) + ' ' + f(ty + 2) + ' ' + f(bx + w * 0.9) + ' ' + f((ty - 6.1) / 2 - 1.2) + ' ' + f(bx + w) + ' -6.1Z', foil);
        D('M' + f(bx) + ' -6.6L' + f((bx + tx) / 2) + ' ' + f(ty + 2.2), 0.12, foil);
      });
      pts.forEach(function (q, i) { circ(q[2], q[1] - 0.45, i === 2 ? 0.75 : 0.58, 'snow'); });
      P('M-6.2 -3.95Q0 -3.05 6.2 -3.95L6.45 -6.45Q0 -5.5 -6.45 -6.45Z', foil);
      D('M-6.25 -4.45Q0 -3.55 6.25 -4.45M-6.4 -5.95Q0 -5 6.4 -5.95', 0.11, foil);
      P(X.lozD(0, -4.7, 0.78, 0.86), gem); [-4.6, -2.3, 2.3, 4.6].forEach(function (x) { circ(x, -5.0 - 0.012 * (36 - x * x) + 0.4, 0.34, 'snow'); });
    }

    /* ---------- costumes ---------- */
    function lattice(foil) { var d = '', i; for (i = -60; i < 80; i += 2.5) d += 'M' + f(i) + ' 30L' + f(i + 22) + ' 52M' + f(i + 22) + ' 30L' + f(i) + ' 52'; S(d, foil, 0.15); }
    function dots(foil) { for (var y = 32; y < 51; y += 2.2) for (var x = 14 + ((Math.round(y / 2.2) % 2) ? 1.25 : 0); x < 55; x += 2.5) circ(x, y, 0.3, foil); }
    function flowers(foil) { for (var y = 33; y < 52; y += 4.4) for (var x = 14 + ((Math.round(y / 4.4) % 2) ? 2.5 : 0); x < 56; x += 5) { P(X.sparkD(x, y, 1.05), foil); } }
    function stripes(foil) { var d = ''; for (var x = 12; x < 58; x += 1.7) d += 'M' + f(x) + ' 30V52'; S(d, foil, 0.16); }
    function kingRobe(c) {
      var m = 'M14 50L14 39C15.6 35.6 20.4 34 26 33.2L30.8 31.6L37.2 31.6L42 33.2C47.6 34 52.4 35.6 54 39L54 50Z';
      P(m, c.body); G(X.clip(m), function () { c.pat(c.patFoil); });
      var cape = 'M14 39C15.6 35.6 20.4 34 26 33.2L30.8 31.6L34 36.4L37.2 31.6L42 33.2C47.6 34 52.4 35.6 54 39L54 45.6C51.5 41.8 47 39.6 42.4 38.8L38.3 38.2L34 44.6L29.7 38.2L25.6 38.8C21 39.6 16.5 41.8 14 45.6Z';
      P(cape, 'snow');
      P('M34 36.4L37.2 31.6L42 33.2C47.6 34 52.4 35.6 54 39L54 40.8C51.3 37.6 46.8 35.8 42.2 35.2L37.9 34.4L34.6 39.6Z', 'shade');
      [[16.4, 39.9, 30], [19.8, 38.0, 22], [23.4, 36.6, 14], [27.0, 35.4, 8], [31.3, 35.8, -16], [33.1, 39.6, -30], [51.6, 39.9, -30], [48.2, 38.0, -22], [44.6, 36.6, -14], [41.0, 35.4, -8], [36.7, 35.8, 16], [34.9, 39.6, 30]].forEach(function (q) { tail(q[0], q[1] + 0.3, 0.6, q[2]); });
      S('M14 45.6C16.5 41.8 21 39.6 25.6 38.8L29.7 38.2L34 44.6L38.3 38.2L42.4 38.8C47 39.6 51.5 41.8 54 45.6', c.foil, 0.28);
      P('M32.7 43.2L34 44.9L35.3 43.2L35.3 50L32.7 50Z', c.foil); K('M34 45.6V50', c.foil, 0.14);
    }
    function sceptre(x, c) {
      P('M' + f(x - 0.55) + ' 15.5L' + f(x + 0.55) + ' 15.5L' + f(x + 0.6) + ' 49L' + f(x - 0.6) + ' 49Z', 'copper');
      K('M' + f(x + 0.2) + ' 16V48.6', 'copper', 0.12);
      [19.5, 28, 46.4].forEach(function (y) { P('M' + f(x - 1.1) + ' ' + f(y) + 'h2.2v1.1h-2.2Z', 'copper'); K('M' + f(x - 1.1) + ' ' + f(y + 0.55) + 'h2.2', 'copper', 0.1); });
      circ(x, 13.2, 3.55, 'stock'); S(X.crystalD(x, 13.2, 3.3, 7, { n: 2 }), c.foil, 0.42); circ(x, 13.2, 0.75, 'ember');
      fist(x - 0.1, 38.6, c.body, c.foil, -1);
    }
    function clasp(c) { circ(34, 37.2, 1.75, 'stock'); circ(34, 37.2, 1.45, c.foil); circ(34, 37.2, 0.72, 'ember'); }

    /* the queen: long hair, a circlet with a crystal, a bodice, a necklace, an edelweiss */
    function queenHair(p) {
      P('M0 -9.8C4.7 -9.8 7.0 -6.5 6.7 -2.6C6.5 .6 7.0 4.2 8.4 7.4C9.3 9.6 8.7 11.8 6.7 12.6C5.6 13 4.4 12.6 3.9 11.7L3.3 6.4L-3.3 6.4L-3.9 11.7C-4.4 12.6 -5.6 13 -6.7 12.6C-8.7 11.8 -9.3 9.6 -8.4 7.4C-7.0 4.2 -6.5 .6 -6.7 -2.6C-7.0 -6.5 -4.7 -9.8 0 -9.8Z', p);
      SYM0(function () { D('M-5.6 -5.4C-6.6 -2 -5.6 2.6 -6.6 6.4C-7.2 8.6 -7.4 10.2 -6.4 11.8M-4.6 -1C-5.1 2.2 -4.4 5.8 -5.4 8.8C-5.8 10.2 -5.6 11.2 -5 12M-6.9 1.8C-6.9 4 -7.6 6 -8 8.2', 0.15, p); });
    }
    function queenFringe(p) {
      P('M-5 -4.1C-4.4 -7.5 -1.3 -8.4 0 -7.3C1.3 -8.4 4.4 -7.5 5 -4.1C3.7 -6 1.5 -6 .02 -5.0C-1.5 -6 -3.7 -6 -5 -4.1Z', p);
      D('M-.2 -7C-1.6 -6.5 -3 -6 -4.2 -4.9M.2 -7C1.6 -6.5 3 -6 4.2 -4.9', 0.13, p);
    }
    function queenCrown(foil, gem) {
      P('M-5.4 -5.6Q0 -4.5 5.4 -5.6L5.2 -7.0Q0 -6.0 -5.2 -7.0Z', foil);
      D('M-5.3 -6.3Q0 -5.25 5.3 -6.3', 0.1, foil);
      S('M-4.9 -6.9C-4.6 -9.6 -1.6 -10.6 0 -10.9C1.6 -10.6 4.6 -9.6 4.9 -6.9M-2.3 -6.3C-2.3 -8.4 -1.1 -9.9 0 -10.9C1.1 -9.9 2.3 -8.4 2.3 -6.3', foil, 0.5);
      [[-4.9, -6.9], [-2.3, -6.3], [2.3, -6.3], [4.9, -6.9]].forEach(function (q) { circ(q[0], q[1] - 0.15, 0.5, 'snow'); });
      circ(0, -12.6, 2.15, 'stock'); S(X.crystalD(0, -12.6, 2.0, 3, { n: 1 }), foil, 0.34);
      P(X.lozD(0, -5.6, 0.62, 0.7), gem);
    }
    function queenDress(c) {
      var m = 'M14 50L14 39.4C15.8 36.2 21 34.8 26.4 34.2L30.4 33.9C31.4 36.8 32.6 38.1 34 38.1C35.4 38.1 36.6 36.8 37.6 33.9L41.6 34.2C47 34.8 52.2 36.2 54 39.4L54 50Z';
      P('M29.6 29L29.6 34.4C31 37.5 32.6 38.6 34 38.6C35.4 38.6 37 37.5 38.4 34.4L38.4 29Z', 'snow');
      P('M29.6 29L38.4 29L38.4 31.6C36 30.4 32 30.4 29.6 31.6Z', 'shade');
      P(m, c.body); G(X.clip(m), function () { c.pat(c.patFoil); });
      /* a bodice panel down the middle and its lacing */
      P('M30.4 33.9C31.4 36.8 32.6 38.1 34 38.1C35.4 38.1 36.6 36.8 37.6 33.9L37.1 50L30.9 50Z', c.panel);
      S('M30.4 33.9C31.4 36.8 32.6 38.1 34 38.1C35.4 38.1 36.6 36.8 37.6 33.9', c.foil, 0.42);
      S('M30.7 39.5L37.3 39.5M14 39.4C15.8 36.2 21 34.8 26.4 34.2L30.4 33.9M37.6 33.9L41.6 34.2C47 34.8 52.2 36.2 54 39.4', c.foil, 0.26);
      for (var y = 40.6; y < 49; y += 1.7) S('M32.2 ' + f(y) + 'L35.8 ' + f(y + 1.1) + 'M35.8 ' + f(y) + 'L32.2 ' + f(y + 1.1), c.foil, 0.13);
      /* the necklace: a fine chain, small beads, a drop */
      S('M29.9 32.4Q34 35.8 38.1 32.4', c.foil, 0.18);
      [-3, -2, -1, 0, 1, 2, 3].forEach(function (i) { var x = 34 + i * 1.3; circ(x, 34.4 - 0.12 * i * i + (i === 0 ? 0.1 : 0) - 0.2 * Math.abs(i) * 0 , 0.32, 'snow'); });
      P('M34 34.9C34.7 35.8 34.8 36.6 34 37.1C33.2 36.6 33.3 35.8 34 34.9Z', 'ember');
    }
    function edelweiss(x, y, s, foil) {
      G('transform="translate(' + f(x) + ' ' + f(y) + ') scale(' + s + ')"', function () {
        S('M0 3.2C.3 6.4 -.4 9.4 .1 12.4', 'shade', 0.42);
        P('M.1 7.2C-1.4 6.2 -2.9 6.4 -3.6 7.4C-2.6 7.9 -1.1 8 .1 7.2Z', 'shade'); P('M.1 9.4C1.4 8.4 2.9 8.6 3.6 9.6C2.6 10.1 1.1 10.2 .1 9.4Z', 'shade');
        for (var a = 0; a < 9; a++) {
          var th = a * 2 * Math.PI / 9 + 0.2, L = 3.6 + (a % 2) * 0.5;
          G('transform="rotate(' + f(th * 180 / Math.PI) + ')"', function () { P('M0 -.9C1.5 -.8 ' + f(L - 0.4) + ' -.55 ' + f(L) + ' 0C' + f(L - 0.4) + ' .55 1.5 .8 0 .9Z', 'snow'); D('M1.0 0L' + f(L - 0.6) + ' 0', 0.1, 'snow'); });
        }
        circ(0, 0, 1.35, 'stock');
        [[0, 0], [0.75, 0.3], [-0.7, 0.35], [0.1, -0.8], [-0.4, 0.95], [0.6, -0.6], [-0.75, -0.5]].forEach(function (q) { circ(q[0], q[1], 0.36, foil); });
      });
    }

    /* the jack: a Svan felt cap, a chokha with gazyri, a lantern */
    function svanCap(c) {
      /* a round felt cap: a low dome, a braided band, and the braid crossing on the crown */
      var dome = 'M-5.95 -4.3C-6.3 -7.6 -3.6 -10.2 0 -10.2C3.6 -10.2 6.3 -7.6 5.95 -4.3C3 -3.3 -3 -3.3 -5.95 -4.3Z';
      P(dome, c.cap);
      P('M-1.2 -10.0C-3.6 -9.6 -5.6 -7.8 -5.9 -5.4C-5.2 -7.4 -3.4 -9.0 -1.2 -10.0Z', 'stock');
      P('M-5.95 -4.3C-6.25 -5.3 -6.2 -5.9 -6.05 -6.3C-3 -5.25 3 -5.25 6.05 -6.3C6.2 -5.9 6.25 -5.3 5.95 -4.3C3 -3.3 -3 -3.3 -5.95 -4.3Z', c.foil);
      var z = ''; for (var x = -5.4; x < 5.5; x += 1.08) z += (x === -5.4 ? 'M' : 'L') + f(x) + ' ' + f((Math.round((x + 5.4) / 1.08) % 2) ? -5.35 : -4.45);
      K(z, c.foil, 0.16);
      /* the braid: a cross over the crown, a ring around it, a knot on top */
      S('M0 -10.15V-6.15M-5.0 -8.0Q0 -6.6 5.0 -8.0', c.foil, 0.34);
      K('M0 -10.15V-6.15M-5.0 -8.0Q0 -6.6 5.0 -8.0', c.foil, 0.1);
      circ(0, -10.25, 0.62, c.foil);
    }
    function jackHair(p) {
      SYM0(function () { P('M-4.7 -4.4C-5.9 -3.6 -6.0 -1.2 -5.3 .6C-5.1 -.8 -4.8 -2.2 -4.2 -3.2Z', p); });
      P('M-4.9 -4.2C-3.6 -5.0 -1.6 -4.6 0 -3.6C1.2 -4.4 3.2 -4.9 4.9 -4.2C4.2 -3.0 3 -2.6 1.8 -2.8C.8 -2.9 .1 -3.3 0 -3.6C-.4 -2.9 -1.8 -2.6 -3.0 -2.7C-3.9 -2.8 -4.5 -3.3 -4.9 -4.2Z', p);
    }
    function chokha(c) {
      var m = 'M14 50L14 39.2C15.8 36 21 34.6 26.2 34L30.2 32.2L37.8 32.2L41.8 34C47 34.6 52.2 36 54 39.2L54 50Z';
      P(m, c.body);
      /* the shirt in the open V (the arkhaluk) with its high collar */
      P('M30.2 32.2L37.8 32.2L34 44.6Z', c.shirt);
      for (var y = 33.6; y < 43; y += 1.45) D('M' + f(34 - (44.6 - y) * 0.29) + ' ' + f(y) + 'L' + f(34 + (44.6 - y) * 0.29) + ' ' + f(y), 0.1, c.shirt);
      P('M30.6 29.8L37.4 29.8L37.8 32.4L30.2 32.4Z', c.shirt); K('M30.4 31.1H37.6', c.shirt, 0.12);
      /* the coat's lapels */
      S('M30.2 32.2L34 44.6L37.8 32.2', c.foil, 0.3);
      /* the gazyri: rows of small cases on each side of the chest, their caps in foil */
      [-1, 1].forEach(function (sg) {
        for (var i = 0; i < 6; i++) {
          var x0 = 34 + sg * (4.3 + i * 1.25), yt = 35.4 + i * 0.6 + (sg < 0 ? 0 : 0);
          P('M' + f(x0 - 0.48) + ' ' + f(yt + 1) + 'L' + f(x0 + 0.48) + ' ' + f(yt + 1) + 'L' + f(x0 + 0.48) + ' ' + f(yt + 5.2) + 'L' + f(x0 - 0.48) + ' ' + f(yt + 5.2) + 'Z', c.tube);
          P('M' + f(x0 - 0.58) + ' ' + f(yt) + 'L' + f(x0 + 0.58) + ' ' + f(yt) + 'L' + f(x0 + 0.58) + ' ' + f(yt + 1.15) + 'L' + f(x0 - 0.58) + ' ' + f(yt + 1.15) + 'Z', c.foil);
          circ(x0, yt - 0.2, 0.33, c.foil);
        }
        S('M' + f(34 + sg * 3.9) + ' 41.3L' + f(34 + sg * 11.2) + ' 44.4', c.foil, 0.2);
      });
      /* the belt with its buckle shows under the V */
      P('M14 46.2L54 46.2L54 47.6L14 47.6Z', 'stock'); P('M14 46.4L54 46.4L54 47.4L14 47.4Z', c.foil); K('M14 46.9H54', c.foil, 0.1);
      P('M32.6 45.9L35.4 45.9L35.4 48.1L32.6 48.1Z', 'stock'); S('M32.75 46.05L35.25 46.05L35.25 47.95L32.75 47.95Z', c.foil, 0.28);
    }
    function lantern(x, y, c) {
      /* the glow first, under everything else on this half */
      var gid = X.uid(); X.def('<radialGradient id="' + gid + '"><stop offset="0" stop-color="#FFB46E" stop-opacity=".5"/><stop offset=".45" stop-color="#FF8A4C" stop-opacity=".16"/><stop offset="1" stop-color="#FF8A4C" stop-opacity="0"/></radialGradient>');
      X.zo(false); P('M' + f(x - 9) + ' ' + f(y + 5.6) + 'a9 9 0 1 0 18 0a9 9 0 1 0 -18 0Z', 'url(#' + gid + ')'); X.zo(true);
      /* the sleeve rises from the shoulder behind the lantern; the wrist shows above the cap, behind the ring */
      P('M' + f(x - 1.9) + ' ' + f(y + 2) + 'L' + f(x + 1.9) + ' ' + f(y + 2) + 'L' + f(x + 3.4) + ' 40L' + f(x - 1.6) + ' 40Z', c.body);
      S('M' + f(x - 1.9) + ' ' + f(y + 2) + 'L' + f(x - 1.6) + ' 40M' + f(x + 1.9) + ' ' + f(y + 2) + 'L' + f(x + 3.4) + ' 40', c.foil, 0.22);
      P('M' + f(x - 1.25) + ' ' + f(y - 1.2) + 'L' + f(x + 1.25) + ' ' + f(y - 1.2) + 'L' + f(x + 1.35) + ' ' + f(y + 2.2) + 'L' + f(x - 1.35) + ' ' + f(y + 2.2) + 'Z', 'shade');
      P('M' + f(x - 2.05) + ' ' + f(y + 0.5) + 'L' + f(x + 2.05) + ' ' + f(y + 0.5) + 'L' + f(x + 2.1) + ' ' + f(y + 1.7) + 'L' + f(x - 2.1) + ' ' + f(y + 1.7) + 'Z', c.foil);
      /* the fist around the ring */
      P('M' + f(x - 1.75) + ' ' + f(y - 0.9) + 'C' + f(x - 1.95) + ' ' + f(y - 2.5) + ' ' + f(x - 0.9) + ' ' + f(y - 3.3) + ' ' + f(x + 0.2) + ' ' + f(y - 3.2) + 'C' + f(x + 1.5) + ' ' + f(y - 3.1) + ' ' + f(x + 2.1) + ' ' + f(y - 2.2) + ' ' + f(x + 1.95) + ' ' + f(y - 1.0) + 'C' + f(x + 1.85) + ' ' + f(y - 0.2) + ' ' + f(x + 1.2) + ' ' + f(y + 0.15) + ' ' + f(x + 0.3) + ' ' + f(y + 0.1) + 'L' + f(x - 1.0) + ' ' + f(y + 0.05) + 'C' + f(x - 1.5) + ' ' + f(y + 0.0) + ' ' + f(x - 1.75) + ' ' + f(y - 0.4) + ' ' + f(x - 1.75) + ' ' + f(y - 0.9) + 'Z', 'snow');
      D('M' + f(x - 0.4) + ' ' + f(y - 3.0) + 'C' + f(x - 0.6) + ' ' + f(y - 2.0) + ' ' + f(x - 0.5) + ' ' + f(y - 0.9) + ' ' + f(x - 0.2) + ' ' + f(y - 0.1) + 'M' + f(x + 0.6) + ' ' + f(y - 3.0) + 'C' + f(x + 0.45) + ' ' + f(y - 2.0) + ' ' + f(x + 0.6) + ' ' + f(y - 0.9) + ' ' + f(x + 0.85) + ' ' + f(y - 0.1), 0.13, 'snow');
      P('M' + f(x - 1.75) + ' ' + f(y - 1.5) + 'C' + f(x - 0.9) + ' ' + f(y - 2.1) + ' ' + f(x + 0.3) + ' ' + f(y - 1.9) + ' ' + f(x + 1.0) + ' ' + f(y - 1.2) + 'C' + f(x + 0.4) + ' ' + f(y - 0.9) + ' ' + f(x - 0.9) + ' ' + f(y - 0.8) + ' ' + f(x - 1.75) + ' ' + f(y - 0.7) + 'Z', 'shade');
      /* the ring, the cap, the glass with the flame, the cage, the base */
      ring(x, y + 1.05, 0.8, c.foil, 0.3);
      P('M' + f(x - 2.7) + ' ' + f(y + 3.9) + 'L' + f(x - 1.5) + ' ' + f(y + 2.0) + 'L' + f(x + 1.5) + ' ' + f(y + 2.0) + 'L' + f(x + 2.7) + ' ' + f(y + 3.9) + 'Z', c.foil);
      P('M' + f(x - 2.3) + ' ' + f(y + 3.9) + 'L' + f(x + 2.3) + ' ' + f(y + 3.9) + 'L' + f(x + 2.1) + ' ' + f(y + 10.0) + 'L' + f(x - 2.1) + ' ' + f(y + 10.0) + 'Z', 'gold');
      P('M' + f(x - 2.3) + ' ' + f(y + 3.9) + 'L' + f(x + 2.3) + ' ' + f(y + 3.9) + 'L' + f(x + 2.2) + ' ' + f(y + 6.0) + 'Q' + f(x) + ' ' + f(y + 8.6) + ' ' + f(x - 2.2) + ' ' + f(y + 6.0) + 'Z', 'ember');
      P('M' + f(x) + ' ' + f(y + 4.9) + 'C' + f(x + 1.15) + ' ' + f(y + 6.4) + ' ' + f(x + 1.05) + ' ' + f(y + 8.1) + ' ' + f(x) + ' ' + f(y + 8.6) + 'C' + f(x - 1.05) + ' ' + f(y + 8.1) + ' ' + f(x - 1.15) + ' ' + f(y + 6.4) + ' ' + f(x) + ' ' + f(y + 4.9) + 'Z', 'snow');
      S('M' + f(x - 2.3) + ' ' + f(y + 3.9) + 'L' + f(x - 2.1) + ' ' + f(y + 10.0) + 'M' + f(x + 2.3) + ' ' + f(y + 3.9) + 'L' + f(x + 2.1) + ' ' + f(y + 10.0) + 'M' + f(x - 2.25) + ' ' + f(y + 7.0) + 'H' + f(x + 2.25), c.foil, 0.34);
      P('M' + f(x - 2.8) + ' ' + f(y + 9.9) + 'L' + f(x + 2.8) + ' ' + f(y + 9.9) + 'L' + f(x + 2.3) + ' ' + f(y + 11.3) + 'L' + f(x - 2.3) + ' ' + f(y + 11.3) + 'Z', c.foil);
    }

    /* ---------- the twelve ---------- */
    var KING = { S: { foil: 'silver', body: 'dusk', cap: 'dusk', hair: 'silver', beard: 'point', t: 0.5, pat: lattice, patFoil: 'silver' },
      H: { foil: 'copper', body: 'ember', cap: 'emberD', hair: 'copper', beard: 'square', t: -0.5, pat: lattice, patFoil: 'copper', flip: true },
      D: { foil: 'copper', body: 'snow', cap: 'ember', hair: 'copper', beard: 'fork', t: 0.5, pat: dots, patFoil: 'ember' },
      C: { foil: 'silver', body: 'dusk', cap: 'duskL', hair: 'silver', beard: 'fork', t: -0.5, pat: stripes, patFoil: 'silver', flip: true } };
    var QUEEN = { S: { foil: 'silver', body: 'dusk', panel: 'snow', hair: 'silver', t: -0.5, pat: flowers, patFoil: 'silver', flip: true },
      H: { foil: 'copper', body: 'ember', panel: 'snow', hair: 'copper', t: 0.5, pat: flowers, patFoil: 'copper' },
      D: { foil: 'copper', body: 'snow', panel: 'ember', hair: 'copper', t: -0.5, pat: dots, patFoil: 'ember', flip: true },
      C: { foil: 'silver', body: 'duskL', panel: 'snow', hair: 'silver', t: 0.5, pat: lattice, patFoil: 'silver' } };
    var JACK = { S: { foil: 'silver', body: 'dusk', shirt: 'snow', tube: 'snow', cap: 'duskL', hair: 'silver', t: 0.5 },
      H: { foil: 'copper', body: 'ember', shirt: 'snow', tube: 'snow', cap: 'emberD', hair: 'copper', t: -0.5, flip: true },
      D: { foil: 'copper', body: 'snow', shirt: 'ember', tube: 'dusk', cap: 'dusk', hair: 'copper', t: 0.5 },
      C: { foil: 'silver', body: 'duskL', shirt: 'snow', tube: 'snow', cap: 'dusk', hair: 'silver', t: -0.5, flip: true } };
    function skyStars() { stars([[17.6, 12.4, 1.15], [25.6, 10.4, 0.22], [44.8, 26.4, 0.85], [51, 31.4, 0.2], [16.6, 29.6, 0.2], [45.4, 10.9, 0.2], [24.2, 27.6, 0.18], [51.2, 21.4, 0.22], [18.4, 22.4, 0.16]]); }
    X.COURT.K = function (s, o) {
      var c = KING[s]; P(PANEL, 'sky'); X.zo(true);
      halves(function () {
        skyStars(); X.pip(s, 47.6, 15.4, 7.2, false, X.suitCol(s, o));
        kingRobe(c); clasp(c); sceptre(21.0, c);
        G('transform="translate(34 22.4)"', function () { neck(); sideHair(c.hair); head(c.t, { brow: 0.55, mouth: false }); beard(c.beard, c.hair); kingCrown(c.foil, c.cap, 'ember'); });
      }, c.flip);
      belt(c.foil, X.suitCol(s, o)); panelFrame();
    };
    X.COURT.Q = function (s, o) {
      var c = QUEEN[s]; P(PANEL, 'sky'); X.zo(true);
      halves(function () {
        skyStars(); X.pip(s, 47.6, 15.4, 7.2, false, X.suitCol(s, o));
        G('transform="translate(34 23.2)"', function () { queenHair(c.hair); });
        queenDress(c);
        G('transform="translate(34 23.2)"', function () { neck({ thin: true }); head(c.t, { brow: 0.3, browY: -0.3, lash: 1, lips: 'ember', narrow: true, chin: 7.6, mouthY: 5.0 }); queenFringe(c.hair); queenCrown(c.foil, 'ember'); });
        edelweiss(21.4, 33.2, 1.0, c.foil);
        fist(21.2, 43.2, c.body, c.foil, -1);
      }, c.flip);
      belt(c.foil, X.suitCol(s, o)); panelFrame();
    };
    X.COURT.J = function (s, o) {
      var c = JACK[s]; P(PANEL, 'sky'); X.zo(true);
      halves(function () {
        skyStars(); X.pip(s, 47.6, 15.4, 7.2, false, X.suitCol(s, o));
        chokha(c);
        G('transform="translate(34 23.4)"', function () { neck(); head(c.t, { brow: 0.36, smile: 0.6, chin: 7.5 }); jackHair(c.hair); svanCap(c); });
        lantern(21.4, 20.6, c);
      }, c.flip);
      belt(c.foil, X.suitCol(s, o)); panelFrame();
    };
  }
  if (typeof module !== 'undefined' && module.exports) module.exports = install; else install(root.NightDeck._x);
})(typeof window !== 'undefined' ? window : this);
