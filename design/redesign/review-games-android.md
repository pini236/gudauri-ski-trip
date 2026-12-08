# Design review: the new games on Android (games page, Yaniv, אליאס)

Reviewer: design reviewer session (read only on app code). Shots: `android-qa` part `gamesreview`, run 48036863213, artifact 16157158937 (12 shots, emulator 1080x2400, 420 dpi). Code: `main` at the time of the run (P-A, Y-A, E-A merged; P2-A on Fable is changing the same screens now, so every finding is written so the builder can fold it in).
Sources: `docs/handoff/2026-12-08-games-page-and-score/DECIDED.md` and `PAGE-HANDOFF.md`, boards `design/games-page/project/` (P1 to P6, T1, E1 to E5, N1, `g.css`), `design/games-yaniv/DESIGN-LANGUAGE.md`, `design/games-yaniv/score/README.md` and stills (`play-5.jpg`), `design/games-explain/progress/` stills, `design/games-explain/assets/s-ball-mid.jpg` (the snowball clock still), `docs/handoff/2026-12-03-games-explain-design/HANDOFF.md`.
Not seen: the אליאס forehead screen (needs a qa hook), any motion, sound or haptic, a real phone, a mid-game Yaniv score (the run never left 0-0-0).

## Verdicts

| Screen | Shots | Verdict | In one line |
|---|---|---|---|
| Games page (P1 to P6, T1) | 01 to 04 | **cannot judge (not shot)** | The four shots show the OLD signpost page with five games: the debug build shows the new `GamesPage` only after a `qa.redesign` command (`RedesignQa.asked`, `redesign/Redesign.kt:240`), and the scene never sends one. A QA scene fix, not a builder fix (G1). |
| Yaniv setup (E1, N1) | 05 | **NO-GO** | Mode switch and editable-name rows are there and read well; but no family controls (rules corner control, icon back), the name sets are a scrolling chip row instead of the `שמות` row and picker, a rules summary line the boards removed, no pencil, seat names greyed like hints. |
| Yaniv table and wheels | 06, 07 | **NO-GO** | The wheels are drawn as three separate digit cells spread across a wide box, so `133` will read as three objects (the flaw the wheels were chosen to fix); the strip is in the wrong order (me last, no cream `אני` label); court cards and the cloth are off the design language; no turn sign. |
| Yaniv round table | 08 | **NO-GO (should-fix level)** | A plain list with `Σ 0`; the board's full view (the same wheels in a grid, with place) is not used. |
| אליאס setup (E4) | 09 | **NO-GO** | Built without the family's components: no cloth, no stamp title, square boxes instead of the `seg` and chips, red primary button, the app's heading font, an explanatory subtitle, labels differ from E4. |
| אליאס stamp card | 10 | **NO-GO** | Station and summit marks are at the start of each row (right) instead of the end (left); the number is two separate boxes, not one drum window; no cloth, square cards. |
| אליאס snowball clock | 11, 12 | **NO-GO** | A big seconds number the design forbids (`It never needs a number`); `נכון` and `דילוג` the same size side by side (the design has one huge team-coloured `נכון` and a small `דלג −1`); no team chip, no counts, no streak, no trees on the slope; flat word card in the wrong font. |
| אליאס forehead (E5) | none | not shot | Needs a qa hook (DevOps). |

Common to every game screen: the status bar icons are dark on the dark cloth (Yaniv 1.2:1, אליאס 1.6:1): invisible (C1).

## Findings

Severity: **blocker** = must change before a store build; **should-fix** = before the store build unless Pini waives it; **nit** = when convenient.

### Common

- **C1 should-fix (all game screens).** Status bar icons and clock are dark on the dark cloth (measured 1.2:1 on Yaniv, 1.6:1 on אליאס; shots 05 to 12). Fix: light status bar icons while a game screen is on top (`WindowInsetsControllerCompat.isAppearanceLightStatusBars = false`), restore on exit.
- **C2 should-fix (all אליאס screens; Yaniv partly).** The family components are built once and shared (explain `HANDOFF.md` line 11: cloth, lamp, stamp, button, control, sheet). אליאס reuses none of them: plain gradient instead of the cloth, text heading instead of the stamp title, square boxes instead of `seg` and chips, a text link back. Fix: the אליאס screens take Yaniv's cloth (dots, borders, lamp ring), the stamp title, the `ctl` 48 dp controls (back at the start side, rules or settings at the end side), `seg`, chips and `btnc`, exactly as `design/games-page/project/g.css` lines 62 to 86.
- **C3 should-fix.** Fonts: the games use Rubik (text, numbers) and Suez One (stamps), decision 99 and `DECIDED.md` 5. אליאס shows the app's condensed heading font (Karantina) in the title, team names, the turn line, the seconds number and the word itself (09 to 12). Fix: Rubik 800 or 900 for the word and team names, Suez One for the title stamp.
- **C4 nit.** Back control differs between the two games (Yaniv a `חזרה` pill, אליאס `חזרה למשחקים` with an arrow). Board: one 48 dp icon control at the start side, label for the screen reader only.

### Games page

- **G1 blocker for the review (DevOps, `app/android/qa/run.sh`, `gamesreview`).** Send a `qa.redesign` command before `qa.tab games` (any value sets `RedesignQa.asked`; e.g. `--es qa.redesign open`), then re-shoot 01 to 04. As it stands the font-scale pair is also meaningless: the old page has no 1.3 layout (the one-column P6 rule). Also add the forehead hook (E5) and a Yaniv state with real scores (for example the fixed test: 47, 133, 12, 168, 48, limit 200) so the wheels can be judged with numbers.
- **G2 note.** The old signpost page (five games, no Yaniv or אליאס) is still what a debug build shows without the flag; that is expected, but a store build must never reach it. Worth one check on the store flavour run.

### Yaniv setup (shot 05, boards E1, N1)

- **Y1 should-fix (E1).** No corner controls: the board has the back control at the start side and `חוקי השולחן` at the end side (`ctl a`, `ctl b`). The rules summary row `5 · יניב מ־7 · אסף עולה 30 · עד 200` is not on E1 (`PAGE-HANDOFF.md`: the table limit moves to the rules control). Fix: remove the row, add the corner rules control that opens the rules sheet. If a summary stays anywhere, `5` alone does not read: `5 קלפים`.
- **Y2 should-fix (N1).** The name sets are a horizontally scrolling chip row (`הרכבלים של גודאורי`, `שמות ישראליים`, `שמות גאורגיים` cut at the edge). The board: one row `שמות` with the chosen set (`שמות ישראליים`) that opens the picker sheet of six sets. A cut chip at the screen edge also breaks "no sideways scroll" in spirit. Fix: one row plus the N1 sheet.
- **Y3 should-fix (N1).** Seat names look like empty-field hints (grey, 3.9:1) and there is no pencil, so it is not clear they are names, nor that they can be typed. Fix: names in full cream, a pencil at the end of each row, the field style of N1 (`.fld`) only while editing.
- **Y4 nit (E1).** Players: a −/3/+ stepper where E1 has chips 2 to 6 under `כמה שחקנים`. Chips show the range at once and are one tap; prefer the board.
- **Y5 nit (E1).** Title: a filled cream card with red ink; E1's stamp is cream ink on the cloth (`stampT`: outline, double inner frame, tilted −4°). Primary `לחלק`: orange-red with cream text (3.5:1, passes only as large text); E1's `btnc` is cream with ink. Follow the board, or ask the designer if the red is intended.
- **Good:** the mode switch reads `מול הטלפון` / `קלפים אמיתיים` exactly as decided; seat shapes and colours (circle, triangle, square) are there; 44 dp targets everywhere (a11y scan: 0 under 44 dp).

### Yaniv table and wheels (shots 06, 07; score README, `play-5.jpg`)

- **W1 blocker (score README, "the plates stand apart, so 133 reads as three objects").** Each window spreads its three numerals far apart in a 280 px wide box (`0   0   0`). Fix: the numerals sit tight as one number (`047`), the window as wide as three numerals plus a small margin (in `play-5.jpg` five windows fit the row), with the paper drum shade at top and bottom (one vertical gradient) so it reads as wheels. Keep the pale leading zeros (they are right).
- **W2 should-fix (README "me first", "mine is a cream label").** The strip runs איתי, נועה, אני from the right: me last. Fix: me first (the right end in Hebrew), the `אני` label as a cream chip with ink. Order the rounds sheet the same way.
- **W3 should-fix.** Every window has the leader star and amber frame at 0-0-0 (ties share it, which is the rule, but at the deal nobody leads). Fix: no leader mark until someone has points; then the rule as written.
- **W4 should-fix (`DESIGN-LANGUAGE.md` line 61).** Court cards: the lower half is light grey with the suit in ink; the language says a field of the suit's ink with the suit in paper colour (`play-5.jpg`, the K of diamonds). Fix the court face; the J, Q, K diamonds in the corner are right.
- **W5 should-fix.** No sign of whose turn it is (nothing changed in 4 s between 06 and 07, so it is my turn, but the screen does not say so). Fix: the `תורך` chip of `play-5.jpg` over the hand (and the opponent's window or name chip lit on their turn).
- **W6 should-fix.** The cloth is only the dot pattern: no zigzag borders, no lamp, no centre ring (`play-5.jpg`, `look-ink-on-cloth.jpg`). The middle of the table is a flat empty field.
- **W7 should-fix.** The hand total `31` floats in grey (4.6:1) far from the hand; the design has it in an outlined box in cream, next to the sort control. Fix: the box and cream numerals.
- **W8 nit.** Opponents: a flat strip of five overlapping backs under a lone shape. Design: fanned, tilted backs with the medallion, and a name chip (shape and name) above each opponent, which also ties the strip to the seats (the README accepts that the strip is not above the hands; the chips are what tie them).
- **W9 nit.** The deck count is printed on the back (`38`); design puts it under the deck in small grey. `הפסקה`, `טבלת הסיבובים` and `עד 200` take a full row above the strip; design: the strip at the top and one pause icon control at its end, the round table inside the pause sheet. The sort control can stay as text (`מיון לפי מספר` reads fine) or be the icon.
- **W10 nit.** The `✷` before each name: in the design the star sits on the window's corner and only on the leader.
- **Not judged:** the turning, clicks, Assaf knocks, landing, the line to the limit with real points (needs G1's scored state).

### Yaniv round table (shot 08)

- **R1 should-fix (score README, "Full").** The sheet lists names and `Σ 0` in plain text. Design: the same wheels in a grid (2 or 3 columns), a place number at the head, the round's change under each window. The sheet itself (deep cloth, hairline top, radius 24) is right.
- **R2 nit.** Column order follows W2 (me first).

### אליאס setup (shot 09, board E4)

- **A1 should-fix (C2, C3).** Cloth, stamp title, `seg` mode switch, chips, `btnc`: see C2. The mode switch is two separate square boxes; the chips are squares with sharp corners.
- **A2 should-fix (CLAUDE.md, "no explanatory lines").** Remove the subtitle `מסבירים מילים בקבוצות`; E4 has none.
- **A3 should-fix (E4 wording and order).** Labels differ from the board: `מעבירים את הטלפון` → `מעבירים טלפון`; `שניות בסיבוב` → `שעון, בשניות`; `מילים לניצחון` 15/30/45 → `עד הפסגה` with `קצר · 15`, `רגיל · 30`, `ארוך · 45`; `דילוג`: `מוריד נקודה` / `בחינם` / `שלושה בחינם` → `−1` / `3 חופשיים` / `חופשי`. Order on E4: teams, packs, clock, skip, summit. The board's words are shorter and match the snowball and summit language of the game.
- **A4 should-fix.** All five packs are cream, so selected and not selected cannot be told apart in this shot (if all are on, fine; but an off pack must look like the off number chips, and a selected chip needs a second cue besides fill, as `seg span.on` has weight 800 and a shadow).
- **A5 nit.** The primary `מתחילים` is red with cream text (4.6:1, passes); E4's `btnc` is cream with ink. Follow the board unless the designer chose red for אליאס.

### אליאס stamp card (shot 10; `design/games-explain/progress/` stills)

- **S1 blocker (progress README line 16: "every row ends at a station or at the summit").** The dashed station boxes and the summit triangle are the first box of each row (right side in Hebrew), so the card says the first station is the first word. Fix: the rows fill from the right and the marked box is the last box of each row (left), as in `before.jpg`.
- **S2 should-fix (score README, אליאס).** The number is two separate framed boxes; design: one drum window (`02`) in the team's colour frame, beside the team name and shape, at the start side (right), as in `before.jpg`.
- **S3 should-fix.** Station boxes show a filled dot; design shows a small ring. Cards are square-cornered; design radius about 24 with a soft lower edge. No cloth (C2).
- **S4 nit.** `תור: קבוצה אדומה` in the heading font: fine as a line, but in Rubik (C3) and with the team's shape, so it is not colour alone.

### אליאס snowball clock (shots 11, 12; `s-ball-mid.jpg`)

- **K1 blocker (`design/games-explain/DESIGN-LANGUAGE.md` line 25: the clock "never needs a number").** A large seconds countdown (`57`, `49`) beside a red dot. Fix: no number; the snowball's place on the slope is the clock (amber only in the last five seconds, K7). Keep a number for the screen reader only.
- **K2 blocker (`s-ball-mid.jpg`).** `נכון` and `דילוג` are equal halves at the bottom. The design: `נכון` is one huge team-coloured button (about the lower third, check icon plus word) and `דלג −1` a small secondary control above it. In a fast party game the right answer must be the biggest target; equal buttons invite wrong taps. Also `דילוג` is dark text on grey at 3.2:1.
- **K3 should-fix.** The top row: design has the pause icon control, a team chip (shape and name) and a counts chip (`5 ✓ 1 ↷`); built has a `הפסקה` box and a red dot. The team must be shown with its shape, not colour alone.
- **K4 should-fix.** The slope: design has trees as gates and the rolled part of the line textured; built is a bare dashed line. The ball is small (about 17 dp) for the only clock; match the still (about 22 dp, growing as it rolls, per the clock's own rule).
- **K5 should-fix.** The word card: design is tilted paper with rounded corners, an inner frame and a soft shadow, word in heavy Rubik on up to two lines; built is a flat rectangle filling most of the screen in the condensed heading font (C3). The streak line (`4 ברצף`) and the small card stack are missing.
- **Not judged:** the last five seconds (amber), the end of the round, the stamp moment after the round, sounds.

## Top five for the builder (P2-A) and DevOps

1. **G1 (DevOps):** `gamesreview` must open the redesign (`qa.redesign`) before shooting the games page, add the forehead hook and a scored Yaniv state; then a re-shoot.
2. **W1 + W2:** the wheels as one tight drum number per seat, me first with the cream `אני` label.
3. **K1 + K2:** the snowball clock without a seconds number, and one big team-coloured `נכון` with a small `דלג −1`.
4. **S1:** station and summit marks at the end of each row.
5. **C1 + C2/C3:** light status bar on the cloth, and אליאס built from the family components (cloth, stamp, `ctl`, `seg`, `btnc`, Rubik and Suez One).

No app code changed by this review.
