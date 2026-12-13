# Launch feedback fix 2: the drag problem is NOT fixed (L-6 again)

Date: 13.12.2026. Owner: the manager (`session_01SJ69hvPgsv988fpVSzFq8z`). Builder: one Opus session, branch `claude/launch-fix2-drag`, branch only (the manager merges after CI is green). You may dispatch `android-qa` runs on your own branch (the manager allows it for this task); read only the failing or relevant steps, never full logs.

Read `CLAUDE.md`, `docs/STATUS.md`, `docs/handoff/2026-12-13-launch-feedback-build/FIX1-BRIEF.md` and the ledger rows L-5 and L-6 in `docs/handoff/2026-12-09-launch-feedback/LEDGER.md`.

## What happened

Fix 1 (merged, `2c152db3`, preview `0.1.1324`) changed where the food pins read the camera pose and drew the picture with the same exact transform. Its unit test (`MarkPoseTest`) and QA drift step pass. **Pini then tried the preview on his phone and says the drag problem is not fixed** (13.12.2026, about 21:30 local; build most likely `0.1.1324`, not confirmed). He sent three screenshots taken **in the middle of a finger drag** on the food screen (chip `All`): `fix2/drag-1.jpg`, `drag-2.jpg`, `drag-3.jpg` in this folder (our own app on his phone; the first two carry the Samsung screenshot toolbar).

His words (Hebrew, paraphrased): the marks are very unstable when the map is moved, one moves away from the place of the other, and the lift marks sway the same way.

## What the manager measured on the three screenshots

Colour-mask centroids of two marks, in screen px (720 wide):

| shot | Ice Bar pin | location pin | offset between them |
|---|---|---|---|
| 1 | (236.0, 618.0) | (297.9, 524.2) | (61.9, -93.8) |
| 2 | (233.0, 632.1) | (295.9, 536.2) | (62.9, -95.9) |
| 3 | (295.0, 593.1) | (349.9, 504.2) | (54.9, -88.9) |

Between shots 1 and 3 the two pins moved (+59.0, -24.9) and (+52.0, -20.0): 7 px and 5 px apart, so they did not move rigidly together (a zoom change would scale their offset evenly; this is 11 percent in x and 5 percent in y). The picture's own features (the brown tree-like smear at the bottom) look like they move by a different amount again; a phase correlation of the bottom region could not settle it (blurred, low contrast). Treat these numbers as hints, not proof; reproduce it yourself.

The tester line in the shots changes between `kobi init set=true rev=2f9091ad79 ... images=7 layer=true have=7` and, in an earlier screenshot (13.12, before fix 1), `kobi draw key=k:noon 1170x2532 at=-61.0,-260.2 k=2.2123663 dst=862x1867 alpha=0.936 a=0.936 dx=4.3`. That second line says the picture was being drawn **with a face shift (`dx` 4.3) and an opacity below 1 (`a` 0.936)** while Pini only dragged: a face transition (slide and crossfade between the Kobi face and the front face, or picture to live swap) running during an ordinary pan.

## Hypotheses, in the order to test them

1. **A transition runs during the drag.** `PictureStage.paintFace` draws the picture and its layer with `pl.x + dx` and opacity `a`, but the food pins (`LiveFood.kt`) and any other overlay use the unshifted pose, so every mark sits `dx` px off the picture while the face moves, and the offset changes as it slides. Find what starts the face transition during a pan (the screen turning to the Kobi side as the camera crosses the ridge? the picture to live swap? a re-`init`, the log says `init` is being logged again?) and whether it should run at all on this screen.
2. **Two sources of the pose.** The picture draws an eased or flung pose while marks read the raw gesture pose (or the reverse), or a fling keeps moving one and not the other.
3. **Frame phase.** Marks read state at layout, the picture at draw, and the pose is written between them.
4. **Surfaces.** If the live model (a separate GL surface) is under the Compose marks, one frame of lag is inherent; check which path the food screen takes on Pini's phone (the tester line says picture stage; confirm).
5. Anything else you find. Do not guess: show the cause in code and in measurements.

## What to deliver

- Reproduce it on the emulator with **real input events** (`adb shell input swipe` and `adb shell input draganddrop`, with `screenrecord` or a burst of `screencap` taken **during** the swipe, not after it rests) and measure, per frame, the offset between a pin and the run line or lift station it belongs to, and between the picture feature and the layer. The old drift step only measured at rest after a programmatic pan, which is why it passed.
- Fix the cause. One pose, one transition state, used by the picture, its layer and every mark. If a face transition should not run during a pan, stop it.
- Acceptance: with the new QA step, the largest per-frame offset between any mark and its picture feature during a drag is under 1.5 px on the emulator; report the numbers before and after.
- Check iPhone by reading (`ShellLayers.swift`, `FoodScreen.swift`) for the same mismatch between a transition offset and the overlay; fix it on the branch only if it is plainly the same bug.
- Rules as in `FIX1-BRIEF.md`: no new strings, no look change, `docs/PARITY.md` only your own cells, branch only, CI (`android`, `iOS`) green before you report. Send the manager at most ten lines: the real cause, the measured numbers before and after, what is not verified (a real phone).
