# Android shelf fixes (Pini's phone test of release 2, 1.12.2026, 19:56)

Branch `claude/android-shelf-fixes`. Medium effort. Two bugs, both with a found root cause. No design change: both restore what is already decided (K06/K07 boards: lit run = white case under a solid colour line; decision of 1.12: the shelf and the food sheet are modal, a tap on the mountain behind them picks nothing).

## Bug 1: the lit runs look like strings of dots
Pini (screenshots, shelf open on "longest"): the six lit runs and the one in the middle are drawn as dense dots, not a line.
Cause: `PictureStage.kt` `drawFocus` (about line 709) draws, segment by segment, the white case and then the colour core in the same loop. The next segment's round-capped case paints over the end of the previous core, so each core is cut into a bead.
Fix: two passes, all the case segments first, then all the core segments (or a `Path` with round cap and join). Keep widths `f.case` and `f.core`, colours and the dark case colour as they are. Check `drawLens` (dashed uses every second pair of points, leave it) and the other picture-stage line loops for the same interleaving; the GL stage (`LiveRenderer.kt`) already draws case and core in separate passes and is fine.
Done when: a shelf shot on the picture stage shows solid lines with a case, for the "longest" chip and for the by-colour chips.

## Bug 2: a tap on the mountain with the shelf open still selects a run
Pini: with the shelf open a tap on a run does not open the card and does not move the shelf, but the run is lit (glow, then after back the slope-coloured line stays with no card, the shelf and the mountain disagree).
Cause: `LiveMountain.kt` line 192 only ignores the stage's `onChoose` callback (`MountainPick.allowed`). The stages call `choose(key)` and `frame(key)` themselves before the callback (`PictureStage.tapAt`, `LiveView.pick`), so the selection and the camera move happen anyway. The QA step `shelf:tap:` calls `view.onChoose` directly, so it never exercised the real tap path and passed.
Fix at the source: the stages already have `onPreTap` (a tap it returns true for is swallowed before any pick). In the `LaunchedEffect(bare, plan)` near `LiveMountain.kt:1082`, when `!MountainPick.allowed(foodOpen, shelfOpen)` set `view.onPreTap = { _, _ -> true }`; otherwise keep today's station tap. Make the effect depend on `foodOpen` and `shelfOpen`. Keep the `onChoose` gate as a second line. Also check `onTapAt` and double-tap zoom do not select anything while modal (panning and pinching the mountain stay as they are).
Done when: a real tap on a run line (adb `input tap` or a QA command that calls the stage's tap path with coordinates, not `onChoose`) with the shelf open: no `redesign picture tap`/`framed` line, no highlight, the camera unmoved; after back nothing is selected. Same for the food sheet. With the shelf closed a tap still picks, the station ring tap still opens the station sheet, a shelf pick still works.

## Tests and gate
- Unit test for any pure part you extract. Replace the `shelf:tap:` QA step in `app/android/qa/run.sh` (about line 1354) with a real tap, and add a shot of the shelf on "longest" (solid lines).
- `android.yml` green on the branch, then `android-qa` parts `redesign` (shelf steps) by hand; look only at the shelf shots.
- Do NOT put `[skip ci]` on the code commit. Report to the manager in at most ten lines (head sha, run ids, the two shots). The manager merges (the merge builds the next store file, so Pini gets one new file with everything).
- Not your area: iPhone, strings, the GL renderer, Kobi, film memory.
