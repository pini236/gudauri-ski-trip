# iPhone part I10: accessibility and languages pass on the new design (decision 91, big task 1)

English only; the repo is attached. Medium effort. Same process as `docs/handoff/2026-12-01-ios-i3g/BRIEF.md` ("Process": branch `claude/ios-i10` from `main`, a branch push is your compiler, ONE manual `ios.yml` run with `variant=dayrec` on the final head, at most two shot files per run, merge gate = that run green; the manager merges). Read `docs/handoff/2026-11-30-ios-parity/PLAN.md` row I10 and the a11y rows of `AUDIT.md`.

## Scope (everything built so far in the new shell, behind `ShellFlag` and `#if DAYREC`)
1. **VoiceOver:** every tappable element has a label, a role (button, header, adjustable) and a sensible reading order on: the shell (top pill, switch column, dock, menu), the shelf, the run card and the film strip, the station sheet, the day screens (run-done card, no-descent end, ridge page, my days, records), the food screen (skip `Gudi/Food/` until the manager says I7b is merged, list it as open). Use only existing string keys (`*_a11y`); list missing keys for the manager, do not invent text.
2. **Large text:** the shell and every sheet hold at AX2 and AX3 without a cut line or a hidden control. Known nits from the design reviewer (batch 7): the AX2 run-done card reaches under the Dynamic Island and hides the pill (make it scroll and keep close reachable); the AX2 top pill covers the Bidara label (same as Android: let the label sit lower or the pill clip it); the pill shows a moon for "clear" at 11:06 by day (check the weather icon code and the fixture first).
3. **Languages:** one he, en, ru and ka shot of the shell, the shelf and one day screen each; check RTL mirroring (arrows, chevrons, the progress ring side), long Russian and Georgian strings (no truncation of the closed strip head "Открытые · Закрыто · 28", chips, tiles). Add the missing ru pill shot.
4. **Reduced motion and contrast:** the film, the opening flights and the pin animations respect reduce motion (150 ms cross-fade where a flight exists); text on the pill, tags and chips meets contrast in day and night.
5. **Automated audit equal to Android `app/android/qa/a11y.py`:** a small script or XCUITest pass that walks the screens of the shots and prints one line per finding (tappable under 44 pt, tappable with no label); report only, like Android (a step may fail on it later). Put it in `app/ios/qa/` and call it from the shots run.

## Do not
Touch `Gudi/Food/` (the I7b builder owns it until merged), the live stage or the film logic, the 1.0.x build, the privacy policy text. No new design: only fixes that make the existing design reachable and readable.

## Report
At most ten lines to the manager `session_01SJ69hvPgsv988fpVSzFq8z`: head sha, run id, shots seen, findings fixed, findings left. Update the STATUS row for this area (session id) and add one log line of at most three lines in your last commit.
