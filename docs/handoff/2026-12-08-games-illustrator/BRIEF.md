# Illustrator for the Yaniv court cards: phase 1 is a sample, not the full set

Asked by Pini on 8.12.2026: "create an illustrator, but I want to see an example or the line before it runs on everything".
Model: Fable 5.2, high effort (decision 106: drawn art). Branch `claude/games-illustrator`, design files only, no app code in phase 1.

## What exists now

- The court figures (K, Q, J in four suits) and the joker are drawn in code by an earlier session: `design/games-yaniv/faces/art.js`
  (absolute SVG path data on a 100 x 147 card, role colours, the court is the upper half drawn again turned over, the joker one way up).
  Read `design/games-yaniv/faces/README.md` first. Pini approved the card back, the number wheels and the corner index
  (`corners.js`, the rank in Rubik outlines, 5.5 units from the edges), and asked in the earlier round for real drawn figures.
- The generated outputs: `CardArt.kt` (Android, `build-kotlin.js`) and the iPhone copy (`tools/build-ios-cardart.py`). No bitmaps today.
- The game look is the printed cloth (`בד מודפס`), `design/games-yaniv/DESIGN-LANGUAGE.md`. Four-colour suits: spades ink, hearts red, diamonds blue, clubs green.
- Stills page of the current faces: https://claude.ai/artifact/5rvDvrwWhG2FBgMCgrA8LC (before the corner correction). Corner board: https://claude.ai/artifact/RpZneVNXrLwYhaChEgb6MV

## Phase 1 (this session): show the line, stop

Draw the same four cards in three different directions, so Pini can choose the line:
the king of spades, the queen of hearts, the jack of diamonds, and the joker. Each direction is a way of drawing, not a recolour:
for example (a) classic engraved court with a modern flat colour fill, (b) bold printed-block figures (thick outlines, two inks, offset print), (c) a quiet ski twist
(goggles, scarf, a mountain behind the figure) kept restrained. You may replace a direction with a better idea of your own, and say why.

Show them on one canvas (the Design artifact type; canvas first, rule 7 in `CLAUDE.md`):
- each direction at real size (68 dp card), at 3x, and in a table context (a hand spread of five cards with one of the four in it);
- the corner index and the safe zones must still hold (`CardGeometryTest` fails under 5 units; do not move the corner index);
- a recommendation, and for it: how the other eight court figures and the joker follow from the same line (same family across suits),
  how long the full set takes, and the file cost.

Hard constraints:
- Our own drawing. Nothing traced, copied or "in the style of" a named deck; nothing from the web as source. Fonts only as OFL outlines.
- The asset budget for all games is 4 MB (architect condition). The route is vector path data into `CardArt.kt` and the iPhone copy. If a direction
  needs bitmaps, say so on the board with the bytes per card and the total; Pini decides.
- Readable on a phone at the card size in a spread, not only zoomed. No explanatory text on the cards or the board labels beyond names.
- Light and dark table both. Hebrew UI is RTL but the card layer is left to right (see the table geometry notes in `FIXES-REMAINING.md`).

## Stop rule

When the canvas is up, send the link to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) in at most ten lines and stop. Do not start phase 2.
Phase 2 (only after Pini chooses): the full set of 12 figures and the joker in the chosen line, one board for approval, then
the generators write `CardArt.kt` and the iPhone art; the manager assigns the wiring.

## Rules

Push to the branch at every milestone (the account's usage limit has cut Fable sessions before, and unpushed work was lost). Do not touch `app/`,
`i18n/` or `main`. Register nothing in STATUS (the manager has the row). English only in files; the canvas text is Hebrew where it is product text.
Stop at about 200K tokens and say so. Monday: the manager updates the board.
