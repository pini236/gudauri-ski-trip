# Games: the redesign canvas (since 3.12.2026)

**Canvas:** https://claude.ai/artifact/8ALs2VCjVg8fka18a2ECUE ("Gudi: משחקים"), a canvas of its own for the games (decision 94), separate from the app's redesign canvas so two sessions never write to one index.
**First round: the friends' descent, rethought and redesigned.** Design only; nothing under `site/`, `app/` or `server/` changed. Waiting for Pini.
Critique, the new experience and the screen list: `docs/handoff/2026-12-03-games-redesign-descent/DESIGN.md`. Builder notes: `HANDOFF.md` there.

**Playable prototype (feel only, not the build):** https://claude.ai/artifact/CusPJ6pgmEEYPRmCdM5DiE , source `prototype/template.html`, built into `prototype/index.html` by `tools/build_proto.py` (inlines `tools/render/data.js` and `engine.js`). Six levels, pause, sound switch, a direction switch and a bot. Tested in a phone-sized browser by script; not yet played by a person on a phone.

## Pages and boards

| Page | Boards |
|---|---|
| `sum` "הירידה: סיכום ושאלות" | `Main` (summary and six questions for Pini), `D01-Today` (critique of today's game), `W1-Day` (six runs, six lights), `W2-Cast` (the six skiers, poses, the dye line, the wave) |
| `flow` "הירידה: המסכים" | `S01` to `S06` (tile, first launch, first lip, run select, coat), `P1` to `P10` (play, storm, night, fall, pause, ghost), `F1`, `F2` (result), `E1`, `E2` (loading, records not saved) |
| `lang` "הירידה: שפות וטקסט גדול" | `L1-en-play`, `L2-ru-select`, `L3-ka-result`, `B1-big` |

## Files

- `project/`: the canvas source: `canvas.json` (the index), one `*.dc.html` per board (written by hand), `g.css` (shared styles; the redesign's tokens).
- `assets/`: the pictures the boards show; `assets.json` maps each to its upload on the canvas. A re-rendered picture is a new upload: repoint the boards.
- `tools/data.py`: real data for the pictures, from the repo only: the game's own run profiles, the skyline of each run to both sides from `site/data/terrain.json`, the six lights of `design/redesign/tools/peak.py`. Writes `tools/render/data.js`.
- `tools/select.py`: the five game runs projected on the app's painted mountain (`peak.py`, hero view). Writes `tools/render/select.js`. Needs numpy and Pillow; about 12 s the first time.
- `tools/render/engine.js`: **a design prototype of the new game** (world, physics, the line, the wave, the storm, a bot, the drawing). It drew every still. It is not the build.
- `tools/render/still.html`, `tools/shots.js`, `tools/shots-list.js`: one still per entry of the list, at 390 x 844 and double resolution. `node design/games-redesign/tools/shots.js design/games-redesign/assets [name ...]`.
- `tools/preview.py`, `tools/preview.js`: a local look at the boards as plain pages (the canvas itself is not opened).

## What is real and what is an example on the boards

Real: the run profiles, lengths, drops and altitudes, lift names, piste colours, the skylines, the sun's place and the light colours, the run lines on the mountain picture, that only Pirveli is lit.
Example: every score, time, star count, record and group place; the positions of jumps and zones (placed by rule in the prototype); the Russian and Georgian texts (unchecked).

## Known

- The stills in `assets/` were drawn before the push out of the gate was added to the engine (start speed 6, now 10); a re-render shifts the moments slightly.
- The boards were checked in a local render, not inside the canvas.
- Pictures are uploads of this canvas (`/_blob/<id>`); they do not resolve on another canvas.
- The publish call: `root` = `design/games-redesign`, `file_path` = `project/canvas.json`, the boards in `files`.
