# Launch feedback build plan (L-1, L-2, L-3)

Status: design approved by Pini (decision 109, 13.12.2026); architect GO with conditions (`docs/ARCHITECTURE.md`, row "Selection on the mountain and one food map", `5071ad78`). **No builder is opened until Pini says go and picks the models.**

Design: `design/handoff/2026-12-13-selection-and-food-map/README.md` (sections 1 to 3, "Round 2", strings, states). Canvas: https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2#page-sel. Ledger rows: `docs/handoff/2026-12-09-launch-feedback/LEDGER.md` L-1 to L-3.

## Architect conditions (all builders)

1. One snapshot holds the screen until the live model's first frame; never both stages in graphics memory. Veil, rank discs and pill live in the shelf layer, not in a stage.
2. One placement rule for the lift flag, `RunTag` and the edge chip, held by `tools/fixtures/map-flags.json`.
3. Food clusters held by `tools/fixtures/food-clusters.json`, recomputed when the camera rests.
4. Food on the live stage renders on demand; phones without the live model keep a working food screen on the picture stage; measure frame time and memory before merge.
5. Chip and cluster hit areas at least 44 above the gesture layer.
6. No new events or data; `docs/PARITY.md` rows for the iPhone gaps.

## Stage interface (both platforms, same names, additive)

- `chooseLift(id: String?)` (null clears).
- `frameLift(id, free)`; the old ends overload goes in one commit when both callers have moved.
- `showRun` keeps its signature, now "light and frame this run wherever it is": Android `PictureStage.showRun` takes the `pickKeyNow` path; iPhone `LiveStage.showRun` frames through `choose`, iPhone `PictureStage.showRun` hands over to live for a Kobi run, iPhone `LiveStage.frameLift` is implemented.

## Split

| Part | What | Platform | Proposed model |
|---|---|---|---|
| S0 | Two shared fixtures (`map-flags.json`, `food-clusters.json`) and the four new strings | shared | Sonnet |
| A1 | Stage calls and the shelf path (L-2 camera, Kobi side) | Android | Opus (stage and camera precision) |
| I1 | Stage calls, implement `frameLift`, `showRun` framing, Kobi hand-over | iPhone | Opus |
| A2 / I2 | Lift line and name flag (L-3), shelf lighting with the edge chip | each | Opus (visual, decision 108) |
| A3 / I3 | One movable food map with chips (L-1) | each | Opus (visual, decision 108) |

Order: S0, then A1 and I1 in parallel, then A2/I2 and A3/I3, then the design reviewer (Opus, read only), then the full `android-qa` and `ios.yml shots=all` runs on one SHA. Branch only, the manager merges; nothing goes to a store without Pini. Sessions are archived when done.
