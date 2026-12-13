# What is new this season: build briefs (S0 data and gate, A-W Android, I-W iPhone)

Date: 13.12.2026. Owner: the manager (`session_01SJ69hvPgsv988fpVSzFq8z`). **ON HOLD (13.12.2026): Pini has not approved the design on the canvas; the builders start only on the manager's "GO" after his approval (rule 7). The first version of this brief wrongly treated his "no more arguments" as approval.** When he approves, the builders take the options he picks on `WN00`; the manager's recommendation is the beacon, the new things everywhere plus the one-time card, and no share card in the first build. Builders: Opus. Branches only; the manager merges after CI is green. Nothing goes to any store; no deploy; no live server action.

Read first, all three: `CLAUDE.md`, `docs/STATUS.md`, `docs/handoff/2026-12-13-whats-new-build/PLAN.md` (the architect's rules, binding), `design/handoff/2026-12-13-whats-new/README.md` (the design, strings table, boards `WN00` to `WN16` on canvas page `new`), `docs/ARCHITECTURE.md` rows e16a9c16 and 2ae5fefb, `docs/handoff/2026-12-13-gudauri-updates-research/WHATS-NEW-ON-THE-MAP.md` and `REPORT.md` (the content and its certainty).

**The one hard rule (CLAUDE.md accuracy rules 1 and 2, unchanged):** no line for any new run exists in any file or on any screen. A new run without a real line lives in `missing[]` with no coordinates and is shown by its real ends (Tatra 3: the two ends of our own Tatra 1 and 2), a beacon, a pin at a real station, or a soft zone. MTA's map is attributed and linked ("based on MTA's map", link to `https://mta.ski/en/resorts/gudauri-kobi/maps`), never traced or stored. Nothing is shown as open or groomed before the live feed maps it.

## S0: data, strings and the gate (start first; push the schema and strings within the first hour so A-W and I-W can read them)

Branch `claude/whats-new-data`. Own: `site/data/whats-new.json`, the `missing[]` entries and `new` and `snow` fields in `site/data/runs-and-lifts.json` (only what the architect rules allow), `i18n/strings.json` (all `app.new_*` keys from the handoff's strings table, he, en, ru, ka; ru and ka marked for the content check) and `python3 tools/build-site-strings.py` if the site strings need it, `tools/check-map-data.py` and its tests, `tools/fixtures/map-baseline.json`, `tools/fixtures/map-lines.json` (shared fixture for both apps, including a shelf case with a no-geometry run), `.github/workflows/tests.yml` (run the gate), `tools/newruns/checks.py` reuse, `docs/GROWTH.md` only if a new event is truly needed (prefer none). Items: the nine of the design, each with text in four languages, `near` station for lifts and the Snowpark area, source, date and certainty; `new: "2026-27"` where the architect says; `snow: true` on the seven flagged trails; `lit` for the night runs. Gate rules are in `PLAN.md`. Tests and `python3 i18n/check.py` green. First commit: the schema, one sample item and the strings, pushed at once.

## A-W: Android

Branch `claude/whats-new-android`. Own: a new `redesign/` file set for the feature (reader and refresh of `whats-new.json` through `SiteData.kt` and `SiteDataStore` on the existing refresh list, the mark, the list screen and its three entries, the shell layer for the map items, the no-line card, the MTA line and its quiet sheet, the shelf accepting runs without geometry), small hunks in `LiveMountain.kt`, `LiveShelf.kt` and the menu; `docs/PARITY.md` rows. Not: games, the food map, the flag logic, the Stage interface (no new Stage call: use `framePoints`; draw the beacon, halos and flags in the shell layer through `toScreen`). Unit tests on the shared fixtures, qa scenes for the list, a map with all items, the no-line card and the MTA sheet, `android` and `android-qa` green on the branch.

## I-W: iPhone

Branch `claude/whats-new-ios`. The same list, in Swift; logic in `GudiCore` with tests over the same fixtures; no Swift compiler in the cloud, `ios.yml` is the compiler (use `shots=` runs for the new scenes). Nothing goes to Apple. Not: games, food, flag logic, Stage interface.

## All three

- Commit and push often; STATUS row (docs only, push to `main` before starting) and a log line at the end of at most three lines; at most ten lines to the manager at the end; stop at about 200K tokens and say so.
- Unverified things are written as unverified (not on a phone, frame cost not measured). Everything in English except product text; product text is native Hebrew, short, no explanatory lines.
- The site is not a surface for this feature (decision 102); the data files live in `site/data/` because the apps refresh them from the site origin, and the live copy changes only when the manager deploys by hand on Pini's word.
