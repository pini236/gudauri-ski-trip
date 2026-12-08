# iPhone games port: done and remaining (8.12.2026, after session 2)

Session 1 `session_017QrNw9bxGKnFBW6Es5ftqS` (`claude/games-port-ios`, merged), session 2 `session_017QrNwARRmufLLjMDQ385BP` (`claude/games-port-ios-2`, not merged, not on a device). Briefs: `PORT-IOS.md`, `PORT-IOS-2.md`. No Swift compiler in the cloud: the `iOS` workflow on the branch is the compile.

## Done in session 2

**Re-shoot of the branch start** (`shots=games-review` run 48145996603 on `c8168f4`): the pile card is in full colour (no disabled grey) and no `+30` shows under the stamp in the still state; both session 1 fixes hold.

**Family kit** `Gudi/Games/Common/GameKit.swift` (Android `GameKit.kt`, `Cloth`): `GK` colours, `GameIcon` (back, fwd, pause, pencil, rules), `GameCtl`, `GameStampTitle`, `GameLabel`, `GameSeg`, `GameRow`, `GameButtonC`, `EdgeBlockStyle`, `BlockButton`, `GameSeatChip`, `GameCloth` (printed flowers, zigzag borders, lamp, vignette).

**B. אליאס** (`Explain/ExplainParts.swift`, `ExplainScreen.swift`, `ExplainModel.swift`, `ExplainQA.swift`), on Android `ExplainScreen.kt` / `ExplainParts.kt`, reading the Android keys `game.explain.*` (no strings change):
- K1 to K5: pause control, team chip, counts chip (`2 ✓ 1 ↷`), the snowball clock with three tree gates, a solid rolled line, the dashed trail, the white ball, amber only in the last five seconds, seconds for VoiceOver only; the word on a tilted paper card (Rubik 900, up to two lines, measured with Rubik); card stack, streak, `דילוג −1` small, one `נכון` block 27 percent high (150 to 236 pt) in the team colour.
- S1 to S4: paper stamp card (radius 24, soft edge, 3 pt frame for the team in turn), mark and name over a two-wheel `NumberWheels` window in a 3 pt team frame, ink boxes filling from the start side, dashed stations with a ring, the ink summit triangle.
- E4 setup (mode, teams 2 to 4, packs without verbs and hard, clock, skip, `קצר · 15`, one cream button), E3 kept-game card with `משחק חדש` (asks nothing) and `ממשיכים`, E5 forehead setup with the game's picture.
- Ready screen (Android `ReadyScreen`: the cards, `תור: {team}`, mime / open / tie lines, `מתחילים סיבוב`, flip chip on the forehead); the `between` phase is gone (after a round straight to the ready screen, wheels turning). Review on one paper card (✓, `−1`, ★, `·`), pick, end `{team} ניצחו`, the forehead round = the same round content a quarter turn round with skip and correct (1:2).
- Teams wear the Yaniv seat shapes (`SeatShape` 0, 2, 4, 3).
- QA states added: `ready`, `words`, `pick`, `end`, `setupf` (shots `gr-explain-ready-he-night`, `-words-he-day`, `-pick-he-night`, `-end-he-day`, `-setup-forehead-he`).

**C. Tile pictures** (`GamesArt.swift`) to `ArtYaniv` / `ArtAliasA`: flowers, lamp and vignette, two rings, the backs' lattice, the front's inner frame and small diamond, the stamp from `S.yanivName`, the אליאס under-sheet, the check's inner frame, snow on the card edge, blue snow edge, two icicles. Status words checked against Android: same keys and rule.

**A. Yaniv leftovers**
- Setup on the family components (back and rules controls, stamp title, mode seg, how many, a row per seat that turns into a field on tap, the dashed name-set row, rules in a sheet, one cream button; with a kept game `משחק חדש` then `ממשיכים`).
- Strip: my seat's cream `אני` label (seat 0, first at the start side), the eight-point leader star (`EightStar`) on the window's corner.
- 23 CC0 card recordings (`Yaniv/Sounds/yaniv-*.m4a`, AAC from the Android Ogg, 128 KB; `YanivSamples`, muted in QA states; registered in `licenses/sounds.md`, `check-sounds.py --strict` clean) for deal, tick, lay, take, slap, stamp, reveal ticks, Assaf, landing, out and the wheels; the short notes stay synthesised.
- Haptics per `HAPTICS.md`: take a card thump (me), my slapdown and an exact landing double (`GameHaptics.double`).
- Light status bar (manager decision 2): `.preferredColorScheme(.dark)` on `ClothRiseLayer` set when the rise completes, dropped at the start of the lowering. The app root's `.preferredColorScheme` (`App/GudiApp.swift:115`) outranks an inner one, so the manager changed it (8.12.2026): `ClothRiseLayer` raises `GameChrome.shared.forceDark` when the rise has finished and clears it at the lowering and on disappear; the root reads it. Compiled by `iOS`; needs a device look (light icons on the cloth, no dark flash of the games page).

## Remaining

**A. Yaniv motion** (MOTION.md; Android `CardStage.kt`): bot cards flying from the opponents' fans, the deal (48 ms round the table, my cards turning up 55 ms apart), Assaf's ink spatter and lines, the `+30` flying to the measured sum, the paper dust on a throw, the 240 ms face-up show of a bot's take. The Yaniv E3 saved-game card (Android `SavedGame`, what the kept game stands at) is not on iPhone. Haptics not yet: my turn soft, slapdown window tick, Yaniv called rise, held-breath soft, I pass the limit slam, I win rise, refused entry double.
**B. אליאס**: flow differences kept (3-2-1 count-in, a separate "who took the last word" screen, open and tie rounds pick on the word screen instead of `נכון` then pick); the family components use fixed Rubik sizes, so AX2 shots do not grow (as before). Not on a device: forehead tilt, the paper wheels' turning.
**C.** nothing open beyond a device look.

## Checks
- `iOS` run 48147909863 green on `e0fde1f` (Linux logic tests, gates, simulator build); first compile of all session 2 code.
- `shots=games-review` run 48151458530 on `e0fde1f`, looked at: `gr-explain-clock-he-night`, `-setup-he`, `-ready-he-night`, `-words-he-day`, `-pick-he-night`, `-end-he-day`, `-forehead-he-night` (skip button collapsed: fixed after the run, 1:2 split, not re-shot), `-setup-forehead-he`, `-setup-he-ax2`, `gr-yaniv-setup-he`, `gr-yaniv-table-he-night` (cream `אני`, star), `gr-games-he-night` (tile pictures).
