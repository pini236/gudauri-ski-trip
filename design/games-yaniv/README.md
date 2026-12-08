# Yaniv with Assaf: the design folder (since 3.12.2026)

Design only (decisions 94 and 95); nothing under `site/`, `app/` or `server/` changed. Waiting for Pini.
The design itself, the screens and the open questions: `docs/handoff/2026-12-03-games-yaniv-design/DESIGN.md` (with `RULES.md`, `FIXTURES.md`, `CONTENT.md`, `HANDOFF.md` beside it).

- **Playable prototype:** https://claude.ai/artifact/DgN528b6mzD4bVizDykZys (private). Source `prototype/template.html` + `prototype/src/*`, built into `prototype/index.html` by `python3 design/games-yaniv/tools/build_proto.py`.
- **Canvas:** https://claude.ai/artifact/WhEKb7ivfPrg68nDi4mW94 ("Gudi: יניב"). Source `project/`, pictures `assets/` (uploads mapped in `assets.json`).
- **The score display (8.12.2026, proposal waiting for Pini):** the number wheels, `score/README.md` (playable https://claude.ai/artifact/3z4DcvvggdZD2EhJnoa3xs, stills https://claude.ai/artifact/UWXmLtxTwAhRJaACrfwU4L). The route below is today's display until he approves.
- **The look:** `DESIGN-LANGUAGE.md`, "ink on cloth and paper". Pini (3.12.2026): the games have their own language; nothing from the old site's look, no obligation to the app's.

## Files

| Path | What |
|---|---|
| `DESIGN-LANGUAGE.md` | the evening games' language: colour, type, the cloth, the cards, the stamps, light and motion; an offer to the explaining game and the hub |
| `SOUND-HAPTICS-PRINCIPLES.md` | the shared sound and haptic rules for all evening games (the explaining-game session reads it) |
| `MOTION.md`, `SOUND.md`, `HAPTICS.md` | Yaniv's full tables |
| `engine/yaniv.js` | the reference rules engine: pure, deterministic, about 250 lines |
| `engine/bots.js` | the five lift bots |
| `engine/cases.js` | rule cases written by hand |
| `engine/test.js` | `node design/games-yaniv/engine/test.js` checks everything (about 40 s); `--write` rewrites the fixtures |
| `fixtures/yaniv-rules.json`, `fixtures/yaniv-games.json` | the shared fixtures for the three platforms (move to `tools/fixtures/` at build time) |
| `prototype/src/game.js` | the table, the hand, the reveal, the scoreboard |
| `prototype/src/style.css` | the look: tokens in `:root` |
| `prototype/src/audio.js`, `fx.js`, `text.js` | synthesised sound and vibration; particles; every word and bot line |
| `tools/build_proto.py` | builds the one-page prototype (no pictures: everything is CSS and SVG) |
| `tools/play.js` | `node design/games-yaniv/tools/play.js games 4`: whole games in a phone-sized browser, fails on a console error; `shots <dir>`: a walk through one round |
| `tools/scenes.js`, `tools/shots.js` | one named scene per state; `node design/games-yaniv/tools/shots.js <dir> [scene ...]` renders stills at 390 x 844, double resolution. The canvas pictures come from here (`tools/assets.py`). |
| `previews/` | contact sheets to look at without opening anything |

## What is real and what is an example

Real: the rules, the scoring, the bots' behaviour, every motion length and curve, the sound and haptic events and their timing, the words.
Example: every score and hand in the stills (built by hand in `tools/scenes.js`); the names at the table in the room and scoreboard boards (invented, not the group's); the Russian and Georgian words (drafts no speaker has read).
Stand-ins: the sounds (synthesised; a real set is needed), the uneven edge of the stamps (a live filter; bitmaps in the build), the room boards (stills only; the prototype does not play rooms), the voice sheet (nothing is recorded).

## Known

- Never held on a phone: checked in a desktop browser at phone size, by script and in stills.
- The prototype saves the game in the browser at every turn and resumes it; "new game" in the pause sheet clears it.
- `tools/play.js` uses the pre-installed browser at `/opt/pw-browsers/chromium` (override with `CHROME`), and loads the fonts from Google Fonts.
- The canvas publish call: `root` = `design/games-yaniv`, `file_path` = `project/canvas.json`, the boards in `files`.
