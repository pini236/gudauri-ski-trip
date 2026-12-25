# L17 iPhone: no row for a plain gap, Gudauri-only records, midnight order, moments guard (build brief, 25.12.2026)

You are an Opus 5.6 builder. The Android lane (L17 Android, `claude/days-by-date-quiet-android`) already changed the shared fixtures and the reference rules; you port the same changes to the iPhone so that the two lanes merge to `main` TOGETHER (its fixtures turn `DayScreenTests` and `DaysByDateTests` red until you port; that is the only reason it waits). Reports go to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`) in English, at most ten lines and the branch head. Mock data, simulator only, not on a device. The dark flag `DaysByDate.on` stays off.

## Branch

Create `claude/days-by-date-quiet-ios` from the current `main` (it already holds A1, A2 and step B on the iPhone), then merge `origin/claude/days-by-date-quiet-android` into it (head `e04d48e9a` at the time of writing; if the Android builder pushes more, merge again before you finish). Your branch is then the single thing the manager merges: it carries the Android lane and the iPhone port. The shared files are READ ONLY for you: `tools/fixtures/day-screen.json`, `days-by-date.json`, `dayrec-moments-away.json`, `tools/dayrec/*.py`. If a case looks wrong, report it, do not edit.

## Read first

1. `docs/STATUS.md` (rules) and `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md`: sections 16, 18, 24, 25 (R2, R5, R23), 26.
2. `docs/handoff/2026-12-24-days-by-date/QUIET-GAP-ANDROID-BRIEF.md` (what the Android lane changed and why) and `design/handoff/2026-12-24-days-by-date/README.md` (boards `DD53`, `DD54`, `DD58`, `DD62`, `DD65`, `DD67`; `DD53B` is NOT built).
3. `docs/ARCHITECTURE.md` follow-ups 21, 24 and 25.
4. The Android code to port: `redesign/DayScreen.kt`, `DateDay.kt`, `DateDayUi.kt`, `DayTimelineUi.kt`, `DayRidge.kt`, `DaysByDate.kt`, `Records.kt`, `RecordsScreen.kt`, `EmptyEnd.kt`, `MyDaysRules.kt`, `dayrec/Moments.kt`, `MomentsStore.kt`, and their tests (`DayScreenTest`, `DaysByDateTest`, `DateDayTest`, `MomentsTest`, `TripDaysTest`).

## The port (each its own commit)

1. **Day screen model (`DayScreenTests`).** No timeline `seam` row; the chart `seam` segment stays as geometry with no minutes shown; a recording in a gap that did not work gets the new row kind with its reason code mapped to the existing string keys (`app.md_rec_none`, `app.md_loc_none`); no row for an outside-Gudauri recording with descents; a cut recording keeps its tag. Chapters sort by timestamp, so rows after midnight come last, also on the one-recording page; the golden for a non-crossing recording stays byte-equal and the new midnight golden passes. No length above the chart break (`e04d48e9a`).
2. **Records only from Gudauri (`DaysByDateTests`, follow-up 24).** Recompute from the day files on read, rewrite nothing saved; a stored record drops only when an outside-Gudauri recording still on the phone has exactly that value; a shared value stays; same function as Android, on the shared cases.
3. **Moments guard (R23, follow-up 25).** The history update writes no `best` and no steepest run for a recording outside Gudauri (same inside rule as `days.py`); the new fixture `dayrec-moments-away.json` passes and every existing moments fixture stays byte-equal. This one is NOT behind the dark flag: it changes what the stored history gets from now on, on both phones, which is why the lanes merge together.
4. **Rider A17 (`DayEndViews.swift`).** The end screen after Stop with no descents: no second "Example" tag at the top, the length as hours and minutes without seconds as board `DD29` draws it. No new strings.

## QA leftovers to fold in (from the A2 and step B iPhone builders)

- One QA line `day:<start of a two-recording date>+bydate=list`, so a shot goes through the real `.day` gate (`DayOrOther` to `DayRidgeRoute` to `DayOfDate`, `DayRecScreens.swift`); today only hidden recordings go through it.
- A scrolled AX2 shot of `bd-stop-ru-ax2` (the dock over the buttons at rest; the scroll fix is not yet proved by a shot).
- In `DayOfDate.swift` `qaScroll`, repeat the scroll until the end is on screen; in `app/ios/qa/shots/dateday.txt` more `dd-warm` lines; then look at board `DD60B` (the armed `למחוק?` button, never seen drawn) and the two shots that came out empty last time (`three-end-he-day`, `one-end-he-day`, probably a slow simulator at the fixed 6 s).
- A1 leftovers if still visible: ru stat labels break inside a word at the largest text.

## Hard rules

- Never touch: recorder files, analysis files, upload files, `i18n/strings.json` (no new text without Pini: if a board needs one, stop and ask), the shared fixtures and reference rules (read only). Only the files named in the port above, the matching tests, QA routes and `docs/PARITY.md`. Do not edit `docs/STATUS.md`.
- CI is the compiler: push the branch and read the `iOS` run (Linux tests, app build, app tests). A manual `ios.yml` run (`shots=`) goes through the manager: ask first, at most one. You are one of at most two iPhone branches on the Mac runner (the other is the recording-card port, L18 iPhone, which touches the card and upload gate, not your files).
- Never claim a screen looks right without a shot you read; say what no shot shows.
- Done when: `iOS` green on the branch incl. app build and app tests, `android` green on the merged Android head, and a report of at most ten lines with the head and what was not seen. The manager then merges the one branch.
