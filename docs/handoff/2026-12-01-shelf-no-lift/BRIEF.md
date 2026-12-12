# Remove the "by lift" shelf chip (decision 92, Pini 1.12.2026)

Pini: "להסיר לפי רכבל". Five chips remain, in this order (Pini, 1.12.2026: "in the sun now" goes last): by difficulty (`easy`), longest (`long`), open (`open`), new snow (`snow`), in the sun now (`sun`).
The "in the sun now" chip STAYS (undecided, do not touch it).

## Shared fixture (already on main, additive, do not edit)
`tools/fixtures/shelf.json` has two new keys:
- `chips`: `["easy","long","open","snow","sun"]` = the visible chips in order.
- `initial`: `{id, expect}` rows = the first-open choice from a saved id. null, unknown and the old `"lift"` all give `easy`.

## What to do (UI layer only; the lift grouping rule and the `lift` case STAY in the shared rule)
1. Add to the rule file a `chips` list (the five, in order) and an `initial(id)` function: the saved id if it is in `chips`, else `easy`. Keep `of(id)` and `.lift` untouched (the older fixture rows `sortOf`, `ticks`, `answers`, `lit.byLift` still use them).
2. Add one test per platform that reads `chips` and `initial` from the fixture.
3. The chip row draws `chips` only (not every enum value). The saved choice is read with `initial(...)`.
4. The fallback when sun data or the lift report is missing becomes `easy`, not `lift`. Fix the comments that say "by lift".
5. Do not delete the `app_shelf_by_lift` string or any other key (content cleans them later). Do not touch the sun chip.
6. Add a PARITY.md line if a shelf row mentions the lift chip.

## Per platform
- Android (the release-2 builder, branch `claude/android-release2`): `redesign/ShelfRules.kt`, `redesign/LiveShelf.kt` (chip row at the `ShelfSort.values()` loop, the two fallbacks, `ShelfPrefs.sort`), a test next to `ShelfRulesTest.kt`. The `android` branch run must be green.
- iPhone (own branch `claude/ios-shelf-no-lift`): `Packages/GudiCore/.../Shelf/ShelfRules.swift`, `Gudi/Runs/RunShelfView.swift` (`chosen`, `sort`, the chip loop), a GudiCore test. One manual run on the final head: `gh workflow run ios.yml --ref claude/ios-shelf-no-lift -f variant=dayrec -f shots=runs`; look at the shelf shots (he, and one RTL/AX2 if they exist) and say what you saw.

Process: branch from main, never push to main, keep a background `until` wait open while a run is pending, report in at most ten lines.
