# iPhone batch 2: design review

Design reviewer, 1.12.2026, read only. Same format as `review-ios-stage-shell.md`. Screens only (not yet wired to the shell, so the old home behind the gate, sign-in and invite sheets is not judged).
Runs: live 46539905037 and stage 46537081942 (`8b0fba6`); I4 46534769681 (`615b3da`); I5 46527688732 (`ce4b0d5`); I6 46531501996 (`989c578`).

## 1. Stage fixes S1, L1, L2: GO

- S1: the chosen-run tag "3E · Kudebi 1" is whole, by day and at night (`stage-run-far-*`).
- L1: in the Kobi view the front runs no longer float in the sky; only their tops show on the crest (`live-noon-kobi`).
- L2: the chosen run is framed whole with its tag, day and night (`live-run`, `live-run-night`).

## 2. I4 runs (shelf, runs button, run card, station): NO-GO

Fine: the runs button (he/en, day/night), the shelf strip and chips, the card carousel, the run card with the slope profile and three numbers in he/en/ru, the station sheet.
- **R1 (wrong text, known):** the sun chip's summary reads "בשמש עכשיו · בשמש עכשיו · 15" (`runs-shelf-sun-he-day`).
- **R2 (wrong text):** the full run card says Tatra 2 has no videos ("עוד אין סרטונים למסלול הזה", "Для этой трассы пока нет видео"), and the card's foot row shows only the conditions. Android shows three video frames for Tatra 2. The videos file is not reaching the card.
- **R3 (large text):** at AX2 the shelf card does not grow; the name and facts are cut ("Pir…", "1…") (`runs-shelf-lift-he-ax2`).
- **R4 (broken layout):** the Russian "Закрыто" badge wraps inside the card ("Закрыт / о") (`runs-shelf-long-ru-day`).
- Not verified: `runs-shelf-open-en-night` is an empty white screen (capture failed); ka shelf card text is dense but whole.

## 3. I5 trip, ski pass, season: GO, one fix

Fine: the trip card (he/en, day/night, "nights to go" at night is an existing string), date and time pickers (he/en), the ski pass in he/ru/ka day and night, the "no information" and "after" states, the season sheet, the weather icons.
- **T1 (large text):** at AX2 the trip card cuts the date and the flight number ("יום א׳ · 1…", "XX 1…") (`card-he-ax2`). Let the fields wrap or take two rows, as Android X3.
- Not verified: `skipass-he-day` is an empty white screen (capture failed); the other skipass shots cover it.

## 4. I6 people: NO-GO, one fix

Fine: the group sheet (flights, meetups, high scores, members) in he/en/ru, day and night; the admin request card; invite and join sheets; "me" with and without an account (Apple and Google buttons kept); the lifts list; the lift and station pages' layout.
- **P1 (wrong text):** the lift page and the station sheet list a run as "u1259783829", a raw map id (`people-lift-fresh-he`, `people-lift-none-ru`, `people-station-he`). Android hides unnamed pieces. Show only named runs, or the display name.

## Not verified

A device, 30 fps, motion, VoiceOver, and the entries from the shell (I3c).
