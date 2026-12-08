# Games page with seven games (design, 8.12.2026)

Canvas: https://claude.ai/artifact/YNE5drsF8igwHKjGpsR3Kv ("Gudi: עמוד המשחקים עם שבעה משחקים"). Source: `project/` (the canvas files), uploads in `assets.json`.
Design only (decisions 94, 98, 99): nothing under `site/`, `app/`, `server/`. Waiting for Pini (CLAUDE.md rule 7). Builder notes: `docs/handoff/2026-12-08-games-page-and-score/PAGE-HANDOFF.md`.

## What was designed

The page keeps the approved structure (boards GA1, GA2): the last-played card, then a two-column grid. Today it is five games; with Yaniv and אליאס it is seven in Hebrew (the card plus six = exactly three rows, one screen) and six in en, ru, ka (אליאס hidden; the last tile spans the full width).

| Board | What |
|---|---|
| `Main` | summary, the four questions |
| `P1` `P2` | Hebrew, seven games, day and night |
| `P3` | the last played game is Yaniv, mid-game |
| `P4` | first launch, no history (merge is the card, Yaniv and אליאס lead the grid with a `חדש` stamp) |
| `P5` | English, six games, the last tile full width |
| `P6` | large text: one column, every tile a row |
| `T1` | the two tiles in three shapes (grid 174x152, last-played card 358x140, row 358x88) and their states |
| `ArtYaniv`, `ArtAlias` | the tile pictures: one vector drawing per game, cropped three ways (safe area in the centre) |
| `E1` to `E5` | how each game opens: a front screen on the game's own cloth with a mode switch (Yaniv: against the lifts / real cards; אליאס: pass the phone / on the forehead); `E3` Yaniv with a game in progress; `Cloth` is the shared background |
| `S1` | the site list: two more signs (Yaniv deck red, אליאס paper cream), Hebrew seven and English six |
| `PL1` | Compose, SwiftUI and browser differences, and the doc lines to change |

## Decisions in the design (for Pini's four questions, see `Main`)

1. Keep the last-played card plus grid (recommended; the alternative, a thin resume strip and a fixed grid, loses the live picture and leaves an orphan in English too).
2. Without history: merge is the card, then Yaniv and אליאס first, each with a small `חדש` stamp until its first play.
3. Open each game on its own front screen with a mode switch (last mode remembered): tile, then start; a separate choice sheet adds a tap every time.
4. Site: two more signs in the site's own look.

Also changed by the decisions already taken: the clock row is gone from אליאס setup (snowball only); Yaniv's "real cards" link becomes the mode switch; the rules of the table move to the corner control.

## Honest limits

- Checked in a local render of the board source (fonts and uploads differ from the canvas), not inside the canvas viewer.
- Every score, result and status is an example. Russian and Georgian page texts were not written; English is a placeholder translation.
- The tile drawings were made by a model in code. They are clean; an illustrator would make the stamps and the court art memorable (same flag as the family language).
- The entry screens were drawn from the Yaniv and אליאס setup stills plus the new mode switch; the setup content itself did not change.
- Not tried on a phone or in motion. The transition from the tile (the cloth rises over the page) is described in `PL1` and the handoff, not prototyped.
