# iPhone games: fixes from the design review (8.12.2026)

Opus 5.5, medium effort (decision 108: Opus for design and experience fixes). Branch `claude/games-ios-review-fixes`, branch only: the manager merges after a green `iOS` run.
Source: `design/redesign/review-games-ios.md` (shots of `ios.yml` run 48184879719). No blockers; seven should-fix and some nits. The Android side is the reference for every one of them
(`design/redesign/review-games-android-2.md`, `app/android/.../games/`).

## Scope (in this order)

1. **IC1 status bar.** On every game screen in day mode the status bar is dark on the navy screens. `GameChrome` (`Games/Common/ClothRiseLayer.swift`, read in `App/GudiApp.swift`) was added by the manager and never seen on a device: first find out
   whether the qa routes (`game:yaniv`, `game:explain`) reach the games without the cloth rise, which would leave `forceDark` unset, or whether the flag does not reach the root. Make the rule hold for every game screen however it was opened:
   set the flag from the game screen container itself (appear and disappear), not only from the rise. Night and the clock and forehead screens are already right.
2. **IY1 Yaniv cloth.** Setup and table are a flat navy gradient; put the printed cloth with the zigzag hems and lamp rings behind both, from the family kit (`GameKit.swift`), as אליאס already has and as Android has.
3. **IY2 bots' fans.** Anchor each bot's fan under its own seat wheel (or put the name chip over the fan, as Android does); the evenly spaced thirds do not line up with the wheels.
4. **IE1 אליאס word.** The word on the clock, pick and forehead screens uses the heavy game face (Suez One or Rubik Black, as Android), and on the forehead as large as the card allows (the stills `design/games-explain/assets/s-fh-word`).
5. **IP1 merge card.** The title and subtitle start on the picture's edge; start the text after the picture with the card's padding. IP2 (English subtitle cut): allow two lines.
6. **IP3 text size.** AX2 shots equal the normal ones. Check whether `text=ax2` reaches the games routes; if it does, the games page must follow Dynamic Type and the fixture's one-column rule above 1.3
   (`tools/fixtures/games-page-tiles.json`); if it does not, say so and fix the qa flag in the iOS qa states only.
7. **Nits, when convenient:** IY3 (`תורך` chip over the hand, one key and one place on both platforms), IY4 (`יציאה` on the end screen with the solid `ctl` fill), IE2 (headings in the game face), IE3 (hide the status bar in forehead mode; larger `נכון` and `דילוג` labels), IE5 (`אף אחד` with the dark `ctl` fill and hairline), IE6 (`מתחילים` above the hem).

## Not in scope

The Yaniv card faces and the generated card art (`YanivCardArt.swift`, `tools/build-ios-cardart.py`): an illustrator is drawing new court figures and the faces change after Pini chooses a line. Yaniv motion and the other items in `PORT-IOS-REMAINING.md`. Anything outside `app/ios/Gudi/Games/`, the iOS qa states, `docs/PARITY.md` and the games keys in `i18n/strings.json`.

## Rules

- No Swift compiler in the cloud: `ios.yml` is the compiler. Push the branch, wait for the push run, then dispatch `ios.yml` with `shots=games-review` from the branch and look only at the screens you changed (the contact sheet first).
- `i18n/strings.json`: edit with a script that reads and writes the same path, never run a generator with it as the output, no duplicate keys; run `python3 i18n/check.py`, `python3 tools/check-site-i18n.py`.
- Nothing goes to Apple. Do not merge to `main`.
- When done: a log line in `docs/STATUS.md` (at most three lines), the report in this folder as `FIX-IOS-REVIEW-REPORT.md` (one page: what is fixed with the shot that shows it, what is not and why), and at most ten lines to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`). Stop at about 200K tokens and push before that.
