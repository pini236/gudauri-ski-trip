# The explaining game (`תסביר`) and the evening hub: design (since 3.12.2026)

Design only (decisions 94 and 95); nothing under `site/`, `app/` or `server/` changed. Waiting for Pini.
The design: `docs/handoff/2026-12-03-games-explain-design/DESIGN.md`. Builder notes: `HANDOFF.md` there.

- **Canvas "Gudi: תסביר":** https://claude.ai/artifact/GAzNBDZ1Ls1nLm7S7yEbXa (52 boards on five pages).
- **Playable prototype (the reference for look, motion, sound and timing; not the build):** https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy . Hebrew, one phone; sound starts on the first tap. Played by script in a phone-sized browser (`tools/play.js`: two full games, four teams, one team, pause, the forfeit, the board, a forehead turn; no errors). Not yet played on a real phone.

## Pages and boards

| Page | Boards |
|---|---|
| `sum` "תסביר: סיכום ושאלות" | `Main` (summary, six questions for Pini), `M1-Motion`, `A1-Sound`, `X1-Access` (accessibility, edge cases, languages), `N1-Names` |
| `flow` "תסביר: המסכים" | `S1` to `S4` (setup, packs, settings), `H1` to `H6` (handover, count-in, stations, tie), `R1` to `R8` (the round, who guessed, review), `C1` to `C4` (cable, winner), `E1` to `E11` (long and short words, black team, three free skips, left hand, large text, no-words round, open word, one team, pause) |
| `fh` "על המצח" | `F1` to `F6` (landscape) |
| `night` "הערב, הלוח והמשימות" | `B1-Hub`, `B2-Board`, `B3-Forf`, `B4-ForfEdit`, `B5-Lang` (the hub in the other languages, a schematic), `B6-Night` (the 25 forfeits and 11 titles) |
| `packs` "החבילות" | `W1-Packs` (all 475 sample words), `W2-Forbidden` (the later pack's card) |

## Files

- `content/packs.json`: seven packs, 475 sample words (`words` = final candidates, `maybe` = need a decision). `content/night.json`: forfeit seeds, trip-board titles, name proposals. **No native reader has read them yet.**
- `prototype/src/`: `style.css`, `body.html`, `sound.js` (WebAudio synthesis and vibration patterns), `app.js` (the game), `shots.js` (frozen states for stills). `prototype/index.html` is built from them.
- `tools/scene.py`: the app's painted mountain (`design/redesign/tools/peak.py`, hero view) in four evening lights, the picture's ridge line and the lifts Pirveli, Soliko, Kudebi projected on it. Writes `assets/mtn-*.jpg` and `tools/scene.json`. About a minute; needs numpy and Pillow.
- `tools/build_proto.py [--publish <path>]`: builds `prototype/index.html` (one self-contained page for local use); with `--publish` also writes the fragment the Artifact tool publishes.
- `tools/play.js`: the scripted play test. `tools/shots.js <out dir> [name ...]`: one still per frozen state (`?shot=<name>`), 390 x 844 at double resolution. Both need the repo's Playwright and `/opt/pw-browsers/chromium` (or `CHROME`).
- `tools/boards.py`: writes `project/` (the canvas index, `g.css` and every board) from the stills map `assets.json` and the content files. `tools/preview.py <out dir> [board ...]`: a local look at the boards as plain pages.
- `assets/`: the four mountain pictures and the stills; `assets.json` maps each still to its upload on the canvas.

## To change something

1. Edit `prototype/src/*` or `content/*`; `python3 design/games-explain/tools/build_proto.py`; `node design/games-explain/tools/play.js`.
2. Re-render the stills that changed (`tools/shots.js design/games-explain/assets <names>`), upload them to the canvas as assets, update `assets.json`, run `tools/boards.py`, publish the changed boards (`root` = `design/games-explain`, `file_path` = `project/canvas.json` or one board, the rest in `files`).
3. Publish the prototype again from the `--publish` fragment with the artifact's `url`.

## Known

- Test-only switches of the prototype: `?fast=<seconds>`, `?seed=`, `?shot=`, `?top=`.
- The boards were checked in a local render, not inside the canvas.
- The Yaniv tile on the hub and the Yaniv numbers on the trip board are placeholders until the Yaniv session supplies them.
- Where the prototype is not the spec: `HANDOFF.md`, section 6.
