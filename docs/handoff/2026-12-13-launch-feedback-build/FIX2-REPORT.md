# Fix 2 report: the marks swam against the live mountain while dragging (L-6)

Builder `session_017QrNw6qPa7A3551NKYEYxK`, branch `claude/launch-fix2-drag`, 13 to 14.12.2026. Not tried on a phone.

## The cause (Android)

The food screen runs on the live model (A3), not on the picture stage; the `kobi init` tester line in Pini's shots is only
the last diagnostic note. The live model was a `GLSurfaceView`, and the marks over it (food pins, station marks, names,
the flag) are Compose. Three things made them disagree while the map moved:

1. A SurfaceView's buffer reaches the screen on its own, apart from the window's frame, so the mountain and the marks of
   one moment were shown on different frames.
2. The camera's fling, moves and clamp were stepped on the GL thread, between the marks' read and the GL frame.
3. The marks were placed with the camera's pose (the gesture), not with the pose of the mountain frame on the screen. When
   the model draws slower than the screen, the marks run ahead of the mountain by whole frames.

Fix 1 measured only the app's own bookkeeping at rest, so it passed; its pan check had never run either: a bare `wait` in
`qa/run.sh` waited for the background logcat and hung the `redesign3` part until the 40-minute timeout.

## The fix (Android)

- `GLTextureView.kt` (new): the model's surface is a TextureView, part of the window's frame, with the subset of
  GLSurfaceView's interface the live model uses (one GL thread, on request only, events, pause, context loss).
- `LiveView`: the camera moves only on the UI thread, once a frame (`frameStep`, the frame's clock); the GL thread only
  reads it (`LiveRenderer.stepCamera`, `clamp`).
- Every mark projection (`toScreen`, `overlay`, `screenTop`, `pick`, `spotOf`) uses the pose of the model frame the
  TextureView shows (`shown()`): the GL thread publishes each frame's pose when it hands it over; a window frame holds the
  next hand-over until it is drawn (`holdSwaps`), and takes the newest pose only once the TextureView will take that frame
  (its frame-available message has run), else the pose it shows (`onSurfaceTextureUpdated`).
- `StageSnap` reads the TextureView's bitmap (was PixelCopy of a SurfaceView).
- Marks may lag the finger when the model draws slowly, but never disagree with the mountain.

## Evidence (emulator, `android-qa` part `redesign3`, software GL)

A QA-only probe: the renderer draws a 20 px magenta square at a model point in its own frame, the food screen a cyan one at
the same point (30 px right) placed as a pin; `qa/dragmark.py` reads raw screen shots taken during real `adb` swipes.

| | screen gap mid-drag (max) | at rest | app drift reading |
|---|---|---|---|
| before (fix 1 code) | 51.0 px (98 px in the mid-pan shot) | 0.0 | 113.3 px |
| TextureView + wait only | 314.9 px | 0.0 | 127.4 px |
| marks on the shown pose | 60.2 px (one frame ahead) | 0.0 | 0.0 |
| + frame-available ordering | 111.6 px in 1 of 9 shots, 0.0 in 8 | 0.0 | 0.0 |
| + hold the hand-over | 0.0 px in 9 of 9 (one log error going to the background) | 0.0 | 0.0 |
| + pause waits for the GL thread, the take is the newest frame (final, `2742fe7`, run 49195344035, part green) | **0.0 px in 9 of 9** | 0.0 | 0.0 |

The step now fails over 1.5 px. Not measured: a real phone, frame cost on a phone (the hold can delay a model frame by up to
one window frame), the day film and the swaps between the picture and the live model on a phone.

## iPhone (read, not changed)

The same class of bug is plausible: `LiveMetalView` is an `MTKView` that presents with `cb.present(drawable)`, apart from
the SwiftUI overlay's Core Animation transaction, and the overlay reads the model's current camera. Not measured and not
reported by Pini, so not changed here. The usual fix: `presentsWithTransaction = true` on the view, and in `draw` commit,
`waitUntilScheduled()`, then `drawable.present()`, so the drawable is shown with the overlay's transaction. Recorded in
`docs/ROADMAP.md`, small items.
