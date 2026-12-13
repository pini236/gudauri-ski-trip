# tools/newruns: finding and checking the lines of new runs

Read-only helpers for the search for the 2026/27 runs and lifts (Tatra 3, Kobi 3 and the others). Nothing here writes to `site/data`; a line enters the map only through the normal data step, after Pini's yes (accuracy rules in `CLAUDE.md`). Background and findings: `docs/handoff/2026-12-13-new-runs-geometry-2/REPORT.md`.

| Script | What it does |
|---|---|
| `gpx_candidate.py` | A GPX recording to checked candidate lines (rule 4), a ready `research` object and an SVG preview |
| `watch_osm.py` | Daily check of OSM around Gudauri since a date: alerts, edited ski ways and tracks, notes, new public traces |
| `corridor.py` | Every OSM way in a corridor (between two runs, around a lift, or a box), with heights |
| `way_at.py` | The geometry of a past version of an OSM way (a run that lives only in OSM history) |
| `gps_support.py` | How many public winter recordings ski along a line |
| `checks.py` | The rule 4 checks as one importable function (`check_latlon`), for the data gate `tools/check-map-data.py` |
| `geo.py` | The site's projection, the elevation lookup of `terrain.json`, the rule 4 numbers |
| `test_newruns.py` | Tests; the recording in them is synthetic and never enters the data |

Python 3 standard library only; the network calls use `curl` and reach `api.openstreetmap.org` alone. Keep GPX files out of the repo: they hold times and sometimes names.
