# New runs geometry, round 2: report

Session `session_017QrNw7Ku4T6S9HPe7GDsGL` (Fable), branch `claude/new-runs-geometry-2`, 13.12.2026. Brief: `BRIEF.md`. Round 1: `../2026-12-13-new-runs-geometry/REPORT.md`.

**Result: two real leads that round 1 missed, neither good enough to draw. No data was changed** (`site/data` untouched). The tools for the day a recording arrives are ready and tested.

## Top lines

| Candidate | Found? | Source | Checks (rule 4) | Confidence | What is missing |
|---|---|---|---|---|---|
| **Tatra 3** | **a named OSM way exists in history, but it does not fit** | OSM way 170360729, named `Tatra 3`, `piste:type=downhill` in v6 (1.3.2023) and v7 (21.11.2023); re-tagged `highway=track` in v8 (10.3.2024, a changeset with source "survey; gps; local knowledge") | length **4,634 m** from the hub to the Shino bottom against MTA's 3,000 m (+54 %): **fail**; counter-climb 22 m: **fail**; ends: pass; only 16 % of it lies between Tatra 1 and Tatra 2 (MTA draws Tatra 3 as the middle line): **does not match** | not accepted | a GPS recording after 20.12 |
| **Kobi 3** | **one OSM track fits by ends and length, nothing ties it to the name** | OSM way 1453864134 `highway=track`, v1 26.11.2025 ("Road To Skylift", Bing aerial and a GPX file), v2 8.8.2026 (survey); the part from the Kobi gondola top to its bottom | length **3,241 m** against 3,000 m (+8 %): pass; start 17 m from the Kobi top station, end 11 m from the Kobi bottom station: pass; counter-climb **14.3 m** (limit about 10): **fail by 4 m** | candidate only, below `low` | a GPS recording, or a mapper tagging it as the run |
| Kobi 2 | not found | the same track is the only non-piste line on the Kobi side | n/a | n/a | see "Kobi lengths" below: our `Kobi` may be MTA's `Kobi 2` |
| New Goodaura 3 | not found | OSM: only the existing pistes and old village tracks around the chair | n/a | n/a | a recording |
| Two T-bars, covered carpet | not found | OSM has no drag lift or carpet beyond Zuma and the two old carpets; no pylon or station nodes | n/a | n/a | a recording of a ride, or OSM |
| Khada, Snow Park chairs | still in OSM, unchanged | way 158744063 and 158744055 | n/a | n/a | Pini's rule stands: remove only when seen removed |

**For Pini, in one sentence each.** Tatra 3: a mapper once gave the name to the long zigzag service road west of the hub; it is 1.6 km too long and not where MTA draws the run, so it is not the new Tatra 3 and I do not propose drawing it. Kobi 3: the service road from the Kobi top to the Kobi base has the right ends and nearly the right length, but no recording shows anyone skiing it and nobody calls it Kobi 3; showing it, even labelled approximate, would be a guess about the name, so I recommend waiting for one recording.

## 1. Tatra corridor (step 1)

Method: `tools/newruns/corridor.py` on an OSM API `map` read (bbox `44.44,42.44,44.56,42.54`, 13.12.2026): every way with a part inside the polygon between our `Tatra 1` and `Tatra 2` or within 80 m of either. 31 ways. Tatra 1 and Tatra 2 share their top (2,707 to 2,661 m) and bottom (2,316 to 2,173 m); they are apart only between 2,661 and 2,316 m, at most 367 m.

| OSM way | Tags now | Version, date | Length | What it is | Verdict |
|---|---|---|---|---|---|
| 170360729 | `highway=track` | v10, 26.11.2025 | 3,856 m, 2,702 to 2,304 m | the zigzag service road from the hub down to the Tatra 1 and 2 junction; **named `Tatra 3` in 2023** | see below |
| 792423955 | `highway=track`, `name=Tatra 1` | v3, 9.10.2024 | 423 m | lies on our Tatra 1 and 2 shared bottom (within 17 m) | already our line |
| 1150425138, 170360810, 1322588769, 170360780 | track, path | 2022 to 2024 | 250 to 2,320 m | tracks that cross the bottom of the corridor sideways (Alpina side, village side) | not a descent of the corridor |
| 1453864134, 1569286827, 170364911, 1548099928 | track | 2026 | short parts at the hub | hub service tracks | not in the corridor |
| 264582576 | pipeline, underground | 2019 | | the Vladikavkaz to Tbilisi gas pipeline | no |
| 846666960, 8465xxxxx, 781748337 | grassland outlines, an admin boundary | | | not lines on the ground | no |

No chain of non-piste ways joins the hub to the Shino bottom other than the service road followed by the shared bottom of Tatra 1.

**The service road as Tatra 3** (`tools/newruns/way_at.py 170360729 7`; geometry kept in `research/new-runs/tatra-3-osm-history.json`, marked not in the map):

- History: created 2012 as a track; 1.3.2023 (changeset 133169117, Bing, a GPX file, OSM traces) named `Tatra 3`, `piste:type=downhill`; 21.11.2023 `piste:difficulty=intermediate`; **10.3.2024 back to `highway=track`** in the big "Update Gudauri ski resort" changeset (148478421, survey, GPS, local knowledge), the same one that deleted the old `Tatra 2` way. In v7 it ran 4,827 m from near the Snow Park top (2,802 m) through the hub to the junction (2,304 m).
- From the hub: 3,856 m to the junction plus 746 m of the shared bottom = **4,634 m**, 2,702 to 2,173 m, counter-climb 22 m (worst single rise 7.4 m). It starts 26 m from the Snow Park chair bottom and 54 m from the Goodaura top; it ends at the Shino bottom.
- Position: it crosses the strip between Tatra 1 and 2 once (2,552 to 2,484 m) and otherwise swings up to 390 m east of Tatra 2. 16 % of it is between the two lines.
- GPS (`tools/newruns/gps_support.py`, all 73 pages of public trackpoints, 130 recordings): no recording covers 60 % of the part that is not already a run. Two from February 2023 cover 45 and 51 % (traces 11477943 and 6473194, heights 2,698 to 2,345 m) at a median 3.3 to 4.1 m/s with many uphill points, so a slow user going both ways (touring, a walk or a vehicle), not skiers on a run. Trace 6473194 ends on 1.3.2023, the day the way was named: the name most likely came from that one user's outing.
- **What this proves:** the road exists and one mapper called it Tatra 3 for a year. **What it does not prove:** that MTA's 2026/27 Tatra 3 follows it. Against it: the length (+54 %), the position (MTA's line is between Tatra 1 and 2), the counter-climb, and a later local mapper removing the name. It is the same kind of source as our `Tatra 2` (a historical OSM name), but Tatra 2 matched MTA's length within 2 % and had three ski recordings; this has neither.

## 2. Kobi side, New Goodaura, Snow Park and the hub (step 2)

- **Kobi (900 m around the gondola):** besides the three gondolas and the pistes we already have, one line: track **1453864134** (5,875 m from the hub over the Kobi top to the Kobi base). Its Kobi part is in `research/new-runs/kobi-track-osm.json` (not in the map). Numbers in the table above. 52 % of it is within 60 m of our `Kobi` piste (the run and the road weave); the rest is switchbacks beside it. GPS: **no** winter recording skis the part that is away from our piste (one 2023 trace goes up it). So the road is real and surveyed, but there is no evidence that it is a run.
- **Kobi lengths (an observation, not a source):** MTA's catalogue lists `Kobi` 3,208 m, `Kobi 2` 2,345 m, `Kobi 3` 3,000 m (new). Our `Kobi` main line (OSM way 668794718) is 2,371 m, within 1 % of MTA's **Kobi 2**; the road is 3,241 m, within 1 % of MTA's **Kobi**. If that is not chance, the piste we call Kobi is MTA's Kobi 2 and the long easy line is on or near the road. Worth one question to MTA (draft below) and the first recording.
- **New Goodaura (350 m around the chair):** pistes 1217683224 (`New Goodaura`), 1234557981 and 1217683225 (unnamed, already ours), village tracks from 2012 to 2020. Nothing new, nothing lit.
- **Snow Park and the hub:** no drag lift, no carpet, no pylons. New in OSM: track **1569286827** (v1, 18.10.2026, 800 m, 2,702 to 2,777 m, 23 to 194 m from the Snow Park chair line) and edits to 170364911, both from a changeset "update roads" that used **Georgia's national orthophoto** (`ORTHO_GEORGIA_4`). It is a bent road (568 m end to end), not a lift line; its 800 m equals MTA's T-bar length by chance or because it serves it. Tracks 1548099925 to 1548099928 (8.8.2026, on-site survey) run around the hub reservoir.

## 3. Imagery that exists (step 3). Nothing was traced or looked at for lines

| Imagery | What I could establish | Reachable here | Licence note |
|---|---|---|---|
| **Georgia national orthophoto, NAPR** (`nt0.napr.gov.ge/NGCache`, layer `ORTHO_GEORGIA_4`) | An OSM mapper used it on 18.10.2026 to add a 2026 road at the hub, so it likely shows summer 2026 or late 2025. **The best lead.** Capture date not confirmed | no (`nt0.napr.gov.ge`, `maps.gov.ge`, `napr.gov.ge` blocked) | not found (round 3 below); and the picture is old, so it does not matter now |
| **Esri World Imagery (Wayback)** | 199 releases, newest 18.11.2026. By tile hash at zoom 16: the Tatra tile last changed in the release after 18.1.2024; the hub and Kobi tiles in the release after 25.9.2025. So Esri's picture of the Tatra slope is from before the 2026 works; the hub and Kobi may be from 2025 | tiles yes (`wayback.maptiles.arcgis.com`); capture dates no (`metadata.maptiles.arcgis.com` blocked) | Esri allows tracing into OSM; use in our own data is not covered by that permission |
| **Bing aerial** | used by mappers in 2023 and 2025; date unknown | no (`dev.virtualearth.net`) | tracing allowed for OSM only |
| **Mapbox, Maxar** | unknown | no (`api.mapbox.com`) | tracing for OSM only |
| **Sentinel-2** (open, Copernicus) | newest scenes: 9.12.2026 clear (round 1 saw nothing), 11.12 and 13.12 cloudy (56 and 99 %) | yes | open; a measurement of ours is allowed |

### Round 3 (13.12.2026 evening, after Pini allowed `nt0.napr.gov.ge` and `metadata.maptiles.arcgis.com`): **no image after the works exists in either source**

| Imagery | Capture date | How it was read | After the 2026 works? |
|---|---|---|---|
| Esri World Imagery, newest release (18.11.2026): hub, Tatra slope, village | **1.10.2012** (WorldView-2, 0.5 m) | Esri's own metadata service, layer `World_Imagery_Metadata_2026_r11`, at `42.4925,44.4945`, `42.4850,44.4860`, `42.4580,44.4790` | no |
| Esri World Imagery, newest release: Kobi side | **16.7.2024** (WorldView-3, 0.31 m) | same, at `42.5220,44.4935` | no (it is from before the track was mapped and two summers before the works) |
| Georgia national orthophoto `ORTHO_GEORGIA_4` | **not published by the service** (no date header, no metadata in the tiles, the service root answers "Access Denied"; numbered layers 1 to 3, 5 and 6 return an empty tile). Dated by content, two 3 x 3 tile views at zoom 17 looked at and deleted: the hub shows a few small huts, no large gondola stations and no reservoir, so it is **older than about 2018** | viewing only; nothing measured or traced | no |

- So the mapper who used the national orthophoto on 18.10.2026 added an old, unmapped road, not a 2026 one; it is not a lead for the new runs. Proposal points (1) and (2) below are closed.
- **Licence of the NAPR layer:** not found. The tile host carries no terms; the agency's own pages (`napr.gov.ge`, `maps.gov.ge`) and the OSM wiki are not reachable from here. Treat it as not cleared for tracing, into OSM or into our data. Not verified.
- Earlier tile-hash note corrected: the Tatra tile changed in a 2024 release, but Esri's metadata says the picture itself is from 2012 (a reprocessing, not a new picture).
- What is left for imagery: Sentinel-2 on the first clear day after 20.12 (open, 10 m), or a new commercial capture that Esri or Bing publish later (re-run the metadata query on each new Wayback release; the watcher could do it).

**Proposal (needs the manager's word):** (1) allow `nt0.napr.gov.ge` and `metadata.maptiles.arcgis.com` so the capture dates can be read; (2) if the national orthophoto is from summer 2026, the clean path is **OSM first**: a mapper (it can be Pini with his own OSM account) traces the new runs and lifts into OSM from it, under OSM's rules for that layer, and we then take them from OSM like every other run; tracing it straight into our data needs a licence check first; (3) re-read Sentinel-2 on the first clear day after 20.12: groomed corridors and lift tracks show on snow at 10 m as lines, and that is our own measurement on open data.

## 4. More GPS and route sources (step 4)

- OSM public traces, read again in full (13.12.2026): 130 recordings, newest point 19.9.2026. Nothing new since round 1.
- Blocked (not tried again): `www.wikiloc.com`, `www.komoot.com`, `www.outdooractive.com`, `www.strava.com`, `www.alltrails.com`, `www.youtube.com`, `t.me`, `www.gps-tour.info`, `nakarte.me`, `www.gpslib.ru`, `www.skitour.ru`, `www.bergfex.com`, `gpx.studio`, `www.openstreetmap.org` (the trace pages; the API is enough), `overpass-api.de` (no answer; not needed), `planetarycomputer.microsoft.com`.
- Before 20.12 nobody has skied the new runs, so these sources matter from the opening day. The two worth allowing first: `www.wikiloc.com` and `www.youtube.com` (descriptions and titles that name Tatra 3 or Kobi 3).

## 5. Tools (steps 5 and 6), all in `tools/newruns/`, read only, never write to `site/data`

| Script | Use |
|---|---|
| `gpx_candidate.py ride.gpx --name "Tatra 3" --expect-len 3000 --out out/` | A recording to checked lines in seconds: drops standing and lift rides, keeps each descent (smoothed over five readings, thinned to 5 m, nothing snapped), runs rule 4 (counter-climb, ends near stations or runs, length against MTA's), writes the `research` object (`conf: low`, source, notes) and an SVG preview |
| `watch_osm.py --since 2026-12-13 [--traces]` | The daily check: alerts for a wanted name, a drag lift or carpet not in our data, an unknown piste or lift way, a known one that vanished (Khada, Snow Park); edited ski ways and tracks; notes; with `--traces` new public GPS traces (ids only). Exit code 2 when something needs a look. Today: 0 alerts |
| `corridor.py map.osm --between "Tatra 1" "Tatra 2"` | Every OSM way in a corridor with heights, and chains from top to bottom |
| `way_at.py <way> <version>` | The geometry of a past version of a way, with the rule 4 numbers |
| `gps_support.py pages/ line.json` | How many winter recordings ski along a line |
| `test_newruns.py` | 6 tests, green; the recording in them is synthetic test data built from Tatra 1 and 2 in a temporary folder |

**For DevOps (proposal, no workflow added):** a scheduled read-only job from 20.12.2026, once a day: `python3 tools/newruns/watch_osm.py --since <yesterday> --traces`; no secrets, one host (`api.openstreetmap.org`), about three minutes with traces; when the exit code is 2, post the output to the manager. Without `--traces` it takes a few seconds.

**When a recording arrives:** keep the GPX out of the repo (it holds times); run `gpx_candidate.py`; if a line passes, it is `low`; a second independent recording that agrees makes it `medium`. Adding it to `site/data/runs-and-lifts.json` is then the data session's step with the existing build tools, after Pini's yes.

## 6. Drafts for Pini (nothing was sent)

### (a) Message for the skiers' groups, Hebrew

> מישהו עולה לגודאורי אחרי הפתיחה ב-20.12?
> נפתחו השנה מסלולים חדשים (Tatra 3, Kobi 3) ומעליות גרירה חדשות באזור ה-Snow Park, ואנחנו רוצים להוסיף אותם למפה של Gudi במקום המדויק.
> אם ירדתם באחד מהם, הפעילו הקלטה בכל אפליקציה (Strava, Slopes, Ski Tracks, Garmin, שעון) ושלחו לי את קובץ ה-GPX בפרטי.
> מהקובץ נלקח רק קו המסלול. השם, השעות והמהירות שלכם לא נשמרים ולא מתפרסמים, והקובץ נמחק אחרי הבדיקה.
> תודה, זה יעזור לכל מי שגולש שם השנה.

### (a) Message for the skiers' groups, English

> Anyone skiing Gudauri after the opening on 20 December?
> There are new runs this season (Tatra 3, Kobi 3) and new drag lifts near the Snow Park. We want to put them on the Gudi map in the right place.
> If you ride one of them, record it with any app (Strava, Slopes, Ski Tracks, Garmin, a watch) and send me the GPX file in a private message.
> We take only the line of the run from it. Your name, times and speed are not kept or published, and the file is deleted after the check.
> Thank you, it helps everyone skiing there this season.

Note for Pini: the promise in the message (only the line is kept, the file is deleted) is what the tool does; if you would rather keep the files, change that sentence before posting.

### (b) Email to MTA, English

To: `info@mta.ski`
Subject: Position of the new 2026/27 runs and lifts in Gudauri (Tatra 3, Kobi 3, the new drag lifts)

> Hello,
>
> I run Gudi, a free ski map app for Gudauri (Android and iPhone), used by skiers visiting the resort. We show every run and lift in its real position and link to mta.ski for tickets and official information.
>
> Your 2026/27 list includes new runs and lifts that are not yet on any open map: Tatra 3, Kobi 3, Kobi 2, New Goodaura 3, the two new drag lifts (Snow Park and Tatra) and the covered magic carpet. We do not want to guess where they are.
>
> Could you share their position, in any form that is easy for you: a GPX or KML file, the coordinates of the start and end of each, or the 2026/27 piste map data? One more question: in your list, is "Kobi" (3,208 m) the long easy run and "Kobi 2" (2,345 m) the direct one under the gondola?
>
> We will use the data only to draw the runs and lifts in the app, with credit to Mountain Trails Agency if you wish, and we are glad to correct anything else you see wrong in our map.
>
> Thank you and good luck with the opening on 20 December.
>
> Pini Zolberg
> Gudi: Gudauri Ski Map

Note for Pini: MTA's map is a protected illustration; this email asks for positions or data and their permission, which is the clean way to get them.

## 7. Dead ends, limits and what was not done

- MTA's resort page was fetched once to read the catalogue lengths as text (Tatra 1 3,080 m, Tatra 2 2,649 m, Tatra 3 3,000 m; Kobi 3,208 m, Kobi 2 2,345 m, Kobi 3 3,000 m). The page also carries the map overlay; it was not used, and the copy was deleted.
- The counter-climb numbers come from our 40 m elevation grid; on a road cut into a slope a few metres of it are noise. The Kobi track's 14.3 m may be a real pass with better heights; I did not bend the rule.
- Not checked: capture dates of any imagery (hosts blocked); anything on Wikiloc, Komoot, Strava, YouTube, Telegram (blocked).
- No data change, so nothing for the apps and no `i18n` or site test to run. `python3 tools/newruns/test_newruns.py`: 6 tests pass.

## 8. What unblocks it, in order

1. One GPS recording of each run after 20.12 (the group message above; a tester; the trip on 11 to 14.1.2027). The tool turns it into a checked line in seconds.
2. MTA's answer to the email.
3. The national orthophoto, through OSM (section 3), if its date is 2026.
4. The daily watcher from 20.12, so an OSM edit or a public trace is seen the day it appears.
