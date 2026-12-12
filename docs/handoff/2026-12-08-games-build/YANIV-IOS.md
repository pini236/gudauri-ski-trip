# Yaniv on iPhone (task Y-I): what is built, what is not (8.12.2026)

Branch `claude/yaniv-ios` (from `main` `335c697`). Not merged, no TestFlight. **Nothing was compiled by the builder: there is no Swift toolchain in the cloud**; the files parse clean (tree-sitter), and the first real compile is `ios.yml` (the core tests and the simulator build). Fix-forward on that run.

## Built
- `Packages/GudiCore/Sources/GudiDomain/Games/Yaniv/`: `YanivEngine` (port of `tools/yaniv/yaniv.js`, Codable for save and resume), `YanivBots` (the five rule-based bots), `YanivNames` (six name sets, every set free of group and friends' names), `YanivWheels` (wheel positions, the pale zero, the run timings, the strip's marks).
- Tests (`GudiDomainTests`): `YanivFixtureTests` (written first; reads `yaniv-rules.json` and `yaniv-games.json`: classify, takeable, landing, score and the scoreboard door, the scripted game with refusals changing nothing, the six recorded games replayed) and `YanivBotsAndWheelsTests` (120 seeded bot games keep the 54 cards and end, the wheel math, the name sets).
- `Gudi/Games/Yaniv/`: setup (mode switch, players, editable names up to 14, six-set picker, limit and hand size, resume), table against the bots (tap to choose and throw, take from the deck or an end of a row, call, the 2.5 s slapdown window), the reveal (stamp, hands, wheels), the end, the real-cards board (hand totals, who called). Number wheels on a `Canvas`, driven by `YanivWheels.Run`; sounds are the app's `Synth` (no files); haptic tick per point on my wheel only.
- Strings: `yaniv.*` in four languages (ru and ka unread drafts). Fonts: Rubik and Suez One (OFL, files and licence rows added), 0.43 MB. Events `game_start`, `game_round`, `game_end` with `game: yaniv`; never names, cards or sums. State in Application Support, excluded from backup.
- Plain entry: a tile under the grid of `GamesScreen`, route `game:yaniv`; screenshot list `qa/shots/yaniv.txt`. The games page, the mode switch on its front and the tile art are the games-page session's.

## Not built or not done
- The drag throw, the group trailing a finger and the card-flight motion; the held breath before the last card; the Assaf hit frame is sound and haptic only (no shake or flash). Cards move by tap.
- The sounds are synthesised stand-ins (no CC0 files, so `licenses/sounds.md` has no row to add from here; when G0 is merged the manager adds one line "Synth, Yaniv wheel clicks, ours"). No sound designer pass.
- The round table sheet, the pause sheet, the Assaf shake, Dynamic Type and VoiceOver passes beyond labels, left-hand mode, the tester-only diagnostics. Not tried on a phone: feel, haptics and layout on small screens are unchecked.
- Rooms (stage 2) are not built.

## For the manager
`ios.yml` first compile will probably need a small fix-forward. Do not merge until the iPhone 1.2.x gate allows.
