# Yaniv: the shared fixtures (3.12.2026)

**Why:** three engines (site, Android, iPhone; later the server as referee) with no shared code must give the same result for every hand. One wrong edge case and two phones show different scores. The architect's condition (3.12.2026): one shared rules fixtures file in `tools/fixtures/`, checked by all three clients.

**Where the files are now:** `design/games-yaniv/fixtures/` (design stage). **At build time** they move, unchanged, to `tools/fixtures/yaniv-rules.json` and `tools/fixtures/yaniv-games.json`, next to the ski-day fixtures, and each platform adds a test that reads them (the site: a Playwright or node test; Android: a JVM unit test; iPhone: an XCTest). The reference engine and the writer stay in `design/games-yaniv/engine/` until the first platform engine exists, then move to `tools/yaniv/`.

Run: `node design/games-yaniv/engine/test.js` (checks the engine against the hand-written cases, replays the recorded games, plays 1,200 random games for invariants, and compares with the files on disk; `--write` rewrites the files). Today: 4,949 checks, 0 failed.

## Card codes

Two characters: rank `A 2 3 4 5 6 7 8 9 T J Q K` + suit `S H D C`. The jokers are `X1` and `X2`. A hand or a throw is an array of codes.

## `yaniv-rules.json`: hand-written cases

Written by hand from `RULES.md` (source: `engine/cases.js`), not produced by the engine. A platform engine must give **exactly** these answers.

| Section | A case | The engine function it checks |
|---|---|---|
| `defaults` | the default options | the options object |
| `classify` (33 cases) | `{cards, opts, kind, order, why}`: `kind` is `single`, `set`, `run` or `null` (not a legal throw); `order` is the order on the table | what a group of cards is |
| `takeable` (7) | `{kind, cards, take}` | which cards of a throw may be taken |
| `landing` (14) | `{total, gain, opts, to}` | where a total lands |
| `score` (17) | `{name, opts, totals, out?, hands, caller, expect}` with `expect: {assaf, catchers, lowest?, gains, after, landings, out, roundWinner, nextStarter, winner}`; arrays are per seat, `null` for a seat that is out | the call; each case is also checked from the hand totals alone (the scoreboard's path) |
| `script` (1) | a whole short game: `{players, opts, starter, deckTop, steps}`; a step is `{p, a, expect?, error?, why?}`. The deck is `deckTop` followed by every other card in the order `A..K` of `S, H, D, C`, then `X1, X2`. A step marked `error` must be refused **and must change nothing**. | the turn machine |

Move codes (in `script` and in the recorded games): `T:7S,7H` throw; `D` take from the deck; `P:9C` take that card from the table; `S` slap down; `N` let the slapdown window pass; `Y` call.

## `yaniv-games.json`: recorded whole games

Six games played by the reference bots with seeded shuffles, covering between them: 2 to 6 players, 5 and 7 cards, limits, Yaniv at 5, jokers in groups, the three landing settings, slapdown off, no open card, penalty 25. Per game: `players`, `opts`, `firstStarter`, `rounds[]`, `winner`, `stats`, and `shows` (which edge cases the game contains). Per round: `deck` (54 codes, index 0 is the top), `starter`, `moves` (each a seat digit followed by a move code), `reshuffles` (the new decks, in the order they were needed) and `result` (`caller, sums, assaf, catchers, gains, after, landings, out, nextStarter`).

**How a platform uses it:** replay with its rules engine alone: deal `deck` from `starter`, apply every move (taking the next array of `reshuffles` whenever the deck runs out), and compare its result of every round, and the winner, with the file. The bots are **not** part of the contract: a platform's bots may play differently; only the rules must agree.

Together the six games show: an Assaf, two catchers, a tie for lowest, an exact landing, a landing after an Assaf, players going out, slapdowns, a reshuffle, a joker in a row, a joker at the end of a row, and a joker taken from the table.

## What the fixtures do not cover

- **Bots.** Their personalities are tuning, not rules (`design/games-yaniv/engine/bots.js` is the reference; numbers from 1,200 games: Kudebi is caught on 29 percent of its calls, Pirveli 25, Shino 18, Soliko 17, Sadzele 9).
- **Shuffling.** Each platform uses its own secure random source. The deal order is fixed by the fixtures; the shuffle is not.
- **The 2.5 second slapdown window** and every other timing: `design/games-yaniv/MOTION.md`.
- **Rooms.** When the server becomes the dealer and judge (stage 2), it runs the same fixtures, and a room adds its own contract tests (who may see which hand). Not designed here.

## Measurement events (the architect's condition: no names, no hand contents)

For `docs/GROWTH.md` when the game is built; proposed, not final: `game_start {game: "yaniv", mode: "bots" | "real_cards" | "room", seats, limit}`, `game_round {round, assaf: bool, landing: bool}`, `game_end {rounds, result: "won" | "lost" | "left"}`. No seat names, no cards, no sums, no bot names tied to a person.
