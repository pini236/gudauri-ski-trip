# iPhone games QA states (manager, 8.12.2026)

Small builder task, branch `claude/ios-games-qa-states` (from `main`), Sonnet, medium effort. Branch only; the manager merges.

**Why:** the design reviewer cannot see the iPhone Yaniv table, the number wheels, the אליאס clock and the forehead screen, because `GameScreen` (`app/ios/Gudi/Games/GameRouter.swift`) passes a qa state to the descent and the snowball only. The scene list `app/ios/qa/shots/games-review.txt` (run with `ios.yml` `shots=games-review`) is waiting for them.

**Do:**
1. `YanivScreen` and `ExplainScreen` take a `qa: String?` like `DescentScreen(qa:)`. States (the route form is `game:yaniv <state>`):
   - Yaniv: `table` (a fixed mid-hand state from a seeded deal, my turn, a card chosen), `wheels` (the score wheels mid-spin at a fixed frame), `reveal` (the reveal after a call), `end` (the end of a game).
   - אליאס: `clock` (snowball clock mid-round at a fixed time), `forehead` (the forehead screen with a fixed word, drawn as in the app), `review` (the end-of-round stamp card with wheels).
2. States are for screenshots only: fixed seed and fixed time, no sound, no haptics, no saved game written, no measurement event sent. Compile them out of nothing the store build needs but keep them cheap: reuse the existing `qa` patterns of the descent and snowball (`DescentScreen(qa:)`).
3. Add the new scenes to `app/ios/qa/shots/games-review.txt` (he night and en day for each; one AX2 for the Yaniv table) with the route `game:yaniv table` style.
4. Do not change game rules, strings or design. `python3 i18n/check.py` must still pass; no new strings.
5. Check on the branch: `iOS` run (Linux logic tests plus the simulator build), then run `ios.yml` with `shots=games-review` on the branch and report the run id. There is no Swift compiler in the cloud: read only the failing step on a red run.

**Report (max 8 lines):** branch, head SHA, run ids, which scenes render, anything that could not be reached. STATUS: your row is already registered; do not edit others. Do not push to `main`.
