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
| `map-lines.json` | what is new: which run draws a line, how a no-line item is framed and marked, station points, the shelf with a run without geometry (written by `tools/check-map-data.py --write-fixture`) | (the what-is-new builders A-W, I-W) |
| `map-baseline.json` | the map-data gate's grandfathered pistes: key, geometry hash, and the known rule 4 misses (written only by `tools/check-map-data.py --write-baseline` on a reviewed commit) | `tools/test_check_map_data.py` |
| `lift-board.json` | the lifts board and its counts: both sides, a fresh report drops unreported lifts, stale or none lists all | `LiftStatusTest.liftBoardFixture` (Android); iPhone to read it |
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

## People on the mountain (group live location, M-15)

`people-marks.json`, written by `node tools/peoplemarks/test.js --write` from `tools/peoplemarks/rules.js` (check: `node tools/peoplemarks/test.js`). Screen px, rounded to 0.1. **Who is drawn at all is the server's answer** (`live-share.json`); this rule only places what came back. Inputs: `view` (the free map area), `centre`, `me` (my dot, or null), `members [{id, x, y, age}]` (`age` = seconds since the point's last write, server time), `blocks` (boxes that win over names, e.g. a chosen lift's flag).

1. `age` 600 or more: `gone` (not drawn; still in the list). Over 60 (as `live-share.json` `states`): `stale` (half transparent, dashed ring, grey name).
2. A member strictly closer than 24 px to my dot slides 20 px straight away from it (exactly on it: to the right); `slid`.
3. Outside `view` (after the slide): `off` (the edge chip, decision 109, takes over).
4. The rest, nearest `centre` first (ties by id); each seed takes every remaining member strictly closer than 30 px to it (seed distance, not a chain). A group of 2 or more is one stack: the seed's circle in front plus a count circle (`n` − 1), the name `{front} ועוד {n-1}` (`app.loc_more_n`), a tap zooms. A stack is stale only if all its members are.
5. Names in the same order: a 90 × 22 box centred 26 px under the circle; named unless it overlaps (strictly) a box already named or a `blocks` box.
6. `order` (drawing, bottom first): stale before live, then by y (lower on screen on top), ties by id; `me` always last (on top).

## What is new (architect 13.12.2026, rows e16a9c16 and 2ae5fefb in `docs/ARCHITECTURE.md`)

**DRAFT contract, no content in the repo yet:** `whats-new.json`, the new `missing[]` entries, `new`, `snow` and the `app.new_*` strings wait for Pini's approval of the design (rule 7) and the manager's GO. What exists now is the gate (`tools/check-map-data.py`, tests `tools/test_check_map_data.py`, baseline `map-baseline.json`) and the synthetic fixture `map-lines.json` (reference rules in `tools/map_lines_fixture.py`).

**The hard rule:** no file holds a line, a chord or any coordinates for a new run. A run without a real line is in `site/data/runs-and-lifts.json` `missing[]` and is never drawn and never given a map line; it is shown by points of our own lift stations, a beacon, a pin or a soft area. `tools/check-map-data.py` (run in `tests.yml` and by the manager before every manual deploy) fails the data otherwise.

**`site/data/whats-new.json`** (refreshed like `runs-and-lifts.json`: ETag, at most every 6 h, packaged copy as fallback; a client skips the file when `schema` is higher than it knows):

- Top: `schema` (1), `rev` (raise on every content change), `season` (`2026-27`), `opens` (`YYYY-MM-DD`; the header shows `app.new_sub_pre` until that day, then `app.new_sub`), `mta.url` (the MTA map, opened in the browser from the quiet sheet), `items[]` in list order.
- Item: `id` (stable; the phone stores seen ids and drawn-in run keys by it), `kind` (`run`, `lift`, `place`, `service`, `app`), `sec` (`runs`, `lifts`, `more`: the list section), `ref` (a piste key in `pistes[]`, a run name in `missing[]`, or null), `new` (true: new at the resort; false: new on our map only, like Kobi 2), `text.{he,en,ru,ka}.{title,sub}` (the row; `text.check` lists languages waiting for the content check), `src` (`by`, `url`, `date` of the publication, `read`, `conf`, `note`: shown only as the MTA line, never as numbers).
- Optional facts: `color`, `len` (MTA's metres, never computed), `count` (lifts in one row; the section count is the sum), `liftKind` (`drag_lift`, `magic_carpet`), `lit`, `snow`, `km`, `kmNew`, `placeKnown` (false: show `app.new_place_unknown`), `face` (`kobi`: choosing it crosses to the Kobi side with the approved move), `area` (`snowpark`).
- `map` says what the map may do, and nothing else is allowed:
  - `line`: `ref` is in `pistes[]` with `segs`; light and frame the real line (the normal run selection).
  - `ends`: two points, `from` and `to`, each `{lift, end}`; frame both with `framePoints`, a filled dot at `from` (top), a ring at `to` (bottom), halos, the beacon on `from` while chosen.
  - `pin`: one point, `near` `{lift, end}`; frame it; items with the same `near` share one counted flag (`חדש · 2`).
  - `area`: a soft round glow (no edge) and one counted flag at `near`; items with the same `area` share it (count = sum of `count`).
  - `refs`: `refs[]` lists piste keys and `missing[]` names; real lines among them light together, a `missing[]` one shows as its own pin or ends.
- Station point: `end: "top"` is the **last** point of the lift's `g`, `"bottom"` the **first** (the gate checks this against `terrain.json` for every lift). `map-lines.json` holds the resolved points so both apps agree.
- A `missing[]` run (runs only): `name`, `color`, optional `new` (`2026-27`), `from` and `to` or `near` (`{lift, end}`), `len` (MTA's). Nothing else, never coordinates. When a real line arrives the run moves to `pistes[]` (with a source) and its item's `map` becomes `line`; the draw-in plays once per run per phone.
- On `pistes[]`: `snow: true` (snowmaking, static), night is the existing `lit`. Live status of a new run stays hidden until `/api/status` maps its name.

## Live location (architect M-14 and M-15 in `docs/ARCHITECTURE.md`, 15.12.2026)

`live-share.json`, written by `node tools/liveshare/test.js --write` from `tools/liveshare/rules.js`; `node tools/liveshare/test.js` checks it is current. The server enforces the rules (`server/supabase/migrations/20261215120000_live_share.sql`) and proves `visibility`, `writes` and `consent` on the real database (`server/tests/live.test.ts`). Each app proves `points` and `states` on its own code; it never decides visibility, it draws what the server returned.

**The consent card (round 3, 17.12.2026):** `cards` says which groups the one card lists (every due group, each checked when it opens; a group is due when my share was read and is missing or ended, its trip has not ended, and no phone mark stands), and `card_runs` replays sequences: the press (a consent per checked group, a phone mark per unchecked one), "not now" (a phone mark per listed group, nothing to the server: there is no server decline), a group joined later, time passing. A mark stands until a consent of mine there ends after it (the next trip), so a group left out at a press is never shown checked on a later card. Each app proves both on its own code (Android `LiveCardTest`).

- `visibility`: the users whose points the server returns to `viewer`. My own point always; another member's when, in one group, both of us have an active share (not `paused`, `ends_in_s` > 0), neither blocked the other (`blocks`, either way), and `age_s` < 600. A share exists only for a member (a removed member has none). A newcomer is a dot only after their own yes.
- `share_states`: my share as an app shows it: `active`, `paused`, or `consent_ended` (also when the 60-day cap ended it before a distant trip, `trip_ends_in_days`): then the group's card again. Visibility cases with `trip_ends_in_days` set the group's end date ahead.
- `states`: how an app draws a returned point by its age (server time): up to 60 s `live`, then `last_seen` with whole minutes (at least 1).
- `points`: what the phone sends. Degrees times 10,000 rounded to the nearest (`lat_e4`, `lon_e4`); accuracy rounded up to 10 m, at least 10; worse than 200 m or outside `box`: nothing is sent (`poor_accuracy`, `outside_area`).
- `writes`: the server's answer to a direct write of my own row: `not_sharing`, `outside_area`, `rate_limited` (under 5 s since my last write), `invalid_input` (accuracy over 200), else `ok`.
- `consent`: when a yes ends (server only; apps just show `consent_until`): the day after `ends_on` at 00:00 UTC, else 30 days; never more than 60 days; a trip that already ended is `trip_ended`.

## Ski-day upload (server/CONTRACT.md, "Ski-day recordings upload")

`dayrec-upload.json`, written by `node tools/dayrecupload/test.js --write` from `tools/dayrecupload/rules.js`. Each app runs every case on its own code. The first rule that applies wins:

1. `sent` (uploaded, or the server answered `too_big`): `done`.
2. Not `finished` (being recorded now): `skip_active`.
3. `before_version` (recorded before the first version with the upload): `skip_old`, forever.
4. `flag` not `on`: `skip_off`. There is no flag to read: `on` means `dayrec_upload_begin` has not answered `off` in this run, `off` that it did, `unreadable` that it got no readable answer. Try again at the next app open.
5. `network` `none`: `wait_conn`.
6. Not `wifi` and `kb` over 1536: `wait_wifi`.
7. Else `upload`: call `dayrec_upload_begin`.

`attempts` never changes the decision; it only spaces the tries.

## A descent that only a hole shows (`dayrec-gap.json`)

Owner: the Android builder of the analysis. Written by `python3 tools/dayrec/gap.py --write`; the rule is step 11 of `tools/dayrec/README.md`, its three numbers are `hole` in `dayrec-params.json` (the architect's). All cases are synthetic. `log` is a raw day file (join the strings with a new line), `expected` the final result with the step on, compared by `tools/dayrec/compare.py` plus `gap` and `gap_parts` on each segment. The same test must also run every case of `dayrec-cases.json` with the step on and off and get the same result.

## Outside Gudauri no record is set (`dayrec-moments-away.json`)

The moments' history over a few recordings in a row, one of them with no reading in Gudauri (`inside`: false): its `best` stays as it was, so the next day in Gudauri still has its "new record". The rule and the reference are in the head of `tools/dayrec/awaymoments.py`, which writes it (`--write`). The other `dayrec-moments*.json` files are unchanged by it.

## Ski-day summary (`dayrec-summary.json`)

The `summary` of `dayrec_day_put` from the analysis result and the stop reason: `days` (start and time zone to the `day` date) and `cases` (`result`, `end`, and `points`, `mode` when there is no result, to `summary`). `running` is a second list of the same form, for checkpoints (`end` `running`, 24.12.2026): apart from `cases` so a client without checkpoints stays green; a client that sends them runs both. `disclosure` (25.12.2026) is when a recording may be sent at all: `accepted` (the recording card's acceptance on this phone, `version` and `at`, or null), the card's `version` in force and the recording's `start`, to `disclosure`, the top-level value of `dayrec_day_put`, or null: it stays on the phone, with no request and no identity made. The rules are in the head of `tools/dayrec/summary.py`, which writes the file (`--write`); `test_summary.py` checks it is current. Android (`DaySummaryTest`) and iPhone run every case and compare the parsed JSON.

## Ski-day summary shape (server/CONTRACT.md, "Ski-day day summaries")

`dayrec-day.json`, written by `node tools/dayrecday/test.js --write` from the server's allow-list `server/supabase/functions/api/dayrec_allow.mjs`. Each case is `{name, ok, summary}`: with `ok` the server takes it, otherwise `bad_shape`. An app's own summaries must be of the `ok` kind. `health.end` `running` is a checkpoint of a recording still going on. `disclosures` (25.12.2026) is a second list, `{name, ok, disclosure}`, for the param of that name beside `summary` (no key: not sent).

## My days by date (`days-by-date.json`)

Which date a recording belongs to, the card of a date and the one trip count for the list, the menu and "Me" (part A1 of `design/handoff/2026-12-24-days-by-date/README.md`). The rules, the fields and the reference are in the head of `tools/dayrec/days.py`, which writes it (`--write`); the Android session owns both. A1 hides nothing; part A2 is in `hide` (what stays in the list, the rows behind "Other recordings" and the entry's number) and in `shown` and `other` of the A1 cases: only an analysed recording without a descent in Gudauri is hidden, never one that is waiting, failed or running. `records`: the biggest day, most descents and most km are of a date. All six records are only from Gudauri (`of_descent`: the three of one descent): the stored history is only read, and what an outside recording on the phone set in it is dropped. Accepted limit: once that recording is deleted, its value cannot be told from a deleted Gudauri day's and stays. Accepted limit, the same on both phones: only records of one recording are stored, so deleting a recording of the record date takes that date's total with it (the bigger record of one recording stays). The seams and the merged screen are not here (`day-screen.json`, step B).

## The day screen of a date (`day-screen.json`)

One date's recordings read together (step B of `design/handoff/2026-12-24-days-by-date/README.md`): the numbers, the timeline's rows (time with no recording has none; a recording there with nothing to show has a row `unrec` with its reason, and a cut one its tag), the heads and the recordings that are not analysed, the chart's blocks and its x axis, the list to delete from, and the same after each delete. `alone`: the heads of the page of one recording, so what came after midnight is last there too. Grouping, dates, sums of a card and the trip count stay in `days-by-date.json`; `group` names the case the recordings are of. The rules and the fields are in the head of `tools/dayrec/dayscreen.py`, which writes it (`--write`). Owner: the Android builder of step B. All synthetic.

## Film, story and share of a date (`day-media.json`)

What a date with several recordings offers (boards DD51, DD55, DD56; architect follow-up 16): whether film, story and share are offered at all, the film's clock in whole milliseconds, and the story made from the moments saved with each recording. `saved` is the content of each `.moments.json`, written by hand. A pure function of the recordings, their results, `saved` and the `moments` section of `dayrec-params.json`. The rules and the fields are in the head of `tools/dayrec/daymedia.py`, which writes it (`--write`). Owner: the Android media builder; the iPhone reads it. All synthetic.
