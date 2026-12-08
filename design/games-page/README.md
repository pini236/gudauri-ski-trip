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

## Addition (8.12.2026): the אליאס tile in red, two versions (Pini's direction)

Pini wants the אליאס tile to show the real Hebrew boxed game (it is red) under a light layer of snow (the app's snow, `site/js/snow.js`, `design/README.md`). Canvas: `T1` section 4, `P1-A`, `P1-B`, components `ArtAliasA`, `ArtAliasB`.

- **A (shippable):** our own drawing: a red box lid, a word card and a check stamp, a drift of snow along the top edge with two drips and a few flakes. Nothing from the boxed game's art, logo or wordmark.
- **B (not shippable, private canvas only):** a mock for the look of the real product photo with the same snow. **The photo is not in it:** every retailer host (zap.co.il, bug.co.il) was blocked in this session's network, so B shows a marked empty slot with a "not shippable, not cleared legally" strip drawn inside the picture. To see B with the real photo: upload the photo to the private canvas and swap the slot in `ArtAliasB`. **No photo or art of the boxed game is, or may be, committed to this repo.**
- **Why B is a legal gate:** a product photo is protected, and the name `אליאס` is already a legal gate (decision 95); Apple (the guideline on third-party intellectual property) and Google reject listings and app art that use another company's trademark or art.
- **Recommendation: A.** It reads as the game the group knows (red, with snow) and can ship; B only after legal clears both the picture and the name. Pini decides.

### Reference links (looked at as references only; found by search, the pages themselves could not be opened here, so nothing below is verified beyond the search snippets)

- The Israeli edition, "אליאס האדום" (red), distributed by HaKubia: https://www.zap.co.il/compmodels.aspx?modelid=996035
- Retailer pages of the HaKubia edition and the family edition: https://www.bug.co.il/אליאס-הקוביה-6416739551999 , https://www.bug.co.il/אליאס-משפחתי-הקוביה-6416739597355
- The TikTok-driven demand in Israel (Maariv): https://www.maariv.co.il/news/israel/article-1237743
- The game's history (Finnish Alias): https://en.wikipedia.org/wiki/Alias_(board_game)
- Versions on BoardGameGeek, listed by the search: https://boardgamegeek.com/boardgameversion/320552 , https://boardgamegeek.com/boardgameversion/39405 , https://boardgamegeek.com/boardgameversion/262185 , https://boardgamegeek.com/boardgameversion/262017
