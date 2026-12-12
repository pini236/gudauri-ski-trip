# Camera and 3D (investigate first)

Branch: `claude/ios-camera`
Rows: I-40, I-53, I-54, I-55 (also I-7 related)

Read first: docs/STATUS.md (rules), then ONLY your rows in docs/handoff/2026-12-03-ios-feedback/LEDGER.md (grep the ids; Pini's answers are at the end of each row). Branch from `main`, name below, app code in app/ios only; do not touch app/android (parity notes go in docs/PARITY.md). Pini tests on a real iPhone from store build 1.2.0+86; every item here is visible there. Visual items: run the `ios.yml` shots for the changed screens and attach them; the design reviewer checks anything visual. No push to `main`; the manager session_01SJ69hvPgsv988fpVSzFq8z merges. Nothing goes to Apple. When done: set each row FIXED-BRANCH with SHA in the ledger (docs only, [skip ci]), update your STATUS row, send the manager at most ten lines. Pini's words are the spec; if anything is unclear, ask the intake session session_017QrNw8ZMxy1VL1rQ5UHEks, do not guess.

## Task
Investigate before fixing (Pini asked): read the iPhone camera, gesture and 3D code against Android, write `REPORT-camera.md` here (what is wrong, what is fine, how you checked), then fix the confirmed ones: I-40 run card does not frame the run; I-53 pager swipe reversed (check Hebrew and English, card order and dots); I-54 no approach move when switching to the 3D view; I-55 jumps while moving the 3D model.
