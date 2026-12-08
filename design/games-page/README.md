# Games page with seven games (design, 8.12.2026)

Canvas: https://claude.ai/artifact/YNE5drsF8igwHKjGpsR3Kv ("Gudi: עמוד המשחקים עם שבעה משחקים"). Source: `project/` (the canvas files), uploads in `assets.json`.
Apps only: Android and iPhone; no design for the site (Pini, decision 102). Design only (decisions 94, 98, 99): nothing under `site/`, `app/`, `server/`. Waiting for Pini (CLAUDE.md rule 7). Builder notes: `docs/handoff/2026-12-08-games-page-and-score/PAGE-HANDOFF.md`.

## What was designed

The page keeps the approved structure (boards GA1, GA2): the last-played card, then a two-column grid. Today it is five games; with Yaniv and אליאס it is seven in Hebrew (the card plus six = exactly three rows, one screen) and six in en, ru, ka (אליאס hidden; the last tile spans the full width).

| Board | What |
|---|---|
| `Main` | summary, the three questions |
| `P1` `P2` | Hebrew, seven games, day and night |
| `P3` | the last played game is Yaniv, mid-game |
| `P4` | first launch, no history (merge is the card, Yaniv and אליאס lead the grid with a `חדש` stamp) |
| `P5` | English, six games, the last tile full width |
| `P6` | large text: one column, every tile a row |
| `T1` | the two tiles in three shapes (grid 174x152, last-played card 358x140, row 358x88) and their states |
| `ArtYaniv`, `ArtAlias` | the tile pictures: one vector drawing per game, cropped three ways (safe area in the centre) |
| `E1` to `E5` | how each game opens: a front screen on the game's own cloth with a mode switch (Yaniv: against the lifts / real cards; אליאס: pass the phone / on the forehead); `E3` Yaniv with a game in progress; `Cloth` is the shared background |
| `PL1` | Compose, SwiftUI and browser differences, and the doc lines to change |

## Decisions in the design (for Pini's three questions, see `Main`)

1. Keep the last-played card plus grid (recommended; the alternative, a thin resume strip and a fixed grid, loses the live picture and leaves an orphan in English too).
2. Without history: merge is the card, then Yaniv and אליאס first, each with a small `חדש` stamp until its first play.
3. Open each game on its own front screen with a mode switch (last mode remembered): tile, then start; a separate choice sheet adds a tap every time.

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

## Update (8.12.2026, later): the real picture as the tile's background, and the names of Yaniv

- **אליאס tile (Pini's decision):** the real red game's picture is the whole background of the tile (full bleed, three crops, snow on top, name and status over a dark-red veil); the drawn red tile (A) stays as the fallback. Component `ArtAliasPhoto` (prop `crop`: `cell`, `hero`, `row`), boards `T1` section 4 and `P1-B`. The picture (a 600x800 shop photo of the box, from the HaKubia product page on bug.co.il, hosted on play-smart.co.il) lives **only on the private canvas** (see `assets.json`), not in this repo. Version B of the earlier update (an empty slot) is gone. Resolution: the grid crop is about 330x290 source pixels for a 174x152 pt tile, so it is soft on 3x phones (needs about 520x460); a final needs a box shot of at least 1200x1600. Pini says there is no legal problem; the repo has no legal check of it.
- **Yaniv entry (NAMES.md):** `E1` and `E2` are rewritten and `N1` is new. The mode is called `מול הטלפון` (three wordings compared, 1 recommended) and `קלפים אמיתיים`; both modes share one structure: how many players, then the seats as rows with an editable name (a pencil), and the table limit (200 or 100) moves to the rules control in the corner. Against the phone the opponents' names come from a name set chosen by the app's language (Hebrew: Israeli names; English: everyday names; Russian: Russian names; Georgian: Georgian names), five sets in a picker (`שמות ישראליים`, `שמות גאורגיים`, `הרכבלים של גודאורי`, `כינויים של סקי`, `שמות משלי`). Editing, the length limit (one line, 14 characters, cut with dots on narrow seats), an empty name (the set's name or `שחקן N` returns) and where the name shows are on `N1`.
- **Decision 55 holds:** the sets ship no name of the group or of the friends. Names the player types stay on the phone, are not sent and are not in any measurement event.
- **Gates:** a native Hebrew read of every set, name and mode label; a Georgian read of the Georgian set and strings; every Russian and Georgian string on the boards is an unread draft; the ski nicknames are checked for offensive meanings.
- **Bug fixed:** the `7` on the Yaniv tile card sat on the inner frame line (the document is RTL, so a start-anchored `<text>` ran leftward); it is now middle-anchored with `direction="ltr"`, checked at 2x. No other `<text>` in the art relied on start anchoring.

## Update (8.12.2026, last): the sharp picture, and two more name sets (decision 104)

- **Picture source:** the flat front art of the red box (867 x 860 px, transparent corners) sent by Pini, uploaded by the manager to the private canvas; not in the repo (the repo is public). It replaces the 600 x 800 shop photo. Crops stay inside the red face, away from the edge and the shadow, and above the bottom strip (importer logo, 10+ / 60 min / 4+ icons, the "5 million copies" line). The title and the speech bubble are in the picture, so the tile has **no name stamp**: only the status (a small pill on the grid tile, a line on the red side of the card and the row) and the `חדש` stamp, plus the snow. The accessible name stays `אליאס`. No dark veil: the card and the row fade the picture into a flat red where the text sits.
- **Sharpness:** the picture occupies 174 to 220 pt per tile (520 to 660 px at 3x) from 680 to 770 source px: about 1:1 or a downscale, so it is sharp with the snow over it. Filling the widest card (358 pt, about 1074 px at 3x) would upscale the 680 px crop about 1.6x and look soft; the flat red side avoids that. The angled shot (436 x 500) is too small and unused.
- **Name sets (decision 104):** `שמות משלי` is replaced by `שמות תנ״כיים` (Hebrew: אסתר, רות, יוסף, דבורה, שמעון; en, ru, ka equivalents, ru and ka unread drafts; no דוד, משה or יהודה, which are group members' names). The last typed names are remembered quietly, with no visible set. A new set of bots with Chinese-style names (`Lin Mei`, `Chen Wei`, `Hao Jun`, `Lan Xiu`, `Yu Bao`): fictional names only, no AI product or company, no stereotyped imagery, no accent jokes; the bots are the rule-based Yaniv bots and no text claims AI. Three wordings of the set's name on `N1` (2ב): `בוטים בסגנון סיני` (recommended), `שמות סיניים`, `רובוטים מהמזרח` (not recommended). **Six sets in the picker** (language set, Georgian, Gudauri lifts, ski nicknames, biblical, Chinese-style; in Georgian the language set is the Georgian one, so five distinct): six rows fit one sheet without scrolling, with large text the sheet scrolls.
- **Gates (current):** Hebrew native read of every set, name, mode label and the biblical and Chinese-style sets; a Georgian read; Russian and Georgian strings are unread drafts; a check that no name in any set is a real brand, product or company or is offensive, and none is a group member's name.
