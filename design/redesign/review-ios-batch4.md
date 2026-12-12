# iPhone batch 4: design review

Design reviewer, 1.12.2026, read only. Same format as `review-ios-batch3.md`.
Runs: I4b 46586947539 (`shots=runs`, `90426d3`); I8c 46579931495 (`variant=dayrec shots=dayrec3`, `7cecfe6`); I3e 46588801628 (`variant=dayrec shots=shell,stage`, `449a934`).

## I4b run card leftovers: GO, one fix

Fine: the full card height with the conditions block (top and bottom, he/en/ru, day and night), the 96x54 video rows, the ride strip with stop and progress (he day, en night), the runs button with the hero-picture window (he/ru). **Batch 2 R1 fixed:** the sun chip header reads once ("בשמש עכשיו · 17").
- **C1 (large text):** at AX2 the conditions tiles cut their last line ("רוח 8 קמ״ש", "Ветер 24 км/ч" cut at the bottom) (`runs-cardfull-he-ax2`, `runs-cardfull-ru-ax2`). Let the tiles grow in height.
- Still not seen: batch 2 R4 (ru closed badge).

## I8c ridge, timeline, My days windows, records: GO

Fine: the day ridge with the stats row, the curve, the "where the day went" bar and the timeline (he/ru/en night, AX2), the strip, My days with windows (he/ru/AX2), the records page (he/en night/AX2), the 55/60 minute warning (he/ru/AX2).
**Batch 3 fixes confirmed:** D1 the quiet descent shows "Tatra 2"; D2 "Hold to finish" is a button now; S2 the share sheet grows at AX2; M1 the day map grows at AX2.
- Nits: at AX2 the ridge's "Example" badge sits half behind the two-line pill (known); at AX2 the warning sheet covers the break line behind it ("Still recording…" cut) (`warn-ax2-en-day`).

## I3e shell leftovers: GO

Fine: the runs button with the picture window in the dock (he, en night, AX2), the station ring and its sheet (he, ru night), the meetup flag (he, en night), the Kobi side tag in he/en/ru/ka, the rotate hint pill with "לעבור לחי", the lift panel run colour (ru), the two-line top pill in ru and ka (lift status), live-for-a-moment tag.

## Not verified

A device, 30 fps, motion (ride, station tap ring, flag drag), VoiceOver.
