# New games page

Branch: `claude/ios-games-page`
Rows: I-42

Read first: docs/STATUS.md (rules), then ONLY your rows in docs/handoff/2026-12-03-ios-feedback/LEDGER.md (grep the ids; Pini's answers are at the end of each row). Branch from `main`, name below, app code in app/ios only; do not touch app/android (parity notes go in docs/PARITY.md). Pini tests on a real iPhone from store build 1.2.0+86; every item here is visible there. Visual items: run the `ios.yml` shots for the changed screens and attach them; the design reviewer checks anything visual. No push to `main`; the manager session_01SJ69hvPgsv988fpVSzFq8z merges. Nothing goes to Apple. When done: set each row FIXED-BRANCH with SHA in the ledger (docs only, [skip ci]), update your STATUS row, send the manager at most ten lines. Pini's words are the spec; if anything is unclear, ask the intake session session_017QrNw8ZMxy1VL1rQ5UHEks, do not guess.

## Task
Implement the new games page on iPhone from Android `redesign/LiveGames.kt` (UX pass part 6, boards GA1 and GA2, `GamesRules`): first card the game last played (or the merge game), the other four in a grid with my best. Games themselves and their end screens unchanged. Add a parity row.
