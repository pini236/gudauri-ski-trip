# iPhone batch 3: design review

Design reviewer, 1.12.2026, read only. Same format as `review-ios-batch2.md`.
Runs: I5b 46563102054 (`trip`), I8 46561970197 (`dayrec`), I9 46568565875 (`story`), shell session 4 46570522711 (`shell`), I8b 46572900807 (`dayrec2`). The ski-day screens that are not yet on the shell show the old home faded behind them; that is not judged.

## I5b trip form, place and flight sheets: GO

The form (he/ru/en, day/night, empty), place list (he/ru/en), flight number sheet (he/ka) are fine. **T1 from batch 2 is fixed:** at AX2 the trip card wraps the date and the flight number instead of cutting them (`card-he-ax2`, `form-he-ax2`).

## I8 ski day screens: GO, two fixes

Fine: standing, walking, near a lift (with and without a report, ka), break, one descent done (he, ru AX2), no ride (he, ru night, old day), my days (he, en night, AX2, empty), records and their empty state, the dock record button.
- **D1 (missing content):** the quiet descent (`dr-descent-en-day`) shows the speed and "Hold to finish" but no run name. The approved quiet mode (decision 84) is speed, run name and finish.
- **D2 (to match the board):** "Hold to finish" is a large empty framed box with a small label in the middle (`dr-descent-en-day`, `shell-finish-he-day`). On Android it is a button that fills while held. If the empty box is the hold target, it needs the fill shown; as drawn it reads as an empty sheet.

## I9 story, player, share: GO, one fix

Fine: the story page (he/ru/ka, night, AX2), the player (he, ru, AX2), the finale, the photo card (he/ru/en night) and the video card with play.
- **S2 (large text):** the share sheet at AX2 (`st-share-video-ax2-en-day`) keeps the normal size: the top bar and the four buttons do not grow.

## Shell session 4 (lifts, reminder question, recording pill, finish): GO

Fine: the lifts sheet (he, AX2), a lift page in ru, the reminder question (he day, en night), the recording pill at the top and the time in the dock (he, en night, AX2), "live for a moment" tag, far and away, the wired run card, shelf, ski pass, trip, season and group gate.
- Re-look of batch 2: **P1 fixed** (the lift page lists "Snow Park" only, no raw id, `shell-lift-ru-day`); **R2 fixed** (the run card's foot row shows a video frame, `shell-run-he-day`). R1, R3 and R4 have no new shot.
- The finish sheet shares D2 above.

## I8b day map card: GO, one fix

Fine: the example banner, the day drawn on the picture, the title and story lines in he/ru/en, day and night.
- **M1 (large text):** at AX2 (`day-map-ax2-en-day`) the text keeps its normal size.

## Not verified

A device, 30 fps, motion (hold fill, player swipes), VoiceOver; batch 2 R1, R3, R4.
