# iPhone: prepare the switch-on of the list by date (register R33, the iPhone half of R12)

Request: Pini, 26.12.2026 15:45Z (relayed with his Allow): prepare the iPhone list by date for switching on, and look at the trip card of the by-date list again. Session opened by the manager on standing D21 (Opus 5.6, branch only). You may NOT merge, upload to TestFlight or touch the store.

## Read first (short)
- `CLAUDE.md`, `app/ios/CLAUDE.md`, `docs/STATUS.md` (top table and the R31/R32 log lines), `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` register rows R12, R31, R32.
- The Android flip is the model: merge `89e3c44e3` (flag, three texts, QA scenes on the by-date markers). The three texts are already in `i18n/strings.json` on `main`.

## Branch
`claude/flip-days-ios` from `main` (head `c4e20e030` or later). Push to that branch only. Push with `[skip ci]` in the commit message; the manager dispatches the ONE Mac run (`shots=bydate,delall`) when you ask. You have no Swift toolchain here; the Mac run is the compiler.

## Do
1. **Turn it on:** `DaysByDate.enabled = true` in `Packages/GudiCore/Sources/GudiDomain/MyDays/DaysByDate.swift`. Fix every test and every QA shot list that assumed it OFF (look for `testTheListWithTheFlagOffIsAsBefore`, shots that mean "the store list" such as `bd-off-*`: they must keep drawing the OLD list through the qa switch that exists for it, or be removed with a one-line reason). The old list code stays in the app (no deletion).
2. **Every screen the flag changes**, found by reading (`grep DaysByDate.on` gave: `MyDaysV2.swift`, `DayRecScreens.swift` `DayOrOther`, `RecordsPage.swift`, `DayRidge.swift`, `ShellDayEnd.swift`, `ShellView.swift`, the menu tile line): write one line each into `docs/handoff/2026-12-26-iphone-flip-and-mountain/FLIP-IOS-NOTES.md`: what it draws with the flag on, and which earlier shot showed it (run id and shot name). Anything never seen drawn gets a shot in `app/ios/qa/shots/bydate.txt` or `dateday.txt` (do not change the other lists).
3. **The by-date trip card (R32 follow-up):** the list by date keeps the delete-all `ScrollViewReader` and `.id("list")`, and its cards load after the first layout. In the Mac run the four trip-card numbers (days, descents, metres, km) must be as large as before: digits about 60 px tall in a 1206x2622 shot, half size was 29 px. Measure it yourself in `bd-list-he-day` and in `bd-list-ka-xl`, after the cards loaded (add a wait or a second shot of the same screen if needed). If it is small, find the cause and fix it in the by-date list only.
4. **Delete-all line, accessibility:** read `DeleteAll.swift` / `DeleteEverything.swift`: the armed line must have a label that says what a second tap does, work with a VoiceOver double tap, and not be reachable while recording. Fix only what is wrong.
5. **PARITY:** mark the row of the by-date list for iPhone as "on" (one row, in the same commit).

## Do not touch
Recorder, analysis, upload, `DayCheckpointRules.live` (stays false), `server/`, `i18n/strings.json` (a missing text goes to the manager), Android files, and the files of the other lane (the mountain picture): `DayRidge.swift`, `DayOfDate.swift`, `DayMapCard.swift`, `MountainWindow.swift`, `DateDay*.swift`, `ReplayScreen.swift`, `DayRecScreens.swift` (read only for you; a one-line hunk there is allowed if the flag needs it, tell the manager).

## Report (at most ten lines, to the manager session)
Branch head, what the flag changes, what was never seen drawn and which shot you added, the trip-card digits you measured, anything for Pini. Then the manager dispatches the Mac run; after it you read the shots and report again. Not on a device. No text of yours to Pini.
