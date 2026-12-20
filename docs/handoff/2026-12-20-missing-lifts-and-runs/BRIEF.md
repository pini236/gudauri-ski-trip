# Search for what is missing from our map: lifts and runs (Pini, 20.12.2026)

Model: Sonnet, effort medium by default (CLAUDE.md). If a step needs a stronger model, say so in the report and the manager asks Pini. Research and a branch only: nothing in `site/data` on `main`, no app code, no deploy, nothing posted or sent to anyone. Read first: `docs/handoff/2026-12-13-new-runs-geometry/REPORT.md`, `2026-12-13-new-runs-geometry-2/REPORT.md`, `2026-12-13-gudauri-updates-research/REPORT.md` and `ADDENDUM-GEORGIAN-RUSSIAN.md`, `research/new-runs/approx/README.md`, `tools/newruns/`, `docs/ROADMAP.md` (new runs). Accuracy rules in `CLAUDE.md` apply in full: no geometry without a real source (rule 1), the MTA map picture is never stored or traced (rule 2), every new line passes rule 4, decision 110 is the only exception (approximate route, own look, never traced).

## Why now

The season opened 20.12. The apps show 12 lifts where MTA lists 21, and the site says about 40 runs where we draw 34. Pini wants every missing lift and run found. The manager checked the names; here is the gap.

## Lifts (MTA's inventory, read 20.12.2026 from `https://mta.ski/en/resorts/gudauri-kobi`)

MTA lists 21 lifts: 5 gondolas, 8 chairs, 4 drag lifts, 4 magic carpets. Our data has 16 (14 named). Not in our data at all, with MTA's own catalog numbers (the page's `cms_reference` section: type, length, station heights, ride time; facts, not a map):

| MTA name in the catalog | Type | Length | Stations (lower / upper) |
|---|---|---|---|
| Alpina (Tatra) | drag | 220 m | 2252 / 2298 m |
| Bombora (Tatra) | drag | 258 m | 2700 / 2800 m |
| Beibi (Multiskilift) | drag | 100 m | 2750 / 2800 m |
| Tatra (Doppelmayr) | drag | 600 m | 2531 / 2670 m (the new Tatra T-bar) |
| Snou parki (Doppelmayr) | drag | 800 m | 2550 / 2690 m (replaces our old Snow Park chair line) |
| Modzravi khalicha (dakhuruli) Sunkid | carpet | 200 m | 2720 / 2770 m |
| Khalicha (Sunkid) 27 m, 60 m, 90 m | carpets | 27, 60, 90 m | 2182/2190, 2780/2800, 2750/2800 m |
| a second `KOBI` gondola row in the status list | gondola | ? | ? (maybe a duplicate row, find out) |

Also: Khada is in our data and not in MTA's 21 (probably dismantled, Pini decided on 13.12 to keep it drawn until certain); our `Zuma` is a drag lift, MTA's status list calls it a chairlift (its catalog says drag lift: check which is right).

## Runs

MTA's status list has 41 trail entries. They are: 8 `Ski Way` connectors, 5 names listed twice (Sadzele 2, Goodaura 2, Kudebi 1, Kudebi 2, Soliko 1: probably two parts each), 4 new runs (Tatra 3, Kobi 2, Kobi 3, New Goodaura 3), and 24 runs we have by name. The catalog on the same page has 36 trails with lengths and the lifts that access them. Ours: 34 = those 24 + 3 beginner areas (Zuma, Baby, Bombora) + Shino (ski way) + 6 unnamed OSM segments.

Open questions to answer with evidence:

1. Which of the 8 `Ski Way` entries we have (we draw 2) and where the others run.
2. Which MTA run each of our 6 unnamed segments belongs to, if any (do not rename anything; propose).
3. Whether the doubled MTA entries are two separate lines (for example upper and lower) or a duplicate in their system, using the catalog lengths against ours.
4. Lengths: compare the catalog's length of every run and lift with ours (and the station heights with our terrain model) and list the ones that differ by more than 10 percent: these are where our line may be incomplete or wrong.
5. The real lines of the 4 new runs and the new lifts (Tatra and Snow Park T-bars, the carpets, Alpina, Bombora, Beibi): new real sources since the opening (OSM edits via `tools/newruns/`, public GPS traces dated after 20.12, videos and photos from the opening days, Georgian and Russian news, imagery after the opening). Do not trace the MTA map picture.

## Output

- `docs/handoff/2026-12-20-missing-lifts-and-runs/REPORT.md`: one table for lifts and one for runs (what is missing, what we have, the source found, confidence, the proposed data change), the answers to the five questions, what could not be found, and what to try tomorrow.
- Any data proposal as a draft on branch `claude/missing-lifts-runs-search` (never merged without Pini). Use the existing checkers (`tools/check-map-data.py`, `tools/newruns/checks.py`).
- Time box: first report in about two hours. Report to the manager only at the end or when stuck, at most ten lines and a link to the report.
- Network: OSM API hosts were allowed in the Default environment earlier; if a host is blocked, say which and ask the manager.
- A log line (three lines at most) in `docs/STATUS.md`; return your row to "free" when done.
