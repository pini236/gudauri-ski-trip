# A2 Android: the hide rule and "Other recordings" (build brief, 25.12.2026)

You are an Opus 5.6 builder. A1 (the list grouped by date) is merged to `main`, dark flag off. You add A2 on top of it, in the same files. **This hides recordings that the Android list shows today, so it must never hide a real ski day.** Reports go to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`) in English, at most ten lines and a link to a file.

## Read first (in this order)
1. `docs/STATUS.md` (rules) and `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md`: D5 to D8, D16 to D20, sections 11, 12, 13.
2. `design/handoff/2026-12-24-days-by-date/README.md`: "The bottom entry and Other recordings", "A recording with no descents, or outside Gudauri", "Delete", "Risks" 4, 5, 6, 12, 13. Boards `DD12` to `DD16`, `DD20` to `DD22`, `DD25` to `DD27`, `DD29`, `DD60`.
3. `docs/ARCHITECTURE.md` follow-up 11 conditions 1, 6 and 7, and follow-up 12.
4. The merged A1: `redesign/DaysByDate.kt`, `redesign/DayList.kt`, `tools/dayrec/days.py`, `tools/fixtures/days-by-date.json`, `DaysByDateTest.kt`, `DaysByDateFlagTest.kt`.

## Scope
- **The hide rule.** With the flag on, the list shows only recordings that are in Gudauri AND have a descent (a no-signal descent counts, its metres count). Everything else sits behind ONE entry after the last date and before the sample day, with its count, and no entry when it is empty. Not analysed, still being analysed or failed is NEVER "no descents": it stays in its date showing date and hours, never goes to the bottom entry, and is not in the trip count until analysed (fixture cases for both). A recording being made now belongs to today and is not hidden.
- **The screen behind the entry** (`DD12` to `DD16`): a flat list, newest first: date, where (`In Gudauri · no descents`, `Outside Gudauri`, `Outside Gudauri · 6 runs`, `No location received`), hours, length. No place names (no service). Delete here is per recording (two taps, only by the user), as the date card's delete.
- **A recording with no descents or outside Gudauri**: after Stop, today's end screen with one new line `Saved in Other recordings` (`DD25` to `DD27`) and one title, `app.empty_title`; opened later (`DD20`, `DD22`) the same screen without the sample card and the saved line, the date and hours in place of "Today", a back button (A1 already added the date line in `EmptyEnd.kt`); outside Gudauri with descents (`DD29`): the same screen with length, descents and metres, not the day screen.
- **"Delete everything"** also deletes the other recordings: its confirm line says so (`app.days_delete_all_sure` is in the flip commit; keep today's text with the flag off).
- **Part 2, only after part 1 is green: D9, "biggest day" per date** (Pini's conditional yes, section 13): the records ("your records") count the biggest DATE, not the biggest recording, from the same `days-by-date.json` grouping. If it needs a new text or changes how a record looks, STOP and tell the manager: the designer draws one board first (rule 7). Records stay per recording until then.

## Rules that are not negotiable
- **Shared fixture first.** You now own `tools/fixtures/days-by-date.json` and `tools/dayrec/days.py`. Extend them ADDITIVELY (new keys and new cases only, never change an existing value: the iPhone port reads them in parallel). Push the extended fixture as your FIRST commit and tell the manager. New cases: the hide rule for each kind (in Gudauri with no descent, outside, outside with descents, no location, hole-only day), analysis states never hidden, a running recording, a date that mixes shown and hidden recordings, the entry's count.
- **Same dark flag** as A1 (`DaysByDate.ENABLED`, `on()`); with the flag off nothing changes (the golden test of A1 stays green). New texts only as NEW keys; the flip commit changes the old ones.
- **Architect condition 7:** A2 must not ship before the no-GPS descent rule AND the one analysis-version raise (2 to 3) are in. The rule is merged on both phones; the raise is on `claude/analysis-v3` and merges today. After the raise a day waiting for re-analysis shows as not analysed, never hidden. Your tests must cover that.
- You do not touch: recorder files, `DayAnalysis.kt` and the analysis files, `DayMountain.kt`, `DayRidge.kt`, `DayTimelineUi.kt` (the step B lane owns them), moments files, `dayrec/upload/`, `app/ios/`, `server/`, `site/`. Your files: `redesign/DayList.kt`, `DaysByDate.kt`, `EmptyEnd.kt`, `MyDaysRules.kt`, a new other-recordings screen file, `RecordsScreen.kt` and `Records.kt` (part 2), the menu and people counts if needed, `i18n/strings.json` (you own shared strings; NEW keys, ru and ka as in the handoff), `docs/PARITY.md` rows, `qa/run.sh` (new functions only; the `days_by_date` function of A1 stays).
- Ask the manager before dispatching any emulator run (`android-qa`, part `redesign4` is the one that matters); never read full CI logs, read the failing step or the FAIL lines. Merge `main` into your branch before every CI run.

## Proof you owe
Python reference passes the extended cases; Kotlin tests pass the same cases; golden test flag off; `android` green; one QA scene per board (`DD12` to `DD16`, `DD20`, `DD22`, `DD25` to `DD27`, `DD29`) with the flag on, shots looked at by you against the boards, in he and at large text; frame time of the list with the new entry (emulator ratio only). Say what was proved only on mock data. Not on a phone.

## Branch and merge
Branch `claude/days-by-date-a2-android`. Push to the branch only; the manager merges after a green run and a diff check. Do not edit `docs/STATUS.md`.
