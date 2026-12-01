# iPhone part I3 session 8 (I3h): the four leftovers of the shell and ski-day screens (decision 91, big task 1)

English only; the repo is attached. Same areas and the same process as `docs/handoff/2026-12-01-ios-i3g/BRIEF.md` (read it, "Process" included: branch `claude/ios-i3h` from `main`, a branch push is your compiler, ONE manual `ios.yml` run with `variant=dayrec` on the final head and at most two shot files, a background `until` wait while a run is pending, never cancel runs, never push to `main`). Medium effort. Read `CLAUDE.md`, `app/ios/CLAUDE.md`, the top of `docs/STATUS.md`, and the Android reference files named in the I3g brief.

## What to build (in this order; commit after each)
1. **The compass hint** (with the mode hint, Android `LiveMountain.kt`; AUDIT rows: grep `compass` in `docs/handoff/2026-11-30-ios-parity/AUDIT.md`). Same trigger, same copy keys.
2. **The shelf opening flight** (AUDIT A-143/A-144): the camera flight when the shelf opens and back. The film stage calls (`onRideStart` and the others) exist since I3f; if the stage still cannot do this camera move, say exactly what it lacks and stop; no stub that pretends.
3. **The run-done why-line** (the line under the run-done card's numbers that says why the descent ended, as on Android; grep `why` in the Android run-done code and AUDIT). Keys from `i18n/strings.json` only; list missing keys to the manager.
4. **A ru closed-card shot (R4)** in `app/ios/qa/shots/runs.txt`: the run card of a closed run in Russian, so the closed badge is seen.
If the design reviewer's batch 6 (`design/redesign/review-ios-batch6.md`, arriving soon) lists fixes on I3g, do those first: the manager will message you.

## Not in this part
Device, 30 fps and VoiceOver passes (say so in the report), I7 (food, waits for Pini), I10, I11.

## Report
At most ten lines to the manager `session_01SJ69hvPgsv988fpVSzFq8z`: head sha, run id, shots seen, what is not built. Update the STATUS row for this area (session id) and add one log line of at most three lines in your last commit. Commit trailers: `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` and `Claude-Session: <your session url>`.
