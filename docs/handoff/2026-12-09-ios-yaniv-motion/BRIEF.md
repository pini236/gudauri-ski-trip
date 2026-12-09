# iPhone Yaniv motion port: bot card flight first (I-60, I-64), then the rest of the motion list

Owner: Opus builder (decision 108), branch `claude/ios-yaniv-motion` from `main` AFTER the round 3 branch `claude/ios-fixes-round3` is merged (the manager says when). Branch only, the manager merges. Nothing goes to Apple without Pini.
No new canvas: this is a port of the motion Pini already approved on Android (CLAUDE.md rule 7 is satisfied by the approved design `design/games-yaniv/MOTION.md`).

## What Pini said (iPhone build 90, ledger I-60, I-63, I-64 in `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`, grep only)
- "When opponents lay a card you cannot tell who lays it, it is too fast and unclear; on Android it is much clearer."
- "You do not see the card going to the opponent who took it, from the deck or from the pile."
- "Make the experience good and like Android."

## Reference
- Design: `design/games-yaniv/MOTION.md` and `design/games-yaniv/HAPTICS.md`.
- Android build: `app/android/app/src/main/java/io/github/pini236/skiapp/games/yaniv/ui/CardStage.kt` (and the Yaniv table beside it).
- What iPhone lacks: `docs/handoff/2026-12-08-games-page-build/PORT-IOS-REMAINING.md`, section A.
- iPhone code: `app/ios/Gudi/Games/Yaniv/` (`YanivScreen.swift`, `YanivModel.swift`, `YanivCards.swift`). Round 3 left only a seat cue for a bot's throw or take; the real flight replaces it, keep the cue only if the Android design has it.

## Order of work (stop after each, the `iOS` run is the compile; no Swift compiler here)
1. **Bot card flight** (I-60, I-64): a bot's thrown card flies from that bot's fan to the pile; a taken card flies from the deck or the pile to that bot's fan, with the same timing and easing as Android, and the 240 ms face-up show of a bot's take. The player must see who acted.
2. The rest of section A, in this order: paper dust on a throw, the deal (48 ms round the table, my cards turning up 55 ms apart), `+30` flying to the measured sum, Assaf's ink spatter and lines.
3. Haptics from `HAPTICS.md` that are still missing (my turn soft, slapdown window tick, Yaniv called rise, held-breath soft, I pass the limit slam, I win rise, refused entry double).
4. The Yaniv saved-game card (E3), only if the manager says so: it is a front-screen item, not motion.

## Rules
- The table geometry stays one left-to-right geometry (see the Android `TableGeo`); the cards layer is never mirrored. Do not change the card art, the wheels or the reveal.
- Reduce Motion: with the system setting on, flights become a short fade or an instant move; the game stays playable.
- QA states in `YanivQA.swift` must still work; add a scene that holds a flight mid-air so the design reviewer can see it (`ios.yml shots=games-review`).
- Update `docs/PARITY.md` (games row), the ledger rows I-60 and I-64 on your branch (FIXED-BRANCH with the commit), and one STATUS log line (at most three lines).
- Run the `iOS` workflow on the branch and read only the failing step; the manager runs the full run before any TestFlight.
- Stop at about 200K tokens; final report to the manager, at most eight lines, in English.
