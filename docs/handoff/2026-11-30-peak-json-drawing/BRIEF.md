# Peak data contract: the drawing details move into `site/data/peak.json` (architect option A)

Branch: `claude/peak-json-drawing`. Never push to `main`. Report to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) in at most ten lines.

## Why
iOS I2a-1 (`claude/ios-i2a1`, `docs/handoff/2026-11-30-ios-i2a1/REPORT.md`) can draw the picture, lifts and runs from `site/data/peak.json`, but not colours, towers, cabins, stations, details, shadows or the four names: Android reads those from `app/android/app/src/main/assets/redesign/peak-poc.json` (584 KB raw), which iOS must not read (Gate 0 b). Architect ruling (30.11.2026, STATUS log): one contract, option A.

## Task
1. Extend `tools/build-peak.py` so `site/data/peak.json` also carries `pal`, `towers`, `cabins`, `stations`, `details`, `shadows` and the four names, taken from `peak-poc.json` (same values, per view where the data is view-dependent).
2. Additive only: `schema` stays 1, existing keys and their values do not change, and **no existing `rev` changes** (the Kobi pictures download from `site/img/peak/kobi/<rev>/`, so a changed `rev` breaks the live app). If adding the keys would change a `rev`, stop and ask the architect (`session_01JUxNys6FzfkFTAFyHbYdCe`).
3. Ceiling, failed by the build check: 700 KB raw and 180 KB gzip (today 256 KB; the POC file is 584 KB raw, 146 KB gzip).
4. `python3 tools/build-peak.py --check` also asserts that every shared value is equal in `peak.json` and `peak-poc.json`. Keep `.github/workflows/peak-check.yml` paths right (it already triggers on both files).
5. Check `tools/build-ios-data.py` (packs `peak.json` for iOS): make sure the new keys pass through and the packed size stays inside the iOS data budget in `docs/ARCHITECTURE.md`.
6. Add the keys to the contract text (`docs/ARCHITECTURE.md` painted-mountain section) in one short paragraph.

## Not in this task
- Android code does not change (PeakData.load keeps reading `peak-poc.json`; it moves to `peak.json` in a later Android part, then the POC file is deleted).
- iOS code does not change (I2a-2 follows after this merges).

## Done when
`peak-check` and `android` unit tests are green on the branch, and the report lists: new file size (raw and gzip), which keys were added, and the `--check` output.
