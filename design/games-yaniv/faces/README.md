# Yaniv card fronts, round 2 (8.12.2026)

Pini's notes on the first stills (`../cards-wheels/board.html`): keep the back, 9 and 10 crowd the index, the court cards need drawn
figures with a small letter in the corners, the joker must read as a joker. This folder answers them.

- `art.js`: the drawing, our own (nothing traced from any deck). Every shape is absolute SVG path data (M L C Q Z) with a role
  colour (suit, tint, ink, paper, gold, gold2, skin, red, blue, tint2) on a 100 x 147 card. Court cards are the UPPER half only,
  drawn again turned over; the joker is one way up. Pip layouts keep the corner index zones clear (`pipRows`, `pipSize`).
- `render.js`: SVG for the stills (`node render.js KH QS ...` writes a preview to the scratchpad).
- `build-board.js`: writes `board.html`, the stills page https://claude.ai/artifact/5rvDvrwWhG2FBgMCgrA8LC
  (`prev.js` is the earlier proposal, copied for the before column).
- After Pini's yes: `build-kotlin.js` (to come) turns `art.js` into path strings for Compose (`PathParser`), so the app draws the
  very same faces; no bitmaps, the asset budget is untouched.
