# iPhone tour against Android and the data, side by side (15.12.2026)

Builder: `session_017QrNw8PiYL79hqGvmcgVmP`, branch `claude/ios-tour-parity`. Images in `compare/`.

## Sources

- Android: `android-qa` run 49405335635, artifact 16818893193, shots 54 to 61 (live model, emulator, data rev 2: the night shot still glows the old `New Goodaura` piste).
- iPhone: `ios.yml shots=wn` run 49483198235 on `8c2dfa4f` (data rev 4 with the night lit line). The workflow picks the newest iPhone simulator (16 Pro class); it has no device input, so an iPhone 13 class run needs DevOps.
- Data: `compare/plot.py` draws `site/data` north up in plain lat/lon (no app code); pink = the stop's items (the night stop: its lit line).

`compare/side-<stop>.jpg` = Android | iPhone tour, default path (`wn-tour-<n>`) | iPhone picture fallback (`wn-pictour-<n>`) | data.

## The main cause (found after run 2, fixed in run 49498951098)

**The WN layer drew one top safe inset low.** Both stages draw edge to edge and answer `toScreen` in full-screen points; `WnRouteLayer` (and the lift flags, the location dot, the QA ring) sat in the shell's safe-area space, so every line, star, tag, glow and snow band was about 62 pt low on the CI 16 Pro (47 pt on an iPhone 13). That is Pini's "Tatra 3 in the middle of the mountain", the T-bar beyond Tatra 2, the night glow 90 px under its chair and the snow off its runs. The nbr and shape checks of run 2 compared `toScreen` with `toScreen` and could not see it. Fix: those layers `.ignoresSafeArea()`. New check: the readout prints `space` = WN layer top minus stage top (0 now). Proof: `compare/run5-probe-live-3.jpg` (the real Tatra 1 in thin red through the layer's space, on the stage's own line, Tatra 3 inside it) and `compare/run5-live-stops-1-5.jpg`.

Data neighbours, and the run 5 live shots: T-bar 40 m W of Tatra 1 (outside both): agrees. Tatra 3 middle 135 m E of Tatra 1 and 191 m W of Tatra 2: agrees. Lit line on the New Goodaura chair (0 m at the ends, 62 m W mid): agrees. Snow on Soliko 1, Kikilo 1, Kikilo 2: agrees. Android has no picture-stage tour shot, so the picture shots are geometry only.

## Earlier causes

1. **The iPhone tour ran on the painted picture** (both apps open on the picture by default; Pini's Android is on the live model). Now the tour brings the live model up as a moment (`shell.temp = "tour"`), waits up to 5 s for its first frame, and uses the picture only when the live model cannot run.
2. **Kobi 3: the line on a half-turned or grazing camera (his 7:55).** The live `showRun("Kobi")` frames from the front heading, so the Kobi valley was seen at a grazing angle (the zigzag), and the turn to the Kobi face came only after the settle wait gave up. Now on the live model the stop turns to the Kobi face first (`toKobi`), waits for the turn, then frames Kobi 3's own points. The WN layer draws nothing while a swap snapshot is up. On the picture fallback no Kobi line is drawn (the picture has no Kobi face).
3. **Pace.** Same numbers in both apps (draw 1.2 s, hold 5.0 s). Android's camera wait per stop (log): carpet 3.4 s, T-bars 3.6 s, Tatra 3 6.0 s, night 5.4 s, snow 4.8 s, Kobi 3 6.3 s. The iPhone's extra waits were the Kobi hand-over (up to 6 s) plus a fallback turn (2.1 s) and the picture's chosen-run fade; the tour on the live model removes the hand-over. A `WN-PACE` log line prints the camera time per stop (the CI artifact has no app log, so not read yet).

## Numbers, run 2 (`readouts-run2.jpg`; WN-FRAME on the settled frame)

`nbr` = for each anchor of the item (each line's start, middle, end), the nearest real run or lift within 1.5 km in metres is also the nearest on the screen. `shape` = largest residual after the best affine fit of the anchors plus the four nearest lift ends, data against screen, as a share of the box (limit 0.10).

| Stop | Live, default tour path | Live chosen | Picture fallback |
|---|---|---|---|
| 1 carpet | OK, nbr 2/2, shape 0.034 | OK, 2/2, 0.036 | OK, 2/2, 0.006 |
| 2 T-bars | OK, 2/2, 0.012 | OK, 2/2, 0.012 | OK, 2/2, 0.003 |
| 3 Tatra 3 | OK, 3/3, 0.047 | OK, 3/3, 0.049 | OK, 3/3, 0.017 |
| 4 night (lit line) | OK, 3/3, 0.068 | OK, 3/3, 0.070 | OK, 3/3, 0.006 |
| 5 snow | OK, 12/12, 0.034 | OK, 12/12, 0.035 | OK, 12/12, 0.027 (dy +0.10) |
| 6 Kobi 3 | not settled at the 6 s shot (the grazing frame, cause 2) | manual stop: OK, 3/3, 0.046, kobiSide 1 | no line drawn (the readout's FAIL measures the hidden points) |

So on both stages every front item sits where the data puts it relative to the real runs and lifts: Tatra 3 by Tatra 1 and 2, the T-bar ends at their stations, the lit line along the New Goodaura chair, the snow runs on Soliko 1, Kikilo 1, Kikilo 2. Kobi 3 on the live tour path is fixed after run 2; run 3 is the proof.

## Other items in this run

- Pre-season sheet (P-9): the two tiles take their text's height and stay equal in he, ka, ax2, xxxl (`season-and-chips-run2.jpg`). The head subtitle still cut with "…" in ka and at ax2: now wraps to three lines (six at accessibility sizes), after run 3.
- Shelf chips (P-10): "new this season" first while the season start is on, then the sorts, then night and snow (`wn-lens-night-he-day`, last image of `season-and-chips-run2.jpg`).
- Night lit line (item 11): glow, lamps and framing follow `new-goodaura-3`; the night card prints `New Goodaura 3` from `place`; the night lens shows the night card, no lit piste.
- Head (12a): counter and button after a spacer at the end edge on every `wn-tour-*` shot; the shelf now always opens the "new" lens on the cover card.
- Georgian caption (12b): a stop card's caption steps down from 12.5 (to 10.5 at most) to stay on one line; pinned in `WnTextFitTests`.
