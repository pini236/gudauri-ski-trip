/* Reference rules of the explaining game (אליאס), for the fixtures. Pure functions, no clock, no randomness of their own:
   the deck takes an injected generator (tests seed mulberry32, the apps seed from the platform's secure random).
   Spec: docs/handoff/2026-12-03-games-explain-design/HANDOFF.md section 3, with decisions 98 to 104 applied:
   the snowball clock only, the number wheels and the stamp card instead of the route (so no token place), stations as before. */
'use strict';
(function (root) {
  function clamp(x, a, b) { return Math.max(a, Math.min(b, x)); }
  function lerp(a, b, t) { return a + (b - a) * t; }
  /* ---- seeded generator (the same as tools/yaniv/yaniv.js rng) ---- */
  function mulberry32(seed) { var s = seed >>> 0; return function () { s = (s + 0x6D2B79F5) >>> 0; var t = s; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }

  /* ---- 1. round total ---- */
  /* Skip cost of each word of a round, in order. rule: minus (1), free (0), three (0 for the first three skips, then 1).
     open and tie rounds have no skips that cost. Recomputed from scratch whenever the review changes a row. */
  function skipCosts(words, rule, kind) {
    var free = 3, open = kind === 'open' || kind === 'tie';
    return words.map(function (w) {
      if (w.res !== 'skip') return 0;
      if (open || rule === 'free') return 0;
      if (rule === 'minus') return 1;
      if (free > 0) { free--; return 0; }
      return 1;
    });
  }
  /* round: {team, kind: normal|mime|open|tie, words: [{res: ok|skip|last, by}]}, by = the team that took the last word (or null). */
  function roundTotal(round, rule) {
    var m = round.kind === 'mime' ? 2 : 1, costs = skipCosts(round.words, rule, round.kind), ok = 0, cost = 0, bonus = 0, lastBy = null;
    round.words.forEach(function (w, i) {
      if (w.res === 'ok') ok++; if (w.res === 'skip') cost += costs[i];
      if (w.res === 'last') lastBy = w.by === undefined ? null : w.by;
    });
    if (lastBy === round.team) bonus = m;
    return { total: ok * m - cost + bonus, ok: ok, cost: cost, otherBonus: lastBy !== null && lastBy !== round.team ? { team: lastBy, points: 1 } : null };
  }

  /* ---- 2. stations, scores, end ---- */
  function stations(target) { return [Math.ceil(target / 3), Math.ceil(target * 2 / 3)]; }
  function createGame(n, target) {
    var t = [], i; for (i = 0; i < n; i++) t.push({ id: i, score: 0, st: 0, mimeNext: false });
    return { teams: t, target: target, turn: 0, final: false, queue: [], over: false, winner: null, tied: null };
  }
  /* A team gains (or loses) points; the stations fire the first time its score is at or above them and below the target. */
  function addPoints(g, id, pts) {
    var t = g.teams[id], s = stations(g.target), before = t.score, ev = [];
    t.score = Math.max(0, t.score + pts);
    if (pts > 0 && t.score < g.target) {
      if (t.st < 1 && t.score >= s[0]) { t.st = 1; g.queue.push(id); ev.push('open'); }
      if (t.st < 2 && t.score >= s[1]) { t.st = 2; t.mimeNext = true; ev.push('mime'); }
    }
    if (pts > 0 && t.score >= g.target) g.final = true;
    return ev;
  }
  /* What is played next: a queued open round first (explained by the team that passed the station), then the regular turn. */
  function nextRound(g) {
    if (g.over) return null;
    if (g.tied) return { kind: 'tie', teams: g.tied.slice() };
    if (g.queue.length) return { kind: 'open', team: g.queue[0] };
    var team = g.turn % g.teams.length;
    return g.teams[team].mimeNext ? { kind: 'mime', team: team, T: 45, pack: 'verbs' } : { kind: 'normal', team: team };
  }
  function leaders(g) { var top = Math.max.apply(null, g.teams.map(function (t) { return t.score; })); return g.teams.filter(function (t) { return t.score === top; }).map(function (t) { return t.id; }); }
  function checkEnd(g) {
    if (!g.final || g.tied === null && g.turn % g.teams.length !== 0) return;
    var l = leaders(g);
    if (l.length === 1) { g.over = true; g.winner = l[0]; g.tied = null; } else g.tied = l;
  }
  /* Apply a finished round. extra: {picked} for open (the team that gets the +2; null for nobody) and tie (+1). Returns the events. */
  function applyRound(g, round, rule, extra) {
    var ev = [];
    if (round.kind === 'open') {
      g.queue.shift();
      if (extra && extra.picked !== null && extra.picked !== undefined) ev = ev.concat(addPoints(g, extra.picked, 2));
      checkEnd(g); return ev;
    }
    if (round.kind === 'tie') {
      if (extra && extra.picked !== null && extra.picked !== undefined) addPoints(g, extra.picked, 1);
      checkEnd(g); return ev;
    }
    var r = roundTotal(round, rule);
    if (round.kind === 'mime') g.teams[round.team].mimeNext = false;
    ev = ev.concat(addPoints(g, round.team, r.total));
    if (r.total < 0 || r.total === 0) { /* a negative total is clamped by addPoints; nothing else to fire */ }
    if (r.otherBonus) ev = ev.concat(addPoints(g, r.otherBonus.team, r.otherBonus.points));
    g.turn++;
    checkEnd(g); return ev;
  }

  /* ---- 3. stamp card boxes (the wheels' sibling): s1 boxes per row, the box size by the target ---- */
  function boxes(target, width) {
    var s = stations(target)[0], size = Math.min(46, Math.floor((width || 250) / s - 3));
    return { perRow: s, rows: Math.ceil(target / s), size: size, stationBoxes: stations(target), summit: target };
  }

  /* ---- 4. the snowball clock ---- */
  /* The course: two straight segments A to B and B to C, on a W x CH band (342 x 92 or 110): A=(330,18), B=(128,round(.44*CH)), C=(20,CH-8).
     The last five seconds are the second segment: u5 = 1 - 5/T. Radius 6 to 22 on the first, 22 to 37 on the second.
     The ball sits on the line, pushed to the normal side by its radius; it turns -56 degrees per second. */
  function snowball(T, CH, p) {
    p = clamp(p, 0, 1);
    var A = [330, 18], B = [128, Math.round(CH * .44)], C = [20, CH - 8], u5 = 1 - 5 / T, two = p > u5, f = two ? (p - u5) / (1 - u5) : p / u5;
    var P = two ? B : A, Q = two ? C : B, l = Math.hypot(Q[0] - P[0], Q[1] - P[1]), nx = -(Q[1] - P[1]) / l, ny = -(P[0] - Q[0]) / l;
    var r = two ? 22 + 15 * f : 6 + 16 * f, x = lerp(P[0], Q[0], f), y = lerp(P[1], Q[1], f);
    return { segment: two ? 2 : 1, f: f, x: x, y: y, cx: x + nx * r, cy: y + ny * r, r: r, rot: ((-p * T * 56) % 360) };
  }

  /* ---- 5. the deck: no repeat until a pack is used up ---- */
  function shuffle(n, rnd) { var a = [], i, j, t; for (i = 0; i < n; i++) a.push(i); for (i = n - 1; i > 0; i--) { j = Math.floor(rnd() * (i + 1)); t = a[i]; a[i] = a[j]; a[j] = t; } return a; }
  /* packs: {id: [words]} (words + maybe, in file order); decks: the saved state {id: {o: order, i: index}} (plain JSON, changed in place).
     ids: the packs switched on; the pack is picked with a weight equal to its size (one rnd() is spent even for one pack); then a
     reshuffle (n rnd() calls) only when the pack is used up or its size changed. */
  function draw(ids, packs, decks, rnd) {
    var tot = 0, k; ids.forEach(function (id) { tot += packs[id].length; });
    var r = rnd() * tot, id = ids[0];
    for (k = 0; k < ids.length; k++) { r -= packs[ids[k]].length; if (r < 0) { id = ids[k]; break; } }
    var ws = packs[id], d = decks[id];
    if (!d || d.i >= d.o.length || d.o.length !== ws.length) d = decks[id] = { o: shuffle(ws.length, rnd), i: 0 };
    return { pack: id, word: ws[d.o[d.i++]], index: d.o[d.i - 1] };
  }

  /* ---- 6. text fit, against a stated metric table (the fixture), so every platform can prove its search ---- */
  var METRIC = { space: .25, narrow: .28, normal: .5, narrowChars: '"\'.,:;!׳״' };
  function textWidth(s, size) { var w = 0; for (var i = 0; i < s.length; i++) { var c = s.charAt(i); w += c === ' ' ? METRIC.space : METRIC.narrowChars.indexOf(c) >= 0 ? METRIC.narrow : METRIC.normal; } return w * size; }
  function wrap(text, size, W) { var words = text.split(' '), lines = [], cur = ''; words.forEach(function (w) { var t = cur ? cur + ' ' + w : w; if (cur && textWidth(t, size) > W) { lines.push(cur); cur = w; } else cur = t; }); lines.push(cur); return lines; }
  function fits(text, size, W, H) { var ls = wrap(text, size, W); return ls.length * size * 1.08 <= H && ls.every(function (l) { return textWidth(l, size) <= W; }); }
  /* The largest integer size in [lo, hi] at which the text fits; lo when none does. */
  function fitSize(text, W, H, hi, lo) { var a = lo, b = hi; while (a < b) { var m = Math.ceil((a + b) / 2); if (fits(text, m, W, H)) a = m; else b = m - 1; } return a; }

  var api = { mulberry32: mulberry32, skipCosts: skipCosts, roundTotal: roundTotal, stations: stations, createGame: createGame, addPoints: addPoints, nextRound: nextRound, applyRound: applyRound, boxes: boxes, snowball: snowball, shuffle: shuffle, draw: draw, fitSize: fitSize, METRIC: METRIC };
  if (typeof module !== 'undefined') module.exports = api; else root.Explain = api;
})(this);
