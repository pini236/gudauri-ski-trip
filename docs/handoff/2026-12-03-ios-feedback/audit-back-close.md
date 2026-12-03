# Audit: back and close controls (3.12.2026, read-only, code read on `main` `e1316a32`, not run on a device)

Source for ledger rows I-1, I-3, I-4, I-5. Paths under `app/ios/Gudi/` unless stated.

## How it works today
- Root `NavigationStack` (`App/GudiApp.swift:79`); its bar is hidden on the shell (`GudiApp.swift:81`, `Shell/ShellView.swift:236`). **Pushed pages show the system bar with the back chevron** (`UI/Screen.swift:3-21`); no `navigationBarBackButtonHidden` anywhere. Only the 5 games hide the bar (each has its own `GameBack`).
- Shell sheets: `ShellView.swift:237` (menu), `:252` (`shell.sheet`), `:265`, `:268`, `:272`. The only `fullScreenCover` is the share screen (`DayRec/StoryFlow.swift:40`).
- The only accessibility escape handler: `DayRec/StoryPage.swift:378`.

## Fine (a visible control exists)
Pushed pages (map, meet, games list, group pages, about/settings, licenses, trip form, ski pass page, record, my days, replay), group page and invited screen (chevron over the hero picture; contrast risk), day ridge / story page / records page (own chevron; system bar maybe doubled, unverified), the 5 games (`GameBack`; Merge game-over overlay covers it, only Again/Continue), food screen, Me sheet and delete page, ski pass / invite / invitation sheets, language sheet (xmark), sign-in, where-am-I ask, notification ask (text "Not now"/"Later"), hints (xmark ring + VoiceOver actions), meetup time / trip pickers / flight sheets (xmark or Cancel), story player and share screen (xmark / chevron / escape action).

## NO VISIBLE EXIT (drag down or tap outside only)
- Menu sheet (`Shell/MenuSheet.swift`; grabber only, `ShellView.swift:247`); tap above works at the 0.68 detent.
- Trip pass sheet (large only, `Shell/ShellSheets.swift:52`).
- Group sheet (large only, `ShellSheets.swift:79`; the `onClose` parameter is never used, `Group/Sheet/GroupSheet.swift:13`).
- Gate, lifts, lift, season sheets (`ShellSheets.swift:27-33, :62-72`); the lift panel's "Runs" button does close it.
- Runs shelf (`Runs/RunShelfView.swift:100`; the dock hides while it is up, `ShellView.swift:209`): drag down only.
- Run card, low and full (`Runs/RunCardView.swift:217`): drag down, or tap the empty mountain (`ShellView.swift:433-436`); no escape action.
- Station sheet (`Runs/StationSheet.swift:67`).
- **Run-done card (`ShellView.swift:171-192`, `DayRec/DayLiveScreens.swift:183`): no exit at all** (only Again / Film / Share; not even a gesture).
- Finish sheet (`Shell/ShellRecord.swift:30`): hold-to-finish only, no cancel (tap above at the 140 pt detent).
- Record permission sheet (`DayRec/DayRecScreens.swift:131, :344-361`): only "Go"; binding is `.constant`, so swipe-down probably cannot dismiss it (unverified; design says X02 is dismissible).
- Records sheet (`DayRec/MyDaysV2.swift:241, :288`).
- Map panels run/lift/list/weather/status (`Map/MapScreen.swift:183-190`).
- Trip calendar sheet (`Trip/PassEditor.swift:81`, `Trip/TripFormScreen.swift:152`): month arrows and Save only.
- Group sub-sheets FlightPickSheet / EditGroupSheet / GDateSheet (`Group/GroupPage.swift:345, :412`, `Group/AdminScreens.swift:102`).

## For users without gestures
Every "NO VISIBLE EXIT" surface can only be left by a drag or a tap outside (and tap-outside does not exist at the large detent). Switch Control, Voice Control and AssistiveTouch can synthesize a swipe, but with effort. VoiceOver's two-finger scrub probably dismisses real UIKit sheets (unverified); the custom shell layers (shelf, run card, station, run-done card) are plain SwiftUI views with no escape handling.

## It was a design decision, not an oversight
- `design/handoff/2026-11-30-ios-adaptation/part-1-sheets.md:24-37`: table of how each surface closes (run card, shelf, lifts/station, group = drag down; menu = drag down or tap above; pushed pages = back button + edge swipe; story = swipe down or X). No visible close specified for shell sheets.
- `part-2-gestures.md:5` says "Our round back button stays (approved look); the system nav bar is hidden". **The code shows the system bar instead** (mismatch, ledger I-4).
- Canvas `design/redesign/canvas/project/IP2-Gestures.dc.html:913, :6770`: "On iPhone there is no system back button. There is edge swipe, only on pages. On the mountain, in sheets and in the story: none."; also `IP1-Sheets.dc.html`, `IP00-iPhone.dc.html:80`, `D14-Platforms.dc.html:155`; `docs/handoff/2026-11-30-ios-parity/AUDIT.md:547, :566`; `app/ios/CLAUDE.md:22`.
- Nothing in `docs/` or `design/` mentions Switch Control, Voice Control or AssistiveTouch. No rule in `docs/DECISIONS.md` about back buttons.

## Android (`app/android/app/src/main/java/io/github/pini236/skiapp/`)
- `MainActivity.kt:790` handles Back for every pushed route; BackHandlers cover the menu, shelf, station, food, ride/film, lifts, skipass, trip, meet, where-am-I ask, people/gate, group sheet, day screens, run-done card, hints, far dialog and each game's phases. Language sheet also has a visible X.
- **Gaps (ledger I-3):** the run card `RunSheets` (`redesign/LiveRunFull.kt:100-172`, wired at `LiveMountain.kt:768`) and the season sheet `LiveSeason` (`redesign/LiveSeason.kt:66-73`) have no BackHandler and no visible close: system Back falls through and **exits the app**. The day-cut dialog swallows Back on purpose (X01).
