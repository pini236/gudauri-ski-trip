# Trip summary once, and trip days counted by date (brief, 24.12.2026)

Status: Pini approved the fix (data channel, 19:34Z: "yes, let him fix it"), before the trip. **No builder is open yet**: the manager opens one (Opus 5.6, Pini's choice for this work) when Pini says so in the manager session. Branch only, no store or TestFlight upload, nothing live.

## The bug (read in code, not run)

- On the trip's last ski day the end-of-trip moment `trip` (`dayrec/Moments.kt` trip block ~line 454, iPhone `GudiDomain/DayRec/DayRecMoments.swift`) is built for **every recording that has a descent**, because `MomentsStore.tripOf` (Android) / `tripKey` (iPhone `Gudi/DayRec/MomentsStore.swift:37`) says `last = (date == last ski day)` for each of them. A morning recording gets the summary before the day ended, and the afternoon recording gets another one.
- The trip's day counter is wrong for the same reason: `Moments.tripAdd` does `days = days + 1` **per recording** (Android `Moments.kt` ~237-240, 264-267; iPhone `DayRecMoments.swift` ~308). A lunch-break split counts the trip as two days. This feeds the `days` shown in the summary, the minimum-days rule (`trip_min_days` = 2 in `tools/fixtures/dayrec-params.json`: a one-date trip with two recordings would qualify) and the colour "first time" `day_n`.
- `history.days` (all-time) is also +1 per recording; it is not shown in the summary, leave it, mention it in the report.

## Wanted

1. The summary appears **once**: on the **last recording of the last ski day**, on both apps, with the full totals (all recordings of the trip). A new recording on that same last day moves the summary to itself; the earlier recording of that date stops showing it.
2. Trip `days` counts **distinct dates**, not recordings. Date = the date the recording **started**, in the recording's header time zone, default Asia/Tbilisi (the same rule as `DaySummary.dayOf` on Android and `DayUploadSummary.day` on iPhone, fixture `tools/fixtures/dayrec-summary.json` `days`). A cut recording that is resumed keeps its start date. Drop and runs stay additive per recording.

## Suggested design (builder may propose better; tell the manager)

- Counting: keep `last_day` (the date string of the last counted recording) in `history.trip`; `tripAdd` increments `days` only when the recording's date differs from `last_day`. Recordings are processed once, in the order they finish; a v-bump or an additive field with a safe default for an old history is needed (the history file exists on phones; no migration that rewrites old numbers).
- Showing once: **display-time rule, stored moments untouched**: when a recording's story is shown, drop the `trip` moment if a later recording starts on the same date. Do not rewrite another recording's `.moments.json`. The same rule on both platforms through one shared fixture case set in `tools/fixtures/` (two recordings on the last day, three recordings, one recording, a cut recording resumed, a recording that crosses midnight).
- Files expected: Android `dayrec/Moments.kt`, `dayrec/MomentsStore.kt`, the story or head code that reads the moment list (`redesign/DayStory.kt`, `DayMountain.kt` moment head ~375-379); iPhone `GudiDomain/DayRec/DayRecMoments.swift`, `Gudi/DayRec/MomentsStore.swift`, its story screen; fixtures and their reference rules under `tools/dayrec/` (algorithm area, owner free).
- Do NOT touch the recorder files (`DayRecService.kt`, `DayLog.kt`, `DayEngine.kt`, `DayAnalysis.kt`, `DayRecorder.swift`), the P1 delete paths (another builder is on them: `redesign/DayMountain.kt` unsaved/delete block, `DayRec.cancel`, `ShellDayEnd.swift`), `server/`, `i18n/strings.json` (no new text).

## Checks

- Unit tests on both platforms over the shared fixture; `python3 tools/dayrec/` tests if the reference rule lives there; branch CI `android`, `iOS`, `tests` green; Android QA part for the story screen if it changes what is drawn.
- Report to the manager: what changed, the cases, what Pini checks on his phone (a day with two recordings on the last ski day: the summary shows only on the second), anything not proved.

## Risk (estimate)

Small to medium: moments are derived data, no recording or server row changes. The counter fix changes numbers in the trip summary and in the first-colour day number only for split days. The display rule changes what a story shows only on the last ski day.

## Added 24.12.2026 (manager, after Pini opened the sessions)

- Two lanes: Android `claude/trip-summary-android` (Opus 5.6, **owns the moments fixtures and the date helper cases; push the shared fixture commit FIRST, within about an hour**) and iPhone `claude/trip-summary-ios` (Opus 5.6; starts by reading and writing the iPhone rule and tests, then merges the Android fixture commit by fetching that branch by name). Neither edits `docs/STATUS.md` or the Monday board: put your log line in the report.
- Do not edit `redesign/DayMountain.kt` or the P1 files (`claude/dayrec-keep-android` is on them): do the display-time filter in the moments load layer (`MomentsStore`) so the story screens need no change; if a screen file truly must change, tell the manager first.
- Mock data: synthetic recording files (two recordings on the last ski day, three, one, a cut recording resumed, a recording that crosses midnight) from `tools/dayrec/`; mark every proof that is only on mock data.
- Keep the date rule identical to `DaySummary.dayOf` (Android) / `DayUploadSummary.day` (iPhone): read them, do not change them.
- Report: branch and commit, the fixture cases and results, `history.days` (all-time) was left as is and why, what Pini checks on his phone, what was proved only on mock data.
