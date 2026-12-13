# Shared fixtures

A pure rule's values live in `tools/fixtures/<rule>.json`. Every client's test suite reads that file; nobody keeps its own copy of the numbers.

- **Pattern for a new part:** (1) put the rule's cases in `<rule>.json` with a one-line `note` saying what makes it; (2) the Swift test (`app/ios/Packages/GudiCore/Tests`, repo root through `Repo.root` or `#filePath`) and the Android unit test read it; (3) a rule change goes through the fixture first, then both implementations.
- **Only pure rules.** No code is shared between platforms; each implements the rule and proves it on the same values.
- Tolerances are in the file (`tol`), not in the tests.
- Fixtures that a tool writes (`peak-projection.json` by `tools/build-peak.py`) are never edited by hand.

| File | Rule | Read by |
|---|---|---|
| `peak-projection.json` | painted-mountain projection, visibility, pick cases | `PeakContractTest`, `StageTest` (Android); `PeakContractTests` (iOS) |
| `peak-light.json` | which picture shows, by the sun | `PeakLightTest` (Android); `PeakLightTests` (iOS) |
| `lens.json` | lens counts, sun, open, new snow by altitude, one lens at a time | `LensRulesTest` (Android); `LensRulesTests` (iOS) |
| `chosen-onscreen.json` | limits on what the chosen run draws | `ChosenRulesTest`; `LensRulesTests` |
| `run-card.json` | slope classes, profile stretches, steepest, ticks, foot row | `RunCardRulesTest`; `RunCardRulesTests` |
| `runs-crop.json` | the runs button's picture crop and cover | `RunsButtonTest`; `RunCardRulesTests` |
| `film.json` | the film line, readouts, meetings, ticks, speeds, chain of pieces | `FilmRulesTest`; `RunCardRulesTests` |
| `shelf.json` | shelf v2: open, snow, lit, ranks, ticks, answers, lengths (the orders by lift, colour, length and sun use `design/handoff/2026-11-24-redesign-village-shelf-lenses/village.json`) | `ShelfV2Test`, `ShelfRulesTest`; `ShelfRulesTests` |
| `top-pill.json` | every state of the top pill, lifts half and weather half | `TopPillModelTest`; `TopPillTests` |
| `keep-rules.json` | P.23 keep rule (real descent, fresh day); `min_drop_m` equals `dayrec-params.json` | `KeepRulesTest` (Android); `KeepRulesTests` (iOS) |
| `day-title.json` | day top-bar title tiers | `DayTitleRulesTest`; `DayTitleRulesTests` |
| `hint-timing.json` | hint ring follows the clock | `HintTimingTest`; `HintTimingTests` |
| `my-days.json` | my days: framing, strip, cells, bars, wedge, tag, sums, big-text rows | `MyDaysRulesTest`; `MyDaysRulesTests` |
| `trip-colours.json` | the trip's colours and which days are the trip | `DayListTest`; `TripColoursTests` |
| `records.json` | records against yourself matched to saved days | `RecordsTest`; `RecordsTests` |
| `story-rules.json` | day story player, share buttons, card size | `StoryRulesTest`, `ShareCardSizeTest`; `StoryRulesTests` |
| `live-rules.json` | live stage: light by sun altitude (seven keys), camera limits, Kobi side sign, side choice, the picture/live swap, texture budget (written by `tools/build-live-fixture.py`) | `LiveRulesFixtureTest` (Android); `LiveRulesTests` (iOS) |
| `meet-flag.json` | the meeting flag on the mountain (today in Gudauri, an hour after, one per station) | `MeetFlagsTest` (Android); `MeetFlagsTests` (iOS) |
| `people-rules.json` | people rules: avatar colour index, initial, what me opens, opening tab, places, circles, pasted code | `PeopleRulesFixtureTest` (Android); `PeopleRulesTests` (iOS) |
| `yaniv-rules.json` | Yaniv with Assaf: hand-written rule cases (classify, takeable, landing, score, scripted game); `schema: 1` | `node tools/yaniv/test.js`; each platform's Yaniv engine test (site, Android, iPhone), which must land before its engine |
| `yaniv-games.json` | Yaniv whole recorded games replayed by the rules engine alone; `schema: 1`; **written only by `tools/yaniv/test.js --write`, never by hand** | same as above |
| `explain-rules.json` | the explaining game (אליאס): round totals and skip rules, stations, end of game and tie rounds, stamp card boxes, snowball clock, deck with an injected generator (mulberry32), text-fit search (written by `tools/explain/test.js --write` from `tools/explain/explain.js`) | (the אליאס engines: `claude/explain-android`, `claude/explain-ios`) |
| `games-page-tiles.json` | the games page: first game, grid, columns, wide tail, `חדש` stamps; seven tiles in Hebrew, six in other languages (same writer) | (the games page on both apps) |
| `map-flags.json` | one placement rule for the lift name flag, the run tag and the edge chip (written by `tools/maplabels/test.js --write` from `tools/maplabels/rules.js`) | (the launch feedback builders A2, I2) |
| `food-clusters.json` | the food map: counted clusters, plain pins, names, quiet dots, off-view places (same writer) | (the launch feedback builders A3, I3) |

## Map labels (decision 109, launch feedback L-1 to L-3)

Screen px, origin top left; every value in the files is rounded to 0.1 (`tol` 0.1), the chip arrow to whole degrees. Design: `design/handoff/2026-12-13-selection-and-food-map/README.md`. Each app measures its own text, so the flag width `flag.w` is an input, not a result.

**Flag and run tag** (`flags`; inputs `screen`, `topLimit` 100, `sheetTop`, `flag {w, h}`, `anchor` (the top station, or the run's top), optional `line`, `aboveInModel`):

1. Anchor: the station. If it is at or below `sheetTop`, the highest vertex of `line` that is above `sheetTop` and inside the screen width; if there is none, no flag (`show: false`).
2. Above: pill top = anchor y − 10 (stem) − h. If that is less than `topLimit`, or `aboveInModel` is false, below: pill top = anchor y + 10.
3. Never lower than the sheet: pill top at most `sheetTop` − 12 − h (`lifted`).
4. Pill x centred on the anchor, then clamped to 16 … screen w − 16 − w (`slid`); a pill wider than that starts at 16 (never cut).
5. Stem x = anchor x, held inside the pill between h/2 from each end; the stem runs between the pill and the anchor, and is `null` when the pill was lifted over the anchor.

**Edge chip** (`chips`; inputs `screen`, `chipTop` 108, `sheetTop`, `chip {w, h}`, `onScreen` 0 to 1, `target` = the run's middle point on screen):

1. Shows only when `onScreen` < 0.2 (exactly 0.2 is off) and the target is outside the free area (x 0 … w, y `chipTop` … `sheetTop`).
2. Edge: `top` when target y < `chipTop`, else `bottom` when y > `sheetTop`, else `left` or `right` by x.
3. Top: y = `chipTop`; bottom: y = `sheetTop` − 12 − h; x centred on the target, clamped 16 from the sides. Left or right: x = 16 or w − 16 − chip w; y centred on the target, clamped to `chipTop` … `sheetTop` − 12 − h. `clamped` says a clamp moved it.
4. `arrowDeg`: from the chip's centre to the target, 0 right, 90 down.

**Food map** (`food-clusters.json`; inputs `pins [{id, x, y, area}]`, `chip` all, village or mountain, `centre`, `view` = the free map area, `scale` = screen px a metre on the ground at the village, the larger of 100 m east and 100 m north). Recomputed when the camera rests; pins themselves follow every frame, on the pose the stage draws with in that frame.

1. A place whose area is not the chip's (chip not `all`) is `quiet`: never clustered, never named, still drawn and tappable.
2. An in-focus place outside `view` is `off`.
3. The rest are taken in order of distance to `centre` (ties by id). Each seed takes every remaining place **strictly closer than 30 px to the seed** (distance to the seed, not single linkage: in a chain only the seed's neighbours join). Three or more, **and only when far** (`scale` strictly under `far` = 0.12 px a metre): a counted cluster (`ids` in that order, `n`, centre at the mean). Otherwise plain pins (a group of three or more, not far, is plain pins with no names).

   Why 0.12 (L-5, Pini 13.12.2026: "no clustering unless you are really far away"): the food screen opens at about 0.3 px a metre on the picture (the village framed, zoom about 2.4 of the 0.128 fit) and about 0.18 to 0.22 on the live model (the village framed, or the front view); both stay at least 1.5 times over the line. The picture never goes under 0.128 (its whole front at the fit; the Kobi face 0.21), so it never clusters; the live model clusters only when pulled out past its front view toward its 10 km limit (about 0.11 at the village).
4. Names: only a place that is alone (not in a pair), in the same order; named unless its 78 × 30 box centred on the pin overlaps a box already named (overlap is strict: centres exactly 78 apart in x or 30 in y do not collide). Clusters do not block names.
