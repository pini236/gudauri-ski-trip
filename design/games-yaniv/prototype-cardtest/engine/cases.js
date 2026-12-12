/* Hand-written rule cases for Yaniv. engine/test.js checks the reference engine against them and writes them,
   with the recorded games, into fixtures/yaniv-rules.json: the file the three platforms are checked against.
   Every case was written by hand from the rules table (docs/handoff/2026-12-03-games-yaniv-design/RULES.md),
   not produced by the engine. */
var J = { jokerInSets: true };
module.exports = {
  /* [cards, expected kind or null, expected table order, options] */
  classify: [
    [['7S'], 'single', ['7S']],
    [['X1'], 'single', ['X1']],
    [['7S', '7H'], 'set', ['7S', '7H']],
    [['7C', '7S', '7D', '7H'], 'set', ['7S', '7H', '7D', '7C'], null, 'a same-rank group lies in the order spades, hearts, diamonds, clubs'],
    [['7S', '7S'], null, null, null, 'the same card twice'],
    [['7S', '8S'], null, null, null, 'two cards are not a row'],
    [['7S', '8H'], null],
    [['7S', '8S', '9S'], 'run', ['7S', '8S', '9S']],
    [['9S', '7S', '8S'], 'run', ['7S', '8S', '9S'], null, 'the order of picking does not matter'],
    [['7S', '8H', '9S'], null, null, null, 'a row is one suit'],
    [['7S', '8S', '9S', '9H'], null],
    [['TS', 'JS', 'QS', 'KS'], 'run', ['TS', 'JS', 'QS', 'KS']],
    [['AS', '2S', '3S', '4S', '5S'], 'run', ['AS', '2S', '3S', '4S', '5S']],
    [['QS', 'KS', 'AS'], null, null, null, 'the ace is low only'],
    [['7S', '9S', 'X1'], 'run', ['7S', 'X1', '9S'], null, 'a joker fills a gap'],
    [['7S', '8S', 'X1'], 'run', ['7S', '8S', 'X1'], null, 'a spare joker stands at the high end'],
    [['QS', 'KS', 'X1'], 'run', ['X1', 'QS', 'KS'], null, 'no room above the king: the joker stands at the low end'],
    [['AS', '2S', 'X2'], 'run', ['AS', '2S', 'X2']],
    [['KS', 'X1', 'X2'], 'run', ['X1', 'X2', 'KS']],
    [['AS', 'X2', 'X1'], 'run', ['AS', 'X1', 'X2']],
    [['QS', 'X1', 'X2'], 'run', ['X1', 'QS', 'X2'], null, 'one joker fits above the queen, the other goes below'],
    [['5S', '8S', 'X1', 'X2'], 'run', ['5S', 'X1', 'X2', '8S']],
    [['5S', '9S', 'X1', 'X2'], null, null, null, 'three missing cards, two jokers'],
    [['2S', '4S', '6S', 'X1', 'X2'], 'run', ['2S', 'X1', '4S', 'X2', '6S']],
    [['7S', 'X1'], null, null, null, 'default: a joker does not make a pair'],
    [['7S', '7H', 'X1'], null, null, null, 'default: no joker in a same-rank group'],
    [['X1', 'X2'], null, null, null, 'default: two jokers are not a group'],
    [['7S', 'X1', 'X2'], 'run', ['7S', 'X1', 'X2'], null, 'default: one card and two jokers are a row'],
    [['7S', 'X1'], 'set', ['7S', 'X1'], J],
    [['7H', '7S', 'X1'], 'set', ['7S', '7H', 'X1'], J],
    [['X2', 'X1'], 'set', ['X1', 'X2'], J],
    [['7S', 'X1', 'X2'], 'set', ['7S', 'X1', 'X2'], J, 'with jokers in groups on, one rank and jokers is a group, not a row'],
    [['7S', '9S', 'X1'], 'run', ['7S', 'X1', '9S'], J]
  ],
  /* [kind, cards in table order, which may be taken] */
  takeable: [
    ['single', ['KH'], ['KH']],
    ['set', ['7S', '7H', '7D'], ['7S', '7H', '7D']],
    ['run', ['7S', '8S', '9S'], ['7S', '9S']],
    ['run', ['7S', '8S', 'X1'], ['7S', 'X1']],
    ['run', ['X1', 'QS', 'KS'], ['X1', 'KS']],
    ['run', ['7S', 'X1', '9S'], ['7S', '9S']],
    ['run', ['2S', 'X1', '4S', 'X2', '6S'], ['2S', '6S']]
  ],
  /* [total after adding, gain this round, options, where it lands] */
  landing: [
    [100, 12, {}, 50], [200, 35, {}, 100], [150, 9, {}, 150], [50, 5, {}, 50], [100, 0, {}, 100],
    [100, 20, { limit: 100 }, 50], [50, 20, { limit: 100 }, 50],
    [200, 35, { landings: 'off' }, 200], [100, 3, { landings: 'off' }, 100],
    [150, 9, { landings: 'fifties' }, 100], [50, 6, { landings: 'fifties' }, 0], [50, 0, { landings: 'fifties' }, 50],
    [200, 4, { landings: 'fifties' }, 150], [100, 4, { landings: 'fifties', limit: 100 }, 50]
  ],
  /* The call. totals before, hands, who called -> what the engine must report. Players sit in seat order 0, 1, 2 ... */
  score: [
    { name: 'a clean Yaniv', opts: {}, totals: [10, 20, 30], hands: [['2S', '3H'], ['KS', '4D'], ['9C', '9D', 'AS']], caller: 0,
      expect: { assaf: false, catchers: [], gains: [0, 14, 19], after: [10, 34, 49], landings: [], out: [], roundWinner: 0, nextStarter: 0, winner: null } },
    { name: 'Assaf on an equal hand', opts: {}, totals: [0, 0], hands: [['3S', '4H'], ['7D']], caller: 0,
      expect: { assaf: true, catchers: [1], gains: [37, 0], after: [37, 0], landings: [], out: [], roundWinner: 1, nextStarter: 1, winner: null } },
    { name: 'two catch, only the lowest scores zero', opts: {}, totals: [0, 0, 0], hands: [['5S'], ['2H', '3D'], ['3C']], caller: 0,
      expect: { assaf: true, catchers: [1, 2], lowest: [2], gains: [35, 5, 0], after: [35, 5, 0], landings: [], out: [], roundWinner: 2, nextStarter: 2, winner: null } },
    { name: 'a three-way tie: both catchers score zero, the first after the caller starts', opts: {}, totals: [10, 10, 10], hands: [['4S'], ['4H'], ['4D']], caller: 1,
      expect: { assaf: true, catchers: [2, 0], lowest: [2, 0], gains: [0, 34, 0], after: [10, 44, 10], landings: [], out: [], roundWinner: 2, nextStarter: 2, winner: null } },
    { name: 'one player catches; the third still pays its hand', opts: {}, totals: [0, 0, 0], hands: [['6S'], ['KH', '9D'], ['AS', '2D']], caller: 0,
      expect: { assaf: true, catchers: [2], gains: [36, 19, 0], after: [36, 19, 0], landings: [], out: [], roundWinner: 2, nextStarter: 2, winner: null } },
    { name: 'the lowest hand scores its hand when the option is off', opts: { lowestZero: false }, totals: [0, 0], hands: [['6S'], ['2H']], caller: 0,
      expect: { assaf: true, catchers: [1], gains: [36, 2], after: [36, 2], landings: [], out: [], roundWinner: 1, nextStarter: 1, winner: null } },
    { name: 'a penalty of 25', opts: { penalty: 25 }, totals: [0, 0], hands: [['6S'], ['2H']], caller: 0,
      expect: { assaf: true, catchers: [1], gains: [31, 0], after: [31, 0], landings: [], out: [], roundWinner: 1, nextStarter: 1, winner: null } },
    { name: 'two jokers against a joker: zero is caught by zero', opts: {}, totals: [0, 0], hands: [['X1'], ['X2']], caller: 0,
      expect: { assaf: true, catchers: [1], gains: [30, 0], after: [30, 0], landings: [], out: [], roundWinner: 1, nextStarter: 1, winner: null } },
    { name: 'an exact landing after an Assaf: 165 + 5 + 30 = 200 goes to 100', opts: {}, totals: [165, 40], hands: [['5S'], ['AH', '2D']], caller: 0,
      expect: { assaf: true, catchers: [1], gains: [35, 0], after: [100, 40], landings: [{ p: 0, from: 200, to: 100 }], out: [], roundWinner: 1, nextStarter: 1, winner: null } },
    { name: 'exactly 100 in a game to 200 goes to 50', opts: {}, totals: [12, 81, 60], hands: [['AS'], ['KH', '9D'], ['JC', 'QC', 'KC']], caller: 0,
      expect: { assaf: false, catchers: [], gains: [0, 19, 30], after: [12, 50, 90], landings: [{ p: 1, from: 100, to: 50 }], out: [], roundWinner: 0, nextStarter: 0, winner: null } },
    { name: 'a game to 100: exactly 100 goes to 50, 104 is out, the game goes on with two', opts: { limit: 100 }, totals: [5, 88, 90], hands: [['2S'], ['QH', '2D'], ['KC', '4C']], caller: 0,
      expect: { assaf: false, catchers: [], gains: [0, 12, 14], after: [5, 50, 104], landings: [{ p: 1, from: 100, to: 50 }], out: [2], roundWinner: 0, nextStarter: 0, winner: null } },
    { name: 'the last opponent passes the limit: the game is over', opts: {}, totals: [150, 190], hands: [['3S'], ['KH', 'AD']], caller: 0,
      expect: { assaf: false, catchers: [], gains: [0, 11], after: [150, 201], landings: [], out: [1], roundWinner: 0, nextStarter: null, winner: 0 } },
    { name: 'the caller is caught and passes the limit: the catcher wins the game', opts: {}, totals: [171, 60], hands: [['7S'], ['7H']], caller: 0,
      expect: { assaf: true, catchers: [1], gains: [37, 0], after: [208, 60], landings: [], out: [0], roundWinner: 1, nextStarter: null, winner: 1 } },
    { name: 'landings off: exactly 200 stays 200 and is still in', opts: { landings: 'off' }, totals: [10, 190], hands: [['AS'], ['KH']], caller: 0,
      expect: { assaf: false, catchers: [], gains: [0, 10], after: [10, 200], landings: [], out: [], roundWinner: 0, nextStarter: 0, winner: null } },
    { name: 'every multiple of 50 loses 50', opts: { landings: 'fifties' }, totals: [0, 141, 44], hands: [['AS'], ['9H'], ['6C']], caller: 0,
      expect: { assaf: false, catchers: [], gains: [0, 9, 6], after: [0, 100, 0], landings: [{ p: 1, from: 150, to: 100 }, { p: 2, from: 50, to: 0 }], out: [], roundWinner: 0, nextStarter: 0, winner: null } },
    { name: 'a player who is out is skipped in the order and in the scores', opts: {}, totals: [20, 230, 40, 60], out: [1], hands: [['2S'], [], ['KH'], ['3D', '3C']], caller: 3,
      expect: { assaf: true, catchers: [0], gains: [0, null, 10, 36], after: [20, null, 50, 96], landings: [], out: [], roundWinner: 0, nextStarter: 0, winner: null } },
    { name: 'everyone passes the limit at once (lowest does not score zero): the lowest total wins', opts: { limit: 100, landings: 'off', lowestZero: false }, totals: [99, 99], hands: [['3S'], ['2H']], caller: 0,
      expect: { assaf: true, catchers: [1], gains: [33, 2], after: [132, 101], landings: [], out: [0, 1], roundWinner: 1, nextStarter: null, winner: 1 } }
  ],
  /* A short game written by hand, move by move. Two players, the default options.
     The deal alternates from the starter: seat 0 gets cards 1, 3, 5, 7, 9 of the deck, seat 1 gets 2, 4, 6, 8, 10; the 11th is open. */
  script: {
    name: 'a group, a slapdown, the end of a row, a refused take from the middle of a row, two refused calls, and a clean Yaniv',
    players: 2, opts: {}, starter: 0,
    deckTop: ['7S', '9C', '7H', 'TC', 'KD', 'JC', '2C', '3H', '4S', 'AD', 'KH', '7D', 'QC', '5H', '2S', 'X1'],
    steps: [
      { p: 0, a: 'T:7S,7H' }, { p: 0, a: 'D', expect: { phase: 'slap', slapCard: '7D' } }, { p: 0, a: 'S', expect: { prev: ['7S', '7H', '7D'], hand0: ['KD', '2C', '4S'] } },
      { p: 1, a: 'T:JC,9C,TC' }, { p: 1, a: 'P:7H', expect: { prev: ['9C', 'TC', 'JC'], hand1: ['3H', 'AD', '7H'], buried: ['KH', '7S', '7D'] } },
      { p: 0, a: 'T:KD' }, { p: 0, a: 'P:TC', error: true, why: 'the middle of a row may not be taken' }, { p: 0, a: 'P:9C', expect: { hand0: ['2C', '4S', '9C'] } },
      { p: 1, a: 'T:7H' }, { p: 1, a: 'D', expect: { phase: 'throw', hand1: ['3H', 'AD', 'QC'] } },
      { p: 0, a: 'T:9C' }, { p: 0, a: 'D', expect: { hand0: ['2C', '4S', '5H'] } },
      { p: 1, a: 'T:QC' }, { p: 1, a: 'D', expect: { hand1: ['3H', 'AD', '2S'] } },
      { p: 0, a: 'Y', error: true, why: '11 is more than 7' }, { p: 0, a: 'T:5H' }, { p: 0, a: 'D', expect: { hand0: ['2C', '4S', 'X1'] } },
      { p: 1, a: 'T:3H', error: false }, { p: 1, a: 'Y', error: true, why: 'a call comes instead of a throw, not after it' }, { p: 1, a: 'P:5H', expect: { hand1: ['AD', '2S', '5H'] } },
      { p: 0, a: 'T:4S' }, { p: 0, a: 'D' },
      { p: 1, a: 'T:5H' }, { p: 1, a: 'P:4S', expect: { hand1: ['AD', '2S', '4S'] } },
      { p: 0, a: 'Y', expect: { reveal: { assaf: false, gains: [0, 7], after: [0, 7], roundWinner: 0 } } }
    ]
  }
};
