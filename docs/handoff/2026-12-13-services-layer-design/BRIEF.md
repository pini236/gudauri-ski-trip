# Services on the map (toilets, ATMs, parking and more): a dedicated place that does not clutter (design only)

Date: 13.12.2026. Owner: the manager (`session_01SJ69hvPgsv988fpVSzFq8z`). Builder: one **Opus** designer, effort high, design only: boards on the canvas and a handoff. No app, site or data code. Pini (13.12.2026, Hebrew, paraphrased): toilets, ATMs and the like must be somewhere on the map, **but without confusing or crowding it: a place of their own**. He also asked about MTA's live cameras.

Read first: `CLAUDE.md` (accuracy rules, "no explanatory lines", native Hebrew), `docs/STATUS.md`, `design/handoff/2026-12-13-selection-and-food-map/README.md` (the one movable food map with chips: the pattern to reuse, do not invent a second map UI), `design/handoff/2026-12-13-whats-new/README.md` (the "new" marks and the MTA line, so the two designs agree), `docs/ARCHITECTURE.md` (food and places, map labels), `research/places.md` and `research/places/` (our own places data from our own sources). Canvas: new page `svc` in https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2 (repo `design/redesign/canvas2/`). Handoff: `design/handoff/2026-12-13-services-layer/README.md`.

## What exists (checked 13.12.2026)

- **Real positions from OSM** (open data, we already use it for runs and lifts; attribution needed, odbl): in the ski area and village there are about 10 ATMs, 9 parking lots, 7 public toilets, 5 playgrounds (kids), 5 viewpoints (one is the tandem paragliding), 4 ski rentals, 2 pharmacies, 2 fuel stations, 1 mountain rescue post, plus shops (9 convenience, 14 rental), hotels and restaurants (restaurants and cafes are already the food map). Many have no name; a name-less pin is labelled by its kind and its nearest station or street.
- **MTA's map** shows the same kinds (toilets 8, ATM 3, ticket offices 4, parking 4, rescue 112 six, viewpoints 6, dangerous areas 13, paragliding 1, kids park 1) **on a protected illustration: its positions are never used** (accuracy rule 2). MTA's list may be used only to say a kind exists.
- **MTA live cameras:** four cameras on `https://mta.ski/en/resorts/gudauri-kobi#webcams`: Soliko, Goodaura, Vitamin Gudauri, MTA Kudebi (today all four read "offline"). Link out only; no embedding without MTA's permission.

## The job

1. **Where it lives.** One dedicated entry, not on the main mountain at rest: recommend a "services" tile in the menu opening the same movable map pattern as the food screen, with chips by kind (all, toilets, ATM, parking, ski rental, pharmacy and first aid, kids, viewpoints, rescue), quiet dots outside the chip, counted clusters by the shared rule, and the nearest-to-me row. Give Pini one or two alternatives (for example a chip inside the food screen) and recommend one, with why it does not clutter.
2. **At rest the main mountain shows none of these.** Say what appears if one is chosen from the list: the same flag family as lifts, the same camera calls.
3. **Rescue and safety kinds** (mountain rescue post, 112 note, pharmacy) must look serious and be easy to find in a hurry; no decoration there.
4. **The live cameras:** one row "live cameras" that opens MTA's page in the browser (the "based on MTA" style line of the new-this-season design), with the honest state when MTA shows them offline; no stream inside the app.
5. **Attribution:** one quiet line "map data from OpenStreetMap" in the services screen only.
6. **Strings** he, en, ru, ka (ru and ka marked for the content check), plain native Hebrew, short, no explanatory lines. Accessibility and reduced motion as in the other designs. Cost of every effect, with a cheap fallback for the picture stage.
7. **Data proposal for the architect** (not a decision): a file `site/data/services.json` built by a tool from OSM (kind, name if any, position, nearest station, osm id, version, date), refreshed like the other site data; which kinds, how often, what happens to a pin that OSM later removes.

## Output and end

Canvas page `svc`, boards for the entry, the screen with chips and clusters at the village and on the mountain, the rescue state, the cameras row, dark and light, Hebrew and English; a handoff README with states, strings, motion, cost, the data proposal, **two or three questions for Pini with a recommendation each**. Update `docs/STATUS.md` (a log line of at most three lines), branch `claude/services-layer-design`, push; the manager merges and shows Pini. At the end at most ten lines to the manager. Stop at about 200K tokens. Everything in English except product text. No code, no posting, no spending.
