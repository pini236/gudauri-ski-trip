# Yaniv court cards: the line sample (phase 1, 8.12.2026)

Brief: `docs/handoff/2026-12-08-games-illustrator/BRIEF.md`. Pini asked to see the line before the full set is drawn.
Canvas (three boards: 3x, on the table at real size, the recommendation): https://claude.ai/artifact/PvYEiKJepxA5T1TBcKLr6v

Four cards (king of spades, queen of hearts, jack of diamonds, joker) in three ways of drawing. Our own drawing, nothing
traced and nothing from the web. The approved corner index (`../corners.js`) and the panel (x 26..74) are not moved.

| File | Line | How it is drawn |
|---|---|---|
| `a.js` | A, engraved | a fine ink line round every shape, flat fills, shading by ruled hatch (computed as path data) |
| `b.js` | B, block print (recommended) | the panel is a solid block of the suit's ink, the figure is cut out of it; two inks (suit, ochre printed a little off) and paper; the joker gets red |
| `c.js` | C, cut paper with a ski twist | flat shapes, no outline, a sky and one peak; goggles, scarf or fur collar, skis for the sword, a board for the pike |

- `kit.js`: points to path data (straight, smooth, mirrored), the hatch, the sash that joins the two halves.
- `card.js`: a whole card as SVG. `node card.js [preview.html]` writes `out/*.svg` (the files uploaded to the canvas) and a preview page.
  `require('./card.js').cost()` gives the path data per figure in bytes.
- `canvas/project/`: the canvas source as published (`Table.dc.html` was written from one template so its columns match).

Path data per figure (the half, once): A 6.7 to 9.4 KB, B 3.1 to 3.9 KB, C 3.0 to 5.2 KB; jokers 7 to 10 KB.
A full set (12 figures and the joker): about 105 KB (A), 51 KB (B), 57 KB (C), per platform. No bitmaps in any line.

Notes for phase 2:
- B prints the ochre block off its window with a clip per shape (and A's joker clips the harlequin cloth): the app needs
  `clipPath`, or the generator bakes the offset. Everything else is M L C Z path data with a role colour, as in `../art.js`.
- No cross on any crown (a lozenge instead).
- Not seen on a phone. The canvas itself was not rendered here; the same SVG files were checked in a local preview.
- Pini's possible mix, recorded on the board: goggles and a scarf cut into the block print.
