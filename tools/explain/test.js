#!/usr/bin/env node
/* Tests of the explaining game's reference rules, and the writer of the shared fixtures.
     node tools/explain/test.js            check everything, compare with the fixtures on disk
     node tools/explain/test.js --write    check, then (re)write tools/fixtures/explain-rules.json and games-page-tiles.json
   Hand-written expectations are checked against the engine; the clock, deck and fit values are written from the engine
   after the hand-checked anchor points pass. Each platform's test reads the two JSON files and proves the same values. */
'use strict';
var fs = require('fs'), path = require('path');
var E = require('./explain.js'), T = require('./tiles.js');
var FIX = path.join(__dirname, '..', 'fixtures'), WRITE = process.argv.indexOf('--write') >= 0;
var fails = 0, checks = 0;
function eq(a, b) { return JSON.stringify(a) === JSON.stringify(b); }
function ok(c, m) { checks++; if (!c) { fails++; console.log('FAIL ' + m); } }
function near(a, b, tol) { return Math.abs(a - b) <= tol; }
function W(s) { return s.split(' ').map(function (c) { var m = c.split(':'); return { res: m[0], by: m.length > 1 ? (m[1] === 'n' ? null : +m[1]) : undefined }; }); }

/* ---- 1. round totals (hand-written) ---- */
var totals = [
  { name: 'three ok, no skips', rule: 'minus', kind: 'normal', team: 0, words: 'ok ok ok', total: 3 },
  { name: 'skip costs one under minus', rule: 'minus', kind: 'normal', team: 0, words: 'ok skip ok skip', total: 0 },
  { name: 'free: skips cost nothing', rule: 'free', kind: 'normal', team: 0, words: 'ok skip skip skip skip ok', total: 2 },
  { name: 'three: first three free, the rest cost', rule: 'three', kind: 'normal', team: 0, words: 'skip skip skip skip skip ok', total: -1, costs: [0, 0, 0, 1, 1, 0] },
  { name: 'mime doubles the words', rule: 'minus', kind: 'mime', team: 0, words: 'ok ok skip', total: 3 },
  { name: 'last word to the same team', rule: 'minus', kind: 'normal', team: 0, words: 'ok ok last:0', total: 3 },
  { name: 'last word to the same team in mime', rule: 'minus', kind: 'mime', team: 0, words: 'ok last:0', total: 4 },
  { name: 'last word to another team: it gets +1', rule: 'minus', kind: 'normal', team: 0, words: 'ok ok last:1', total: 2, other: { team: 1, points: 1 } },
  { name: 'last word to nobody', rule: 'minus', kind: 'normal', team: 0, words: 'ok last:n', total: 1 },
  { name: 'costs more than words (the score clamps at zero in the game)', rule: 'minus', kind: 'normal', team: 0, words: 'skip skip ok', total: -1 }
];
totals.forEach(function (c) {
  var r = E.roundTotal({ team: c.team, kind: c.kind, words: W(c.words) }, c.rule);
  ok(r.total === c.total, 'total ' + c.name + ' -> ' + r.total);
  ok(eq(r.otherBonus, c.other || null), 'other bonus ' + c.name);
  if (c.costs) ok(eq(E.skipCosts(W(c.words), c.rule, c.kind), c.costs), 'costs ' + c.name);
});
/* a review change: under `three`, turning the first skip into a correct word frees the fourth skip */
(function () {
  var before = W('skip skip skip skip ok'), after = W('ok skip skip skip ok');
  ok(eq(E.skipCosts(before, 'three', 'normal'), [0, 0, 0, 1, 0]), 'review before');
  ok(eq(E.skipCosts(after, 'three', 'normal'), [0, 0, 0, 0, 0]), 'review after');
  totals.push({ name: 'review change: a skip turned correct under three', rule: 'three', kind: 'normal', team: 0, words: 'skip skip skip skip ok', total: 0, review: null });
  ok(E.roundTotal({ team: 0, kind: 'normal', words: before }, 'three').total === 0, 'review total before (one correct, the fourth skip costs)');
  ok(E.roundTotal({ team: 0, kind: 'normal', words: after }, 'three').total === 2, 'review total after');
  totals[totals.length - 1].review = { row: 0, to: 'ok', total: 2 };
})();

/* ---- 2. stations ---- */
[[15, 5, 10], [30, 10, 20], [45, 15, 30], [12, 4, 8]].forEach(function (c) { ok(eq(E.stations(c[0]), [c[1], c[2]]), 'stations ' + c[0]); });

/* scripted games: each step is a round and what must hold after it */
var games = [
  { name: 'pass s1 exactly: an open round is queued; the next round is it', teams: 2, target: 15, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok ok ok ok' }, scores: [5, 0], st: [1, 0], events: ['open'], next: { kind: 'open', team: 0 }, turn: 1 },
    { round: { kind: 'open' }, picked: 1, scores: [5, 2], st: [1, 0], next: { kind: 'normal', team: 1 }, turn: 1 } ] },
  { name: 'jump over s1 and s2 in one round: both fire, the open word first, then mime', teams: 2, target: 15, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok ok ok ok ok ok ok ok ok ok' }, scores: [11, 0], st: [2, 0], events: ['open', 'mime'], next: { kind: 'open', team: 0 }, turn: 1 },
    { round: { kind: 'open' }, picked: null, scores: [11, 0], st: [2, 0], next: { kind: 'normal', team: 1 }, turn: 1 },
    { round: { team: 1, kind: 'normal', words: 'ok' }, scores: [11, 1], st: [2, 0], next: { kind: 'mime', team: 0, T: 45, pack: 'verbs' }, turn: 2 } ] },
  { name: 'mime flag clears after the mime round', teams: 2, target: 30, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok ok ok ok ok ok ok ok ok' }, scores: [10, 0], st: [1, 0], events: ['open'], turn: 1 },
    { round: { kind: 'open' }, picked: 0, scores: [12, 0], st: [1, 0], turn: 1 },
    { round: { team: 1, kind: 'normal', words: 'ok' }, scores: [12, 1], st: [1, 0], turn: 2 } ] },
  { name: 'a station by the open-word bonus fires too (queued, section 6)', teams: 2, target: 15, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok ok ok' }, scores: [4, 0], st: [0, 0], turn: 1 },
    { round: { team: 1, kind: 'normal', words: 'ok' }, scores: [4, 1], st: [0, 0], turn: 2 },
    { round: { team: 0, kind: 'normal', words: 'skip skip ok ok ok' }, scores: [5, 1], st: [1, 0], events: ['open'], next: { kind: 'open', team: 0 }, turn: 3 } ] },
  { name: 'the other team takes the last word and passes a station with the +1', teams: 2, target: 15, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok' }, scores: [1, 0], st: [0, 0], turn: 1 },
    { round: { team: 1, kind: 'normal', words: 'ok ok ok ok' }, scores: [1, 4], st: [0, 0], turn: 2 },
    { round: { team: 0, kind: 'normal', words: 'ok last:1' }, scores: [2, 5], st: [0, 1], events: ['open'], next: { kind: 'open', team: 1 }, turn: 3 } ] },
  { name: 'never a station at or above the target', teams: 2, target: 15, rule: 'free', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok ok ok ok ok ok ok ok ok ok ok ok ok ok' }, scores: [15, 0], st: [0, 0], events: [], final: true, turn: 1 } ] },
  { name: 'first to the target, the others still play: the lap ends and the leader wins', teams: 3, target: 5, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok ok ok ok ok' }, scores: [6, 0, 0], final: true, over: false, turn: 1 },
    { round: { team: 1, kind: 'normal', words: 'ok ok' }, scores: [6, 2, 0], over: false, turn: 2 },
    { round: { team: 2, kind: 'normal', words: 'ok' }, scores: [6, 2, 1], over: true, winner: 0, turn: 3 } ] },
  { name: 'last in the lap reaches the target: ends at once', teams: 2, target: 5, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok' }, scores: [2, 0], turn: 1 },
    { round: { team: 1, kind: 'normal', words: 'ok ok ok ok ok ok' }, scores: [2, 6], final: true, over: true, winner: 1, turn: 2, ignoreQueue: true } ] },
  { name: 'two teams tie at the end of the lap: tie rounds until one leads', teams: 2, target: 3, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok ok' }, scores: [3, 0], final: true, turn: 1 },
    { round: { team: 1, kind: 'normal', words: 'ok ok ok' }, scores: [3, 3], final: true, over: false, tied: [0, 1], next: { kind: 'tie', teams: [0, 1] }, turn: 2, ignoreQueue: true },
    { round: { kind: 'tie' }, picked: 1, scores: [3, 4], over: true, winner: 1, turn: 2 } ] },
  { name: 'a tie round that picks nobody leaves the tie', teams: 2, target: 3, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok ok' }, scores: [3, 0], turn: 1 },
    { round: { team: 1, kind: 'normal', words: 'ok ok ok' }, scores: [3, 3], tied: [0, 1], turn: 2, ignoreQueue: true },
    { round: { kind: 'tie' }, picked: null, scores: [3, 3], over: false, tied: [0, 1], turn: 2 } ] },
  { name: 'one team only: every round ends the lap', teams: 1, target: 3, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'ok ok' }, scores: [2], over: false, turn: 1 },
    { round: { team: 0, kind: 'normal', words: 'ok ok' }, scores: [4], over: true, winner: 0, turn: 2 } ] },
  { name: 'a score never goes below zero', teams: 2, target: 15, rule: 'minus', steps: [
    { round: { team: 0, kind: 'normal', words: 'skip skip' }, scores: [0, 0], turn: 1 } ] }
];
games.forEach(function (c) {
  var g = E.createGame(c.teams, c.target);
  c.steps.forEach(function (s, i) {
    var round = s.round.kind === 'open' || s.round.kind === 'tie' ? { kind: s.round.kind } : { team: s.round.team, kind: s.round.kind, words: W(s.round.words) };
    var ev;
    ev = E.applyRound(g, round, c.rule, { picked: s.picked });
    var n = c.name + ' step ' + i;
    ok(eq(g.teams.map(function (t) { return t.score; }), s.scores), n + ' scores ' + g.teams.map(function (t) { return t.score; }));
    if (s.st) ok(eq(g.teams.map(function (t) { return t.st; }), s.st), n + ' stations passed ' + g.teams.map(function (t) { return t.st; }));
    if (s.events) ok(eq(ev, s.events), n + ' events ' + ev);
    if (s.turn !== undefined) ok(g.turn === s.turn, n + ' turn ' + g.turn);
    if (s.final !== undefined) ok(g.final === s.final, n + ' final');
    if (s.over !== undefined) ok(g.over === s.over, n + ' over ' + g.over);
    if (s.winner !== undefined) ok(g.winner === s.winner, n + ' winner ' + g.winner);
    if (s.tied) ok(eq(g.tied, s.tied), n + ' tied ' + g.tied);
    if (s.next) ok(eq(E.nextRound(g), s.next), n + ' next ' + JSON.stringify(E.nextRound(g)));
    if (s.next === undefined && s.over) ok(E.nextRound(g) === null, n + ' no next after the end');
    if (s.ignoreQueue) g.queue = [];
  });
  /* the recorded form for the platforms' tests */
  c.final = true;
});
/* the queue after an open round that was not played: step 0 of the lap test left one open round queued; the test above played it */

/* ---- 3. boxes of the stamp card ---- */
var boxCases = [15, 30, 45, 12].map(function (t) { return { target: t, width: 250, expect: E.boxes(t, 250) }; });
ok(eq(boxCases.map(function (b) { return b.expect.size; }), [46, 22, 13, 46]), 'box sizes ' + boxCases.map(function (b) { return b.expect.size; }));
ok(boxCases[1].expect.perRow === 10 && boxCases[1].expect.rows === 3 && boxCases[2].expect.perRow === 15, 'box rows');

/* ---- 4. the snowball clock ---- */
var clock = [];
[[30, 92], [45, 110], [60, 110], [90, 92]].forEach(function (tc) {
  var T = tc[0], CH = tc[1], u5 = 1 - 5 / T;
  [0, .5, u5, 1 - 2.5 / T, 1].forEach(function (p) { var r = E.snowball(T, CH, p); clock.push({ T: T, CH: CH, p: p, segment: r.segment, x: r.x, y: r.y, cx: r.cx, cy: r.cy, r: r.r, rot: r.rot }); });
});
/* anchors by hand: the start is A with radius 6, the switch is B with radius 22, the end is C with radius 37 */
(function () {
  var a = E.snowball(60, 110, 0), b = E.snowball(60, 110, 1 - 5 / 60), c = E.snowball(60, 110, 1);
  ok(a.segment === 1 && near(a.x, 330, 1e-9) && near(a.y, 18, 1e-9) && near(a.r, 6, 1e-9), 'clock start');
  ok(b.segment === 1 && near(b.x, 128, 1e-9) && near(b.y, 48, 1e-9) && near(b.r, 22, 1e-9), 'clock at the switch (the last of the first segment)');
  ok(c.segment === 2 && near(c.x, 20, 1e-9) && near(c.y, 102, 1e-9) && near(c.r, 37, 1e-9), 'clock end');
  ok(E.snowball(60, 110, 1 - 5 / 60 + 1e-6).segment === 2, 'clock second segment starts after u5');
})();

/* ---- 5. the deck ---- */
var packs = { a: ['a0', 'a1', 'a2', 'a3', 'a4', 'a5', 'a6'], b: ['b0', 'b1', 'b2', 'b3', 'b4'] };
var deckCases = [];
[['a', 11], ['b', 29], ['a,b', 5]].forEach(function (c) {
  var ids = c[0].split(','), rnd = E.mulberry32(c[1]), decks = {}, seq = [];
  for (var i = 0; i < 20; i++) seq.push(E.draw(ids, packs, decks, rnd).word);
  deckCases.push({ ids: ids, seed: c[1], draws: 20, words: seq });
  /* no repeat inside one pass of a pack */
  if (ids.length === 1) { var n = packs[ids[0]].length; for (var k = 0; k + n <= 20; k += n) ok(new Set(seq.slice(k, k + n)).size === n, 'no repeat in a pass ' + c[0] + ' ' + k); }
  /* a save and restart in the middle gives the same words */
  var rnd2 = E.mulberry32(c[1]), d2 = {}, seq2 = [];
  for (i = 0; i < 20; i++) { if (i === 8) d2 = JSON.parse(JSON.stringify(d2)); seq2.push(E.draw(ids, packs, d2, rnd2).word); }
  ok(eq(seq, seq2), 'save and restart keeps the order ' + c[0]);
});
ok(deckCases[0].words.slice(0, 7).slice().sort().join() === packs.a.slice().sort().join(), 'the first pass uses every word once');
/* a pack that changed size is reshuffled */
(function () { var d = { a: { o: [2, 0, 1], i: 1 } }, w = E.draw(['a'], packs, d, E.mulberry32(1)); ok(d.a.o.length === 7 && d.a.i === 1, 'a pack that changed size is reshuffled'); })();

/* ---- 6. text fit ---- */
var phrases = ['רכבל', 'מקלחת קרה', 'הודעה קולית ארוכה', 'דוח חניה', 'חצ׳אפורי עם גבינה', 'שכן מלמעלה שמרעיש בשבת בבוקר', 'כוס קפה בבית קפה על הר בגאורגיה', 'אוטובוס'];
var fit = phrases.map(function (p) { return { text: p, W: 303, H: 200, hi: 84, lo: 22, size: E.fitSize(p, 303, 200, 84, 22) }; });
fit.forEach(function (f) { ok(f.size >= 22 && f.size <= 84, 'fit range ' + f.text); if (f.size < 84) ok(!(f.size < 84 && fits(f.text, f.size + 1)), 'fit is the largest ' + f.text); });
function fits(t, s) { var o = E.fitSize(t, 303, 200, s, s); return o === s && E.fitSize(t, 303, 200, 84, 22) >= s; }

/* ---- 7. tile rule ---- */
var tileCases = [
  { lang: 'he', last: null, played: [], fontScale: 1, expect: { count: 7, card: 'merge', grid: ['yaniv', 'alias', 'descent', 'school', 'snowball', 'fresh'], columns: 2, wideTail: null, newStamp: ['yaniv', 'alias'] } },
  { lang: 'en', last: null, played: [], fontScale: 1, expect: { count: 6, card: 'merge', grid: ['yaniv', 'descent', 'school', 'snowball', 'fresh'], columns: 2, wideTail: 'fresh', newStamp: ['yaniv'] } },
  { lang: 'ru', last: 'snowball', played: ['yaniv', 'snowball'], fontScale: 1, expect: { count: 6, card: 'snowball', grid: ['merge', 'yaniv', 'descent', 'school', 'fresh'], columns: 2, wideTail: 'fresh', newStamp: [] } },
  { lang: 'ka', last: 'yaniv', played: ['yaniv'], fontScale: 1.3, expect: { count: 6, card: 'yaniv', grid: ['merge', 'descent', 'school', 'snowball', 'fresh'], columns: 2, wideTail: 'fresh', newStamp: [] } },
  { lang: 'he', last: 'alias', played: ['alias'], fontScale: 1.31, expect: { count: 7, card: 'alias', grid: ['merge', 'yaniv', 'descent', 'school', 'snowball', 'fresh'], columns: 1, wideTail: null, newStamp: ['yaniv'] } },
  { lang: 'en', last: 'alias', played: [], fontScale: 1.5, expect: { count: 6, card: 'merge', grid: ['yaniv', 'descent', 'school', 'snowball', 'fresh'], columns: 1, wideTail: null, newStamp: ['yaniv'] } }
];
tileCases.forEach(function (c, i) { ok(eq(T.layout(c.lang, c.last, c.played, c.fontScale), c.expect), 'tiles case ' + i + ' ' + JSON.stringify(T.layout(c.lang, c.last, c.played, c.fontScale))); });

/* ---- files ---- */
var rules = {
  schema: 1,
  note: 'Rules of the explaining game (אליאס), written by tools/explain/test.js --write; never edit by hand. Spec: docs/handoff/2026-12-03-games-explain-design/HANDOFF.md section 3 with decisions 98 to 104: the snowball clock only, the number wheels and stamp card (no route, no token place). Every platform proves the same values in its own test. Words are `ok`, `skip`, `last` (+ `:team` = who took it, `:n` nobody); skip rules `minus`, `free`, `three`.',
  tol: 0.001,
  roundTotals: totals.map(function (c) { return { name: c.name, rule: c.rule, kind: c.kind, team: c.team, words: c.words, total: c.total, costs: E.skipCosts(W(c.words), c.rule, c.kind), otherBonus: E.roundTotal({ team: c.team, kind: c.kind, words: W(c.words) }, c.rule).otherBonus, review: c.review || null }; }),
  stations: [15, 30, 45, 12].map(function (t) { return { target: t, stations: E.stations(t) }; }),
  games: games.map(function (c) { return { name: c.name, teams: c.teams, target: c.target, rule: c.rule, note: 'A step: round (open and tie have no words; picked = the team that gets +2 or +1, null nobody); expected scores, stations passed per team, events fired, turn, final, over, winner, tied, next round. After a step with ignoreQueue the open rounds still queued are dropped (the test jumps to the next step).', steps: c.steps }; }),
  boxes: boxCases,
  clock: { note: 'The snowball clock: T seconds, CH the band height (92 or 110), p = elapsed / T. Segment 2 is the last five seconds. rot in degrees (negative turns the other way).', cases: clock },
  deck: { note: 'mulberry32(seed); draw(): one rnd() spent for the weighted pack pick, then n rnd() calls when the pack is (re)shuffled (descending Fisher-Yates, j = floor(rnd() * (i + 1))). Saved state is {pack: {o: order, i: index}}.', packs: packs, cases: deckCases },
  textFit: { note: 'Against this metric table only (the real fit uses the real font: within 1 px of the search, section 3 rule 9): width = size * (space 0.25, narrow chars 0.28, others 0.5); greedy wrap on spaces; fits when lines * size * 1.08 <= H and every line <= W. Integer sizes in [lo, hi], the largest that fits, lo when none.', metric: E.METRIC, cases: fit }
};
var tiles = { schema: 1, note: 'The games page tile rule, shared by both apps (written by tools/explain/test.js --write). Same first-game rule as GamesRules.order in LiveGames.kt (the game played last, or merge with no history; the rest in the default order), with yaniv and alias added after merge; alias only in Hebrew. fontScale above 1.3 (iPhone: an accessibility size) is one column. An odd tail (the grid after the card) makes the last tile a full-width row. `חדש` stamp on yaniv and alias until each is played.', defaultOrder: T.DEFAULT_ORDER, cases: tileCases };
function out(name, obj) {
  var f = path.join(FIX, name), s = JSON.stringify(obj, null, 1) + '\n';
  if (WRITE) { fs.writeFileSync(f, s); console.log('wrote ' + name); }
  else { var cur = fs.existsSync(f) ? fs.readFileSync(f, 'utf8') : ''; ok(cur === s, name + ' is not what the tests write; run with --write'); }
}
out('explain-rules.json', rules); out('games-page-tiles.json', tiles);
console.log(checks + ' checks, ' + fails + ' failed'); process.exit(fails ? 1 : 0);
