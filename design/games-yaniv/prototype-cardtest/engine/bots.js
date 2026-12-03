/* The lift bots of Yaniv: five personalities over one small evaluator. Design reference, not the build.
   A bot sees only what a player at the table sees: its own hand, the open throws, how many cards each seat holds,
   and the cards it watched being taken from the table. It never reads another hand. */
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory(require('./yaniv.js'));
  else root.YanivBots = factory(root.Yaniv);
})(typeof self !== 'undefined' ? self : this, function (Y) {
  'use strict';
  /* keep: how much a pair or a row in the making is worth keeping (0 = sheds points now, 1+ = builds groups)
     rows: extra love for rows; low: extra pull to low cards on the table; call: when it calls;
     slap: how often it catches a slapdown; plain: how often it plays the plain move (highest card, deck);
     think: milliseconds before it moves (the screen uses it). */
  var PERSONAS = {
    kudebi:  { id: 'kudebi',  name: 'Kudebi',  keep: 0.35, rows: 0,   low: 0,   slap: 0.9,  plain: 0,    think: [380, 650],
      call: function (s, k) { return true; } },                                           // calls the moment it may, and gets caught
    soliko:  { id: 'soliko',  name: 'Soliko',  keep: 0.9,  rows: 0.2, low: 0.3, slap: 0.65, plain: 0,    think: [800, 1250],
      call: function (s, k) { return s <= 3 || (s <= 5 && k.minCards >= 3 && k.turns < 5 * k.n) || k.turns > 12 * k.n; } },
    sadzele: { id: 'sadzele', name: 'Sadzele', keep: 0.8,  rows: 0,   low: 1.0, slap: 0.75, plain: 0,    think: [900, 1500],
      call: function (s, k) { return s <= 2 || (s <= 4 && k.waited >= 3) || k.waited >= 6; } },   // waits for a very low hand
    pirveli: { id: 'pirveli', name: 'Pirveli', keep: 0.55, rows: 0,   low: 0,   slap: 0.4,  plain: 0.18, think: [600, 1000],
      call: function (s, k) { return s <= 5 || k.waited >= 2; } },
    shino:   { id: 'shino',   name: 'Shino',   keep: 0.85, rows: 0.9, low: 0,   slap: 0.5,  plain: 0,    think: [700, 1150],
      call: function (s, k) { return (k.minCards >= 3 ? s <= 6 : s <= 3) || k.waited >= 4; } }
  };
  var ORDER = ['kudebi', 'soliko', 'sadzele', 'pirveli', 'shino'];

  /* What a hand is worth to keep: its points, minus most of what its best group will shed next turn,
     minus a little for two cards of a row that wait for a third. Lower is better. */
  function worth(hand, P) {
    var s = Y.sum(hand), best = Y.bestThrow(hand, Y.DEFAULTS), near = 0, i, j;
    for (i = 0; i < hand.length; i++) {
      var a = hand[i];
      if (Y.isJoker(a)) { near += 2; continue; }
      for (j = i + 1; j < hand.length; j++) {
        var b = hand[j]; if (Y.isJoker(b)) continue;
        var d = Math.abs(Y.rank(a) - Y.rank(b));
        if (Y.suit(a) === Y.suit(b) && d >= 1 && d <= 2) near += (0.08 + 0.2 * P.rows) * (Y.value(a) + Y.value(b)) / d;
      }
    }
    return s - Math.min(0.9, P.keep) * (best ? Y.sum(best.cards) : 0) - near;
  }
  function without(hand, cards) { return hand.filter(function (c) { return cards.indexOf(c) < 0; }); }

  /* The plan for a turn: what to throw and what to take. */
  function plan(g, me, P, rnd) {
    var hand = g.players[me].hand, takes = Y.takeable(g.prev), best = null;
    var deckOpen = g.deck.length > 0 || g.buried.length > 0;
    var minCards = 99; Y.active(g).forEach(function (p) { if (p !== me) minCards = Math.min(minCards, g.players[p].hand.length); });
    var hurry = minCards <= 2 ? 0.5 : 1;                                   // someone is close: points now matter more
    var Q = { keep: P.keep * hurry, rows: P.rows }, late = deckOpen && g.turns > 14 * Y.active(g).length;
    if (P.plain && rnd() < P.plain) {                                       // the beginner's move
      var hi = hand.slice().sort(function (a, b) { return Y.value(b) - Y.value(a); })[0];
      return { cards: [hi], take: deckOpen ? 'deck' : takes[0] };
    }
    Y.legalThrows(hand, g.opts).forEach(function (t) {
      var rest = without(hand, t.cards), opt = [];
      if (deckOpen) opt.push({ from: 'deck', w: worth(rest, Q) + 5.2 });      // an unknown card: a little under the deck's mean, it may fit
      takes.forEach(function (c) {
        if (late) return;                                                 // a long round: stop trading cards over the table
        var w = worth(rest.concat([c]), Q);
        if (P.low && Y.value(c) <= 3) w -= P.low * (4 - Y.value(c));
        if (Y.isJoker(c)) w -= 2;
        opt.push({ from: c, w: w });
      });
      opt.forEach(function (o) {
        var w = o.w + rnd() * 0.01;
        if (!best || w < best.w) best = { w: w, cards: t.cards, take: o.from };
      });
    });
    return best;
  }

  /* One decision. mem is the bot's own small memory between its turns ({waited, plan}). Returns an action. */
  function move(g, me, P, rnd, mem) {
    var pl = g.players[me];
    if (g.phase === 'throw') {
      var s = Y.sum(pl.hand);
      if (s <= g.opts.yanivAt) {
        var minCards = 99; Y.active(g).forEach(function (p) { if (p !== me) minCards = Math.min(minCards, g.players[p].hand.length); });
        var k = { minCards: minCards, turns: g.turns, n: Y.active(g).length, waited: mem.waited || 0 };
        if (P.call(s, k) || g.turns > 14 * k.n) { mem.waited = 0; return { t: 'yaniv' }; }
        mem.waited = (mem.waited || 0) + 1;
      } else mem.waited = 0;
      mem.plan = plan(g, me, P, rnd);
      return { t: 'throw', cards: mem.plan.cards };
    }
    if (g.phase === 'take') {
      var from = mem.plan ? mem.plan.take : 'deck';
      if (from !== 'deck' && Y.takeable(g.prev).indexOf(from) < 0) from = 'deck';
      if (from === 'deck' && !g.deck.length && !g.buried.length) from = Y.takeable(g.prev)[0];
      return { t: 'take', from: from };
    }
    if (g.phase === 'slap') return { t: rnd() < P.slap ? 'slap' : 'noslap' };
    throw new Error('bot: nothing to do');
  }

  return { PERSONAS: PERSONAS, ORDER: ORDER, worth: worth, plan: plan, move: move };
});
