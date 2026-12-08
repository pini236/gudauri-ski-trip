# Yaniv card fronts, round 2 (8.12.2026)

Pini's notes on the first stills (`../cards-wheels/board.html`): keep the back, 9 and 10 crowd the index, the court cards need drawn
figures with a small letter in the corners, the joker must read as a joker. This folder answers them.

- `art.js`: the drawing, our own (nothing traced from any deck). Every shape is absolute SVG path data (M L C Q Z) with a role
  colour (suit, tint, ink, paper, gold, gold2, skin, red, blue, tint2) on a 100 x 147 card. Court cards are the UPPER half only,
  drawn again turned over; the joker is one way up. Pip layouts keep the corner index zones clear (`pipRows`, `pipSize`).
- `render.js`: SVG for the stills (`node render.js KH QS ...` writes a preview to the scratchpad).
- `build-board.js`: writes `board.html`, the stills page https://claude.ai/artifact/5rvDvrwWhG2FBgMCgrA8LC
  (`prev.js` is the earlier proposal, copied for the before column).
- Pini said yes (8.12.2026) with one correction, a repeat: the corner index was pushed against the frame. `corners.js` now
  sets it: the rank is the app's Rubik as outlines (`glyphs.py` writes `glyphs.js` from `res/font/rubik.ttf`, OFL), its ink
  5.5 units (of 100) from the left and top edges, the court and joker panel narrowed to x 26..74 (the art scaled into it),
  9 and 10 pips in to x 38..62, no inner rule. Every corner mark keeps at least 5 units (3.4 dp on the 68 dp card) from the
  edges, the panel and the nearest pip; `corners-board.js` writes `corners.html` (old and new corners, zoomed and at real size,
  with the measured margins): https://claude.ai/artifact/RpZneVNXrLwYhaChEgb6MV (`old-corners.json` is the old render).
- `build-kotlin.js` writes `CardArt.kt` (glyphs, suits, lattice, court and joker layers as path strings); the app lays the
  corner out in `CardGeometry.kt` (the same numbers as `corners.js`) and `CardGeometryTest` fails below 5 units. No bitmaps.
