# Yaniv with Assaf: the rules as designed (3.12.2026)

The reference is the engine `design/games-yaniv/engine/yaniv.js` and its fixtures (`FIXTURES.md`). Basis for each rule: `research/games-israeli.md`, section 3 (search summaries and memory; **the rules check with people who play is a gate that is still open**).
Every default below is the research's working default; Pini has not confirmed them. All are settings, shown before the first deal and remembered.

## The game

| Rule | Default | Setting | In the engine |
|---|---|---|---|
| Deck | 54 cards, two jokers | fixed | `fullDeck()` |
| Deal | five cards each, one at a time from the round's starter, then one open card | `handSize` 5 or 7; `openCard` on | `deal()` |
| Card values | ace 1, 2 to 10 as printed, J Q K 10, joker 0 | fixed | `value()` |
| A turn | call, **or** throw and then take one card | fixed | `apply()` phases `throw`, `take`, `slap` |
| A legal throw | one card; two or more of one rank; three or more in a row in one suit | | `classify()` |
| The ace in a row | low only: A 2 3, never Q K A | fixed | |
| A joker in a row | fills a gap, or stands at an end; spare jokers go to the high end, and to the low end only when there is no room above | fixed | |
| A joker in a same-rank group | no | `jokerInSets` | |
| What may be taken | the deck's top card, or a card of the previous player's throw: from a row only its two ends (a joker at an end may be taken), otherwise any card | fixed | `takeable()` |
| The rest of the previous throw | is buried when the turn ends | | `endTurn()` |
| Slapdown | on: a card **drawn from the deck** whose rank equals the rank just thrown (a single or a same-rank group, never a row, never a joker) may be thrown at once and joins the group | `slapdown` | `canSlap()`, actions `slap` / `noslap` |
| Calling | at the start of your turn, instead of playing, with 7 or less in hand; allowed from the first turn | `yanivAt` 7 or 5 | `canCall()` |
| Assaf | any other player holding the same or less: the caller scores the hand plus 30 | `penalty` 30 or 25 | `scoreFromSums()` |
| After an Assaf | the lowest hand among the others scores 0 (all of them, if tied); everyone else scores their hand, including a catcher who is not the lowest | `lowestZero` | |
| A clean call | the caller scores 0, the others their hands | fixed | |
| Who starts the next round | the round's winner: the caller, or after an Assaf the lowest hand (a tie: the first of them after the caller in turn order) | fixed | `nextStarter` |
| The limit | 200; above it you are out. Exactly the limit is not out. | `limit` 200 or 100 | |
| Exact landing | exactly the limit goes to half of it (200 to 100, or 100 to 50 in a short game); in a game to 200, exactly 100 goes to 50. Only a total that changed this round can land. | `landings`: `exact`, `fifties` (every multiple of 50 loses 50), `off` | `landing()` |
| The end | one player left. Against bots the game also ends, for the player, the moment the player is out; the lowest total is then named the winner. | | `winner` |
| The deck runs out | the buried throws are shuffled into a new deck; the two live throws stay on the table. If there is nothing to shuffle, the player must take from the table. | | `apply()` with `reshuffle` |

## Edge cases found while building the engine (all are fixtures)

1. **A joker at the end of a row is an end card**: the next player may take it. `5♠ 6♠ joker` exposes the joker; `5♠ joker 7♠` hides it. The app lays the row in the engine's order so the player sees which ends glow.
2. **`Q♠ K♠ joker`**: there is no room above the king, so the joker lies at the low end (as the jack). `Q♠` with two jokers: one above, one below.
3. **One card and two jokers** (`7♠ joker joker`) is a row of three by default. With jokers allowed in groups it is a group instead (any card may be taken), because the group reading is the more generous one to the next player. This is a judgement call; the rules check should confirm it.
4. **Two jokers** are not a throw by default (a single joker is). Nobody wants to throw them anyway.
5. **Zero is caught by zero**: a caller holding a joker alone is caught by another joker alone.
6. **Two catchers**: only the lowest scores 0. A catcher who is not the lowest scores their hand; the app still gives them a smaller stamp, because at the table they did catch the caller.
7. **A three-way tie** (caller 4, the two others 4): both others score 0; the first after the caller starts.
8. **An exact landing after an Assaf**: 165 + 5 + 30 = 200 goes to 100. The best thing that can happen to a caught caller; the app plays the bell.
9. **A landing needs a change**: a player sitting on 50 who scores 0 stays on 50 (matters for the `fifties` setting).
10. **Everyone passes the limit in one round** can only happen when "lowest scores 0" is off: the lowest total wins.
11. **The slapdown card** joins the throw, so the next player may take it or any card of the group.
12. **A call comes instead of a throw**, never after it; and a hand that drops to 7 only after taking must wait a full round. This waiting round is where most Assafs come from.
13. **A player who is out** is skipped in the deal, the turn order and the scores; their token stays at the peak.
14. **The first turn**: the open card may be taken, and a player dealt 7 or less may call at once.

## What the rules check should confirm (the open gate)

- Slapdown: exists as designed? Also on a row (a card that extends it)? The default here: same rank only.
- After an Assaf: does the lowest hand score 0 (default), or its hand?
- Taking from a same-rank group: any card (default), or only the outer two?
- Jokers: in rows only (default), or also in groups?
- The landing rule most tables use (the default is the "exact" one from Pagat).
- Seven cards as a common Israeli setting.
- May a player call on the very first turn?
