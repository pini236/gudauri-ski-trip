# Games fixes round: a session Pini sends fixes to (manager, 8.12.2026)

Pini (8.12.2026): "I want a session for a round of fixes that I send." He tests the new games (Yaniv, אליאס, the games page) on his Android and iPhone and writes the fixes to this session, in Hebrew, in the app. This session is the one place for them. Model: Sonnet, medium effort. No agents, no Fable (Pini: do not open it for nothing).

## For every fix Pini sends
1. **Write it first** as a row in `LEDGER.md` (same folder): id `G-n`, platform (android, ios, both), area, what Pini saw or wants (one line, English), type (bug, text, parity, design, idea), state.
2. **Echo it back** to Pini in one or two plain Hebrew lines, so he sees it was understood. Hebrew only in replies to Pini; no Hebrew and English in one sentence.
3. **Decide who fixes it:**
   - Small bug, text, rule or logic, either platform: fix it yourself on `claude/games-fixes-round` (from `main`), push after each fix, mark the row IN-BRANCH with the SHA.
   - Visual precision, motion or new design (wheels, snowball clock, tile art, cloth rise, anything that changes how a screen looks): do not build it. Mark the row DESIGN and send the manager one line (`session_01SJ69hvPgsv988fpVSzFq8z`); the design session `session_017QrNwAeY4ySMSgymoTNQ1e` owns `games/yaniv/` and `game/explain/` visuals, the tile pictures and the cloth rise until it reports. Rule 7 applies: a changed look goes to the canvas and waits for Pini.
   - An idea for later: row IDEA, and one line in `docs/ROADMAP.md` small items.
4. **Reconcile before every build** the manager asks for: every row has a state and nothing Pini sent is missing.

## Rules
- English everywhere except replies to Pini. Product text in four languages (אליאס: he and en); `python3 i18n/check.py`; `strings.json` conflicts merged key by key.
- Android: `./gradlew` runs only on CI; read only the FAIL lines of the `android` run. iPhone has no Swift compiler here; the `iOS` run is the first compile.
- No new measurement events; names and results are never sent. The real אליאס box picture stays out of the repo and every build. Nothing goes to a store without Pini.
- Merge `origin/main` before every push; the manager merges your branch after CI is green.
- Usage: the account hit its 5-hour limit once today. Push often, do not poll CI, do not read whole files.
- Update `docs/STATUS.md` (a log line of at most three lines) when a batch is pushed; register nothing else.
- Report to the manager at most 8 lines when Pini says the round is done: branch, head SHA, run ids, rows fixed, rows waiting and why.
