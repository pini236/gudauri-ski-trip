# iPhone tour against Android and the data, side by side (15.12.2026)

Builder: `session_017QrNw8PiYL79hqGvmcgVmP`, branch `claude/ios-tour-parity`. Every image in `compare/`.

## Sources

- Android: `android-qa` run 49405335635, artifact 16818893193, shots 54 to 61 (live model, emulator).
- iPhone run 1: `ios.yml shots=wn` run 49475847576 on `4e544188` (first fix only, data rev 2). iPhone 16 Pro class simulator (the workflow takes the newest iPhone; it has no device input, so an iPhone 13 class run needs DevOps).
- Data: `site/data/new-routes.json` and `whats-new.json` drawn north up in plain lat/lon by `plot.py` (no app code), pink = the stop's items.

Each `compare/side-<stop>.jpg` is: Android | iPhone tour (the default path) | iPhone picture fallback (where shot) | data.

## What was wrong (cause, from code, then seen in the shots)

1. **The iPhone tour ran on the painted picture.** Both apps open on the picture by default (`stage.live` false; Android `StagePrefs.live`), but Pini's Android is on the live model, and the iPhone tour never asked for it. The picture is a painting with its own foreshortening, so every item looks different from Android's live model even when `toScreen` is right. Fix: the tour brings the live model up as a moment (`shell.temp = "tour"`, the same swap as the Kobi side), waits up to 5 s for its first frame, and only falls back to the picture when it cannot run.
2. **Kobi 3 "first picture, then the live model" (his 7:55 and 7:56).** Reproduced in run 1 (`wn-pictour-6`): the picture hands the Kobi run to the live model, the live model starts its turn to the Kobi side, and the stop's settle wait ended at 2.6 s, mid-turn, so the clock and the line started on a half-turned camera (the zigzag) with low-res textures (the flat look). Fix: the Kobi stop waits up to 5.5 s for the turn to end; the WN layer draws nothing while a swap snapshot is up or the stage has not drawn; with the tour on the live model from the start there is no hand-over at the Kobi stop at all (`wn-tour-6`: `kobiSide 1`, OK).
3. **Pace.** Same numbers both apps (draw 1.2 s, hold 5.0 s). Android's camera wait per stop (log, emulator): carpet 3.4 s, T-bars 3.6 s, Tatra 3 6.0 s, night 5.4 s, snow 4.8 s, Kobi 3 6.3 s. iPhone extra waits were the picture's chosen-run fade, the Kobi hand-over (up to 6 s) plus the I-W5 fallback turn (2.1 s). The tour on the live model removes the hand-over; a `WN-PACE` log line now gives the camera time per stop.

## Numbers, run 1 (WN-FRAME: the item's box against the free band; `readouts-run1.jpg`)

| Stop | Android | iPhone live (`wnlivetour`) | iPhone tour, default path (`wntour`) | iPhone picture fallback |
|---|---|---|---|---|
| 1 carpet | framed (shot 55) | dx -0.00 dy -0.00 span 0.12 **FAIL** (2 points, span at the floor) | still the cover at 6 s (live coming up) | not shot in run 1 |
| 2 T-bars | framed (56) | dx -0.02 dy -0.02 span 0.76 OK | still the cover at 6 s | not shot |
| 3 Tatra 3 | framed (57) | dx -0.01 dy +0.02 span 0.38 OK | still the cover at 6 s | dx +0.00 dy +0.00 span 0.80 OK |
| 4 night | framed (58) | dx -0.04 dy +0.03 span 0.78 OK | OK (same numbers) | dx -0.00 dy +0.00 span 0.46 OK |
| 5 snow | framed (59) | dx -0.01 dy +0.00 span 0.62 OK | OK | dx -0.00 dy +0.10 span 0.88 OK |
| 6 Kobi 3 | Kobi side (60) | dx +0.05 dy -0.00 span 0.92 OK, kobiSide 1 | dx +0.05 dy -0.02 span 0.89 OK, kobiSide 1 | the 7:55 frame (half-turned live model), fixed in run 2 |

The CI screenshot is taken 6 s after launch, so the first stops of the default path are shot before the live model is up; `wnlivetour` (live chosen) is the live-stage evidence.

## Run 2 (shape and neighbour checks, data rev 4 with the night lit line)

Pending: `ios.yml shots=wn` on the branch head. Adds to WN-FRAME:

- `shape`: the item's anchors (each line's start, middle, end) plus the four nearest lift ends, through the stage's own `toScreen`, against the data, after the best affine fit (rotation, scale, the camera's squash free). FAIL over 0.10 of the box.
- `nbr k/n`: for each anchor, the nearest real run or lift in metres must also be the nearest on the screen (Tatra 3 must sit by Tatra 1 and 2, the T-bar ends on their stations).
