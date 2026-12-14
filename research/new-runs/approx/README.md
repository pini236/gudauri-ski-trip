# Approximate routes for the 2026/27 runs and lifts

**These are approximate routes, not measured lines.** Pini approved them on 13.12.2026 ("look at the maps where we found all the new information, even if it is only a picture, understand how and where each thing is, and draw by that where you have no exact information"). The app must show them with a visibly different "approximate route" look, and each one is replaced by a measured line (a GPS recording or OSM) as soon as one exists (`tools/newruns/gpx_candidate.py`). Nothing here is in `site/data`.

Files: `approx-routes.json` (schema below, `[lat, lon]`), `approx-routes.geojson` (the same, `[lon, lat]`), `preview-<id>.png` per route and `overview.png` (all routes over our runs and lifts). Every picture is drawn from our own data only (`site/data/terrain.json` hillshade and 50 m contours, `site/data/runs-and-lifts.json`). Rebuild with `python3 research/new-runs/approx/build_approx.py --png` (numpy; matplotlib for the pictures).

## What was relaxed, and what was not

Accuracy rule 2 was relaxed only this far: MTA's map viewer (`mta.ski/en/resorts/gudauri-kobi`, filtered one name at a time) and Pini's two PDF exports and screenshots were **looked at** to understand where each new item lies: which side of which known run, between which lines, near which station, rough shape. Nothing was traced: no MTA picture, pixel coordinate or label is in the repo, and `build_approx.py` holds only ground offsets in metres from our own lines and stations. The final path of every run is chosen on our terrain model.

## Method

1. **Registering the picture to the ground.** MTA's main view is an oblique painted panorama looking north from above the village; the Kobi side is a small inset looking south from the Kobi valley. A camera fit (11-parameter projective, heights from our elevation model) on 15 lift stations gave leave-one-out errors of 45 to 290 m (median about 160 m) on the main view, with whole areas shifted by about 300 m: the painting is not metric. So the picture was used **relationally**: each new line is read against our lines next to it, and only offsets of a few hundred metres are taken from the picture scale. Control points (ground names and our coordinates, `[lat, lon]`):

   | Control point | Our coordinates |
   |---|---|
   | Shino bottom station (Tatra 1 and 2 end) | 42.47358, 44.48286 |
   | Hub: Shino top, Goodaura top, Firni bottom | 42.49278, 44.49412 |
   | Firni top (Kobi Pass), Kobi gondola top | 42.51116, 44.49270 |
   | Kobi gondola bottom | 42.53174, 44.49322 |
   | Soliko bottom / top | 42.47110, 44.48772 / 42.48971, 44.49897 |
   | Kikilo bottom / top | 42.48077, 44.50222 / 42.49236, 44.50342 |
   | Kudebi bottom / top | 42.48965, 44.49589 / 42.49704, 44.50749 |
   | Sadzele bottom / top | 42.49666, 44.49882 / 42.50899, 44.50321 |
   | Pirveli top / bottom | 42.47086, 44.48735 / 42.46213, 44.48514 |
   | Goodaura gondola bottom, New Goodaura chair bottom | 42.47115, 44.49219 |
   | New Goodaura chair top | 42.48169, 44.49808 |
   | Snow Park chair bottom / top | 42.49183, 44.49461 / 42.49707, 44.50197 |

2. **Reading the corridor** of each new item from the picture, against our neighbouring lines (per route below).
3. **Choosing the path on our terrain**: the corridor gives a guide line; dynamic programming lets each point move sideways (up to 60 to 80 m) so the line descends continuously, stays smooth and close to the guide. The parts a new run shares with an existing run are copied from our line exactly. Then Chaikin smoothing and even resampling (at most 40 vertices: 43 to 70 m apart for runs; lifts are straight two-point lines).
4. **Checks** with `tools/newruns/checks.py` (rule 4): accumulated counter-climb against `terrain.json` (limit about 10 m), both ends within 200 m of a lift station or 60 m of a run, length within 15 % of MTA's published figure. Results are in each route's `checks`.
5. **Honest uncertainty and confidence** per route: `medium` or `low`, never `high`.

## Routes

| id | Length | MTA | Counter-climb | Ends | Length check | Uncertainty | Confidence |
|---|---|---|---|---|---|---|---|
| `tatra-3` | 2,714 m | 3,000 m | 0 m | hub, Shino bottom | -9.5 %, pass | +-80 m | medium |
| `kobi-2` | 2,384 m | 2,345 m | 2.4 m | Kobi top, Kobi bottom | +1.7 %, pass | +-150 m | low |
| `kobi-3` | 2,328 m | 3,000 m | 1.8 m | Kobi top, Kobi bottom | **-22 %, fail** | +-150 m | low |
| `new-goodaura-3` | 1,253 m | none published | 0 m | New Goodaura top, its bottom | n/a | +-70 m | medium |
| `tbar-tatra` (lift) | 600 m | 600 m (catalogue) | n/a | n/a | by construction | +-150 m | low |
| `tbar-snowpark` (lift) | 840 m | 800 m | n/a | n/a | +5 %, pass | +-60 m | medium |
| `carpet-covered` (lift) | 200 m | 200 m | n/a | n/a | by construction | +-100 m | low |

**Tatra 3.** In the viewer the three Tatra lines start together at the hub and end together at the Shino bottom; the middle one is Tatra 3. Its west-east position in the middle of the slope is about 0.4 of the way from Tatra 1 to Tatra 2 (checked at several heights; Pini's 20:35 screenshot shows the same), and the three lines close up just above the bottom. Built as: our Tatra 1 from the hub to where our Tatra 1 and 2 part (411 m, exact), then 0.4 of the gap between our Tatra 1 and 2 (reached over the first 15 % of the split part), then our shared bottom from the junction to the Shino bottom (812 m, exact). Could not read: whether it leaves the shared top a little earlier or later than our Tatra 2 does (+-100 m along the top), and the exact line in the last 300 m before the junction.

**Kobi 2 and Kobi 3 (and whether our `Kobi` is Kobi 2).** Read from the small Kobi inset only (looking south from the Kobi valley, so picture-left is east). The inset draws three separate lines: `Kobi` from the top station, close to the gondola at first and swinging east in the middle, to the bottom station; `Kobi 2` and `Kobi 3` both leave `Kobi` about a quarter of the way down and rejoin it a little above the bottom. In the middle Kobi 3 lies between the gondola and Kobi, and Kobi 2 swings farthest east (roughly 280 m east of the gondola at most). **Decision: our existing piste `Kobi` is MTA's `Kobi`, not `Kobi 2`.** Its shape matches MTA's `Kobi` (close to the gondola at the top, farthest east about two thirds of the way down), and the inset shows `Kobi 2` as a different line. The 1 % length match (ours 2,371 m, MTA's Kobi 2 2,345 m) is therefore most likely chance; MTA's 3,208 m for `Kobi` does not fit our line, which may mean MTA measures `Kobi` along the service road (OSM track 1453864134, 3,241 m), but the inset cannot show that. Both new runs are drawn from the top station to the bottom station: our Kobi line to its existing branch point at 42.51555, 44.49335 (499 m, exact), the variant on our terrain, then our Kobi again to the bottom station (173 and 219 m). The lateral scale of the inset was set from our Kobi's own east swing (about 4 m per inset pixel), so every offset is +-100 to 150 m. **Kobi 3 fails the length check**: the corridor the picture shows gives about 2,330 m, against MTA's 3,000 m; either MTA's figure includes something the inset does not show, or the run winds more than the inset can show. The OSM service track (west of the gondola in its lower half) does not match Kobi 3's side in the inset, so it was not used. Could not read: the exact branch point (picture says a quarter to a third of the way down; we used our existing branch at 0.21), how far east each swings (+-150 m), the exact rejoin points.

**New Goodaura 3.** The viewer draws it night-lit and with snowmaking along the New Goodaura chair, from the chair's top to the village by the Goodaura gondola base. West of the chair in the upper and middle part (up to about 65 m), crossing to its east side in the last 200 m. Built from those offsets on our terrain. It is close to our `Goodaura 2` near the bottom (36 % of it is more than 30 m from any existing run). Could not read: the exact side in the lowest 150 m (the line and the chair overlap at the picture's scale). No MTA length is published.

**T-bar near Tatra (`tbar-tatra`).** MTA's map draws a `No Name` drag lift along the green area just north of the shared top of Tatra 1 and 2, its bottom station (icon) at the west end and its top near the hub; MTA's catalogue has a `Tatra` drag lift of 600 m (identity inferred in the research report, section 3). Drawn straight, 600 m, 40 m north of our Tatra 1 top, top 130 m west of the hub. Our terrain gives 79 m of rise, the catalogue 139 m: the bottom may lie lower to the west. Could not read: the exact ends (+-150 m).

**T-bar Snow Park (`tbar-snowpark`).** MTA lists `SNOW PARK` as a drag lift and draws it on the same line as our old Snow Park chair, so the approximate line is that line (840 m; catalogue 800 m). Pini's rule keeps the old chair as it is until its removal is seen; this entry only records that the new T-bar uses the same line. If the app shows it, it should not draw a second line on top of the chair.

**Covered carpet (`carpet-covered`).** MTA's `No Name` magic carpet sits on the green beginner area just north of the hub, short, rising to the north-north-east; 200 m per MTA's news and catalogue. Drawn straight from 80 m north of the hub (27 m of rise on our terrain; the catalogue says 50 m). It could equally be shown as a zone of about 100 m around the line.

Not drawn: Alpina drag lift and Bombora drag lift (on MTA's map, but not new this season); Khada and the old Snow Park chair stay on our map as they are (Pini's decision).

## Schema

```
{"schema":1,"kind":"approx","note":"...","generated":"2026-12-13","routes":[
 {"id","name","color" (runs only),"kind":"run|lift","line":[[lat,lon],...] (runs top to bottom, lifts bottom to top),
  "lenM","mtaLenM","topM","bottomM","uncertaintyM","confidence":"low|medium","start","end",
  "checks":{"counterClimbM","endsOk","lenWithin15pct", ...},"method","notes",
  "sharedTopM","sharedBottomM" (metres copied exactly from our existing line at each end, where used)}]}
```

## What replaces this

A GPS recording of each run after the opening on 20.12.2026 (`tools/newruns/gpx_candidate.py`), an OSM edit (`tools/newruns/watch_osm.py`), or MTA's answer to the email drafted in `docs/handoff/2026-12-13-new-runs-geometry-2/REPORT.md`, section 6.
