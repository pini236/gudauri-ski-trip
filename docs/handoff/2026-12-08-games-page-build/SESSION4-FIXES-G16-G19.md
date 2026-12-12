# Android games, three small parallel sessions: Pini's four visual bugs (G-16 to G-19)

## Parallel split (Pini's idea, 8.12.2026): three small sessions, each owns files, nobody edits another's

Base: `main` (session 3 is merged, `5bf9558f`). Model: Opus 5.5 (decision 108). Each session works on its own branch from `main`, pushes there only, and the manager merges one at a time (A, then B, then C), each after its `android` run is green. Read only your own section below; the others are for context.

| Session | Fixes | Branch | Owns (may edit) | Must NOT edit |
|---|---|---|---|---|
| A, tiles | G-16 | `claude/games-fix-tiles` | `redesign/LiveGames.kt`, `redesign/GamesArt.kt`, the games page qa scene, `docs/PARITY.md` (one row) | everything under `games/` |
| B, table centre | G-17 and G-18 | `claude/games-fix-table` | in `YanivTable.kt` only the table-centre block (the deck and the pile, around lines 360 to 420) and the throw/take spots; `CardStage.kt` (`tableSpots`, the thrown group's spread), `CardGeometry.kt`, the qa table scene | `Reveal.kt`, `ScoreStrip.kt`, `redesign/` |
| C, reveal | G-19 | `claude/games-fix-reveal` | `Reveal.kt` and the one call site of the reveal in `YanivTable.kt` (a single small hunk); the qa `reveal` scene | `CardStage.kt`, the table-centre block of `YanivTable.kt`, `redesign/` |

Rules for all three:
- **Never edit a file or block you do not own.** If you need a change there, `send_message` to its owner (ids in your first message) or to the manager; do not make it yourself.
- C must not touch `CardStage.kt`: hide the table cards during the reveal with an opaque cloth-coloured panel drawn ABOVE the card layer inside `Reveal.kt` (animated alpha in and out), which also hides the dimmed hand; the rows sit on top of that panel.
- `main` merges into your branch before every push; resolve conflicts only in your own files; never push to `main`.
- `i18n/strings.json` and `docs/STATUS.md`: each session adds at most its own keys and one log line, at the END of its work; the manager resolves conflicts keeping both sides. Add strings keys with a small script that reads and writes this file only (same path, `ensure_ascii=False, indent=1`) and check for duplicate keys.
- When done, report to the manager in ten lines with before/after stills and the green `android` run, then stop. About 200K tokens is the hard line; stop and write what remains into `FIXES-REMAINING.md` ("Session A", "Session B" or "Session C").
- After A, B and C are merged, a fourth session does the motion polish and the `gamesreview` shot check (it touches the same files, so it cannot run in parallel).

Written 8.12.2026 (14:45Z, split into three at 15:00Z) by the manager. Session 3 (`session_017QrNw8Zo1Sjvhf7CdiX8c9`) reached the 200K-token line and stopped; its work is merged.

Read first: `docs/handoff/2026-12-08-games-page-build/FIXES-REMAINING.md` ("Session 3"), `design/redesign/review-games-android.md`, `design/games-yaniv/MOTION.md`. Not on a phone yet; the proof is the `android` run (read only the `e: file` lines of a failure) and the `gamesreview` shots of `android-qa`.

All four come from Pini's phone, build 0.1.1278 (8.12.2026). They are bug fixes to approved boards: match the boards (`design/games-page/project/`, `design/games-yaniv/prototype/`), no new look. If a board does not define the shape, send the manager a before/after still before building.

## G-16: tile pictures, a grey-brown band at the picture-to-card seam

Wide Yaniv tile in the continue state: a full-height vertical grey band (about 13 percent of the card width) at the seam between the picture and the empty side, the caption `המשחק האחרון`, the title and the status sit on it. The אליאס tile (not played): below the red picture a muddy brown-grey horizontal band before the pale area. Likely cause: the fade from a saturated picture colour to the pale card tint passes through grey (a plain alpha blend of dark navy or red into a light translucent colour). Fix it as ONE system for all seven tiles (`redesign/LiveGames.kt`, `redesign/GamesArt.kt`): a clean clipped edge, or a fade whose stops share the picture's own hue and end in the card tint with premultiplied alpha (no grey mid-tone). Never a band under the text. Check every tile and every state and size (wide, tall, small; new, continue, not played) at 360 dp and the widest phone. Add the wide tile in the continue state to the games review scene. Note in `docs/PARITY.md` that the iPhone tile code needs the same check (do not touch `app/ios`). Send a before/after still of the whole games page, all seven tiles.

## G-17: Yaniv table, the dashed throw frame and the deck count are not tied to the piles

The draw pile (red back) is at the right, the discard fan at the left. The dashed rounded rectangle (the breathing throw place) starts mid-air, runs behind and below the deck and curves at the bottom right, and its left end disappears behind the discard cards: a stray partial rectangle. A grey `28` (later `33`, `25`) sits under the discard fan, while it is `g.deck.size`, the draw pile's count. Cause hypothesis: in `YanivTable.kt` (lines 362 to 381) the 56x82 dp "deck place" Box and the 150x104 dp "pile" Box are layout anchors, while the cards live in the card layer (`CardStage`, `tableSpots`); the two geometries disagree. Do: one geometry (the layer reads the anchors, or both read one constant set); the throw place is ONE clear object tied to the discard pile (the outline of where a thrown card or group lands, centred on the discard spot, card size or the chosen group's size, same corner radius as the cards, fully visible, never overlapped by the deck or other piles), shown only when a throw is allowed, with the gentle breathing kept; the count (Pini does not know what it is; he was asked whether to remove it, answer pending: keep it for now as a small round badge ON the draw pile's corner, cream on a dark chip) bound to the draw pile. A JVM test that the anchors equal the card layer's spots for deck and pile. Add it to the qa table scene.

## G-18: a thrown group of cards is unreadable

When several cards are thrown together they overlap so much that the top card (K of diamonds, orange ring = takeable) hides the rest. Do: the last thrown group is a spread in play order with every card's corner index (rank and suit) fully visible, neighbour offset at least the index width plus the corner spacing (`CardGeometry`), so a group of up to 5 reads at once on 360 dp; the group's two ends (the takeable cards, per the rules) carry the ring and the others are clearly not takeable; earlier throws sit behind as a compact dimmed stack that never covers the last group; the spread keeps its place as the pile geometry is tied to the anchors (G-17). A qa table scene with a 4-card group thrown (one run and one set) so the DevOps shot shows it.

## G-19: end-of-round reveal, translucent rows with the table cards showing through

Three result rows (תוצאות) with translucent panels: the card layer shows through them (a red deck back with its ring sits on the `16` total of my row, pile cards and a heart show under the hands, a stray count peeks out); the rows' own card faces are semi-transparent (greyed); the dimmed hand at the bottom repeats the cards shown in my row. Do: during the reveal the table piles and the card layer's table cards are parked or faded out (animated, not a cut); the rows are solid opaque paper panels with high contrast, card faces at full opacity, totals and `+n` chips never overlapped, only the cloth around dimmed; my own hand at the bottom is hidden during the reveal (or at least full opacity); the reveal layer is above the card layer; a test or a qa scene `reveal` at 360 dp and the widest width that fails if any card-layer card intersects a row rect during the reveal; check the screen after the reveal (`עוד סיבוב`) for the same leak.

## Then

1. Yaniv motion polish from `MOTION.md` (paper dust, lamp swing, `+30` flying, a bot's take shown face up, the 54-card gather); only what reads well on a phone, nothing that costs frames.
2. Read the `gamesreview` shots of the new card fronts and the אליאס round, review, pick and end screens; fix what is wrong.
3. Report to the manager in ten lines with before/after stills for G-16 to G-19.

## Rules

- `i18n/strings.json`: add keys with a small script that reads and writes this file only (same path, `ensure_ascii=False, indent=1`), never run a generator that takes this file as its output argument; check for duplicate keys before every push.
- Sounds CC0 only, registered in `licenses/sounds.md`, `python3 tools/check-sounds.py --strict` clean.
- Log line in `docs/STATUS.md` (three lines at most) and the row for this session; Monday item `3420549427`.
- Pini's other fixes arrive through `docs/handoff/2026-12-08-games-fixes-round/LEDGER.md` (the fixes-round session); a visual row there is yours.
