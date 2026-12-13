# Brief: selection on the mountain and one food map (design only)

From: the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`). To: one designer session (Opus). Date: 13.12.2026. Pini approved opening this session (13.12.2026) and approved the scope below.

## Goal

One canvas board set, **no code**, for three problems reported by real users after the 12.12 launch. Pini approves on the canvas; only then does a builder get a brief (CLAUDE.md rule 7). Both apps get the same design (Android and iPhone), four languages, Hebrew first.

Ledger with the exact reports: `docs/handoff/2026-12-09-launch-feedback/LEDGER.md` (rows L-1, L-2, L-3). The user's screen recording is not in the repo; the frames showed what is described below.

## The three problems

1. **A selected lift is hard to identify (L-3, the user calls it critical).** Choosing a lift from the list moves the camera to it, but nothing says which lift it is. Runs get a highlighted line and a name label on the map, lifts get neither. Probable cause in code: `LiveMountain.kt` calls `frameLift` (camera only) for lifts, while runs go through `choose` and `pickKey` (see `PictureStage.kt`, `Stage.kt`). Design: what a selected lift looks like on the mountain (a highlighted line, a name, where the name sits so it never hides under the sheet or the shelf), and how it fits with how runs look when chosen.
2. **The run shelf does not follow the selected card (L-2).** In the shelf of runs (`הארוכים`, by difficulty and so on) swiping to a card such as Kobi (a run) selects the card, but the map keeps the previous route highlighted and the camera does not fly to the new run; the name label shows up late at the edge. Design: what happens on swipe (highlight, camera, label timing), including a run that lies near the edge of the model, and what happens when the user pans the map by hand while the shelf stays on a card.
3. **The food screen map cannot be moved in the village tab (L-1).** The "בכפר" tab shows a fixed picture, so places near the edge are cut off and cannot be reached; the "על ההר" tab pans. Pini's idea: **one movable map that carries both the village and the mountain food places**, no fixed picture. Start from the approved food screen (low draggable sheet, peek 214 and half 452 dp, mountain above pans, zooms and turns, a row or a pin frames the place): `design/handoff/2026-11-30-redesign-food-map/` and boards `FM00` to `FM17` in the canvas. Decide what happens to the two tabs (a filter instead of tabs? a chip?), how 25 places stay readable together, the village picture as a layer or dropped.

## Rules

- Design only. Do not edit `app/`, `site/`, `i18n/strings.json` or any code. New text goes into the board as proposed strings (Hebrew first, then en, ru, ka); a native Hebrew speaker's Hebrew, short, no explanatory lines (CLAUDE.md, "Spectacular, text and power").
- Work on the new canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2 (repo `design/redesign/canvas2/`), a new page for this brief. Read first: `design/redesign/README.md` if present, the food map handoff above, and the lift and run selection screens in `app/android/.../redesign/LiveMountain.kt`, `LiveLifts.kt`, `LiveFood.kt` (read only), and the iPhone equivalents under `app/ios/Gudi/` (`Stage/`, `Map3D/`).
- Both platforms must look alike; note anything the iPhone stage cannot do the same way (`docs/PARITY.md`).
- Show the states, not only the happy path: before selection, after selection, a lift at the edge of the model, a long name, dark and day, 390 dp phone width.
- The measurement contract is not touched. No new data needs a server.
- Touch targets at least 44 dp, no sideways scroll.
- Register your row in `docs/STATUS.md` before starting ("Canvas: selection and food map") and return it to free at the end; push docs to `main` (docs only).

## Output

1. The canvas page, with a recommendation per problem and the rejected alternatives in one line each.
2. A handoff folder `design/handoff/2026-12-13-selection-and-food-map/` with a README: what to build per platform, strings, states, open questions for Pini, and a risk list for the architect (camera behaviour with an open sheet touches the stage, so rule 11 applies).
3. One message to the manager with the canvas link and at most 10 lines: what you recommend and what Pini must decide.

Do not message Pini. Do not start builders. Stop after the message.
