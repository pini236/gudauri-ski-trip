# I2a-2 report (picture stage, second half)

Branch `claude/ios-i2a2`. Not compiled locally (no Swift in the cloud): the compile-only Mac job and the manual `shots=stage` run decide.

## What changed
- `PeakContract` parses `details`, `shadows`, `names`, lift `towers/cabins/stations` and the `zoom` view (from_hero, details, shadows, lift extras).
- `GudiDomain/Stage/StageMoment.swift`: moment timings and frame, ease, close-up rule, run marks (`RunMarks` from the run's lines + terrain + the view projection, slope class per 10 m), beads/arrows/night beads, names layout, sign text. Numbers in `tools/fixtures/stage-moment.json`, read by `StageMomentTests`.
- `Gudi/Stage/`: `StageLayer.swift` (all layers), `StageLabels.swift` (names, km numbers, sign as SwiftUI text), `PictureStage.swift` (moment, close-up, lift, ring), `PictureStageView.swift` (canvas incl. near picture with bottom fade).
- `tools/build-ios-strings.py` no longer skips `poc.*` (test added).
- QA: `stage.txt` has moment frames (300/600/2000 ms), near and far runs by day and night, names in he/en/ru/ka, zoomed names.

## Decisions to know
- `peak.json` has no `sel` and no near-run list. Slope pieces are built on the phone from the run's geometry and terrain (`RunFacts.sample`). A run has a close-up when all its far points, moved by `from_hero`, lie in the near frame with 20 pt slack: this gives Android's twelve runs exactly (tested, macOS only because the contract needs Compression).
- Android's side of the fixture (reading `stage-moment.json` in its tests) is not done; its numbers stay inline in `PeakScreen.kt`.
- Gondola cabins: lift kind gondola, cable_car or mixed_lift.

## Not done / not tested
- Mid-moment switch between a near and a far run animates from the free view (Android's `startPlace`) is not ported; the first choice and near-to-near are.
- Nothing on a device; 30 fps unmeasured. Corridor blur uses SwiftUI blur on a destination-out layer: to be judged in the shots.
