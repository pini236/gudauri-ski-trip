# Design review: iPhone batch 7 (I3h)

Reviewer: design reviewer session, 1.12.2026. Read only, no code changed.
Run 46762559282 (`shots=shell,runs`, main `a7f70832`). Compared with Android `RunDoneCard.kt`, `EmptyEnd.kt`, the top pill and batch 6.

## Verdict: GO (no blockers, four nits)

## Checked

- **RD1 fixed.** `shell-rundone-he-day`, `-en-night`, `-he-ax2`: "Another descent" is a filled accent pill with the record dot (blue by day, yellow at night with a dark dot), "The film" and "Share" are outlined secondaries with a visible line. The why-line ("Measuring stopped on its own when you got on the Tatra lift") sits under the numbers, as on Android. At AX2 the primary takes the full width and the pair wraps to a second row; nothing is cut.
- **Sample numbers line.** `shell-noride-he-day`: "12 descents · 69 km/h · 5,540 m down" under the sample title, matching `app_empty_sample_line`.
- **ru closed badge (R4).** `runs-shelf-closed-ru-day`: red "Закрыто" tag on the card and "Закрыта" as the big state; closed. R4 is done.
- **Top pill parity.** `shell-pill-he-day`, `-en-night`, `-he-ax2`: lift ring with the gondola icon, "10 of 12", "1 lift stopped by wind", weather on the other side, divider between them; mirrors correctly; at AX2 it grows to three lines and stays inside the pill.
- **Stage raised under sheets.** `shell-shelf-he-day`, `shell-station-he-day`, `shell-station-ru-night`: the lit runs and the selected station ring stay above the sheet top; nothing important is hidden behind it.

## Nits (not blocking)

1. **Weather icon by day.** `shell-pill-he-day` (11:06, "clear") shows a crescent moon. By day "clear" should be the sun, as on Android. This is the known "weather icon code" leftover; check that the fixture is not a night code before fixing.
2. **AX2 run-done card height.** `shell-rundone-he-ax2`: the card reaches the top under the island and hides the top pill. Acceptable at AX2 if it scrolls; confirm it scrolls and the X / close stays reachable.
3. **AX2 pill over labels.** The three-line pill covers the Bidara peak label (same as the Android large-text nit in ROADMAP).
4. **Missing shots.** No `shell-pill-ru-*` shot in this run (the brief named ru); `runs-shelf-closed-ru-day` head reads "Открытые · Закрыто · 28": confirm it is the same wording Android shows for the open strip when all runs are closed.
