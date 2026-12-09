# Store images report (9.12.2026)

Contact sheets: https://claude.ai/artifact/DpznhrUdVX2s8cZrYDTypP (also `sheet-*.png` here). Nothing uploaded, nothing on `main`.

## A. iPhone (`ios-store-shots` runs 48185207348 and 48191201432, green, branch `claude/store-images-relaunch`)
15 candidates per language (he, en, ru), both Apple sizes, from current `main` (1.2.1 plus the games port). `app/ios/qa/store/store.txt`:
- 08 is now the new games page. New: 10 menu, 11 ski pass, 12 recording card, and new-shell 13 run card, 14 lifts, 15 weather.
- **01, 03, 04, 05, 06, 07 are the older map and site-style pages** (old `map:`/`meet:`/`grp:` routes); the new-shell scenes 02, 09 to 15 are the current design. Recommended ten: 02, 08, 09, 10, 11, 12, 13, 14, 15 plus 07 or 03. Pini chooses.
- Yaniv table (16) and reveal (17) are written as `# WAIT art` comments, not run.
## B. Google Play
- How the 2.10 set was made: `design/round9/export.py` and `build5.py` (round 9 artifact, 1080x1920, five images, `docs/PLAY.md` line 158). Repeatable now: the `store` part of `android-qa` (`app/android/qa/run.sh`, function `store`) shoots nine 1080x1920 shots of the new design with a clean status bar, published in the `android-qa` release as `store-*.png`.
- Candidates (run 48185259981, parts `store,group,meet,gamesreview`): mountain, run card, sunset, night, morning, lifts sheet, trip pass, sample day, story (Hebrew only; the listing languages en/ru are not shot yet). The games page shot comes from `gamesreview` and is NOT store-ready (480 dp, system bar visible); the meetup shot is the old-style page. A proper games-page and group scene in `store()` is still to add.
- Yaniv scenes wait for the art.

## Update 9.12.2026 (main 74c53287 merged)
- iPhone: 17 per language (run 48198718428, green): added 16 Yaniv table and 17 Yaniv reveal (drawn court figures). Sheets `sheet-{he,en,ru}.png`.
- Play: `store()` now also shoots games page, Yaniv table, reveal. Run 48211943642 gave a good table and reveal; its games-page shot was a blank map (fixed in the script, not re-verified) and its mountain shot was bad. Runs 48206202434 and 48213333845 hit the 40-minute timeout (emulator "device away" after the day scene: the known film-memory leak on a loaded runner). Sheet `sheet-android.png` = the clean 2.12 run 48185259981 (shots 1-9) plus table and reveal from 48211943642. **Games-page Play shot is still missing**; it needs one clean run of the `store` part (or a small separate part), on a free runner.
