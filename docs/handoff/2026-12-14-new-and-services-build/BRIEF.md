# New this season, useful places and live cameras: build (Android first, then iPhone)

Date: 14.12.2026 (night). Owner: the manager (`session_01SJ69hvPgsv988fpVSzFq8z`). Models: Opus only (Pini: Fable credits are gone).

## Authority (Pini, 13.12.2026, about 01:00 Israel)

Pini approved every design on the canvas, page `new` (WN00 to WN19) and page `svc` (SC00 to SC13), https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, repo copy `design/redesign/canvas2/project/`, **except three things that an Opus designer (D3, `session_017QrNw9idbecGuSFyywj762`) is redoing now:**

1. the approximate line of a new run is drawn as beads: he wants a continuous line that looks different from a measured one;
2. the new lifts are drawn the same way: same verdict;
3. the flag mark for "new" and where it sits.

D3 sends the manager a spec in about 30 minutes; the manager forwards it to you. **Build everything else now. Put the line look and the mark into ONE style file with named constants (for example `WhatsNewStyle.kt`) so the spec is a small edit.** Until the spec arrives, a plain continuous line in the run's colour at 60 percent opacity and a plain round pin are acceptable placeholders; nothing ships with a placeholder.

Approved by approving the boards (the manager's recommendations on `WN00` and `SC00`): "new" count only for MTA-announced items; the insurance line "ביטוח בכניסה לגאורגיה: 30,000 ₾, חובה" on the before-you-go card; Kobi 3 and Kobi 2 shown with the approximate label despite low confidence; cameras as a chip that opens a mode (not four marks at rest); our mountain picture inside each camera thumbnail; every ordinary service in ink and help in red.

## Order and goal

Android first. **Pini wants to wake up to an Android version with everything: the map fixes (A1 to A3, fix 1, and fix 2 for the drag drift, which is in measurement on `claude/launch-fix2-drag`), plus this feature.** As soon as Android is merged and green, the manager starts the iPhone builders (Pini: do not wait for him). So keep logic pure and fixture-driven: the iPhone port reads the same data files, strings and fixtures.

Target: a merge-ready, green branch in about five hours; merge what is green and complete in pieces rather than everything at the end. A half-built screen is never merged.

## Rules that bind (read them)

- `CLAUDE.md`, `docs/STATUS.md`, `docs/ARCHITECTURE.md` (the verdicts of 13.12.2026 on what is new, the map-data gate, selection and the food map, and the new verdict on approximate routes and services that the manager forwards), `docs/handoff/2026-12-13-whats-new-build/PLAN.md` (the architect's rules from round 1, still binding except where this brief changes them), `design/handoff/2026-12-13-whats-new-2/README.md` (the design and strings; its newest "Round 4" section wins), `design/handoff/2026-12-13-services-layer/README.md` and `design/handoff/2026-12-13-services-layer-2/README.md` ("Round 3" wins; the data proposal and the strings), `research/new-runs/approx/README.md` and `approx-routes.json`.
- **Accuracy, decision 110 (the narrow exception, nothing else changes):** approximate routes are our own coarse geometry, routed on our terrain model, never traced from MTA's picture, never presented as measured, replaced when a real line arrives. No MTA image or pixel coordinate is stored anywhere. They live ONLY in a new file (`site/data/new-routes.json`), never in `runs-and-lifts.json`, each with `approximate: true`, `confidence`, `mtaLenM`, a source note and the rule 4 check result (`tools/newruns/checks.py`). Cards of approximate routes show ONLY the MTA length (3.0, 3.0, 2.3, none for New Goodaura 3); descent, slope and profile say they come with the season opening. No computed number anywhere.
- Khada and the old Snow Park chair stay drawn (Pini). The Snow Park T-bar is only a tag on the old chair line, never a second line.
- The data gate (`tools/check-map-data.py`) must keep forbidding any line for a new run in every other file; extend it to allow lines only in `new-routes.json` with the fields above, and test it. **The architect's verdict on this exact change arrives by message. Do not merge data files or the gate change before it.**
- Models and cost: do not use Fable. No research agents; code searches go to a cheap model or grep.
- Strings: new text first in `i18n/strings.json` (he, en; ru and ka written and marked for the content check), `python3 tools/build-site-strings.py` and `python3 i18n/check.py` must pass, no duplicate keys (a duplicate broke org.json once). Product text: native short Hebrew, no explanatory lines.
- Tests: unit tests in the same commit; the Android build and unit tests run on GitHub (`android`), screenshots of the new screens through an `android-qa` scenario (add scenes, look at each one yourself and compare it with its board). The cloud cannot compile Android: CI is the compiler. Commit small and push often.
- Not touched: games, the Stage interface (use the existing calls), the food map except through the shared pin family, the live server, the site deploy, any store. `site/data` and the server change only by the manager's deploy on Pini's word. Cameras status through `/api/status` is NOT part of this: the cameras show "4 מצלמות של MTA" with no live state until a server reading exists.
- Every new capability adds a row to `docs/PARITY.md` in the same commit (Android done, iPhone gap with the owner "next").
- STATUS: the manager registered your row. At the end add one log line of at most three lines to `docs/STATUS.md`. Report to the manager in at most ten lines. Unverified things are written as unverified (not on a phone, frame cost not measured). Stop at about 200K tokens and say so.
- Branches only: the manager merges to `main`. Merge `main` into your branch before the last push.

## A-W (Android): "new this season" and the approximate routes

Branch `claude/whats-new-android-2`. You also own the data for it:

- Data: `site/data/whats-new.json` (the items, each with id, kind run or lift or night or snow or service-info, `announced` true or false, the MTA source line, the strings keys; the count of the mark is only the announced ones), `site/data/new-routes.json` from `research/new-runs/approx/approx-routes.json` (copy the geometry and the checks, add `approximate`, `confidence`, `mtaLenM`, `replacedBy: null`), the gate change and its tests, the fixture it needs, and the copy into the Android assets by the existing app data build step (`tools/build-app-data.py`). Push the schema and the strings within the first hour so the iPhone port and A-S can read them.
- App: the reader and refresh of the files through the existing site-data refresh; the mark (D3's spec); the list on the run shelf as a lens "new this season" (six announced items) and the lens of night runs and snow guns; the approximate route layer on BOTH stages (picture stage and live model) with the style file; the run card for an approximate run (full run card, only the MTA length, "available at the opening" for the rest, the "based on MTA's map" line with its quiet sheet and link `https://mta.ski/en/resorts/gudauri-kobi/maps`); the lift card for the new lifts; the Kobi side (Kobi 3 and Kobi 2 on the Kobi face with the same move as other Kobi runs); the menu tile with the count; the tile on the pre-season sheet; the before-you-go card (opening 20.12, the one-day price from the site's price file only, Fast Track, the insurance line, cameras row); the one-time discovery moment after the update; qa scenes for each.
- The shelf must accept runs that have an approximate line (it frames and lights them like any run) and show the approximate look when selected.

## A-S (Android): useful places and live cameras

Branch `claude/services-android`. Data: `site/data/services.json` built by a new `tools/build-services.py` from OSM (the design's source file is `design/redesign/assets/sc/osm-services.json`; keep the ODbL attribution line; never use MTA's map positions), the kind mapping from OSM tags, the grouping rule (reuse the food map's 30 px rule and `tools/fixtures/food-clusters.json`; write `tools/fixtures/services-groups.json` only if the rule differs), and a `cams` list: four MTA cameras with names, the anchor place and the "about here" wording; no positions are claimed. `places.json` keeps food and cafe; the station sheet keeps working (the architect decides whether it also reads `services.json`; until the verdict leave it alone).

App: the two menu tiles (`מקומות שימושיים`, `מצלמות חיות`) added next to A-W's tile (agree the layout by reading each other's branch; A-W owns the menu file, A-S adds its two entries in small hunks); the places screen on the food map pattern (chips with counts, help chip in red, rows with distance, the 112 row that only opens the dialler), place card (directions, share, OSM facts only), kind chips, quiet dots, clusters; the cameras chip on the mountain's top row and the cameras mode (four camera pins in a dashed "about here" ring, thumbnails with our own mountain picture, the states no-reading and none-live and some-live as in the boards, the link to `https://mta.ski/en/resorts/gudauri-kobi#webcams`); OSM attribution on the places screen; qa scenes for each state.

## iPhone (starts when Android is merged and green; the manager opens it)

The same two scopes in Swift, logic in `GudiCore` with tests over the same fixtures and the same data files; `ios.yml` is the compiler. **Nothing goes to Apple without Pini**; a TestFlight build needs the full `ios.yml shots=all` run on the same code first (`tools/check-ios-same-code.sh`) and Pini's word.
