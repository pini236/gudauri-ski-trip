# I2b report (slice 2), branch `claude/ios-i2b`, not merged

Done (compile green, manual `shots=live` run 46497537102 green on head `cd1105a`, app tests green):
- Metal terrain, sky, far horizon at seven lights + night (slice 1); pure rules, fixture, Android test-only change.
- Gestures (pan, pinch, rotate via `Moves`), tap picks the nearest run (28 pt), 1 s turn between sides (+3.5 deg pitch at middle), selection moment (veil .42/.62, light down the run 600 ms, camera 600 ms from 300 ms), side choice by seen share.
- Runs and lifts drawn as a projected SwiftUI overlay (Scene3D draped lines), not in the shader: they are NOT hidden behind ridges.
- QA shots `live-run`, `live-run-night` added. The chosen-run shot framing looks too close and the run is not clearly different from the rest: needs a look/fix (Framing box or timing of the shot).

Not done: ring + seam band (ring.json, ringrelief, ringband), names, village, StageSwap wiring in LiveStage (release() exists), shader drape (occlusion), 30 fps unmeasured, Kobi side shot not re-checked.
