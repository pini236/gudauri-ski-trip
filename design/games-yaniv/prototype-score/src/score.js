/* The score display of the Yaniv test copy "prototype-score" (3.12.2026; the number wheels added 8.12.2026): six concepts and today's route behind one switch.
   Design only; the rules, the engine and the fixtures do not change: only how the score is shown.
   Every concept is the same thing at three sizes: the strip (in play, the top band), the full view (the round-end moment
   and the round table sheet) and the final view (the end of the game). game.js drives it through
   SC.build / SC.set / SC.open / SC.add / SC.zero / SC.settle / SC.close / SC.html.
   The glance every concept has to answer: who has exactly how many points, who leads, who is close to the limit, what just changed. */
var SC = (function () {
  'use strict';
  var D = null, cur = 'drum', ST = null, V = { tot: [], out: [], dl: [] }, elS, elF, isOpen = false, C = {};
  var LIST = ['drum', 'flip', 'pad', 'rank', 'snow', 'lift', 'route'];
  /* the seat colours as inks on paper (the cloth colours are too light for paper) */
  var INK = { me: '#C9610F', kudebi: '#C4402E', soliko: '#2456C9', sadzele: '#6E46C8', pirveli: '#17824F', shino: '#0E7F7A' };
  function q(r, s) { return r.querySelector(s); }
  function qa(r, s) { return Array.prototype.slice.call(r.querySelectorAll(s)); }
  function c01(t) { return Math.max(0, Math.min(1, t)); }
  function fr(v) { return c01(v / ST.limit); }
  function mk(i, ink) { return '<i class="mk ' + ST.shp[i] + '" style="--c:' + (ink ? INK[ST.id[i]] : ST.col[i]) + '"></i>'; }
  function it(r, i) { return q(r, '[data-i="' + i + '"]'); }
  function dzone(v) { return v >= ST.limit - 50; }                     // the last 50 points: one heavy round from being out
  function marks() { var m = [], L = ST.limit; for (var v = 50; v < L; v += 50) m.push(v); return m; }
  /* places: the lowest total leads; equal totals share a place; seats that are out come last */
  function rk() {
    var a = [], o = [], r = [], i; for (i = 0; i < ST.n; i++) { r[i] = 0; (V.out[i] ? o : a).push(i); }
    a.sort(function (x, y) { return V.tot[x] - V.tot[y] || x - y; }); o.sort(function (x, y) { return V.tot[x] - V.tot[y] || x - y; });
    a.forEach(function (s, j) { r[s] = j > 0 && V.tot[s] === V.tot[a[j - 1]] ? r[a[j - 1]] : j + 1; });
    var open = a.length > 1 && V.tot[a[0]] !== V.tot[a[a.length - 1]];
    return { r: r, order: a.concat(o), lead: open ? a.filter(function (s) { return r[s] === 1; }) : (a.length === 1 && ST.n > 1 ? a : []) };
  }
  function dlText(d) { return !d ? '' : d.g === 0 ? '0' : (d.g > 0 ? '+' : '−') + Math.abs(d.g); }
  function dlCls(d) { return !d ? '' : d.land ? ' z ld' : d.g === 0 ? ' z' : d.red ? ' r' : d.g < 0 ? ' z' : ''; }
  function at(el) { var r = el.getBoundingClientRect(), s = D.stage.getBoundingClientRect(), k = D.K(); return { x: (r.left + r.width / 2 - s.left) / k, y: (r.top + r.height / 2 - s.top) / k }; }
  function re(el, cls) { el.classList.remove(cls); void el.offsetWidth; el.classList.add(cls); }
  function wait(ms) { return D.sleep(D.RM() ? Math.min(ms, 60) : ms); }

  /* ================= 0. the number wheels (8.12.2026): a paper drum of numerals per seat; the wheels turn one point at a time and click =================
     Pini's words: "a spiral of numbers that rotates, and you hear ticks when a number changes for people".
     Three wheels behind one paper window (hundreds, tens, units). A wheel is four numerals placed on a cylinder; the last wheel turns with the
     score, the others turn only while the wheel after them passes from 9 to 0, as in a counter. Up turns one way and down the other. */
  var DA = 0.85, LAST = null, tagT = 0;                                   // the angle between two numerals on the drum
  var WH = '<i class="w"><s></s><s></s><s></s><s></s></i>';
  function drumHTML() { return '<span class="dm"><span class="ws">' + WH + WH + WH + '</span><i class="sh"></i></span>'; }
  function glyph(j, k) { return k < 0 ? '' : String(k % 10); }
  /* draw the wheels of one drum at value x (x may stand between two numbers while the drum turns); dt in ms tells how fast it is turning */
  function roll(dm, x, dt) {
    var ws = dm._w || (dm._w = qa(dm, '.w')), n = ws.length, j, c; x = Math.max(0, x); dm._p = dm._p || [];
    for (j = 0; j < n; j++) {
      var p = Math.pow(10, j), pos = j === 0 ? x : Math.floor(x / p + 1e-9) + Math.max(0, (x % p) - (p - 1)), k = Math.floor(pos + 1e-6), f = Math.max(0, pos - k), w = ws[n - 1 - j], cells = w.children;
      if (dt !== undefined) { var fast = dt > 0 && Math.abs(pos - (dm._p[j] === undefined ? pos : dm._p[j])) / dt * 1000 > 26; if (fast !== !!w._f) { w._f = fast; w.classList.toggle('sp', fast); } }
      dm._p[j] = pos;
      for (c = 0; c < 4; c++) {
        var s = cells[c], g = glyph(j, k + c - 1), th = (c - 1 - f) * DA;
        var z = j > 0 && k + c - 1 === 0; if (s._g !== g) { s._g = g; s.textContent = g; } if (s._z !== z) { s._z = z; s.classList.toggle('z', z); }
        if (g === '' || Math.abs(th) >= 1.52) { if (s._h !== 1) { s._h = 1; s.style.opacity = 0; } continue; }
        var cs = Math.cos(th); s._h = 0; s.style.opacity = (0.2 + 0.8 * cs * cs).toFixed(3);
        s.style.transform = 'translateY(calc(var(--dh)*' + (Math.sin(th) / DA).toFixed(4) + ')) scaleY(' + cs.toFixed(4) + ')';
      }
    }
  }
  function eo(u) { return 1 - (1 - u) * (1 - u); }                         // the end is slow: the last points are heard one by one
  function eio(u) { return u * u * (3 - 2 * u); }
  /* turn a drum from one value to another. step(v, last) is called once for every whole number passed */
  function turn(dm, from, to, ms, ease, step, alive) {
    return new Promise(function (res) {
      var dir = to > from ? 1 : -1, last = Math.round(from), end = Math.round(to), fin = false;
      function done(ok) { if (fin) return; fin = true; while (step && last !== end) { last += dir; step(last, last === end); } roll(dm, to, 0); res(ok !== false); }
      ms = D.mt(ms); if (!ms || ms < 2 || from === to) return done();
      var t0 = performance.now(), lt = t0; setTimeout(done, ms + 500);
      (function f(now) {
        if (fin) return; if (!dm.isConnected || (alive && !alive())) { fin = true; return res(false); }
        var u = D.mt(1) ? Math.min(1, (now - t0) / ms) : 1, x = from + (to - from) * ease(u);
        roll(dm, x, now - lt); lt = now;
        var v = dir > 0 ? Math.floor(x + 1e-6) : Math.ceil(x - 1e-6);
        while (step && last !== v && last !== end) { last += dir; step(last, last === end); }
        if (u < 1) requestAnimationFrame(f); else done();
      })(t0);
    });
  }
  /* the wheel passes its stop by a fifth of a numeral and falls back into it */
  async function seat(dm, to, dir) { await turn(dm, to, to + 0.2 * dir, 70, eo); await turn(dm, to + 0.2 * dir, to, 150, eio); }
  function gauge(e, v) { var u = q(e, 'u'); if (u) u.style.width = fr(v) * 100 + '%'; }
  /* one click per point; never closer than 38 ms; every tenth point is the lower knock of the next wheel moving */
  function clicks(r, i, me, down) {
    var e = it(r, i), lastS = -1e9, lastH = -1e9, k = 0;
    return function (v, last) {
      V.tot[i] = v; gauge(e, v); e.classList.toggle('dz', !V.out[i] && dzone(v));
      var now = performance.now(), ten = down ? v % 10 === 9 : v % 10 === 0;
      if (last || !(ten || now - lastS >= 38)) return;
      lastS = now; D.AU.play(down ? 'drumDn' : ten ? 'drumTok' : 'drumTick', k++);
      if (me && now - lastH >= 64) { lastH = now; D.AU.vib('tick'); }
    };
  }
  function drumMark(e, i, k) { e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i])); if (!C.drum.hold) e.classList.toggle('lead', k.lead.indexOf(i) >= 0); }
  C.drum = {
    net: true, hold: false,
    strip: function () {
      var n = ST.n, H = n <= 3 ? 38 : n === 4 ? 36 : n === 5 ? 32 : 27, h = '';
      for (var i = 0; i < n; i++) h += '<div class="it' + (i === 0 ? ' me' : '') + '" data-i="' + i + '" style="--c:' + ST.col[i] + '"><span class="hd">' + mk(i) + '<em dir="auto">' + ST.name[i] + '</em></span>' + drumHTML() + '<i class="mt"><i class="dzn"></i><u style="width:' + fr(V.tot[i]) * 100 + '%"></u></i><em class="dt num"></em></div>';
      return '<div class="ss" data-n="' + n + '" style="--dh:' + H + 'px;--dz:' + 5000 / ST.limit + '%">' + h + '</div>';
    },
    stripPut: function (r, i, v) { var e = it(r, i); roll(q(e, '.dm'), v); gauge(e, v); },
    stripRoll: function (r, i, from, to, ms, alive) { var e = it(r, i); return turn(q(e, '.dm'), from, to, ms, eio, function (v) { V.tot[i] = v; gauge(e, v); }, alive); },
    stripMark: function (r) {
      var k = rk(); qa(r, '.it').forEach(function (e) { var i = +e.dataset.i; if (!q(e, '.dm')._p) roll(q(e, '.dm'), V.tot[i]); drumMark(e, i, k); });
      if (LAST) {                                                        // what the last round did stays under the numbers while the next one is dealt
        var L = LAST; LAST = null; qa(r, '.it').forEach(function (e) { var i = +e.dataset.i, d = L[i], dt = q(e, '.dt'); if (!d || V.out[i]) return; dt.textContent = dlText(d); dt.className = 'dt num on' + dlCls(d); });
        clearTimeout(tagT); tagT = setTimeout(function () { qa(r, '.dt.on').forEach(function (x) { x.classList.remove('on'); }); }, 7000);
      }
    },
    full: function (h) {
      var n = ST.n, cols = n <= 3 ? n : n === 4 ? 2 : 3, rows = Math.ceil(n / cols), k = Math.min(1.5, (362 - (cols - 1) * 10) / cols / 114, (h - (rows - 1) * 10) / rows / 140), o = '';
      for (var i = 0; i < n; i++) o += '<div class="du' + (i === 0 ? ' me' : '') + '" data-i="' + i + '" style="--c:' + ST.col[i] + '"><div class="hd">' + mk(i) + '<span dir="auto">' + ST.name[i] + '</span><i class="pl num"></i></div>' + drumHTML() + '<div class="ft"><i class="mt"><i class="dzn"></i><u style="width:' + fr(V.tot[i]) * 100 + '%"></u></i><em class="dt num"></em></div></div>';
      return '<div class="db" style="--k:' + k.toFixed(3) + ';--dz:' + 5000 / ST.limit + '%;max-width:' + Math.ceil(cols * (114 * k + 10) + 2) + 'px">' + o + '</div>';
    },
    put: function (r, i, v) { var e = it(r, i); roll(q(e, '.dm'), v); gauge(e, v); },
    mark: function (r) {
      var k = rk(); qa(r, '.du').forEach(function (e) {
        var i = +e.dataset.i, d = V.dl[i], dt = q(e, '.dt'), dm = q(e, '.dm'); if (!dm._p) roll(dm, V.tot[i]);
        drumMark(e, i, k); if (!C.drum.hold) q(e, '.pl').textContent = V.out[i] || e.classList.contains('lead') ? '' : k.r[i];
        dt.textContent = V.out[i] ? D.T('out') : dlText(d); dt.className = 'dt num' + (V.out[i] ? ' o' : dlCls(d));
      });
    },
    /* a seat's points: its own cards click in one by one; a caught caller's thirty then comes as three full turns of the last wheel, a heavy knock for every ten */
    run: async function (r, i, from, gain, info) {
      var e = it(r, i), dm = q(e, '.dm'), to = from + gain, pen = info.red ? Math.min(info.pen || 30, gain) : 0, own = gain - pen, dt;
      C.drum.hold = true; V.dl[i] = { g: gain, red: info.red }; C.drum.mark(r); e.classList.add('act'); dt = q(e, '.dt');
      if (D.RM()) { V.tot[i] = to; C.drum.put(r, i, to); e.classList.toggle('dz', dzone(to)); D.AU.play(pen ? 'drumTen' : 'drumStop'); if (info.me || pen) D.AU.vib('thump'); await wait(140); e.classList.remove('act'); return; }
      re(dt, 'pop');
      if (own > 0) await turn(dm, from, from + own, Math.min(1000, 300 + own * 18), pen ? eio : eo, clicks(r, i, info.me));
      if (pen) {
        if (own > 0) await D.sleep(190);
        var base = clicks(r, i, info.me), n10 = 0;
        e.classList.add('hit');
        await turn(dm, from + own, to, pen * 31, function (u) { return u; }, function (v, last) {
          base(v, last || (v - from - own) % 10 === 0);
          if ((v - from - own) % 10 === 0) { n10++; D.AU.play('drumTen', n10); re(e, 'kn'); if (last) D.AU.vib('thump'); }
        });
        e.classList.remove('hit');
      }
      await seat(dm, to, 1); if (!pen) { D.AU.play('drumStop'); if (info.me) D.AU.vib('thump'); }
      e.classList.remove('act');
    },
    /* an exact landing: the drum runs free, backward, down to the half, and is caught there */
    land: async function (r, i, from, to) {
      var e = it(r, i), dm = q(e, '.dm');
      if (D.RM()) { V.tot[i] = to; C.drum.put(r, i, to); e.classList.toggle('dz', dzone(to)); D.AU.play('drumStop'); await wait(140); return; }
      e.classList.add('act', 'fall');
      await turn(dm, from, to, Math.min(1100, 500 + (from - to) * 5), eio, clicks(r, i, false, true));
      await seat(dm, to, -1); D.AU.play('drumStop'); re(dm, 'zr');
      e.classList.remove('act', 'fall');
    },
    out: async function (r, i) { var e = it(r, i); e.classList.add('out'); if (!D.RM()) re(q(e, '.dm'), 'lock'); D.AU.play('drumLock'); await wait(220); },
    settle: async function (r) {
      var had = qa(r, '.du.lead').map(function (e) { return e.dataset.i; }).join(); C.drum.hold = false; C.drum.mark(r);
      var now = qa(r, '.du.lead'), has = now.map(function (e) { return e.dataset.i; }).join();
      if (had !== has && has !== '') { D.AU.play('join'); if (!D.RM()) now.forEach(function (e) { re(q(e, '.pl'), 'pop'); re(q(e, '.dm'), 'zr'); }); await wait(340); }
      LAST = V.dl.slice();
    }
  };

  /* ================= 1. the ranked table: rows in order of place, a bar toward the limit, rows change places ================= */
  C.rank = {
    strip: function () {
      var o = rk().order;
      return '<div class="ss">' + o.map(function (i) { return '<div class="it" data-i="' + i + '" style="--c:' + ST.col[i] + '"><span>' + mk(i) + '<b class="num">' + V.tot[i] + '</b></span><i class="br"><u style="width:' + fr(V.tot[i]) * 100 + '%"></u></i></div>'; }).join('') + '</div>';
    },
    stripPut: function (r, i, v) { var e = it(r, i); q(e, 'b').textContent = v; q(e, 'u').style.width = fr(v) * 100 + '%'; },
    stripMark: function (r) {
      var k = rk(), have = qa(r, '.it').map(function (e) { return +e.dataset.i; }).join(), want = k.order.join();
      if (have !== want) r.innerHTML = C.rank.strip();
      qa(r, '.it').forEach(function (e) { var i = +e.dataset.i; e.classList.toggle('lead', k.lead.indexOf(i) >= 0); e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i])); });
    },
    full: function (h) {
      var p = Math.min(56, Math.floor(h / ST.n)), o = rk().order, tk = marks().map(function (m) { return '<i class="tk' + (m === ST.limit / 2 ? ' m' : '') + '" style="inset-inline-start:' + m / ST.limit * 100 + '%"></i>'; }).join('');
      C.rank.p = p;
      return '<div class="rt2" style="height:' + p * ST.n + 'px;--dz:' + 5000 / ST.limit + '%">' + o.map(function (i, s) {
        return '<div class="rr" data-i="' + i + '" data-s="' + s + '" style="--c:' + ST.col[i] + ';height:' + (p - 6) + 'px;transform:translateY(' + s * p + 'px)"><i class="pl num"></i>' + mk(i) + '<span class="nm">' + ST.name[i] + '</span><i class="br"><i class="dzn"></i><u style="width:' + fr(V.tot[i]) * 100 + '%"></u>' + tk + '</i><em class="dt num"></em><b class="v num">' + V.tot[i] + '</b></div>';
      }).join('') + '</div>';
    },
    put: function (r, i, v) { var e = it(r, i); q(e, '.v').textContent = v; q(e, 'u').style.width = fr(v) * 100 + '%'; },
    mark: function (r, move) {
      var k = rk(), p = C.rank.p, moved = false;
      k.order.forEach(function (i, s) {
        var e = it(r, i); if (!move && C.rank.held) { s = +e.dataset.s; }
        if (+e.dataset.s !== s) { moved = true; e.style.zIndex = +e.dataset.s > s ? 3 : 1; }
        e.dataset.s = s; e.style.transition = move && !D.RM() ? 'transform 520ms cubic-bezier(.2,1.1,.3,1),background .3s,border-color .3s,opacity .3s' : 'background .3s,border-color .3s,opacity .3s';
        e.style.transform = 'translateY(' + s * p + 'px)';
        var pl = q(e, '.pl'), t = V.out[i] ? '' : String(k.r[i]); if ((move || !C.rank.held) && pl.textContent !== t) { pl.textContent = t; if (move) re(pl, 'pop'); }
        e.classList.toggle('lead', k.lead.indexOf(i) >= 0); e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i]));
        var d = V.dl[i], dt = q(e, '.dt'); dt.textContent = V.out[i] ? D.T('out') : dlText(d); dt.className = 'dt num' + (V.out[i] ? ' o' : dlCls(d));
      });
      return moved;
    },
    settle: async function (r) { C.rank.held = false; if (C.rank.mark(r, true)) { D.AU.play('sortS'); await wait(540); D.AU.play('clunk'); } }
  };

  /* ================= 2. the flip board: a unit of paper numerals per seat, the numerals flap over ================= */
  function digs(v) { var s = String(Math.max(0, v)); while (s.length < 3) s = ' ' + s; return s.split(''); }
  function plate(ch) { return '<b class="p' + (ch === ' ' ? ' e' : '') + '"><i class="t"><s>' + ch + '</s></i><i class="b"><s>' + ch + '</s></i></b>'; }
  function plates(e, v, hard) {
    var d = digs(v); qa(e, '.p').forEach(function (p, j) {
      var s = qa(p, 's'); if (s[0].textContent === d[j]) return;
      s[0].textContent = d[j]; s[1].textContent = d[j]; p.classList.toggle('e', d[j] === ' ');
      if (!D.RM()) { var a = p.classList.contains('fk') ? 'fk2' : 'fk'; p.classList.remove('fk', 'fk2', 'sd'); p.classList.add(a); }
    });
  }
  C.flip = {
    strip: function () { var h = ''; for (var i = 0; i < ST.n; i++) h += '<div class="it" data-i="' + i + '" style="--c:' + ST.col[i] + '">' + mk(i) + '<span class="pl" style="direction:ltr">' + digs(V.tot[i]).map(plate).join('') + '</span></div>'; return '<div class="ss">' + h + '</div>'; },
    stripPut: function (r, i, v) { plates(it(r, i), v); },
    stripMark: function (r) { var k = rk(); qa(r, '.it').forEach(function (e) { var i = +e.dataset.i; e.classList.toggle('lead', k.lead.indexOf(i) >= 0); e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i])); }); },
    full: function (h) {
      var n = ST.n, cols = n <= 3 ? n : n === 4 ? 2 : 3, rows = Math.ceil(n / cols), k = Math.min(1.34, (362 - (cols - 1) * 10) / cols / 114, (h - (rows - 1) * 10) / rows / 124), o = '';
      for (var i = 0; i < n; i++) o += '<div class="fu" data-i="' + i + '" style="--c:' + ST.col[i] + '"><div class="hd">' + mk(i) + '<span>' + ST.name[i] + '</span></div><div class="pl" style="direction:ltr">' + digs(V.tot[i]).map(plate).join('') + '</div><div class="ft"><i class="mt"><i class="dzn"></i><u style="width:' + fr(V.tot[i]) * 100 + '%"></u></i><em class="dt num"></em></div></div>';
      return '<div class="fb" style="--k:' + k.toFixed(3) + ';--dz:' + 5000 / ST.limit + '%;max-width:' + Math.ceil(cols * (114 * k + 10) + 2) + 'px">' + o + '</div>';
    },
    put: function (r, i, v, hard) { var e = it(r, i); plates(e, v, hard); q(e, 'u').style.width = fr(v) * 100 + '%'; },
    mark: function (r) {
      var k = rk(); qa(r, '.fu').forEach(function (e) {
        var i = +e.dataset.i, d = V.dl[i], dt = q(e, '.dt'); e.classList.toggle('lead', k.lead.indexOf(i) >= 0); e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i]));
        dt.textContent = V.out[i] ? D.T('out') : dlText(d); dt.className = 'dt num' + (V.out[i] ? ' o' : dlCls(d));
      });
    },
    tick: function (i, k) { D.AU.play('flap', k); },
    stop: function (r, i) { C.flip.put(r, i, V.tot[i], true); qa(it(r, i), '.p').forEach(function (p) { if (!D.RM()) re(p, 'sd'); }); D.AU.play('flapEnd'); }
  };

  /* ================= 3. the snow stakes: a measuring stake per seat, the snow is the score, the limit is the top of the stake ================= */
  C.snow = {
    strip: function () { var h = ''; for (var i = 0; i < ST.n; i++) h += '<div class="it" data-i="' + i + '" style="--c:' + ST.col[i] + '"><i class="pl"><u style="height:' + fr(V.tot[i]) * 100 + '%"></u></i><span>' + mk(i) + '<b class="num">' + V.tot[i] + '</b></span></div>'; return '<div class="ss">' + h + '</div>'; },
    stripPut: function (r, i, v) { var e = it(r, i); q(e, 'b').textContent = v; q(e, 'u').style.height = fr(v) * 100 + '%'; },
    stripMark: function (r) { var k = rk(); qa(r, '.it').forEach(function (e) { var i = +e.dataset.i; e.classList.toggle('lead', k.lead.indexOf(i) >= 0); e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i])); }); },
    full: function (h) {
      var n = ST.n, PH = h - 42 - 56, w = Math.min(72, Math.floor(332 / n)), L = ST.limit, o = '', ax = '';
      C.snow.PH = PH;
      marks().concat([L]).forEach(function (m) { ax += '<i class="gl' + (m === L ? ' lim' : m === L / 2 ? ' m' : '') + '" style="bottom:' + (42 + m / L * PH) + 'px"><b class="num">' + m + '</b></i>'; });
      for (var i = 0; i < n; i++) {
        var hp = Math.max(4, fr(V.tot[i]) * PH), inn = hp > PH - 46;
        o += '<div class="sn' + (inn ? ' in' : '') + '" data-i="' + i + '" style="--c:' + ST.col[i] + ';width:' + w + 'px"><div class="pit" style="height:' + PH + 'px"><i class="pole" style="--sg:' + (PH * 25 / L).toFixed(2) + 'px"></i><i class="snw" style="height:' + hp + 'px"></i><div class="top" style="bottom:' + (inn ? hp - 52 : hp) + 'px"><em class="dt num"></em><b class="v num">' + V.tot[i] + '</b></div></div><div class="ft">' + mk(i) + '<span>' + ST.name[i] + '</span></div></div>';
      }
      return '<div class="snf" style="--ph:' + PH + 'px">' + ax + '<div class="cols">' + o + '</div></div>';
    },
    put: function (r, i, v) { var e = it(r, i), hp = Math.max(4, Math.min(1.06, v / ST.limit) * C.snow.PH), inn = hp > C.snow.PH - 46; q(e, '.snw').style.height = hp + 'px'; q(e, '.top').style.bottom = (inn ? hp - 52 : hp) + 'px'; e.classList.toggle('in', inn); q(e, '.v').textContent = v; },
    mark: function (r) {
      var k = rk(); qa(r, '.sn').forEach(function (e) {
        var i = +e.dataset.i, d = V.dl[i], dt = q(e, '.dt'); e.classList.toggle('lead', k.lead.indexOf(i) >= 0); e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i]));
        dt.textContent = V.out[i] ? D.T('out') : dlText(d); dt.className = 'dt num' + (V.out[i] ? ' o' : dlCls(d));
      });
    },
    tick: function (i, k) { D.AU.play('snowStep', k); },
    stop: function (r, i) { var s = q(it(r, i), '.snw'); if (!D.RM()) re(s, 'pat'); D.AU.play('snowPat'); },
    /* an exact landing is an avalanche: the top of the snow slides off the stake */
    land: async function (r, i, from, to) {
      var e = it(r, i), pit = q(e, '.pit'), PH = C.snow.PH, a = to / ST.limit * PH, b = Math.min(1.06, from / ST.limit) * PH, dir = ST.ltr ? 1 : -1;
      if (D.RM()) { V.tot[i] = to; C.snow.put(r, i, to); return; }
      var ch = document.createElement('i'); ch.className = 'snw chunk'; ch.style.height = (b - a) + 'px'; ch.style.bottom = a + 'px'; pit.appendChild(ch);
      V.tot[i] = to; C.snow.put(r, i, to); D.AU.play('avalanche');
      var p = at(q(e, '.snw')); D.FX.burst(p.x, p.y - a / 2, 30, { speed: 150, g: 420, life: 0.9, dir: dir > 0 ? 0.5 : 2.64, spread: 0.3, w: 40, h: 30, cols: ['#F7EFD9', '#FFFDF4', '#E4DAC0'], r: 2.6 });
      await D.anim(ch, [{ transform: 'none', opacity: 1 }, { transform: 'translate(' + dir * 16 + 'px,' + (b - a) * 0.25 + 'px) rotate(' + dir * 10 + 'deg)', opacity: 1, offset: 0.3 }, { transform: 'translate(' + dir * 78 + 'px,' + (b + 30) + 'px) rotate(' + dir * 44 + 'deg)', opacity: 0 }], { duration: 700, easing: 'cubic-bezier(.5,0,.8,.5)' });
      ch.remove();
    }
  };

  /* ================= 4. lift lines: today's route, repaired: a cable per seat and the number on the cabin ================= */
  function lx(v) { var t = Math.min(1.05, Math.max(0, v / ST.limit)); return ST.ltr ? 74 + t * 258 : 292 - t * 258; }
  function sx(v) { var t = c01(v / ST.limit); return ST.ltr ? 22 + t * 268 : 292 - t * 268; }       // the strip's one cable, inside a 314 wide band
  function sy(v) { return 21 - c01(v / ST.limit) * 11; }
  C.lift = {
    strip: function () {
      var L = ST.limit, a = { x: sx(0), y: sy(0) }, z = { x: sx(L), y: sy(L) }, dz = ST.ltr ? 1 : -1, s, h = '';
      s = '<svg viewBox="0 0 314 60" aria-hidden="true"><g class="th"></g><line x1="' + a.x + '" y1="' + a.y + '" x2="' + z.x + '" y2="' + z.y + '" stroke="#F7EFD9" stroke-width="2" stroke-dasharray="5 4" stroke-linecap="round" opacity=".7"/>';
      marks().concat([L]).forEach(function (m) { var main = m === L || m === L / 2; s += '<circle cx="' + sx(m) + '" cy="' + sy(m) + '" r="' + (main ? 3.4 : 2.6) + '" fill="' + (main ? '#F7EFD9' : '#1A2A6C') + '" stroke="#F7EFD9" stroke-width="1.4"/>'; });
      s += '<path d="M' + (z.x + dz * 6) + ' ' + (z.y + 6) + 'l' + dz * 8 + '-15 ' + dz * 8 + ' 15z" fill="none" stroke="#F7EFD9" stroke-width="1.8" stroke-linejoin="round"/><path d="M' + (a.x - dz * 5) + ' ' + (a.y + 6) + 'v-7l' + -dz * 5.5 + '-4.5 ' + -dz * 5.5 + ' 4.5v7z" fill="#F7EFD9"/></svg>';
      for (var i = 0; i < ST.n; i++) h += '<div class="it" data-i="' + i + '" style="--c:' + ST.col[i] + '">' + mk(i) + '<b class="num">' + V.tot[i] + '</b></div>';
      return '<div class="ss">' + s + h + '</div>';
    },
    stripPut: function (r, i, v) { q(it(r, i), 'b').textContent = v; },
    /* the cabins hang under the cable at their true place; where two would overlap they are pushed apart and a tether shows where each belongs */
    stripMark: function (r) {
      var k = rk(), n = ST.n, G = 45, a = [], i, th = '';
      for (i = 0; i < n; i++) a.push({ i: i, x: sx(V.out[i] ? ST.limit : V.tot[i]), c: 0 });
      a.sort(function (u, v) { return u.x - v.x || (ST.ltr ? u.i - v.i : v.i - u.i); });
      function fit(K) { var w = (K.m.length - 1) * G; K.c = Math.max(22 + w / 2, Math.min(292 - w / 2, K.m.reduce(function (t, u) { return t + u.x; }, 0) / K.m.length)); return K; }
      var cl = a.map(function (u) { return fit({ m: [u] }); }), j = 0;                          // pool neighbours until no two cabins overlap
      while (j < cl.length - 1) {
        var A = cl[j], B = cl[j + 1];
        if ((B.c - (B.m.length - 1) / 2 * G) - (A.c + (A.m.length - 1) / 2 * G) < G) { A.m = A.m.concat(B.m); fit(A); cl.splice(j + 1, 1); if (j > 0) j--; } else j++;
      }
      cl.forEach(function (K) { K.m.forEach(function (u, x) { u.c = K.c + (x - (K.m.length - 1) / 2) * G; }); });
      a.forEach(function (u) {
        var e = it(r, u.i), y = sy(V.out[u.i] ? ST.limit : V.tot[u.i]);
        e.style.transform = 'translate(' + (u.c - 21) + 'px,31px)'; e.classList.toggle('lead', k.lead.indexOf(u.i) >= 0); e.classList.toggle('out', !!V.out[u.i]); e.classList.toggle('dz', !V.out[u.i] && dzone(V.tot[u.i]));
        th += '<path d="M' + u.x.toFixed(1) + ' ' + y.toFixed(1) + 'L' + u.c.toFixed(1) + ' 31" stroke="' + (V.out[u.i] ? '#7C82A0' : ST.col[u.i]) + '" stroke-width="1.6" stroke-linecap="round" fill="none"/><circle cx="' + u.x.toFixed(1) + '" cy="' + y.toFixed(1) + '" r="2.6" fill="' + (V.out[u.i] ? '#7C82A0' : ST.col[u.i]) + '"/>';
      });
      q(r, '.th').innerHTML = th;
    },
    full: function (h) {
      var n = ST.n, L = ST.limit, p = Math.min(58, Math.floor((h - 26) / n)), ch = Math.min(28, p - 17), y0 = 12, yb = y0 + n * p, dz = ST.ltr ? 1 : -1, s = '', o = '', i;
      C.lift.p = p; C.lift.ch = ch;
      s = '<svg viewBox="0 0 366 ' + h + '" aria-hidden="true"><defs><pattern id="lhz" width="6" height="6" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="2.2" height="6" fill="#F7EFD9" opacity=".2"/></pattern></defs>';
      s += '<rect x="' + Math.min(lx(L - 50), lx(L)) + '" y="' + (y0 - 4) + '" width="' + Math.abs(lx(L) - lx(L - 50)) + '" height="' + (yb - y0 + 2) + '" fill="url(#lhz)" rx="5"/>';
      marks().concat([0, L]).forEach(function (m) { s += '<line x1="' + lx(m) + '" y1="' + (y0 - 4) + '" x2="' + lx(m) + '" y2="' + (yb - 2) + '" stroke="#F7EFD9" stroke-width="' + (m === L ? 2 : 1) + '" opacity="' + (m === L ? 0.85 : 0.16) + '"/><text x="' + lx(m) + '" y="' + (yb + 14) + '" text-anchor="middle" class="axn">' + m + '</text>'; });
      for (i = 0; i < n; i++) {
        var y = y0 + i * p + 7;
        s += '<line x1="' + lx(0) + '" y1="' + y + '" x2="' + lx(L) + '" y2="' + y + '" stroke="#F7EFD9" stroke-width="1.8" stroke-dasharray="5 4" stroke-linecap="round" opacity=".55"/>';
        [L / 2, L].forEach(function (m) { s += '<circle cx="' + lx(m) + '" cy="' + y + '" r="3" fill="#F7EFD9" opacity=".85"/>'; });
        o += '<div class="lb" style="top:' + (y - 11) + 'px">' + mk(i) + '<span>' + ST.name[i] + '</span></div><div class="cb" data-i="' + i + '" style="--c:' + ST.col[i] + ';--ch:' + ch + 'px;transform:translate(' + lx(V.tot[i]) + 'px,' + y + 'px)"><div class="hang"><i class="arm"></i><div class="body">' + mk(i) + '<b class="v num">' + V.tot[i] + '</b></div></div><em class="dt num"></em></div>';
      }
      s += '<path d="M' + (lx(L) + dz * 9) + ' ' + (yb + 15) + 'l' + dz * 8 + '-15 ' + dz * 8 + ' 15z" fill="none" stroke="#F7EFD9" stroke-width="1.8" stroke-linejoin="round"/><path d="M' + (lx(0) - dz * 10) + ' ' + (yb + 15) + 'v-8l' + -dz * 6 + '-5 ' + -dz * 6 + ' 5v8z" fill="#F7EFD9"/></svg>';
      return '<div class="lf" style="height:' + h + 'px">' + s + o + '</div>';
    },
    put: function (r, i, v) { var e = it(r, i), y = 12 + i * C.lift.p + 7; e.style.transform = 'translate(' + lx(v) + 'px,' + y + 'px)'; q(e, '.v').textContent = v; },
    mark: function (r) {
      var k = rk(); qa(r, '.cb').forEach(function (e) {
        var i = +e.dataset.i, d = V.dl[i], dt = q(e, '.dt'); e.classList.toggle('lead', k.lead.indexOf(i) >= 0); e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i]));
        dt.textContent = V.out[i] ? D.T('out') : dlText(d); dt.className = 'dt num' + (V.out[i] ? ' o' : dlCls(d)); e.classList.toggle('far', (V.tot[i] / ST.limit > 0.5) === true);
      });
    },
    pre: function (r, i) { if (!D.RM()) q(it(r, i), '.hang').classList.add('go'); },
    stop: function (r, i) { var hg = q(it(r, i), '.hang'); hg.classList.remove('go'); if (!D.RM()) re(hg, 'halt'); D.AU.play('clunk'); }
  };

  /* ================= 5. the score pad: a sheet of paper, a column per seat, every round a line, the total written large ================= */
  function hatch(v) { return '<i class="ht"><u style="width:' + fr(v) * 100 + '%"></u>' + marks().map(function (m) { return '<i style="left:' + m / ST.limit * 100 + '%"></i>'; }).join('') + '</i>'; }
  var RING = 'M6 21C4 10 20 3 37 4c17 1 29 8 27 19-2 11-17 16-33 15C17 37 5 32 7 19c1-5 5-9 10-11';
  C.pad = {
    strip: function () { var h = ''; for (var i = 0; i < ST.n; i++) h += '<div class="it" data-i="' + i + '">' + mk(i, 1) + '<b class="num">' + V.tot[i] + '</b>' + hatch(V.tot[i]) + '</div>'; return '<div class="ss"><div class="slip">' + h + '</div></div>'; },
    stripPut: function (r, i, v) { var e = it(r, i); q(e, 'b').textContent = v; q(e, 'u').style.width = fr(v) * 100 + '%'; },
    stripMark: function (r) { var k = rk(); qa(r, '.it').forEach(function (e) { var i = +e.dataset.i; e.classList.toggle('lead', k.lead.indexOf(i) >= 0); e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i])); }); },
    full: function (h, mode) {
      var n = ST.n, K = Math.max(0, Math.min(mode === 'final' ? 8 : 5, Math.floor((h - 16 - 30 - 84) / 22))), i, r;
      var lines = (ST.lines || []).slice(-K);                 // each seat's total after every earlier round; the big row is the state shown
      C.pad.K = K;
      var hd = '', hs = '', now = '';
      for (i = 0; i < n; i++) hd += '<div class="c">' + mk(i, 1) + '<span>' + ST.name[i] + '</span></div>';
      for (r = 0; r < K; r++) { var ln = lines[r - (K - lines.length)]; hs += '<div class="hl">'; for (i = 0; i < n; i++) hs += '<div class="c"><b class="num">' + (ln && ln[i] !== undefined && ln[i] !== null ? ln[i] : '') + '</b></div>'; hs += '</div>'; }
      for (i = 0; i < n; i++) now += '<div class="c cl" data-i="' + i + '" style="--c:' + INK[ST.id[i]] + '"><i class="pl num"></i><svg class="ring" viewBox="0 0 70 42" preserveAspectRatio="none" aria-hidden="true"><path d="' + RING + '" pathLength="100"/></svg><b class="v num">' + V.tot[i] + '</b><em class="dt num"></em><span class="fo">' + mk(i, 1) + hatch(V.tot[i]) + '</span><svg class="xx" viewBox="0 0 60 60" preserveAspectRatio="none" aria-hidden="true"><path d="M6 8C22 22 40 40 55 53" pathLength="100"/><path d="M54 7C40 22 22 40 7 54" pathLength="100"/></svg></div>';
      return '<div class="pd' + (n >= 5 ? ' nar' : '') + '" style="--n:' + n + ';--vf:' + (n <= 4 ? 38 : n === 5 ? 34 : 28) + 'px"><i class="holes"></i><div class="hdr">' + hd + '</div><div class="hs">' + hs + '</div><div class="now">' + now + '</div><i class="pencil"><svg viewBox="0 0 74 14" aria-hidden="true"><path d="M0 7l11-5v10z" fill="#EAD9B5"/><path d="M0 7l4.4-2v4z" fill="#1A1B25"/><rect x="11" y="2" width="50" height="10" fill="#F7EFD9"/><rect x="11" y="5.3" width="50" height="3.4" fill="#E4D6B4"/><rect x="61" y="2" width="5" height="10" fill="#9AA3C7"/><rect x="66" y="2" width="8" height="10" rx="2.5" fill="#1A2A6C"/></svg></i></div>';
    },
    put: function (r, i, v) { var e = it(r, i); q(e, '.v').textContent = v; q(e, 'u').style.width = fr(v) * 100 + '%'; },
    mark: function (r, draw) {
      var k = rk(); qa(r, '.cl').forEach(function (e) {
        var i = +e.dataset.i, d = V.dl[i], dt = q(e, '.dt'), was = e.classList.contains('lead'), is = k.lead.indexOf(i) >= 0;
        e.classList.toggle('lead', is); if (is && !was && draw && !D.RM()) re(q(e, '.ring'), 'draw');
        e.classList.toggle('out', !!V.out[i]); e.classList.toggle('dz', !V.out[i] && dzone(V.tot[i]));
        q(e, '.pl').textContent = V.out[i] ? '' : k.r[i]; dt.textContent = V.out[i] ? '' : dlText(d); dt.className = 'dt num' + dlCls(d);
      });
    },
    settle: async function (r) { var had = qa(r, '.cl.lead').map(function (e) { return e.dataset.i; }).join(); C.pad.mark(r, true); var has = qa(r, '.cl.lead').map(function (e) { return e.dataset.i; }).join(); if (had !== has && has !== '') { D.AU.play('scratch', 0.3); await wait(380); } },
    zero: function (r, i) { C.pad.shift(r, i, V.tot[i], true); },
    shift: function (r, i, from, keep) {                                  // the old total moves up one line and becomes history
      var col = qa(r, '.hs .hl').map(function (l) { return l.children[i].firstChild; }), v = q(it(r, i), '.v'), ms = D.mt(240);
      function swap() { for (var j = 0; j < col.length - 1; j++) col[j].textContent = col[j + 1].textContent; if (col.length) col[col.length - 1].textContent = from; if (!keep) v.textContent = ''; }
      if (!ms || !v.animate) return swap();
      var as = col.map(function (c, j) { return c.animate([{ transform: 'none', opacity: 1 }, { transform: 'translateY(-22px)', opacity: j === 0 ? 0 : 1 }], { duration: ms, easing: 'ease-in-out', fill: 'forwards' }); });
      if (!keep) as.push(v.animate([{ transform: 'none', opacity: 1 }, { transform: 'translateY(-36px) scale(.5)', opacity: col.length ? 0.55 : 0 }], { duration: ms, easing: 'cubic-bezier(.4,0,.6,1)', fill: 'forwards' }));
      var done = false, fin = function () { if (done) return; done = true; swap(); as.forEach(function (a) { a.cancel(); }); };
      as[as.length - 1].finished.then(fin, fin); setTimeout(fin, ms + 80);
    },
    /* the pad does not count: a person writes the gain, then the new total, once */
    run: async function (r, i, from, gain, info) {
      var e = it(r, i), pd = q(r, '.pd'), pen = q(r, '.pencil'), v = q(e, '.v'), dt = q(e, '.dt'), to = from + gain, rm = D.RM();
      var pr = pd.getBoundingClientRect(), er = e.getBoundingClientRect(), k = D.K(), px = (er.left - pr.left + er.width / 2) / k, py = (er.top - pr.top) / k;
      function penTo(dx, dy, ms) { pen.style.transition = 'transform ' + D.mt(ms) + 'ms cubic-bezier(.3,.7,.3,1),opacity .2s'; pen.style.transform = 'translate(' + (px + dx) + 'px,' + (py + dy) + 'px) rotate(-38deg)'; pen.classList.add('on'); }
      C.pad.shift(r, i, from);
      penTo(10, 6, 200); await wait(300);
      /* the gain, small */
      V.dl[i] = { g: gain, red: info.red }; dt.textContent = dlText(V.dl[i]); dt.className = 'dt num' + dlCls(V.dl[i]); if (!rm) re(dt, 'wr'); D.AU.play('scratch', 0.12); penTo(26, 2, 160); await wait(200);
      /* the new total, large */
      penTo(-14, 30, 140); await wait(120);
      V.tot[i] = to; v.textContent = to; q(e, 'u').style.width = fr(to) * 100 + '%'; if (!rm) re(v, 'wr'); D.AU.play('scratch', 0.26); penTo(18, 34, 300); await wait(320);
      D.AU.play('penTap'); if (info.me) D.AU.vib('thump');
      pen.classList.remove('on');
    },
    /* an exact landing: the number is struck out and the half is written in its place */
    land: async function (r, i, from, to) {
      var e = it(r, i), v = q(e, '.v'), rm = D.RM();
      e.classList.add('strike'); D.AU.play('scratch', 0.18); await wait(360);
      var old = document.createElement('s'); old.className = 'was num'; old.textContent = from; e.appendChild(old);
      e.classList.remove('strike'); V.tot[i] = to; v.textContent = to; q(e, 'u').style.width = fr(to) * 100 + '%'; e.classList.add('landed'); if (!rm) re(v, 'wr'); D.AU.play('scratch', 0.26); await wait(340); D.AU.play('penTap');
    },
    out: async function (r, i) { var e = it(r, i); e.classList.add('out'); if (!D.RM()) re(q(e, '.xx'), 'draw'); D.AU.play('scratch', 0.22); await wait(160); D.AU.play('scratch', 0.22); }
  };
  
  /* ================= today's route (for comparison): one stitched line, a round token per seat ================= */
  function cabXY(t) { t = c01(t); return { x: ST.ltr ? 76 + t * 278 : 314 - t * 278, y: 40 - t * 24 }; }
  C.route = {
    legacy: true,
    strip: function () {
      var a = cabXY(0), z = cabXY(1), L = ST.limit, mm = L === 200 ? [0, 50, 100, 150, 200] : [0, 50, 100], h = '';
      var s = '<svg viewBox="0 0 390 54" aria-hidden="true"><line x1="' + a.x + '" y1="' + a.y + '" x2="' + z.x + '" y2="' + z.y + '" stroke="#F7EFD9" stroke-width="2" stroke-dasharray="5 4" stroke-linecap="round" opacity=".7"/>';
      mm.forEach(function (m) { var p = cabXY(m / L), main = m === L || m === L / 2; if (m > 0) s += '<circle cx="' + p.x + '" cy="' + p.y + '" r="' + (main ? 4 : 3) + '" fill="' + (main ? '#F7EFD9' : '#1A2A6C') + '" stroke="#F7EFD9" stroke-width="1.6"/>'; h += '<span class="stn num" style="left:' + p.x + 'px;top:' + (p.y - 19) + 'px">' + m + '</span>'; });
      var dz = ST.ltr ? 1 : -1;
      s += '<path d="M' + (z.x + dz * 8) + ' ' + (z.y + 7) + 'l' + (dz * 9) + '-17 ' + (dz * 9) + ' 17z" fill="none" stroke="#F7EFD9" stroke-width="2" stroke-linejoin="round"/><path d="M' + (a.x - dz * 8) + ' ' + (a.y + 7) + 'v-8l' + (-dz * 6) + '-5 ' + (-dz * 6) + ' 5v8z" fill="#F7EFD9"/></svg>';
      for (var i = 0; i < ST.n; i++) h += '<div class="cab" id="cab' + i + '" style="--c:' + ST.col[i] + ';z-index:' + (i === 0 ? 9 : 8 - i) + '"><b class="num"></b></div>';
      return '<div id="cable">' + s + h + '</div>';
    },
    move: function (i, total, ms, ease) {
      var el = $('cab' + i); if (!el) return { x: 195, y: 80 };
      var p = cabXY(total / ST.limit), out = total > ST.limit;
      el.style.transition = 'transform ' + D.mt(ms) + 'ms ' + (ease || 'linear') + ',background .4s,box-shadow .4s';
      el.style.transform = 'translate(' + (p.x + (out ? 0 : (ST.ltr ? -1 : 1) * i * 4.5 * (total === 0 ? 1 : 0))) + 'px,' + (p.y + 6) + 'px)';
      el.classList.toggle('off', out); q(el, 'b').textContent = total; V.tot[i] = total;
      var xs = []; for (var j = 0; j < ST.n; j++) xs.push([j, cabXY(V.tot[j] / ST.limit).x]); xs[i][1] = p.x;
      xs.sort(function (u, v) { return u[1] - v[1]; }); var lo = false;
      xs.forEach(function (u, k) { lo = k > 0 && Math.abs(u[1] - xs[k - 1][1]) < 26 ? !lo : false; var c = $('cab' + u[0]); if (c) c.classList.toggle('lo', lo); });
      return { x: p.x, y: 52 + p.y + 6 + ($('cable').classList.contains('big') ? 64 : 0) };
    },
    stripMark: function () {}
  };
  function $(id) { return document.getElementById(id); }

  /* ================= the driver ================= */
  function build() {
    ST = D.state(); V = { tot: ST.tot.slice(), out: ST.out.slice(), dl: [] };
    elS.dataset.c = cur; D.stage.dataset.sc = cur; elS.classList.remove('hid'); elS.innerHTML = C[cur].strip();
    if (C[cur].legacy) { for (var i = 0; i < ST.n; i++) C.route.move(i, V.tot[i], 0); } else C[cur].stripMark(elS);
  }
  var runs = {};
  /* the strip follows a change (the scoreboard and undo use this; the table's own round end uses the full view) */
  function set(i, total, ms, ease) {
    if (!ST) return { x: 195, y: 76 };
    if (C[cur].legacy) return C.route.move(i, total, ms, ease);
    var c = C[cur], from = V.tot[i], my = runs[i] = (runs[i] || 0) + 1, n = Math.abs(total - from), s = total > from ? 1 : -1, e = it(elS, i);
    function done() { V.tot[i] = total; V.out[i] = total > ST.limit; c.stripPut(elS, i, total); c.stripMark(elS); }
    ms = D.mt(ms || 0);
    if (!ms || !n) done();
    else if (c.stripRoll) c.stripRoll(elS, i, from, total, ms, function () { return my === runs[i] && elS.contains(e); }).then(function (ok) { if (ok) done(); });
    else {
      var t0 = performance.now(), last = from;
      (function f(now) {
        if (my !== runs[i] || !elS.contains(e)) return;
        var k = Math.min(1, (now - t0) / ms), v = Math.round(from + (total - from) * (k * k * (3 - 2 * k)));
        if (v !== last) { last = v; V.tot[i] = v; c.stripPut(elS, i, v); if (cur === 'lift') c.stripMark(elS); }
        if (k < 1) requestAnimationFrame(f); else done();
      })(t0);
    }
    return at(it(elS, i) || elS);
  }
  function open(st, h) {
    ST = st; V = { tot: st.tot.slice(), out: st.out.slice(), dl: [] }; isOpen = true;
    if (C[cur].legacy) { elS.dataset.c = cur; elS.innerHTML = C.route.strip(); for (var i = 0; i < ST.n; i++) C.route.move(i, V.tot[i], 0); elS.classList.add('big'); $('cable').classList.add('big'); elF.classList.remove('on'); return; }
    C.rank.held = false; elS.classList.add('hid'); elF.dataset.c = cur; elF.style.height = h + 'px'; elF.innerHTML = C[cur].full(h, 'live'); C[cur].mark(elF); C.rank.held = true;
    elF.classList.remove('on'); void elF.offsetWidth; elF.classList.add('on');
  }
  function close() { isOpen = false; elF.classList.remove('on'); elS.classList.remove('hid', 'big'); var c = $('cable'); if (c) c.classList.remove('big'); }
  function anchor(i) {
    if (C[cur].legacy) return C.route.move(i, V.tot[i], 0);
    var e = it(isOpen ? elF : elS, i), t = e && (q(e, '.v') || q(e, '.pl') || e); return at(t || elF);
  }
  /* numbers move one point at a time, with a tick about every 60 ms and a slower end */
  async function count(i, from, to, ms, down) {
    var c = C[cur], n = Math.abs(to - from), s = to > from ? 1 : -1, v = from, base = ms / Math.max(1, n), t = 0, lastT = -1e9, tk = 0;
    if (D.RM()) { V.tot[i] = to; c.put(elF, i, to); (c.tick || defTick)(i, 3, down); await wait(120); return; }
    for (var k = 1; k <= n; k++) {
      var d = base * (0.5 + k / n); await D.sleep(d); t += d; v += s; V.tot[i] = v; c.put(elF, i, v);
      if (t - lastT >= 58) { lastT = t; (c.tick || defTick)(i, tk++, down); }
    }
  }
  function defTick(i, k, down) { D.AU.play(down ? 'tickDn' : 'tickUp', k); }
  /* one seat's points are added. info: { red (a caught caller), land {from,to}, out, me } */
  async function add(i, from, gain, info) {
    var c = C[cur], to = from + gain, ms = Math.min(1100, 280 + gain * 13);
    if (c.legacy) return;
    if (c.run) await c.run(elF, i, from, gain, info);
    else {
      V.dl[i] = { g: gain, red: info.red }; c.mark(elF); if (c.pre) c.pre(elF, i);
      await count(i, from, to, ms);
      if (c.stop) c.stop(elF, i); else D.AU.play('clunk');
      if (info.me) D.AU.vib('thump');
    }
    if (info.land) {
      await D.sleep(260); await D.beat('landing');
      var p = anchor(i); D.AU.play('back'); D.AU.vib('double'); D.FX.burst(p.x, p.y, 26, { speed: 200, g: 60, life: 0.7, cols: ['#F7EFD9', '#FFC27A'] });
      if (c.land) await c.land(elF, i, info.land.from, info.land.to); else { if (c.pre) c.pre(elF, i); await count(i, info.land.from, info.land.to, 620, true); if (c.stop) c.stop(elF, i); else D.AU.play('clunk'); }
      V.tot[i] = info.land.to; V.dl[i] = c.run && !c.net ? { g: gain, red: info.red } : { g: info.land.to - from, land: true }; var e = it(elF, i); if (e) e.classList.add('landed'); c.mark(elF); await D.sleep(120);
    } else if (info.out) {
      await D.sleep(200); V.out[i] = true; if (c.out) await c.out(elF, i); c.mark(elF); D.AU.play('dark'); if (info.me) D.AU.vib('slam'); await D.sleep(450); await D.beat('out');
    }
  }
  function zero(i) { if (C[cur].legacy) return; V.dl[i] = { g: 0 }; if (C[cur].zero) C[cur].zero(elF, i); C[cur].mark(elF); var e = it(elF, i); if (e && !D.RM()) re(e, 'zr'); }
  async function settle() { var c = C[cur]; if (c.legacy) return; await D.sleep(160); if (c.settle) await c.settle(elF); else { c.mark(elF); } }
  /* a still picture of a concept for a given state: the round table sheet and the end of the game */
  function html(st, h, mode) { var keepS = ST, keepV = V; ST = st; V = { tot: st.tot.slice(), out: st.out.slice(), dl: [] }; var c = C[cur].legacy ? C.rank : C[cur], o = { h: c.full(h, mode || 'sheet'), fin: null }; ST = keepS; V = keepV; return o.h; }
  function dress(root, st) { var keepS = ST, keepV = V; ST = st; V = { tot: st.tot.slice(), out: st.out.slice(), dl: [] }; var c = C[cur].legacy ? C.rank : C[cur]; root.dataset.c = C[cur].legacy ? 'rank' : cur; c.mark(root); ST = keepS; V = keepV; }
  return {
    init: function (deps) { D = deps; elS = $('score'); elF = $('scoreFull'); },
    list: LIST, id: function () { return cur; }, use: function (id) { if (C[id]) cur = id; }, legacy: function () { return !!C[cur].legacy; },
    build: build, set: set, open: open, close: close, anchor: anchor, add: add, zero: zero, settle: settle, html: html, dress: dress,
    cabin: function (i, total, ms, ease) { return C.route.move(i, total, ms, ease); }, isOpen: function () { return isOpen; }
  };
})();
