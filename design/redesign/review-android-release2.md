# Android release 2: design go/no-go

Design reviewer, 1.12.2026, read only. Candidate `main` `7554edcb` (store file 0.1.1197). Shots: run 46676032000, artifact `android-qa`. Briefs: `docs/handoff/2026-12-01-android-release2/BRIEF.md`, `docs/handoff/2026-12-01-shelf-no-lift/BRIEF.md`. The "kobi:" line is in the debug build only.

## Partial verdict (first shots): NO-GO, one fix; three shots still to come

| Item | Result | Shots |
|---|---|---|
| (a) chip row, no by-lift, order easy, long, open, snow, sun | **Order right, by-lift gone; one fix (A1).** Opens "לפי קושי · ירוקים · 5 מסלולים". | redesign 44-48; bigtext 11 (tablet) |
| (b) sun/open header said once | waits for the sun-chip shot (he, en) | |
| (c) shelf modal: a mountain tap picks no run behind | **Fine:** after the tap the shelf stays and the card is the shelf's own (Bombora), no run card under it | redesign 47, 48 |
| (d) run card video rows 96x54 | waits (run 06 shows the old panel) | |
| (e) food screen, movable mountain, "+ meetup" | **Fine** as reviewed on 30.11 (village tab with the picture, mountain tab, pan, half, place card) | redesign3 04-08 |
| share video card | fine | redesign5 06 |

- **A1 (broken layout):** on the phone the selected chip "לפי קושי" is scrolled off the right edge; the row starts at "הארוכים", so the open shelf does not show which chip is on (redesign 44 to 47). On the tablet all five fit and "לפי קושי" shows selected (bigtext 11). The row must open scrolled to the start (RTL: the right edge), with the selected chip in view. Likely the old scroll offset from when "by lift" was the first chip.
- Not usable: bigtext 11 is taken mid-fade (the whole screen is veiled); the phone large-text shelf is the shot to come.

Final verdict after: the sun chip header (he, en), the phone shelf at large text, the run card video rows.
