# Run card: video frames stick out, and the card moves up and down on a sideways swipe

Pini, 27.11.2026, screenshot `../2026-11-30-pini-reports/run-card-tatra1.jpg` (Tatra 1, Hebrew, preview build 1057):
"the videos stick out or do not look good" and "the run card is very sensitive: when I try to move it right or left it also moves up and down,
and that stops the moves I am aiming for". The look is approved (canvas RK00 to RK6); this is a bug fix, no new look, no new strings.

## A. The video frames (the foot row of the low card)

`FootRow` in `redesign/LiveRunFull.kt` stacks up to three frames with `Modifier.absoluteOffset(x = (i * 30).dp)` inside a box that is
`52 + (frames - 1) * 30` dp wide. In Hebrew (RTL) the box sits at the right (start) edge and every frame is a child placed at the start,
and `absoluteOffset` pushes them further right (positive x is always right): frames 2 and 3 leave the box and are cut by the pill's
rounded clip, as in the screenshot. Fix: `offset` (follows the layout direction), so the stack grows toward the end in both languages.
Check English (LTR) too, at font scale 1.3 and on a 360 dp wide phone: the text column must not be squeezed to nothing (the frames box
is 112 dp, the chevron 32 dp). No other `absoluteOffset` in this file is wrong: the Hebrew pin bug that `absoluteOffset` fixed was for positions
computed in screen pixels, not for stacks.

## B. Axis lock (the sensitive card)

Two detectors fight over one gesture:

1. `pullSheet` (`redesign/LiveSheets.kt`, `Modifier.pullSheet`, about line 403) decides at the first `abs(dy) > slop` that the pull is the
   sheet's, without looking at `dx`, and consumes the events in the Initial pass. A sideways swipe with a little vertical drift is taken by
   the sheet (it follows the finger up or down) and cancels the swipe.
2. `RunSheets` (`LiveRunFull.kt`, `pointerInput(key, full)` with `detectHorizontalDragGestures`) switches to the next or previous run when
   the swipe passes 60 dp; it is a Main-pass detector, so a consumed change never reaches it. On the open card the inner `verticalScroll`
   also takes a diagonal drag before it.

Required behaviour (one axis per gesture, decided once, at the first slop crossing in either axis):

- vertical if `abs(dy) > abs(dx)`: the sheet's pull (as today, `PullRules.takes`) or the inner scroll; sideways movement afterwards is ignored.
- otherwise horizontal: run to run only; the sheet never moves and the inner scroll never starts, for the rest of the gesture, even if the
  finger later drifts vertically. To beat the inner scroll the horizontal swipe has to be read in the Initial pass and consume its
  changes (as `pullSheet` does), then decide at release as today (60 dp, towards the start is the next run, the neighbour and haptic as today).
- the decision is a pure function (for example `PullRules.axis(dx, dy, slop)`) with unit tests in the `PullRules` test file:
  vertical, horizontal, diagonal at 44 and 46 degrees, below the slop, and a gesture that starts vertical and turns horizontal (stays vertical).
- `pullSheet` is used by other sheets (`grep -n pullSheet`): none of them has a sideways gesture, so the rule is safe there, but read each caller.

Not to change: the sheet's 1:1 follow, its release rules (`PullRules.settle`), the 60 dp limit, the dots, the neighbours peeking, or any text.

## Process

Branch `claude/android-run-card-fix` from `main`. Register the row in `docs/STATUS.md` ("who is working on what", Android: run card fix) and push it to `main`
before starting. CI is the only compiler: push the branch, wait for the `android` workflow, read only the failing step. Report to the manager session in at most
ten lines (what changed, run id and sha, what was not tested). The manager merges. Not tested on a phone: say so.
