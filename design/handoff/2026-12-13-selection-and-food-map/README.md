# Handoff: selection on the mountain (L-3, L-2) and one food map (L-1)

Canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page "בחירה על ההר ומפת אוכל אחת (13.12)" (`sel`), boards `SF00` (summary, questions, strings) and `SF1` to `SF13`. Source: `design/redesign/tools/sf_boards.py` (top-view reliefs in `design/redesign/assets/sf/`, uploaded as canvas assets). Brief: `docs/handoff/2026-12-13-launch-feedback-selection-design/BRIEF.md`; reports: `docs/handoff/2026-12-09-launch-feedback/LEDGER.md` rows L-1 to L-3.

**Waiting for Pini (rule 7). Nothing is built.** Round 2 (Kobi side, food focus) is the next section; it amends sections 2 and 3. Drawn in the design tool on the real run, lift, place and building data (top view on the site's hillshade); not tried on a phone. In the app the same rules apply to the live 3D model and the picture stage. Both apps get the same design.

## Round 2 (13.12.2026, after Pini's answers in `PINI-ROUND-2.md`)

Pini answered two points; the lift look (section 1, question 1) and the opening chip (question 4) are **still open**, not approved. Boards changed: `SF00` (round 2 box, questions), `SF5` to `SF8` (Kobi), `SF11`, new `SF11B` and `SF11C`, `SF13` (food focus). No new strings in this round. Sections 2 and 3 below are amended by this section where they differ.

### Kobi from the shelf crosses to the Kobi side (L-2) — `SF5` today, `SF6` the move in three moments, `SF7` on the side and the ways back, `SF8` back to the front at night

What the apps already have (read in code): the Android picture stage has a second face for the Kobi side (`PictureStage.Face.KOBI`, `faceFor`, `turn`; approved design `design/handoff/2026-11-27-redesign-kobi-side/`, KB1 to KB4); the live model on both apps turns the camera to the Kobi side (iPhone `LiveStage.turn(toKobi:)`, `choose` picks the side that shows at least half of the run, about 1 s through the east, A-044); the iPhone picture stage has no Kobi face (`backToFront` only goes home). The new behaviour reuses these moves; nothing new is invented for the turn itself.

- **On settle on the Kobi card** (and on any run whose side is not the one on screen): the turn starts at once, inside the same move as the shelf flight. Picture stage with the side's pictures: the approved slide (450 ms, front moves 36 px left and fades, side comes in from the right). Live model: the approved orbit through the east (about 1 s), then the frame. iPhone picture stage, or Android before the side's pictures have arrived: hand over to the live model inside the move (`onNeedLive`, as `pickKey` does today), no black frame; no live model and no pictures: the existing `app.kobi_side_wait` line.
- **At the end:** Kobi is the only full-strength line with its name pill (the chosen-run look of section 2), the whole run framed between the top pill and the shelf.
- **Which side you are on:** the Kobi side compass (KB3: glass 44, left 12, top 510, needle turned 180, so north is behind you) appears with the move; on arrival the label `map.kobi_side` ("צד Kobi") sits beside it for 3.5 s (pill 118 wide), then it folds to the circle. Same on the live model (the S08 compass). Top pill and shelf do not move.
- **Back:** (a) a tap on the compass: the same move reversed; Kobi stays on the card; on the front its line peeks lit over the ridge with the "צד Kobi" tag, which turns again. (b) Swiping to a card whose run is on the front: the reverse move runs on settle. (c) Closing the shelf: stays on the side, as today (KB3).
- **Dragging across Kobi without stopping** does not turn the mountain; only a settle does (the camera rule of section 2).
- **Hand pan on either side:** the edge chip of section 2 works within the face on screen; for a run on the other face, the compass (on the side) or the "צד Kobi" tag (on the front) is the way back, not the chip.
- Reduced motion: the slide and the orbit become a cut with a 150 ms fade; the compass appears already turned.
- Strings: existing only (`map.kobi_side`, `map.kobi_side_aria`, `map.compass`, `app.kobi_side_wait`).
- For the architect: `PictureStage.showRun` must call the same path as `pickKeyNow` (turn or `onNeedLive`) instead of returning; the iPhone `LiveStage.showRun` must frame through `choose` (which already turns); the iPhone `PictureStage.showRun` must hand over to live for a run of the Kobi side. The shelf's veil and rank discs must survive the face change.

### Food: a chip keeps the map free, its places in focus (L-1) — `SF10` all, `SF11` village at the start, `SF11B` village after a pan (recommended), `SF11C` alternative, `SF13` mountain (English)

- **Every chip leaves the map movable** (pan, pinch, turn) exactly as "All". The chip frames the camera on its places at the start; after that the camera is free and the chip stays.
- **In focus:** the chip's places: full pins, names by the collision rule, counted clusters, tappable. **Quiet:** every other place: a 10 px dot (accent at 45 percent, 1.5 px casing ring), never named, never clustered, still tappable (44 px hit area, a pin in focus wins a tie); a tap opens its place card without changing the chip.
- "All": everything in focus. "Village": village places in focus, mountain quiet. "Mountain": mountain places in focus, village quiet. The list on the sheet still shows only the chip's places.
- **Alternative drawn (`SF11C`, not recommended):** a soft veil over the map outside the village. It covers the mountain itself (runs, lifts) and needs a village boundary the data does not have. **Alternative in words (not recommended):** the list first, the map only a strip; it brings back the problem of a map you cannot use.
- Unchanged from round 1: chips instead of tabs, counted clusters, the village picture leaves this screen, the place card.

## Where the bugs come from (read in code, not run)

- **L-3, Android:** a lift picked from the list only calls `Stage.frameLift` (camera; `LiveMountain.kt:387`); nothing draws the lift or its name. **iPhone:** `LiveStage.frameLift` is an empty function (`Stage/LiveStage.swift:731`), so on the live stage the camera does not even move; `PictureStage.frameLift` does move it.
- **L-2, Android:** the shelf calls `view.showRun` on settle (`LiveMountain.kt:856`); `PictureStage.showRun` returns at once when the run needs the live model or sits on another face (`PictureStage.kt:357`). Kobi needs the live model, so nothing happens: no highlight, no flight; the old chosen route stays lit and the shelf's `RunTag` shows at the edge. **iPhone:** `LiveStage.showRun` only calls `choose` (highlight, no camera; `LiveStage.swift:729`).
- **L-1:** the village tab draws the painted village picture with spread pins (`LiveFood.kt:240`, `Food/FoodScreen.swift:74`); only the mountain tab moves.

## 1. A selected lift (L-3) — `SF1` today, `SF2` day, `SF3` night far lift, `SF4` English long name

- **The look is the chosen-run look.** The chosen lift is the only full-strength line: halo 20 (accent at about 30 percent), casing 9 (day white, night `#0B1220`), line 4.5 ink. Its stations: bottom a ring (r 7), top filled (r 8). Every other run and lift goes quiet (the existing `setQuiet` level).
- **The name flag:** a pill 32 high, radius 16, ink fill (day `#0E2233`, night `#EAF1F8`), text in the casing colour, Heebo 700 15, a lift kind icon (chair or gondola) at the start, 2 px casing ring; a 10 px stem to the top station. The name is the data name, one line, never cut; the pill grows.
- **Placement rule (both apps, one function):** above the top station. If that puts it within 100 of the top (under the back button or the pill) or outside the model, flip below the station. If it touches a side, slide it along the screen, keeping 16 from the edge (the stem stays over the station). Never lower than the sheet's top minus 12; if the top station is under the sheet, anchor to the highest visible point of the line. Re-placed on every camera frame (projected, as the food pins are).
- **Camera:** unchanged rule (whole line in the free space above the sheet, `free .54`). Far lifts beyond the ridge (Kobi, Truso): go live first, inside the move (as `pickKey` does for runs). iPhone: `LiveStage.frameLift` must be implemented (today it is empty).
- **Leaving:** X, sheet pulled down, back: line, quiet and flag go with the sheet (200 ms fade). Picking a run from the lift sheet hands over to the normal run selection.
- **Screen reader:** on selection announce `app.map_lift_selected_a11y` ("נבחר: {name}").
- Reduced motion: no flight (cut with a 150 ms fade), the flag appears without a fade.

## 2. The run shelf follows its card (L-2) — `SF5` today, `SF6` settle, `SF7` hand pan, `SF8` dragging, night

- **On settle** (the card snaps to the middle; the existing `onCenter`): at once the card's run lights (chosen-run look, others quiet) and its name pill sits on the line (crossfade 120 ms from the previous one); the camera flies at the same moment (450 ms ease-out) to frame the run between the pill (100) and the shelf (top at 574 on a 844 screen, the existing `showRun` insets).
- **Run beyond the ridge / other face (Kobi):** replaced by round 2 above: the view crosses to the Kobi side (face turn, live orbit, or hand-over to live).
- **While dragging between cards:** the line and pill follow the card nearest the middle (120 ms crossfade); the camera waits for the settle. No camera work per drag frame.
- **Hand pan while the shelf stays on a card:** the run stays lit. When less than about 20 percent of the line is on screen, an edge chip appears at the screen edge in the run's direction: glass pill 44 high, an arrow pointing to the run, the run name, a 2 px ring in the run's colour. Tap: fly back (450 ms). The chip clamps 16 from the sides and sits under the top pill (y 108) when the run is above, over the shelf (12 above it) when below. Swiping to another card takes the camera again.
- **The name label** no longer appears late: it is placed in the same frame as the highlight.
- Reduced motion: cut with a 150 ms fade instead of the flight.

## 3. One food map (L-1) — `SF9` today, `SF10` all, `SF11` village, `SF12` place chosen, night, `SF13` English

- **One movable map on the live model** with every food and cafe place. The approved screen stays (low sheet: peek 214, half 452, card 176; gestures above the sheet; back and compass at the top; where-am-I riding the sheet; place card with "ניווט" and "שיתוף").
- **Tabs become three chips** in the sheet header, 44 high: "הכל · {n}" (new, default), "בכפר · {n}", "על ההר · {n}" (existing keys). A chip filters the list, frames the camera on its places (fit to points, the existing `framePoints` with the sheet inset); the other places become quiet dots (round 2); the map stays free.
- **25 places readable:** pins closer than 30 px on screen (3 or more) merge into a counted circle (r 20, accent, halo); tap zooms in to fit them. Two close pins stay plain dots. A name shows only when it does not collide with a placed name (about 78 by 30 px boxes), the place nearest the screen centre first. Recomputed when the camera stops (not every frame); pins themselves follow every frame.
- **The village picture** leaves this screen (it stays on the village screen). In its place: the live village layer that already exists (roads, buildings, names).
- **Opening:** with a location, frame you and your nearest places (chip "הכל"); without, frame the village (chip "הכל" still on). Coming from a station or a place (`foodFocus`): frame that place, as today.
- **The split** "in the village" uses the app's existing rule (`inVillage`). The counts drawn on the boards come from a rough box over `site/data/places.json` (food and cafe kinds) and are not the app's numbers.
- **English:** chips use the existing English keys; at 390 dp the row must not scroll sideways: if it does not fit, the two place chips may use short labels (Village, Mountain), else the row wraps to two lines.

## Strings (proposed; content checks ru and ka)

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.food_all` | הכל · {n} | All · {n} | Все · {n} | ყველა · {n} |
| `app.map_lift_selected_a11y` | נבחר: {name} | Selected: {name} | Выбрано: {name} | არჩეულია: {name} |
| `app.map_back_to_a11y` | חזרה אל {name} | Back to {name} | Вернуться к {name} | დაბრუნება: {name} |
| `app.food_cluster_a11y` | {n} מקומות | {n} places | {n} мест (plural forms) | {n} ადგილი |

Existing: `app.food_tab_village`, `app.food_tab_rest` (reused as chips), `app.vill_food`, "ניווט", "שיתוף", "איפה אני", `app.map_north_a11y`. If the English chips need short labels: `app.food_chip_village_short` "Village" and `app.food_chip_rest_short` "Mountain" (en only; other languages use the existing keys).

## States drawn

Before and after selection; a far lift beyond the ridge, night (`SF3`); a long name in English, LTR (`SF4`); shelf today, settled, hand pan with the edge chip, dragging at night; food today, all with clusters, village zoom with collision-free names, a chosen place at night, English. 390 x 844, day and night.

## Open questions for Pini (also on `SF00`)

1. Selected lift: highlighted line and a name flag at the top station, like a run? (recommended yes)
2. Shelf: line and name at once when the card settles, the camera flies, an edge chip after a hand pan; for Kobi, the view crosses to the Kobi side and back by the compass or the next card (round 2)? (yes)
3. One movable food map with chips instead of tabs, no village picture on this screen; a chip keeps the map free with its places in focus and the rest quiet dots (`SF11B`, not the veil `SF11C`)? (yes, `SF11B`)
4. The chip that opens: "All", or "In the village" when there is no location? ("All"; without a location the camera frames the village anyway)

## Risks for the architect (rule 11: the shared `Stage` interface, both platforms)

1. **New stage call for a chosen lift** (`Stage.chooseLift(id)` or an extension of `choose` to lifts): quiet level, line style and stations in `LiveRenderer`, `PictureStage` and the iPhone `LiveStage`/`PictureStage`; the lift's polyline must be available to both renderers (today only ends are passed to `frameLift`).
2. **iPhone `LiveStage.frameLift` is empty** and **`showRun` does not frame**: a real gap, not only design (`docs/PARITY.md` row).
3. **`PictureStage.showRun` early return:** must hand over to live like `pickKey` (`onNeedLive`) without breaking the shelf's veil and rank discs; risk of a black frame on the swap (the live model's first frame).
4. **Label placement** projected every frame for one flag and one chip: cheap, but must share one rule between flag, `RunTag` and the edge chip; text measurement differs per platform.
5. **Food map:** the live stage now always runs on the food screen (today only the mountain tab), so the village layer must draw on the live model at the closest zoom; cluster recompute on camera idle; pins are already projected per frame on the mountain tab.
6. **Gestures with an open sheet** (pan on the map while the shelf or the food sheet is open) already exist; the edge chip adds one more hit target above the stage.
7. Measurement contract: unchanged (no new events). No server, no new data.

## Rejected (one line each)

- Lift: a name on the line without a flag (lost among run lines); highlight without a name (the reported problem); all lift names always on (clutter).
- Shelf: camera follows every drag frame (the mountain dances; heavy on weak phones); fly only on a tap on the card (the swipe then means nothing).
- Food: a draggable village picture (ends at its edge, no mountain places); two tabs over the same live map (the same map twice); the picture as a layer on the model (seams and alignment).
