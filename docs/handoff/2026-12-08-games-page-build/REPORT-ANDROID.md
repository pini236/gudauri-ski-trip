# P-A report: games page with seven games on Android (8.12.2026)

Branch `claude/games-page-android`. Not tried on a phone or emulator; the Gradle build and unit tests run only on CI.

## Built
- `redesign/GamesTiles.kt`: one pure rule (card, grid, columns, wide tail, `חדש` stamps; alias Hebrew only). `GamesTilesTest` runs every case of `tools/fixtures/games-page-tiles.json`.
- `redesign/LiveGames.kt`: the page uses the rule: last-played card, two-column grid with a full-width tail row, one column of rows above font scale 1.3. Tiles: picture 96 high, name, one status line (`משחק באמצע` with an amber dot, `שוחק`, existing best lines, or `עוד לא שיחקת`), `חדש` stamp, one accessibility item per tile, press scales to 98 percent. Existing game ids and records are unchanged.
- `redesign/GamesArt.kt`: `ArtYaniv` and `ArtAlias` (our own red drawing only) drawn with Canvas, no image files.
- `MainActivity.kt`: tile id `alias` opens the existing route `games/explain`; the qa tab accepts `explain`.
- `i18n/strings.json`: `app.games_new`, `app.games_midgame`, `app.games_played_status` (ru, ka unread drafts). `i18n/check.py` passes.
- `docs/PARITY.md` sections 27 and 28.

## Bytes added
Assets 0 bytes, fonts 0 (Rubik and Suez One already shipped), strings about 1 KB, code only.

## Not built or different from the brief
- **Entry screens E1 to E5:** the Yaniv setup and the אליאס setup that Y-A and E-A built already hold the mode switch, continue, names, rules and the primary button, and remember the last mode. I did not rebuild them. Not done: the cloth-rise transition (reduced-motion cross-fade), a separate `משחק חדש` button beside continue (E3), moving the Yaniv table limit (it is already in the rules sheet).
- **Last result on the tile** (won 3 of 5, words in the last round): neither game keeps a result record, so the tile shows `שוחק` after the first open. The `חדש` stamp ends at the first open, not the first finished game.
- Names (item 5): the Yaniv setup already has six sets, 14-character editable names and the empty-name rule; not changed.
- Measurement: no new events.

## Not tried on a phone
Tile layout at font scale 1.3 and above, the Canvas pictures (text placement in `ArtYaniv`, Hebrew in `ArtAlias`), press scale, the status dot colour on night, TalkBack order.
