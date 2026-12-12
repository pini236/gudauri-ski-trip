# iPhone part I3i: the runs button opening flight (decision 91, big task 1; Pini wants it in 1.2.0)

English only; the repo is attached. Medium effort, Sonnet. Same process as `docs/handoff/2026-12-01-ios-i3h/BRIEF.md` (branch `claude/ios-i3i` from `main`; the branch push compiles; ONE manual `ios.yml` run on the final head with `shots=shell,runs`; never cancel runs; never push to `main`; the manager merges). Register your session id in the STATUS row "iOS: I3i" before starting.

## Build
The shelf opening choreography, AUDIT A-121 (`docs/handoff/2026-11-30-ios-parity/AUDIT.md`), spec: `design/handoff/2026-11-27-redesign-run-button-v4/README.md`, section "The opening" (table with times and easings). Android reference: `app/android/.../redesign/RunsButton.kt` (`RunsFlight`, `RunsGhost`) and `LiveShelf.kt`. iPhone side: the dock runs button and the shelf in `app/ios/Gudi/Shell/` (`Dock.swift`, `ShellView.swift`, the shelf sheet in `Gudi/Shelf/` or `Gudi/Runs/`; grep `RunsButton`).
1. Opening: the button's own surface travels and grows into the shelf strip panel (0 to 420 ms, bezier .2,.8,.2,1), the bar's buttons fade and sink 10 (0 to 140), the mountain rises 120 (already done by I3h `StageGeo.raised`; reuse), strip row and ticks, chips rise 14, cards rise 46 centre first 45 ms apart. Reduced motion: the shelf cross-fades in 150 ms, nothing travels.
2. Close: do what Android does today. The "ticks falling back into the button" close was NOT built on Android: do not invent it; a plain reverse of the same flight in 280 ms is enough, as Android's. Say in the report what you built.
3. SwiftUI: a `matchedGeometryEffect` or an overlay "ghost" drawn from the button's frame to the strip's frame; no new package; 60 fps; no work inside `body` per frame beyond the animated values.

## Not in this part
The compass hint (no design and no Android source: waits for Pini), device and VoiceOver passes (say so), any string change (no new text).

## Report
At most ten lines to the manager `session_01SJ69hvPgsv988fpVSzFq8z`: head sha, run id, shots seen (a mid-flight frame if the QA can hold one), what is not built. Update your STATUS row and add one log line of at most three lines in your last commit. Commit trailers: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` and `Claude-Session: <your session url>`.
