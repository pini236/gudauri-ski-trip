# P4 (i): a descent with no GPS reception is saved (24.12.2026)

Owner: Android builder (Opus 5.6, owns the shared fixture), branch `claude/dayrec-gap-android`; the iPhone port is a separate session opened after the Android fixture is pushed. No store or TestFlight upload, nothing on the live server, no merge to `main` (the manager merges). Read first: `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (D4, P4 and section 8) and the architect's verdict, follow-up 8 in `docs/ARCHITECTURE.md` (dayrec rows).

## Why
Pini: "a descent with no reception must be saved too". Today a descent whose GPS dropped out is not detected, so a real ski day can look empty and (before P1) was deleted. The recording keeps what the GPS gave; the analysis must still find a descent when the **height before and after a GPS hole** shows one.

## Rules (architect, GO, analysis only)
- **Analysis only.** Do not touch the recorder (`DayRecService.kt`, `DayLog.kt`, `DayEngine.kt` if it is the writer, iPhone `DayRecorder.swift`) and do not add any sampling in the recorder (pressure samples during holes are P4 (ii) and (iii), after the trip).
- Height on both sides of a hole: Android uses the point's pressure altitude when the points carry pressure, otherwise the GPS altitude; iPhone GPS altitude only (no barometer).
- An **unidentified descent** (an empty `n`, no run names, never a guessed run) is created **only if the drop is 50 m or more and the hole is under 30 minutes**. Larger holes or smaller drops: no descent.
- A recording with **no fix at all** is a kept day with no descents (nothing to detect).
- Two numbers, not tuned to look good: thresholds come from the architect; any change is his.

## Shared fixture, first deliverable
New fixture `tools/fixtures/dayrec-gap.json` and a reference rule in `tools/dayrec/` (pattern: the existing `dayrec-*` fixtures and reference implementations there). Cases (synthetic, mock): a clean hole with a 120 m drop; a drop of 49 m and 50 m; a hole of 29 and 31 minutes; a hole before and after with altitude from pressure; the same from GPS altitude only; two holes in a row; a hole across a lift ride; no fix at all; a hole at the very start or end of the recording. The Android implementation passes all cases; push the fixture **first** (within about an hour) so the iPhone port can start from it.

## Check the consumers (regression guard)
List every consumer of the descent list and say what an unidentified descent does there: the day screen and card, `MomentsStore`/`Moments.kt` (bests, `hasDescents`, `history.days`, trip), the list sums, records matching, the film/share, `DaySummary` (`seq` items, `totals`, the server allow-list: does it accept an item with an empty `n`? the server files belong to the server lane; report, do not edit). Where a consumer would break or show nonsense (a run name that is empty, a record on a guessed descent), propose the fix to the manager before you build it. No regression is the first rule: a day that has fully recorded descents must produce exactly the same result as before (add a "same as before" fixture check over the existing fixtures).

## Mock data you may use
Synthetic recording files built from the existing replay and field-day tools in `tools/dayrec/`; the emulator's mock location and sensors in the Android QA; the sample day. Mark every proof that is only on mock data. A real-phone check stays Pini's.

## Report to the manager
Branch and commit, the cases and results, the consumer table, what was proved only on mock data, what Pini can check on his phone (a recording with a real GPS dropout), anything you could not decide.
