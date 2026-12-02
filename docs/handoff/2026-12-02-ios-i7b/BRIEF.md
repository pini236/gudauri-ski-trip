# iPhone part I7b: leftovers of the food screen (decision 91, big task 1)

English only; the repo is attached. Medium effort. Same process as `docs/handoff/2026-12-01-ios-i7/BRIEF.md` (branch `claude/ios-i7b` from `main`, ONE manual `ios.yml` run with `variant=dayrec shots=food` on the final head, merge gate = that run green; the manager merges). Read the I7 report lines in `docs/STATUS.md` and `docs/handoff/2026-12-01-ios-i7/WIRING.md`.

## Build (Android reference: `app/android/.../redesign/LiveFood.kt`, `LiveVillage.kt`; spec `design/handoff/2026-11-30-redesign-food-map/README.md`)
1. **Village tab:** the painted village picture the way Android frames it (16 pins no longer pile on one spot: spread as Android does, tap a pin to open its card); check the shots he day and en night.
2. **Where-am-I sort:** distance sort with the nearest place first and a "frame me with the nearest" action when there is a location fix (the same rules file as Android; add rules to GudiCore with the shared fixture `tools/fixtures/food.json`, do not fork it).
3. **North-up:** the compass tap turns the mountain north-up (needs one additive `Stage` call; ask the architect `session_01JUxNys6FzfkFTAFyHbYdCe` in one message first if it changes the Stage contract).
4. **Group tile line** "n friends, no meetup yet": the group summary needs a member count; add it additively in the model, no server change.
5. **Place card zoom:** the card frames one place at a comfortable distance (Android: not tighter than 520 m, which a79c0a8d did; check the live minimum distance on a place at the top of the mountain).

## Do not
Touch the shell wiring beyond the food entry, `Gudi/Shell/` styling, accessibility labels (the I10 builder adds them after you merge), the 1.0.x build.

## Report
At most ten lines to the manager `session_01SJ69hvPgsv988fpVSzFq8z`: head sha, run id, shots seen, what is not built. Update the STATUS row (session id) and one log line of at most three lines in your last commit.
