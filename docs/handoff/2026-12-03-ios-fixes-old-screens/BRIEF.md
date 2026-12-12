# iOS fixes: old screens still reachable (branch claude/ios-old-screens)

Pini found, in the new shell, entries that open OLD-design screens. Items:
- I-9, I-10: "Me" menu opens the old "אודות והגדרות" page, and from it the old language screen. "It should not be there at all." (I-11 may be a second entry point.)
- I-12: the weather icon in the top pill opens the old "מפת מסלולים" page; Android opens a weather view.
- I-14: the first row of the trip-pass sheet ("פתיחה") opens the old trip-edit screen.
- I-17, I-18: the red record button opens the old recording page, and the recording-in-progress screen is old too.
- I-20: "create group" opens the old "קבוצה חדשה" form.
- I-19 (verify only): the location button sheet "איפה אני על ההר" may be correct new design; compare with Android and PARITY.md and report.
Task, in this order: (1) STEP 1 ONLY FIRST: produce `docs/handoff/2026-12-03-ios-fixes-old-screens/MAP.md`: for every item, the entry point in code, the old screen, what Android opens from the same place, and whether the new shell already has an approved/built equivalent (check `design/redesign/`, PLAN.md, PARITY.md). Send the intake session a message with the table (ten lines) and continue without waiting for an answer. (2) Fix every item where an equivalent exists: re-point the entry to the new view, and delete the old screen only if nothing else uses it. (3) Items with no approved equivalent: do not build, do not remove the entry; list them as "needs canvas" with what Android does. Settings content (sound, haptics, display, language, usage reporting, show hints again, games rankings) must keep a home: do not delete a setting without one.

## Rules for this builder (read first)
- Read `CLAUDE.md`, `docs/STATUS.md` (only the iOS rows), `app/ios/CLAUDE.md`, `docs/PARITY.md` (grep your area), and the ledger rows named below in `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`. Pini's words are in Hebrew in the ledger; the iPhone app is 1.2.0 (build 85 on TestFlight, must not change until Pini decides).
- Work only on your branch, never push to `main`. Do not edit `.github/workflows/` (ask DevOps `session_01B7WsKFuWhyvYcU9VQLfMRW`). Nothing goes to Apple.
- CI: push the branch, `ios.yml` runs; read only the failing step or FAIL lines, never full logs; do not poll.
- Anything that changes how the app looks or behaves beyond the plain fix goes to the canvas first (CLAUDE.md rule 7): do not build it, list it in your report instead. A visual change needs the design reviewer (`session_017QrNw7nFaumJ4hZW4rcMnk`, `design/redesign/REVIEW.md`) before merge.
- Android is the reference for parity: find the Android file for the same screen and match behaviour; do not change Android code.
- Do not edit the ledger or STATUS; the intake session `session_017QrNw8mQWfB26HS1F2HSfK` does. When finished, send the intake session a report of at most ten lines: ids fixed (branch and SHA), ids not fixed and why, anything for the canvas, CI result. Then stop.
- Messages and commits in English. Replies to Pini are not your job.

