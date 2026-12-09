# iPhone 3D mountain goes black and gets stuck at the edges (I-67, I-68)

Owner: Opus builder, branch `claude/ios-3d-black` from `main`. Branch only, the manager merges. Nothing goes to Apple or a store without Pini.
Ledger: `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`, rows I-67 and I-68 (on branch `claude/ios-fixes-round3`; read the two rows only, with grep, the file is 100 KB).

## What Pini saw (iPhone, TestFlight 1.3.0 build 90, 9.12.2026)
- I-67: "if you play a lot with the 3D mountain the screen goes black". Photo in the ledger: the Now/day screen, the whole mountain area black, the top pill, side buttons and bottom bar still drawn. The UI is alive, the Metal layer stopped drawing.
- I-68: "if you pan on the map to the screen edges it gets stuck at the edges and I cannot go back or zoom out". Probably the same family: the camera ends up out of bounds, nothing is in view, gestures have nothing to act on.

## Where to look
- The live mountain (Now/day screen): `app/ios/Gudi/Stage/LiveStage.swift` (camera `LiveCamera`, `clampDist`, `mtkView(_:drawableSizeWillChange:)`, `isPaused`/`wake`).
- The map 3D: `app/ios/Gudi/Map3D/Map3DEngine.swift`, `Map3DView.swift`, `Renderer.swift` (`requestDraw`, `isPaused`, drawable size, command buffers).
- Find: a drawable or command buffer that fails and is never retried; a command buffer error status that is ignored; textures or buffers that grow with use (memory warnings); a camera target or pitch that can leave the model bounds (no clamp on pan or on the combined position), NaN or infinity in the camera math (the crash hunt already hardened some of this on `claude/ios-crash-hunt`, ledger I-57 and I-58, NOT merged: take what helps, read its report `docs/handoff/2026-12-08-ios-crash-hunt/REPORT.md`).

## What to deliver
1. A root cause from the code, written plainly (no device here, no Swift compiler: the `iOS` workflow run is the compile). If it cannot be proven, say which of the suspects are real in the code and fix every one that is.
2. A recovery path: if a frame fails, the view redraws on the next wake; on a memory warning release caches the app can rebuild; if the drawable or the device is lost, rebuild the view and its resources. No visible change when nothing fails.
3. Camera bounds: pan clamps to the model area, the target stays inside it, zoom out always possible, and a gesture can always bring the mountain back. Same behaviour on both 3D views if both have the problem.
4. Optional, only if cheap: a Sentry breadcrumb or a measurement when a frame fails (no identifying data), so the next build tells us the cause. Keep it inside the privacy policy; if it needs a contract change, stop and ask the manager.
5. Ledger rows I-67 and I-68 updated on your branch (FIXED-BRANCH with the commit), a STATUS log line (at most three lines), a `PARITY.md` line only if Android differs.

## Rules
- Do not touch `app/ios/Gudi/Games/` (the round 3 session works there) or the card art.
- No visual change: this is a bug fix. If you think a visual change is needed, stop and report to the manager.
- Run the `iOS` workflow on the branch and read only failing steps; the manager runs the full `shots=all` before any TestFlight.
- Stop at about 200K tokens; final report to the manager, at most eight lines, in English.
