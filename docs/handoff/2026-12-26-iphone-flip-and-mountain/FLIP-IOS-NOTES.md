# iPhone list by date, the switch-on (R33): what the flag changes

`DaysByDate.enabled = true` on branch `claude/flip-days-ios`. Mock data, simulator only, not on a device. The shots below were taken with the QA switch `bydate`, which opened the same code before the flag was on.

Runs: A = 51820190797 (25.12, `shots=bydate`, latest), B = 51757235436 (25.12, `shots=bydate,dateday`), C = 51780098081 (25.12, `shots=delall`), D = 51797444079 and 51780847637 (25.12, `shots=datemedia`).

## Every screen the flag changes
| Screen (code) | With the flag on | Seen drawn in |
|---|---|---|
| My days (`MyDaysV2.swift`, `DatesList.swift`) | a card per date, the trip card over the dates, the entry "Other recordings", "Delete everything" last | A `bd-list-*`, `bd-cards-*`; C `da-*` |
| My days with no ski day | the empty state, and the entry only when it holds something | A `bd-empty-he-day`; C `da-gone-he-day` |
| My days while the first recording of a date is made | its card has hours only, no trip card, no delete line | NEVER; new `bd-rec-first-he-day` |
| My days, menu and records by the flag alone, nothing recorded | empty list, the tile's "sample day" line, empty records | NEVER by the flag; new `bd-none-he-day`, `bd-none-menu-he-day`, `bd-none-records-he-day` |
| Menu tile (`ShellView.swift`, `menuLine`) | the trip's days and km; before, always the "sample day" line | A `bd-menu-he-day` |
| Other recordings (`OtherRecordings.swift`) | new screen, only by date | A `bd-others-*` |
| A recording behind that entry (`DayRecScreens.swift`, `DayOrOther`) | its own end screen with delete, not the ridge page | A `bd-later-*`, `bd-away-*` |
| The day of a date with several recordings (`DayOfDate.swift`) | one page over all of them | A `bd-day-two-he-day` (real route); B `dd-two-*`, `dd-seam-*`, `dd-reasons-*`, `dd-six-en-day`, `dd-end-*`, `dd-deleted-*` |
| The day of a date with one recording | today's page and a delete line at its end | B `dd-one-he-day`, `dd-one-end-he-day` (the page alone); through the real route: new `bd-day-one-he-day` |
| Ridge page heads (`DayRidge.swift`) | rows after midnight come last, under their date | B `dd-late-he-day`, `dd-late-ru-day`; `dd-midnight-*` for several |
| Story, share and film of a date (`StoryFlow.swift`, `ReplayScreen.swift`) | over all the recordings of the date | D `dm-*` |
| Records (`RecordsPage.swift`) | only from Gudauri; "in a day" is of a date | A `bd-records-he-day`, `bd-records-ru-day` |
| The end after Stop (`ShellDayEnd.swift`, `ShellView.swift`) | "Saved in Other recordings" and a delete button; hours and minutes from an hour | A `bd-stop-*`; outside Gudauri with no descents: new `bd-stop-out-he-day` |

Not changed by the flag: the example day, the run-done card, recording, the summary's day count (already by date).

## Shot lists
- `bydate.txt`: `bd-off-he-day` stays: it draws the OLD list from made-up values and does not read the flag. `bd-off-menu-he-day` is now `bd-none-menu-he-day` (same route). `bd-off-stop-he-day` is now `bd-stop-out-he-day`: its route follows the flag, and the old sheet is still drawn by `dr-noride-*` in `dayrec.txt`.
- `rec=1` with `bydate` now also makes the newest made-up recording the running one, so `da-recording-he-day` shows 14.1 with two finished recordings and one being made (its numbers go down, on purpose).
- Lists not touched that draw something else from now on: `shell-noride-he-day` (`shell.txt`) and `entry-records-he-day` (`dayrec3.txt`).

## Trip card (R32 follow-up)
Digits in run A, measured by connected dark shapes in the 1206x2622 shots: `bd-list-he-day` 60 to 61 px, `bd-list-ka-xl` 63 to 65 px (larger text size), en, ru, ka and he night 60 to 61 px, `bd-cards-he-day` 60 to 61 px, the old list `bd-off-he-day` 60 to 61 px. All full size, with the cards loaded. The cause of R32 is not known and it was not steady, so `bd-list-he-day-2` and `bd-list-ka-xl-2` take the same screens again. Run 51971150212 (`5d992a564`, the flag on): `bd-list-he-day-2` 60 to 61 px, `bd-list-ka-xl` and `bd-list-ka-xl-2` 63 to 65 px. `bd-list-he-day` was taken before the cards loaded (empty state), so it measures nothing.

While the list is being read the screen says there are no ski days yet and offers to record, also to someone who has days. The old list did the same (both start from an empty value); not changed here.

## App tests in run 51971150212
Two of 15 failed, both `DayKeptTests`. By reading: `BoundaryTests.testAccuracyDoneFromSideQueue` really begins a recording in the days folder and left it there, unclosed and with no readings. It is newer than the recording `DayKeptTests` makes (start one minute back), so `settle()` judged it. With the flag off that gave the no-descent end, so the test passed on the wrong recording; with it on, an unclosed recording with no readings is "failed" and gets no end screen, as designed. The app is not changed: `BoundaryTests` now removes what it began, and `DayKeptTests` checks that the end is of its own recording.

## "Delete everything" and VoiceOver (read, not tried with VoiceOver)
- Label: the armed line is a button whose label is the whole sentence (what goes, and "tap again to confirm"). Fine as it was.
- Double tap: one double tap is one press, so two are needed; with VoiceOver there is no timer and the line rests when the focus leaves. Fine as it was.
- Recording: the line is not in the list while recording, and both the tap and the delete itself refuse. Fine as it was.
- Added: nothing in the code made sure the new words are heard after the first double tap, and a person who hears nothing may repeat it and delete. The sentence is now announced (only with VoiceOver on).
