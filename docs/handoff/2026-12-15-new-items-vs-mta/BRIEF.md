# The new items: MTA's official map, Android and iPhone in the same place (Pini, 15.12.2026)

Owner: the manager session. Builder: Opus, high effort. Branch (only if the data must change): `claude/new-items-vs-mta` from `main`. Nobody uploads, merges to `main` or posts except the manager and Pini.

## What Pini asked (his words, translated)

"Take MTA's official map, the one we cut all the positions of the new runs from. Put it next to the Android map and the iPhone map. Look at them and check the things are in the same places. It must look like the map: do the calculation of roughly where each thing is, and line the three up. I did not send you Android screenshots, so take them yourself: a screenshot of the map with all the new things where they are. I know MTA's map is not at the same resolution or scale as ours, but make sure the lines agree and everything is in the same place. As precise as you can."

Pini feels that "all the new things are not in place", on the iPhone at least (Tatra 3, the night lighting, the artificial snow, Kobi 3). A parallel session (`session_017QrNw8PiYL79hqGvmcgVmP`, brief `docs/handoff/2026-12-15-ios-tour-parity/BRIEF.md`) compares **the apps with our own data**. Your job is the other half: **our data against MTA's map**, and then all three side by side.

## The six announced items (site/data/whats-new.json, rev 2)

Tatra 3 (run), Kobi 3 (run), two T-bars (`tbar-tatra`, `tbar-snowpark`), the covered carpet, night lighting (lights the real run(s) named in `refs`: today `New Goodaura`), artificial snow (lights `Soliko 1`, `Soliko 2`, `Kikilo 1`, `Kikilo 2`; the item text says 7.5 km new on seven runs). Geometry of the first five: `site/data/new-routes.json` (approximate routes, decision 110, `[lat, lon]`), derived on 13.12 by `research/new-runs/approx/` (read its README first: the control points, the camera fit, the corridors, the checks).

## Rules (read twice)

- **MTA's map is a protected illustration** (accuracy rule 2, decision 110). You may look at it (MTA's viewer `https://mta.ski/en/resorts/gudauri-kobi` and its maps page, filtered one name at a time; Pini also approved looking at pictures and exports on 13.12.2026) to understand where each item lies. **You never store, commit, publish or upload any MTA image, crop or pixel coordinate**: not in the repo, not in an Artifact, not in a docs file. Work in your scratchpad only. If you need to show a result, show **our own overlays** (our routes, our lift stations) and say in words or numbers where MTA's line is. Never trace MTA's line into our data.
- Nothing announced is called open or running. The new lifts, lighting and runs are "being built, per MTA".
- Do not touch Android or iPhone app code (other sessions own it). Data only, and only if the numbers justify it.

## What to do

1. **Get MTA's views** (Playwright Chromium is installed: `require('playwright')`; the viewer filters by name; if a host is blocked, tell the manager which one). One view per item at the highest zoom that keeps it whole, plus the Kobi inset for Kobi 3, plus the viewer's night-lighting and snowmaking layers (or filters) to see **which trails MTA marks lit and with snowmaking**. Pini's earlier exports said: night lighting on New Goodaura 3 and on Pirveli; snowmaking on seven trails. Our night item lights the real run `New Goodaura` only: check whether that is the right trail or a different one from the one MTA lights (the "New Goodaura 3" slope along the New Goodaura chair, ground-near the Goodaura gondola base).
2. **Register MTA's picture to the ground** the way the approx README did (a camera fit on the lift stations it lists; the leave-one-out error was 45 to 290 m, median about 160 m on the main view, with whole areas shifted by a similar amount). Recompute it yourself; report the error you get.
3. **Overlay, in your scratchpad only:** project `new-routes.json`, the night item's lit run(s) and the snow item's four runs through the fit into MTA's picture and look at them against what MTA draws. For each item give: the offset in metres on the ground of our start, middle and end from MTA's line (or its station icons for the lifts), which side of which known run it lies, and whether it is inside the fit's own error (then "consistent") or clearly outside (then "differs").
4. **Android and iPhone screenshots of the same items.** Android: run the existing `android-qa` part `redesign` (manual `scenario` input) on `main`, or use the newest tour shots (`shots/54` to `61` of run 49405335635, artifact 16818893193) and the "new this season" lens shot; iPhone: the `wn-lens-new-he-day.png` and `wn-tour-*` shots of `ios.yml` `shots=wn` (run 49407164831 or newer). For each item: where it falls relative to the same neighbouring lines (lift stations, runs, the hub) in MTA's picture, in the Android shot and in the iPhone shot. Rotation and scale are free; the order and the gaps between neighbours are not.
5. **Decide per item, with numbers:** "the same place on all three", "our data differs from MTA by X m, proposed correction", or "the apps differ from our data by X" (hand that last one to the manager, the iPhone session owns it).
6. **If the data must change** (a corridor is outside the fit's error, the night lighting is on the wrong run, the snowmaking list is wrong): fix it on `claude/new-items-vs-mta` by the same method as the approx README (our own terrain model, our own neighbours, rule 4 checks with `tools/newruns/checks.py`, `python3 tools/check-map-data.py`, bump `rev`), without any MTA pixel. Run the data tests and `tests` on the branch. Tell the manager what changes in the apps' bundled data (a rebuild of both apps is needed to show it).

## Report

`REPORT.md` in this folder (English, no MTA image, no pixel coordinate), and a message to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`) of at most ten lines: the table per item (offset in metres, consistent or differs), the lit and snowmaking trails MTA marks against ours, what you changed or propose, what you could not check. First report within about 90 minutes; Pini wants store builds today, so say at once if a data change is needed (it must merge before the final builds).
