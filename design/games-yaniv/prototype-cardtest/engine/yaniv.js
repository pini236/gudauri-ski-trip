/* Yaniv with Assaf: the reference rules engine of the design prototype (3.12.2026).
   Pure and deterministic: no randomness inside (the deck order and the reshuffle are given from outside),
   no time, no DOM. It is the reference for the three builders; it is NOT the build.
   Its tests (engine/test.js) write and check the shared fixtures (fixtures/*.json).

   Cards are two-character codes: rank A 2 3 4 5 6 7 8 9 T J Q K + suit S H D C; the jokers are X1 and X2.
   Works in Node (module.exports) and in a browser (window.Yaniv). */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.Yaniv = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  'use strict';
  var RANKS = 'A23456789TJQK', SUITS = 'SHDC';

  var DEFAULTS = {
    handSize: 5,            // 5 or 7 (the test copy also 9 and 10)
    yanivAt: 7,             // 7 or 5: you may call when your hand is this or less
    penalty: 30,            // what an Assaf costs the caller, on top of the hand
    lowestZero: true,       // after an Assaf the lowest hand scores 0 (false: it scores its hand)
    limit: 200,             // 200 or 100: above it you are out
    landings: 'exact',      // 'exact' (limit -> limit/2, and 100 -> 50 in a game to 200), 'fifties' (every multiple of 50 loses 50), 'off'
    slapdown: true,         // a card drawn from the deck that matches the rank just thrown may be thrown at once
    jokerInSets: false,     // a joker may also stand in a same-rank group
    openCard: true          // one card is turned face up at the deal, and the first player may take it
  };

  function isJoker(c) { return c.charAt(0) === 'X'; }
  function rank(c) { return isJoker(c) ? 0 : RANKS.indexOf(c.charAt(0)) + 1; }      // 1..13, joker 0
  function suit(c) { return isJoker(c) ? null : c.charAt(1); }
  function value(c) { var r = rank(c); return r > 10 ? 10 : r; }                     // A 1, 2..10, J Q K 10, joker 0
  function sum(hand) { var s = 0; for (var i = 0; i < hand.length; i++) s += value(hand[i]); return s; }
  function fullDeck() {
    var d = [], s, r;
    for (s = 0; s < 4; s++) for (r = 0; r < 13; r++) d.push(RANKS.charAt(r) + SUITS.charAt(s));
    d.push('X1'); d.push('X2'); return d;
  }
  function options(o) { var r = {}, k; for (k in DEFAULTS) r[k] = (o && o[k] !== undefined) ? o[k] : DEFAULTS[k]; return r; }
  function bySuitThenCode(a, b) { return (SUITS.indexOf(suit(a)) - SUITS.indexOf(suit(b))); }

  /* What a group of cards is. Returns null (not a legal throw) or {kind, cards}: cards in table order.
     single: one card. set: two or more of one rank. run: three or more in a row in one suit; a joker fills a gap
     or stands at an end. The ace is low only (A 2 3; never Q K A). */
  function classify(cards, opts) {
    opts = opts || DEFAULTS;
    var n = cards.length, i;
    if (n === 0) return null;
    for (i = 0; i < n; i++) if (cards.indexOf(cards[i]) !== i) return null;        // the same card twice
    if (n === 1) return { kind: 'single', cards: cards.slice() };
    var jok = cards.filter(isJoker).sort(), nat = cards.filter(function (c) { return !isJoker(c); });
    // a same-rank group
    var sameRank = nat.length > 0 && nat.every(function (c) { return rank(c) === rank(nat[0]); });
    if (sameRank && nat.length >= 2 && jok.length === 0) return { kind: 'set', cards: nat.slice().sort(bySuitThenCode) };
    if (opts.jokerInSets && (sameRank || nat.length === 0)) return { kind: 'set', cards: nat.slice().sort(bySuitThenCode).concat(jok) };
    // a row
    if (n < 3 || nat.length === 0) return null;
    if (!nat.every(function (c) { return suit(c) === suit(nat[0]); })) return null;
    nat = nat.slice().sort(function (a, b) { return rank(a) - rank(b); });
    var gaps = 0;
    for (i = 1; i < nat.length; i++) { var d = rank(nat[i]) - rank(nat[i - 1]); if (d < 1) return null; gaps += d - 1; }
    if (gaps > jok.length) return null;
    var extra = jok.length - gaps, lowRoom = rank(nat[0]) - 1, highRoom = 13 - rank(nat[nat.length - 1]);
    if (extra > lowRoom + highRoom) return null;
    var hi = Math.min(extra, highRoom), lo = extra - hi, out = [], j = 0;       // spare jokers go to the high end first
    for (i = 0; i < lo; i++) out.push(jok[j++]);
    for (i = 0; i < nat.length; i++) {
      if (i > 0) for (var g = rank(nat[i]) - rank(nat[i - 1]) - 1; g > 0; g--) out.push(jok[j++]);
      out.push(nat[i]);
    }
    for (i = 0; i < hi; i++) out.push(jok[j++]);
    return { kind: 'run', cards: out };
  }

  /* Which cards of the previous player's throw may be taken: from a row only its two ends; otherwise any card. */
  function takeable(thr) {
    if (!thr || !thr.cards.length) return [];
    if (thr.kind === 'run' && thr.cards.length > 1) return [thr.cards[0], thr.cards[thr.cards.length - 1]];
    return thr.cards.slice();
  }

  /* Every legal throw in a hand. TEST COPY: generalised past seven cards. Subsets are 2^n - 1 (127 at 7, 1,023 at 10,
     32,767 at 15); the loop uses a plain count and not a 32-bit shift, and it throws above 20 cards; it is fast
     enough for 10 (about 1,000 classify calls). Past about 15 cards a smarter enumeration (sets by rank, rows by suit) is needed. */
  function legalThrows(hand, opts) {
    var res = [], n = hand.length, m, i, top = Math.pow(2, n);
    if (n > 20) throw new Error('legalThrows: hand too large for the brute-force enumeration');
    for (m = 1; m < top; m++) {
      var cs = []; for (i = 0; i < n; i++) if (m & (1 << i)) cs.push(hand[i]);
      var c = classify(cs, opts); if (c) res.push(c);
    }
    return res;
  }
  function contains(big, small) { return small.every(function (c) { return big.indexOf(c) >= 0; }); }
  /* The legal throws that contain every card of sel (sel may itself not be a throw yet: two cards of a row). */
  function throwsWith(hand, sel, opts) { return legalThrows(hand, opts).filter(function (t) { return contains(t.cards, sel); }); }
  /* The cards that could join the current choice: members of some legal throw that contains all of sel. */
  function joinable(hand, sel, opts) {
    var out = [];
    throwsWith(hand, sel, opts).forEach(function (t) { t.cards.forEach(function (c) { if (sel.indexOf(c) < 0 && out.indexOf(c) < 0) out.push(c); }); });
    return out;
  }
  /* The best group that contains a card: the one that sheds the most points; a tie goes to more cards. */
  function bestThrowWith(hand, card, opts) {
    var best = null;
    throwsWith(hand, [card], opts).forEach(function (t) {
      var s = sum(t.cards);
      if (!best || s > best.s || (s === best.s && t.cards.length > best.t.cards.length)) best = { s: s, t: t };
    });
    return best ? best.t : null;
  }
  function bestThrow(hand, opts) {
    var best = null;
    legalThrows(hand, opts).forEach(function (t) {
      var s = sum(t.cards);
      if (!best || s > best.s || (s === best.s && t.cards.length > best.t.cards.length)) best = { s: s, t: t };
    });
    return best ? best.t : null;
  }

  /* ---------- the game ---------- */
  function createGame(nPlayers, o) {
    var g = { opts: options(o), n: nPlayers, players: [], round: 0, starter: 0, phase: 'idle', turn: 0, turns: 0,
      deck: [], prev: null, cur: null, buried: [], slapCard: null, winner: null, last: null };
    for (var i = 0; i < nPlayers; i++) g.players.push({ hand: [], total: 0, out: false,
      stats: { roundsWon: 0, yanivs: 0, assafsCaught: 0, assafsSuffered: 0, landings: 0, slapdowns: 0 } });
    return g;
  }
  function active(g) { var a = []; for (var i = 0; i < g.n; i++) if (!g.players[i].out) a.push(i); return a; }
  function nextActive(g, i) { for (var k = 1; k <= g.n; k++) { var j = (i + k) % g.n; if (!g.players[j].out) return j; } return i; }

  /* Deal a round. deckOrder: all 54 codes, index 0 is the top. One card at a time, starting with the starter,
     in seat order, skipping players who are out; then one open card (if the option is on). */
  function deal(g, deckOrder) {
    if (g.phase !== 'idle' && g.phase !== 'reveal') throw new Error('deal: a round is in play');
    if (g.winner !== null) throw new Error('deal: the game is over');
    var d = deckOrder.slice(), a = active(g), i, k;
    if (g.n * g.opts.handSize + 1 > d.length) throw new Error('deal: not enough cards for ' + g.n + ' x ' + g.opts.handSize);
    if (d.length !== 54 || fullDeck().some(function (c) { return d.indexOf(c) < 0; })) throw new Error('deal: not a full deck');
    if (g.players[g.starter].out) g.starter = nextActive(g, g.starter);
    a.forEach(function (p) { g.players[p].hand = []; });
    var order = []; i = g.starter; do { order.push(i); i = nextActive(g, i); } while (i !== g.starter);
    for (k = 0; k < g.opts.handSize; k++) order.forEach(function (p) { g.players[p].hand.push(d.shift()); });
    g.prev = g.opts.openCard ? { kind: 'single', cards: [d.shift()], by: -1 } : null;
    g.cur = null; g.buried = []; g.deck = d; g.slapCard = null; g.turn = g.starter; g.turns = 0;
    g.phase = 'throw'; g.round++; g.last = null;
    return g;
  }

  function canCall(g, p) { return g.phase === 'throw' && g.turn === p && sum(g.players[p].hand) <= g.opts.yanivAt; }
  function canSlap(g, card) {
    if (!g.opts.slapdown || !g.cur || g.cur.kind === 'run' || isJoker(card)) return false;
    var nat = g.cur.cards.filter(function (c) { return !isJoker(c); });
    return nat.length > 0 && rank(nat[0]) === rank(card);
  }
  function endTurn(g) {
    if (g.prev) g.buried = g.buried.concat(g.prev.cards);
    g.prev = g.cur; g.cur = null; g.slapCard = null;
    g.turn = nextActive(g, g.turn); g.turns++; g.phase = 'throw';
  }

  /* One action of the player whose turn it is. Returns the list of things that happened (for the screen).
     reshuffle(cards) -> cards: called only when the deck is empty; the buried throws become the new deck.
     Illegal actions throw an Error and change nothing. */
  function apply(g, a, reshuffle) {
    var p = g.turn, pl = g.players[p], ev = [];
    if (a.t === 'yaniv') {
      if (!canCall(g, p)) throw new Error('yaniv: not allowed');
      var r = scoreRound(g, p); ev.push(r); return ev;
    }
    if (a.t === 'throw') {
      if (g.phase !== 'throw') throw new Error('throw: wrong phase');
      if (!contains(pl.hand, a.cards)) throw new Error('throw: not in hand');
      var c = classify(a.cards, g.opts); if (!c) throw new Error('throw: not a legal group');
      if (c.cards.length === pl.hand.length && !g.prev && !g.deck.length && !g.buried.length) throw new Error('throw: nothing to take');
      pl.hand = pl.hand.filter(function (x) { return c.cards.indexOf(x) < 0; });
      g.cur = { kind: c.kind, cards: c.cards, by: p }; g.phase = 'take';
      ev.push({ e: 'throw', p: p, kind: c.kind, cards: c.cards.slice() }); return ev;
    }
    if (a.t === 'take') {
      if (g.phase !== 'take') throw new Error('take: wrong phase');
      if (a.from === 'deck') {
        if (!g.deck.length) {
          if (!g.buried.length) throw new Error('take: the deck is empty, take from the table');
          g.deck = (reshuffle || function (x) { return x.slice().reverse(); })(g.buried.slice()); g.buried = [];
          ev.push({ e: 'reshuffle', n: g.deck.length });
        }
        var card = g.deck.shift(); pl.hand.push(card);
        ev.push({ e: 'draw', p: p, card: card });
        if (canSlap(g, card)) { g.phase = 'slap'; g.slapCard = card; ev.push({ e: 'slapWindow', p: p, card: card }); return ev; }
      } else {
        if (takeable(g.prev).indexOf(a.from) < 0) throw new Error('take: that card may not be taken');
        g.prev.cards = g.prev.cards.filter(function (x) { return x !== a.from; });
        pl.hand.push(a.from); ev.push({ e: 'pick', p: p, card: a.from });
      }
      endTurn(g); ev.push({ e: 'turn', p: g.turn }); return ev;
    }
    if (a.t === 'slap' || a.t === 'noslap') {
      if (g.phase !== 'slap') throw new Error('slap: no window');
      if (a.t === 'slap') {
        pl.hand = pl.hand.filter(function (x) { return x !== g.slapCard; });
        g.cur.cards.push(g.slapCard); g.cur.kind = 'set'; pl.stats.slapdowns++;
        ev.push({ e: 'slap', p: p, card: g.slapCard });
      }
      endTurn(g); ev.push({ e: 'turn', p: g.turn }); return ev;
    }
    throw new Error('unknown action');
  }

  /* Where a total lands. Only a total that changed this round can land. */
  function landing(total, gain, opts) {
    if (gain <= 0 || opts.landings === 'off') return total;
    if (opts.landings === 'fifties') return (total > 0 && total % 50 === 0) ? total - 50 : total;
    if (total === opts.limit) return opts.limit / 2;
    if (opts.limit === 200 && total === 100) return 50;
    return total;
  }

  /* The call. Scores the round, applies the landings, takes out whoever passed the limit, names the next starter
     and, when one player is left, the winner. */
  function scoreRound(g, caller) {
    var sums = {}, hands = {};
    active(g).forEach(function (p) { sums[p] = sum(g.players[p].hand); hands[p] = g.players[p].hand.slice(); });
    var r = scoreFromSums(g, caller, sums); r.hands = hands; return r;
  }
  /* The same, from the hand totals alone: this is all the real-cards scoreboard knows (sums: seat -> total of the hand). */
  function scoreFromSums(g, caller, sums) {
    var a = active(g), gains = {}, before = {}, after = {}, landings = [], out = [], o = g.opts;
    a.forEach(function (p) { before[p] = g.players[p].total; });
    var S = sums[caller], others = [], i = nextActive(g, caller);
    while (i !== caller) { others.push(i); i = nextActive(g, i); }                 // in turn order after the caller
    var catchers = others.filter(function (p) { return sums[p] <= S; }), assaf = catchers.length > 0, roundWinner, lowest = [];
    if (!assaf) {
      gains[caller] = 0; others.forEach(function (p) { gains[p] = sums[p]; }); roundWinner = caller;
      g.players[caller].stats.yanivs++;
    } else {
      var low = Math.min.apply(null, others.map(function (p) { return sums[p]; }));
      lowest = others.filter(function (p) { return sums[p] === low; });
      gains[caller] = S + o.penalty;
      others.forEach(function (p) { gains[p] = (o.lowestZero && sums[p] === low) ? 0 : sums[p]; });
      roundWinner = lowest[0];
      g.players[caller].stats.assafsSuffered++;
      catchers.forEach(function (p) { g.players[p].stats.assafsCaught++; });
    }
    g.players[roundWinner].stats.roundsWon++;
    a.forEach(function (p) {
      var t = before[p] + gains[p], l = landing(t, gains[p], o);
      if (l !== t) { landings.push({ p: p, from: t, to: l }); g.players[p].stats.landings++; }
      after[p] = l; g.players[p].total = l;
    });
    a.forEach(function (p) { if (after[p] > o.limit) { g.players[p].out = true; out.push(p); } });
    var left = active(g);
    if (left.length <= 1) {
      if (left.length === 1) g.winner = left[0];
      else {                                                                     // everyone passed the limit at once: the lowest total wins
        var best = Math.min.apply(null, a.map(function (p) { return after[p]; }));
        g.winner = a.indexOf(roundWinner) >= 0 && after[roundWinner] === best ? roundWinner : a.filter(function (p) { return after[p] === best; })[0];
      }
      g.phase = 'gameover';
    } else {
      g.phase = 'reveal';
      g.starter = g.players[roundWinner].out ? nextActive(g, roundWinner) : roundWinner;
    }
    g.last = { e: 'reveal', caller: caller, order: [caller].concat(others), hands: null, sums: sums, assaf: assaf,
      catchers: catchers, lowest: lowest, roundWinner: roundWinner, gains: gains, before: before, after: after,
      landings: landings, out: out, winner: g.winner, nextStarter: g.phase === 'gameover' ? null : g.starter };
    return g.last;
  }

  /* A small seeded generator, for tests and for a shuffle that can be repeated. Platforms use their own. */
  function rng(seed) { var s = seed >>> 0; return function () { s = (s + 0x6D2B79F5) >>> 0; var t = s; t = Math.imul(t ^ (t >>> 15), t | 1); t ^= t + Math.imul(t ^ (t >>> 7), t | 61); return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
  function shuffle(cards, rnd) { var d = cards.slice(); for (var i = d.length - 1; i > 0; i--) { var j = Math.floor(rnd() * (i + 1)), t = d[i]; d[i] = d[j]; d[j] = t; } return d; }

  return { DEFAULTS: DEFAULTS, RANKS: RANKS, SUITS: SUITS, isJoker: isJoker, rank: rank, suit: suit, value: value, sum: sum,
    fullDeck: fullDeck, options: options, classify: classify, takeable: takeable, legalThrows: legalThrows, throwsWith: throwsWith,
    joinable: joinable, bestThrowWith: bestThrowWith, bestThrow: bestThrow, createGame: createGame, active: active,
    nextActive: nextActive, deal: deal, canCall: canCall, canSlap: canSlap, apply: apply, landing: landing,
    scoreRound: scoreRound, scoreFromSums: scoreFromSums, rng: rng, shuffle: shuffle };
});
