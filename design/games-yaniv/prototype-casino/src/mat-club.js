/* The card room's light at run time (design/games-yaniv/casino/README.md, "How it is made").
   The table's materials are baked pictures (casino/tools/bake.py). What cannot be baked is what moves: every card throws its shadow
   away from the lamp and carries a lit edge towards it, the gloss on a card sits where the lamp would be mirrored on the table and so
   slides over the card as the card moves, the lamp can swing, and the mirror moves a little with the hand that holds the phone.
   One lamp, one set of numbers, shared with the bake: LAMP in bake.py is the same point. */
var MAT = (function () {
  'use strict';
  var L = { x: 195, y: 440, h: 300 },        // the bulb over the table, in stage points
    G = { x: 201, y: 496 },                  // where the lamp is mirrored on the table for the eye above the player's seat
    off = 0, tx = 0, ty = 0, gx = 0, gy = 0, raf = 0, calm = false, cards = null, listeners = [];
  function f3(n) { return n.toFixed(3); }
  /* el: a card element; c: its place {x, y, r, s} on the stage */
  function cast(el, c) {
    var s = c.s || 1, a = -(c.r || 0) * Math.PI / 180, cs = Math.cos(a), sn = Math.sin(a), st = el.style;
    var dx = c.x - (L.x + off), dy = c.y - L.y, d = Math.sqrt(dx * dx + dy * dy) || 1, k = Math.min(1.15, d / L.h) / d, ux = dx * k, uy = dy * k;
    st.setProperty('--sx', f3(ux * cs - uy * sn)); st.setProperty('--sy', f3(ux * sn + uy * cs));          // away from the lamp, in the card's own frame
    var qx = (G.x + off * 0.5 - c.x) / s, qy = (G.y - c.y) / s;
    st.setProperty('--gx', (34 + qx * cs - qy * sn).toFixed(1) + 'px'); st.setProperty('--gy', (50 + qx * sn + qy * cs).toFixed(1) + 'px');
    st.setProperty('--ex', f3(-sn)); st.setProperty('--ey', f3(cs));                                      // "towards the player": where the card's thickness shows
  }
  function all() { if (cards) cards(function (el, c) { cast(el, c); }); }
  /* the lamp swings (Assaf): the pool of light is a layer that rotates about the hook; the shadows and the gloss follow it frame by frame */
  function swing(layer, glint) {
    var t0 = performance.now(), my = ++swing.run;
    (function step() {
      if (my !== swing.run) return;
      var m = getComputedStyle(layer).transform, ang = 0;
      if (m && m !== 'none') { var v = m.match(/matrix\(([^)]+)\)/); if (v) { v = v[1].split(','); ang = Math.atan2(+v[1], +v[0]); } }
      off = -Math.sin(ang) * (L.y + 260);
      if (glint) glint.style.transform = 'translateX(' + (off * 0.22).toFixed(2) + 'px)';
      all();
      if (performance.now() - t0 < 1800) requestAnimationFrame(step); else { off = 0; if (glint) glint.style.transform = ''; all(); }
    })();
  }
  swing.run = 0;
  /* the hand that holds the phone: a pointer on a desk, the tilt sensor on a phone. -1..1 on both axes, eased */
  function aim(x, y) { tx = Math.max(-1, Math.min(1, x)); ty = Math.max(-1, Math.min(1, y)); if (!raf && !calm) raf = requestAnimationFrame(ease); }
  function ease() {
    raf = 0; gx += (tx - gx) * 0.14; gy += (ty - gy) * 0.14;
    var r = document.documentElement.style; r.setProperty('--tx', gx.toFixed(3)); r.setProperty('--ty', gy.toFixed(3));
    for (var i = 0; i < listeners.length; i++) listeners[i](gx, gy);
    if (Math.abs(tx - gx) + Math.abs(ty - gy) > 0.004) raf = requestAnimationFrame(ease);
  }
  function init(stage, each) {
    cards = each;
    stage.addEventListener('pointermove', function (e) { if (e.pointerType === 'touch') return; var b = stage.getBoundingClientRect(); aim((e.clientX - b.left) / b.width * 2 - 1, (e.clientY - b.top) / b.height * 2 - 1); });
    window.addEventListener('deviceorientation', function (e) { if (e.gamma === null || e.beta === null) return; aim(e.gamma / 28, (e.beta - 42) / 28); });
  }
  return { lamp: L, cast: cast, all: all, swing: swing, init: init, aim: aim, onTilt: function (fn) { listeners.push(fn); }, setCalm: function (v) { calm = v; if (v) { tx = ty = 0; gx = gy = 0; var r = document.documentElement.style; r.setProperty('--tx', 0); r.setProperty('--ty', 0); } }, get tilt() { return { x: gx, y: gy }; } };
})();
