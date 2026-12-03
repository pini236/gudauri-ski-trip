# iOS fixes: runs shelf and camera (branch claude/ios-shelf)

Items (all iPhone, bug or parity, no canvas needed):
- I-6: with the runs shelf open there is no way to dismiss it and return to the full-mountain view.
- I-7: after dragging the shelf down, the camera stays on the last run that was open in the shelf instead of returning to the full-mountain view.
- I-8: parity: switching the shelf sort chip (longest / by difficulty) snaps instantly; Android animates the pieces re-arranging. Match Android's motion.
- I-16: tapping a run on the live mountain only raises the run card; it should fly the camera to the run and mark it selected, as Android does. Also check (intake note) whether the elevation chart direction on the card is right for a run labelled "Khada to Kikilo" (it rises left to right, 2347 to 2766).
Screens: the shelf, the run card, the live mountain camera in the new shell (find by grep in `app/ios/`). Other builders touch other sheets of the shell (exits: `claude/ios-exits`); keep your diff small to ease merging.

## Rules for this builder (read first)
- Read `CLAUDE.md`, `docs/STATUS.md` (only the iOS rows), `app/ios/CLAUDE.md`, `docs/PARITY.md` (grep your area), and the ledger rows named below in `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`. Pini's words are in Hebrew in the ledger; the iPhone app is 1.2.0 (build 85 on TestFlight, must not change until Pini decides).
- Work only on your branch, never push to `main`. Do not edit `.github/workflows/` (ask DevOps `session_01B7WsKFuWhyvYcU9VQLfMRW`). Nothing goes to Apple.
- CI: push the branch, `ios.yml` runs; read only the failing step or FAIL lines, never full logs; do not poll.
- Anything that changes how the app looks or behaves beyond the plain fix goes to the canvas first (CLAUDE.md rule 7): do not build it, list it in your report instead. A visual change needs the design reviewer (`session_017QrNw7nFaumJ4hZW4rcMnk`, `design/redesign/REVIEW.md`) before merge.
- Android is the reference for parity: find the Android file for the same screen and match behaviour; do not change Android code.
- Do not edit the ledger or STATUS; the intake session `session_017QrNw8mQWfB26HS1F2HSfK` does. When finished, send the intake session a report of at most ten lines: ids fixed (branch and SHA), ids not fixed and why, anything for the canvas, CI result. Then stop.
- Messages and commits in English. Replies to Pini are not your job.

