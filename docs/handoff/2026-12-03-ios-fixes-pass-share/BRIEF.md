# iOS fixes: ski pass and day share (branch claude/ios-pass-share)

Items:
- I-15 (parity, look): the iPhone "כרטיס סקי" screen is a full white page; Android shows the lanyard and pass card directly over the live mountain with a white sheet (day chips, price rows) rising from the bottom and a small chevron back at the top. Reference screenshot: `docs/handoff/2026-12-03-ios-feedback/ref-android-skipass.jpg`; Android code for the pass screen is in `app/android/`. Match it.
- I-21 (bug): in the day share sheet ("תמונה לשיתוף": tabs "תמונה" and "סרטון של דקה"), the video render button grows into a very large tall box while loading ("26% · שומרים"); keep it a normal-sized button with progress inside.
Note: I-13 (the look of the small pass sheet from the top pill) is a design item and goes through the designer; do not touch that sheet.

## Rules for this builder (read first)
- Read `CLAUDE.md`, `docs/STATUS.md` (only the iOS rows), `app/ios/CLAUDE.md`, `docs/PARITY.md` (grep your area), and the ledger rows named below in `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`. Pini's words are in Hebrew in the ledger; the iPhone app is 1.2.0 (build 85 on TestFlight, must not change until Pini decides).
- Work only on your branch, never push to `main`. Do not edit `.github/workflows/` (ask DevOps `session_01B7WsKFuWhyvYcU9VQLfMRW`). Nothing goes to Apple.
- CI: push the branch, `ios.yml` runs; read only the failing step or FAIL lines, never full logs; do not poll.
- Anything that changes how the app looks or behaves beyond the plain fix goes to the canvas first (CLAUDE.md rule 7): do not build it, list it in your report instead. A visual change needs the design reviewer (`session_017QrNw7nFaumJ4hZW4rcMnk`, `design/redesign/REVIEW.md`) before merge.
- Android is the reference for parity: find the Android file for the same screen and match behaviour; do not change Android code.
- Do not edit the ledger or STATUS; the intake session `session_017QrNw8mQWfB26HS1F2HSfK` does. When finished, send the intake session a report of at most ten lines: ids fixed (branch and SHA), ids not fixed and why, anything for the canvas, CI result. Then stop.
- Messages and commits in English. Replies to Pini are not your job.

