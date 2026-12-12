/* Effects of the Yaniv prototype: dust drifting in the lamp light, and bursts (paper dust, ink) on one canvas over the table.
   Cheap by design: 16 motes and at most 90 burst particles, plain circles and short lines, no blur. Reduced motion: none of it.
   Midnight (setStyle('night')): the motes are a few sparks rising from the stove at the lower left and dying out, and the bursts
   take the deck's colours (snow and silver for paper, ember for ink). */
var FX = (function () {
  'use strict';
  var snowC, fxC, sctx, fctx, flakes = [], parts = [], run = false, rm = false, W = 390, H = 844, lastT = 0, snowOn = true, night = false;
  var NMAP = { '#F7EFD9': '#E9EEF5', '#FFC27A': '#FFB46E', '#E2472F': '#F2552C', '#B32C1B': '#B8341A', '#FFB4A6': '#FFD0B0', '#fff': '#FFFFFF' };
  function spark(f, fresh) { f.x = 4 + Math.random() * 70; f.y = fresh ? 640 + Math.random() * 220 : 820 + Math.random() * 40; f.v = -(26 + Math.random() * 34); f.r = 0.5 + Math.random() * 0.8; f.d = Math.random() * 6.28; f.a = 0.5 + Math.random() * 0.4; f.life = 0; }
  function init(snowCanvas, fxCanvas, reduced) {
    snowC = snowCanvas; fxC = fxCanvas; rm = reduced;
    [snowC, fxC].forEach(function (c) { c.width = W * 2; c.height = H * 2; });
    sctx = snowC.getContext('2d'); fctx = fxC.getContext('2d'); sctx.scale(2, 2); fctx.scale(2, 2);
    for (var i = 0; i < 16; i++) flakes.push({ x: 70 + Math.random() * 250, y: 120 + Math.random() * 520, r: 0.5 + Math.random() * 1.0, v: -(3 + Math.random() * 7), d: Math.random() * 6.28, a: 0.12 + Math.random() * 0.25 });   // dust in the lamp light
    if (!rm) { run = true; requestAnimationFrame(frame); }
  }
  function frame(t) {
    if (!run) return;
    var dt = Math.min(0.05, (t - lastT) / 1000 || 0.016); lastT = t;
    if (!document.hidden) {
      sctx.clearRect(0, 0, W, H);
      if (snowOn) {
        if (night) {                                                     // sparks: up and to the right, a flicker, gone after about 200 px
          for (var n = 0; n < flakes.length; n++) {
            var e = flakes[n]; e.life += dt; e.y += e.v * dt; e.d += dt * 3; e.x += (Math.sin(e.d) * 10 + 9) * dt;
            if (e.y < 560 || e.x > 150) spark(e, false);
            var k = Math.max(0, Math.min(1, (840 - e.y) / 40, (e.y - 560) / 120)) * (0.75 + 0.25 * Math.sin(e.d * 2.3));
            sctx.globalAlpha = e.a * k; sctx.fillStyle = e.y > 700 ? '#FFD39A' : '#FF8A4C'; sctx.beginPath(); sctx.arc(e.x, e.y, e.r, 0, 6.283); sctx.fill();
          }
          sctx.globalAlpha = 1;
        } else {
        sctx.fillStyle = '#FFE2B4';
        for (var i = 0; i < flakes.length; i++) {
          var f = flakes[i]; f.y += f.v * dt; f.d += dt; f.x += Math.sin(f.d) * 6 * dt;
          if (f.y < 110) { f.y = 640; f.x = 70 + Math.random() * 250; }
          sctx.globalAlpha = Math.max(0, f.a * Math.min(1, (f.y - 110) / 80, (650 - f.y) / 80)); sctx.beginPath(); sctx.arc(f.x, f.y, f.r, 0, 6.283); sctx.fill();
        }
        sctx.globalAlpha = 1;
        }
      }
      if (parts.length || fxDirty) {
        fctx.clearRect(0, 0, W, H); fxDirty = parts.length > 0;
        for (var j = parts.length - 1; j >= 0; j--) {
          var p = parts[j]; p.t += dt; if (p.t >= p.life) { parts.splice(j, 1); continue; }
          p.vy += p.g * dt; p.vx *= (1 - p.drag * dt); p.vy *= (1 - p.drag * dt); p.x += p.vx * dt; p.y += p.vy * dt;
          var k = 1 - p.t / p.life; fctx.globalAlpha = Math.min(1, k * 1.6) * p.a; fctx.fillStyle = p.c; fctx.strokeStyle = p.c;
          if (p.line) { fctx.lineWidth = p.r; fctx.lineCap = 'round'; fctx.beginPath(); fctx.moveTo(p.x, p.y); fctx.lineTo(p.x - p.vx * 0.05, p.y - p.vy * 0.05); fctx.stroke(); }
          else { fctx.beginPath(); fctx.arc(p.x, p.y, p.r * (0.5 + k * 0.5), 0, 6.283); fctx.fill(); }
        }
        fctx.globalAlpha = 1;
      }
    }
    requestAnimationFrame(frame);
  }
  var fxDirty = false;
  /* a puff: n particles from a point. o: speed, spread (0..1 of a circle), dir (radians), gravity, colours, lines */
  function burst(x, y, n, o) {
    if (rm) return; o = o || {};
    var cols = o.cols || ['#fff']; if (night) cols = cols.map(function (c) { return NMAP[c] || c; });
    for (var i = 0; i < n && parts.length < 90; i++) {
      var a = (o.dir === undefined ? Math.random() * 6.283 : o.dir + (Math.random() - 0.5) * 6.283 * (o.spread === undefined ? 1 : o.spread)), s = (o.speed || 240) * (0.35 + Math.random() * 0.65);
      parts.push({ x: x + (Math.random() - 0.5) * (o.w || 0), y: y + (Math.random() - 0.5) * (o.h || 0), vx: Math.cos(a) * s, vy: Math.sin(a) * s, g: o.g === undefined ? 380 : o.g, drag: o.drag || 1.6,
        r: (o.r || 2.4) * (0.5 + Math.random()), life: (o.life || 0.8) * (0.6 + Math.random() * 0.6), t: 0, a: o.a || 0.95, c: cols[i % cols.length], line: !!o.lines });
    }
  }
  function setStyle(v) {
    var was = night; night = v === 'night'; if (was === night) return;
    flakes.forEach(function (f) { if (night) { f.n = flakes.indexOf(f) < 10; spark(f, true); } else { f.x = 70 + Math.random() * 250; f.y = 120 + Math.random() * 520; f.r = 0.5 + Math.random(); f.v = -(3 + Math.random() * 7); f.a = 0.12 + Math.random() * 0.25; } });
    if (night) flakes.length = Math.min(flakes.length, 10); else while (flakes.length < 16) flakes.push({ x: 70 + Math.random() * 250, y: 120 + Math.random() * 520, r: 0.5 + Math.random(), v: -(3 + Math.random() * 7), d: Math.random() * 6.28, a: 0.12 + Math.random() * 0.25 });
  }
  return { init: init, burst: burst, setStyle: setStyle, snow: function (v) { snowOn = v; }, setReduced: function (v) { rm = v; if (!v && !run) { run = true; requestAnimationFrame(frame); } if (v) { parts.length = 0; if (sctx) { sctx.clearRect(0, 0, W, H); fctx.clearRect(0, 0, W, H); } run = false; } } };
})();
