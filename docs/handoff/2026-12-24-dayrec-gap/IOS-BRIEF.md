# iPhone: descents in a GPS hole, the row, and DD66 (build brief, 24.12.2026)

You are an Opus 5.6 builder (L6i). The Android analysis is merged on `main` (branch `claude/dayrec-gap-android`): the shared fixture `tools/fixtures/dayrec-gap.json` (32 cases, the 25 older cases unchanged), `tools/fixtures/dayrec-params.json` (`hole`: 50 m, 1800 s, 150 m), the rule in `tools/dayrec/gap.py` and `analyze.py`. You port it to the iPhone. Reports go to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`), English, at most ten lines and a link.

## Read first
`docs/STATUS.md`; `docs/handoff/2026-12-24-dayrec-gap/NOTES.md` (everything you need: the segment shape, "The iPhone port", what is not proved); architect follow-ups 8 and 9 in `docs/ARCHITECTURE.md`; design `DD63`, `DD64`, `DD66` (`design/handoff/2026-12-24-days-by-date/README.md`); `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` (D4, D24, section 11).

## Scope
1. `DayRecAnalyzer.swift`: the three functions (`_hole_drop`, `_hole_descents`, `_join_holes` in the Python reference) in the SAVED result only, default off, so the recording screens are unchanged. iPhone records no pressure, so real days use GPS altitude; the fixture's pressure cases must still pass.
2. `DayRecResult.swift`: add an optional `gap_parts` to `Segment` (`gap: Bool?` exists from the summary-once work).
3. Compare by the rules of `tools/dayrec/compare.py` plus `gap`, `gap_parts` and which heights are null, and run EVERY case of `dayrec-cases.json` with the step on and off: the older days must be identical.
4. The timeline row and chip of `DD63`, the day of `DD64` and the end card of `DD66` (`Shell/ShellDayEnd.swift` and the card: a hole-only descent has no name, no speed, no film, no share; today the iPhone card would show an empty name and 0 km/h). No new strings; if one is needed, stop and tell the manager. The iPhone has no run-done notification.
5. A hole descent never makes a longest-descent or speed moment on iPhone either (`MomentsBook` leaves `gap` out of `longest_m`; pin it with a test).

## Not yours
Do NOT raise the `analysis` version (the manager does it once after both platforms have the rule). Recorder files (`DayRecorder.swift`), list files (`MyDaysV2.swift`, `MyDaysRules.swift`: the A1 lane), the moments counting files that the W7 branch (`claude/ios-day-count`) changes (`DayRecMoments.swift`, `MomentsStore.swift`: read only; if you must change `MomentsBook.swift` for item 5, keep it to the one rule and tell the manager, W7 owns the counting), shared fixtures (read only), `i18n/strings.json`, `server/`, `app/android/`.

## Proof you owe
Linux logic tests (`GudiDomain`) over the 32 cases and the older cases on/off; `iOS` push run green on the branch (Linux logic tests, app build; app tests run on `main`); a `shots=` run for the row and the end card if a part exists for it (ask the manager before dispatching a Mac run: the Mac runner takes at most two iPhone branches at once and W7 is the other). Say what is only mock data. Not on a device. Nothing to Apple or TestFlight.

## Branch and merge
Branch `claude/dayrec-gap-ios`, from `main`. Merge `main` in before every CI run. Branch only; the manager merges.
