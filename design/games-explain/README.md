# `אליאס` (the explaining game) and the evening hub: design (since 3.12.2026)

Design only (decisions 94 and 95); nothing under `site/`, `app/` or `server/` changed. Waiting for Pini.
The design: `docs/handoff/2026-12-03-games-explain-design/DESIGN.md`. Builder notes: `HANDOFF.md` there. The look: `DESIGN-LANGUAGE.md` here (this game's chapter of the evening games' language, `design/games-yaniv/DESIGN-LANGUAGE.md` on branch `claude/games-yaniv-design`).

- **Canvas "Gudi: אליאס":** https://claude.ai/artifact/GAzNBDZ1Ls1nLm7S7yEbXa (57 boards on five pages).
- **Playable prototype (the reference for look, motion, sound and timing; not the build):** https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy . Hebrew, one phone; sound starts on the first tap; three clocks with a switch (setup, and the pause sheet mid-round). Played by script in a phone-sized browser with each clock (`tools/play.js`: two full games, four teams, one team, pause, the forfeit, the board, a forehead turn; no errors). Not yet played on a real phone.

The first round of this design (the app's glass over the painted mountain, a cable, the sunset as the clock, the name `תסביר`) was replaced the same day after Pini's rulings; it is in the branch history only.

## Pages and boards

| Page | Boards |
|---|---|
| `sum` "אליאס: סיכום, שעונים ושאלות" | `Main` (summary, six questions for Pini), `K0-Clocks` (the three clocks side by side, the recommendation), `M1-Motion`, `A1-Sound`, `X1-Access` (accessibility, edge cases, languages), `N1-Names` |
| `flow` "אליאס: המסכים" | `S1` to `S4` (setup, packs, settings), `H1` to `H6` (handover, count-in, stations, tie), `K1` to `K8` (each clock at the start or middle, in the last five seconds, and the snowball's end), `R1` to `R5` (stamp, streak, who guessed, review), `C1` to `C4` (route, winner), `E1` to `E10` (long and short words, three free skips, left hand, large text, no-words round, open word, one team, pause) |
| `fh` "על המצח" | `F1` to `F6` (landscape) |
| `night` "הערב, הלוח והמשימות" | `B1-Hub`, `B2-Board`, `B3-Forf`, `B4-ForfEdit`, `B5-Lang` (the hub in the other languages, a schematic), `B6-Night` (the 25 forfeits and 11 titles) |
| `packs` "החבילות" | `W1-Packs` (all 475 sample words), `W2-Forbidden` (the later pack's card) |

## Files

- `content/packs.json`: seven packs, 475 sample words (`words` = final candidates, `maybe` = need a decision). `content/night.json`: forfeit seeds, trip-board titles, fallback names. **No native reader has read them yet.**
- `prototype/src/`: `style.css` (the family's tokens and parts, and this game's), `body.html`, `sound.js` (WebAudio synthesis and vibration patterns), `app.js` (the game; `NAME` is the game's name in one place), `shots.js` (frozen states for stills). `prototype/index.html` is built from them (108 KB, no pictures).
- `tools/build_proto.py [--publish <path>]`: builds `prototype/index.html`; with `--publish` also writes the fragment the Artifact tool publishes.
- `tools/play.js`: the scripted play test (`CLOCK=run|pass|ball`). `tools/shots.js <out dir> [name ...]`: one still per frozen state (`?shot=<name>`), 390 x 844 at double resolution; it loads Rubik and Suez One from Google Fonts. Both need the repo's Playwright and `/opt/pw-browsers/chromium` (or `CHROME`).
- `tools/boards.py`: writes `project/` (the canvas index, `g.css` and every board) from the stills map `assets.json` and the content files. `tools/preview.py <out dir> [board ...]`: a local look at the boards as plain pages.
- `assets/`: the stills; `assets.json` maps each to its upload on the canvas.

## To change something

1. Edit `prototype/src/*` or `content/*`; `python3 design/games-explain/tools/build_proto.py`; `node design/games-explain/tools/play.js`.
2. Re-render the stills that changed (`tools/shots.js design/games-explain/assets <names>`), upload them to the canvas as assets, update `assets.json`, run `tools/boards.py`, publish the changed boards (`root` = `design/games-explain`, `file_path` = `project/canvas.json` or one board, the rest in `files`).
3. Publish the prototype again from the `--publish` fragment with the artifact's `url`.

## Known

- The three clocks and their switch are for Pini's choice; the product ships one (`HANDOFF.md`, section 6, lists every place the prototype is not the spec).
- Test-only switches of the prototype: `?fast=<seconds>`, `?seed=`, `?shot=`, `?top=`, `?clock=`.
- The boards were checked in a local render, not inside the canvas.
- The Yaniv numbers on the trip board are examples.
