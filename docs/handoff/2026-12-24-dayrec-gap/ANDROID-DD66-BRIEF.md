# Android: DD66 and DD64, the no-signal descent end card and day (build brief, 24.12.2026)

You are an Opus 5.6 builder. Pini approved board `DD66` on 24.12.2026 (and `DD63` earlier). The analysis and the timeline row of `DD63` are merged on `main` (branch `claude/dayrec-gap-android`). You finish the rest on Android. Reports go to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`), English, at most ten lines and a link.

## Read first
`docs/STATUS.md`; `docs/handoff/2026-12-24-dayrec-gap/NOTES.md` (segment shape, the files, what is not proved); `design/handoff/2026-12-24-days-by-date/README.md` (sections "A descent with no GPS signal" and `DD66`); canvas page `days` boards `DD63`, `DD64`, `DD66`; `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (D4, D24, section 11).

## Scope
1. **DD66**: the end card (`redesign/RunDoneCard.kt`) and the notification (`redesign/RunDone.kt` `ended()`) for a recording whose only descent had no signal: card `app.run_saved`, `app.rec_gap_len` where the run name is, the metres down as the big number, the line of why it stopped as today, one button `app.run_again`; no speed, time, km, small film, `The film` or `Share`; no line on the mountain. Notification title `app.run_done_title`, text `6 min with no signal · 410 m down` from `app.rec_gap_len` and `app.rec_m_down`. No new strings: if you need one, stop and tell the manager. The gap descent is chosen only when there is no recorded descent (`d.optBoolean("gap")`).
2. **DD64**: a day whose only descent is a hole: the mountain with no lines, the numbers without km, no film, story or share buttons, and the card opens the timeline (`DayRidge.kt`, `DayMountain.kt` hunks). Today the numbers show 0.0 km and the buttons are there.
3. A hole descent never makes a longest-descent or speed moment (L3 already leaves `gap` out of `longest_m`; add a test that pins it for the end card path too).

## Not yours
Recorder files, `DayAnalysis.kt` and the analysis files (read only; if the shape is wrong, tell the manager), list files (`DayList.kt`: the A1 lane), the step B day screen files (a later lane will take `DayMountain.kt` after you merge: keep your hunks small and in the hole-only branch), `i18n/strings.json` (no new keys), `app/ios/`, `server/`.

## Proof you owe
Unit tests for the card and notification text choice over the `dayrec-gap.json` cases; QA scenes (new functions in `qa/run.sh`) for `DD66`, `DD64`, and a recorded run with a hole chip, shots looked at by you against the boards; `android` green on the branch. Say what is only mock data. Not on a phone.

## Branch and merge
Branch `claude/dayrec-gap-card-android`, from `main`. Merge `main` in before every CI run. Branch only; the manager merges.
