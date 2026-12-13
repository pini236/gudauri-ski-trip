# Launch feedback fix 1: food clusters too eager, map marks drift while panning

Date: 13.12.2026. Owner: the manager (`session_01SJ69hvPgsv988fpVSzFq8z`). Builder: one Opus session, branch `claude/launch-fix1-food`, branch only (the manager merges after CI is green). Ledger rows `L-5` and `L-6` in `docs/handoff/2026-12-09-launch-feedback/LEDGER.md`.

Read `CLAUDE.md`, `docs/STATUS.md`, then `design/handoff/2026-12-13-selection-and-food-map/README.md` (the approved design), `tools/fixtures/README.md` section "Map labels", and `tools/maplabels/rules.js`.

## What Pini found (13.12.2026, testing the Android preview build, with a screenshot)

The food screen (chip `All · 25`) on the Kobi picture stage:

1. "In food not everything is always visible; we do not need this clustering unless you are really far away." Four places sit behind one counted cluster (`4`) at the normal framing.
2. "The marks are very unstable when you move the map: one moves away from the place of the other when the map is moved. The lift marks do the same, they sway when the map is moved." The food pins and the small lift station marks drift against each other and against the picture while he drags.

The screenshot shows the picture stage drawing (a tester line `kobi draw key=k:noon ... alpha=0.936 ... dx=4.3` is on screen; it comes from `PictureStage.kt` line 733 and is a tester line only, not in scope).

## Part 1: clusters only when really far (shared rule, both platforms)

Today the rule (`tools/maplabels/rules.js`): three or more places closer than 30 px to a seed become a counted cluster, at every zoom. Pini's instruction replaces it: **at the framing the food screen opens in, and at any closer zoom, no clusters: every place is a plain pin** (named when there is room, quiet dots unchanged). Clusters may appear only when the camera is zoomed out to the far, whole-mountain overview.

- Keep the rule a pure function. Add one input that says "far" (or the zoom value and one threshold constant); pick the threshold from the Stage's real zoom numbers on both platforms and write down why it is where it is (the framing the screen opens in must be clearly on the no-cluster side, with margin).
- Update `rules.js`, regenerate the fixture with `node tools/maplabels/test.js --write`, add cases for far and not far (the 15 existing cases stay valid for far), update the "Map labels" text in `tools/fixtures/README.md`, and keep `tools/maplabels/test.js` green.
- Android: `FoodLabels.kt`, `LiveFood.kt`, `FoodLabelsTest.kt`. iPhone: `GudiDomain/Food/FoodLabels.swift`, `Food/FoodScreen.swift`, `FoodLabelsTests.swift`. Both prove the same fixture.
- With clusters gone at normal zoom, pins may overlap. Keep every place tappable (hit area at least 44 px as the architect required; when pins overlap, the tap goes to the nearest), and tell the manager how crowded the worst spot is at the opening framing. Do not change the look of a pin, a name or a quiet dot.

## Part 2: marks drift while panning (Android first, then check iPhone)

Find the root cause, then fix it. Do not guess, show the cause in the code.

- Suspects to test, in this order: the pins and the lift station marks read the camera pose (`pl.x`, `pl.y`, `pl.k`, the eased or cross-faded values) in a different frame or phase than the one the picture draws with (state read in composition against draw phase, one frame late, target pose against eased pose); integer rounding on one side and floats on the other; the fling or animation updating the pose without updating the overlay; anything recomputed only when the camera rests (that part is right for labels, wrong for positions: the spec says pins follow every frame).
- Principle for the fix: one pose per frame, read in the draw or layout phase, used by the picture and by every mark drawn over it (food pins, station marks, run lines, the flag and chip from A2). No second copy of the pose.
- Evidence the manager can check without a phone: a unit test that feeds a sequence of pan and zoom steps and asserts the overlay's screen positions equal the projection with the same pose the picture drawing used in that step; and a QA scene (new or reused, in `app/android/qa/run.sh`) that pans by a fixed amount and shoots before and after, so a pin's offset from a fixed picture feature can be compared. Do not dispatch manual qa runs; the manager dispatches them.
- iPhone: read how the marks follow the camera in `app/ios/Gudi/Shell/ShellLayers.swift` and `Food/FoodScreen.swift`. If the same bug is plainly there, fix it on the same branch; if not, say so with the reason. Do not guess.

## Rules

- Android area: `LiveFood.kt`, `FoodLabels.kt`, `PictureStage.kt` (the mark drawing only), `StageUi.kt` only if a mark lives there, the QA scene. iPhone area: `app/ios/Gudi/Food/`, `GudiDomain/Food/`, and `Shell/` only for a drift fix. Shared: `tools/maplabels/`, `tools/fixtures/food-clusters.json`, the README section. Not the games, not the lift flag logic beyond reading the pose, no new strings.
- `docs/PARITY.md` section 30: touch only your own cells.
- The cloud cannot build Android or Swift: CI (`android`, `iOS`) is the compiler. Read only the failing step. The branch must be green before you report.
- Nothing is deployed, nothing goes to a store.
- When done, send the manager at most ten lines: what the cause was, what changed, the threshold you chose and why, how crowded the opening framing is, what is not verified (a phone, frame cost).
