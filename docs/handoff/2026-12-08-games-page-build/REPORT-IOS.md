# Games page on iPhone (P-I), report, 8.12.2026

Branch `claude/games-page-ios`. Not merged, not tried on a device or the simulator (no Swift compiler in the cloud; first compile is `ios.yml` on the branch).

## Built
- `GamesPage.layout` (GudiDomain, pure): card, grid, columns, wide tail, `חדש` stamps; `GamesPageTests` runs every case of `tools/fixtures/games-page-tiles.json`.
- `GamesScreen`: card plus grid of seven tiles (six outside Hebrew, אליאס Hebrew only), wide tail row, one column of rows at accessibility sizes, status line (`משחק באמצע` with a dot for a saved Yaniv game, `שיחקת`, or the old best / `לא שוחק`), `חדש` stamp until first open, press shrinks to 98 percent, one accessibility item per tile. Last played and the opened set are `games_page.last_played` and `games_page.played`. Old game ids unchanged; the plain Yaniv button is gone.
- `GamesArt.swift`: `GameArt` (Yaniv, אליאס A as vector in a SwiftUI Canvas, text drawn live) and `NewStamp`. Own red tile only; no box picture anywhere.
- Front screens: the existing Yaniv and אליאס setups are the E1 to E5 screens (mode switch, names, rules incl. table limit, one primary button). Yaniv with a saved game: `ממשיכים` first and the deal button reads `משחק חדש` (E3).
- Strings: `app.games_new`, `app.games_mid`, `app.games_played` (ru and ka unread drafts). `python3 i18n/check.py` passes.

## Not done / not tried
- The cloth-rise transition (and reduced-motion cross-fade) into the front screen: the normal push is used.
- אליאס keeps no saved game, so it has no E3 state.
- Names picker checked against `NAMES.md` in code only; not shot. Not tried on a phone: tile press, stamp, wide tail, accessibility sizes, VoiceOver, the drawn art (canvas text fonts Suez One and Rubik).
- No new measurement events.

## Bytes added
Swift source only (about 20 KB); images and fonts: 0.
