# Day page and film

Branch: `claude/ios-day-film`
Rows: I-44, I-45

Read first: docs/STATUS.md (rules), then ONLY your rows in docs/handoff/2026-12-03-ios-feedback/LEDGER.md (grep the ids; Pini's answers are at the end of each row). Branch from `main`, name below, app code in app/ios only; do not touch app/android (parity notes go in docs/PARITY.md). Pini tests on a real iPhone from store build 1.2.0+86; every item here is visible there. Visual items: run the `ios.yml` shots for the changed screens and attach them; the design reviewer checks anything visual. No push to `main`; the manager session_01SJ69hvPgsv988fpVSzFq8z merges. Nothing goes to Apple. When done: set each row FIXED-BRANCH with SHA in the ledger (docs only, [skip ci]), update your STATUS row, send the manager at most ten lines. Pini's words are the spec; if anything is unclear, ask the intake session session_017QrNw8ZMxy1VL1rQ5UHEks, do not guess.

## Task
Film: every lift ride animates (a line drawing from the bottom station to the top with the camera, also the second and later rides); check what Android does first. Day page: fix the share pill overlapping the example chip; move the example mark under the title only if cheap.
