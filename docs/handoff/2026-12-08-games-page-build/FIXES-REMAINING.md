# Android games fixes: what is done and what remains (Y-FIX-A, 8.12.2026)

Brief: `TRANSITION-AND-FIXES.md`. Branch `claude/games-fix-yaniv-android` (from P2-A `eb8bcbd`, `main` merged). The session stopped at the project's ~200K-token line (CLAUDE.md rule 12) after items 1 and 2; items 3 and 4 go to a fresh session on the same branch.

## Done on the branch (not tried on a phone)

1. **Cloth rise** (`games/ClothRise.kt` + `ClothRiseTest`, `games/ClothRiseHost.kt`): the same numbers as the iPhone's `ClothRise` (320 up, 280 down, top edge leads, radius 20, picture gone by 45 percent, shadow deepest half way). The games page (`redesign/LiveGames.kt`) records itself in a graphics layer and keeps each tile's window bounds (`ClothRiseHandoff.bounds`); tapping Yaniv or אליאס captures the page and opens the route; `MainActivity` wraps both routes in `ClothRiseHost(game, onBack, art)`, which clips the game to the growing rectangle over the page snapshot, rides the tile picture, and runs it down on back (the game's own back handlers win; the host catches back only on the front screen). Reduce motion: cross-fade.
2. **Yaniv** (all of Y1 to Y5, W1 to W10, R1, R2): see the commit `048ae86`. Shared family components in `games/yaniv/ui/GameKit.kt`: `Ctl` (48 dp, icons BACK, FWD, RULES, PAUSE, SORT, PENCIL), `StampTitle`, `Lb`, `Seg`, `RowRR`, `BtnC`, `SeatChip`, `GK` colours. `Cloth(medallion)` and `Medallion` in `YanivParts.kt` follow `design/games-page/project/Cloth.dc.html`. `WheelWindow` (`NumberWheels.kt`) is the tight drum any game can use (value read while drawing). qa: `--es qa.yaniv scored` (fixed 47, 133, 12, 168, 48; never saved or measured); `qa/run.sh` `gamesreview` shoots it and the round table through the pause sheet.
3. **main's `i18n/strings.json` repair:** `88967b7` on `main` wrote the file flat (no `meta`, no `where`, the 23 `tester.*` keys gone; the Android preview build reads them, `android` red on `main`). This branch rebuilt it from `1fd61cd` with the four deduplicated values. The manager should take this file when merging, or fix `main` the same way.

## Remains: item 3, אליאס (`game/explain/`), in this order

Sources: `design/redesign/review-games-android.md` (C2 to C4, A1 to A5, S1 to S4, K1 to K5), `design/games-explain/DESIGN-LANGUAGE.md` (line 9 tokens, 20 to 34 the pieces and sizes), stills `design/games-explain/assets/s-ball-mid.jpg` (the round) and `design/games-explain/progress/stills/before.jpg` (stamp cards), boards `design/games-page/project/E4-AliasPass.dc.html` and `E5-AliasForehead.dc.html`.

- **Teams (blocks everything else):** the language uses the family seat colours and shapes, never red (red is Assaf's): orange circle `#FF9A3D` (ink `#C9610F`), blue square `#62B5FF` (`#2456C9`), green pentagon `#55D694` (`#17824F`), violet diamond `#C9A8FF` (`#6E46C8`). Today `TEAM_COLORS` starts with red and `game.explain.team_0` is `קבוצה אדומה`. Change the colours and the four team names together (stills say `כתומים`, `כחולים`, `ירוקים`; he and en; check the iPhone's `explain.*` keys for the same change and note it in PARITY section 29). Reuse `SeatShape`/`Y.seat` from Yaniv for the marks.
- **K1, K2, K3 (the round, `RoundScreen` and `SnowClock`):** no seconds number on screen (keep it for the screen reader); amber only in the last five seconds. Top row: pause `Ctl` at the start, a team chip (shape and name) beside it, a counts chip (`5 ✓ 1 ↷`) at the end. `נכון`: one block in the team colour, 27 percent of the height (170 to 236 dp), hairline inner frame, check icon and the word in Suez One 46, ink text, a 6 dp shadow that closes when pressed. `דלג −1` is a small dark control above it at the end side (its label follows the skip rule: `−1`, free). Streak (`4 ברצף`) and the small card stack at the start side of that row.
- **K4, K5:** the slope with three tree marks as gates, the rolled part of the line solid and textured, the ball about 22 dp growing as it rolls; the word on a tilted paper card (radius about 14, inner hairline, soft lower edge, about −1.5 degrees), Rubik 800 to 900, up to two lines (`FitText` must use Rubik, not `Ski.type.display`).
- **S1 to S4 (`StampCard`):** rows fill from the start side (right in Hebrew) and the station and summit boxes are the LAST box of each row (left); boxes radius 4 with an ink border, filled boxes in the team colour with an ink check; station boxes dashed ink with a small ring, the summit an ink triangle. The number: one `WheelWindow` (two wheels) in a 3 dp team-colour frame at the start side, the team's name and shape above it. Card: paper radius 24, soft lower edge (the `paper` style in `g.css`), on the cloth.
- **C2, C3, A1 to A5 (setup and every other screen):** take `Cloth()`, `StampTitle` (`אליאס`), `Ctl` back at the start side, `Seg`, `Lb`, `BtnC` from `games/yaniv/ui/GameKit.kt` (move them to a shared package only if it reads better; keep the names); Rubik and Suez One (`rememberYFonts()`); no `Ski.type`. Remove the subtitle (`game.explain.tag` on the setup). E4 order and words: teams, packs, `שעון, בשניות`, skip `−1` / `3 חופשיים` / `חופשי`, `עד הפסגה` with `קצר · 15`, `רגיל · 30`, `ארוך · 45`; `מעבירים טלפון`. New or changed keys need he and en (`python3 i18n/check.py`). A selected pack and chip: cream with weight 800 and the edge, never fill alone.
- **E5, the forehead screen, and qa state `forehead`:** read the board; the screen is drawn a quarter turn (`quarterTurn`, no orientation change, architect condition 4). Add `--es qa.explain forehead` in `MainActivity.handleQa` (one line, like `qa.yaniv`) opening the forehead round with a fixed word, no sound, nothing saved or measured; add it to `gamesreview` in `qa/run.sh`.

## Remains: item 4, the tile pictures and the status bar

- `redesign/GamesArt.kt` `ArtYaniv` and `ArtAlias` to the tile boards (`design/games-page/project/ArtYaniv.dc.html`, `ArtAliasA.dc.html`, `T1-Tiles.dc.html`): flowers, vignette, rings, hatch; the אליאס card keeps the game name (P2-A, from the string key, Pini's note), never the box photo.
- C1 is done on the branch: `MainActivity` lists `yaniv` and `explain` with the games that get light status-bar icons (the `evening` rule).
- G2: one check that the store flavour never shows the old signpost games page.

## Checks

`android` run on the branch: read only the `e: file` lines. Nothing here was held on a phone: the rise, the wheels' turning, the breathing turn ring, the name field's keyboard, the sounds.

## Session 2 (Opus, branch `claude/games-fix-android-2`, 8.12.2026): done and what remains

Done on the branch (not on a phone; the `android` run on the head is the compile check):
- **A, G-3 and G-6** (`98d88ca`): a tap lifts one card, a second tap puts it back, a joinable card joins, any other starts a new choice; a long press lifts the best group; a tap on the table or the breathing dashed place throws. The "two identical cards" were the old tap that grabbed the best group: codes are unique in the one deck.
- **B, G-7 and G-9** (`01c14bc`, fix `c1d2c73`): `games/yaniv/ui/CardStage.kt` holds all 54 cards; `tableSpots` says where each lies (prototype geometry), a card whose place changed travels there: deal 48 ms a card with my five turning up 55 ms apart, throws fan and push the previous throw up, takes, bots' fans, the slapdown card over the hand, my hand sinking and dimming off my turn. Drag removed. `Reveal.kt`: the caller's mark and name under the stamp, card-by-card rows with a running sum (100/135/250 ms, a 560 ms held breath), higher hands dim, Assaf falls at 2.5x with one shake and the catcher's mark and name, row tags, each row's result as the wheels ride.
- **C** (`9fcd67e`): before/after stills for Pini, https://claude.ai/artifact/3WqvmQED15mdrn6f5NsjvN (`design/games-yaniv/cards-wheels/board.html`): card faces (corner indices at both ends, printed pip layouts, two-way court panel), a finer back, wheels with one wheel per digit and no grey zeros, the hatched line removed and a red window in the last 50. **Not built: waiting for Pini's three answers.**
- **D, G-10** (`92aa277`): אליאס in the games language: Yaniv's cloth, Rubik and Suez One, family chips and raised buttons, teams in the family seat colours and shapes named כתומים, כחולים, ירוקים, סגולים (he, en; iPhone gap noted in PARITY 29), the round with no seconds number (screen reader keeps it), three tree gates and a solid rolled line, amber in the last five, the word on a tilted paper card, one huge `נכון` block and a small skip, stamp cards on paper with the wheels at the start side and stations at the row ends, setup with the back control and the stamp title, qa `--es qa.explain forehead` (shot `gr-explain-forehead` in `gamesreview`).
- **E, G-8** (`592efd0`): 23 real CC0 recordings (Kenney, from the card room's set), Ogg Vorbis, 144 KB, SoundPool with rotating takes; musical notes stay synthesised; `licenses/sounds.md` registered, `check-sounds.py --strict` clean.

Remains (next session, in this order):
1. **C after Pini's word:** build the cards (`Cards.kt` CardFace and CardBack) and the wheels (`NumberWheels.kt` WheelWindow without pale zeros, a wheel per digit sized to the number; `ScoreStrip.kt` drop the hatched line, red window when within 50 of the limit) exactly as the stills page.
2. **אליאס leftovers (K3, E4, A1 to A5):** the counts chip (`5 ✓ 1 ↷`), the streak and the small card stack beside the skip; the setup in E4 order and words (`שעון, בשניות`, skip `−1` / `3 חופשיים` / `חופשי`, `עד הפסגה` with `קצר · 15`, `רגיל · 30`, `ארוך · 45`; `מעבירים טלפון`) with `Seg` and `Lb`; the ready, review, pick and end screens on paper cards (today they only took the new colours, fonts, chips and buttons); the forehead screen against `E5-AliasForehead.dc.html`.
3. **Item 4:** the tile pictures (`redesign/GamesArt.kt`) and G2 (store flavour never shows the old signpost page).
4. Yaniv polish from MOTION.md not built: paper dust and specks, the lamp swing, the stamp's `+30` flying to the caller's sum, a bot's take shown face up for 240 ms, the 54-card gather before a new deal (cards snap to the deck today).

## Session 3 (Opus, branch `claude/games-fix-android-3`, 8.12.2026): done and what remains

Done (not on a phone; the `android` run is the compile check):
- **Wheels as approved** (`85e88db`): `WheelWindow` is an ink body with one paper cylinder per digit, neighbours peeking, no leading zeros (`Wheels.count`, `Wheels.shown`, unit test), the window grows a wheel past 99 and shrinks under 100 on the way down; red body and numerals within 50 of the limit; `LimitLine` (the hatched line) removed from the strip and the full view.
- **The back** Pini called excellent, drawn as on the first stills (`9e125e9`, `CardBack`).
- **New card-front stills** for Pini (rule 7): https://claude.ai/artifact/5rvDvrwWhG2FBgMCgrA8LC, source `design/games-yaniv/faces/` (`art.js` path data, `render.js`, `build-board.js`). Drawn K/Q/J (two-way, letter and suit in two corners), 9/10/ace with the pip field clear of the index, a jester joker (0 and JOKER in the corners). **Not built: waiting for his three answers.**
- **Tile pictures** to the boards (`GamesArt.kt`): flowers, lamp and vignette, rings, the back lattice, card frames, snow edge and icicles; the אליאס card keeps the name from the string key.
- **אליאס setup to E4** (order and words, `Seg`, `Lb`, `BtnC`; keys `game.explain.len_*`), and the review, pick and end screens on the paper card.
- **G2 checked:** the store flavour is a release build, `Redesign.on()` is always true and `Redesign.games` returns the new page outside DEBUG, so the old signpost page (`GamesScreen`) never shows in a store build (`RedesignOffTest` holds `on()` true by default).

Also done after Pini's yes on the stills (8.12.2026, "the cards are good", one correction: the corner index was against the frame):
- **Card fronts built** (`396986f`): `design/games-yaniv/faces/build-kotlin.js` writes `games/yaniv/ui/CardArt.kt` (about 100 KB of
  path data); `CardFace` draws the drawn K/Q/J, the pips, the ace and the jester from it, paths parsed once and kept.
- **The corner, by measurement:** the rank is Rubik as outlines (`glyphs.py`), its ink 5.5 units (of 100) from the left and top edges,
  the panel at x 26..74, 9 and 10 pips at x 38..62, no inner rule (`CardGeometry.kt`, the same numbers as `corners.js`). Smallest
  gap on all 54 cards 5.21 units (3.5 dp at 68 dp); `CardGeometryTest` fails under 5 units (3.4 dp). Old and new corners for Pini:
  https://claude.ai/artifact/RpZneVNXrLwYhaChEgb6MV
- **qa hooks** `qa.explain round|review|pick|end` and their shots in the `gamesreview` part.

Remains:
1. Yaniv polish from MOTION.md (paper dust, lamp swing, `+30` flying, a bot's take shown face up, the 54-card gather).
2. A look at the `gamesreview` shots of the new card fronts and the אליאס round, review, pick and end screens on the emulator.

## Session C (G-19 reveal), 8.12.2026

- Done and merged (`cb85cda7`): the reveal is an opaque panel (`RevealPanel`, the old scrim's composite colour) drawn above the card layer, fading in 320 ms and out after `עוד סיבוב`; rows solid (`RevealRow`, `RevealRowCaught`); a hand above the call dims only name and sum, card faces full opacity. Not seen on a device or in a shot.
- Open: the debug scene `qa.yaniv reveal` (branch `claude/games-fix-reveal` `4eb0b17`, not merged) opens the table but my call never happens (gamesreview run 48096703267, shot `15-gr-yaniv-reveal-end` shows the table with my hand at 24): the `LaunchedEffect(g.turn, g.phase, YanivQa.callNow)` in `YanivTable.kt` does not fire or `callNow` is false by then. Next: log from the hook (`Qa.log`), or drive the call from the entry. The row-intersection test was not written (the panel is opaque, so no card can show through).

## Session 4 (Opus, branch `claude/games-session4-android`, 8.12.2026)

- Done (not on a phone; `android` run 48106968482 green on `9f6b937`, shots in `gamesreview` run 48106982328):
  - G-19 seen: the qa reveal hook was keyed on `YanivQa.callNow` and cleared it, so it cancelled itself; fixed. New scene `qa.yaniv assaf` (the first bot calls with 7, I catch it with 6). Shots 14 to 22: rows opaque, nothing shows through, faces full opacity, the screen after `עוד סיבוב` clean.
  - G-16 (tiles 31 to 46), G-17 and G-18 (07, 12, 13) look right in the shots.
  - Motion (MOTION.md): paper dust on a throw, a bot's take shown face up for 240 ms, the lamp swinging on the reveal panel, Assaf's ink and lines, a red `+30` flying to the caller's sum which counts up in six ticks; all off in calm and with animations off (`Burst.kt`, one closed-form canvas, at most 90 specks).
  - On Assaf the knocked-aside call stamp drops its name plate (it collided with the catcher's plate). אליאס end title `{team} ניצחו`.
- Not built: the 54-card gather (MOTION.md "next round"): the opaque reveal panel covers the table while the cards return to the deck, so it would not be seen and costs 54 moving layers.
- Open: feel of the motion on a real phone (frames during Assaf); the deck count badge waits for Pini.

