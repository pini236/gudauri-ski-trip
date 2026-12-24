# Hand-off: a descent in a GPS hole (after the Android part, 24.12.2026)

The rule is step 11 of `tools/dayrec/README.md`; the numbers are `hole` in `tools/fixtures/dayrec-params.json` (50 m down, 150 m on the ground, under 30 min). The architect's: `docs/ARCHITECTURE.md`, follow-ups 8 and 9. Reference: `tools/dayrec/analyze.py` (`_hole_drop`, `_hole_descents`, `_join_holes`). Cases: `tools/fixtures/dayrec-gap.json` (32), written only by `python3 tools/dayrec/gap.py --write`.

## The segment

- **All of the descent in the hole:** `type: descent`, `gap: true`, `legs`, `stops`, `offpiste` empty, `dist_m` 0, `moving_s` 0, speeds null, `drop_m` real. `top_m` and `bottom_m` can be null.
- **Only its start or end in the hole:** the recorded descent, no `gap`. It has `gap_parts: [{t0, t1, drop_m}]`; its times and `drop_m` include the hole; legs, distance and speeds are the recorded part only.
- **A hole in its middle:** the descent as it always was, neither field. The day's `gaps` list has the hole.
- Both fields are absent everywhere else. Both kinds count 1 in `stats.descents`.

## Android

- `analysis/Analyzer.kt`: `final(..., holes = false)` by default, so the recording screens (`DayEngine`) are unchanged. `holeDescents`, then `joinHoles`, before the segments get their numbers; the heights are in `calibrate`.
- `DayAnalysis.kt`: the only caller with `holes = true` (`write`, the saved result). It also redoes a result older than its log or with another point count, and gives moments only to a day with its closing line.
- `ResultJson.kt`: writes `gap` and `gap_parts`.
- `dayrec/ui/DayModel.kt`: `Descent.gap`, `gapMinutes` (the row) and `holeMinutes` (the chip). `redesign/DayTimelineUi.kt`: the row and chip of board `DD63`.
- Test: `HoleDescentsTest.kt`. `AnalyzerFixturesTest.kt` also checks that the older days are identical with the step on and off.

## DD66: the end card and the notification (Android)

- `redesign/RunDone.kt` `ended()`: the notification. `redesign/RunDoneCard.kt`: the card. Both pick the descent with the largest `dist_m`, so a hole descent is chosen only when there is no recorded one; `d.optBoolean("gap")` tells.
- Today both say `app_rec_off` ("Part off the runs") and a dash for the speed, and the card offers a film with no line.
- The minutes text is `gapTitle` in `DayTimelineUi.kt` (private there): `app.rec_gap_title` up to a minute, else `app.rec_gap_len`.
- `redesign/Notice.kt` and `LiveDay.kt` use the live ride, which never has a hole descent.

## DD64: a day whose only descent is a hole (not built)

The board has no km and no film, story or share. Today the timeline row is right, but the numbers show 0.0 km and the buttons are still there (`DayRidge.kt`, `DayMountain.kt`).

## The iPhone port

- `DayRecAnalyzer.swift`: the same three functions in the saved result only, with a default of off. iPhone records no pressure, so its real days use GPS altitude; the fixture's pressure cases still have to pass.
- `DayRecResult.swift` has `gap: Bool?` on `Segment` (from the summary-once work); it needs an optional `gap_parts`.
- Compare by the rules of `tools/dayrec/compare.py` plus `gap`, `gap_parts` and which heights are null, and run every case of `dayrec-cases.json` with the step on and off.
- Then the row and chip of `DD63`, and `DD66`.
- `analysis` is raised once, after both platforms merge (architect); until then days already analysed keep their old result.

## Not proved

- Every hole case is mock data. 50 m and 150 m were never tried against real GPS or barometer noise.
- The row, chip and dashed node compile and their data is tested, but nobody has seen them drawn: no emulator shot, no phone.
- A joined run whose end was lost gave 551 m where the mock run has about 544 m (the height at the edge is smoothed).
- Days already caught by the old partial-result bug get a full result on the next opening, but keep their partial moments.
- What Pini can check: a recording with a real signal loss during a descent. Not possible at home.
