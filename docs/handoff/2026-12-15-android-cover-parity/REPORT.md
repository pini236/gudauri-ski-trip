# Android tour cover parity: report (15.12.2026)

Builder `session_017QrNw7q7yCW8PcFXtZKQqt`, branch `claude/android-cover-parity` (not merged, not on a phone).

## What changed

| Item | Cause | Change |
|---|---|---|
| Cover showed Kobi 3's line and star (the fourth star by Bidara) | The cover reset only `COVER_LINES`; every other item's draw and star defaulted to 1 | `WnTourRules.hidden` (port of the iPhone `WnTourState.line`): while the tour runs with autoplay, a stop not yet reached is not drawn and has no star, except the cover's three lines; the end and Reduce Motion show everything. The next stop is also hidden while the camera moves to it (its own motion draws it in after the settle) |
| `Baby` pill in the "new" lens | The "new" cards are not in the shelf's run map, so `shelfMid` kept the run lens's last card | No run name pill or edge chip while the "new" lens is up (the iPhone fix) |
| Kobi 3 star position | Not changed: Android's star showed on Kobi 3 in the before shot and in the MTA final compare; the iPhone fix was iPhone-only (its slides sat under the tag) | none |

Test: `WnTourTest.coverShowsOnlyTheFrontLines`. QA: `run.sh` notes the hidden stops at the cover (`tour cover hides: ...`).

## Proof

- Before: `android-qa` run 49487665816, shot `54-redesign-wn-tour-cover`: Kobi 3's line and star by Bidara.
- After: `android-qa` run 49534152809 (branch head `7ad9b2b`), same shot: only Tatra 3, the Tatra T-bar and the carpet; log
  `tour cover hides: [night, snow, kobi-3]`; stop 6 draws Kobi 3 in with its `חדש` capsule. `android` run 49534081982 green.
- The redesign part failed on attempts 1 and 2 on the C-1 band-centre check (night, then snow) and once on the quick swipe
  from Kobi 3. The camera does not read anything this change touches, and run 49481384676 (green, before `af86d42` made
  these checks live) logged the identical numbers (Tatra 3 0.56/0.41, night 0.73/0.50, snow 0.58/0.16): the emulator lands
  on one of two framings. A pre-existing flake, not this change. Attempt 3 passed every stop but failed the quick swipe: the fling was read as a
  tap on the snow card, which logs `wn open`, not `wn run card`, so `run.sh` missed it; fixed (`abb2bafd`). Fresh run
  49556232217 on `abb2bafd`: redesign part green.
