# Small map crop: fit to the members (Android first)

Branch: `claude/group-location-android-4` from `origin/main`. Branch only, the manager merges. Model: Opus, medium effort. Not on a phone; nothing live.

## Why
The group box's small map (`LiveSmallMap`, `app/android/.../redesign/LivePeople.kt`) has a FIXED crop: `CROP_LAT 42.4800`, `CROP_LON 44.4930`, 6500 m tall (`mPerDp = 6500/hDp`, tile 104 dp tall). Circles may sit only from 12 dp below the top to 48 dp above the bottom (clear of the label), i.e. lat 42.4778 to 42.5024.
The group stays in New Gudauri and the village (lat about 42.457 to 42.471) and skis the Kobi side (42.5115 up to the Kobi top 42.5567). Both fall outside the band, so real members there are dropped from the small map (log: `redesign live smallmap N of M me runs R`, the QA seed shows 2 of 3 on `main`).

## What to build
1. A pure function (own small file, no Compose, unit tested): input = member points and my point (site metres, `data/Geo`), tile size in dp, minimum height (about 1.5 km), ski-area clamp (lat about 42.455 to 42.557), label band (bottom 48 dp reserved); output = centre and metres per dp. No points: today's fixed crop. One or two near people must not be over-zoomed (the minimum height).
2. `LiveSmallMap` uses it. Everything else in the small map stays as reviewed: same drawing, same runs, same label, same tap, circles pushed apart when they overlap.
3. Unit test with four cases: village only, Kobi only, village plus Kudebi spread, one person; plus an empty case (fixed crop).
4. QA: `LiveQa "box"` in `redesign/LiveGroupMap.kt` builds the stand-in members. Add scenes `box:village`, `box:kobi`, `box:spread`, `box:one`. Box scenes run in the `lang` part of `qa/run.sh` after `rd_live_start lang-live` and `qa.group admin`, with `people:group` opened first. Keep new scenes in `lang`, not `redesign3` (memory). Shots for the design reviewer.

## Do not
- Add nothing to `LiveMountain` (past ART's verifier size in R8 release builds); new logic goes in small functions.
- Change strings, the contract, the people-marks fixture or any iPhone file. The iPhone gets the same rule later through a shared fixture; do not add the fixture now.
- Touch `app/android/qa/run.sh` large-text wait (a separate QA fix on `claude/group-location-android-3b`, `6bedc13`, merged by the manager first); merge `origin/main` into your branch before the QA run.

## Report (at most 8 lines)
sha, run ids (`android` and `android-qa` lang), what the shots show (are all members inside in each scene, nothing under the label), anything not proven.
