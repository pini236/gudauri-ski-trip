# Crash and hang hunt report (GUDI-IOS-4 / I-57, GUDI-IOS-3 / I-58, GUDI-IOS-2 / I-56)

Branch `claude/ios-crash-hunt`. No certain cause named: the build 86 frames have no symbols. Nothing was run on a device; there is no Swift toolchain in the cloud
session, so the new tests (`CameraNonFiniteTests`) are verified only by the `iOS` push run.

## What the evidence allows
- Sentry frames of GUDI-IOS-4 (read with the connector): main thread, UIKit gesture recognizer, SwiftUI gesture callback, then 3 app frames (no names).
  The SwiftUI names around them (`_setThreadLayoutData`, `CoreViewSubviewsCount`) are nearest-exported-symbol guesses of private frames, so "layout pass" is not proven.
- `LiveStage.swift`, `Orbit.swift` and the gesture wiring did **not change** between build 85 and 86 (the 86 diff has no Stage change besides `PictureStage`),
  so the trap is in code that existed before; I-16/I-30 (a tap flies to the run) only added one more caller of the camera math.
- The only gesture-reachable trap class I could show in the code: a NaN or infinite value reaching `Int()` or an unbounded loop in the camera math
  (`Terrain.elev`, `Relief.elev` already fixed for build 89; others below). I could not find where a NaN first appears (the camera
  and the touch values look finite on every path I read), so this is hardening, not a proven root cause.

## Changed (one commit)
1. `Moves.pan / zoom / rotate`: a non-finite camera, touch or size (zero width or height) returns the camera unchanged.
2. `Lens.hit`: a non-finite ray or range finds no snow (was: walked NaN into the terrain lookup).
3. `Moves.wrap`: `remainder`, non-finite is 0 (the old loops never ended on infinity or a huge angle: a main-thread hang).
4. `LiveRing.Grid.at` and `innerY`: `Int(Float)` on a NaN or infinite point trapped; now clamped to the corner (the same class as `Terrain.elev`).
5. `LiveCamera.seen`: `Int(len / 30)` with a huge finite length overflowed `Int`; now capped at 2,000 steps.
6. `LiveStageModel`: a camera that went non-finite goes back to the opening view at the start of a drag, pinch, rotate and every frame.
7. Tests in `GudiCore`: `CameraNonFiniteTests` (all of the above).

Ruled out (read, fine): `Shelf.tickAt`, shelf and tick-strip indices (`indices.contains`), `StageSign` layout math (`min`/`max`/`offset` only, no `Int`),
`Relief2D` `UInt8` (input is a pixel, always finite), `Orbit.lerp` (all durations are non-zero constants), `fly` and `play`, `Framing.fit` loops (bounded), `ForEach` ranges in the shell changed in build 86.

## Task B: the launch hang (GUDI-IOS-3)
Sentry shows no app frame (the SwiftUI graph itself took 3 s) on a development-kernel iPhone16,1 with 179 MB free: most likely an Apple review or beta device
under memory pressure, one event. Synchronous main-thread work I found at launch:
`Strings.load` (a 1 MB JSON decode, 2,173 keys, in `GudiApp.init`), `AppModel.init` (the 61 KB runs decode, small files), `ShellView.load()`
(`RunsData` and `WhereAmI` built on the main actor from the terrain, the 14 KB videos file, and the **580 KB `peak.json` read and parse**).
- **Changed (safe, small):** `peak.json` is now read and parsed in `Task.detached` (`PeakContract` is `Sendable`); the first frame no longer waits for it on the main thread.
- **Not changed, proposal:** `Strings.load` is needed before the first text is drawn, so it cannot simply be deferred; a lazy per-language decode (only the current language's
  strings first) would cut it about in four and needs the architect (contract of `Strings`). `RunsData` and `WhereAmI` could be built in the detached terrain task
  once `RunsData` and `WhereAmI` are `Sendable`-clean (`WhereAmI` is an `@Observable` `NSObject`, so build the pure part off the main actor and wrap it).
- Not provable from here that any of this was the 3 s; a profile on a low-memory iPhone is the real test (Instruments, App Launch).

## Still uncertain
- The first NaN source. Build 89 (with symbols) will name the frame if it happens again; look at GUDI-IOS-2/4 events on 1.2.1.
- The device of GUDI-IOS-3 is not a typical user.
