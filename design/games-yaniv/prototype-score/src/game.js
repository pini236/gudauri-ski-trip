/* Yaniv with Assaf: the SCORE-DISPLAY TEST COPY of the playable design prototype (3.12.2026, round 2 of design).
   The same game; only how the score is shown changes (src/score.js, six displays behind one switch). Not the build.
   The rules are engine/yaniv.js, the bots engine/bots.js. This file is the table: where every card is, how it moves,
   what the hand does under a thumb, and the call, the reveal and Assaf beat by beat. */
(function () {
  'use strict';
  var Y = window.Yaniv, B = window.YanivBots;
  function $(id) { return document.getElementById(id); }
  var stage = $('stage'), cardsEl = $('cards');

  /* ---------- what is remembered on the phone ---------- */
  function load(k) { try { return JSON.parse(localStorage.getItem(k)); } catch (e) { return null; } }
  function store(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} }
  var PREF = { sound: true, haptic: true, left: false, calm: null, sort: 'rank', lang: 'he', seats: ['kudebi', 'soliko'], opts: {}, taught: false, score: 'drum' };
  (function () { var p = load('yvsc.prefs'), k; if (p) for (k in p) PREF[k] = p[k]; })();
  function savePrefs() { store('yvsc.prefs', PREF); }
  var RMSYS = window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches;
  function RM() { return PREF.calm === null ? RMSYS : PREF.calm; }
  function T(k) { return (TXT[PREF.lang] && TXT[PREF.lang][k]) || TXT.he[k] || k; }
  function LTR() { return PREF.lang !== 'he'; }
  function line(id, kind) { var L = LINES[PREF.lang] || LINES.en; return (L[id] && L[id][kind]) || ''; }

  /* ---------- time: every wait can be paused (app switch) or skipped (a tap during the bots) ---------- */
  var ff = false, paused = false, gen = 0;
  function sleep(ms) {
    var my = gen;
    return new Promise(function (res, rej) {
      var left = ms;
      (function step() {
        if (my !== gen) return;                                   // a new game started: this chain ends quietly
        if (paused) return setTimeout(step, 150);
        if (ff || left <= 0) return res();
        var d = Math.min(left, 40); left -= d; setTimeout(step, d);
      })();
    });
  }
  function mt(ms) { return (ff || sleepFast) ? 0 : (RM() ? Math.min(ms, 1) : ms); }       // a motion's length: none when skipped or when motion is reduced
  function anim(el, frames, o) {
    var lastF = frames[frames.length - 1], d = mt(o.duration);
    function commit() { for (var k in lastF) if (k !== 'offset' && k !== 'easing') el.style[k] = lastF[k]; }
    if (!d || !el.animate) { commit(); return Promise.resolve(); }
    var a = el.animate(frames, { duration: d, easing: o.easing || 'cubic-bezier(.2,.8,.2,1)', delay: o.delay || 0, fill: 'both' });
    return a.finished.then(function () { commit(); a.cancel(); }, function () { commit(); });
  }
  function tf(x, y, s, r) { return 'translate(' + x + 'px,' + y + 'px) translate(-50%,-50%) scale(' + (s === undefined ? 1 : s) + ') rotate(' + (r || 0) + 'deg)'; }
  var EL = 'cubic-bezier(.2,1.25,.35,1)', EO = 'cubic-bezier(.2,.8,.2,1)', EI = 'cubic-bezier(.6,0,.9,.4)';

  /* ---------- seats ---------- */
  var MARK = { me: ['#FF9A3D', 'circle'], kudebi: ['#FF6B57', 'triangle'], soliko: ['#62B5FF', 'square'], sadzele: ['#C9A8FF', 'diamond'], pirveli: ['#55D694', 'pentagon'], shino: ['#35D0C8', 'hexagon'] };
  var G = null, SEAT = [], HIST = [], bur = {}, sel = [], joinSet = [], ui = 'setup', ptr = null, auto = false, slapRun = 0;
  function markHTML(id) { return '<i class="mk ' + MARK[id][1] + '" style="--c:' + MARK[id][0] + '"></i>'; }
  function seatName(i) { if (SB && ui !== 'setup' && SEAT[i] && SEAT[i].P && SEAT[i].P.name === '' ) return SB.names ? SB.names[i] : ''; return SEAT[i].id === 'me' ? T('me') : SEAT[i].P.name; }
  function seatX(i) {
    var b = SEAT.length - 1, xs = { 1: [195], 2: [120, 270], 3: [70, 195, 320], 4: [56, 149, 241, 334], 5: [42, 118.5, 195, 271.5, 348] }[b];
    return LTR() ? xs[i - 1] : xs[b - i];
  }

  /* ---------- cards ---------- */
  var C = {}, SUITP = {
    S: 'M12 2C9 6.5 3.5 9.5 3.5 14a4.2 4.2 0 0 0 7.3 2.8L9.5 21h5l-1.3-4.2A4.2 4.2 0 0 0 20.5 14C20.5 9.5 15 6.5 12 2z',
    H: 'M12 21C7 16.5 2.5 13 2.5 8.2A4.7 4.7 0 0 1 12 6a4.7 4.7 0 0 1 9.5 2.2C21.5 13 17 16.5 12 21z',
    D: 'M12 2l7.5 10L12 22 4.5 12z',
    C: 'M12 2.5a4.3 4.3 0 0 0-3.6 6.7A4.3 4.3 0 1 0 10.6 16L9.5 21h5l-1.1-5a4.3 4.3 0 1 0 2.2-6.8A4.3 4.3 0 0 0 12 2.5z' };
  var SUITC = { S: 'var(--sp)', H: 'var(--he)', D: 'var(--di)', C: 'var(--cl)' };
  var STAR = 'M23 2l5.2 9.6 10.4-3.2-3.2 10.4L45 24l-9.6 5.2 3.2 10.4-10.4-3.2L23 46l-5.2-9.6-10.4 3.2 3.2-10.4L1 24l9.6-5.2L7.4 8.4l10.4 3.2zM23 17a7 7 0 1 0 0 14 7 7 0 0 0 0-14z';
  function svg(d, cls, vb) { return '<svg class="' + cls + '" viewBox="' + (vb || '0 0 24 24') + '" aria-hidden="true"><path d="' + d + '"/></svg>'; }
  function faceHTML(code) {
    if (Y.isJoker(code)) return { cls: 'joker', k: 'var(--jo)', h: '<b class="rk">0</b><svg class="flake" viewBox="0 0 46 48" aria-hidden="true"><path fill-rule="evenodd" d="' + STAR + '"/></svg>' };
    var r = code.charAt(0), s = code.charAt(1), txt = r === 'T' ? '10' : r, court = 'JQK'.indexOf(r) >= 0;
    var h = (court ? '<i class="fld"></i><span class="crown">' + ['<i></i>', '<i></i><i></i>', '<i></i><i></i><i></i>']['JQK'.indexOf(r)] + '</span>' : '') + '<b class="rk' + (r === 'T' ? ' t' : '') + '">' + txt + '</b>' + svg(SUITP[s], 'su') + svg(SUITP[s], 'pip');
    return { cls: court ? 'court' : (r === 'A' ? 'ace' : ''), k: SUITC[s], h: h };
  }
  function cardName(code) {
    var sn = SUITNAMES[PREF.lang] || SUITNAMES.en; if (Y.isJoker(code)) return sn.X;
    var r = code.charAt(0); return (r === 'T' ? '10' : r) + ' ' + sn[code.charAt(1)];
  }
  function mkCards() {
    cardsEl.innerHTML = '';
    Y.fullDeck().forEach(function (code) {
      var el = document.createElement('div'), f = faceHTML(code);
      el.className = 'cd down'; el.dataset.c = code; el.style.setProperty('--k', f.k);
      el.innerHTML = '<div class="in"><div class="f front ' + f.cls + '">' + f.h + '</div><div class="f back"></div></div>';
      cardsEl.appendChild(el); C[code] = { el: el, x: DECK.x, y: DECK.y, r: 0, s: 0.82, z: 1, face: false };
      place(code, {}, 0);
    });
  }
  /* Move a card. o: x y r s z face op. ms 0 = at once. */
  function place(code, o, ms, ease, delay) {
    var c = C[code], k; for (k in o) c[k] = o[k];
    ms = mt(ms || 0);
    c.el.style.transition = (ms ? 'transform ' + ms + 'ms ' + (ease || EO) + ' ' + (delay || 0) + 'ms,' : '') + 'opacity .3s linear';
    c.el.style.transform = 'translate(' + c.x.toFixed(1) + 'px,' + c.y.toFixed(1) + 'px) rotate(' + c.r.toFixed(1) + 'deg) scale(' + c.s + ')';
    c.el.style.zIndex = c.z; c.el.style.opacity = c.op === undefined ? 1 : c.op;
    c.el.classList.toggle('down', !c.face);
  }
  var DECK = { x: 86, y: 372 }, PILE = { x: 236, y: 366 }, HANDY = 628;

  function sortKey(a) { var r = Y.rank(a), s = Y.isJoker(a) ? -1 : Y.SUITS.indexOf(Y.suit(a)); return PREF.sort === 'suit' ? s * 20 + r : r * 5 + s; }
  function myHand() { return G.players[0].hand.slice().sort(function (a, b) { return sortKey(a) - sortKey(b); }); }
  function handSlot(n) { var s = n <= 5 ? 1 : (n === 6 ? 0.86 : 0.74), w = 68 * s, gap = n <= 5 ? 6 : 5, x0 = 195 - (n * w + (n - 1) * gap) / 2 + w / 2; return { s: s, x: function (i) { return x0 + i * (w + gap); } }; }
  function layHand(ms) {
    var h = myHand(), sl = handSlot(h.length), act = ui === 'throw';
    h.forEach(function (code, i) {
      if (ptr && ptr.drag && ptr.codes.indexOf(code) >= 0) return;
      if (ui === 'slapwin' && code === G.slapCard) return;
      var up = sel.indexOf(code) >= 0, jn = joinSet.indexOf(code) >= 0, el = C[code].el;
      place(code, { x: sl.x(i), y: HANDY - (up ? 24 : jn ? 9 : 0) + (act ? 0 : 8), r: 0, s: sl.s * (up ? 1.05 : 1), z: 100 + i + (up ? 20 : 0), face: true, op: 1 }, ms === undefined ? 220 : ms, EL);
      el.classList.toggle('up', up); el.classList.add('hot'); el.classList.toggle('dimc', !act && ui !== 'take' && ui !== 'slapwin' && ui !== 'busy');
      el.classList.remove('can'); el.setAttribute('role', 'button'); el.setAttribute('aria-label', cardName(code)); el.setAttribute('aria-pressed', up ? 'true' : 'false');
    });
    var s = Y.sum(G.players[0].hand); $('sumB').textContent = s; $('sumB').classList.toggle('low', s <= G.opts.yanivAt);
    $('sumB').setAttribute('aria-label', T('handSum') + ' ' + s);
  }
  function laySeat(i, ms) {
    var h = G.players[i].hand, n = h.length, sx = seatX(i);
    h.forEach(function (code, j) {
      var el = C[code].el; el.classList.remove('hot', 'up', 'can', 'dimc', 'fresh');
      place(code, { x: sx + (j - (n - 1) / 2) * 9, y: 180, r: (j - (n - 1) / 2) * 5, s: 0.34, z: 20 + j, face: false, op: G.players[i].out ? 0 : 1 }, ms === undefined ? 260 : ms, EO);
    });
  }
  function fan(cards, cx, cy, s, z, ms, ease, takeables) {
    var n = cards.length, step = n > 4 ? 19 : 25;
    cards.forEach(function (code, i) {
      var el = C[code].el, can = takeables && takeables.indexOf(code) >= 0;
      el.classList.remove('up', 'dimc', 'fresh'); el.classList.toggle('can', !!can); el.classList.toggle('hot', !!can);
      place(code, { x: cx + (i - (n - 1) / 2) * step, y: cy - (can ? 5 : 0), r: (i - (n - 1) / 2) * 4, s: s, z: z + i, face: true, op: 1 }, ms, ease || EO);
    });
  }
  function layTable(ms) {
    ms = ms === undefined ? 260 : ms;
    G.deck.forEach(function (code, i) {
      var el = C[code].el; el.classList.remove('hot', 'up', 'can', 'dimc', 'fresh');
      place(code, { x: DECK.x, y: DECK.y - Math.max(0, 5 - i) * 0.9, r: 0, s: 0.82, z: 60 - Math.min(i, 55), face: false, op: 1 }, ms);
    });
    G.buried.forEach(function (code, i) {
      var b = bur[code] || (bur[code] = { dx: (Math.random() - 0.5) * 34, dy: (Math.random() - 0.5) * 16, r: (Math.random() - 0.5) * 50 }), el = C[code].el;
      el.classList.remove('hot', 'up', 'can', 'fresh'); el.classList.add('dimc');
      place(code, { x: PILE.x + b.dx, y: PILE.y + b.dy, r: b.r, s: 0.8, z: 61 + i, face: true, op: i < G.buried.length - 14 ? 0 : 1 }, ms);
    });
    var mine = G.turn === 0 && ui === 'take', tk = mine ? Y.takeable(G.prev) : null;
    if (G.prev) { if (G.cur) fan(G.prev.cards, PILE.x, PILE.y - 56, 0.78, 130, ms, EO, tk); else fan(G.prev.cards, PILE.x, PILE.y, 0.82, 130, ms, EO, null); }
    if (G.cur) fan(G.cur.cards, PILE.x, PILE.y + (G.prev && G.prev.cards.length ? 28 : 0), 0.86, 140, ms, EL, null);
    var dk = G.deck.length + (G.deck.length ? 0 : G.buried.length);
    $('deckN').textContent = G.deck.length; $('deckTap').style.pointerEvents = mine && dk ? 'auto' : 'none';
    if (G.deck.length) C[G.deck[0]].el.classList.toggle('can', mine);
  }
  function layAll(ms) { for (var i = 1; i < SEAT.length; i++) if (!G.players[i].out) laySeat(i, ms); layTable(ms); layHand(ms); }

  /* ---------- seats and the cable ---------- */
  function buildSeats() {
    var h = '', b = SEAT.length - 1;
    for (var i = 1; i < SEAT.length; i++) h += '<div class="seat' + (b >= 4 ? ' narrow' : '') + '" id="seat' + i + '" style="left:' + seatX(i) + 'px;--c:' + MARK[SEAT[i].id][0] + '"><div class="tag">' + markHTML(SEAT[i].id) + '<span>' + SEAT[i].P.name + '</span></div><div class="tot num"></div></div>';
    $('seats').innerHTML = h; drawTotals();
  }
  function drawTotals() { for (var i = 1; i < SEAT.length; i++) { var s = $('seat' + i); s.querySelector('.tot').textContent = G.players[i].out ? T('out') : G.players[i].total; s.classList.toggle('out', G.players[i].out); } }
  /* the score display lives in score.js; these two names stay so the rest of the table reads as before */
  function buildCable() { SC.build(); swName(); }
  function moveCab(i, total, ms, ease) { return SC.set(i, total, ms, ease); }
  function dispState(R) {                                               // what the display shows: now, or as it was before round R was scored
    var tot = [], out = [], i, cut = R ? R.idx : HIST.length;
    for (i = 0; i < SEAT.length; i++) { var b = R && R.before[i] !== undefined; tot.push(b ? R.before[i] : G.players[i].total); out.push(b ? false : G.players[i].out); }
    return { n: SEAT.length, id: SEAT.map(function (x) { return x.id; }), name: SEAT.map(function (x, j) { return seatName(j); }), col: SEAT.map(function (x) { return MARK[x.id][0]; }), shp: SEAT.map(function (x) { return MARK[x.id][1]; }),
      tot: tot, out: out, limit: G.opts.limit, ltr: LTR(), lines: HIST.slice(0, Math.max(0, cut - 1)).map(function (h) { return h.after || {}; }) };
  }
  function ctr(el) { var r = el.getBoundingClientRect(), q = stage.getBoundingClientRect(); return { x: (r.left + r.width / 2 - q.left) / K, y: (r.top + r.height / 2 - q.top) / K }; }
  function setLight() {}
  function say(i, kind, ms) {
    var t = line(SEAT[i].id, kind); if (!t || ff) return;
    var d = document.createElement('div'), x = Math.max(100, Math.min(290, seatX(i))); d.className = 'say'; d.textContent = t; d.style.direction = LTR() ? 'ltr' : 'rtl';
    d.style.left = x + 'px'; d.style.top = '150px'; d.style.transform = 'translateX(-50%)'; stage.appendChild(d);
    anim(d, [{ opacity: 0, transform: 'translateX(-50%) scale(.7)' }, { opacity: 1, transform: 'translateX(-50%) scale(1)' }], { duration: 200, easing: EL });
    setTimeout(function () { anim(d, [{ opacity: 1 }, { opacity: 0 }], { duration: 250 }).then(function () { d.remove(); }); }, ms || 1900);
    live(SEAT[i].P.name + ': ' + t);
  }
  function live(t) { $('live').textContent = t; }

  /* ---------- a game, a round ---------- */
  function newGame() {
    gen++; ff = false; ui = 'busy'; clearOverlays(); SB = null; $('board').classList.remove('on');
    var ids = B.ORDER.filter(function (id) { return PREF.seats.indexOf(id) >= 0; });
    SEAT = [{ id: 'me' }].concat(ids.map(function (id) { return { id: id, P: B.PERSONAS[id], mem: {} }; }));
    G = Y.createGame(SEAT.length, PREF.opts); G.starter = PREF.taught ? Math.floor(Math.random() * SEAT.length) : 0;
    HIST = []; bur = {}; sel = []; joinSet = [];
    mkCards(); buildSeats(); buildCable(); setBar(); setLight();
    $('setup').classList.remove('on'); $('over').classList.remove('on'); stage.classList.remove('pre'); $('bar').style.opacity = 1;
    sleep(350).then(dealRound).then(runTurns);
  }
  function clearOverlays() {
    ['dim', 'next', 'slapS', 'quip'].forEach(function (id) { $(id).classList.remove('on'); }); stage.classList.remove('rev');
    $('big').style.opacity = 0; $('bigA').style.opacity = 0; $('rows').innerHTML = ''; SC.close(); stage.classList.remove('scsw'); lastR = null;
    $('seats').style.opacity = 1; $('bar').style.opacity = 1; $('bar').style.pointerEvents = ''; $('place').classList.remove('lit'); $('bYaniv').classList.remove('on');
    Array.prototype.slice.call(stage.querySelectorAll('.chip,.say')).forEach(function (e) { e.remove(); }); FX.snow(true);
  }
  async function dealRound() {
    var i, k, a, order = [];
    Y.deal(G, Y.shuffle(Y.fullDeck(), Math.random)); bur = {}; sel = []; joinSet = []; ui = 'busy'; setLight(); drawTotals();
    for (i = 1; i < SEAT.length; i++) SEAT[i].mem = {};
    Y.fullDeck().forEach(function (code, j) { C[code].el.className = 'cd down'; place(code, { x: DECK.x, y: DECK.y - Math.max(0, 5 - j) * 0.9, r: 0, s: 0.82, z: 60 - j, face: false, op: 1 }, 0); });
    $('deckN').textContent = 54; await sleep(200);
    a = G.starter; do { order.push(a); a = Y.nextActive(G, a); } while (a !== G.starter);
    var hands = order.map(function (p) { return G.players[p].hand; }), n = 0;
    for (k = 0; k < G.opts.handSize; k++) for (i = 0; i < order.length; i++) {
      var code = hands[i][k], p = order[i], sx = p === 0 ? 195 : seatX(p);
      place(code, { x: sx + (k - 2) * (p === 0 ? 30 : 9), y: p === 0 ? HANDY + 8 : 180, r: (k - 2) * (p === 0 ? 0 : 5), s: p === 0 ? 0.9 : 0.34, z: 100 + n, face: false }, 250, EO);
      AU.play('deal', n); n++; $('deckN').textContent = 54 - n; await sleep(48);
    }
    await sleep(220);
    for (i = 1; i < SEAT.length; i++) if (!G.players[i].out) laySeat(i, 200);
    var h = myHand(), sl = handSlot(h.length);
    for (i = 0; i < h.length; i++) { place(h[i], { x: sl.x(i), y: HANDY + 8, r: 0, s: sl.s, z: 100 + i, face: true }, 240, EL); AU.play('pick'); await sleep(55); }
    if (G.prev) { fan(G.prev.cards, PILE.x, PILE.y, 0.82, 130, 260, EL, null); AU.play('slide'); await sleep(200); AU.play('put', 1); }
    layAll(200); save(); await sleep(200);
  }
  function save() {
    if (!G) return;
    store('yvsc.game', { G: G, seats: SEAT.map(function (s) { return s.id; }), hist: HIST, bur: bur });
  }
  async function runTurns() {
    var my = gen;
    while (G && my === gen && G.phase === 'throw') {
      save();
      if (G.turn === 0) { startMyTurn(); return; }
      await botTurn(G.turn);
    }
  }
  function reshuf(cards) { return Y.shuffle(cards, Math.random); }

  /* ---------- the bots ---------- */
  async function botTurn(p) {
    var S = SEAT[p], el = $('seat' + p), a, ev;
    ui = 'bots'; el.classList.add('turn'); layHand(160);
    await sleep(S.P.think[0] + Math.random() * (S.P.think[1] - S.P.think[0]));
    a = B.move(G, p, S.P, Math.random, S.mem);
    if (a.t === 'yaniv') { el.classList.remove('turn'); await reveal(Y.apply(G, a)[0]); return; }
    ev = Y.apply(G, a); layTable(300); laySeat(p, 200); AU.play('slide');
    await sleep(270); AU.play('put', ev[0].cards.length); live(S.P.name + ': ' + ev[0].cards.map(cardName).join(', '));
    await sleep(260);
    a = B.move(G, p, S.P, Math.random, S.mem); ev = Y.apply(G, a, reshuf);
    await showTake(p, ev);
    if (G.phase === 'slap') {
      await sleep(360);
      a = B.move(G, p, S.P, Math.random, S.mem); var card = G.slapCard; Y.apply(G, a);
      if (a.t === 'slap') { await slapFly(card); if (Math.random() < 0.6) say(p, 'slap', 1500); }
    }
    settle(300); el.classList.remove('turn'); await sleep(200);
  }
  async function showTake(p, ev) {
    for (var i = 0; i < ev.length; i++) {
      var e = ev[i];
      if (e.e === 'reshuffle') { bur = {}; layTable(320); AU.play('riffle'); await sleep(420); }
      if (e.e === 'draw' || e.e === 'pick') {
        var slapNext = ev[i + 1] && ev[i + 1].e === 'slapWindow';
        C[e.card].el.classList.remove('can', 'hot', 'dimc');
        if (p === 0) {
          if (slapNext) return;                                              // the window takes the card from here
          layTable(240); layHand(260); C[e.card].el.classList.add('fresh'); AU.play('take'); AU.vib('thump');
          setTimeout((function (c) { return function () { C[c].el.classList.remove('fresh'); }; })(e.card), 1150);
          await sleep(260);
        } else {
          if (e.e === 'pick') { place(e.card, { x: seatX(p), y: 180, s: 0.5, r: 0, z: 300 }, 300, EO); AU.play('take'); await sleep(240); }
          else AU.play('slide');
          laySeat(p, 240); layTable(240); await sleep(240);
        }
      }
    }
  }
  function settle(ms) { layTable(ms); layHand(ms); for (var i = 1; i < SEAT.length; i++) if (!G.players[i].out) laySeat(i, ms); }
  async function slapFly(card) {
    var c = G.prev && G.prev.cards.indexOf(card) >= 0 ? G.prev : G.cur, n = c.cards.length, idx = c.cards.indexOf(card);
    C[card].el.classList.remove('slapc', 'up', 'hot', 'dimc');
    place(card, { x: PILE.x + (idx - (n - 1) / 2) * 25, y: PILE.y + 4, r: 9, s: 0.92, z: 200, face: true }, 150, EI);
    await sleep(mt(150));
    AU.play('slap'); AU.vib('double');
    FX.burst(PILE.x, PILE.y, 22, { speed: 380, lines: true, g: 0, drag: 4, life: 0.32, r: 2, cols: ['#F7EFD9'] }); FX.burst(PILE.x, PILE.y + 30, 12, { speed: 120, g: 200, life: 0.6, dir: -1.57, spread: 0.6, w: 80, cols: ['#F7EFD9', '#FFC27A'] });
    anim($('place'), [{ transform: 'scale(1.12)' }, { transform: 'scale(1)' }], { duration: 260, easing: EL });
    await sleep(220);
  }

  /* ---------- my turn ---------- */
  function setBar() {
    $('bar').classList.toggle('lefty', PREF.left); $('bSort').setAttribute('aria-label', PREF.sort === 'rank' ? T('sortSuit') : T('sortRank'));
    $('bYaniv').querySelector('span').textContent = T('yaniv'); $('slapS').querySelector('span').textContent = T('slap');
    $('turnP').textContent = T('turn'); $('nextB').textContent = T('next'); $('place').setAttribute('aria-label', T('placeA')); $('deckTap').setAttribute('aria-label', T('deckA'));
    $('bPause').setAttribute('aria-label', T('pause')); $('scoreTap').setAttribute('aria-label', T('table'));
    stage.classList.toggle('ltr', LTR()); stage.classList.toggle('rm', RM()); stage.lang = PREF.lang;
  }
  function startMyTurn() {
    ff = false; ui = 'throw'; sel = []; joinSet = []; layAll(220);
    $('turnP').classList.add('on'); setTimeout(function () { $('turnP').classList.remove('on'); }, 1300);
    $('bYaniv').classList.toggle('on', Y.canCall(G, 0)); AU.vib('soft'); live(T('turn'));
    if (!PREF.taught && G.round === 1) teach();
    if (auto) setTimeout(autoMove, 30);
  }
  function refresh() {
    joinSet = ui === 'throw' && sel.length ? Y.joinable(G.players[0].hand, sel, G.opts) : [];
    layHand(180); $('place').classList.toggle('lit', ui === 'throw' && sel.length > 0 && !!Y.classify(sel, G.opts));
  }
  async function teach() {                                              // the first hand only: the best group lifts, a light shows the way
    var my = gen; await sleep(650); if (ui !== 'throw' || sel.length || my !== gen) return;
    var t = Y.bestThrow(G.players[0].hand, G.opts); if (!t) return;
    for (var i = 0; i < t.cards.length; i++) { sel.push(t.cards[i]); refresh(); AU.play(i ? 'join' : 'pick'); await sleep(130); }
    var gx = t.cards.reduce(function (a, c) { return a + C[c].x; }, 0) / t.cards.length;
    for (i = 0; i < 2 && ui === 'throw' && my === gen; i++) {
      await anim($('hint'), [{ opacity: 0, transform: 'translate(' + gx + 'px,520px)' }, { opacity: 0.85, offset: 0.3 }, { opacity: 0, transform: 'translate(' + PILE.x + 'px,330px)' }], { duration: 900, easing: 'ease-in-out' });
      await sleep(350);
    }
  }
  function tapCard(code) {
    if (ui !== 'throw') return;
    var i = sel.indexOf(code);
    if (i >= 0) { sel.splice(i, 1); AU.play('drop'); }
    else if (sel.length && Y.joinable(G.players[0].hand, sel, G.opts).indexOf(code) >= 0) { sel.push(code); AU.play('join'); }
    else { sel = [code]; AU.play('pick'); }
    AU.vib('tick'); refresh();
  }
  function pickBest(code) {
    var t = Y.bestThrowWith(G.players[0].hand, code, G.opts); if (!t || ui !== 'throw') return;
    sel = t.cards.slice(); AU.play(sel.length > 1 ? 'join' : 'pick'); AU.vib('thump'); refresh();
  }
  async function myThrow() {
    if (ui !== 'throw' || !Y.classify(sel, G.opts)) return;
    var cards = sel.slice(), ev; ui = 'busy'; sel = []; joinSet = [];
    ev = Y.apply(G, { t: 'throw', cards: cards });
    $('place').classList.remove('lit'); $('bYaniv').classList.remove('on'); $('turnP').classList.remove('on');
    cards.forEach(function (c) { C[c].el.classList.remove('up', 'hot'); });
    layTable(230); layHand(230); AU.play('slide');
    await sleep(mt(200)); AU.play('put', cards.length); AU.vib('thump');
    FX.burst(PILE.x, PILE.y + 40, 6, { speed: 70, g: 120, life: 0.4, dir: -1.57, spread: 0.5, w: 70, a: 0.5, cols: ['#F7EFD9'] });
    ui = 'take'; layTable(200);
    if (auto) setTimeout(autoMove, 30);
  }
  async function myTake(from) {
    if (ui !== 'take') return;
    if (from === 'deck' && !G.deck.length && !G.buried.length) return;
    ui = 'busy'; var ev = Y.apply(G, { t: 'take', from: from }, reshuf);
    await showTake(0, ev);
    if (G.phase === 'slap') { await slapWindow(); }
    if (!PREF.taught) { PREF.taught = true; savePrefs(); }
    ui = 'bots'; settle(260); await sleep(180); runTurns();
  }
  /* the slapdown window: the card hangs over the hand, glowing, for 2.5 seconds */
  async function slapWindow() {
    var card = G.slapCard, my = ++slapRun, t = 0, total = 2500, bar = $('slapR').firstChild, ticks = 0;
    ui = 'slapwin'; layTable(200); layHand(200);
    C[card].el.classList.add('slapc', 'hot'); place(card, { x: 195, y: 506, r: -4, s: 1.16, z: 400, face: true }, 220, EL);
    $('slapS').classList.add('on'); AU.play('slapIn'); AU.vib('tick'); live(T('slap'));
    if (auto) setTimeout(function () { if (Math.random() < 0.7) doSlap(); }, 60);
    while (t < total && ui === 'slapwin' && my === slapRun) {
      await sleep(50); if (paused) continue; t += 50; bar.style.transform = 'scaleX(' + (1 - t / total) + ')';
      if (Math.floor(t / 625) > ticks) { ticks++; AU.play('tick', ticks >= 3); }
    }
    $('slapS').classList.remove('on'); bar.style.transform = '';
    if (ui === 'slapwin') { Y.apply(G, { t: 'noslap' }); C[card].el.classList.remove('slapc'); C[card].el.classList.add('fresh'); AU.play('take'); setTimeout(function () { C[card].el.classList.remove('fresh'); }, 1100); }
    else { await slapFly(card); }
  }
  function doSlap() { if (ui !== 'slapwin') return; ui = 'busy'; Y.apply(G, { t: 'slap' }); }
  async function myCall() {
    if (ui !== 'throw' || !Y.canCall(G, 0)) return;
    ui = 'busy'; sel = []; joinSet = []; await reveal(Y.apply(G, { t: 'yaniv' })[0]);
  }
  function autoMove() {                                                  // the test player: plays my seat with the careful bot's head
    if (!auto || !G) return;
    var mem = autoMove.mem || (autoMove.mem = {});
    if (ui === 'throw') { var a = B.move(G, 0, B.PERSONAS.soliko, Math.random, mem); if (a.t === 'yaniv') myCall(); else { sel = a.cards.slice(); myThrow(); } }
    else if (ui === 'take') { var b = B.move(G, 0, B.PERSONAS.soliko, Math.random, mem); myTake(b.from); }
  }

  /* ---------- the call, the reveal, Assaf ---------- */
  function beat(n) { return window.__yvStop === n ? new Promise(function () {}) : Promise.resolve(); }
  function rowY(k, n) { return 236 + k * (n <= 4 ? 66 : n === 5 ? 62 : 58); }
  async function reveal(R) {
    var n = R.order.length, S = R.sums[R.caller], callerMe = R.caller === 0, ltr = LTR(), k, i, assafShown = false, rowsEl = $('rows');
    var rh = n <= 4 ? 60 : n === 5 ? 56 : 52, big = $('big'), bigA = $('bigA');
    ui = 'reveal'; ff = false; save(); stage.classList.add('rev');
    /* beat 1: the stamp leaves the thumb (or the seat), the lamp closes on the middle */
    $('bar').style.opacity = 0; $('bar').style.pointerEvents = 'none'; $('turnP').classList.remove('on'); $('place').classList.remove('lit'); $('bYaniv').classList.remove('on');
    $('dim').classList.add('on'); $('seats').style.opacity = 0; FX.snow(false);
    G.deck.concat(G.buried, G.prev ? G.prev.cards : []).forEach(function (c) { C[c].el.classList.remove('can', 'hot'); place(c, { op: 0 }, 0); });
    R.order.forEach(function (o) { if (o !== 0) R.hands[o].forEach(function (c) { place(c, { op: 0 }, 0); }); });       // the other hands wait in the dark until their row
    big.querySelector('span').textContent = T('yaniv');
    var fx = callerMe ? (PREF.left ? 90 : 300) : seatX(R.caller), fy = callerMe ? 748 : 150;
    AU.play('whoosh'); AU.play('call'); AU.vib('rise'); live(seatName(R.caller) + ': ' + T('yaniv'));
    await anim(big, [{ transform: tf(fx, fy, 0.5, 0), opacity: callerMe ? 1 : 0 }, { transform: tf(195, 160, 1.16, -8), opacity: 1, offset: 0.72 }, { transform: tf(195, 168, 1, -5), opacity: 1 }], { duration: 460, easing: EO });
    AU.play('sign'); FX.burst(195, 168, 16, { speed: 170, g: 160, life: 0.5, cols: ['#F7EFD9', '#FFC27A'] });
    await beat('sign'); await sleep(420);
    /* beat 2: the hands, one at a time around the table */
    for (k = 0; k < n; k++) {
      var p = R.order[k], last = k === n - 1, row = document.createElement('div'), y = rowY(k, n), cards = R.hands[p].slice().sort(function (a, b) { return Y.rank(a) - Y.rank(b); });
      row.className = 'rw' + (p === 0 ? ' me' : ''); row.id = 'rw' + p; row.style.top = y + 'px'; row.style.height = rh + 'px';
      row.innerHTML = '<div class="who">' + markHTML(SEAT[p].id) + '<span>' + seatName(p) + '</span></div><div class="sm num"></div>';
      rowsEl.appendChild(row); row.offsetWidth; row.classList.add('on');
      var cs = cards.length > 5 ? 0.4 : 0.46, step = cards.length > 5 ? 28 : 34, x0 = (ltr ? 204 : 186) - (cards.length - 1) * step / 2;
      cards.forEach(function (c, j) { C[c].el.classList.remove('up', 'hot', 'dimc', 'fresh', 'can', 'slapc'); place(c, { x: x0 + j * step, y: y + rh / 2, r: 0, s: cs, z: 200 + j, op: 1 }, 280, EO, j * 30); });
      AU.play('slide'); await sleep(330);
      var sm = row.querySelector('.sm'), run = 0;
      for (i = 0; i < cards.length; i++) {
        if (last && n > 1 && i === cards.length - 1 && cards.length > 1 && k > 0) { await beat('last'); AU.play('heart'); AU.vib('soft'); await sleep(560); }
        run += Y.value(cards[i]); place(cards[i], { face: true }, 0); sm.textContent = run; AU.play('flip', run); AU.vib('tick');
        await sleep(k === 0 ? 100 : last ? 250 : 135);
      }
      if (!cards.length) sm.textContent = 0;
      if (k === 0) { sm.classList.add('g'); await beat('caller'); await sleep(300); }
      else if (R.sums[p] <= S) {
        if (!assafShown) { assafShown = true; await assafMoment(R, p); }
        else { row.classList.add('catcher'); AU.play('stamp'); AU.vib('thump'); await sleep(350); }
      } else { row.classList.add('safe'); await sleep(last ? 60 : 150); }
    }
    /* beat 3: the verdict when nobody caught the caller */
    if (!R.assaf) {
      await sleep(280); AU.play('clean'); AU.vib('rise');
      anim(big, [{ transform: tf(195, 168, 1, -5) }, { transform: tf(195, 164, 1.2, -7), offset: 0.4 }, { transform: tf(195, 168, 1, -5) }], { duration: 520, easing: EL });
      FX.burst(195, 168, 60, { speed: 420, g: 320, life: 1.2, cols: ['#F7EFD9', '#FFC27A', '#fff'], r: 2.6 });
      $('rw' + R.caller).classList.add('catcher'); live(T('yaniv') + ', ' + seatName(R.caller));
      await beat('clean'); await sleep(900);
    }
    /* beat 4: the stamp steps aside, the hands tuck down, the score comes in, the points are added */
    await sleep(250);
    var top = R.assaf ? bigA : big;
    if (R.assaf) anim(big, [{ opacity: 0.5 }, { opacity: 0 }], { duration: 200 });
    anim(top, [{ transform: top.style.transform }, { transform: tf(ltr ? 176 : 214, 76, 0.42, -2) }], { duration: 380, easing: EO });
    R.idx = HIST.length; lastR = R;
    openScore(R, 320); AU.play('whoosh'); await sleep(460); await beat('cable');
    ui = 'scoring'; stage.classList.add('scsw'); swName();
    await scoreBeat(R);
    HIST.push({ caller: R.caller, assaf: R.assaf, gains: R.gains, after: R.after, landings: R.landings, out: R.out });
    drawTotals(); save();
    /* one dry line, at most, from a lift */
    var who = null, kind = null;
    if (R.assaf && R.caller !== 0) { who = R.caller; kind = 'caught'; }
    else if (R.assaf && R.lowest[0] !== 0) { who = R.lowest[0]; kind = 'catch'; }
    else if (R.out.filter(function (o) { return o !== 0; }).length) { who = R.out.filter(function (o) { return o !== 0; })[0]; kind = 'out'; }
    else if (!R.assaf && R.caller !== 0) { who = R.caller; kind = 'win'; }
    else { R.order.forEach(function (o) { if (o !== 0 && R.gains[o] >= 25 && who === null) { who = o; kind = 'stuck'; } }); }
    if (who !== null && line(SEAT[who].id, kind)) { var qp = $('quip'); qp.innerHTML = markHTML(SEAT[who].id) + '<b>' + SEAT[who].P.name + '</b><span style="direction:' + (ltr ? 'ltr' : 'rtl') + '">' + line(SEAT[who].id, kind) + '</span>'; qp.classList.add('on'); live(SEAT[who].P.name + ': ' + line(SEAT[who].id, kind)); }
    $('nextB').textContent = (G.winner !== null || G.players[0].out) ? T('cont') : T('next');
    $('next').classList.add('on'); ui = 'revealed';
    if (auto) setTimeout(nextRound, 60);
  }
  /* the hands: full rows while they are counted, a compact stack at the bottom while the score is on stage */
  function rowGeo(k, n, tucked) { if (tucked) return { y: 662 - (n - k) * 46, h: 40 }; return { y: rowY(k, n), h: n <= 4 ? 60 : n === 5 ? 56 : 52 }; }
  function fullH(n) { return Math.min(330, 662 - n * 46 - 104 - 14); }
  function layRows(R, tucked, ms) {
    var n = R.order.length, ltr = LTR();
    R.order.forEach(function (p, k) {
      var g = rowGeo(k, n, tucked), row = $('rw' + p), cards = R.hands[p].slice().sort(function (a, b) { return Y.rank(a) - Y.rank(b); }); if (!row) return;
      row.style.top = g.y + 'px'; row.style.height = g.h + 'px'; row.classList.toggle('tk', tucked);
      var f = tucked ? 0.8 : 1, cs = (cards.length > 5 ? 0.4 : 0.46) * f, step = (cards.length > 5 ? 28 : 34) * f, x0 = (ltr ? 204 : 186) - (cards.length - 1) * step / 2;
      cards.forEach(function (c, j) { place(c, { x: x0 + j * step, y: g.y + g.h / 2, s: cs }, ms, EO); });
    });
  }
  function openScore(R, ms) { layRows(R, !SC.legacy(), ms); SC.open(dispState(R), fullH(R.order.length)); }
  var lastR = null;
  /* the points are added, seat by seat in the order the hands were shown. It only draws: the game's state was scored by the engine. */
  async function scoreBeat(R) {
    var n = R.order.length, ltr = LTR(), rh = n <= 4 ? 60 : n === 5 ? 56 : 52, k;
    for (k = 0; k < n; k++) {
      var q = R.order[k], gain = R.gains[q], rw = $('rw' + q), sq = rw.querySelector('.sm'), from = R.before[q], land = null, out = R.out.indexOf(q) >= 0;
      R.landings.forEach(function (l) { if (l.p === q) land = l; });
      rw.classList.remove('safe');
      if (SC.legacy()) {                                                   // today's route, exactly as in the default prototype
        if (gain === 0) { sq.textContent = '0'; sq.className = 'sm num g'; var cp = SC.cabin(q, from, 0); FX.burst(cp.x, cp.y, 8, { speed: 70, g: 0, life: 0.5, cols: [MARK[SEAT[q].id][0], '#fff'] }); AU.play('join'); await sleep(260); continue; }
        sq.textContent = '+' + gain; sq.className = 'sm num' + (q === R.caller ? ' r' : '');
        var c0 = SC.cabin(q, from, 0), ms = Math.min(1100, 280 + gain * 13), sx = ltr ? 339 : 51;
        await flyChip('+' + gain, sx, rowY(k, n) + rh / 2, c0.x, c0.y, q === R.caller && R.assaf ? '' : 'p', 340);
        AU.play('cable', ms / 1000); SC.cabin(q, from + gain, ms, 'cubic-bezier(.4,0,.3,1)'); await sleep(ms); AU.play('clunk'); if (q === 0) AU.vib('thump');
        if (land) {
          await sleep(260); await beat('landing'); var cl = SC.cabin(q, land.from, 0); AU.play('back'); AU.vib('double');
          FX.burst(cl.x, cl.y, 26, { speed: 200, g: 60, life: 0.7, cols: ['#F7EFD9', '#FFC27A'] });
          SC.cabin(q, land.to, 620, 'cubic-bezier(.5,0,.2,1)'); sq.textContent = land.to; sq.className = 'sm num g'; await sleep(700); AU.play('clunk');
        } else if (out) { await sleep(200); SC.cabin(q, R.after[q], 300); AU.play('dark'); if (q === 0) AU.vib('slam'); rw.classList.add('safe'); await sleep(450); await beat('out'); }
        await sleep(140); continue;
      }
      if (gain === 0) { sq.textContent = '0'; sq.className = 'sm num g'; var zp = SC.anchor(q); SC.zero(q); FX.burst(zp.x, zp.y, 8, { speed: 70, g: 0, life: 0.5, cols: [MARK[SEAT[q].id][0], '#fff'] }); AU.play('join'); await sleep(300); continue; }
      sq.textContent = '+' + gain; sq.className = 'sm num' + (q === R.caller ? ' r' : '');
      var a0 = ctr(sq), a1 = SC.anchor(q);
      await flyChip('+' + gain, a0.x, a0.y, a1.x, a1.y, q === R.caller && R.assaf ? '' : 'p', 340);
      await SC.add(q, from, gain, { red: q === R.caller && R.assaf, pen: G.opts.penalty, land: land, out: out, me: q === 0 });
      if (out) rw.classList.add('safe');
      await sleep(140);
    }
    await SC.settle(); await beat('settled');
  }
  /* the test copy: another display, and the same round's points are added again */
  async function replay() {
    if (ui !== 'revealed' || !lastR) return;
    var R = lastR; ui = 'scoring'; ff = false; SC.close();
    R.order.forEach(function (p) { var sm = $('rw' + p).querySelector('.sm'), c = p === R.caller; sm.textContent = c && R.assaf ? R.sums[p] + G.opts.penalty : R.sums[p]; sm.className = 'sm num' + (c ? (R.assaf ? ' r' : ' g') : ''); });
    openScore(R, 300); await sleep(520); await scoreBeat(R); ui = 'revealed';
    if (auto) setTimeout(nextRound, 60);
  }
  function swName() { $('scName').textContent = T('c_' + SC.id()); var sr = $('scoreRow'); if (sr) { sr.querySelector('.lb').textContent = T('scoreView'); sr.querySelector('.val').textContent = T('c_' + SC.id()); } }
  function useScore(id) {
    if (ui === 'scoring' || ui === 'reveal') return;
    PREF.score = id; savePrefs(); SC.use(id); swName(); AU.play('slide'); AU.vib('tick');
    if (ui === 'revealed') replay(); else if (ui === 'over') drawFin(); else if (G && ui !== 'setup') SC.build();
  }
  function stepScore(d) { var L = SC.list, i = (L.indexOf(SC.id()) + d + L.length) % L.length; useScore(L[i]); }
  function flyChip(text, x0, y0, x1, y1, cls, ms) {
    var c = document.createElement('div'); c.className = 'chip num ' + (cls || ''); c.textContent = text; stage.appendChild(c);
    return anim(c, [{ transform: 'translate(' + x0 + 'px,' + y0 + 'px) scale(.6)', opacity: 0 }, { transform: 'translate(' + x0 + 'px,' + (y0 - 14) + 'px) scale(1.15)', opacity: 1, offset: 0.25 }, { transform: 'translate(' + x1 + 'px,' + y1 + 'px) scale(.7)', opacity: 1 }], { duration: ms, easing: 'cubic-bezier(.5,0,.3,1)' }).then(function () { c.remove(); });
  }
  /* Assaf: a breath of silence, the red stamp comes down on the cream one, the room shakes once, the lamp swings, and the 30 flies to the caller */
  async function assafMoment(R, p) {
    var big = $('big'), bigA = $('bigA'), mine = p === 0, S = R.sums[R.caller], row = $('rw' + p), crow = $('rw' + R.caller), n = R.order.length;
    await sleep(240);
    bigA.querySelector('span').textContent = T('assaf'); bigA.querySelector('.by').innerHTML = markHTML(SEAT[p].id);
    await anim(bigA, [{ transform: tf(195, mine ? 900 : -120, 2.5, mine ? -14 : 12), opacity: 0 }, { opacity: 1, offset: 0.35 }, { transform: tf(195, 160, 1, 6), opacity: 1 }], { duration: 180, easing: EI });
    AU.play('assaf'); AU.vib('slam'); live(T('assaf') + ' ' + seatName(p));
    if (!RM() && !ff) { stage.classList.remove('shake'); stage.offsetWidth; stage.classList.add('shake'); anim($('flash'), [{ opacity: 0.42 }, { opacity: 0 }], { duration: 110, easing: 'linear' }); }
    FX.burst(195, 164, 40, { speed: 640, lines: true, g: 0, drag: 3.2, life: 0.42, r: 2.4, cols: ['#F7EFD9', '#FFB4A6'] });
    FX.burst(195, 170, 46, { speed: 380, g: 520, life: 0.9, cols: ['#E2472F', '#E2472F', '#B32C1B', '#F7EFD9'], w: 210, h: 70, r: 3.2 });   // ink
    if (!RM() && !ff) { var lamp = $('lamp'); lamp.classList.remove('swing'); lamp.offsetWidth; lamp.classList.add('swing'); }
    anim(big, [{ transform: tf(195, 168, 1, -5), opacity: 1 }, { transform: tf(214, 206, 0.92, -13), opacity: 0.5 }], { duration: 260, easing: EO });
    anim(bigA, [{ transform: tf(195, 160, 1, 6) }, { transform: tf(195, 160, 1.09, 7), offset: 0.35 }, { transform: tf(195, 160, 1, 6) }], { duration: 300, easing: EL });
    row.classList.add('catcher'); crow.classList.add('caught'); R.hands[p].forEach(function (c) { C[c].el.classList.add('asf'); });
    await beat('assaf'); await sleep(820);
    var sx = LTR() ? 339 : 51, ky = rowY(0, n) + (n <= 4 ? 30 : n === 5 ? 28 : 26), sm = crow.querySelector('.sm');
    await flyChip('+' + G.opts.penalty, 195, 160, sx, ky, '', 440);
    sm.className = 'sm num r';
    for (var v = 1; v <= 6; v++) { sm.textContent = S + Math.round(G.opts.penalty * v / 6); AU.play('tick', v === 6); await sleep(60); }
    AU.vib('thump'); await beat('penalty'); await sleep(380);
  }
  async function nextRound() {
    if (ui !== 'revealed') return;
    ui = 'busy'; $('next').classList.remove('on'); $('quip').classList.remove('on'); stage.classList.remove('rev');
    Array.prototype.slice.call($('rows').children).forEach(function (r) { r.classList.remove('on'); });
    anim($('big'), [{ opacity: 0 }], { duration: 1 }); anim($('bigA'), [{ opacity: $('bigA').style.opacity }, { opacity: 0 }], { duration: 200 });
    $('dim').classList.remove('on'); SC.close(); stage.classList.remove('scsw'); lastR = null; SC.build(); FX.snow(true);
    if (G.winner !== null || G.players[0].out) { await sleep(250); $('rows').innerHTML = ''; showOver(); return; }
    Y.fullDeck().forEach(function (c, j) { C[c].el.className = 'cd down'; place(c, { x: DECK.x, y: DECK.y, r: 0, s: 0.82, z: 60 - j, face: false, op: 1 }, 320, EO, (j % 9) * 12); });
    AU.play('riffle'); await sleep(430);
    $('rows').innerHTML = ''; $('seats').style.opacity = 1; $('bar').style.opacity = 1; $('bar').style.pointerEvents = '';
    await dealRound(); runTurns();
  }
  function showOver() {
    var meOut = G.players[0].out, w = G.winner;
    if (w === null) { var best = 1e9; Y.active(G).forEach(function (p) { if (G.players[p].total < best) { best = G.players[p].total; w = p; } }); }
    var iWon = w === 0, st = G.players[0].stats, o = $('over');
    ui = 'over'; stage.classList.add('rev');
    Y.fullDeck().forEach(function (c) { place(c, { op: 0 }, 0); }); $('seats').style.opacity = 0; $('bar').style.opacity = 0;
    o.querySelector('.who').innerHTML = '<div class="stamp rough' + (iWon ? ' fill' : '') + '"><span>' + (iWon ? T('won') : SEAT[w].P.name) + '</span></div>' + (iWon ? '' : '<div class="line" style="direction:' + (LTR() ? 'ltr' : 'rtl') + '">' + line(SEAT[w].id, 'champ') + '</div>') + '<div id="finBox"></div>';
    overW = w; drawFin();
    o.querySelector('.stats').innerHTML = '<div><b class="num">' + G.round + '</b><span>' + T('rounds') + '</span></div><div><b class="num">' + st.assafsCaught + '</b><span>' + T('assafs') + '</span></div><div><b class="num">' + st.landings + '</b><span>' + T('lands') + '</span></div>';
    $('againB').textContent = T('again'); $('exitB').textContent = T('exit');
    o.classList.add('on'); store('yvsc.game', null); SC.close(); SC.build(); $('score').classList.add('hid'); $('turnP').classList.remove('on'); stage.classList.add('scsw'); swName();
    if (iWon) { AU.play('win'); AU.vib('rise'); FX.burst(195, 250, 80, { speed: 460, g: 300, life: 1.5, cols: ['#F7EFD9', '#FFC27A', '#E2472F'], r: 2.8 }); } else AU.play('lose');
    live(iWon ? T('won') : T('wonBy') + ' ' + SEAT[w].P.name);
    if (auto && window.__yv.onOver) window.__yv.onOver(w);
  }

  var overW = null;
  function drawFin() {                                                     // the standings: today's list for the route, the display's own final view otherwise
    var box = $('finBox'), w = overW, st = dispState(null); if (!box) return;
    if (SC.legacy()) { box.innerHTML = '<div class="fin">' + SEAT.map(function (x, i) { return i; }).sort(function (x, y) { return G.players[x].total - G.players[y].total; }).map(function (i) { return '<div class="' + (i === w ? 'w' : '') + (G.players[i].out ? ' o' : '') + '">' + markHTML(SEAT[i].id) + '<span>' + seatName(i) + '</span><b class="num">' + G.players[i].total + '</b></div>'; }).join('') + '</div>'; return; }
    var h = Math.min(270, SEAT.length <= 3 ? 190 : SEAT.length === 4 ? 232 : 270);
    box.innerHTML = '<div class="finS" id="finS" style="height:' + h + 'px">' + SC.html(st, h, 'final') + '</div>'; SC.dress($('finS'), st);
  }

  /* ---------- the thumb ---------- */
  var K = 1;
  function fit() { var k = Math.min(window.innerWidth / 390, window.innerHeight / 844); K = k; $('scaler').style.transform = 'scale(' + k + ')'; }
  function pt(e) { var r = stage.getBoundingClientRect(); return { x: (e.clientX - r.left) / K, y: (e.clientY - r.top) / K }; }
  stage.addEventListener('pointerdown', function (e) {
    AU.unlock();
    if (ui === 'bots' && !e.target.closest('button')) { ff = true; return; }
    if (ui === 'scoring') { ff = true; return; }
    var el = e.target.closest('.cd'); if (!el) return;
    var code = el.dataset.c;
    if (ui === 'take') { if (Y.takeable(G.prev).indexOf(code) >= 0) myTake(code); else if (G.deck[0] === code) myTake('deck'); return; }
    if (ui === 'slapwin') { if (code === G.slapCard) doSlap(); return; }
    if (ui !== 'throw' || G.players[0].hand.indexOf(code) < 0) return;
    var p = pt(e); ptr = { id: e.pointerId, code: code, x0: p.x, y0: p.y, moved: false, drag: false, lp: false, ly: p.y, lt: e.timeStamp, vy: 0 };
    try { stage.setPointerCapture(e.pointerId); } catch (x) {}
    ptr.timer = setTimeout(function () { if (ptr && !ptr.moved) { ptr.lp = true; pickBest(code); } }, 380);
  });
  stage.addEventListener('pointermove', function (e) {
    if (!ptr || e.pointerId !== ptr.id) return;
    var p = pt(e), dx = p.x - ptr.x0, dy = p.y - ptr.y0;
    if (e.timeStamp > ptr.lt) { ptr.vy = 0.6 * ptr.vy + 0.4 * (p.y - ptr.ly) / (e.timeStamp - ptr.lt); ptr.ly = p.y; ptr.lt = e.timeStamp; }
    if (!ptr.moved && Math.sqrt(dx * dx + dy * dy) > 9) { ptr.moved = true; clearTimeout(ptr.timer); }
    if (ptr.moved && !ptr.drag && dy < -10 && Math.abs(dy) > Math.abs(dx) * 0.7) {
      if (!(sel.indexOf(ptr.code) >= 0 && Y.classify(sel, G.opts))) { sel = [ptr.code]; AU.play('pick'); }
      joinSet = []; ptr.codes = myHand().filter(function (c) { return sel.indexOf(c) >= 0; });
      ptr.base = ptr.codes.map(function (c) { return { x: C[c].x, y: C[c].y }; }); ptr.drag = true; AU.vib('tick'); layHand(160); $('place').classList.add('lit');
    }
    if (ptr.drag) ptr.codes.forEach(function (c, i) {
      var lead = c === ptr.code, el = C[c].el; el.classList.add('up');
      place(c, { x: ptr.base[i].x + dx * (lead ? 1 : 0.9), y: ptr.base[i].y + dy * (lead ? 1 : 0.93), r: dx * 0.04, s: C[c].s, z: 300 + i }, lead ? 0 : 60, 'linear');
    });
  });
  function up(e) {
    if (!ptr || e.pointerId !== ptr.id) return;
    clearTimeout(ptr.timer); var p = pt(e), dy = p.y - ptr.y0, q = ptr; ptr = null;
    if (q.drag) { if (e.type !== 'pointercancel' && (dy < -84 || q.vy < -0.55)) myThrow(); else { AU.play('drop'); refresh(); } }
    else if (!q.lp && !q.moved && e.type !== 'pointercancel') tapCard(q.code);
  }
  stage.addEventListener('pointerup', up); stage.addEventListener('pointercancel', up);
  $('place').addEventListener('click', myThrow);
  $('deckTap').addEventListener('click', function () { myTake('deck'); });
  $('bYaniv').addEventListener('click', myCall);
  $('slapS').addEventListener('pointerdown', function (e) { e.stopPropagation(); doSlap(); });
  $('nextB').addEventListener('click', nextRound);
  $('bSort').addEventListener('click', function () { PREF.sort = PREF.sort === 'rank' ? 'suit' : 'rank'; savePrefs(); setBar(); AU.play('slide'); AU.vib('tick'); if (G) layHand(260); });
  $('againB').addEventListener('click', function () { AU.unlock(); newGame(); });
  $('exitB').addEventListener('click', showSetup);
  document.addEventListener('keydown', function (e) {                      // a keyboard path, for the desktop and for switch access
    if (e.target.closest && e.target.closest('button') && (e.key === 'Enter' || e.key === ' ')) return;
    if (e.key === 'Enter' && ui === 'throw' && sel.length) myThrow();
    if ((e.key === 'y' || e.key === 'Y') && ui === 'throw') myCall();
    if (e.key === 'd' && ui === 'take') myTake('deck');
    if (e.key === ' ' && ui === 'slapwin') doSlap();
    if (/^[1-7]$/.test(e.key) && ui === 'throw') { var h = myHand(); if (h[+e.key - 1]) tapCard(h[+e.key - 1]); }
  });
  document.addEventListener('visibilitychange', function () { paused = document.hidden || sheetOpen; if (!document.hidden) save(); });

  /* ---------- setup, sheets ---------- */
  var sheetOpen = false;
  function sw(id, label, val) { return '<div class="row"><span class="lb">' + label + '</span><span class="sp"></span><button class="sw" role="switch" id="' + id + '" aria-checked="' + (val ? 'true' : 'false') + '" aria-label="' + label + '"></button></div>'; }
  function seg(id, label, vals, cur) { return '<div class="row"><span class="lb">' + label + '</span><span class="sp"></span><span class="seg" id="' + id + '">' + vals.map(function (v) { return '<button data-v="' + v[0] + '" aria-pressed="' + (String(v[0]) === String(cur) ? 'true' : 'false') + '"' + (v[2] ? ' class="num"' : '') + '>' + v[1] + '</button>'; }).join('') + '</span></div>'; }
  function O() { return Y.options(PREF.opts); }
  function rulesSummary() { var o = O(); return [T('yanivAt') + o.yanivAt, T('assaf').replace('!', '') + ' ' + o.penalty, o.slapdown ? T('slapdown') : null, o.landings !== 'off' ? T('landings') : null, o.handSize + ' ' + T('cards')].filter(Boolean).join(' · '); }
  function showSetup() {
    gen++; ui = 'setup'; stage.classList.add('pre'); G = null; SB = null; $('board').classList.remove('on'); store('yvsc.game', null); clearOverlays(); cardsEl.innerHTML = ''; $('seats').innerHTML = ''; $('score').innerHTML = ''; $('over').classList.remove('on');
    $('bar').style.opacity = 0; $('deckN').textContent = ''; setBar(); setLight(); drawSetup(); $('setup').classList.add('on');
  }
  function drawSetup() {
    var o = O(), s = $('setup');
    s.querySelector('.ttl span').textContent = T('yaniv');
    s.querySelector('.lifts').innerHTML = B.ORDER.map(function (id) { return '<button class="lift" data-id="' + id + '" aria-pressed="' + (PREF.seats.indexOf(id) >= 0 ? 'true' : 'false') + '">' + markHTML(id) + B.PERSONAS[id].name + '</button>'; }).join('');
    $('setLimit').innerHTML = seg('sgLimit', T('upto'), [[100, '100', 1], [200, '200', 1]], o.limit);
    $('fanx').innerHTML = ['AS', '5H', 'X1', 'JD', 'KC'].map(function (c, i) { var f = faceHTML(c); return '<div class="cd" style="--k:' + f.k + ';transform:translate(' + ((i - 2) * 46) + 'px,' + (Math.abs(i - 2) * Math.abs(i - 2) * 7) + 'px) rotate(' + ((i - 2) * 9) + 'deg) scale(1.02);z-index:' + i + '"><div class="in"><div class="f front ' + f.cls + '">' + f.h + '</div></div></div>'; }).join('');
    $('rulesSum').textContent = rulesSummary(); $('rulesB').querySelector('.lb').textContent = T('rules'); $('dealB').textContent = T('deal'); $('realB').textContent = T('real'); $('testB').textContent = T('test'); swName();
  }
  $('setup').addEventListener('click', function (e) {
    var l = e.target.closest('.lift'), b = e.target.closest('#sgLimit button');
    if (l) { var id = l.dataset.id, i = PREF.seats.indexOf(id); if (i >= 0) { if (PREF.seats.length > 1) PREF.seats.splice(i, 1); } else PREF.seats.push(id); savePrefs(); AU.unlock(); AU.play('pick'); AU.vib('tick'); drawSetup(); }
    if (b) { PREF.opts.limit = +b.dataset.v; savePrefs(); AU.play('pick'); AU.vib('tick'); drawSetup(); }
  });
  $('dealB').addEventListener('click', function () { AU.unlock(); newGame(); });
  $('rulesB').addEventListener('click', function () { openSheet('rules'); });
  $('bPause').addEventListener('click', function () { if (ui !== 'setup') openSheet('pause'); });
  $('scoreTap').addEventListener('click', function () { if (G && ui !== 'setup' && ui !== 'reveal' && ui !== 'scoring') openSheet('table'); });
  $('scPrev').addEventListener('click', function (e) { e.stopPropagation(); stepScore(-1); }); $('scNext').addEventListener('click', function (e) { e.stopPropagation(); stepScore(1); });
  $('scSw').addEventListener('pointerdown', function (e) { e.stopPropagation(); });
  $('scoreRow').addEventListener('click', function () { openSheet('score'); });
  $('testB').addEventListener('click', function () { AU.unlock(); testRound(); });
  function deviceRows() {
    return sw('swSound', T('sound'), PREF.sound) + sw('swHaptic', T('haptic'), PREF.haptic) + sw('swLeft', T('left'), PREF.left) + sw('swCalm', T('calm'), RM()) +
      seg('sgLang', T('lang'), [['he', 'עב'], ['en', 'EN'], ['ru', 'RU'], ['ka', 'ქა']], PREF.lang) + '<button class="row" id="voiceB" style="width:100%"><span class="lb">' + T('voice') + '</span><span class="sp"></span><svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true"><path d="M6 3l5 5-5 5" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" opacity=".6"/></svg></button>';
  }
  function openSheet(kind) {
    var o = O(), h = '', sh = $('sheet');
    if (kind === 'rules') h = '<h2>' + T('rules') + '</h2>' + seg('sgYan', T('yanivAt'), [[7, '7', 1], [5, '5', 1]], o.yanivAt) + seg('sgPen', T('penalty'), [[30, '30', 1], [25, '25', 1]], o.penalty) +
      seg('sgLand', T('landings'), [['exact', T('exact')], ['fifties', T('fifties')], ['off', T('off')]], o.landings) + sw('swSlap', T('slapdown'), o.slapdown) + sw('swLow', T('lowest'), o.lowestZero) +
      sw('swJok', T('jokerSets'), o.jokerInSets) + seg('sgCards', T('cards'), [[5, '5', 1], [7, '7', 1]], o.handSize) + '<div class="hr"></div>' + deviceRows();
    if (kind === 'score') h = '<h2>' + T('scoreView') + '</h2>' + pickHTML();
    if (kind === 'pause') h = '<button class="btn" id="shCont">' + T('cont') + '</button><div class="hr"></div><button class="row" id="shScore" style="width:100%"><span class="lb">' + T('scoreView') + '</span><span class="sp"></span><span style="font-weight:700">' + T('c_' + SC.id()) + '</span></button>' + deviceRows() + '<div class="hr"></div><button class="btn t" id="shNew">' + T('newgame') + '</button>';
    if (kind === 'voice') h = '<h2>' + T('voice') + '</h2>' + ['yaniv', 'assaf'].map(function (w, i) { return '<div class="row vrow"><span class="stamp' + (i ? ' a' : '') + ' mini"><span>' + T(w) + '</span></span><span class="sp"></span>' + (i ? '<span class="wave"><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i><i></i></span><button class="rec play" aria-label="' + T('listen') + '"><svg width="18" height="18" viewBox="0 0 18 18" aria-hidden="true"><path d="M5 3l10 6-10 6z" fill="currentColor"/></svg></button>' : '') + '<button class="rec" aria-label="' + T('record') + '"><i></i></button></div>'; }).join('') + '<div class="hr"></div><div class="row"><span class="lb" style="color:var(--mut);font-size:14px">' + T('voiceNote') + '</span></div>';
    if (kind === 'table') {
      var st = dispState(null), fh = SEAT.length <= 3 ? 190 : SEAT.length === 4 ? 232 : 268;
      h = '<h2>' + T('table') + '</h2>' + (SC.legacy() ? '' : '<div class="shFull" id="shFull" style="height:' + fh + 'px">' + SC.html(st, fh, 'sheet') + '</div>') + '<table class="rt"><tr><th>' + T('round') + '</th>' + SEAT.map(function (s, i) { return '<th>' + markHTML(s.id) + '<br>' + seatName(i) + '</th>'; }).join('') + '</tr>';
      HIST.forEach(function (r, ri) { h += '<tr><td>' + (ri + 1) + '</td>' + SEAT.map(function (s, i) { var g = r.gains[i]; return g === undefined ? '<td></td>' : '<td class="' + (g === 0 ? 'z' : (r.assaf && r.caller === i ? 'a' : '')) + '">' + (g === 0 ? '0' : '+' + g) + '</td>'; }).join('') + '</tr>'; });
      h += '<tr class="t"><td>' + T('total') + '</td>' + SEAT.map(function (s, i) { return '<td>' + (G.players[i].out ? T('out') : G.players[i].total) + '</td>'; }).join('') + '</tr></table>';
    }
    sh.innerHTML = h; sh.dataset.kind = kind; sh.style.direction = LTR() ? 'ltr' : 'rtl'; if ($('shFull')) SC.dress($('shFull'), dispState(null)); sheetOpen = true; paused = true; $('scrim').classList.add('on'); sh.classList.add('on'); AU.play('slide');
  }
  function pickHTML() { return '<div class="pick">' + SC.list.map(function (id) { return '<button data-pick="' + id + '" aria-pressed="' + (id === SC.id() ? 'true' : 'false') + '">' + T('c_' + id) + '</button>'; }).join('') + '</div>'; }
  function closeSheet() { sheetOpen = false; paused = document.hidden; $('scrim').classList.remove('on'); $('sheet').classList.remove('on'); if (ui === 'setup') drawSetup(); }
  $('scrim').addEventListener('click', closeSheet);
  $('sheet').addEventListener('click', function (e) {
    var b = e.target.closest('button'); if (!b) return;
    var kind = $('sheet').dataset.kind, sg = b.parentNode.id, v = b.dataset.v;
    if (b.id === 'shCont') return closeSheet();
    if (b.id === 'shScore') return openSheet('score');
    if (b.dataset.pick) { closeSheet(); return useScore(b.dataset.pick); }
    if (b.id === 'shNew') { closeSheet(); return showSetup(); }
    if (b.id === 'voiceB') return openSheet('voice');
    if (b.classList.contains('rec')) return;
    if (b.classList.contains('sw')) {
      var on = b.getAttribute('aria-checked') !== 'true';
      if (b.id === 'swSound') { PREF.sound = on; AU.setSound(on); } if (b.id === 'swHaptic') { PREF.haptic = on; AU.setHaptic(on); }
      if (b.id === 'swLeft') PREF.left = on; if (b.id === 'swCalm') { PREF.calm = on; FX.setReduced(on); }
      if (b.id === 'swSlap') PREF.opts.slapdown = on; if (b.id === 'swLow') PREF.opts.lowestZero = on; if (b.id === 'swJok') PREF.opts.jokerInSets = on;
    }
    if (sg === 'sgYan') PREF.opts.yanivAt = +v; if (sg === 'sgPen') PREF.opts.penalty = +v; if (sg === 'sgLand') PREF.opts.landings = v; if (sg === 'sgCards') PREF.opts.handSize = +v;
    if (sg === 'sgLang') { PREF.lang = v; }
    savePrefs(); AU.play('pick'); AU.vib('tick'); setBar();
    if (sg === 'sgLang' && G && !SB) { buildSeats(); buildCable(); layAll(0); }
    if (sg === 'sgLang' && SB) { buildCable(); sbDraw(); }
    openSheet(kind);
  });


  /* ---------- real cards on the table: the phone deals nothing and counts everything ---------- */
  var SB = null, PEOPLE = ['me', 'kudebi', 'soliko', 'sadzele', 'pirveli', 'shino'];
  function sbOpen(n, o) {
    gen++; ui = 'board'; clearOverlays(); stage.classList.remove('pre'); $('setup').classList.remove('on'); $('over').classList.remove('on'); cardsEl.innerHTML = ''; $('seats').innerHTML = '';
    $('bar').style.opacity = 0; $('bar').style.pointerEvents = 'none'; $('deckN').textContent = '';
    SEAT = PEOPLE.slice(0, n).map(function (id) { return { id: id, P: { name: '' } }; });
    G = Y.createGame(n, PREF.opts); HIST = []; o = o || {};
    SB = { n: n, phase: 'idle', caller: null, sums: {}, order: [], cur: 0, entry: '', dealer: o.dealer || 0, names: o.names || null, gains: null };
    (o.totals || []).forEach(function (t, i) { G.players[i].total = t; G.players[i].out = t > G.opts.limit; });
    buildCable(); sbDraw(); $('board').classList.add('on'); setBar();
  }
  function sbDraw() {
    var h = '', rh = Math.min(80, Math.floor(430 / SB.n)), i;
    for (i = 0; i < SB.n; i++) {
      var pl = G.players[i], cur = SB.phase === 'sums' && SB.order[SB.cur] === i, done = SB.sums[i] !== undefined, box = '';
      if (SB.phase === 'sums' && !pl.out) box = '<b class="en num">' + (cur ? SB.entry : (done ? SB.sums[i] : '')) + '</b>';
      if (SB.gains && SB.gains[i] !== undefined) box = '<b class="en gn num' + (SB.gains[i] === 0 ? ' z' : '') + '">' + (SB.gains[i] === 0 ? '0' : '+' + SB.gains[i]) + '</b>';
      h += '<button class="sbr' + (pl.out ? ' out' : '') + (cur ? ' cur' : '') + (G.winner === i ? ' win' : '') + '" data-i="' + i + '" id="sbr' + i + '" style="height:' + (rh - 8) + 'px;--c:' + MARK[SEAT[i].id][0] + '">' +
        '<i class="mk ' + MARK[SEAT[i].id][1] + '"></i>' + (SB.names ? '<span class="nm">' + SB.names[i] + '</span>' : '') +
        (SB.dealer === i && SB.phase === 'idle' && !pl.out && G.winner === null ? '<i class="dl" role="img" aria-label="' + T('dealer') + '"></i>' : '') +
        (SB.caller === i ? '<em>' + T('yaniv') + '</em>' : '') + (G.winner === i ? '<em>' + T('wonBy') + '</em>' : '') + '<span class="sp"></span>' + box +
        '<b class="tt num">' + (pl.out ? T('out') : pl.total) + '</b></button>';
    }
    $('sbRows').innerHTML = h;
    $('sbPad').classList.toggle('on', SB.phase === 'sums'); $('sbTools').style.visibility = SB.phase === 'idle' ? 'visible' : 'hidden';
    $('sbSeats').innerHTML = !HIST.length && SB.phase === 'idle' ? seg('sgSeats', T('players'), [[2, '2', 1], [3, '3', 1], [4, '4', 1], [5, '5', 1], [6, '6', 1]], SB.n) : '';
    $('sbUndo').textContent = T('undo'); $('sbUndo').style.visibility = HIST.length ? 'visible' : 'hidden';
    $('sbAgain').textContent = T('again'); $('sbAgain').style.display = G.winner !== null ? '' : 'none';
  }
  function sbTapRow(i) {
    if (!SB || SB.phase !== 'idle' || G.players[i].out || G.winner !== null) return;
    SB.caller = i; SB.order = [i]; var j = Y.nextActive(G, i); while (j !== i) { SB.order.push(j); j = Y.nextActive(G, j); }
    SB.sums = {}; SB.cur = 0; SB.entry = ''; SB.gains = null; SB.phase = 'sums'; AU.play('pick'); AU.vib('thump'); sbDraw();
  }
  function sbKey(k) {
    if (!SB || SB.phase !== 'sums') return;
    var who = SB.order[SB.cur];
    if (k === 'back') {
      if (SB.entry) SB.entry = SB.entry.slice(0, -1);
      else if (SB.cur > 0) { SB.cur--; SB.entry = String(SB.sums[SB.order[SB.cur]]); delete SB.sums[SB.order[SB.cur]]; }
      else { SB.phase = 'idle'; SB.caller = null; }
      AU.play('drop'); return sbDraw();
    }
    if (k !== 'ok') { if (SB.entry.length >= 2) return; SB.entry = SB.entry === '0' ? k : SB.entry + k; AU.play('pick'); AU.vib('tick'); }
    var v = +SB.entry, full = SB.entry.length === 2 || (k === 'ok' && SB.entry !== '');
    if (who === SB.caller && SB.entry !== '' && v > G.opts.yanivAt) {                 // a caller cannot hold more than the call allows: refuse, softly
      SB.entry = ''; sbDraw(); AU.play('drop'); AU.vib('double'); anim($('sbr' + who), [{ transform: 'translateX(-7px)' }, { transform: 'translateX(6px)' }, { transform: 'translateX(-3px)' }, { transform: 'none' }], { duration: 260, easing: 'linear' }); return;
    }
    if (!full) return sbDraw();
    SB.sums[who] = v; SB.entry = ''; SB.cur++;
    if (SB.cur < SB.order.length) return sbDraw();
    sbVerdict();
  }
  async function sbVerdict() {
    var before = G.players.map(function (p) { return { total: p.total, out: p.out, stats: JSON.parse(JSON.stringify(p.stats)) }; }), dealer = SB.dealer;
    var R = Y.scoreFromSums(G, SB.caller, SB.sums), big = $('big'), bigA = $('bigA'), i;
    SB.phase = 'show'; ui = 'scoring'; ff = false; sbDraw(); $('board').classList.add('dimmed'); $('dim').classList.add('on');
    for (i = 0; i < SB.n; i++) if (R.before[i] !== undefined) { G.players[i].total = R.before[i]; }
    big.querySelector('span').textContent = T('yaniv'); AU.play('whoosh'); AU.play('call'); AU.vib('rise');
    await anim(big, [{ transform: tf(195, 420, 0.5, 0), opacity: 0 }, { transform: tf(195, 300, 1.16, -8), opacity: 1, offset: 0.72 }, { transform: tf(195, 306, 1, -5), opacity: 1 }], { duration: 460, easing: EO });
    AU.play('sign'); await sleep(R.assaf ? 620 : 300);
    if (R.assaf) {
      bigA.querySelector('span').textContent = T('assaf'); bigA.querySelector('.by').innerHTML = markHTML(SEAT[R.lowest[0]].id);
      await anim(bigA, [{ transform: tf(195, -120, 2.5, 12), opacity: 0 }, { opacity: 1, offset: 0.35 }, { transform: tf(195, 298, 1, 6), opacity: 1 }], { duration: 180, easing: EI });
      AU.play('assaf'); AU.vib('slam');
      if (!RM() && !ff) { stage.classList.remove('shake'); stage.offsetWidth; stage.classList.add('shake'); anim($('flash'), [{ opacity: 0.42 }, { opacity: 0 }], { duration: 110, easing: 'linear' }); var lamp = $('lamp'); lamp.classList.remove('swing'); lamp.offsetWidth; lamp.classList.add('swing'); }
      FX.burst(195, 300, 40, { speed: 640, lines: true, g: 0, drag: 3.2, life: 0.42, r: 2.4, cols: ['#F7EFD9', '#FFB4A6'] });
      FX.burst(195, 306, 46, { speed: 380, g: 520, life: 0.9, cols: ['#E2472F', '#E2472F', '#B32C1B', '#F7EFD9'], w: 210, h: 70, r: 3.2 });
      anim(big, [{ transform: tf(195, 306, 1, -5), opacity: 1 }, { transform: tf(214, 344, 0.92, -13), opacity: 0.5 }], { duration: 260, easing: EO });
      await beat('sb-assaf'); await sleep(1000);
    } else { AU.play('clean'); FX.burst(195, 306, 50, { speed: 400, g: 320, life: 1.1, cols: ['#F7EFD9', '#FFC27A', '#fff'], r: 2.6 }); await beat('sb-clean'); await sleep(800); }
    var top = R.assaf ? bigA : big; if (R.assaf) anim(big, [{ opacity: 0.5 }, { opacity: 0 }], { duration: 200 });
    await anim(top, [{ transform: top.style.transform, opacity: 1 }, { transform: tf(195, 300, 0.6, -2), opacity: 0 }], { duration: 300, easing: EO });
    $('board').classList.remove('dimmed'); $('dim').classList.remove('on'); SB.gains = R.gains; SB.caller = null; SB.phase = 'show';
    for (i = 0; i < SB.n; i++) if (R.before[i] !== undefined) G.players[i].total = R.before[i];
    var outs = {}; R.out.forEach(function (o) { outs[o] = 1; G.players[o].out = false; }); sbDraw();
    for (var k = 0; k < R.order.length; k++) {
      var q = R.order[k], gain = R.gains[q], land = null; R.landings.forEach(function (l) { if (l.p === q) land = l; });
      if (gain === 0) { AU.play('join'); await sleep(200); continue; }
      var ms = Math.min(1000, 260 + gain * 12); AU.play('cable', ms / 1000); moveCab(q, R.before[q] + gain, ms, 'cubic-bezier(.4,0,.3,1)');
      G.players[q].total = R.before[q] + gain; sbDraw(); await sleep(ms); AU.play('clunk');
      if (land) { await sleep(240); var cl = moveCab(q, land.from, 0); AU.play('back'); AU.vib('double'); FX.burst(cl.x, cl.y, 26, { speed: 200, g: 60, life: 0.7, cols: ['#F7EFD9', '#FFC27A'] }); moveCab(q, land.to, 620, 'cubic-bezier(.5,0,.2,1)'); G.players[q].total = land.to; sbDraw(); await sleep(680); }
      if (outs[q]) { G.players[q].out = true; AU.play('dark'); sbDraw(); await sleep(380); }
      await sleep(120);
    }
    for (i = 0; i < SB.n; i++) if (R.after[i] !== undefined) { G.players[i].total = R.after[i]; G.players[i].out = R.after[i] > G.opts.limit; }
    HIST.push({ caller: R.caller, assaf: R.assaf, gains: R.gains, after: R.after, landings: R.landings, out: R.out, undo: before, dealer: dealer });
    SB.phase = 'idle'; SB.sums = {}; if (R.nextStarter !== null) SB.dealer = R.nextStarter; ui = 'board'; sbDraw();
    if (G.winner !== null) { AU.play('win'); AU.vib('rise'); FX.burst(195, 300, 70, { speed: 440, g: 300, life: 1.4, cols: ['#F7EFD9', '#FFC27A', '#E2472F'], r: 2.8 }); }
    setTimeout(function () { if (SB && SB.phase === 'idle') { SB.gains = null; sbDraw(); } }, 2600);
  }
  function sbUndo() {
    if (!SB || SB.phase !== 'idle' || !HIST.length) return;
    var h = HIST.pop(); h.undo.forEach(function (b, i) { G.players[i].total = b.total; G.players[i].out = b.out; G.players[i].stats = b.stats; moveCab(i, b.total, 300, EO); });
    G.winner = null; G.phase = 'idle'; SB.dealer = h.dealer; SB.gains = null; AU.play('slide'); sbDraw();
  }
  $('sbRows').addEventListener('click', function (e) { var b = e.target.closest('.sbr'); if (b) { AU.unlock(); sbTapRow(+b.dataset.i); } });
  $('sbPad').addEventListener('click', function (e) { var b = e.target.closest('button'); if (b) sbKey(b.dataset.k); });
  $('sbSeats').addEventListener('click', function (e) { var b = e.target.closest('button'); if (b) { AU.play('pick'); sbOpen(+b.dataset.v, { names: SB.names }); } });
  $('sbUndo').addEventListener('click', sbUndo);
  $('sbAgain').addEventListener('click', function () { sbOpen(SB.n, { names: SB.names }); });
  $('realB').addEventListener('click', function () { AU.unlock(); sbOpen(4); });

  /* ---------- start ---------- */
  function resume(sv) {
    try {
      G = sv.G; SEAT = sv.seats.map(function (id) { return id === 'me' ? { id: 'me' } : { id: id, P: B.PERSONAS[id], mem: {} }; }); HIST = sv.hist || []; bur = sv.bur || {};
      if (G.phase !== 'throw' || G.winner !== null) return false;
      ui = 'busy'; stage.classList.remove('pre'); mkCards(); buildSeats(); buildCable(); setBar(); setLight(); $('bar').style.opacity = 1; layAll(0); runTurns(); return true;
    } catch (e) { return false; }
  }
  SC.init({ stage: stage, K: function () { return K; }, sleep: function (ms) { return sleep(ms); }, mt: mt, anim: anim, RM: RM, T: T, AU: AU, FX: FX, beat: beat, hist: function () { return HIST; }, state: function () { return dispState(null); } });
  SC.use(PREF.score);
  /* the fixed test of the score brief: five seats on 12, 47, 48, 133 and 168 (to 200); Kudebi calls with 5 and is caught by Pirveli (133 + 5 + 30 = 168),
     Sadzele lands exactly on 200 and goes back to 100, and two seats change places. From these totals nobody can reach exactly 100 in one round. */
  var TEST = { seats: ['kudebi', 'soliko', 'sadzele', 'pirveli'], hands: [['3C', '4D', '6H'], ['AC', '4H'], ['2S', '9D', 'JC'], ['2D', '3H', '7S', 'QS', 'KH'], ['AD', '3S']], prev: ['8C'], totals: [47, 133, 12, 168, 48], round: 7, turn: 1,
    hist: [[9, 31, 0, 22, 14], [21, 31, 3, 50, 14], [21, 62, 3, 71, 30], [30, 85, 12, 96, 30], [47, 100, 12, 131, 37], [47, 133, 12, 168, 48]].map(function (a) { return { caller: 0, assaf: false, gains: {}, after: a, landings: [], out: [] }; }) };
  function testRound(o) {
    o = o || {}; var sc = JSON.parse(JSON.stringify(TEST)); for (var k in o) sc[k] = o[k];
    window.__yv.scene(sc); sleepFast = !!o.fastAll; ui = 'busy'; $('seat1').classList.remove('turn');
    if (o.hold) return;
    sleep(o.fastAll ? 1 : 900).then(function () { G.turn = 1; return reveal(Y.apply(G, { t: 'yaniv' })[0]); });
  }
  window.addEventListener('resize', fit); fit();
  AU.setSound(PREF.sound); AU.setHaptic(PREF.haptic);
  FX.init($('snow'), $('fx'), RM());
  window.__yv = { get G() { return G; }, get ui() { return ui; }, auto: function (v) { auto = v; if (v) { if (ui === 'throw' || ui === 'take') autoMove(); if (ui === 'revealed') nextRound(); } }, pref: PREF, newGame: newGame, hist: function () { return HIST; },
    fast: function (v) { sleepFast = v; }, score: useScore, scoreId: function () { return SC.id(); }, test: testRound, replay: replay, sc: SC, face: faceHTML, board: sbOpen, redraw: sbDraw, rowTap: sbTapRow, key: sbKey, undo: sbUndo, over: showOver, tap: tapCard, best: pickBest, 'throw': myThrow, take: myTake, call: myCall, next: nextRound, sheet: openSheet, setup: showSetup, say: say, slap: doSlap,
    /* build a table by hand: {seats, opts, hands, prev, deckTop, totals, turn, round, lang, left, hist} */
    scene: function (o) {
      gen++; ff = false; sleepFast = true; clearOverlays(); stage.classList.remove('pre'); $('setup').classList.remove('on'); $('over').classList.remove('on');
      if (o.lang) PREF.lang = o.lang; PREF.left = !!o.left; PREF.sort = o.sort || 'rank'; PREF.taught = !o.teach;
      SEAT = [{ id: 'me' }].concat(o.seats.map(function (id) { return { id: id, P: B.PERSONAS[id], mem: {} }; }));
      G = Y.createGame(SEAT.length, o.opts || {}); HIST = o.hist || []; bur = {}; sel = []; joinSet = [];
      var used = [].concat.apply([], o.hands).concat(o.prev || [], o.buried || []), rest = (o.deckTop || []).concat(Y.fullDeck().filter(function (c) { return used.indexOf(c) < 0 && (o.deckTop || []).indexOf(c) < 0; }));
      G.players.forEach(function (p, i) { p.hand = o.hands[i].slice(); p.total = (o.totals || [])[i] || 0; p.out = (o.out || []).indexOf(i) >= 0; if (o.stats && o.stats[i]) p.stats = o.stats[i]; });
      G.deck = rest.filter(function (c) { return used.indexOf(c) < 0; }); G.buried = o.buried || []; var pc = o.prev ? Y.classify(o.prev, G.opts) : null; G.prev = pc ? { kind: pc.kind, cards: pc.cards, by: -1 } : null;
      G.phase = 'throw'; G.turn = o.turn || 0; G.round = o.round || 1; G.turns = o.turns || 3; G.starter = 0;
      if (o.names) o.names.forEach(function (nm, i) { if (i > 0 && nm !== null) SEAT[i].P = { name: nm, think: [600, 900] }; });
      SB = null; $('board').classList.remove('on'); stage.classList.toggle('xl', !!o.xl);
      mkCards(); buildSeats(); buildCable(); setBar(); setLight(); $('bar').style.opacity = 1; ui = 'busy'; layAll(0);
      $('myClock').style.display = o.clock ? '' : 'none'; if (o.clock) $('myClock').firstChild.style.transform = 'scaleX(' + o.clock + ')';
      (o.held || []).forEach(function (hs) { var se = $('seat' + hs[0]); se.classList.add('held'); se.querySelector('.tot').textContent = hs[1]; });
      if (o.seatClock) { var sc = document.createElement('i'); sc.className = 'sclock'; sc.innerHTML = '<b style="transform:scaleX(' + o.seatClock[1] + ')"></b>'; $('seat' + o.seatClock[0]).querySelector('.tag').appendChild(sc); }
      $('banner').textContent = o.banner || ''; $('banner').classList.toggle('on', !!o.banner); stage.classList.toggle('wait', !!o.wait);
      if (o.fast === false) sleepFast = false;
      if (G.turn === 0) startMyTurn(); else if (o.run) runTurns(); else { ui = 'bots'; $('seat' + G.turn).classList.add('turn'); layAll(0); }
    } };
  var sleepFast = false, _sleep = sleep; sleep = function (ms) { return _sleep(sleepFast ? Math.min(ms, 4) : ms); };
  var sv = load('yvsc.game');
  function boot() { if (!(sv && sv.G && resume(sv))) showSetup(); }
  if (window.claude && window.claude.hot && window.claude.hot.ready) window.claude.hot.ready(boot); else boot();
})();
