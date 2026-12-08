# Games page, seven games: builder notes (draft until Pini approves)

Canvas https://claude.ai/artifact/YNE5drsF8igwHKjGpsR3Kv , source `design/games-page/`. Design only; nothing built.

## Rules
- Games in the list: descent, school, fresh snow, merge, snowball, yaniv, alias (alias only when the language is Hebrew). Order: by last played; no history: merge first (the card), then yaniv, alias, then the rest in today's order.
- Layout: last-played card (140 high) plus a two-column grid, gap 10. An odd tail (en, ru, ka: card plus 5) makes the last tile a full-width row (88 high, picture 128 wide). From font scale 1.3 (Android) or accessibility sizes (iPhone): one column, every tile a row (104 wide picture).
- Tile: picture 96 high (card: 150 wide, 140 high; row: 128 or 104 wide), name 15/700, one status line 12: `משחק באמצע` (dark amber, a dot), the last result, or `לא שוחק` (existing string). The card keeps its kicker (`המשחק האחרון` or `מתחילים כאן`) and chip (`ממשיכים` for a game in progress, otherwise `לשחק`).
- Stamp `חדש` (Suez One 13, cream with ink, tilted 5 degrees, at the end-top corner of the picture) until the first play of that game; stored on the phone beside `games_page.last_played`. A bitmap per language, no live font.
- Pictures: `ArtYaniv` and `ArtAlias` in `design/games-page/project/`: one vector drawing each, text converted to paths, exported per platform (image at 1x to 3x is the cheapest). The viewBox is 140x100 and the safe area is x 20 to 120, y 12 to 88.
- Accessibility: a tile is one item: name, then status ("יניב, משחק באמצע", "אליאס, חדש"); pictures are not read; press shrinks the tile to 98 percent, no other motion.
- Opening a game: a front screen on the game's own cloth (E1 to E5): back at the start side, the stamp title, a mode switch, the game's setup, one primary button. With a game in progress: E3 first (`ממשיכים`, `משחק חדש`). The last mode is remembered. The cloth rises over the page; reduced motion: a cross-fade.
- Strings (new keys, all four languages except alias): game names, `חדש`, `משחק באמצע`, the mode switch labels, `ממשיכים`/`משחק חדש`, the status for a last result. Hebrew written natively, short.
- Site: two signs in `site/index.html` (`#gamesPage`) in the same shape; Yaniv `#B32C1B` with white text, אליאס `#F7EFD9` with ink; count line becomes 7 (6 in other languages).

## Doc lines to change after approval (not done here)
- `docs/PARITY.md` section 28: the first row (the other four becomes the other six, five in en, ru, ka; default order), new rows: Yaniv and אליאס tiles and states; אליאס hidden outside Hebrew and the wide tail tile. Section 27: a row for the front screen with a mode switch. אליאס has no section yet: add one when builders start.
- `design/handoff/2026-11-26-redesign-ux-pass/part-6-games.md`: the grid text above.
- `docs/handoff/2026-12-03-games-yaniv-design/`: setup screen (mode switch replaces the real-cards link; rules to the corner control).
- `docs/handoff/2026-12-03-games-explain-design/`: remove the clock row and the other two clocks (decision 99); the evening hub is not built (decision 98).
