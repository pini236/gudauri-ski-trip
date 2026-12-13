# Find the new runs: real geometry for Tatra 3, Kobi 3 and the other 2026/27 changes (urgent)

Date: 13.12.2026. Owner: the manager (`session_01SJ69hvPgsv988fpVSzFq8z`). Builder: one Opus session, branch `claude/new-runs-geometry`. Pini, 13.12.2026: "We must find the new runs, this is critical for the season opening." The season opens on **20.12.2026**; the group is on the mountain 11 to 14.1.2027.

Read first: `CLAUDE.md` (the "Accuracy rules" are the law here), `docs/STATUS.md`, `docs/handoff/2026-12-13-gudauri-updates-research/REPORT.md` (what is new and why we believe it; section 3 is the list of candidates), `research/missing-runs/README.md` and the `*.json` files beside it (how we found missing runs before, including with OSM history and public GPS recordings), `research/mta-map-compare.md`, `docs/handoff/2026-12-12-lift-status-source/REPORT.md` (the MTA trail and lift list we already read).

## The job

Find, from a real source, the line of each of these, and prove it:

1. **Tatra 3** (new, blue, about 3,000 m): from the top hub (the Goodaura gondola top, Firni bottom, Shino top, about 2,720 m) down to the Shino bottom, like Tatra 1 and 2.
2. **Kobi 3** (new, blue, about 3,000 m): from near the Kobi gondola top (about 2,950 m) down to the Kobi base station (the Truso top, about 2,512 m).
3. Then, in this order: **New Goodaura 3** (night lit), **Kobi 2** (MTA lists it as a separate trail, 2,345 m), the **two new T-bars** (about 800 m near the old Snow Park chair, about 600 m near the top of Tatra 2) and the **200 m covered carpet** near the top hub. Also confirm from sources whether the **Khada** and old **Snow Park** chairs are gone.

A run enters our map **only** from OSM (including its history), GPS recordings, or a measurement. Never draw a line from the start and end plus the terrain: that is inventing geometry (rule 1). The official MTA map is a protected illustration (rule 2): read names, colours, starts and ends only; never trace it.

## What is reachable now

Pini allowed `api.openstreetmap.org` and `overpass-api.de` today (Overpass did not answer yet from the manager's session; try it, report if it still fails). Already seen from the manager's session: an OSM map read of the area (bbox `44.44,42.44,44.56,42.54`, 1,583 ways) shows **no** way named Tatra 3, Kobi 3 or any T-bar; only three ski ways edited since 29.9.2026 (Sadzele 3 on 18.10, the Sadzele and Kudebi chairs on 5.11); Khada and the old Snow Park chair are still in OSM. The OSM public GPS trackpoints call answers (pages 0 to 3 held about 20,000 points: 2025-05, 2026-06, 2026-07 and 2026-09). So the new runs may be in OSM **unnamed, or under a wrong name, or only in GPS traces**.

Work through everything an OSM key or trace can give, in this order, and write down each dead end:

1. **Unnamed and mismatched ways.** List every OSM way in the area with `piste:type` or `aerialway` (named or not, including `piste:type=connection`, `nordic`, `sled`, and lifts tagged `drag_lift`, `t-bar`, `magic_carpet`), with id, version, timestamp, tags, length and start and end heights from the elevation model (`site/data/terrain.json`). Match them against MTA's catalogue (name, colour, length, access lifts, station heights; text, not the illustration) and against our data (`site/data/runs-and-lifts.json`, 34 pistes, 16 lifts, some pistes are unnamed `u...` ids). The new runs may already be in our data under an unnamed id.
2. **OSM history** of ways, nodes and relations in the area since 1.1.2026: deleted and re-created ways, changesets (`/api/0.6/changesets?bbox=...&time=...`), and **OSM notes** (`/api/0.6/notes?bbox=...`) where a mapper or skier may have written about a new run or lift.
3. **Public GPS traces.** Page through the trackpoints for the area until empty, group points by trace (name, description, link), keep traces whose points descend continuously through the corridors of the candidates above, and separate winter ski tracks from summer hiking, vehicles and construction machines (speed and time of year). Say what each trace is and how many independent traces support a line. One trace is `low`, two or more independent `medium`, plus agreement with an OSM way `high` (the scale we already use in the data).
4. **Other open sources the allowed hosts reach** (Wikimedia Commons and its geotagged photos are allowed; check what else answers). Do not try to get around a blocked host: list it instead, with what you would fetch from it.
5. **Not without the manager's word:** tracing open satellite imagery (Sentinel-2 or similar) as a measurement. If steps 1 to 4 leave a candidate without a source, say so and propose it with the hosts it would need; do not start.

## Checks every line must pass before it goes anywhere (rule 4 and 5)

- It descends continuously (accumulated counter-climb up to about 10 m) against `terrain.json`.
- It starts and ends near the right lifts or runs (within 200 m of a lift station, 60 m of a run) and its length is close to MTA's (say how close).
- It carries `confidence` (`high` / `medium` / `low`), `source` and a one-paragraph rationale, in the data's `research` object.

## Output

1. `docs/handoff/2026-12-13-new-runs-geometry/REPORT.md`, committed early and kept current. Top 10 lines: per candidate (Tatra 3, Kobi 3, New Goodaura 3, Kobi 2, T-bars, carpet, Khada and Snow Park removal): found or not found, source, confidence, what is still missing. Then evidence tables, then dead ends and blocked hosts.
2. **If at least one candidate passes the checks with a real source:** a data change on the same branch, built the way the project builds it (read `site/README.md` and the missing-runs README; use the existing tools, do not hand-edit generated files), with the data tests and `python3 i18n/check.py` green, and a short list of what the apps need (both apps bundle `site/data` at build time, so a new store version is needed). Do not touch `app/`, `server/`, `i18n/` strings or anything outside `site/data`, `research/` and this handoff folder. Do not merge: the manager merges after Pini's yes.
3. Commit and push the branch early and often. At the end send the manager at most ten lines and the report path. If you reach about 200K tokens of context first, stop, push, and say so.

## Rules

- Everything in English. No posting, no sign-in, no spending. Public data only; no personal details of anyone whose trace you read (never copy a username into the repo; use trace ids).
- Anything not verified is written as not verified. If nothing passes, say so plainly: Pini decides what happens next.
- Read only the failing step of CI logs; the cloud cannot build Android or Swift.
