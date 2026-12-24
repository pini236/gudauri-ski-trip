# A1 Android: the days list by date (build brief, 24.12.2026)

You are an Opus 5.6 builder. Pini approved the design on 24.12.2026 and told us to build everything, carefully: this is the app's central feature and a sensitive area. **No regression, nothing recorded or saved is rewritten.** Reply to Pini only through the manager; your reports go to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`) in English, at most ten lines and a link to a file.

## Read first (in this order)
1. `docs/STATUS.md` (rules) and `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md`: D5 to D8, D16 to D20 and section 11 (start order, what is dropped).
2. `design/handoff/2026-12-24-days-by-date/README.md`: the approved design, every rule and string. Canvas: https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2 page `days` (boards `DD00` to `DD66`). The fallback boards `DD7`, `DD8`, `DD9`, `DD28` are DROPPED: do not build them.
3. `docs/ARCHITECTURE.md` follow-ups 9 to 11 (conditions on this work). Impact map of every place that keys on the recording start id: `docs/handoff/2026-12-24-dayrec-never-delete/BRIEF.md`.

## Scope: A1 only
The list grouped by date: a date card per date, newest first; the date's sums; the trip card counting distinct dates; the same words on both phones (the number of descents always has its word, `app.md_runs`; the records row is `השיאים`, key `app.day_records`). A one-recording date takes today's path untouched.
**Not yours:** the hide rule and the bottom entry `הקלטות אחרות` (A2, later, same files), the merged day screen (step B, another lane: your date card must open it through ONE navigation function that today routes a date with several recordings to the first recording's existing screen, so the step B builder replaces one call), the no-GPS descent display (L6), checkpoints, the one-descent end card (DD66, another lane).

## Rules that are not negotiable
- **One shared fixture first.** Push `tools/fixtures/days-by-date.json` and `tools/dayrec/days.py` (you own both) as your FIRST commit and tell the manager, so the iPhone lane can start. Cases: date by start time and header time zone (default `Asia/Tbilisi`; it equals the server date rule `DaySummary.dayOf` and `tools/fixtures/dayrec-summary.json` `days`), a recording crossing midnight, two or three recordings on a date, a recording not analysed or failed (never hidden, never counted until analysed), no-descent and outside-Gudauri recordings (they stay in their date in A1: nothing is hidden before A2), the trip count. The Python reference is the source; the Kotlin passes the same cases.
- **ONE trip-count function.** The summary-once lane (L3, merged: `dayrec/Moments.kt`, `by_day`, `tools/dayrec/tripdays.py`) already defines how distinct dates are counted. Call that rule from the list, the menu and "Me"; do not write a second copy. If they must differ, stop and report.
- **Dark launch.** There is no fallback list, so the new list must not reach a store build before step B is green. Gate A1 behind one constant (for example `DaysByDate.ENABLED`, default `false`). With it `false` the list is byte for byte today's list (a golden test against the current output, and the `DD59` screen unchanged). QA scenes may force it on. The manager flips it in the integration commit when step B is green.
- **Opening a day never runs the Moments counters** (guard test: open twice, the moments store stays identical). Memory measured with six recordings in a date. Delete stays per recording, including the recording's moments data.
- **You do not touch:** recorder files (`DayRecService.kt`, `DayLog.kt`, `DayEngine.kt`), `DayMountain.kt`, `DayAnalysis.kt` and the analysis files (the gap lane owns them), moments files, `dayrec/upload/`, `app/ios/`, `server/`, `site/`. Your files: `redesign/DayList.kt`, `redesign/MyDaysRules.kt`, the menu and people counts (`LiveMenu.kt`, `LivePeople.kt`, small hunks), `i18n/strings.json` (you own the shared strings; the iPhone builder merges them), `docs/PARITY.md` rows, `qa/run.sh` (new functions only).
- Fix the "Today" text that old no-descent recordings get after P1 (the design README mentions it).
- Strings: only the keys in the handoff table; four languages (he, en, ru, ka), ru and ka come from the handoff.
- No emulator or phone is available to you here except CI: use `.github/workflows/android.yml` and `android-qa.yml` (parts: ask the manager which part before dispatching a full run). Never read full CI logs; read the failing step or the FAIL lines.

## Proof you owe
Python reference passes; Kotlin unit tests pass the same cases; golden test with the flag off; guard test for the counters; `android` green on the branch; one QA scene per board you built (`DD1`, `DD2`, `DD6` and the trip card) with the flag on, shots looked at by you against the boards. Say what was proved only on mock data. Not on a phone.

## Branch and merge
Branch `claude/days-by-date-android`. Merge `main` in before every CI run. You push to the branch only; the manager merges to `main` after a green run and a diff check.
