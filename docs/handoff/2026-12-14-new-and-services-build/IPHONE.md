# iPhone: new this season, useful places and live cameras

Opened by the manager on 14.12.2026 (Pini: "as soon as Android finishes, start the iPhone, do not wait for me"). Read `BRIEF.md` in this folder first: the authority, the binding rules and the two scopes are the same; this file only says what is different on the iPhone. Models: Opus only (no Fable). Branch only; the manager merges.

## Two sessions, two branches

- **I-W (new this season)** on `claude/whats-new-ios`, started from the head of `origin/claude/whats-new-android-2`. That branch already carries the data and the shared files, so you read the same ones: `site/data/whats-new.json`, `site/data/new-routes.json`, `tools/build-new-routes.py`, the gate change in `tools/check-map-data.py`, `tools/fixtures/approx-routes-use.json`, the `app.wn_*` strings and the `docs/PARITY.md` rows (all say "gap, owner next": those rows are yours to close). `tools/build-ios-data.py` already copies the two data files; check that they reach the app bundle.
- **I-S (useful places and live cameras)** on `claude/services-ios`, started from the head of `origin/claude/services-android`: `site/data/services.json`, `tools/build-services.py`, the `app.useful_*` and `app.cams_*` strings, and its PARITY rows. `tools/build-ios-data.py` does not copy `services.json` yet: add it (small hunk).

Do not edit the shared data files or the gate. If you find a data or string problem, send the manager a message (the Android builders may still be changing a hunk). New iPhone-only strings go to `i18n/strings.json` in the `app` area in four languages; Russian and Georgian are marked for the content check.

## What to port

The behaviour and numbers come from the canvas, not from the Android screenshots. Canvas `https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2`: page `new` (boards `WN00` to `WN20`, round 4 is the current look: hollow approximate lines, hollow new lifts with tower ticks, the four-point star mark and the capsule when near or selected) and page `svc` (`SC00` to `SC13`, round 3). The specs are `design/handoff/2026-12-13-whats-new-2/README.md` ("Round 4" overrides the earlier rounds) and `design/handoff/2026-12-13-services-layer-2/README.md` ("Round 3"). Pini was told that the iPhone has no snow caps on pins or cards; if a board seems to show one, the board is wrong, ask the manager.

Compare against the real iPhone app, not against the old site: every screen you touch is checked side by side with the `ios.yml` screenshots of the same screen (menu, shelf, run card, food map, lift sheet, season sheet). The iPhone Hebrew menu sheet lays out left to right today (a known open item, ledger of the iPhone fixes): do not copy it, and tell the manager if it blocks the new tiles.

The pure rules port from Android (`whatsnew/WnRules.kt`, `WhatsNew.kt`, `services/Services.kt` on the two branches): lens order, what a card may show as a number (MTA only, never computed from the line), mark anchor, slide and merge rule, services grouping. Put them in `GudiCore` with tests over the same fixtures and the real data files. Nothing here may use an approximate line for the ski day, the film, the profile, steepness, rank, sort, navigation or the share image (the architect's condition, the cases are in `approx-routes-use.json`).

The Stage is Metal. The picture stage and the live stage each need the approximate-line layer in the casing, colour, core look of round 4, widths scaled to the measured lines at the current zoom (read-only zoom value, additive; the Android builder did the same with `zoomNow()` and `lineScale()`). Marks are placed from the same pose the picture and the model are drawn with (see fix 1 and fix 2 in the log: marks that read a newer pose than the drawn frame drift while panning). Do not touch `Games/`.

## Binding rules (unchanged, repeated)

No invented geometry beyond decision 110's approximate routes: own look, never presented as measured, no MTA image or pixel coordinates stored. OSM credit "© OpenStreetMap contributors" in About and credits for `services.json`. The 112 row only opens the dialler (`tel:`), nothing calls on its own. Cameras are a link-out to `https://mta.ski/en/resorts/gudauri-kobi#webcams`: no embedding, no stored pictures, no positions, no live state until a server reading exists. No analytics event without a row in `docs/GROWTH.md` first. Text is native Hebrew, short, no explanatory lines.

## Process

- Register nothing new: the manager already added your row in `docs/STATUS.md`. Add a PARITY row change in the same commit as the code, and one log line (three lines at most) when you finish.
- No Swift compiler in the cloud except Linux `swift test` for `GudiCore` (`/opt/swift/.../usr/bin`): run it before every push. The compiler for the app is `ios.yml` (push runs the build; `workflow_dispatch` with `shots=<list>` renders screenshots from `app/ios/qa/shots/<name>.txt`, one list per area; add yours there). Look at the screenshots of the screens you built, and report what you saw and what you did not see.
- Never claim something works that no run showed. Not on a device, frame cost, memory and VoiceOver are unmeasured unless a run measured them; say so.
- **Nothing goes to Apple or TestFlight.** A TestFlight build needs a full green `ios.yml shots=all` on the same code (`tools/check-ios-same-code.sh`) and Pini's word; the manager does that after both iPhone branches and the Android work are merged.
- Stop at about 200K tokens, push, and send the manager a report of at most ten lines: branch, head, CI runs, what is built, what was seen, what differs from the boards, what is not verified.
