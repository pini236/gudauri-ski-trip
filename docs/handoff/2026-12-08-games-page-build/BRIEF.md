# Games page with seven games: builder brief (manager, 8.12.2026)

One brief for both platforms. P-A builds Android (`claude/games-page-android`), P-I builds iPhone (`claude/games-page-ios`). Branch only, never push to `main`; the manager merges after CI is green. Sonnet, medium effort. Everything you write is English; product strings follow the four-language rules (Hebrew written natively, short; ru and ka unread drafts, say so in the report).

## Read first (in this order, only these)
1. `docs/STATUS.md` (rules) and `CLAUDE.md` section "Mandatory".
2. `docs/handoff/2026-12-08-games-page-and-score/PAGE-HANDOFF.md` (the rules), `DECIDED.md`, `NAMES.md`.
3. `tools/fixtures/games-page-tiles.json` (the shared tile rule, 7 tiles in Hebrew, 6 elsewhere; you must pass it as a unit test on your platform).
4. `design/games-page/README.md`, boards `P1` to `P6`, `T1`, `E1` to `E5`, `N1` in `design/games-page/project/` (the canvas https://claude.ai/artifact/YNE5drsF8igwHKjGpsR3Kv is the visual reference).
5. `docs/handoff/2026-12-08-games-build/PLAN.md` (the architect's 11 conditions) and the finished reports: `YANIV-IOS.md`, the Android Yaniv and אליאס code under `app/android/` (games package) and `app/ios/Gudi/Games/`.

## What exists already (merged to `main`, not tried on a phone)
Both games are built on both platforms: Yaniv (engine on the shared fixtures, bots, six name sets, number wheels, real-cards board) and אליאס (engine on `explain-rules.json`, snowball clock, wheels, forehead mode). Each has only a **plain entry** today (Android route `games/yaniv`, iPhone route `game:yaniv`, and the same for אליאס). The old five games (descent, school, fresh snow, merge, snowball) are untouched.

## Your task
1. **The games page:** the last-played card plus a two-column grid; seven tiles in Hebrew, six in en, ru, ka (אליאס is Hebrew only, hidden elsewhere); order by last played, otherwise merge first, then yaniv, alias, then the rest in today's order; an odd tail becomes a full-width row; font scale above 1.3 (iPhone: an accessibility size) is one column of rows. Implement the rule as one pure function and test it against every case of `tools/fixtures/games-page-tiles.json`.
2. **Tiles:** picture, name, one status line (`משחק באמצע` with a dot, the last result, or the existing `לא שוחק`); the `חדש` stamp on yaniv and alias until their first play (stored on the phone beside `games_page.last_played`, a bitmap per language, no live font); press shrinks to 98 percent, no other motion; one accessibility item per tile (name, then status). Existing game ids and records stay unchanged.
3. **Pictures:** yaniv from `ArtYaniv`, אליאס from **`ArtAliasA` (our own red vector drawing) only**. The real box picture and any photo of it must never enter the repo or a build (architect condition 9; Pini accepted the legal risk for the name only, decision 105). Export as vector or as a 1x to 3x image; count the new bytes and report them (budget: new game assets in total at most 4 MB per app, fonts included).
4. **Entry screens E1 to E5:** tapping Yaniv or אליאס opens a front screen on the game's own cloth: back at the start side, stamp title, the mode switch (Yaniv `מול הטלפון` / `קלפים אמיתיים`; אליאס pass the phone / on the forehead), the setup, one primary button; a game in progress shows `ממשיכים` and `משחק חדש` first (E3); the last mode is remembered on the phone; the cloth rises over the page, reduced motion is a cross-fade. Reuse the setup, names and the real-cards board that Y-A and Y-I built; do not rebuild them. Hook the setup's existing controls into the front screen, and move the table limit (200 or 100) to the rules control if the earlier builder left it elsewhere.
5. **Names:** the picker of six sets and editable names already exist in each Yaniv setup; check they match `NAMES.md` and N1 (14 characters, an empty name restores the set's name or `שחקן N`), fix gaps. Names stay on the phone and are never measured (decision 55, architect condition 6).
6. **Strings:** new keys in `i18n/strings.json` (game names, `חדש`, `משחק באמצע`, mode labels, `ממשיכים` / `משחק חדש`, result status). Merge `main` before pushing and keep both sides of any conflict key by key (see `STATUS.md` log for how `strings.json` was merged); run `python3 i18n/check.py`. Do not run `tools/build-site-strings.py`; the site gets nothing (decision 102).
7. **Measurement:** no new event names. `game_start` and `game_end` already exist for both games; check the games page opens use the existing contract in `docs/GROWTH.md` and add nothing without a GROWTH row.
8. **Docs, same commit:** `docs/PARITY.md` section 28 (first row: the other six, five in en, ru, ka; new rows for the Yaniv and אליאס tiles, אליאס hidden outside Hebrew, the wide tail tile) and section 27 (the front screen with a mode switch); the site column is "not planned". A short report `docs/handoff/2026-12-08-games-page-build/REPORT-ANDROID.md` or `REPORT-IOS.md` (what was built, what was not tried on a device, bytes added). Do not edit `docs/STATUS.md` rows except your own; log line at most three lines.

## Checks before you report
- Android: the repo's Gradle unit tests run only on CI; push the branch and read the `android` run (status call or the FAIL lines, never full logs). iPhone: `ios.yml` on the branch (Linux logic tests plus the simulator build); the cloud has no Swift compiler.
- `python3 i18n/check.py`, `node tools/yaniv/test.js`, `node tools/explain/test.js`, `python3 tools/check-sounds.py`.
- Look only at screenshots of the screens you changed (the games page in Hebrew and English, one front screen). Fonts: Rubik and Suez One are already shipped for Yaniv; do not add more without telling the manager.

## Report to the manager (at most ten lines, then the file link)
Branch, head SHA, CI run ids and results, bytes added, what was not tried on a phone, and anything that needed a decision. Do not message on every step. The manager updates Monday.
