# What is new this season: build plan (ready to start the moment Pini approves the design)

Date: 13.12.2026. Owner: the manager. Inputs: design `design/handoff/2026-12-13-whats-new/README.md` (canvas page `new`, boards `WN00` to `WN16`), architect verdicts in `docs/ARCHITECTURE.md` (rows e16a9c16 and 2ae5fefb), research `docs/handoff/2026-12-13-gudauri-updates-research/`. **Nothing here starts before Pini answers the three questions on `WN00` (rule 7).**

## Architect rules every builder follows

- The list is a new file `site/data/whats-new.json` (schema 1, `rev`, items with text in four languages), refreshed by both apps on the path that already refreshes `runs-and-lifts.json` (ETag, 6 h, bundled fallback). Add it to both refresh lists.
- A run without a real line stays in `missing[]` (runs only, with a colour; no coordinates ever). New lifts and the Snowpark area are `whats-new.json` items with a `near` station. A line "arrives" when the run moves from `missing[]` to `pistes[]`; the draw-in plays once per run per phone.
- `new: "2026-27"` on a run or lift; night skiing uses the existing `lit`; snowmaking is a new `snow: true`, both static. No `lineStatus` anywhere.
- No new Stage call: frame with `framePoints`; beacon, halos and flags are drawn in the shell layer through `toScreen(up)`.
- The shelf accepts runs without geometry (sorted by MTA length, or last), with fixture cases.
- A new run's open or closed status stays hidden until `trail_keys.ts` maps it (a server change, deployed only by Pini).
- Retired lifts (Khada, old Snow Park chair): drawn but hidden until Pini confirms removal.
- A GROWTH row for any new event before code. No new privacy or measurement change.
- Old app versions draw any `segs`, so the data gate is the real guarantee.

## Sessions (in this order; briefs written when started)

1. **S0 data and gate (Opus, medium).** `site/data/whats-new.json` with the nine items (he, en, ru, ka; ru and ka marked for the content check), `missing[]` entries for Tatra 3, Kobi 3, New Goodaura 3 (colour, `new`, from/to), `snow: true` on the seven flagged trails, `tools/check-map-data.py` (source required; `missing[]` without coordinates; rule 4 on joined segments, only for new or changed pistes, via `tools/newruns/checks.py`), `tools/fixtures/map-baseline.json` (key plus geometry hash, the known misses Pirveli loop, Sadzele 1 and 3 recorded), `tools/fixtures/map-lines.json` shared by both apps, the check in `tests.yml`. Branch only.
2. **A-W Android (Opus builder; Fable only if Pini decides, decision 108).** Reader and refresh of `whats-new.json`, the mark, the list screen and three entries (one-time card, menu tile with count, pre-season sheet), map layer in the shell (Tatra 3 ends and beacon, pins, flags, soft Snowpark area, snow and moon discs), the no-line card, the MTA line and its sheet, the shelf without geometry, strings in four languages, qa scenes. Share card last.
3. **I-W iPhone (same split, parallel to 2).** Same list; no Swift compiler in the cloud, `ios.yml` is the compiler.
4. **Server (the server session, Pini deploys):** map the new trail names in `trail_keys.ts` so status can show on them; tests; no deploy without Pini.
5. **Review:** the design reviewer on the shots of both apps, then a full `ios.yml shots=all` and `android-qa` on one SHA, then store versions (Android store file, iPhone TestFlight build); Pini tests on a phone before any store upload.
6. **When a real line arrives:** `tools/newruns/gpx_candidate.py` checks it, the run moves from `missing[]` to `pistes[]`, the data gate passes, the manager deploys the site by hand on Pini's word; the apps pick the line up on their next refresh (the picture stage needs `peak.json` on the refresh list: the builder checks).

## Timing

Opening 20.12, trip 10.1.2027. One store version first (the reader, the screen, the mark, the no-line card); store review takes days, so builders start the moment Pini approves and the store upload should be targeted for about 18.12 so it is live for the opening. Everything after that (lines, items) arrives by data refresh.

## Open for Pini

The three questions on `WN00`; which model builds (Opus recommended; Fable on his word); whether Khada and the old Snow Park chair are shown as retired (not before certain); the wording and numbers of the share card.
