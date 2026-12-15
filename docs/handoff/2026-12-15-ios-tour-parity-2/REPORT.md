# iPhone tour parity, round 2: report (15.12.2026)

Builder `session_017QrNw6GryDW1tDSwwSJBZM`, branch `claude/ios-tour-parity-2` (not merged, not on a device). Proof: `ios.yml shots=wn`
run 49516743568 (green, on `778aebc`), then `shots=tourp2` run 49526464569 for the Tatra 3 rule (on `d58df38`). Android reference:
`android-qa` run 49487665816 (redesign part, data rev 4, the same data as the iPhone run), `redesign wn pose` and `frame to` lines.

## What changed

| # | Brief item | Cause | Change |
|---|---|---|---|
| 1 | Cover and end oblique on iPhone | `LiveStage.framePoints` kept whatever tilt the camera had. On a phone the opening flies in from 0.8 of the tilt over 2.2 s (skipped in QA), so a tour opened early kept a low camera. Android's `frameIn` lifts the tilt to at least `FRAME_PITCH` (0.5) | `framePoints` is now a line-for-line port of Android's `framePoints` + `frameIn`: tilt floor 0.5, box padded 260 m a side, distance from the half diagonal (1400 m at least), band centring by lowering the target (`ty - dy`, as the film already does), 600 ms |
| 2 | Zoom: carpet closer, Kobi 3 farther | Different distance formula (iPhone fitted the box side to the band; Android fits the half diagonal to the narrower half-angle) | Same port. Also: the cover box is Android's three front lines only (the iPhone added the Snow Park tag line); the snow box is padded 260 m as Android's `showKeys`; Android's long-route rule (`LONG_M` 1500, `LONG_TOP` 0.09) on the live model |
| 3 | `Baby` flag at the cover, T-bars and snow | The shelf's run name pill: `shelfMid` could still hold the run lens's first card (green Baby) after the "new" lens opened on a card already in the middle | No run name pill or edge chip while the "new" lens is up (the Kobi compass rule is untouched) |
| 4 | Unseen items from the cover | Manager: option (c), the canvas rule | iPhone already draws only Tatra 3, the T-bars and the carpet in the cover cascade; unchanged |
| 5 | Kobi 3 had no star (MTA final compare) | All 11 star slides (25 to 75 % along the line) sat under Kobi 3's own tag on the short on-screen line | The selected item also tries 80, 20, 85, 15, 90, 10 % after the usual slides (identical whenever those fit) |
| 6 | QA shots before the hand-over ended | The tour scenes waited a fixed 1.8 s, then the live model's first frame, inside the workflow's fixed 6 s | The scenes start the stop as soon as the live model has drawn (+300 ms); the readout now carries `pace live <s> s<n> <ms>` (no app log in the artifact) |

## Numbers: live model, zoom against Android (same data)

`z` iPhone = front distance / camera distance; Android `zoom` = the same ratio (`LiveOpen.DIST` times the data camera, both 0.82).

| Stop | iPhone z (run 49516743568) | Android zoom (run 49487665816) | iPhone WN-FRAME | iPhone camera ms (`pace`) |
|---|---|---|---|---|
| cover | 0.70 | 0.71 (frame to 7646) | OK | |
| 1 carpet | 2.79 | 2.82 | span 0.10 FAIL (the readout's span floor; same distance as Android, which reads span 0.14 on its wider emulator), nbr 2/2, shape 0.026 | 892 |
| 2 T-bars | 2.71 | 2.73 | OK, nbr 2/2, shape 0.011 | 864 |
| 3 Tatra 3 | 0.87 before the long-route rule | 0.81 | OK, nbr 3/3, shape 0.051 | 974 |
| 4 night | 1.64 | 1.64 | OK, nbr 3/3, shape 0.071 | 1003 |
| 5 snow | 0.55 | 0.55 | OK, nbr 12/12, shape 0.027 | 822 |
| 6 Kobi 3 | 0.90 | 0.88 | OK, nbr 3/3, shape 0.020, star shown | 2390 (the turn) |
| end | 0.70 | 0.71 | OK | |

Live hand-over before the first stop: 2.1 to 2.8 s on the CI simulator.

Tatra 3 after the long-route rule (run 49526464569, `wn-tour-3`, `wn-livetour-3`): it sits 0.10 of the band lower, as on Android (Android cy 0.47), z 0.87 and 0.89, still OK, nbr 3/3, shape 0.050. The zoom gap to Android's 0.81 stays (about 7 %): the screen width decides the distance on both, so the rule does not change it; not explained (the emulator is a little narrower, about 2 %). The temporary proof list `qa/shots/tourp2.txt` was removed after the run.

## Item 4: what Android shows on its cover

Android's code (`LiveShelf.kt`, the cover `LaunchedEffect`) resets only `COVER_LINES` (Tatra 3, T-bars, carpet) to draw in; every other
item's draw and star default to 1 (`WnTour.drawOf`), so **Android's cover also shows Kobi 3's line and star from the front** (the fourth
star by Bidara in Pini's after-fix pair 1). That is against the canvas ("Cover (stop 0)"); for the manager to route. Night and snow
have no line at rest on either platform.

## C-7 (the `צד Kobi` chip)

iPhone matches the canvas: while the tour plays the head carries the quiet `צד Kobi` chip (canvas: "the head says `צד Kobi`") and no
compass or floating pill; paused on the Kobi side the compass floats above the head (`ShellMapLabels`, unchanged).

## Item 5, looked at (run 49516743568)

- Georgian night card (`wn-tour-4-ka-night`): `შენდება, MTA` on one line.
- Pre-season sheet: tile text inside the tiles in he, ka, ru (night) and xxxl en; at ax2 the sheet grows to the top of the screen
  (the head starts under the status bar), tiles still whole.
- `WN-PACE`: on the readout of each `wn-tour-<n>` shot (table above).

## Not done or not provable here

- Not on a device. The food, useful places and cameras screens use the same `framePoints` and now frame like Android's too
  (not shot in this run).
- The picture fallback keeps its own framing (the long-route rule is live only).
