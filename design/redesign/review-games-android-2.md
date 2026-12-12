# Design review 2: the new games on Android (games page, Yaniv, אליאס)

Reviewer: design reviewer session (read only on app code), second pass after the first review (`design/redesign/review-games-android.md`, branch `claude/review-games-android`, run 48036863213).
Shots: `android-qa` part `gamesreview`, run 48106982328, artifact 16191060838 (47 shots; game screens 1080x2400 at 420 dpi; the tile pages at 945 and 1260 px wide for 360 and 480 dp). Code: `main` `c669cb3a`, preview 0.1.1298.
Judged against: `design/games-page/project/` (P1 to P6, T1, E1 to E5, N1), `design/games-yaniv/` (design language, score README), `design/games-explain/assets/` stills (`s-ball-mid.jpg`), `docs/handoff/2026-12-08-games-page-and-score/` (`DECIDED.md`, `PAGE-HANDOFF.md`), decisions 96 to 108.
Not seen: motion, sound, haptics, a real phone, the `חדש` stamp (see P3), the top half of the Yaniv setup under a system dialog (see Y-S1).

## Verdicts

| Screen group | Shots | Verdict | In one line |
|---|---|---|---|
| Games page, 360 and 480 dp, day and night, fresh and continue | 32 to 47 | **GO with two should-fix** | G-16 seam is gone, tiles and the continue card read well at both widths; the `משחק באמצע` amber fails contrast on the day tile, and "never played" has two different texts on one page. |
| Yaniv setup (E1, N1) | 05 | **GO (partial view)** | Corner controls, outline stamp, mode switch, player chips 2 to 6, seat rows with pencils and the `שמות` row are all there; the middle of the screen is hidden by an emulator dialog, so the seat names and the name-set row need one re-shot. |
| Yaniv table and wheels | 06, 07, 10, 12, 13, 17 | **GO with one should-fix** | Wheels read as one number per seat, me first with the cream `אני`, leader star only when someone leads, red in the last 50, `תורך` chip, name chips over fanned backs, hand total box, cloth with zigzag borders and lamp rings. The throw frame's dashed edge crosses the faces of the pile cards. |
| Yaniv thrown group (G-18) | 12, 13 | **GO** | Every corner index of a 4-card group is visible; the dimmed middle of a run on offer reads. |
| Yaniv deck count badge (G-17) | 06, 10, 13, 17 | reads well | A dark disc with white numerals on the deck's corner, clearly the deck's own count. Keep or remove is Pini's open question; not judged here. |
| Yaniv pause and round table | 08, 11 | **GO** | The round table is now the wheels in a grid with places, me first, the leader starred, the red seat in its frame. |
| Yaniv reveal (G-19) and Assaf | 14 to 22 | **GO** | Opaque panel, solid rows, nothing shows through; caller and `אסף!` badges, the red frame on the Assafed caller, `+37` in red, the cream `עוד סיבוב`. |
| אליאס setup (E4) | 23 | **GO** | Now in the family: cloth, outline stamp, `seg`, chips, `btnc`; labels and order as E4; no subtitle. |
| אליאס stamp card | 24 | **GO** | Stations and summit at the row ends, one drum window per team in the team frame, team shapes. |
| אליאס snowball clock | 25, 26, 28 | **GO with nits** | No seconds number, one big team-coloured `נכון`, a small skip, team chip, counts chip, trees, streak and card stack. |
| אליאס forehead (E5) | 27 | **GO (first look)** | Drawn rotated, huge word, `נכון` and skip bars on the long edges, the slope along the side. |
| אליאס review, pick, end | 29, 30, 31 | **GO** | Paper list with marks, the last-word question, total and `לאשר`; `מי ניחש?`; `כתומים ניצחו` (plural, fixed) with the two full stamp cards and wheels. |

Fixed since review 1 and confirmed in the shots: C1 (light status bar on every game screen), C2 and C3 (אליאס on the family components, Rubik and Suez One), C4 (one icon back control), Y1 to Y4, W1 to W3, W5 to W7, W9, R1, A1 to A3, S1 to S4, K1 to K5 (K4 partly, see E-N2), G-16 to G-19.

## Findings

Severity as in review 1: **blocker** = before a store build; **should-fix** = before the store build unless Pini waives it; **nit** = when convenient.

### Games page (shots 32 to 47)

- **P1 should-fix (day only).** `משחק באמצע` in amber (`#B8741A`) on the light day tile measures 2.9:1 (night 4.6:1, fine). The status line is 12 sp, so it needs 4.5:1. Fix: a darker amber in the light theme only, about `#8A5600` (about 5:1 on the day tile), the dot may keep today's amber. File hint: the status colour in `redesign/LiveGames.kt`.
- **P2 should-fix.** The same state has two texts on one page: Yaniv and אליאס say `לא שוחק` (`app.games_fresh_meta`), the five older games say `עוד לא שיחקת` (`app.cabin_not_played`). The fixture note says one line for all seven tiles. Fix: one key on all seven tiles. Recommendation for the Hebrew: `עוד לא שיחקת` (the line the page already shows five times, and the more natural one); if Pini prefers `לא שוחק`, the five older tiles move to it. File hint: `redesign/LiveGames.kt` and `GamesTiles` rule; one value in `i18n/strings.json`.
- **P3 not judged (DevOps).** The `חדש` stamp never appears: the run plays Yaniv and אליאס before it shoots the page, so the stamp is already gone. Fix in `gamesreview`: shoot the fresh page first (or clear the games-page store before it), then the games.
- Good: the picture-to-card seam is clean on every tile in both themes (G-16); the order with no history is merge, Yaniv, אליאס, then the rest; the continue card (`המשחק האחרון`, `ממשיכים`) reads; at 480 dp the grid keeps its proportions.

### Yaniv setup (shot 05)

- **Y-S1 re-shot (DevOps).** A system dialog (`Pixel Launcher isn't responding`) covers the middle of the screen (the summary log also notes it). Fix in `app/android/qa/run.sh`: dismiss the dialog (or wait for it) before shooting `gr-yaniv-setup`, and shoot once more.
- What is visible is right: back at the start side and the rules control at the end side, the outline stamp, `מול הטלפון` / `קלפים אמיתיים`, chips 2 to 6, seat rows with a pencil, the `שמות` row with the chosen set, the cream `לחלק`.

### Yaniv table (shots 06, 07, 10, 12, 13, 17, 21)

- **Y-T1 should-fix (shots 06, 13).** The dashed throw frame is drawn over the pile, so its top edge runs across the faces of the top cards just under the corner index (the joker in 06, the four queens in 13), and the frame sits half a card below the pile. On the faces the dashes read as a scratch on the cards. Fix: keep the frame where the lifted group lands, but draw it under the card layer (behind the pile) or make it the full outline around the pile plus the landing offset, so no dash crosses a card face. File hint: the frame in the table-centre block of `games/yaniv/ui/YanivTable.kt` and `TableGeo` in `CardGeometry.kt`. Check on the phone while the hand is lifted.
- **Y-T2 nit, check on the phone (shots 10, 21).** Right after a deal, one or two of my own cards show their back, and the hand total already counts them (21: visible 3, 5, 7, 8 and a total of 33; in 22 the back turns out to be the J). Most likely the deal's flip caught mid-way. If the cards turn within the deal, fine; if the total runs ahead of the flip, update it when each card turns face up.
- **Y-T3 nit (shot 12).** After a throw, the previous group stays half visible under the new one at a tilt (kings under the hearts run). Readable, a little busy; a slightly larger vertical step between the last group and the one under it would calm it.
- Good: wheels (`47`, `133`, `12`, `168`, `48`) read as numbers, red only for `168` and `164`, the knocked-out `202` dimmed, round changes under the windows after the reveal (`+42`, `0` in amber for me), the leader star only on the leader, `תורך` over the hand.

### Yaniv reveal and Assaf (shots 14 to 22)

- **Y-R1 nit.** In every row the sum and the change are the same number (`31` and `+31`) except for the caller and an Assaf. The chip alone would do for the others; keep both only where they differ. Board decision for the designer, not a builder fix.
- **Y-R2 nit.** The reveal panel is a flat dark navy with a soft glow; the cloth is gone for these seconds. Acceptable as "the table is cleared"; the cloth pattern at low contrast would keep it in the game's world.
- Good: text on the rows passes (grey names and sums 4.5:1), the rows are opaque, the hand under the panel is hidden.

### אליאס (shots 23 to 31)

- **E-N1 nit (shots 25, 26).** At 0 the card stack beside the skip is an empty outlined box with no streak text: it reads as a stray empty element. Fix: show the stack only from the first `נכון`.
- **E-N2 nit (`s-ball-mid.jpg`).** The skip reads `דילוג −1` with no icon; the still has `דלג −1` with the skip arrow. The ball is about 22 dp against about 30 dp in the still. Follow the still for both.
- **E-N3 nit (shot 23).** All five packs are cream, so selected and off cannot be told apart in this shot (likely all on). Same note as A4 in review 1: an off pack must look like the off chips.
- **E-N4 nit (shot 30).** The `אף אחד` button is ink-black on the navy cloth: the button shape almost disappears. Use the dark `ctl` fill with its hairline border, as `חזרה למשחקים` on the end screen.

## What Pini should look at on his phone first

1. **Yaniv, a whole round against the phone:** the wheels turning (and the Assaf knocks), the throw frame while cards are lifted (Y-T1), and whether my cards flip face up right after the deal (Y-T2).
2. **The reveal and `אסף!`:** the panel fading in over the table and out after `עוד סיבוב`.
3. **אליאס on the forehead:** whether the word reads to the others and the tilt answers reliably (only the emulator has seen it).
4. **אליאס snowball clock:** whether the ball alone is a clear enough clock, and the size of `נכון` in a fast round.
5. **The games page in light mode:** the amber `משחק באמצע` (P1) and the two "never played" texts (P2).

No app code changed by this review.
