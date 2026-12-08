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
