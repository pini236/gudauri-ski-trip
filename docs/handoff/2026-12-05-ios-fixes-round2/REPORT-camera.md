# Report: camera, pager and 3D (I-40, I-53, I-54, I-55)

Method: code read of the iPhone files against Android (`LiveRunFull.kt`, `PictureStage.kt`, `LiveView.kt`). Nothing run on a device; compiled by CI only.

## I-53 pager direction: real bug (both languages)
`RunCardView.swift` put the next card at the start side and committed it when the stack was dragged *toward* that side. The neighbours sit inside the dragged stack, so dragging toward a card moves it away. The same logic exists in `LiveRunFull.kt` (Android): to check there, not touched.
Fix: next card at the end side (right in English, left in Hebrew), which is also the direction the dots run; swiping toward the start brings it in. Order of cards and dots was already consistent with the order list (dot index grows toward the end side).

## I-40 run card does not frame the run: real bug (picture stage)
Android `PictureStage.pickKey` and the tap call `frameKey(key, CHOSEN_FREE .6)`. iPhone `PictureStageModel.pickKey` and `tap` only select; nothing framed the run (only the shelf and film did). Also the picture stage ignored `free` in `frameRunAbove` and had no glide, and the shell had no S07 re-frame when the card goes full.
Fix: `frameChosen` on pick and tap (112 pt guard, top 60 percent), a 450 ms glide (cut with reduced motion), `frameRunAbove` honours `free`, and the shell re-frames on `runFull` change (236 pt rule, as `LiveMountain.kt`). The live stage already framed on `choose`.

## I-54 no approach on switching to 3D: real parity gap
Android starts the live view 25 percent further and with 80 percent of the pitch, then approaches in 2.2 s. iPhone opened at the final view. Fix: same move in `LiveStageModel` after load (skipped in the QA run with `qa.run`).

## I-55 jumps in the 3D model: partly confirmed
Cause found: the drag, pinch and rotate run as simultaneous gestures; the drag's point is the middle of the fingers, so it jumps when a second finger lands or lifts, and the camera is panned by that jump. Fix: the drag is ignored while a pinch or turn is on and re-baselines when they end.
Not found: wrong direction, slowness (Pini reported neither). Not checked on a device: frame rate. Parity gap, not built: Android has a two-finger tilt; iPhone has none (needs Pini's word, not in this scope).
