# Launch feedback build: briefs for S0, A1, I1

Pini approved the design (decision 109) and the models (Opus for all three, 13.12.2026). Architect: GO with conditions. This file holds the common rules and one section per part. Each session does only its own part, pushes its own branch and reports to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) in at most 10 lines, then stops.

## Read first (all parts)

1. `CLAUDE.md` and `docs/STATUS.md` (rules; your row is in the work table).
2. `docs/handoff/2026-12-13-launch-feedback-build/PLAN.md` (conditions 1 to 6, the stage interface, the split).
3. `design/handoff/2026-12-13-selection-and-food-map/README.md`: sections 1 to 3, "Round 2", "Strings", "Risks for the architect". The design is **approved**: do not redesign. If code facts contradict it, stop and message the manager with the facts.
4. The architect row "Selection on the mountain and one food map" in `docs/ARCHITECTURE.md`.
5. Canvas for the exact look: https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2#page-sel (boards SF1 to SF13; source `design/redesign/canvas2/project/SF*`).

## Rules (all parts)

- Branch only; never push to `main`; the manager merges after CI is green. Merge `main` into your branch before the last push.
- The cloud cannot build Android (SDK host blocked) or Swift. CI is the compiler: push the branch, check the run once with a status call (read only the failing step or FAIL lines, never full logs, do not poll), continue with other work meanwhile.
- `i18n/strings.json`: edit by inserting keys only. Never run a generator whose output argument is a repo file (that overwrote the file on 8.12.2026). No duplicate keys (the Android JSON parser rejects them). Run `python3 i18n/check.py` after any change.
- Stay inside your folders. Do not touch the other platform, `site/`, `chatgpt/`, `.github/workflows/`, store files. No deploys, nothing goes to a store.
- A new capability or gap adds or updates its row in `docs/PARITY.md` (section 30, created by the designer) in the same commit.
- No new analytics events, no new data, no server (architect condition 6).
- Everything is English (code comments, commits, docs). Product text only through `i18n/strings.json`.
- Before the last commit: in `docs/STATUS.md` return your row to free and add one log line (max three lines). Commit messages end with the Co-Authored-By and Claude-Session lines your system reminder gives.
- Stop at about 200K tokens: push what you have and report what remains.
- Final message to the manager (max 10 lines): branch, head SHA, CI run result, what is done, what is not, risks and any place where the design was silent and you chose.

## S0: shared fixtures and strings (branch `claude/launch-s0-fixtures`)

Folders: `tools/fixtures/` (two new files and the README section), `tools/` (one reference implementation with a test, same pattern as `tools/explain/`), `i18n/strings.json` (four keys). No app code.

1. `tools/fixtures/map-flags.json` (schema 1): the placement rule shared by the lift name flag, the run tag and the edge chip (design README, section 1 "Placement rule", section 2 "edge chip"). Inputs per case in screen px: screen size, top-pill bottom and back-button zone, sheet top, the station (or run top) point, flag size, whether the point is inside the model bounds, fraction of the line on screen (for the edge chip), direction of the run. Expected: side (above or below), flag position, stem x, and for the chip whether it shows, its edge, its position and clamp. At least 15 cases: normal, near the top (within 100), top station under the sheet (anchor to the highest visible point), near each side (slide, keep 16 from the edge), long English name (the pill grows), a flag that would pass the sheet minus 12, chip on, chip off at 20 percent, chip above and below.
2. `tools/fixtures/food-clusters.json` (schema 1): clusters and names on the food map (design README, section 3 "25 places readable" and "Round 2" quiet dots). Inputs: pins in screen px with an id, the chip in focus, the screen centre. Expected: counted clusters (member ids, centre; 3 or more pins closer than 30 px), plain pins, quiet dots (places outside the chip), named pins (boxes about 78 by 30, no collision, nearest the centre first). At least 12 cases: exactly 3 and exactly 2 close pins, a chain of pins, exactly 30 px, name collisions, a chip that leaves most places quiet.
3. A reference implementation (JS or Python, whichever matches `tools/explain/`) that computes the expected values from the inputs, a test that checks the fixtures against it, and a short section in `tools/fixtures/README.md` that states the rules precisely. Where the design is silent (for example single linkage versus distance to the first pin), choose the simplest rule, write it in the README, and list the choice in your report.
4. Four keys in `i18n/strings.json`, all four languages, texts from the design README table "Strings": `app.food_all`, `app.map_lift_selected_a11y`, `app.map_back_to_a11y`, `app.food_cluster_a11y` (Russian plural forms as the file already does for other plural keys; Georgian and Russian are checked later by the content session, say so). The English short chip labels (`app.food_chip_village_short`, `app.food_chip_rest_short`) are added only if the design README says the chips need them at 390 dp; otherwise leave them out and say so.
5. Report whether the CI path filters of `android`, `iOS` and `tests` cover `tools/fixtures/**` (a known gap existed for `content/games/**`); do not edit workflows.

## A1: Android stage calls (branch `claude/launch-a1-stage-android`)

Folders: `app/android/` (the Stage interface, `PictureStage`, the live renderer and the callers in the mountain screen), unit tests, `docs/PARITY.md`. Not the games, not the food screen (A3), not the flag, the edge chip, the compass label or the shelf pill (A2).

1. `Stage.chooseLift(id: String?)`: the lift twin of `choose`. The lift is the only full-strength line (halo 20 at about 30 percent accent, casing 9, line 4.5 ink; bottom station a ring r 7, top filled r 8; day and night colours from design README section 1); every other run and lift goes to the existing `setQuiet` level; null clears. Build it on the per-lift alpha in `LiveRenderer.Focus.liftsOn`. The picture stages draw it from the lift line in the projection data (`runs-and-lifts.json`, lift `g`).
2. `Stage.frameLift(id: String, free: Float)`: frames the whole lift line (free space above the sheet, `free` about 0.54) from data both stages already load. A far lift beyond the ridge (Kobi, Truso) goes live first, inside the move, as `pickKey` does for runs. Keep the old ends overload until both callers have moved, then remove it in one commit (the iPhone has the same call; do not touch it).
3. `showRun` keeps its signature; its contract becomes "light and frame this run wherever it is". `PictureStage.showRun` must stop returning early for runs that need the live model or the other face: it takes the `pickKeyNow` path (the face turn, or `onNeedLive`). On settle of the Kobi card the view crosses to the Kobi side with the approved move (picture slide KB2, or the live orbit through the east); back moves are in design README "Round 2" (the compass tap, or settling on a front-side card).
4. Move the callers: the lift sheet pick (today only `frameLift` with ends, `LiveMountain.kt` around line 387) calls `chooseLift` and `frameLift(id)`; leaving (X, sheet down, back) clears it; the shelf settle (`LiveMountain.kt` around line 856) keeps calling `showRun`.
5. Condition 1: one snapshot holds the screen until the live model's first frame; never both stages in graphics memory; veil, rank discs and pill stay in the shelf layer. Note the known film-memory issue (STATUS item 30): do not add memory growth on the swap, and say in your report what you measured or could not measure.
6. Tests: unit tests for what is pure (face choice, call routing with a fake stage); add qa scene hooks for a chosen lift and the shelf on Kobi if the existing qa pattern (`app/android/qa/run.sh`) makes it cheap; run nothing on an emulator beyond CI.

## I1: iPhone stage calls (branch `claude/launch-i1-stage-ios`)

Folders: `app/ios/Gudi/Stage/` and the callers in the mountain screen, tests, `docs/PARITY.md`. Not `Games/`, not the food screen (I3), not the flag, the chip or the shelf UI (I2).

1. The same three Stage calls with the same names and meaning as A1, additive: `chooseLift(id: String?)`, `frameLift(id: String, free: CGFloat)`, and `showRun` as "light and frame this run wherever it is". Same look numbers as A1 item 1.
2. The iPhone gaps (read in code, not run): `LiveStage.frameLift` is an empty function (`Stage/LiveStage.swift` around line 731) and must frame the whole line; `LiveStage.showRun` does not frame and must go through `choose` (which already picks the side that shows at least half of the run and turns, about 1 s through the east, `turn(toKobi:)`); the iPhone `PictureStage` has no Kobi face, so `PictureStage.showRun` hands over to live for a run of the Kobi side, inside the move, with no black frame (condition 1).
3. Move the callers like A1 item 4. Keep the ends overload until both callers have moved, then remove it in one commit.
4. Tests: logic tests for the pure parts; the simulator and the shots run only in CI (`ios.yml`, the `shots=` input is manual: do not dispatch a full run, ask the manager).
5. Update the PARITY rows for the iPhone gaps (empty `frameLift`, `showRun` not framing).
