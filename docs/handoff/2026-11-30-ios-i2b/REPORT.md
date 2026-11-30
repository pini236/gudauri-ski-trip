# I2b report, branch `claude/ios-i2b`, not merged

Built (compile green; the manual gate run is named at the bottom):
- Metal terrain, sky, far horizon at the seven lights + night; pure rules, fixture, Android test-only change (slice 1).
- Gestures (pan, pinch, rotate via `Moves`), tap picks the nearest run, 1 s turn between sides (+3.5 deg pitch), selection moment (veil .42/.62, light down the run 600 ms, camera 600 ms from 300 ms), side by seen share.
- Chosen run stands out: the rest of the lines step back to 45% under the veil.
- The far ground: `GudiDomain/Stage/LiveRing.swift` (grids, mesh, bend, cast shadow, tests), zlib in the app (`LiveRingFiles`), ring shader, relief map, band texture, front seam in the terrain shader, model mesh bent to the ring.
- Names: `overlay(labels:)` returns places and ridge visibility (the four peaks and the village); the layers above (I2a-2/I3) draw them. Village lit dots drawn by the overlay.
- `StageSwapper.swift`: the swap path from `StageSwap.plan` (snapshot, free, build, wait for drawn, fade), for the shell to own.

Differences from Android, on purpose: runs and lifts are a projected SwiftUI overlay (not drawn in the shader, so a ridge does not hide a line); opening camera uses the code values 0.82 / 30 deg; no `modelBand` shadow (the model keeps its own shadow near the edge); the band's grey planes are read through ImageIO in device RGB (a grey-gamma shift is possible: check the seam in the shots).
Unmeasured/unverified: 30 fps on an iPhone 11 class device; the ring shadow's 150 ms budget on a phone; the snapshot of `StageSwapper` (nothing wires `takeSnapshot` yet, that is the shell's).
Not here: the shell (dock, pill, hints), picture details.

Gate: manual `shots=live` run 46506683259 green (app tests, ten live shots) on head 248706c (this report line is the only later change). In the Kobi view the overlay lines are visible through ridges (no occlusion), as listed above.
