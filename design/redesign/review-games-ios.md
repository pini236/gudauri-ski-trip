# Design review: the iPhone games (games page, Yaniv, אליאס)

Reviewer: design reviewer session (Opus, read only on app code), 8.12.2026.
Shots: `ios.yml` run 48184879719 (`shots=games-review`, `main` `de0911df`), artifact `ios-screenshots` (30 shots, 1206x2622, list `app/ios/qa/shots/games-review.txt`). Numbers below are the shot names without the `gr-` prefix.
Judged against: `design/redesign/review-games-android-2.md`, `design/games-explain/assets/` stills (`s-ball-mid`, `s-fh-word`, `s-review`), `design/games-yaniv/`, `tools/fixtures/games-page-tiles.json`, `PORT-IOS.md`, `PORT-IOS-2.md`.
Known gaps, not judged: everything in `PORT-IOS-REMAINING.md` (Yaniv motion, some haptics, the Yaniv saved-game card, the 3-2-1 count-in, the separate last-word screen, fixed Rubik sizes at AX2).
Not seen: motion, sound, haptics, a real device, VoiceOver, the cloth rise, a games page with history (continue card, `משחק באמצע`), a pause screen, the real-cards board.

## Verdicts

| Screen group | Shots | Verdict | In one line |
|---|---|---|---|
| Games page, he and en, day and night | games-* | **GO with one should-fix** | Order matches the fixture (merge, Yaniv, אליאס, then the rest; RTL right to left), `חדש` on Yaniv and אליאס, one never-played text `עוד לא שיחקת` on all seven (P2 not repeated), English hides אליאס, wide tail. The merge card's text runs into its picture. |
| Yaniv setup | yaniv-setup-* | **GO with should-fix** | Back at the start side, rules at the end side, outline stamp, mode switch, chips 2 to 6, seat rows with pencils, the `שמות` row, cream `לחלק`. No cloth (flat navy), dark status bar in day. |
| Yaniv table | yaniv-table-* | **GO with two should-fix** | Wheels one number per seat, me first with the cream `אני`, leader star, deck without a count, throw frame behind the pile with no dash over a face (Y-T1 not repeated), corner indices readable. No cloth; the bots' fans do not sit under their seats. |
| Yaniv reveal, Assaf, round wheels | yaniv-wheels-*, yaniv-reveal-* | **GO** | Opaque panel, solid rows, `אסף!` stamp with the Assafer's chip, red frame on the caller, `+33` in red, dimmed rows above the call, wheels grid 3 plus 1 with me first. |
| Yaniv end | yaniv-end-* | **GO with a nit** | Translucent as decided; `יצאת מהמשחק`, winner line, my wheel greyed with `בחוץ`. |
| אליאס setup (both modes) | explain-setup-* | **GO** | Cloth with hems, stamp, `seg`, packs on and off now tell apart (E-N3 fixed), no subtitle. |
| אליאס stamp card and ready | explain-ready, explain-clock (pre) | **GO with a nit** | Stations and summit at the row ends, one drum per team, no leading zeros. |
| אליאס snowball clock | explain-clock-* | **GO with should-fix** | No seconds number, ball on the slope with trees, team chip, counts chip, big orange `נכון`, small skip. The word is in a light text face, not the game face. |
| אליאס forehead | explain-forehead-* | **GO with should-fix (first look)** | Drawn rotated, both bars on the long edge. The word is small and light for reading at arm's length. |
| אליאס review, pick, end | explain-words, explain-pick, explain-end | **GO with nits** | Paper list with marks, `−1`, the star for the last word, total and `לאשר`; `מי ניחש?`; `כתומים ניצחו` with full stamp cards. |
| Text size AX2 | *-ax2 | **not judged** | Every AX2 shot is identical to its normal-size twin, including the games page, which the fixture says goes to one column above 1.3. Either the qa flag does not reach these screens or they ignore Dynamic Type. |

## Findings

Severity: **blocker** = before a store build; **should-fix** = before the store build unless Pini waives it; **nit** = when convenient. **No blockers.**

### Games page
- **IP1 should-fix (games-en-day, games-he-ax2).** On the merge card the title and subtitle start on the picture's edge: the `S` of `Snowball Merge`, `Fr` of `From`, and the `א` of `איחוד` sit on the dark navy picture, so in light mode dark letters vanish into it. Fix: start the text column after the picture with the card's padding (as Android).
- **IP2 nit (games-en-*).** The English merge subtitle is cut (`King of K…`). Allow two lines or a shorter string.
- **IP3 not judged (DevOps or builder).** AX2 shows two columns at normal size (see the table). Check that `text=ax2` reaches the games routes; if it does, the page must follow Dynamic Type and the fixture's one-column rule.

### Every game screen
- **IC1 should-fix (all `day` shots except clock and forehead).** The status bar is dark on the navy game screens in day mode (time and icons almost invisible): Yaniv setup, table, reveal, end, אליאס setup, review, end, and all AX2 day shots. Night is right, and so are the clock and forehead. Android fixed this (C1). Fix: the light status bar must hold for every risen game screen whatever the system theme (`GameChrome` root, manager change in part 2); check on a device.

### Yaniv
- **IY1 should-fix (yaniv-setup-*, yaniv-table-*).** No cloth: setup and table are a flat navy gradient (even at full contrast). Android has the printed cloth with zigzag hems and lamp rings, and אליאס on iPhone already has its cloth. Fix: the Yaniv cloth behind setup and table, from the family kit.
- **IY2 should-fix (yaniv-table-*).** The three bots' fans are spaced evenly in thirds, not under their own wheels (he: fans at x 88, 252, 416 against wheels at 68, 190, 313), so it is unclear whose `5 קלפים` is whose. Android puts the name chip over each fan. Fix: anchor each fan under its seat's wheel (or put the name on the fan).
- **IY3 nit (yaniv-table-*).** `התור שלך` under the pile; Android has the `תורך` chip over the hand. One key and one place on both.
- **IY4 nit (yaniv-end-*).** The translucent end panel shows the hand and pile right under `יציאה` and behind the wheels; the exit control's faint fill does not separate it. Fix: give `יציאה` the solid `ctl` fill, or dim the table a step more.

### אליאס
- **IE1 should-fix (explain-clock-*, explain-pick, explain-forehead-*).** The word on the card is in a light text face; the stills (`s-ball-mid`, `s-fh-word`) and Android use the heavy game face. On the forehead it is also small: about a third of the card's length, where the still fills the card. Fix: the word in the game face (Suez One or Rubik Black, as Android), and on the forehead as large as the card allows.
- **IE2 nit (explain-ready, explain-words, explain-end).** The headings `תור: כתומים`, `סיכום הסיבוב`, `כתומים ניצחו` are in the light text face too; Android and the stills use the game face.
- **IE3 nit (explain-forehead-*).** The system status bar is drawn across the rotated screen; hide it in forehead mode. The labels `נכון` and `דילוג` on the bars are tiny for their size.
- **IE4 nit (explain-clock-*).** Skip reads `דילוג` with no arrow (the still: `דלג −1` with the skip arrow; here the round has free skips, so no `−1` is right). Same as Android E-N2.
- **IE5 nit (explain-pick).** `אף אחד` is ink-black on the navy cloth; use the dark `ctl` fill with its hairline, as `חזרה למשחקים` (same as Android E-N4).
- **IE6 nit (explain-setup-*).** `מתחילים` sits on the cloth's bottom hem; lift it above the hem.

## Differences from Android that are not iPhone conventions
IY1 (no Yaniv cloth), IY2 (fans without names), IY3 (turn text and place), IE1 and IE2 (fonts), IC1 (status bar in day). The rest (the `×` close, sheet styles) are iPhone conventions or the same as Android.

## What Pini should look at on his iPhone first
1. Any game in light mode: is the status bar readable (IC1)?
2. אליאס on the forehead: can the others read the word at arm's length (IE1)?
3. A Yaniv round: whose fan is whose (IY2), and the table without cloth (IY1).
4. Large text in the system settings: does the games page go to one column (IP3)?

No app code changed by this review.
