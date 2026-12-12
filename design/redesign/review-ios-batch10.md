# Design review: iPhone batch 10 (I7b food leftovers)

Reviewer: design reviewer session, 2.12.2026. Read only, no code changed.
Run 46800249745 (shots `food-*`), village shots also in 46797439671. Compared with batch 8 and the food boards (`design/handoff/2026-11-30-redesign-food-map/README.md`).

## Verdict: GO on the fixes, NO-GO on one village item (V1)

## Fixed

- **FD1.** Day shots (`food-peek-he-day`, `-card-he-day`, `-village-he-day`, `-ru-day`, `-ax2-he-day`) show the snowy day mountain; night (`food-half-en-night`, `-village-en-night`) stays navy.
- **FD2.** `food-card-he-day`: the place sits with a green run, a lift line and a station around it, so it is clear where it is.
- **Mountain tab always live.** `food-ax2-he-day` is now the live model (batch 8 showed the picture).
- **Group tile line.** "6 friends · no meetup yet" on the group tile, with the "+ Meetup" pill.
- **Village tab, no mirroring.** he day and en night show the same orientation; buildings, roads, runs and lift wires are drawn; the selected pin grows with its name (`food-village-card-he-day`), and the card keeps a run and a lift in view.

## Fix

- **V1. Only 7 of the 16 village places are on screen.** `food-village-he-day` and `-en-night` show 7 pins, and the village's buildings run off the right edge. The board: opening a tab frames all its places between y 60 and the sheet top. Either the frame is off-centre (east part cut) or pins at the same spot stack on each other. Frame all 16, and spread or group pins that share a spot (a small count badge is fine) so the user can see that there are 16.

## Not verifiable from still shots

- The compass tap (north up) and the where-am-I sort: need a device or a two-step shot (before and after the tap; list with a fixed fix).
