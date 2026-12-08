# The number wheels: the exact changes to the builder documents (8.12.2026)

Pini approved the number wheels for Yaniv and for אליאס (decision 104; `docs/handoff/2026-12-08-games-page-and-score/DECIDED.md`, point 6). Apps only, Android and iPhone (decision 102): every site column and site line is dropped, not rewritten.
This file lists each line as it stands and the text that replaces it. Nothing below was applied by the design session; the documents belong to the manager's merge. Line numbers are those of `main` on 8.12.2026.
The full spec is `README.md` in this folder (Yaniv) and `design/games-explain/progress/README.md` (אליאס).

## Yaniv

### `design/games-yaniv/DESIGN-LANGUAGE.md`, line 79

Now: `- **The route** (the score): a stitched cream line across the top, from a small house (0) to a small peak (the limit), with a ring at every 50. Every seat is a round token ... which belonged to the app.`

Becomes:
`- **The number wheels** (the score, decision 104): every seat has one paper window in the top band with its total in ink, on a drum of three wheels. The wheels turn one numeral per point and click once per point. Over the window: the seat's shape and name; under it: a thin line of the way to the limit, its last 50 hatched. The leader has the eight-point star and an amber frame; a seat in its last 50 points has hatched bands in the window; a seat that passed the limit is grey. An exact landing runs the drum backward. Paper and ink only: no metal, no glow, no symbols. Full spec: score/README.md. The stitched route and its tokens are retired.`

### `design/games-yaniv/MOTION.md`

Line 19, now: `The cloth, the route line, the seat labels and the number in the hand never move. Only cards, stamps, tokens and the lamp do. ...`
Becomes: `The cloth, the seat labels, the score windows and the number in the hand never move. Only cards, stamps, the numerals inside the windows and the lamp do. ...` (the rest of the line stays).

Line 71, now: `| +1,800 | **The stamp steps aside.** | It shrinks to 0.42 and docks at the top; the route slides down into the space where the seats were, with its numbers. | air | |`
Becomes: `| +1,800 | **The stamp steps aside.** | It shrinks to 0.42 and docks at the top; the strip fades (250 ms) and the same windows come on stage at full size in the space where the seats were (fade 280 ms, 16 pt down, 420 ms). | air | |`

Line 72, now: `| then, per player | **The points ride.** | ... a chip flies from the row to that seat's token (340 ms); the token runs along the route (280 ms + 13 ms per point, 1.1 s at most), its number counting. | wooden ticks climbing, a knock at the stop | thump for my own |`
Becomes: `| then, per player | **The wheels turn.** | The row's sum becomes +N (or an amber 0); a chip flies from the row to that seat's window (340 ms); the window lifts (scale 1.045) and its wheels turn one numeral per point, fast first and slow at the end (300 ms + 18 ms per point, 1 s at most), pass the stop by a fifth of a numeral and fall back (70 + 150 ms). A caught caller: own cards first, 190 ms, then the thirty as three even turns of the last wheel (31 ms per point) inside a red frame, the window dipping 4 pt on every tenth point. An exact landing: the bell, then the drum runs backward (500 ms + 5 ms per point, 1.1 s at most); a wheel faster than 26 numerals a second shows streaks. Reduced motion: the number changes in place. | a click per point, a lower knock every ten, a knock at the stop; three heavy knocks for the thirty | a tick per point and a thump at the stop for my own; a thump on the third heavy knock for any seat |`

### `design/games-yaniv/SOUND.md`, lines 28 to 30 (the event names change with them)

Line 28 `route.run` becomes two rows:
`| A point goes up (wheel.tick) | a dry paper click, one per point, never closer than 38 ms | 12 to 22 ms | noise above 3 kHz with a 700 to 480 Hz tap, 7 Hz higher each click | paper on a detent | move | bots' wheels when the player tapped to skip | the seat's new total | noise burst + triangle | a paper drum counter, the click of one detent |`
`| Every tenth point (wheel.tok) | the lower knock of the next wheel moving | 50 ms | 330 to 190 Hz | wood | move | | | sine drop + noise | the carry of a mechanical counter |`

Line 29 `route.stop` becomes:
`| The wheel seats (wheel.stop) | a knock and a small second click | 90 ms, the click 70 ms later | 215 to 96 Hz | wood | move | | | sine drop + noise | a drum falling into its detent |`

Line 30 `route.back` becomes (the bell stays, the slide whistle goes):
`| **An exact landing** (wheel.back) | the small bell, then the clicks running down | bell 600 ms; clicks 500 to 1,100 ms | D6 + A5; clicks falling from 640 to 260 Hz | bell + paper | moment | | "exactly 100: back to 50" | two notes; noise burst + triangle | a desk bell; the same counter run backward |`

Two new rows after it:
`| Each ten of an Assaf thirty (wheel.ten) | a heavy low knock, louder each time; ducks the small sounds | 160 ms | 150 to 58 Hz | wood, heavy | moment | | | sine drop + two noise layers | a fist on the table, three times |`
`| A seat passes the limit (wheel.lock) | a dull double knock, then the existing dark tone | 120 ms | 180 to 70 Hz | wood | move | | "out" | sine drop + noise | a latch closing |`

### `design/games-yaniv/HAPTICS.md`

Line 23, now: `| My token stops on the route | thump | the stop | other seats' tokens |`
Becomes two rows:
`| My wheel turns | tick per point, never closer than 64 ms (iPhone: UISelectionFeedbackGenerator.selectionChanged; Android: CLOCK_TICK) | each click | other seats' wheels; reduced motion (one thump instead) |`
`| My wheel stops | thump | the stop | other seats' wheels |`

Line 30, now: `Real cards (the scoreboard): the same events for the stamps and the route; every seat's token stop is a thump there, ...`
Becomes: `Real cards (the scoreboard): the same events for the stamps and the wheels; every seat's wheel stop is a thump there, ...` (the rest stays; no tick per point there).

### `docs/handoff/2026-12-03-games-yaniv-design/DESIGN.md`

- Line 20, the table's stills: `the route with a token per seat` becomes `the score strip: a number window per seat`.
- Line 26: `**The round table** (sheet, a tap on the route)` becomes `**The round table** (sheet, a tap on the score strip)`.
- Line 68: `the route summary ("you 41, Kudebi 37, ...")` becomes `the score summary, one item per seat ("you 41, leading"; "Kudebi 163, 37 to the limit")`. A wheel is one element with the whole number as its label; the turning numerals are not announced, only the final total.
- Line 74, question 2 ("The route with tokens instead of the cable and cabins"): closed by decision 104; the number wheels replace the route.
- Seats: the small grey total under an opponent's cards is removed (decision 104).

### `docs/handoff/2026-12-03-games-yaniv-design/HANDOFF.md`, the effort table (lines 66 to 76)

The site column is removed (decision 102). Line 69, now `| The call, the reveal, Assaf, the route | 3 | 3 | 2 |`, becomes `| The call, the reveal, Assaf, the number wheels | 4 | 4 |`. The total, now `| **Total** | **16 to 17** | **17** | **10 to 11** |`, becomes `| **Total** | **17 to 18** | **18** |`.
Add to the per-platform notes: the component and the two warnings of `score/README.md`, "For the builders" (Compose: one `Animatable<Float>` per seat and a `Canvas`; SwiftUI: `animatableData` and a `Canvas`, not `.contentTransition(.numericText)`).

### `docs/handoff/2026-12-03-games-yaniv-build/`

- `ANDROID.md` line 9: `Effort per HANDOFF: 16 to 17 builder-days.` becomes `Effort per HANDOFF: 17 to 18 builder-days.`
- `IOS.md` line 9: `Effort per HANDOFF: 17 builder-days.` becomes `Effort per HANDOFF: 18 builder-days.`
- `SITE.md`: not built (decision 102).
- `COMMON.md`, the reading list: add `design/games-yaniv/score/README.md` (the score display) after the design HANDOFF.

## אליאס

### `docs/handoff/2026-12-03-games-explain-design/HANDOFF.md`

Line 18, now: `| The route | SVG path | `Path` | `Path` |`
Becomes (apps only): `| The team cards (a box per word, the number on a wheel) | Compose: a `Row` with a lazy grid of boxes and the `NumberWheels` composable shared with Yaniv (two wheels) | SwiftUI: an `HStack` with a `LazyVGrid` and the shared `NumberWheels` view |`

Line 47 (rule 6), now: `6. A token's place on the route: u = min(1, score / target); x = 195 + 118 · cos(2.5πu) · (1 − 0.25u), ...; stations at u = 1/3 and 2/3.`
Becomes: `6. A team's card: target boxes in rows of s1 boxes (s1 = ceil(target / 3)), filled in order, one per point; the boxes numbered s1 and s2 are the station boxes (dashed, a small ring) and the box numbered target is the summit box (a triangle) until they are filled. The number beside them is the score on a two-wheel drum. Cards stay in team order; they do not re-sort.`

Line 77, now: `| The route, stations, the winner | 1.5 |`
Becomes: `| The team cards with the wheel, stations, the winner | 1.5 |` (the wheel is the Yaniv component; the card is a grid; the path, the tokens and their overlap rules are gone, so the figure holds).

### `docs/handoff/2026-12-03-games-explain-design/DESIGN.md`

Line 31, now: `| The route | The stitched line, tokens, the scoreboard, the two stations, a message, the next step | a move; four teams; the last lap |`
Becomes: `| The team cards | A card per team: the number on a wheel, a box per word, the two station boxes and the summit box; a message, the next step | a move; four teams; the last lap |`

Line 87, now: `| The route | The token moves along the stitched line, its score label grows 7%; the line behind the leader becomes solid; at a station 16 amber ink drops | 300 + 170 per point | smoothstep |`
Becomes: `| The team cards | The team's card lifts (scale 1.025); for every point the wheel turns one numeral and a stamp lands in the next box (from scale 2.1 and −14 degrees, 130 ms); at a station box 16 amber ink drops | 300 + 170 per point | smoothstep |`

Line 116, now: `| A token moves (the route) | A wooden tick for each point; a soft knock when it stops | 35 ms each; 150 ms | Rotating wood pitches, unpitched to the ear | When the score did not change |`
Becomes: `| A team scores (the wheel and the stamp) | For each point the wheel's paper click and, 30 ms later, the stamp's wooden tap; a soft knock when it stops | about 60 ms each; 150 ms | click 720 to 480 Hz, tap 240 Hz | When the score did not change |`

Line 100 mentions "the route's tokens" as the family's wood sound: the wood is now the stamp's tap; no other change.

## `docs/PARITY.md`

Sections 27 and 28 do not name the route; nothing changes. When the builds start, the score display is one row per game ("score display: number wheels"), a gap on both apps until built.
