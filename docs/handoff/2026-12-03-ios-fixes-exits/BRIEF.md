# iOS fixes: exits and traps (branch claude/ios-exits)

Items:
- I-5 (bug): the run-done card (after a descent) has no exit at all; the record permission sheet has only "Go" and its binding is `.constant` (design says dismissible, swipe down probably cannot); the finish sheet has no cancel. Give each a normal way out, no look change beyond what is needed.
- I-1 part 1 (build now, no look change): the shell's sheets and floating layers (menu, trip pass, group sheet, lifts/station, runs shelf, run card, map panels, finish, records, trip calendar, group sub-sheets) close only by drag or tap outside, and the app has one escape handler. Add invisible accessibility escape actions (the system "escape" / `accessibilityAction(.escape)` or equivalent) to every one, so Switch Control, Voice Control and AssistiveTouch users can leave. A VISIBLE close control is a design decision for Pini: do NOT add it.
- I-4: the design handoff `part-2-gestures.md:5` says the system nav bar is hidden and the round back button stays; code shows the system bar on pushed pages and some pages may show two chevrons. Check on the simulator build or by reading, then align the code to the doc (or list the doc as wrong if the code is right).
Audit: `docs/handoff/2026-12-03-ios-feedback/audit-back-close.md`.
The shelf builder (`claude/ios-shelf`) works near the runs shelf: leave the shelf's own drag logic to them and only add the escape action.

## Rules for this builder (read first)
- Read `CLAUDE.md`, `docs/STATUS.md` (only the iOS rows), `app/ios/CLAUDE.md`, `docs/PARITY.md` (grep your area), and the ledger rows named below in `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`. Pini's words are in Hebrew in the ledger; the iPhone app is 1.2.0 (build 85 on TestFlight, must not change until Pini decides).
- Work only on your branch, never push to `main`. Do not edit `.github/workflows/` (ask DevOps `session_01B7WsKFuWhyvYcU9VQLfMRW`). Nothing goes to Apple.
- CI: push the branch, `ios.yml` runs; read only the failing step or FAIL lines, never full logs; do not poll.
- Anything that changes how the app looks or behaves beyond the plain fix goes to the canvas first (CLAUDE.md rule 7): do not build it, list it in your report instead. A visual change needs the design reviewer (`session_017QrNw7nFaumJ4hZW4rcMnk`, `design/redesign/REVIEW.md`) before merge.
- Android is the reference for parity: find the Android file for the same screen and match behaviour; do not change Android code.
- Do not edit the ledger or STATUS; the intake session `session_017QrNw8mQWfB26HS1F2HSfK` does. When finished, send the intake session a report of at most ten lines: ids fixed (branch and SHA), ids not fixed and why, anything for the canvas, CI result. Then stop.
- Messages and commits in English. Replies to Pini are not your job.

