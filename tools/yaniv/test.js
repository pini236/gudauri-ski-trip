#!/usr/bin/env node
/* Tests of the Yaniv reference engine, and the writer of the shared fixtures.
     node tools/yaniv/test.js            check everything, compare with the fixtures on disk
     node tools/yaniv/test.js --write    check, then (re)write tools/fixtures/yaniv-rules.json and yaniv-games.json
   1. the hand-written cases of cases.js;  2. the hand-written scripted game;
   3. recorded whole games (seeded bots): replayed from the file with the engine alone, they must give the same scores;
   4. 1,200 random games: the 54 cards are always all there, no illegal state, every game ends. */
'use strict';
var fs = require('fs'), path = require('path');
var Y = require('./yaniv.js'), B = require('./bots.js'), C = require('./cases.js');
var FIX = path.join(__dirname, '..', 'fixtures'), WRITE = process.argv.indexOf('--write') >= 0;
var fails = 0, checks = 0;
function eq(a, b) { return JSON.stringify(a) === JSON.stringify(b); }
function ok(cond, msg) { checks++; if (!cond) { fails++; console.log('FAIL ' + msg); } }

/* ---- 1. hand-written cases ---- */
C.classify.forEach(function (c) {
  var r = Y.classify(c[0], Y.options(c[3] || {}));
  ok(c[1] === null ? r === null : (r && r.kind === c[1] && eq(r.cards, c[2])), 'classify ' + c[0].join(' ') + ' -> ' + JSON.stringify(r));
});
C.takeable.forEach(function (c) { ok(eq(Y.takeable({ kind: c[0], cards: c[1] }), c[2]), 'takeable ' + c[1].join(' ')); });
C.landing.forEach(function (c) { ok(Y.landing(c[0], c[1], Y.options(c[2])) === c[3], 'landing ' + JSON.stringify(c)); });
function arr(obj, n) { var a = []; for (var i = 0; i < n; i++) a.push(obj[i] === undefined ? null : obj[i]); return a; }
C.score.forEach(function (c) {
  var n = c.totals.length, g = Y.createGame(n, c.opts), e = c.expect;
  for (var i = 0; i < n; i++) { g.players[i].total = c.totals[i]; g.players[i].hand = c.hands[i].slice(); g.players[i].out = (c.out || []).indexOf(i) >= 0; }
  g.phase = 'throw'; g.turn = c.caller;
  var r = Y.apply(g, { t: 'yaniv' })[0];
  ok(r.assaf === e.assaf && eq(r.catchers, e.catchers) && eq(arr(r.gains, n), e.gains) && eq(arr(r.after, n), e.after) &&
     eq(r.landings, e.landings) && eq(r.out, e.out) && r.roundWinner === e.roundWinner && r.nextStarter === e.nextStarter && r.winner === e.winner &&
     (!e.lowest || eq(r.lowest, e.lowest)), 'score: ' + c.name + ' -> ' + JSON.stringify(r));
  /* the same case through the scoreboard's door: the hand totals alone */
  var g2 = Y.createGame(n, c.opts), sums = {};
  for (i = 0; i < n; i++) { g2.players[i].total = c.totals[i]; g2.players[i].out = (c.out || []).indexOf(i) >= 0; if (!g2.players[i].out) sums[i] = Y.sum(c.hands[i]); }
  var r2 = Y.scoreFromSums(g2, c.caller, sums);
  ok(eq(arr(r2.gains, n), e.gains) && eq(arr(r2.after, n), e.after) && r2.assaf === e.assaf && eq(r2.out, e.out) && r2.winner === e.winner, 'score from sums: ' + c.name);
});

/* ---- 2. the scripted game ---- */
function act(code) {
  if (code === 'Y') return { t: 'yaniv' }; if (code === 'D') return { t: 'take', from: 'deck' };
  if (code === 'S') return { t: 'slap' }; if (code === 'N') return { t: 'noslap' };
  if (code.charAt(0) === 'T') return { t: 'throw', cards: code.slice(2).split(',') };
  if (code.charAt(0) === 'P') return { t: 'take', from: code.slice(2) };
  throw new Error('bad move ' + code);
}
function code(a) { return a.t === 'yaniv' ? 'Y' : a.t === 'slap' ? 'S' : a.t === 'noslap' ? 'N' : a.t === 'throw' ? 'T:' + a.cards.join(',') : a.from === 'deck' ? 'D' : 'P:' + a.from; }
function restOfDeck(top) { return top.concat(Y.fullDeck().filter(function (c) { return top.indexOf(c) < 0; })); }
(function () {
  var s = C.script, g = Y.createGame(s.players, s.opts); g.starter = s.starter; Y.deal(g, restOfDeck(s.deckTop));
  s.steps.forEach(function (st, i) {
    var snap = JSON.stringify(g), err = null, ev = null;
    ok(g.turn === st.p, 'script step ' + i + ': it is seat ' + g.turn + "'s turn, the script says " + st.p);
    try { ev = Y.apply(g, act(st.a)); } catch (x) { err = x; }
    if (st.error) { ok(err !== null, 'script step ' + i + ' should be refused: ' + st.why); ok(JSON.stringify(g) === snap, 'script step ' + i + ': a refused move changed the game'); return; }
    ok(err === null, 'script step ' + i + ' ' + st.a + ': ' + (err && err.message));
    var e = st.expect || {};
    if (e.phase) ok(g.phase === e.phase, 'script step ' + i + ' phase ' + g.phase);
    if (e.slapCard) ok(g.slapCard === e.slapCard, 'script step ' + i + ' slap card');
    if (e.prev) ok(eq(g.prev.cards, e.prev), 'script step ' + i + ' table ' + g.prev.cards);
    if (e.buried) ok(eq(g.buried, e.buried), 'script step ' + i + ' buried ' + g.buried);
    if (e.hand0) ok(eq(g.players[0].hand, e.hand0), 'script step ' + i + ' hand 0 ' + g.players[0].hand);
    if (e.hand1) ok(eq(g.players[1].hand, e.hand1), 'script step ' + i + ' hand 1 ' + g.players[1].hand);
    if (e.reveal) { var r = ev[0]; ok(r.assaf === e.reveal.assaf && eq(arr(r.gains, 2), e.reveal.gains) && eq(arr(r.after, 2), e.reveal.after) && r.roundWinner === e.reveal.roundWinner, 'script reveal ' + JSON.stringify(r)); }
  });
})();

/* ---- 3 and 4. whole games ---- */
function conserve(g) {
  var all = g.deck.concat(g.buried); if (g.prev) all = all.concat(g.prev.cards); if (g.cur) all = all.concat(g.cur.cards);
  Y.active(g).forEach(function (p) { all = all.concat(g.players[p].hand); });
  return all.length === 54 && all.slice().sort().join() === Y.fullDeck().sort().join();
}
/* Plays one game with seeded bots and records it. seats: persona ids. */
function playRecorded(seed, seats, opts) {
  var rnd = Y.rng(seed), g = Y.createGame(seats.length, opts), mem = seats.map(function () { return {}; });
  var rec = { seed: seed, players: seats.length, opts: opts, rounds: [], winner: null }, feat = {}, guard = 0;
  g.starter = Math.floor(rnd() * seats.length); rec.firstStarter = g.starter;
  while (g.winner === null) {
    var deck = Y.shuffle(Y.fullDeck(), rnd), R = { deck: deck, starter: g.starter, moves: [], reshuffles: [] };
    Y.deal(g, deck); mem.forEach(function (m) { m.waited = 0; m.plan = null; });
    while (g.phase !== 'reveal' && g.phase !== 'gameover') {
      if (++guard > 200000) throw new Error('a game that does not end, seed ' + seed);
      var p = g.turn, a = B.move(g, p, B.PERSONAS[seats[p]], rnd, mem[p]);
      var ev = Y.apply(g, a, function (cards) { var d = Y.shuffle(cards, rnd); R.reshuffles.push(d.slice()); return d; });
      R.moves.push(p + code(a));
      if (g.phase !== 'reveal' && g.phase !== 'gameover') {
        if (!conserve(g)) throw new Error('cards lost, seed ' + seed);
        if (g.players[p].hand.length > g.opts.handSize) throw new Error('a hand grew, seed ' + seed);
      }
      ev.forEach(function (e) {
        if (e.e === 'reshuffle') feat.reshuffle = 1; if (e.e === 'slap') feat.slap = 1;
        if (e.e === 'throw' && e.kind === 'run' && e.cards.some(Y.isJoker)) { feat.jokerRun = 1; if (Y.isJoker(e.cards[0]) || Y.isJoker(e.cards[e.cards.length - 1])) feat.jokerEnd = 1; }
        if (e.e === 'pick' && Y.isJoker(e.card)) feat.jokerTaken = 1;
        if (e.e === 'reveal') {
          if (e.assaf) feat.assaf = 1; if (e.catchers.length > 1) feat.twoCatch = 1; if (e.lowest.length > 1) feat.tie = 1;
          if (e.landings.length) feat.landing = 1; if (e.assaf && e.landings.some(function (l) { return l.p === e.caller; })) feat.landingAfterAssaf = 1;
          if (e.out.length) feat.out = 1; if (e.out.length > 1) feat.twoOut = 1;
          R.result = { caller: e.caller, sums: arr(e.sums, seats.length), assaf: e.assaf, catchers: e.catchers, gains: arr(e.gains, seats.length),
            after: arr(e.after, seats.length), landings: e.landings, out: e.out, nextStarter: e.nextStarter };
        }
      });
    }
    rec.rounds.push(R);
  }
  rec.winner = g.winner; rec.stats = g.players.map(function (p) { return p.stats; });
  return { rec: rec, feat: feat, g: g };
}
/* Replays a recorded game with the engine alone (no bots, no generator) and compares every round's result. */
function replay(rec) {
  var g = Y.createGame(rec.players, rec.opts); g.starter = rec.firstStarter;
  rec.rounds.forEach(function (R, ri) {
    var rs = R.reshuffles.slice(), last = null;
    ok(g.starter === R.starter, 'replay seed ' + rec.seed + ' round ' + ri + ' starter');
    Y.deal(g, R.deck);
    R.moves.forEach(function (m) {
      ok(g.turn === +m.charAt(0), 'replay seed ' + rec.seed + ' round ' + ri + ' turn');
      var ev = Y.apply(g, act(m.slice(1)), function () { return rs.shift().slice(); });
      if (ev[0].e === 'reveal') last = ev[0];
    });
    var n = rec.players, x = R.result;
    ok(last && last.caller === x.caller && eq(arr(last.sums, n), x.sums) && last.assaf === x.assaf && eq(last.catchers, x.catchers) && eq(arr(last.gains, n), x.gains) &&
       eq(arr(last.after, n), x.after) && eq(last.landings, x.landings) && eq(last.out, x.out) && last.nextStarter === x.nextStarter, 'replay seed ' + rec.seed + ' round ' + ri + ' result');
  });
  ok(g.winner === rec.winner, 'replay seed ' + rec.seed + ' winner');
}

var SETUPS = [
  { seats: ['kudebi', 'soliko'], opts: { limit: 100 } },
  { seats: ['kudebi', 'soliko', 'sadzele'], opts: {} },
  { seats: ['kudebi', 'soliko', 'sadzele', 'pirveli'], opts: { yanivAt: 5, limit: 100 } },
  { seats: ['kudebi', 'soliko', 'sadzele', 'pirveli', 'shino', 'kudebi'], opts: { handSize: 7, limit: 100 } },
  { seats: ['shino', 'sadzele', 'kudebi'], opts: { jokerInSets: true, landings: 'fifties', limit: 100 } },
  { seats: ['kudebi', 'pirveli', 'kudebi'], opts: { lowestZero: false, penalty: 25, slapdown: false, landings: 'off', limit: 100, openCard: false } }
];
/* random games: invariants, and numbers for the design docs */
var T0 = Date.now(), N = 1200, tot = { rounds: 0, turns: 0, assaf: 0, calls: 0, games: 0 }, per = {}, cover = {};
for (var s = 1; s <= N; s++) {
  var su = SETUPS[s % SETUPS.length], r;
  try { r = playRecorded(s, su.seats, su.opts); } catch (x) { ok(false, x.message); continue; }
  tot.games++; tot.rounds += r.rec.rounds.length;
  r.rec.rounds.forEach(function (R) {
    tot.turns += R.moves.filter(function (m) { return m.charAt(1) === 'T'; }).length; tot.calls++;
    var who = su.seats[R.result.caller]; per[who] = per[who] || { calls: 0, caught: 0 }; per[who].calls++;
    if (R.result.assaf) { tot.assaf++; per[who].caught++; }
  });
  Object.keys(r.feat).forEach(function (k) { (cover[k] = cover[k] || []).push(s); });
}
ok(tot.games === N, 'all random games ended (' + tot.games + ' of ' + N + ')');

/* recorded games: pick, in a fixed way, a small set of seeds that together show every edge case */
var WANT = ['assaf', 'twoCatch', 'tie', 'landing', 'landingAfterAssaf', 'out', 'slap', 'reshuffle', 'jokerRun', 'jokerEnd', 'jokerTaken'];
var seeds = []; SETUPS.forEach(function (su, i) { for (var s2 = 1; s2 <= N; s2++) if (s2 % SETUPS.length === i) { seeds.push(s2); break; } });
WANT.forEach(function (k) {
  ok(cover[k] && cover[k].length > 0, 'no random game showed the case "' + k + '"');
  if (cover[k] && !cover[k].some(function (s3) { return seeds.indexOf(s3) >= 0; })) seeds.push(cover[k][0]);
});
var games = seeds.map(function (s4) { var su = SETUPS[s4 % SETUPS.length]; var r = playRecorded(s4, su.seats, su.opts); r.rec.shows = Object.keys(r.feat).sort(); return r.rec; });
games.forEach(replay);

/* ---- the fixtures files ---- */
var rules = { schema: 1, note: 'Yaniv with Assaf: rule cases written by hand (design/games-yaniv/engine/cases.js). Card codes: rank A 2-9 T J Q K + suit S H D C; jokers X1 X2. Every platform engine must give exactly these answers. See docs/handoff/2026-12-03-games-yaniv-design/FIXTURES.md.',
  defaults: Y.DEFAULTS, classify: C.classify.map(function (c) { return { cards: c[0], kind: c[1], order: c[2] || null, opts: c[3] || {}, why: c[4] || undefined }; }),
  takeable: C.takeable.map(function (c) { return { kind: c[0], cards: c[1], take: c[2] }; }),
  landing: C.landing.map(function (c) { return { total: c[0], gain: c[1], opts: c[2], to: c[3] }; }), score: C.score, script: C.script };
var recorded = { schema: 1, note: 'Whole games played by the reference bots and recorded: per round the deck (index 0 is the top), the starter, every move (seat digit + T:cards | D deck | P:card from the table | S slap | N no slap | Y call), the reshuffled decks in the order they were needed, and the result. Replay them with the rules engine alone; the bots are not part of the contract.',
  games: games };
function same(file, obj) { try { return eq(JSON.parse(fs.readFileSync(path.join(FIX, file), 'utf8')), JSON.parse(JSON.stringify(obj))); } catch (x) { return false; } }
if (WRITE) {
  fs.mkdirSync(FIX, { recursive: true });
  fs.writeFileSync(path.join(FIX, 'yaniv-rules.json'), JSON.stringify(rules, null, 1));
  fs.writeFileSync(path.join(FIX, 'yaniv-games.json'), JSON.stringify(recorded));
} else {
  ok(same('yaniv-rules.json', rules), 'fixtures/yaniv-rules.json is not what the cases give (run with --write)');
  ok(same('yaniv-games.json', recorded), 'fixtures/yaniv-games.json is not what the engine plays (run with --write)');
}

console.log(checks + ' checks, ' + fails + ' failed, ' + N + ' random games in ' + (Date.now() - T0) + ' ms');
console.log('per game: ' + (tot.rounds / tot.games).toFixed(1) + ' rounds; per round: ' + (tot.turns / tot.rounds).toFixed(1) + ' turns; Assaf in ' + (100 * tot.assaf / tot.calls).toFixed(0) + '% of calls');
Object.keys(per).forEach(function (k) { console.log('  ' + k + ': ' + per[k].calls + ' calls, caught ' + (100 * per[k].caught / per[k].calls).toFixed(0) + '%'); });
console.log('recorded games: seeds ' + seeds.join(', ') + '; cases seen in random games: ' + WANT.map(function (k) { return k + ' ' + (cover[k] ? cover[k].length : 0); }).join(', '));
process.exit(fails ? 1 : 0);
