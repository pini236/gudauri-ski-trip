# mountain-next: Gudi's mountain as a real-time, physically lit model (lab, 22.12.2026)

A capability test, asked for by Pini. **A design experiment only**: nothing in `site/` or `app/` uses it, nothing is deployed, and by rule 7 nothing is built from it before Pini approves.

Open: `python3 -m http.server` in this folder, then `index.html` (data loads with `fetch`). One finger moves, two turn, tilt and zoom; a tap on a run chooses it.

## Files
- `engine.js`, `shaders.js`: raw WebGL 2, no library. `app.js`, `index.html`: the screen, in the redesign's language (Heebo, glass, ink `#0E2233`, accent `#6B3FD4` / `#B79CFF`, the run colours of `peak.json`).
- `film.js`: the film as a pure function of time (`index.html?film`). `lab.html`: the engine alone.
- `tools/bake.py`, `tools/erode.cpp`: build `data/` (`WORK=<scratch dir> python3 tools/bake.py`, about 40 s). `tools/film.mjs`, `tools/page.mjs`, `tools/shot.mjs`: frames, a phone walk with a console check, stills.

## Real
Runs, lifts, stations, lengths and lift ride times (`runs-and-lifts.json`); drop from the elevation model; heights of the ski area (`terrain.json`) and 96 km of the Caucasus round it, Kazbek included (open Terrain Tiles on AWS); 41 buildings, footprints and heights (`buildings.json`); roads; the lit run in the data (Pirveli) and MTA's lit line New Goodaura 3 (approximate, `new-routes.json` `litLines`); the sun's place for 12.1.2027 at every hour, and the shadows it casts.

## Drawn, not measured
- Fine relief under 40 m (erosion simulation, high-pass, at most 24 m on steep rock, about 0.2 of that on gentle ground and almost none within 22 m of a run). Rock and snow texture, clouds, wind snow, stars.
- Night light is a drawn moon, not the moon of that date. The sea of clouds is a mood, not a forecast.
- Towers, cabins and chairs: look, number and spacing. Their speed is length / ride time where the data has it (5 m/s for Truso). Cabins are enlarged from afar so they can be seen. Lamps: spacing. The skier and the turns.
- Khada and the old Snow Park chair are shown, as in the site's data today.

## Not known
Not run on a real phone. Checked in headless Chromium with a software renderer, so frame rate, heat and memory on a phone are unmeasured; the page lowers its own resolution when frames are slow. Data: 5.3 MB. Taking it into the apps (Kotlin / Metal) needs the architect.
