# Games page round 2: results, one rule, the cloth rise, the new-game button (manager, 8.12.2026)

Pini (8.12.2026): "add now, uniform across all games, and also the other two items". One brief for both platforms: P2-A (Android, `claude/games-page2-android`) and P2-I (iPhone, `claude/games-page2-ios`). Branch from `main`; push to your branch only; the manager merges. Sonnet, medium effort. English everywhere; product strings in the four languages (ru, ka unread drafts; אליאס is Hebrew and English only). Read first: `docs/handoff/2026-12-08-games-page-build/BRIEF.md` and your platform's report (`REPORT-ANDROID.md` or `REPORT-IOS.md`), `design/games-page/project/PL1-Platforms.dc.html`, `E1` to `E5`, `T1`.

## 1. Results, kept on the phone only (all of it new)
- **Yaniv** keeps `{played, phonePlayed, phoneWins}`: on a finished game, `played` +1; if the game was against the phone, `phonePlayed` +1 and `phoneWins` +1 when the human has the lowest total. **אליאס** keeps `{played, lastRoundWords}`: on a finished round, `lastRoundWords` = words guessed right in that round (zero is a result); `played` counts finished games.
- Stored with the other game prefs (the same place as the saved game), cleared with "delete my data" if that exists. **Never sent, never in a measurement event, never in a name or text event** (decision 55, architect condition 6).
- The five older games keep their Bests, untouched.

**Architect go (8.12.2026, `docs/ARCHITECTURE.md`), three points that bind you:** (1) `phoneWins` +1 only when the Yaniv engine's own `winner` (ties as the engine rules them) is the human seat, never a separate lowest-total check; a game the player left is not finished and counts nowhere (fixture section `counting`, test it). (2) Counters only, next to the existing game records and the saved game; never sent, never in measurement, Sentry or `submit_score`; no policy change. (3) They go when the app is deleted and with any in-app reset of game data; the iPhone אליאס saved game follows the same storage rule as Android.

## 2. One tile status rule for all seven games (both apps, same words)
Shared fixture **`tools/fixtures/games-status.json`** (written by the manager): priority is a saved game in progress, then the game's result line, then `לא שוחק`. Implement it as one pure function and test every case of the fixture (`cases`, `stamp` and `counting`) (same pattern as `GamesTilesTest` and `GamesPageTests`). Keys (new, replace the interim ones): `app.games_midgame`, `app.games_yaniv_won` (`ניצחת {0} מתוך {1}`), `app.games_yaniv_played` (`משחקים: {0}`), `app.games_alias_words` (`מילים בסיבוב האחרון: {0}`), existing `לא שוחק` string and `app.games_new`. Delete the interim keys of round 1 (Android `app.games_played_status`, iPhone `app.games_mid`, `app.games_played`) and use the same key names on both platforms; follow the repo's placeholder convention (see `app.cabin_best`). The `חדש` stamp ends at the first `game_start` of that game, on both platforms.

## 3. The front screen
- **The cloth rises:** opening Yaniv or אליאס from its tile, the game's cloth rises over the page (about 320 ms, from the tile's rectangle to full screen), as `PL1` says; back reverses it. With reduce motion (Android: animator scale 0 or the system setting; iPhone: `accessibilityReduceMotion`) it is a cross-fade. No new assets.
- **`ממשיכים` and `משחק חדש` side by side (E3)** when a saved game exists: Yaniv and אליאס on both platforms. Android adds the new-game button for both games (the setup already has continue); iPhone has it for Yaniv and **adds a saved game to אליאס** (Android already keeps one: `store.saveGame` in `ExplainScreen`), so E3 exists there too. `משחק חדש` asks nothing and discards the saved game.

## Not in scope
Rules, names, sounds, number wheels, the site (decision 102), the real box picture, new measurement events. Keep the interim `explain` key sets as they are.

## Checks and report
`python3 i18n/check.py`, `node tools/yaniv/test.js`, `node tools/explain/test.js`; Android: the `android` run on the branch (read only the FAIL lines); iPhone: `iOS` run, and `ios.yml` with `shots=games-review` on the branch (no Swift compiler in the cloud). Merge `main` before pushing; `strings.json` conflicts are merged key by key (keep both sides). If `claude/ios-games-qa-states` is already on `main`, keep its qa states working. `docs/PARITY.md` sections 27 to 29: update the rows, same commit. Report at most 8 lines: branch, head SHA, run ids, what was not tried on a phone.
