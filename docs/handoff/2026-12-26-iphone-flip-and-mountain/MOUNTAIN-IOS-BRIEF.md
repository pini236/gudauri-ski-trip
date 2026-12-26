# iPhone day screen: the mountain picture, the build (register R8)

Pini approved the boards `DD98` to `DD105` (25.12.2026 15:14 Israel, DECISIONS 26 item 27) and asked on 26.12.2026 15:45Z (relayed with his Allow) to start writing it now, in parallel, without waiting for the end of the round; only its Mac tests wait for a free Mac. Session opened by the manager on standing D21 (Opus 5.6, branch only). You may NOT merge, upload to TestFlight or touch the store.

## Read first
- `CLAUDE.md`, `app/ios/CLAUDE.md`, `docs/STATUS.md`, register row R8 in `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md`, `docs/handoff/2026-12-25-iphone-day-mountain/BRIEF.md`.
- **The design (read all of it):** `design/handoff/2026-12-24-days-by-date/README.md`, section "iPhone: the mountain picture on the day screen (DD98 to DD105)"; pictures and rules come from `design/redesign/tools/dd_mtn.py` and `dd_mtn_windows.py`. The Android picture is the behaviour model (`DayRidge`/`DateRidge`, `DateDayUi.kt`).

## Branch
`claude/ios-day-mountain` from `main` (head `c4e20e030` or later). Push to that branch only, with `[skip ci]`; the manager dispatches the Mac runs (ONE `shots=daymtn` to start, more only on a good reason). No Swift toolchain here: the Mac run is the compiler, so write small, reuse, and re-read your diff before every push.

## Build
Reuse: `MountainWindow`, `WinData.make` (with `pin`), `PaintedMountain.load`, `DayMapCard` (today only on the old `DayPage`), `FlewPin`, `ReplayScreen`, `DateDay.paint`. New: a `DayMapCard` that takes a ready `DayPaint.Day`, the button and the tap, the pin's clamp, the Kobi-side count line, hiding the runs for the all-no-signal date (`DD101`), the strip's trigger. **No new text** (existing keys only: `app.day_minute`, `app.film_top_speed`, `app.day_kobi_side`). The states of `DD104` and large text of `DD103` are part of the work. Placement: first on the ridge page, above the four numbers, 4:5, radius 16.

**Dark flag (mine, so it cannot reach the store before it is seen):** the picture is OFF behind its own `DayMountainPicture.enabled = false` (QA switch like the other shots, e.g. `qa.daymtn`), independent of `DaysByDate.enabled`. The manager switches it on after the shots are read. With it off the page must be byte-for-byte what it is today.

## Do not touch
Recorder, analysis, upload, `server/`, `i18n/strings.json`, shared fixtures, Android files, `DayCheckpointRules`, and the files of the other lane (the list flip): `DaysByDate.swift`, `DatesList.swift`, `MyDaysV2.swift`, `DeleteAll.swift`, `DeleteEverything.swift`, `qa/shots/bydate.txt`, `qa/shots/delall.txt`. `DayRecScreens.swift` and `DayRidge.swift`: small hunks are yours.

## QA and tests
New shot list `app/ios/qa/shots/daymtn.txt` for `DD98` to `DD105` (he, en, ru, ka where the board shows them; day and night; AX2; one recording and several; loading, cut, some no-signal, all no-signal, no film). Logic that can be tested without a device goes into a test under `app/ios/GudiAppTests/` or the Linux package (the pin clamp, the Kobi count, the hide rule for no-signal descents). The film on the phone is not changed.

## Report (at most ten lines, to the manager session)
First, before code: one paragraph of size and risk, and anything in the boards that does not fit the code (the manager decides, not you, and Pini only through the manager). Then at the end: branch head, what was seen drawn (run id, shot names), what was not, what is left. Not on a device. No text of yours to Pini.
