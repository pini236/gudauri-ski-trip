# iPhone part I1a: the `peak.json` pipeline, the stage rules and the shared-fixture pattern (decision 91, big task 1)

No screen in this part. It lays the data and the pure rules that the picture stage (I2a) stands on, so that I2a can start from tested numbers.
Read first: `CLAUDE.md`, `app/ios/CLAUDE.md`, `app/ios/qa/system-boundaries.md`, `docs/STATUS.md`, the architect's row "iPhone redesign, Gate 0" in `docs/ARCHITECTURE.md` (binding: sections (b) assets and (d) rules),
`docs/handoff/2026-11-30-ios-parity/PLAN.md` (part I1, the I1a half) and the `AUDIT.md` rows A-008, A-009, A-011, A-012, A-037 (grep them).

## What to build

1. **The data pipeline.** `tools/build-ios-data.py` (only that tool; never touch Android's `tools/build-app-data.py`) copies from the one source in `site/`: `site/data/peak.json` (`schema: 1`, never `peak-poc.json`),
   the packaged picture set (the seven `hero-*` and the near set, up to 1.2 MB packed), the live-model textures, and the seven run-button thumbs (about 42 KB), exactly the files Android packages
   (find how in `tools/build-app-data.py` and `app/android/app/src/main/assets/redesign/`). They land in the iOS bundle where `GudiData` already finds packaged data. Add a size gate (pictures at most 1.2 MB packed,
   the whole addition about 3 to 4 MB) that fails the build, and keep `tools/check-ios-*` green. WebP is decoded by ImageIO, so no new dependency.
2. **The contract in `GudiCore`.** In `GudiData` / `GudiDomain` (no UIKit, no SwiftUI): the Swift types for `peak.json` (views front and kobi, the F and C tables, `proj`, `rev`, bytes and sha256 per image, the depth grid, the pick cases),
   the projection (`toScreen`) and the pick rule (`StagePick`: the named run whose projected line passes nearest the finger within the contract radius, never a point behind a ridge or the eye, ties keep list order).
   Android reference: `redesign/PeakContract.kt`, `PeakData.kt`, `PeakGeo.kt`, `Stage.kt` (`StagePick`, `StageRules`). **Use the contract radius from `peak.json`; the handoff says 22 dp, the Android code says 24 dp: take what the file says and report the disagreement.**
3. **The light rule.** Which picture shows is decided by the sun, not the clock: sun altitude at or above 1 degree = the nearest of the five day pictures by height and direction; between 1 and -9 degrees = `blue`; lower = `night`; the app's
   day/night switch forces `morning` / `night` (reference `redesign/PeakLight.kt`, `AUDIT.md` A-008). A pure function with a unit test.
4. **Fixtures read by both suites** (architect (d)). `tools/fixtures/peak-projection.json` already exists: the iOS test reads it with the same tolerance as Android (half a pixel). Add `tools/fixtures/peak-light.json` (the light rule, values taken from Android's tests) and
   `tools/fixtures/stage-pick.json` if the pick cases are not already inside the projection fixture. **Both test suites read these files:** the iOS tests in `app/ios/Packages/GudiCore/Tests/`, and the Android unit tests
   (`app/android/app/src/test/java/io/github/pini236/skiapp/redesign/StageTest.kt`, `PeakGeoTest.kt` and a new light test) switched to read the same JSON instead of inline numbers (test files only, no app code; register the row "Android: stage tests read shared fixtures" in the STATUS table).
   Write `tools/fixtures/README.md` (one page): the pattern for the next parts (a rule's values live in `tools/fixtures/<rule>.json`, both suites read it, a rule change goes through the fixture, only pure rules, no code sharing).
5. Nothing else: no stage, no Metal, no SwiftUI, no strings, no fonts (that is I1b).

## Process

Branch `claude/ios-i1a` from `main`. Register the iOS row in `docs/STATUS.md` ("iOS: I1a") before starting and push it to `main`. Every closure that goes to a system API is `nonisolated static` with a side-queue test (`app/ios/qa/system-boundaries.md`), though this part should have none.
Run `swift test --package-path app/ios/Packages/GudiCore` before every push (Swift for Linux is under `/opt/swift/.../usr/bin`); then wait for `ios.yml` and the Android `unit-tests` on the branch and read only the failing step.
Report to the manager session `session_01SJ69hvPgsv988fpVSzFq8z` in at most ten lines: what changed, the run ids and sha, the disagreements you found (radius, light key names), and what was not tested. The manager merges. Not tested on a device: say so. Sonnet, medium effort.
