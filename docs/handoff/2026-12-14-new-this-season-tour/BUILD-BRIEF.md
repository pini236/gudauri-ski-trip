# Build brief: "New this season" tour and card fixes (Android and iPhone)

Opened by the manager on 14.12.2026. Pini: "do all the fixes now" (after seeing canvas version 24). Models: Opus only, one builder per platform. Branch only; the manager merges. Nothing goes to Apple, TestFlight or Google Play from a builder.

## What to build

The spec is `design/handoff/2026-12-14-new-this-season-tour/README.md` (read all of it) and the canvas page `new` (https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, boards `WN00` to `WN26`, canvas version 24). Pini's feedback rows, with what he saw: `docs/handoff/2026-12-14-new-cards-feedback/LEDGER.md` (C-1 to C-10). What is really new and why: `docs/handoff/2026-12-14-new-cards-feedback/NEW-THIS-SEASON-CHECK.md`. The boards win over screenshots of today's app; the real shipped app wins over anything the boards do not show (compare every screen you touch with the CI screenshots of the same screen).

In one list, per platform:
1. **Direction A, the tour plays itself** (README "The idea", "Order of the stops", "One stop: motion", "States and rules"): six stops in mountain order, each draws its line, the star lands, the number counts up, story bar head with counter `3 / 6`, play and pause, stop on touch, manual mode, no autoplay with Reduce Motion or a screen reader, a clean end and replay. No new Stage call if you can avoid it; an additive one is allowed only for C-1 (tell the manager at once, the architect checks).
2. **C-1, the camera bug** (a bug class fix, no canvas needed): the camera does not centre on the new lifts and the carpet and the picture stays on the Kobi side. Suspected cause, read from code and not reproduced: `WnFrame.show` waits a fixed 650 ms after `backToFront()` and tries once, `PictureStage.turn()` ignores a second turn while one is running, `framePoints` returns false unless the face is the front, `showKeys` never turns the face. Reproduce it first (a QA scene with a real quick swipe from Kobi 3 to the lifts), then fix: wait for the turn instead of a timer, drop a stale retry when the shelf moves on, hand over to the live model when the points are not on the front picture. The iPhone has the same pattern (`WnLayer.swift`).
3. **Card texts** (C-2 to C-4, C-6; README "Cards: what each says" and "Text fit"): the title is never the caption, units only `מ׳` and `ק״מ`, no filler, the T-bars as two rows, the night card and the snow card as drawn. Add the test the README asks for: every card key laid out at 136 dp in he, en, ru, ka with the app's fonts must not cut a word.
4. **Shelf head** (C-7, C-8): the story bar and one row; the Kobi side pill and the compass hidden while the tour plays and floating above the head when paused; outside the tour the compass sits above the shelf head, not over the counter.
5. **Removals** (README "Removed from the tour"): only the six MTA-announced items remain. Kobi 2, New Goodaura 3 and "Before you go" (its card, the WN7 sheet, the insurance, Premium Skipass, price, opening, cameras tile) go, with their approximate routes and keys. The T-bars, the carpet and the lighting say `בהקמה, לפי MTA`; no card says open or running.

## Shared files: who owns them

Two builders, one set of shared files. **The Android builder owns them and pushes a first commit with only the shared changes, within the first stage of work**, then messages the manager and the iPhone builder (the manager gives the id): `site/data/whats-new.json` (remove `kobi-2`, `new-goodaura-3`, `before-you-go`; the night item's refs become `["New Goodaura"]` with no routes; snow drops `new-goodaura-3`), `site/data/new-routes.json` (remove the two entries), `tools/build-new-routes.py`, `tools/check-map-data.py` with its baseline and fixtures (the gate must still pass and keep its rules), `tools/fixtures/approx-routes-use.json`, the `new`, `snow` and `missing[]` parts of `site/data/runs-and-lifts.json` (Kobi 2 and New Goodaura 3 must not be marked new anywhere; if `missing[]` is still read for something else, keep the entries and say why), and `i18n/strings.json`: delete the keys in the README list, add the new keys from the README "Strings" table in four languages (ru and ka for the content check), then run the generators with scratchpad outputs only (never overwrite `i18n/strings.json` by running a generator; a generator's first argument is an output file). The iPhone builder starts from `main`, works on native code, and merges the Android shared commit when it lands; iPhone-only keys are its own, in the `app` area.

The apps bundle `site/data` at build and refresh it from the live site; the live site changes only when Pini asks for a deploy (decision 93). So the data change reaches users with a store build or a deploy, never by a push.

## Binding rules

- Accuracy rules 1 to 5 and decision 110: approximate routes only for the six items, own look, never traced, no MTA image or pixel stored, never used for the ski day, film, profile, sort or share. Guns are never called new. No card says an item is open.
- Four languages from `i18n/strings.json`; native Hebrew, short, no explanatory filler; ru and ka are marked for a native check.
- Performance: nothing allocates per frame, nothing runs while paused or closed; do not measure on an emulator and call it a phone: say what was not measured.
- Do not touch games, the food map, useful places or cameras beyond what a removal needs.
- Architect: no review needed for work inside the approved Stage calls and data shape. A new Stage call, a new event, or a contract change stops you: message the manager first.

## Process

- The manager registered your row in `docs/STATUS.md`. Add the `docs/PARITY.md` changes in the same commit as the code, and one log line (three lines at most) when you finish.
- Android: `./gradlew :app:testPreviewDebugUnitTest :app:assemblePreviewRelease` before a push, `android` on the branch, then a manual `android-qa` run with `auto` (and scenes for every stop of the tour, the end, the camera case of C-1 and a swipe), and look at the screenshots. The cloud has no Android SDK: CI is the compiler.
- iPhone: `swift test` for `GudiCore` on Linux before every push; `ios.yml` push run is the compiler; `workflow_dispatch` with `shots=<list>` renders scenes from `app/ios/qa/shots/<name>.txt`; look at the screenshots of what you built.
- Never claim something works that no run showed. Not on a phone or a device unless a run measured it.
- Stop at about 200K tokens, push, and send the manager a report of at most ten lines: branch, head, CI runs, what is built, what was seen, what differs from the boards, what is not verified.
