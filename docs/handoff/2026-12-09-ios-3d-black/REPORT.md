# I-67 and I-68: report (Opus builder, 9.12.2026)

Branch `claude/ios-3d-black` from `main`. No device and no Swift compiler here: the `iOS` workflow run is the compile. Not tried on a phone.

## Root cause (from the code)

Both rows are one bug on the live mountain (the Now/day screen, `Stage/LiveStage.swift`):

1. **The camera target was never kept on the model.** Android's camera clamps its target to the model box (`map/Camera.kt`, `tx.coerceIn(x0, x1)`); the iPhone map screen does too (`Map3DEngine.render`), but the live stage did not. `Moves.hold` (used by pan, zoom and rotate) intersects the finger's ray with a level plane and allows up to 40 times the camera distance; near the horizon (the Kobi side is pitched 17 degrees, so the horizon is on screen) one drag event can carry the target tens of kilometres, five rounds per event. Off the model there is nothing to see, a pan moves only the metres under one point, and the zoom stops at 10 km, so the mountain never comes back: **I-68**. Far enough out, the sky pass (`live_sky_fs`: `normalize(inv * ndc - eye)` in 32-bit floats with a huge translation) loses its precision and the frame is drawn black while the SwiftUI layers above stay alive: **I-67**.
2. **Pinch-out at the far limit slid the mountain away.** The pinch zoomed with `Moves`' own limits (250 to 32,000 m), held the point under the fingers at that distance, then cut the distance back to the stage's 10,000 m without moving the target back: every pinch-out step at the limit walked the target towards the edge (I-68, "cannot zoom out").
3. Lesser suspects, real in the code: a frame with no drawable was dropped and never asked again (the last picture, or none, stayed until the next touch); a command buffer error was never seen; nothing redrew after a memory warning or a return to the front; a non-finite camera (none found reachable after the elevation guard of I-56, but `min`/`max` keep a NaN) would draw black and hold every gesture for good.

Not found: GPU memory that grows with use. The live stage uploads its buffers and textures once per load and the shadows reuse their buffer.

## Fix

- `settle(from:)` after every pan, pinch and turn: a non-finite camera goes back to the step before (or the front view), one step moves the target at most one camera distance, the target stays inside the model box (as Android).
- Pinch factor cut to the stage's distance limits before the zoom; at a limit the pinch does nothing (no drift).
- `draw(in:)`: a non-finite camera goes back to the front view; no drawable: up to 20 retries 50 ms apart.
- GPU errors: `addCompletedHandler` (built `nonisolated static`) reports the error code; a breadcrumb `stage` / `live: gpu error <code>` (no identifying data, through `CrashScrub`), a redraw; three within two seconds each and the shell rebuilds the live stage (`StageSwapper.rebuildLive`: new view, queue and resources, the camera put back).
- Memory warning (breadcrumb `live: memory warning`) and coming back to the front: a redraw.
- `Map3DEngine.render` (the map screen and the replay): a non-finite camera re-frames the mountain (it already clamped the target).

No visual change when nothing fails. The ledger rows live on `claude/ios-fixes-round3` only, so they are not edited here: set both to `FIXED-BRANCH (claude/ios-3d-black <sha>)` when merging. The intake session's early clamp commit `acde327a` (same idea, margin 4 percent, no step cap, no pinch fix) can be dropped: this branch replaces it (keep one, they touch the same lines).

## To check on a phone

Pan hard towards the horizon on the Kobi side and at the edges, pinch out at the far limit, switch the views many times, background and return: the mountain must stay drawn and reachable.
