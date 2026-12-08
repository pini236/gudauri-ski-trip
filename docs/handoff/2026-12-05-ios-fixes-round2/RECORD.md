# Recording card

Branch: `claude/ios-record-card`
Rows: I-46, I-47, I-48, I-49 (I-32 reopened)

Read first: docs/STATUS.md (rules), then ONLY your rows in docs/handoff/2026-12-03-ios-feedback/LEDGER.md (grep the ids; Pini's answers are at the end of each row). Branch from `main`, name below, app code in app/ios only; do not touch app/android (parity notes go in docs/PARITY.md). Pini tests on a real iPhone from store build 1.2.0+86; every item here is visible there. Visual items: run the `ios.yml` shots for the changed screens and attach them; the design reviewer checks anything visual. No push to `main`; the manager session_01SJ69hvPgsv988fpVSzFq8z merges. Nothing goes to Apple. When done: set each row FIXED-BRANCH with SHA in the ledger (docs only, [skip ci]), update your STATUS row, send the manager at most ten lines. Pini's words are the spec; if anything is unclear, ask the intake session session_017QrNw8ZMxy1VL1rQ5UHEks, do not guess.

## Task
Title no longer overlaps the note; hold to finish on this card like Android (app.rec_hold); move the notifications note to a sensible tidy place, no new element or button; find out why Pini never sees the location search screen and report; do not change it without telling the intake session.
