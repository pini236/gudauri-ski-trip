# New runs geometry: report

Builder session `session_017QrNw65Td9REHgsrb8UDUR`, branch `claude/new-runs-geometry`, 13.12.2026. Brief: `BRIEF.md`. **Result: no candidate has a real geometry source, including open satellite imagery (allowed by the manager 13.12, round 2 below). No data was changed** (accuracy rule 1).

## Top lines

| Candidate | Found? | Source checked | Confidence | Still missing |
|---|---|---|---|---|
| Tatra 3 | **not found** | OSM ways, history, changesets, notes; 176 public GPS traces | n/a | a GPS recording after 20.12; Sentinel-2 shows no new line (section 5) |
| Kobi 3 | **not found** | same; no winter GPS point on the Kobi side lies away from the known lines | n/a | same |
| New Goodaura 3 | **not found** | same; only the existing New Goodaura 1 and 2 ways | n/a | same; may be our `New Goodaura 2` (`u1234557981`) renamed, not provable |
| Kobi 2 (run) | **not found** | OSM has two ways named `Kobi` (668794718, 1259783835), both already our `Kobi` piste | n/a | a recording of the second Kobi line |
| Two new T-bars | **not found** | OSM: the only drag lift is Zuma (platter) | n/a | same |
| Covered carpet (200 m) | **not found** | OSM: only the old carpets (37 m, 29 m) | n/a | same |
| Khada and old Snow Park chairs removed | **not confirmed by OSM**; MTA says removed | both chairs still in OSM, unchanged since 14.2.2026 (changeset 178541762, a tag edit) | n/a | Pini decides whether to drop or mark them on MTA's word alone (a removal is not new geometry) |

**Why nothing can be found yet:** the runs and lifts were built in summer and autumn 2026 and the season opens 20.12.2026. OSM has no edit of them, and the newest public GPS trace in the area is from 19.9.2026 (a summer walk). Nobody has skied Tatra 3 or Kobi 3 with a recorder that published anywhere we can read.

## Evidence

### 1. OSM ways (API `map`, bbox `44.44,42.44,44.56,42.54`, 13.12.2026)

67 ways with `piste:*` or `aerialway`. Every one matches a piste or lift already in `site/data/runs-and-lifts.json` (named, or an unnamed `u...` id). No `drag_lift`, `t-bar`, `j-bar` or new `magic_carpet`; no way named Tatra 3, Kobi 3, Kobi 2 (as a piste) or New Goodaura 3. OSM names the two Kobi gondolas `Kobi 2` (665084640) and `Kobi 1` (665084641); we call them Kobi and Truso. Newest piste and lift edits: Sadzele 3 (18.10.2026), Sadzele and Kudebi chairs (5.11.2026, pylons added only).

### 2. OSM history, changesets, notes

- Changesets that touched the piste and lift ways since 1.9.2025, all read in full: 175148095, 178541762, 179054925, 179071796, 179175137, 184105687, 190675491, 191497826, 191511752; and the local ones 181410096, 183271117, 187132947, 190675582, 192554045 (27.11.2026, Kobi gondola pylons moved, imagery Bing and Strava heatmap). Creates are only splits of existing runs (Sadzele 1 and 3 on 14.2, Kudebi, Goodaura 2, Sportuli 2 on 25.2). **No delete** of any piste or lift (Khada and Snow Park included).
- The bbox changeset list (`/changesets?bbox=...&time=...`) is dominated by world-wide bot changesets (100 per call); every local changeset in it since 1.1.2026 is in the list above or is roads, borders, grassland and POIs.
- OSM notes in the bbox (81, open and closed, 2014 to 2026): none mentions a run or lift built in 2026.

### 3. Public GPS traces (API `trackpoints`, bbox `44.46,42.46,44.52,42.56`, all 73 pages, 13.12.2026)

- 176 trace groups (120 with a trace id), dated points from 2009 to **19.9.2026**; nothing from October to December 2026.
- Method: elevation from `terrain.json`, points kept when winter (December to April), downhill, 3 to 30 m/s, and more than 60 m from every piste and lift in our data, every OSM piste or lift way and every OSM road or track.
  - Tatra corridor: 390 such points, all short pieces from 2015/16 and 2023 (traces 2097720 to 2097727, 11477941, 11477942). The longest descends 2,658 to 2,306 m between lon 44.494 and 44.497, by the Goodaura gondola, east of where Tatra 1 and 2 run; none forms a line from the top hub (2,706 m) to the Shino bottom (2,173 m). These are old off-piste or village tracks, not Tatra 3, and they predate the run.
  - Kobi side: 4,391 winter points (2009 to 2023), **zero** more than 60 m from the known lines.
  - New Goodaura corridor: 220 such points, short village pieces (2,322 to 2,222 m), no line along the New Goodaura chair.
- Summer and autumn 2026 traces (May to 19.9) in the three corridors: all within 60 m of known lines or roads; no new graded line shows.

### 4. Other open sources

- Wikimedia Commons geosearch (10 km around the hub, 329 files): newest relevant photos are the Kobi gondola set of 2019; nothing from 2026.
- MTA map page (`mta.ski/en/resorts/gudauri-kobi/maps`): readable; it lists Tatra 3, Kobi 2 and Kobi 3 as trails (text). Its line drawings are the protected illustration (rule 2) and were not used.

### 5. Open satellite imagery (round 2, allowed by the manager 13.12.2026)

Sentinel-2 L2A (open licence, Copernicus) via Earth Search STAC and the `sentinel-cogs` bucket, tile 38TMN, 10 m bands, window `44.47,42.46,44.52,42.54`. No commercial basemap was used.

- Scenes: summer pairs at the same season, 2025-08-31 vs 2026-08-23 and 2025-08-30 vs 2026-09-14 (cloud 0 to 0.9 %); autumn pair 2025-10-05 vs 2026-10-12. Snow covers the Kobi side from October 2026 and most of the area from November (snow 15 to 76 %), so later scenes cannot help.
- Method: true-colour crops of the Tatra and Kobi corridors with every piste and lift in our data drawn on top, compared by eye; plus a change mask (NDVI drop over 0.12 and brightness rise, each minus the scene median) with connected parts listed by area and extent.
- **Tatra corridor:** the network of bare tracks between the top hub and the Shino bottom is the same in 2025 and 2026; no new linear scar. The only linear change in the August pair (three parts, about 600 m together, around 42.4834 to 42.4887, 44.4964 to 44.4989) runs along the Soliko chair: consistent with the new Soliko snowmaking pipes (MTA 10.11.2026), not a new run.
- **Kobi corridor:** August pair: only blobs of 40 to 110 m (rock and scree); no line. October 2026: snow.
- **New Goodaura, Snow Park, T-bars, carpet:** no line in the change mask; a T-bar or carpet is under one pixel wide and would not show anyway.
- The September and October pairs are dominated by autumn browning and early snow (changes over hundreds of thousands of m²); not usable as a mask.
- **Snow scene 2026-12-09** (cloud 4.4 %, snow 76 %, bands red, green, blue at 10 m, high-value stretch): Tatra corridor shows only terrain shading and the old tracks as faint dark lines; no groomed corridor stands out. Kobi side: one bright line, which lies on our existing `Kobi` piste under the gondola; no second or third line. Nothing to trace.
- Why nothing shows (inference): a blue run on grass is mostly shaped along existing tracks and needs little cut; at 10 m a 30 m strip that was already bare looks the same as before.

### 6. MTA data downloads

The MTA map page has no GPX, KML or GeoJSON link. Its only line geometry is SVG paths in the illustration's pixel space (`data-kind="trail"`): that is the protected map (rule 2), not data, and was not used.

## Dead ends and blocked hosts

- `overpass-api.de`: the proxy tunnel closed mid-exchange (13.12.2026). Not needed: the OSM API gave the same ways plus history.
- Refused by the network (403), not tried further: `www.wikiloc.com` (public GPS tracks), `www.strava.com` (heatmap; not an open source anyway), `openskimap.org` and `tiles.openskimap.org` (OSM-derived, no extra data), `www.skiresort.info`, `skimap.org`, `www.fatmap.com`, `www.outdooractive.com` (tracks), `copernicus-browser.dataspace.copernicus.eu` (Sentinel imagery), `planet.openstreetmap.org` (full history dumps; the API covered what we need).

## What can unblock it (for the manager and Pini)

1. **A GPS recording after the opening (recommended, the clean path).** One skier riding Tatra 3 and Kobi 3 with any recording app gives a `low` line; two independent recordings `medium`; the same line in OSM `high`. Sources: a friend or tester in Gudauri from 20.12, the app's own day recorder (`dayrec`) testers, or a mapper adding the runs to OSM (worth re-running this check weekly from 20.12; the commands are in this report's method). Lines must still pass rule 4 before entering the map.
2. **Satellite measurement: done 13.12 (section 5), nothing visible.** Original note: A run graded in 2026 may show on Sentinel-2 (10 m) images of September to November 2026 as a new bare strip on grass. Hosts needed: `earth-search.aws.element84.com` (STAC search) and `sentinel-cogs.s3.us-west-2.amazonaws.com` (images), or the Copernicus Data Space hosts. At 10 m a 30 to 40 m wide piste is three or four pixels: enough for a centreline at about `low` to `medium`, not for detail; snow after mid-November may hide it.
3. **Khada and Snow Park chairs:** removal does not need new geometry. If Pini accepts MTA's word (news 18.9 and 9.12.2026, live inventory has no Khada), the data session can mark both `status: removed` or drop them, and recompute `fromLifts` (Kikilo 1 lists Khada today). Not done here: it is a product decision.

## For the apps

Nothing to ship: no data change. When a line passes, both apps bundle `site/data` at build time, so a store version of each app and a manual site deploy are needed to show it.
