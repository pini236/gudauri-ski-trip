# Days by date: film, story and share of a merged day, Android (L15)

Opens only AFTER the step B lane (`STEPB-ANDROID-BRIEF.md`) is merged to `main` (same files). Opus 5.6, branch `claude/days-by-date-media-android` from `main`, branch only, the manager merges. Mock data, not on a phone. Design: canvas page `days`, boards `DD51` (film), `DD55` (story), `DD56` (share image); read `design/handoff/2026-12-24-days-by-date/README.md` for the film, story and share bullets and its edge cases.

## What to build (only when the date has two or more recordings, flag `DaysByDate.ENABLED` on)

- **Film (`DD51`):** ONE film for the date, over the recordings in order. It jumps from the end of one recording to the start of the next; no line is drawn between them and unrecorded time is not shown. Reads the date model of step B (`DateDay.kt`, `DayScreen.kt`); do not build a second model.
- **Story (`DD55`) and share image (`DD56`):** one of each for the date, from all its recordings. The words, the pictures and the video are today's; a "best of the day" moment appears once. The story picks from the SAVED per-recording moments; opening or sharing never runs the Moments counters (`Moments.tripAdd`, records, firsts): guard test, as step B has for opening a day.
- Not available while any recording of the date is being analysed or still recording (`DD65`): the buttons are as today's "waiting" state. Never analyse a running recording.

## Hard rules

- **A date with one recording keeps today's path untouched** (a branch, not the merged builder fed one item); the golden test of step B (`day-page-golden.txt`) and the film, story and share of the sample day must give the same output before and after.
- Memory: the film already grows native memory (ROADMAP item 30). Six recordings are loaded one at a time or with a measured cap; measure native heap on the emulator before the merge.
- Not in this lane: recorder, analysis and upload files, `DayList.kt`, `DaysByDate.kt` rules, `i18n/strings.json` keys that exist (add new keys only if a board needs one; four languages, he, en, ru, ka; no explanatory lines), iPhone.
- Register the area row in `docs/STATUS.md` before starting (the manager does it); add the PARITY row (iPhone port is a later lane).
- CI is the compiler. `android` on the branch; an emulator scene goes into `qa/run.sh` as a step of the new `bydate` part (ask the manager before dispatching any emulator run). Report only at the end or when stuck: head sha, the checks, shots looked at and not looked at.
