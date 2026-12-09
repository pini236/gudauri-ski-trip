# Design review of the iPhone games (read only), 8.12.2026

Reviewer: Opus 5.5, medium effort. Read only on app code. Branch `claude/review-games-ios`, one file: `design/redesign/review-games-ios.md`. Nothing else is changed.

## What to review

The iPhone games after the port to the Android design (parts 1 and 2 merged to `main`): the games page, the Yaniv setup, table, wheels, reveal and end, and every אליאס screen.
Shots: `ios.yml` run 48184879719 (`shots=games-review` on `main` `de0911df`), artifact `ios-screenshots` (about 34 MB; download it with `gh api`, unzip into your scratchpad; the list is `app/ios/qa/shots/games-review.txt`).
Look at the shots only, not the Swift code. Motion, sound and haptics are not in the shots: say so and do not judge them.

## What to judge against

- The Android review that already passed: `design/redesign/review-games-android-2.md` (same format; findings that were fixed there must not come back on iPhone).
- The design: `design/games-page/project/`, `design/games-yaniv/` (design language, score README), `design/games-explain/assets/`, `docs/handoff/2026-12-08-games-page-and-score/` (`DECIDED.md`, `PAGE-HANDOFF.md`), and the port brief `docs/handoff/2026-12-08-games-page-build/PORT-IOS.md` and `PORT-IOS-2.md` (decisions: the end screen stays translucent like Android; the status bar is light while a game is risen).
- Known gaps, not findings: `PORT-IOS-REMAINING.md` (Yaniv motion, some haptics, the Yaniv saved-game card, the 3-2-1 count-in and the separate last-word screen in אליאס, fixed Rubik sizes at AX2).
- Pini's rules: no explanatory lines when the design is clear, native Hebrew, 44 pt targets, light and dark.

## Output

Same shape as the Android review: a verdict table per screen group (GO, GO with should-fix, NO-GO), then findings with a severity (blocker before a store build, should-fix, nit), the shot number, and the fix in one line. State what was not seen. Call out anything that differs from Android that is not an iPhone convention. At most about two pages.
When done, send the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) at most ten lines with the verdict count and the blockers, and stop. Do not fix anything.
