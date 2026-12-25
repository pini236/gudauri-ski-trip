# Days by date: no row for a plain gap, Gudauri-only records, midnight order, Android first (L17)

Opus 5.6, branch `claude/days-by-date-quiet-android` from `main` (after the media fixture branch is merged), branch only, the manager merges. Mock data, not on a phone, dark flag stays off. This lane owns the shared fixtures (`tools/fixtures/days-by-date.json`, `tools/dayrec/days.py`, `tools/fixtures/day-screen.json`, `tools/dayrec/dayscreen.py`); the iPhone step B and A2 builders merge your fixtures before they port.

## Source of truth (read these, nothing else is needed)

- Pini's answers: `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` sections 16 and 18.
- The architect's shapes (GO, follow-up 21, `docs/ARCHITECTURE.md`): below, in short.
- The redrawn boards: `design/handoff/2026-12-24-days-by-date/README.md`, "The day screen", Timeline bullets, boards `DD53`, `DD54`, `DD58`, `DD65`, `DD67` (new state), `DD62`; `DD53B` is the old row and is NOT built.

## Three changes

1. **Records only from Gudauri (A2 answer).** Additive case in `days-by-date.json` and `days.py`: an outside-Gudauri day bigger than any Gudauri day sets no record; a mixed date counts only its Gudauri descents. Existing records: recompute the board from the day files on read, so outside records drop off; rewrite nothing saved, old moments and story lines stay (follow-up 12). If Android stores a running best anywhere, rebuild it once from the files, never edit it in place. Update `RecordsScreen.kt`, `Records.kt` and the end screens by date accordingly.
2. **No row for a plain gap (A1 answer).** `dayscreen.py` stops emitting the timeline `seam` row; the chart `seam` segment stays as geometry (the ridge and the x axis need it) with no minutes shown; do not delete the kind. A recording in the gap that did not work (failed, empty, no location) gets its own row kind (for example `unrec`) with a reason code mapped to an existing string key, never free text (`app.md_rec_none`, `app.md_loc_none`); a failed analysis stays hours only (no string exists, Pini has not asked for one). A recording outside Gudauri WITH descents worked, so it gets no row; no-descent or no-location recordings before the first or after the last shown one get no row. A cut recording keeps its tag (`DD54`, `app.md_cut`). Regenerate `day-screen.json` keeping every case, add one case per reason and a gap that yields no row. `app.day_unrec` is no longer needed in the UI (the string may stay).
3. **Midnight (DECISIONS 18).** Sort chapters by timestamp, not by hour of day, on the day page, so rows after midnight of an evening recording go to the END of the day. Golden vs `DD59` stays byte-equal for a non-crossing recording; add a second golden for the crossing case. The after-midnight chapter name comes from the boards (`DD62`); if a board needs text that does not exist, stop and ask the manager, no new text without Pini. Use the recording's own time zone as in follow-up 15. No "Night" label (not decided).

## Hard rules

- Behind the dark flag; one recording that does not cross midnight is byte-identical to today (golden). Never analyse a running recording; opening a day never runs the Moments counters (guard test stays).
- Not in this lane: recorder, analysis and upload files, `DayList.kt` rules (A2 merged), iPhone files, `i18n/strings.json` new keys unless a board needs one (four languages, no explanatory lines).
- CI is the compiler. `android` on the branch; `android-qa` `bydate` is dispatched by the manager (ask first). Add or update the PARITY rows. Do not edit `docs/STATUS.md`; report only at the end or when stuck, at most ten lines and the branch head.
- When the fixtures are green, tell the manager at once (before the UI work is finished) so the iPhone builders can start on the fixtures.

## Two small riders (added 25.12.2026 at the audit, DECISIONS 24 and 25), each its own commit

4. **A17, end screen after Stop with no descents (`EmptyEnd.kt` and the example day's end screen):** drop the second "Example" tag at the top and show the length as hours and minutes without seconds, as board `DD29` draws it (3:28, not 3:28:18). The tag on the example day's own card stays. No new strings. The approved boards already show this, so no new board is needed (Pini did not decide it himself; the team follows the boards, DECISIONS 24).
5. **A19, "Delete everything" while a recording runs:** `DayStore.deleteAll()` (`DayLog.kt:239`) deletes every day file including the one being recorded; the list calls it from `DayList.kt` (about line 316). Hide the line while a recording is in progress, in the list file only (no recorder file, `deleteAll` itself unchanged). Where the line exists with the flag off, this one condition is the only flag-off change in the lane. A unit or QA proof that the line is absent while recording and present otherwise.

`DayList.kt` is allowed for rider 5 only; every other rule in "Hard rules" stays.
