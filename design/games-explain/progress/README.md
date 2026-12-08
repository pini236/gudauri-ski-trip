# אליאס: the team progress display, "the wheel on the stamp card" (8.12.2026)

Design only. Approved by Pini (decision 104, 8.12.2026; `docs/handoff/2026-12-08-games-page-and-score/DECIDED.md`, point 6). Apps only, Android and iPhone (decision 102). Nothing under `site/`, `app/` or `server/` changed.
Sibling of the Yaniv score display: `design/games-yaniv/score/README.md` (the wheel itself, its geometry, its sound). The exact lines to change in the builder documents: `design/games-yaniv/score/HANDOFF-CHANGES.md`, section "אליאס".

- **Playable copy (the display first, the earlier ones behind the switch):** https://claude.ai/artifact/AZyadYg4rGs9jfTfrGXNot (private). `סיבוב בדיקה` on the setup screen plays the fixed test; the arrow beside the switch replays the last change.
- **Stills:** on the Yaniv stills page, https://claude.ai/artifact/UWXmLtxTwAhRJaACrfwU4L (private), section `אליאס`. Files `stills/` here: `before.jpg`, `after.jpg`, `four.jpg`, `film-wheels.jpg` (the change, eight frames, read right to left and top to bottom).
- Source `../prototype-progress/src/prog.js` (display `wheels`), `prog.css`, `sound.js` (`wbox`); build `python3 design/games-explain/progress/tools/build_proto.py` (`--publish <file>` writes the page fragment for the artifact).

## The problem and the answer

The route's tokens stood still and a difference of one point could not be seen. The wheel alone is too little here: a climb of 15, 30 or 45 words with two stations needs the stations in view. So the wheel joins the strongest of the earlier concepts, the stamp card.

**A paper card per team**, in team order (the cards never re-sort):
- the team's shape and name, and under them **the score on a paper drum of two wheels**, framed in the team's colour; the same wheel as Yaniv's, a pale zero in the empty wheel;
- **a box per word** up to the target, in rows of s1 boxes (s1 = a third of the target, so every row ends at a station or at the summit); the box of each station is dashed with a small ring, the summit box carries a triangle; a won word fills the next box in the team's colour with a check.

One glance gives the exact number (the wheel), how far to the next station and to the end (the empty boxes of the row), and who leads (the longest filled block; the numbers are the same size and in the same place on every card).

## Motion, sound, haptics (the prototype's numbers)

| Event | Motion | Sound | Haptic |
|---|---|---|---|
| A team scores | its card lifts (scale 1.025); for every point the wheel turns one numeral and a stamp lands in the next box (from scale 2.1 and −14 degrees, 130 ms); 300 ms + 170 ms per point, smoothstep | `wbox`: the wheel's paper click (720 to 480 Hz) and 30 ms later the stamp's wooden tap | tick per point |
| It stops | the card settles | the existing soft knock (`clunk`) | thump |
| A point is taken back (a skip that costs) | the wheel turns the other way, the last box empties | the existing `back`, then the clicks | tick per point |
| A station is reached | the station box fills; the game's own station moment follows, unchanged | unchanged | unchanged |

Reduced motion: the number and the boxes change in place at the end of the move. Sound off: the filled boxes and the number say the same. Large text: the numerals and names scale with the game's text size (`--fs`).

## The fixed test

Three teams at 2, 9 and 10 of 12 (stations at 4 and 8). Orange wins three words and passes the first station (2 to 5); blue gets the last word and ties green at 10. Stills `before.jpg` and `after.jpg`; the change itself in `film-wheels.jpg`. Four teams to 30: `four.jpg`. Checked by script: two whole games (two and four teams) with no console error; the long game (45 words, four teams) and two teams render (`pt-long`, `pt-two` of `tools/shots.js`).

Render again: `node design/games-explain/progress/tools/shots.js <dir> pt-before pt-after2 pt-four --c wheels`; frames: `node design/games-explain/progress/tools/film.js <dir> wheels 110 36`.

## For the builders (apps only)

The wheel is the Yaniv component (`NumberWheels`, two wheels here); see "For the builders" in the Yaniv score README. The card is a row: the name, the wheel, and a grid of boxes with `columns = s1`. A box is 46 pt at most and shrinks to fit 250 pt of width: 46 pt for a target of 12, 22 pt for 30, 13 pt for 45. No path, no tokens, no overlap rules. Effort against the route: the same 1.5 days (the wheel is shared with Yaniv).

## Known

- At a target of 45 with four teams the boxes are 13 pt: they read as a filled bar with marks, not as single boxes; the wheel carries the exact number there.
- Team names are the game's own colour names and fit. A longer name is one line and is cut with an ellipsis (the name has 67 pt beside its shape).
- The earlier progress displays (`stamps`, `ledger`, `pile`, `lanes`, `rings`) stay in the copy's switch for comparison only; they are not part of the product.
- The copy still opens on the old evening hub and offers three clocks; the product has neither (decisions 98 and 99). This copy exists only for the progress display.
- Sounds are synthesised stand-ins. Never held on a phone.
