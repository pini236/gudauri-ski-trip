# Design review: iPhone batch 12 (I7c village pins, compass, sort)

Reviewer: design reviewer session, 2.12.2026. Read only, no code changed.
Run 46802694759 (shots `food-*`). Re-check of batch 10 V1, plus the compass and sort pairs.

## Verdict: GO (two nits)

## Checked

- **V1 fixed.** `food-village-he-day` and `-en-night`: all the village pins are above the sheet and inside the screen; none hidden under the sheet or the back button. Same orientation in he and en.
- **Compass.** `food-turned-he-day` (map turned, needle tilted) then `food-north-he-day` (needle upright, mountain turned north up). Works.
- **Where-am-I sort.** `food-sort-before-he-day` lists Vitamin (Kudebi) first; `food-sort-after-he-day` reorders nearest first (AfterSkis, Dunkin' Donuts, Montis...) and the camera moves to the nearest places.

## Nits (not blocking)

1. **Village frame hugs the right edge.** The pin cluster sits against the right edge (the rightmost pins are a few points from it) and the painted buildings are cut there, while the left third of the frame is empty snow. Centre the frame on the pins with a margin of about 24 pt on each side; with that the buildings will mostly fit too. The cropped buildings themselves are acceptable; the off-centre frame is the issue.
2. **No "me" in the sort-after frame.** The board: where-am-I frames you with the 3 nearest. The shot has no location dot (the QA run has no location). Add a fixture location to the QA shot so the dot can be seen, and check on the device that the dot is inside the frame.
