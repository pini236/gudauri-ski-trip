# iPhone port of the games design (manager, 8.12.2026)

Pini asked to open the iPhone session (8.12.2026). Session on **Opus 5.5** (decision 108: Opus for design and experience work, Fable only when Pini decides). Branch `claude/games-port-ios` from `main`. **Branch only: the manager merges.** Nothing goes to Apple without Pini. Replies to Pini are never yours; report to the manager.

**Goal:** the iPhone games look and behave like the Android games after the 8.12.2026 design fixes, with the same numbers. Android is the reference build (preview 0.1.1302, `main` `b5d0379c`, not yet on a phone); the design truth is the boards and prototypes under `design/games-page/`, `design/games-yaniv/`, `design/games-explain/`.

## Read first (in this order, only these)

1. `docs/STATUS.md` (your row is registered), `docs/PARITY.md` sections 27, 28, 29.
2. `docs/handoff/2026-12-08-games-page-build/FIXES-REMAINING.md` (what Android did, per session) and `SESSION4-FIXES-G16-G19.md` (the four visual bugs and their causes).
3. `design/redesign/review-games-android.md` and `review-games-android-2.md` (the findings and what the design reviewer approved).
4. Sources per area below. Do not read whole design folders.

## What to port, in this order (stop at the 200K-token line and write `PORT-IOS-REMAINING.md` in this folder, see Checks)

**A. Yaniv table and wheels (`app/ios/Gudi/Games/Yaniv/`)**
- Number wheels as approved: a paper cylinder per digit, neighbours peeking, no leading zeros, the window grows a wheel past 99, red body and numerals within 50 of the limit, no hatched limit line (Android `WheelWindow`, `Wheels.count/shown`; keep your `NumberWheels.swift` API, add a pure-logic test).
- Table centre (G-17, G-18): **the Android root cause was a mirrored card layer in Hebrew.** SwiftUI mirrors too: lay the card layer out left to right in every language, one geometry (`TableGeo`: card 68 x 1.47, deck place exactly one deck card at .82, pile, throw frame) for anchors and cards, the dashed throw frame round the pile and the landing spot **under** the cards, spreads never under the widest corner index. **No deck count badge** (Pini removed it, 8.12.2026).
- Tap and selection, every card moves, the card-by-card reveal, opaque reveal panel above the card layer (G-19: nothing shows through the rows, faces full opacity), a hand above the call dims only name and sum.
- Card back as on the first stills; card fronts: drawn K/Q/J, roomier 9/10/ace, jester joker, from `design/games-yaniv/faces/` (Android generates `CardArt.kt` with `build-kotlin.js`; write the equivalent generator for Swift path data or draw from the same path strings). Corner index ink at least 5 units of 100 from the edges on all 54 cards (smallest on Android 5.21); a unit test like `CardGeometryTest`.
- Motion polish per `design/games-yaniv/MOTION.md`: paper dust on a throw, a bot's take shown face up 240 ms, lamp swing on the reveal panel, Assaf's ink and lines, a red `+30` flying to the caller's sum that counts up in six ticks; all off in calm and with Reduce Motion. Not the 54-card gather.
- Family components (`Ctl` 48 dp, `StampTitle`, `Lb`, `Seg`, `RowRR`, `BtnC`, `SeatChip`), name sets and editable names (decision 100), the real CC0 card sounds (23 files, 144 KB, register `licenses/sounds.md`, asset budget 4 MB) in place of the synth, haptics per `design/games-yaniv/HAPTICS.md`. Light status bar on both games (the iPhone equivalent of the Android evening rule).

**B. אליאס (`app/ios/Gudi/Games/Explain/`)**
- Teams (blocks the rest): never red. Orange circle `#FF9A3D` (ink `#C9610F`) `כתומים`, blue square `#62B5FF` (`#2456C9`) `כחולים`, green pentagon `#55D694` (`#17824F`) `ירוקים`, violet diamond `#C9A8FF` (`#6E46C8`). Change the colours and the four team names together; the key set `explain.*` on iPhone differs from Android `game.explain.*`, so note it in PARITY section 29.
- K1 to K5 (round, snowball clock): no seconds number on screen (keep it for VoiceOver), amber only in the last five seconds; top row pause, team chip, counts chip; `נכון` one block in the team colour (27 percent of the height), `דלג −1` small above it; streak and card stack; slope with three tree gates, rolled line solid, ball about 22 pt growing; the word on a tilted paper card, Rubik 800 to 900, up to two lines.
- S1 to S4 (stamp card with wheels): rows fill from the start side, station and summit boxes last, one two-wheel window in a 3 pt team-colour frame. E4 setup order and words, review, pick and end screens (`{team} ניצחו` in the plural), E5 forehead (quarter turn, no orientation change, architect condition 4).
- Boards: `design/games-page/project/E4-AliasPass.dc.html`, `E5-AliasForehead.dc.html`; `design/games-explain/DESIGN-LANGUAGE.md`; stills `design/games-explain/assets/s-ball-mid.jpg`, `progress/stills/before.jpg`.

**C. Games page and the cloth rise (`GamesScreen.swift`, `GamesArt.swift`, `GameRouter.swift`)**
- The cloth rise into Yaniv and אליאס (the math is already in `GudiDomain/Games/ClothRise.swift`: 320 ms up, 280 down, top edge leads, radius 20, picture gone by 45 percent, shadow deepest half way; Reduce Motion cross-fades); Android `games/ClothRise.kt` and `ClothRiseHost.kt` are the reference.
- Tile pictures to the boards (`design/games-page/project/ArtYaniv.dc.html`, `ArtAliasA.dc.html`, `T1-Tiles.dc.html`): flowers, lamp and vignette, rings, back lattice, card frames, snow edge and icicles; the אליאס tile draws the game name from the string key, never the box photo and never the sample words.
- Day amber `#8A5600` for `משחק באמצע` (contrast), one never-played text `עוד לא שיחקת` (`app.games_fresh_meta`; check the iPhone page uses it everywhere), status-word parity with Android (PARITY section 28), the saved אליאס game state `ממשיכים` if not already done by the wiring session.

## Rules that bite

- **No Swift compiler in the cloud.** The first compile is `ios.yml` / the `iOS` workflow on the branch; read only the failing step and the `error:` lines. Run `ios.yml shots=games-review` on the branch and look at the shots of what changed (qa states exist: routes like `game:yaniv_table`, `game:explain_forehead`; add states you need, screenshots only, no sound, no save, no measurement).
- **`i18n/strings.json`:** edit only with a script that reads and writes the same path (`ensure_ascii=False`, `indent=1`, structure `{"meta","strings":{key:{he,en,ru,ka}}}`), never run a generator with that file as its output argument (it broke `main` once today), no duplicate keys. Verify `python3 i18n/check.py` and `python3 tools/check-site-i18n.py`. New or changed keys need he and en (ru and ka drafts allowed, say so).
- Do not touch `app/android/`, the site, or the reveal of other sessions' branches. `docs/PARITY.md`: add or update the row in the same commit as each capability.
- No new design: if the board is silent or Android deviates from it, ask the manager; do not invent. The vector tile only (architect condition 9).
- Tests only for core logic (wheels, geometry, tile rule); the shots are the look check.

## Checks and report

1. `iOS` run green on the branch head; `ios.yml shots=games-review` run id; which shots you looked at and what they show.
2. STATUS: your row is registered; add one log line at the end (at most three lines) with the head SHA and run ids. Do not push to `main`.
3. At the 200K-token line stop, push, write `PORT-IOS-REMAINING.md` (done / remains by A, B, C) and report to the manager in at most 10 lines with the link.
