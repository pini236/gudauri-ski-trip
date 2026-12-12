# Android shelf tags: the run name tag must sit on its run, and nothing of the mountain's over the shelf cards (Pini's phone, 1.12.2026 00:37)

Branch `claude/android-shelf-tags`. Medium effort. Two defects, causes found. This is the second fix round of release 2 (the shelf fixes `cfd59539` are merged; store file 0.1.1206 stands until this merges).

## 1. The name tag is beside the run, so it reads as the next run's name
Pini (screenshot, shelf open, by difficulty, "Tatra 1" in the middle card): the "Tatra 1" tag sits one run to the right of Tatra 1, which is the leftmost run. "Every tag sits to the right of its run."
Cause: `LiveShelf.kt` `RunTag` puts the tag `side = 44` dp beside the line's middle ("on the side with more room"), a choice of the first POC. With runs this dense the tag lands on the neighbour. (The station sheet calls it with `side = 0f`; the rank discs `RankDisc` sit on the line and are fine.)
Fix (changed after Pini's second screenshot: with the dot on the line the name would still lie over the next run): for the shelf the whole tag pill is CENTRED on the line's middle point, so the line passes through it and no neighbour is under it. Clamp the pill inside the screen (8 dp margin, keep the top guard). Add a parameter (e.g. `onLine = true`) used only by the shelf call in `LiveMountain.kt` (about line 860); the station sheet's tags stay as they are. Keep the 22 dp pill, the dot and the colours.
Done when: in a shelf shot the "Tatra 1" tag sits on the leftmost run's line and touches no other run, for the blue group and for the longest group, in he and en.

## 2. Tags and rank discs draw over the shelf cards
Design reviewer (`design/redesign/review-android-shelf-fixes.md`): the "Bombora" tag lies on the card and lines run into the left card. Cause: in `LiveMountain.kt` the `RankDisc` and `RunTag` calls come AFTER the `Shelf(...)` call (about lines 856 to 860), so they are drawn above it.
Fix: draw them before (under) the shelf so the cards hide them; check that the open-sheet and station paths keep their order. The faint line seen through the translucent side cards is the cards' glass and stays.
Done when: a QA shot with a tag or disc whose point falls under the shelf shows the card on top.

## Tests and gate
- `android.yml` green on the branch, then `android-qa` `redesign` (shelf steps) by hand; look only at the shelf shots; add a shot where a run low on the screen puts its tag under the shelf (use a run/chip that does, e.g. the longest group or Bombora).
- Do not edit strings, the stage, the GL renderer, or anything iPhone. No `[skip ci]` on code commits.
- Report to the manager in at most ten lines: head sha, run ids, shot names. The manager merges.
