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
- Site: not designed and not changed (Pini, decision 102); apps only, Android and iPhone.

## Doc lines to change after approval (not done here)
- `docs/PARITY.md` section 28: the first row (the other four becomes the other six, five in en, ru, ka; default order), new rows: Yaniv and אליאס tiles and states; אליאס hidden outside Hebrew and the wide tail tile. Section 27: a row for the front screen with a mode switch. אליאס has no section yet: add one when builders start.
- `design/handoff/2026-11-26-redesign-ux-pass/part-6-games.md`: the grid text above.
- `docs/handoff/2026-12-03-games-yaniv-design/`: setup screen (mode switch replaces the real-cards link; rules to the corner control).
- `docs/handoff/2026-12-03-games-explain-design/`: remove the clock row and the other two clocks (decision 99); the evening hub is not built (decision 98).

## Names and the mode label of Yaniv (NAMES.md; draft until Pini approves)
- `docs/handoff/2026-12-03-games-yaniv-design/DESIGN.md`, setup and seats: the mode switch reads `מול הטלפון` / `קלפים אמיתיים` (not `מול הרכבלים`); both modes show "how many players" and the seats as rows with an editable name (pencil, one line, 14 characters, an empty name restores the set's name or `שחקן N`); the table limit (200 or 100) moves to the rules control; a row `שמות` opens the picker of five sets (`N1`).
- `.../CONTENT.md`, the names: the lift names stop being the default; they become one set, `הרכבלים של גודאורי`. New sets per language (Hebrew: Israeli names; English: everyday names; Russian and Georgian: drafts, unread). The default is the first set in the app's language. No names of the group or the friends in any set (decision 55). Typed names stay on the phone, are not sent and not in measurement events.
- Seats keep colour and shape in every place (hand, score wheels, reveal, end, screen reader: name, shape and colour). Narrow seats (the six-seat score wheels, about 54 pt) cut a long name with dots; the full name shows where there is room.
- Entry boards `E1`, `E2`, `E3` of `design/games-page/` replace the earlier versions that said `נגד המעליות`.

## Final list of changes to the Yaniv and אליאס handoffs (8.12.2026, decisions 98 to 104)
**Yaniv (`docs/handoff/2026-12-03-games-yaniv-design/`)**
- `DESIGN.md`, setup and seats: the entry is the front screen on the cloth with the mode switch `מול הטלפון` / `קלפים אמיתיים` (the real-cards link is gone); both modes share one structure (how many players, then the seats as editable rows, pencil, one line, 14 characters, an empty name restores the set's name or `שחקן N`); the table limit moves to the rules control; a row opens the picker of six name sets; the seat "me" is editable; a game in progress shows E3 first. Boards `E1`, `E2`, `E3`, `N1`.
- `CONTENT.md`, names: the lift names stop being the default and become one set (`הרכבלים של גודאורי`); sets per language (Hebrew: Israeli names; English: everyday names; Russian and Georgian: unread drafts), Georgian, ski nicknames, biblical (replaces `שמות משלי`), Chinese-style bots; the last typed names are remembered quietly. No names of the group or friends (decision 55); typed names stay on the phone, not sent, not measured.
- The score display and the Yaniv card face follow the score session (number wheels).
**אליאס (`docs/handoff/2026-12-03-games-explain-design/`)**
- Setup: the clock row and the other two clocks go (snowball only, decision 99); the front screen with the mode switch (pass the phone / on the forehead, last mode remembered), boards `E4`, `E5`; the hub `הערב` is not built (decision 98).
- Hebrew only, hidden in en, ru and ka; its tile on the games page is the real red game's picture (full bleed, snow, status only, `חדש` stamp) with the drawn red tile as a fallback (`T1` section 4).
**Games page (`design/handoff/2026-11-26-redesign-ux-pass/part-6-games.md` and `docs/PARITY.md` section 28)**: see the sections above; apps only (decision 102).
