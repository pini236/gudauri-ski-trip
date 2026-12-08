# Builder brief: the second gesture crash (GUDI-IOS-4) and the launch hang (GUDI-IOS-3)

Owner: a Sonnet builder, high effort (a hard hunt with no symbols). Branch `claude/ios-crash-hunt`, from `main`. Read `CLAUDE.md`, `docs/STATUS.md`, `app/ios/CLAUDE.md`, `app/ios/qa/system-boundaries.md` and `docs/handoff/2026-12-03-ios-feedback/I-56.md` (the first builder's review, GUDI-IOS-2) first. Ledger rows I-57 and I-58 in `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`. Nothing goes to Apple or TestFlight from here; the manager integrates.

## The evidence (Sentry org `piniz`, region `de.sentry.io`, project `gudi-ios`; read with the Sentry connection if you have it)

| | GUDI-IOS-2 | GUDI-IOS-4 (new) | GUDI-IOS-3 (new) |
|---|---|---|---|
| What | `EXC_BREAKPOINT` (a Swift runtime trap), fatal | `EXC_BREAKPOINT`, fatal, Sentry links it as a similar stack to IOS-2 | App hang, fully blocked 3.0 to 3.8 s, level error |
| When | 5.12 18:03Z, 22 s after launch | 8.12 02:36Z, **10 s** after launch | 6.12 21:57Z, **3 s** after launch |
| Device | iPhone18,3, iOS 26.6.2, he_IL, Tel Aviv | iPhone19,7, iOS 27.2.1, en_SA, Jeddah | iPhone16,1, iOS 27.2.1, en_CN, Cupertino, a development kernel (an Apple review or beta device), build type unknown, 179 MB free memory, thermal state fair |
| Build | store 1.2.0+86 (no symbols) | store 1.2.0+86 (no symbols) | store 1.2.0+86 (no symbols) |
| Stack | main thread: UIKit gesture recognizer, SwiftUI gesture callback `FullGestureCallbacks.dispatch`, then 5 app frames without names | main thread: UIKit gesture recognizer, a SwiftUI gesture update that **triggers a layout pass** (`_setThreadLayoutData`, `CoreViewSubviewsCount`), then 3 app frames without names | main thread: SwiftUI graph update (`ViewGraphRootValueUpdater.updateGraph`, `GraphHost.flushTransactions`); no app frame in the stack: the first screen's view graph itself takes seconds |

Two different users, two iOS majors, both a few seconds into the first minute on the home screen: a common gesture path on the mountain screen, not a freak. The build 86 events cannot be symbolicated (the symbol upload of that release failed; builds from 89 upload symbols, so the next crash will carry names).

## Task A: find the trap (IOS-2 and IOS-4)

1. Diff the gesture and layout code between build 85 (`331fbe08`) and build 86 (`1768101d`) and read every changed line (`git diff 331fbe08 1768101d -- app/ios/Gudi app/ios/Packages`). Build 86 is the only build where the crashes show.
2. List every trap source reachable from a gesture closure (`DragGesture`, `MagnifyGesture`, `RotateGesture`, `simultaneousGesture`, `onTapGesture`, sheet and pager drags, the ski pass tear) **or from layout code a gesture update re-runs** (`GeometryReader`, `onGeometryChange`, `Layout`, `ForEach` ranges, sizes, offsets, `frame`, `clamp`): `Int(` or `UInt(` from a `Double` or `CGFloat` that can be NaN or infinite, array indexing and `.first!`, ranges `a...b` or `a..<b` with `a > b`, division and modulo by zero, forced unwraps, `precondition`, `fatalError`, `ForEach(0..<n)` with a computed `n`. The first fix (`claude/ios-gesture-traps`, in build 89) covers the elevation, run-visibility and run-choose camera code; look for the same class elsewhere: the layout math of the dock, top row, run card pager, sheet detents, the games page, the day page.
3. Fix each real trap with a clamp or a guard that keeps the behavior, one commit per cause, a short comment with the ledger id. Add a test in `GudiCore` (`swift test --package-path app/ios/Packages/GudiCore`) for every pure function you harden. No broad refactor.
4. If you cannot name a certain cause, say so plainly in the report, list the candidates you hardened and the ones you ruled out and why; do not claim a fix you cannot show.

## Task B: the launch hang (IOS-3)

What does the first frame build synchronously on the main thread? Read `GudiApp.swift`, `AppModel`, the shell and the first screen: decoding of the packed data and of `i18n/strings.json` (2,173 strings), font registration, the Metal pipeline setup, the terrain load, anything in an `init` or a `body`. Find what can take seconds on a busy or slow device. Move clearly main-thread-heavy work off the main thread (a `Task` or a background queue with the results handed back on the main actor, built `nonisolated static`, `qa/system-boundaries.md`), only where the change is small and safe; otherwise describe it in the report with a proposal. Do not change what the user sees.

## Finish

`iOS` push run green on the branch (do not start the full `ios.yml shots=all`; the manager does that at integration). Write `docs/handoff/2026-12-08-ios-crash-hunt/REPORT.md` (what you found, what you changed, what is still uncertain), update the two ledger rows and `docs/STATUS.md` (return your row to free, a log line of at most three lines), push the branch, and send the manager (`session_01SJ69hvPgsv988fpVSzFq8z`, `send_message`) a report of at most ten lines. Do not merge to `main`.
