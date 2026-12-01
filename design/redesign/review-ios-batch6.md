# Design review: iPhone batch 6 (I3g)

Reviewer: design reviewer session, 1.12.2026. Read only, no code changed.
Runs: 46723855421 (`shots=shell`, I3g), 46709257956 (`shots=runs`, shelf). Compared with Android `RunDoneCard.kt`, `EmptyEnd.kt` and the redesign boards.

## Verdict

| Area | Result |
|---|---|
| F1, film over a run (batch 5) | **GO, fixed** |
| S1, shelf selected chip (batch 5) | **GO, fixed** |
| No-descent end (`shell-noride-he-day`) | **GO**, one nit |
| Run-done card (`shell-rundone-en-night`) | **NO-GO**, one fix (RD1) |

## Checked

- **F1 fixed.** `shell-film-he-day`, `shell-film-en-night`, `shell-film2-he-day`: only the 76 pt strip (stop, run name, scrub line, ref badge) over the mountain; the run card is gone; the dot sits on the line. Mirrors correctly in en.
- **S1 fixed.** `runs-shelf-sun-he-day`: the selected "בשמש עכשיו" chip is fully on screen at the left end. Also fully visible: `runs-shelf-diff-he-day`, `-diff-he-ax2`, `-snow-ka-night`, `-closed-ru-night`. No by-lift chip.
- **No-descent end.** One top element only (the X), nothing stacked; title, "not saved" line, the three facts (recorded, location, where), the sample row with its tag, and the filled "חזרה להר" button. No delete button, as Android when not saved.

## Fix (blocker)

- **RD1. Run-done buttons have no visual weight.** "Another descent", "The film" and "Share" are plain text in an almost invisible outline, the outlines hug the text, and nothing says which is the main action. Android: "Another descent" is a filled accent pill, 52 dp high, with the red record dot, taking the free width; "The film" and "Share" are secondary outlined pills with a visible line, all 52 dp. Match that: primary filled (with the dot), two secondary with a readable border, min height 52 pt, equal padding. Check he and AX2 too (three buttons must not cut at AX2: let the secondary pair wrap to a second row).

## Nits

- No-descent sample row: Android shows one more line under the title (descents, top speed, metres, `app_empty_sample_line`). iPhone shows only the title and the tag. Add it if the sample has numbers.
- Run-done card: no he or AX2 shot yet; add `shell-rundone-he-day` and an AX2 one with the RD1 fix.
