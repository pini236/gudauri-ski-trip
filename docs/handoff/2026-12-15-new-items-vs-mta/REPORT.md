# The six new items against MTA's official map: report (15.12.2026)

Checker: `session_017QrNw8coLL1mWFXrYXT2dB` (Opus). Branch `claude/new-items-vs-mta` (two data commits, not merged).
No MTA image, crop or pixel coordinate is in this file, the repo or any artifact. All MTA work stayed in the session's scratchpad.

## Bottom line

| Item | MTA vs our data | Verdict |
|---|---|---|
| Tatra 3 | mean 57 m, start 1 m, middle 15 m, end 141 m from MTA's line; local check on Tatra 2 (not a control) mean 126 m | **consistent** |
| Kobi 3 | inset fit unusable (2 lifts); relationally: 0.6 of the way from the gondola to Kobi in both; leaves Kobi at 0.30 (ours 0.25) and rejoins at 0.79 (ours 0.89) of Kobi's length | **consistent** (inside the ±150 m stated) |
| T-bar Tatra | bottom 38 m, top 111 m, middle 58 m (MTA's 41 m west, 42 m north) | **consistent** (±150 m) |
| T-bar Snow Park | on our old Snow Park chair line (3 m) | **same place** |
| Covered carpet | MTA's middle is 118 m east and 234 m north of ours (262 m), between our Firni gondola and our Snow Park line; there the rise is 53 m, MTA's catalogue says 50 m (ours had 27 m) | **differs: moved on the branch** |
| Night lighting | MTA lights **New Goodaura 3** (new) and Pirveli (old). Our ref `New Goodaura` is MTA's **New Goodaura 1** (mean 17 m), 210 m (max 368 m) from the lit line | **wrong run: proposal, Pini/manager decide** |
| Snowmaking | MTA marks 7 trails: Goodaura 1, Goodaura 2, Kikilo 2, New Goodaura 1, New Goodaura 3, Pirveli, Soliko 1. Ours lights Soliko 1, Soliko 2, Kikilo 1, Kikilo 2 | **Soliko 2 not marked: removed on the branch; the rest is a proposal** |

## How it was measured

- MTA's maps page (`mta.ski/en/resorts/gudauri-kobi/maps`) carries every map object as a named vector line over its painting, with night-skiing and snowmaking flags per trail. These were read in the scratchpad only.
- **Registration**: a thin-plate warp from the picture to our ground (site metres), controlled by 10 lift lines (Shino, Goodaura, Soliko, Kikilo, Kudebi, Sadzele, New Goodaura, Pirveli, Snow Park, Firni), each sampled at 6 points, plus our Tatra 1, Goodaura 1 and Soliko 1 for the slope between the lifts. **Leave-one-whole-lift-out error: median 95 m, 75th percentile 154 m, max 405 m** (Firni top); 12 to 90 m inside the hub and village area. A plain 11-parameter camera fit (as in `research/new-runs/approx/README.md`) gave a leave-one-out median of 184 m: the painting is not metric, so the warp was used.
- The Kobi inset has only the Kobi and Truso gondolas: three control choices disagreed by hundreds of metres, so Kobi 3 was judged relationally (positions between neighbouring lines), not in metres.
- Offsets are the distance from points of our line (start, quarter, middle, three quarters, end) to MTA's line mapped onto our ground.

## Per item

**Tatra 3.** Our line vs MTA's: start 1, q1 55, middle 15, q3 55, end 141 m (mean 57). The check line (our Tatra 2, not a control) is 126 m mean from MTA's. In the upper third MTA draws Tatra 3 nearer Tatra 2 (0.7 of the way from Tatra 1 to Tatra 2 in the picture, ours 0.45: about 70 m); lower down both are 0.37 to 0.5. MTA's Tatra 3 ends about 50 m east of the Shino bottom; ours ends at it. No change.

**Kobi 3.** Lateral position between the gondola (0) and Kobi (1) at 8 rows: MTA 0.47 to 0.70, ours 0.43 to 0.62 in the middle. Branch and rejoin as above. MTA's Kobi 2 lies outside Kobi (1.1 to 1.6), as the approx README read. Kobi 3's length check still fails (ours 2,328 m, MTA 3,000 m): unchanged. No change.

**T-bars.** Tatra: inside its ±150 m. Snow Park: MTA's `SNOW PARK` is a drag lift on the old chair line (MTA has no separate Snow Park chair and no Khada on the map). No change.

**Covered carpet (changed).** MTA's `No Name` magic carpet north of the hub, mapped to our ground: bottom 242 m and top 621 m from the hub (picture length 381 m, against MTA's 200 m, so the painting stretches it). Ours was 80 to 280 m from the hub. New line (commit `a5ebdca`): 200 m, bearing 23 degrees, centred 143 m east and 407 m north of the hub (the mapped middle), rise 29 m on our terrain, 184 m from the Firni line and 295 m from the Snow Park line. `research/new-runs/approx/build_approx.py` holds only these ground offsets; `site/data/new-routes.json` rev 3.

**Night lighting (proposal, not changed).** MTA flags night skiing on two trails: New Goodaura 3 and Pirveli (Pirveli was already lit in OSM, so not new). MTA's New Goodaura 3 runs along the New Goodaura chair (38 m mean from the chair line), from its top to the village. Our ref `New Goodaura` goes from the Kikilo bottom west to the middle of the chair: it is MTA's New Goodaura 1 (17 m mean; the Android app already titles it `New Goodaura 1`, `RunFactsTest`). Both apps draw the glow across the chair (Android tour shot 58, iPhone `wn-tour-4` and `wn-livetour-4`): this matches Pini's "night lighting not in place". Options:
1. refs `['Goodaura 2']`: the nearest real run (70 % of MTA's lit line within 60 m, 75 % within 100 m). Data only, but the night card prints the ref as its name, so the card would read `Goodaura 2`, a name that matches neither MTA (`New Goodaura 3`) nor the news (`New Goodaura slope`).
2. Publish the research route `new-goodaura-3` (13 m mean from MTA's lit line) as a lit approximate route. The apps already have `nightRoutes()` for lit routes, but `tools/build-new-routes.py` excludes it on purpose (Pini 14.12: "not proven new"), and the route would need `lit` and a check of how the apps draw it: manager and Pini's call.
3. Leave it (the wrong place, the right name).
Either change breaks two Android unit tests that assert `['New Goodaura']` (`WhatsNewTest.nightAndSnowLenses`, `WnRulesTest.nightLensIsOnlyNewGoodaura`).

**Snowmaking (Soliko 2 removed; the rest is a proposal).** MTA's map flags 7 trails (the item says 7 runs). In our keys: Soliko 1 (10 m), Goodaura 1 (25 m), Goodaura 2 (66 m), Pirveli (15 m), New Goodaura 1 = our `New Goodaura`, New Goodaura 3 = nearest our `Goodaura 2`, and MTA's one snowmaking Kikilo line, `Kikilo 2`, which by its ends (22 and 25 m) is our `Kikilo 1`, while its body lies nearer our `Kikilo 2` (123 vs 200 m): it overlaps parts of both of ours, so both stay. MTA's news names new snowmaking only on Soliko and Kikilo, and the map does not split new from old, so the branch only drops `Soliko 2` (flagged by neither; commit `2cb96f0`, whats-new rev 3). Option for Pini: light all seven (adds Goodaura 1, Goodaura 2, New Goodaura, Pirveli), which matches the map but would show "7.5 km new" over trails that may have had snowmaking before.
The branch change breaks Android `WnRulesTest.snowLensIsTheFourRuns` (asserts the old four); iOS tests still pass (they assert a superset of Soliko 1 and Kikilo 2).

## The apps (Android `android-qa` run 49405335635 shots 54 to 61, iPhone `ios.yml` run 49407164831 `wn-tour-*`, `wn-livetour-*`)

- Both apps draw the same data in the same places relative to their neighbours: Tatra 3 west of the other Tatra lines near the top, the night glow across the New Goodaura chair, the Snow Park T-bar as a tag on the old chair.
- Differences are framing, not placement: Android's stop 3 shows only the top of Tatra 3 near the hub (the line runs off the screen), iPhone frames all of it; at stop 4 Android's glow crosses the chair line, iPhone's ends next to it (our run ends 25 m west of the chair, so both are within that). Framing belongs to the tour sessions.
- So "not in place" on the phone has two causes in data: the night lighting is on the wrong run (above), and the carpet was about 250 m low (fixed on the branch). Tatra 3, Kobi 3 and the T-bars agree with MTA within the registration error.

## What the branch changes in the apps

`site/data/new-routes.json` (carpet line, rev 3) and `site/data/whats-new.json` (snow refs, rev 3) are bundled at build time (`tools/build-app-data.py`, `tools/build-ios-data.py`): both apps need a rebuild. Checks run on the branch: `tools/check-map-data.py` 0 errors, `tools/build-new-routes.py --check`, `tools/test_check_map_data.py` (37 pass), `tools/newruns/test_newruns.py`, `check-labels`, `check-season`. Before merging the snow commit an app owner must update `WnRulesTest.snowLensIsTheFourRuns` (Android).

## Not checked

- On a phone or device; the Android and iPhone shots are the 14.12 CI runs (before this branch).
- Tour framing numbers (owned by the iPhone parity session `session_017QrNw8PiYL79hqGvmcgVmP` and the Android tour sessions).
- Which snowmaking is new this season (MTA's map flags all snowmaking).

## Final state after the manager's decisions (15.12.2026)

- Merged scope (step 1): the carpet move (`a5ebdca`) and snow without `Soliko 2` (`2cb96f0`, refs Soliko 1, Kikilo 1, Kikilo 2), with Android `WnRulesTest.snowLensIsTheFourRuns` now expecting the three (`cb27b78`). The manager rejected lighting all seven (MTA's news names new snowmaking only on Soliko and Kikilo) and rejected night refs `Goodaura 2` (it would claim a run is lit that MTA does not light); that commit was reverted (`dbdb2a1`). Night stays `New Goodaura` for now.
- Final offsets after step 1: carpet middle 8 m from MTA's (ends about 90 m: the painting draws it 381 m long against MTA's 200 m). Others unchanged (table above).

## Step 2: a lit-only approximate route for the night glow, evaluated in code, NOT done

Publishing the research route `new-goodaura-3` (13 m mean from MTA's lit line) with `lit: true` would NOT give a lamp glow along it on either app without app code. It would instead draw it as a new approximate run:
- **Every drawable route is drawn, tapped, starred and framed as a new item.** Android `redesign/WnLayer.kt:78` (`WnLines.lines = d.drawableRoutes()...`, comment: "an approximate line is drawn, tapped, marked and framed") and `whatsnew/WhatsNew.kt:69` (`drawable = replacedBy == null && g.size >= 2`); iPhone `Gudi/WhatsNew/WnLayer.swift:50` (`lines = ... d.drawableRoutes()`) and the marks at `WnLayer.swift:70-83`. So the map would show a hollow blue "New Goodaura 3" line with a "new" star at rest, and a tap would open a card for it (`WnLines.hitAt` falls back to the route id when no item owns it, `WnLayer.kt:79`).
- **The night stop's lamps read piste keys only.** Android `redesign/LiveShelf.kt:415` sets `WnTour.fxRefs = item.refs`, and `WnLayer.kt:369-390` (`drawLamps`) looks each key up in `scene.draped` (pistes); iPhone `WnLayer.swift:56-66` builds `refLines` from `pistes` for the night and snow items' `refs`. A route id there finds no line: no glow.
- **The night lens** lists lit routes only through an item that owns them (`WnRules.kt:47` Android, `WnRules.swift:67` iPhone: `d.itemForRoute(r.id)`), and `itemForRoute` accepts only RUN and LIFT items (`WhatsNew.kt:80`). So the route would not appear in the night lens either, unless a seventh item owned it, which Pini decided against on 14.12.
- **The night card** prints `item.refs.first` as its name (Android `WnCards.kt:141`, iPhone `WnTour.nightSlope`, `WnTour.swift:205`).

What it would take: app code on both platforms, for example a route flag such as `litOnly` that keeps a route out of `drawableRoutes()` and lets the lamps and the night stop's framing read a route's points next to `scene.draped`; and a card name that is not a piste key. That is the manager's and Pini's call (and the architect's, rule 11: more than one platform).

## Night glow data: `litLines` (branch `claude/night-litlines-data`, 15.12.2026)

Architect GO with five conditions (`docs/handoff/2026-12-15-night-litlines/BRIEF.md`). The data part:
- `site/data/new-routes.json` rev 4: new top-level `litLines[]` with one entry, `new-goodaura-3` (`name` New Goodaura 3, `approximate`, `conf` medium, `uncertaintyM` 70, `use: ["light"]`, `src`, rule 4 `check`, 30 points). It is our own research route on our terrain, 13 m mean from MTA's lit line; never traced, nothing of MTA stored. It is not in `routes[]`, so builds that predate the change never draw it.
- `site/data/whats-new.json` rev 4: the night item adds `litLines: ["new-goodaura-3"]` and `place: "New Goodaura 3"`; `refs: ["New Goodaura"]` stays as the fallback.
- `tools/build-new-routes.py` writes `litLines` from `research/new-runs/approx/approx-routes.json` (`LIT_LINES`).
- `tools/check-map-data.py` fails if: a lit line appears in any item's `routes`, `ref` or `refs`; a `routes[]` entry carries `use` or shares an id with a lit line; a lit line's `use` is not exactly `["light"]`; it carries other fields (no length); it fails rule 4 or its recorded check; `litLines` is on a non-night item, names an unknown id, or comes without `place` or `refs`; `place` comes without `litLines`; a lit line is lit by no item. Tests: `tools/test_check_map_data.py`, class `LitLines` (45 tests pass).
- `tools/fixtures/approx-routes-use.json`: new `litCases` (only `light` allowed; draw, tap, mark, frame on its own, new_lens, mta_length, run_facts, share_line, dayrec, film, profile and the rest denied). Kept apart from `cases` because both apps already test every `cases` entry against their route gate; the builders add a lit-line gate tested against `litCases`.
- Readers today: both apps parse loosely (Android `JSONObject`, iPhone `JSONSerialization`), so the unknown keys are ignored and today's behaviour stays (glow on `New Goodaura`) until the app builders land.
