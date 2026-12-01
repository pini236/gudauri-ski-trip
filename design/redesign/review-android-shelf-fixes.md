# Android shelf fixes: design check

Design reviewer, 1.12.2026, read only. `main` `cfd59539`, run 46711734775, artifact `android-qa-redesign`, shots 44 to 48. Brief `docs/handoff/2026-12-01-android-shelf-fixes/BRIEF.md`.

**GO on both items, one small fix.**

1. **Lit runs solid with a case:** fixed. The shelf's runs draw as solid green lines with a light case (44 to 48), no dots.
2. **Tap with the shelf open:** fixed. After the tap nothing is selected and no run card sits behind the shelf; the shelf and its card stay as they were (47).

- **Fix (small, layering):** the mountain's run tag and lines draw over the shelf cards: in 47 the "Bombora" tag sits on the Bombora card and a green line crosses into the left card; in 48 a blue line runs over the left card's edge. Mountain tags and lines belong under the shelf (clip them at the shelf's top, as the run card does).
- **Double tap zooms (accepted):** fine as it is, a pinch-like zoom does not change the selection; the overlap above is the real issue, and it shows at any zoom when a tag falls under the shelf.
