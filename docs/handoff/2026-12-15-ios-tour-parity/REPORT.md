# iPhone tour parity: report (15.12.2026)

Builder `session_017QrNw8PiYL79hqGvmcgVmP`, branch `claude/ios-tour-parity` (not merged, not on a device). Evidence and numbers: `COMPARE.md`.

## What was wrong and what changed

**Main cause (run 49498951098 proves the fix):** the WN layer, the lift flags, the location dot and the QA ring drew in the safe-area space while both stages answer `toScreen` in full-screen points: everything new sat one top inset low (62 pt on the CI 16 Pro, 47 pt on an iPhone 13). Fixed with `.ignoresSafeArea()`; the readout's `space` gap is 0; the red Tatra 1 probe lies on the stage's own Tatra 1. The live model also got `setQuiet` (it was a no-op on iPhone): its own lines step back to 0.4 while the tour's lens is up, as Android.

| # | Item | Cause | Change |
|---|---|---|---|
| 1-3 | Tatra 3, night, snow "not in place" | The iPhone tour ran on the painted picture; Pini's Android runs on the live model | The tour brings the live model up as a moment (`temp = "tour"`), waits up to 5 s for its first frame; picture only as fallback (`ShellLayers.tourStage`) |
| 4 | Kobi 3: a wrong line, then the live model | Live `showRun("Kobi")` frames from the front heading (grazing view, the zigzag); the turn came only after the settle gave up; the WN layer also drew over the swap snapshot | Kobi stop on live: turn to the Kobi face first, wait, frame Kobi 3's own points (`WnFrame.kobiOnLive`); no WN drawing while a snapshot is up or the stage has not drawn; picture fallback draws no Kobi line |
| 5 | Slower than Android | The Kobi hand-over (up to 6 s) and a fallback turn (2.1 s); the picture's chosen-run fade | Gone with the tour on the live model; `WN-PACE` log per stop |
| 6 | Menu cards | Withdrawn by the manager (already equal) | Reverted, no change |
| 7 (P-9) | Season sheet text out of the tile | The sheet measured its height inside the 340 pt the sheet first proposed, squeezing the tiles | Sheet sized from its ideal height, tiles equal in a row, head subtitle wraps (3 lines, 6 at accessibility sizes); `SEASON-H` log; shots in he, ka, ru, ax2, xxxl |
| 8 (P-10) | Shelf chip order | Night and snow led with "new" | new (while `newFirst`), sorts, night, snow; new last after; `SHELF-CHIPS` log |
| 10 | Cameras web view boundary | No row | Row added in `qa/system-boundaries.md` (main queue by design; SDK types are `@MainActor`, so `nonisolated` would not compile and a side-queue test does not apply) |
| 11 | Night lit line | | Reader for `litLines[]`, item `litLines` and `place`, glow, lamps and framing from the lit line with `refs` fallback, night card names `place`, night lens shows the night card; uses gated by `litCases`; pinned tests (unknown key ignored, never a route, fallback) |
| 12a | Head at the end edge, entry on the cover | Head was already end-aligned; the shelf kept its last middle card when reopened | The "new" lens always opens on the cover; `WN-HEAD`, `WN-TOUR` log lines |
| 12b | Georgian caption on two lines | 141 pt in a 136 column | Caption steps down to fit (min 10.5); night facts too (min 13); both pinned in `WnTextFitTests` |

New checks in the QA readout (`WN-FRAME`): `nbr k/n` (nearest real run or lift in metres = nearest on screen) and `shape` (affine-fit residual, limit 0.10).

## Numbers (run 49483198235)

Picture fallback: carpet, T-bars, Tatra 3, night, snow all OK; nbr 2/2, 2/2, 3/3, 3/3, 12/12; shape 0.006, 0.003, 0.017, 0.006, 0.027. Live default path: all OK, shape 0.012 to 0.068. Kobi 3 on the live tour path: not settled in that run (fixed after it; run 3 is the proof).

## Still open or not provable here

- Kobi 3 live proof and the night facts fit: runs after 49483198235 (see the manager message).
- Not on a device: live model speed and the hand-over on an iPhone 13 class phone; the workflow cannot pick another simulator (DevOps).
- `WN-PACE` timings: the CI artifact holds no app log, so the per-stop times on iPhone are not read.
- Android season sheet: not checked (no Android season shot in the artifact I read).
- A full `ios.yml shots=all` is needed before any TestFlight build.
