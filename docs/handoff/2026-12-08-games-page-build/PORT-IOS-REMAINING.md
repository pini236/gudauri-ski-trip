# iPhone games port: done and remaining (8.12.2026)

Session `session_017QrNw9bxGKnFBW6Es5ftqS` (Opus 5.5), branch `claude/games-port-ios`, not merged, not on a device. Brief: `PORT-IOS.md`.
No Swift compiler in the cloud: the `iOS` workflow run on the branch is the first compile (see STATUS log for run ids).

## Done

**A. Yaniv**
- Number wheels as approved: `NumberWheels` is now the Android `WheelWindow` (ink body, a paper cylinder per digit, neighbours peeking, no leading zeros, red body and numerals in the last 50, amber frame for the leader, grey when out, red while a caught caller takes the 30, ochre on an exact landing). Domain: `YanivWheels.count`, `shown`, `danger`, `places`; `leaders` empty until someone has points. The hatched band and the progress line are gone. Tests in `YanivBotsAndWheelsTests`.
- Card fronts and back: `tools/build-ios-cardart.py` copies Android `CardArt.kt` (generated from `design/games-yaniv/faces/`) into `GudiDomain/Games/Yaniv/YanivCardArt.swift`; `YanivCardGeometry` ports `CardGeometry` (corner marks, pips, margins); `Gudi/Games/Yaniv/YanivCards.swift` draws drawn courts, roomier 9/10, the ace ring, the jester joker and the approved back. Test: every one of the 54 cards keeps at least 5 units (`YanivCardGeometryTests`). Card ratio is now 1.47.
- Table centre (G-17, G-18): `YanivTableGeo` (deck one card at .82, pile spreads with the previous throw sliding up, step never under the widest corner index, throw frame round the pile and the landing spot) in one LTR coordinate space; the dashed frame is drawn under the cards (`ThrowFrame`); no deck count. Hand and pile cards share a `matchedGeometryEffect` namespace, so a throw and a take fly (spring, off with Reduce Motion).
- Reveal (G-19): opaque panel `#090F29`, solid rows `#1A1F35` / caught `#30192A`, fades in 320 ms; the call stamp, then rows one at a time with cards turning up one by one (model `revShown`, `revCards`); a hand above the call dims only its name and sum; Assaf falls (2.5x to 1x), the screen shakes once, the lamp swings 1.7 s, a red `+30` leaves the stamp and the caller's sum counts up in six ticks. All at once with Reduce Motion and in the screenshot states.

**B. אליאס**
- Team names on iPhone set to the Android texts (`כתומים`, `כחולים`, `ירוקים`, `סגולים`); colours and shapes were already right.

**C. Games page**
- Cloth rise into Yaniv and אליאס from their tiles (`Games/Common/ClothRiseLayer.swift`, numbers from `ClothRise`): the game opens as an overlay on the games page, cut to the growing rectangle with the tile picture fading and the shadow; back runs it down. The games leave through the new `gameExit` environment value (falls back to `dismiss` when pushed by a link or a screenshot route).
- Day amber `#8A5600` (night `#B8741A`) for a game in progress. The never-played text was already `app.games_fresh_meta` (`עוד לא שיחקת`).

## Remaining (in the brief's order)

**A. Yaniv**
- Bot cards do not fly from the opponents' fans (their backs have no ids); the 240 ms face-up show of a bot's take; the paper dust on a throw. Android `CardStage.kt` keeps every card on one stage; iPhone uses a shared namespace for my hand and the pile only.
- The deal animation (48 ms around the table, my cards turning up 55 ms apart).
- Assaf's ink spatter and lines (only the fall, shake, lamp swing and `+30` are built); the `+30` flies straight down, not to the measured sum position.
- Family components (`Ctl` 48, `StampTitle`, `Lb`, `Seg`, `RowRR`, `BtnC`, `SeatChip`) on the setup and the strip's cream `אני` label with me first; the leader's eight-point star on the window corner (the strip still uses an SF star).
- The 23 CC0 card sounds (still the synth) and haptics per `HAPTICS.md`.
- Light status bar on both games: the games are pushed in the shell's `NavigationStack` with the bar hidden, so `preferredColorScheme` would change the whole window. Needs a decision (a `UIHostingController` status-bar override in `App/`, outside the games folder); ask the manager.
- System back swipe while a risen game is open pops the games page under it (the game's `onDisappear` saves); check on a device.

**B. אליאס**: K1 to K5 (round: no seconds number, amber in the last five, the top row, one `נכון` block 27 percent high, `דלג −1`, streak and stack, slope with three gates, tilted paper word card), S1 to S4 (stamp card rows and one two-wheel window in a team frame; the window should now use the new `NumberWheels` with `wheels: 2`), E4 setup and review/pick/end screens, E5 forehead check. Not started.

**C. Games page**: the tile pictures to the boards (`ArtYaniv.dc.html`, `ArtAliasA.dc.html`, `T1-Tiles.dc.html`: flowers, lamp, vignette, rings, lattice, card frames, snow edge, icicles); status-word parity check against PARITY section 28.

## Checks
- `iOS` run 48134321087 green on `8ef6e3a` (Linux logic tests incl. the new wheel, card margin and table geometry tests; simulator build). `ios.yml shots=games-review` run 48136755945 on `8ef6e3a`, looked at: `gr-yaniv-table-he-night` (deck left, pile right, dashed frame round the pile and the landing spot, drawn fronts, wheels `64 112 35 150` without leading zeros, leader framed), `gr-yaniv-reveal-he-night` (opaque panel and rows, Assaf stamp, caught row red, a hand above the call dimmed in name and sum only, `164` red in the last 50), `gr-games-he-night`, `gr-yaniv-end-en-day`.
- Seen and fixed after that run (not re-shot): the pile card was greyed by a disabled button (now a tap), and the `+30` showed under the stamp in the still state (now only while it flies).
- Seen, not fixed: the end screen (`YanivOverView`) is still a 92 percent night overlay, so the table shows faintly through it; Android's end is not in G-19's scope, so ask the manager whether it should be opaque too.

## Manager answers (8.12.2026, after the report)
- End screen: keep the translucent night overlay (Android's end is `Y.night` at .9 too, `YanivParts.kt:239`); no change.
- Light status bar: stay inside the games folder: apply `.preferredColorScheme(.dark)` to the risen game only after the cloth rise has finished, and drop it at the start of the lowering, so the games page under the cloth never flashes dark; no `App/` change.
