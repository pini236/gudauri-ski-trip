# A1 iPhone: the days list by date (build brief, 25.12.2026)

You are an Opus 5.6 builder. The Android half is merged to `main` and works (dark flag, mock data, not on a phone). You port it to the iPhone on the same shared rule. This is the app's central feature: **no regression, nothing recorded or saved is rewritten.** Reports go to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`) in English, at most ten lines and a link to a file. Pini reads Hebrew only through the manager.

## Read first (in this order)
1. `docs/STATUS.md` (rules) and `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md`: D5 to D8, D16 to D20, sections 11, 12 and 13.
2. `design/handoff/2026-12-24-days-by-date/README.md`: the approved design (rules, strings, "Screens to change", the iPhone column). Canvas page `days`, boards `DD00` to `DD66`. The fallback boards `DD7`, `DD8`, `DD9`, `DD28` are DROPPED.
3. `docs/ARCHITECTURE.md` follow-ups 9 to 12 (conditions). The Android code to port: `app/android/app/src/main/java/io/github/pini236/skiapp/redesign/DaysByDate.kt`, the date card in `DayList.kt`, and the tests `DaysByDateTest.kt`, `DaysByDateFlagTest.kt`, `TripDaysTest.kt`.
4. The shared rule and its cases (you only READ them): `tools/dayrec/days.py`, `tools/fixtures/days-by-date.json`, `tools/fixtures/dayrec-moments-days.json` (the summary's day count). The Android lane owns them; if a case looks wrong, report it, do not edit.

## Scope: A1 only, on the iPhone
- A pure function in `GudiDomain` (a new `DaysByDate.swift`, Linux-testable) that passes EVERY case of `days-by-date.json`: date by start time and header time zone (default `Asia/Tbilisi`, equal to the server date rule), dates and their recordings in start order, the sums, the trip count (distinct dates with a descent in Gudauri, hole descents count, outside Gudauri does not, not analysed or failed is never counted and never hidden).
- The list in `DayRec/MyDaysV2.swift`: a date card per date, newest first, the whole card opens the date; with several recordings the date's sums, first start to last end, `· 2 recordings` (key `app.md_recs`, already in `i18n/strings.json`), the window holds the lines of all of them; a card for one recording takes today's path untouched. The number of descents always has its word (`app.md_runs`), not `app.rec_runs`.
- ONE navigation function for opening a date (as Android `DaysByDate.open`): today it routes a date with several recordings to the first recording's existing screen, the step B builder replaces that one call.
- The trip card counts distinct dates; the menu tile and "Me" read the same function; **the end-of-trip summary's day count comes from it too** (architect follow-up 12; Android's `MomentsStore.apply` hunk is the pattern; your W7 files are free now: `DayRecMoments.swift`, `MomentsBook.swift`, `MomentsStore.swift`). `DayRecMomentsTests` must pass the updated `dayrec-moments-days.json`.
- Per-recording delete is NOT in this lane (it is part of the day screen, step B). Do not change `DayStore.delete`.

## Rules that are not negotiable
- **Dark flag.** One constant (for example `DaysByDate.enabled`, default `false`; QA routes may force it on). With it off the list, the menu and "Me" are byte for byte today's, except the two flag-off changes Android has and the architect accepted: the summary's day count, and an old no-descent day showing its date instead of "Today" (only if the iPhone shows "Today" there; check and report). A golden test pins the flag-off list.
- **New keys only.** The texts of `app.day_records` (`השיאים`) and the label under the trip number change in the manager's flip commit together with `enabled = true` on both phones: a unit test fails if the flag is on with the old texts (Android: `DaysByDateFlagTest`).
- **Opening a day never runs the Moments counters.** Guard test: open twice, the moments store stays identical. A recording being made now belongs to today and is not read as finished.
- You do not touch: `DayRecorder.swift`, the analysis files (`DayRecAnalyzer.swift`, `DayRecResult.swift`), the checkpoint and upload files, `app/android/`, `server/`, `site/`, `tools/fixtures/*` (read only), `i18n/strings.json` (the Android lane owns shared strings; ask the manager for a key you truly need). Merge `main` into your branch before every CI run.
- Mac runner: at most two iPhone branches use it at once; you are the first. Ask the manager before dispatching any manual `ios.yml` run with shots; the push run on the branch is the compiler (`ios.yml`: Linux logic tests, gates, app build; the app tests run only on `main`). Never read full CI logs: the failing step or the FAIL lines.

## Proof you owe
Swift tests pass every case of the fixture (Linux); golden test with the flag off; the guard test for the counters; the summary count equals the list count (one case); `iOS` green on the branch; one QA route per board you built (`DD1`, `DD2`, `DD6`, the trip card, he and ru at large text) with the flag on, shots looked at by you against the boards. Say what was proved only on mock data. Not on a device.

## Branch and merge
Branch `claude/days-by-date-ios`. Push to the branch only; the manager merges to `main` after a green run and a diff check. Add one `docs/PARITY.md` row (the Android row says "open (the iPhone lane)"); do not edit `docs/STATUS.md` (the manager does).
