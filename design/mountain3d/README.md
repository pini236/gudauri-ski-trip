# The mountain, live: a new 3D model of Gudauri (demo)

One live demo, asked for by Pini on 31.12.2026: a 3D model of the mountain at another level, realistic first and breathtaking above all, in a different concept from today's. It is a web page that opens in a phone browser and moves with a finger. **The apps and the site are not changed by it.** Pini looks first and decides.

## The concept: one true day

The mountain is not a map you turn; it is a day you hold. Two concepts were written separately (a Fable agent and an Opus agent) and joined into one:

- A finger up or down moves the hour, sideways walks around the mountain, two fingers bring it closer. The clock pill jumps to the next great moment of the day.
- It opens inside a cloud (that is also the loading screen), rises out of it into the sunrise, and then the day runs by itself until a finger touches it.
- The signature is the evening: the last ray on Kazbek, one line of torches coming down from Kudebi, then the village lights, the floodlit runs, the snowcats and the stars.
- A tap shows the runs, drawn into the snow, and a run tells its length, its drop and **when the sun is on it that day**.
- Left out on purpose: low flight, motion blur, lens flare, falling snow, hints, music, labels on peaks.

## What exists today, and what is missing in it (repo audit, 31.12.2026)

| | Terrain | Light | Snow, rock, sky | Life |
|---|---|---|---|---|
| Site, `site/js/relief.js` (`R.View3D`, three.js r128) | one grid of 370 x 391 points, about 40 m apart | one sun and one sky light, no cast shadows, linear fog | one painted 2048 px picture over the relief, a box skirt at the edge | none |
| Android, `redesign/LiveRenderer.kt` (OpenGL ES 3) | the same 40 m grid, a ring of far mountains, a painted horizon strip | seven keys of the hour, a cast shadow per vertex, haze | five small textures | none |
| iPhone, `Map3D/` and `Stage/LiveStage.swift` (Metal) | mirrors Android | mirrors Android | mirrors Android | none |
| Flyover video of December, branch `claude/flyover-video` | Blender, offline, Copernicus and Sentinel-2 | path traced | photographed texture | boxes for houses and lifts |

It reads as a painted map: soft pastel snow, brown stains, coloured lines. Missing: fine relief, a real pattern of snow and rock, light with a physical base and moving shadows, light bounced between slopes, air, cloud, motion, buildings, lifts, people.

## What the best possible today looks like, and what was chosen

- **Renderer.** WebGL2 without a library, because it runs in every current phone browser and because its shaders translate almost line by line to OpenGL ES 3 (Android) and Metal (iPhone). WebGPU would add compute shaders but is not yet on every phone. A game engine (Unreal, Unity) would add its whole runtime to apps that have none of it; our estimate is tens of megabytes and up, not measured.
- **Photographed 3D (Google Photorealistic 3D Tiles and similar).** Needs a key and is billed per request; caching and offline use and the current price were not verified (their host is blocked from here). Whatever season it was photographed in, its light is baked into the picture, so it cannot run through a day; which season it shows over Gudauri was not checked.
- **Gaussian splats or photogrammetry from a drone.** The most real close up, but one light and one weather, hundreds of megabytes, and somebody has to fly there.
- **Chosen:** real elevation, real snow and rock pattern, and a light that is computed: the sun's true path, a physical sky, shadows and bounce light baked per point and hour, and a cloud sea baked as a real volume. 20 MB in all.

### Data, licence, cost

| Source | Used for | Licence and cost |
|---|---|---|
| Copernicus DEM GLO-30 | the relief, 30 m | free; the licence gives a worldwide right to reproduce, adapt and distribute and asks for its notice. Its full text was read only through search extracts (the host is blocked here), so **read it once in full before a store release** |
| Sentinel-2 L2A, clear winter and summer scenes | relief refined by shading to about 10 to 20 m, pattern of rock, forest and snow | free and open, also commercially, with the notice "Contains modified Copernicus Sentinel data" |
| USGS 3DEP lidar, 1 m, San Juan Mountains, Colorado | examples of fine alpine relief | public domain |
| Overture Maps and OpenStreetMap | footprints of houses, roads, lifts, runs | ODbL: notice "OpenStreetMap contributors", and a derived database that is published has to stay open |
| Ours, `site/data/` | runs, lifts, new lines | ours and ODbL |

Better data that can be bought (prices as published, not quotes):

| Option | Gives | Price found |
|---|---|---|
| Pléiades 50 cm tri-stereo, archive or new | true relief at about 1 to 2 m and a 50 cm picture | 37.50 or 62.50 dollars (the sheet of LandInfo, January 2026, does not state the unit clearly; taken as per km²), at least 25 km² from the archive and 100 km² new |
| Pléiades Neo 30 cm through UP42 | the same, finer | from 1,800 credits per km² archive, 2,600 new |
| WorldDEM Neo 5 m | relief at 5 m | from 750 credits per km² (UP42) |
| AW3D Enhanced 0.5 to 2 m | relief | by quote, at least 25 km² |
| A drone over the resort, photogrammetry | the truest relief, rock and houses | a day of flying with a permit |

Sources: [LandInfo rate sheet](https://landinfo.com/wp-content/uploads/Imagery_LandInfo_202601-1.pdf), [UP42 Pléiades Neo](https://docs.up42.com/data/pleiades-neo), [UP42 WorldDEM Neo](https://docs.up42.com/data/worlddem-neo), [Apollo Mapping on WorldDEM Neo](https://apollomapping.com/blog/new-pricing-dtm-options-and-accuracy-spec-for-5-m-worlddem-neo), [AW3D Enhanced](https://www.aw3d.jp/en/products/enhanced), [AW3D Standard](https://apollomapping.com/digital-elevation-models/aw3d-standard-dem), [Google 3D Tiles billing](https://developers.google.com/maps/documentation/tile/usage-and-billing). No downloadable 1 m model of Georgia was found.

## What is true here and what is not

True: the shape of the mountains down to about 10 to 20 m, where rock, forest and snow lie, the place, outline and height of the houses, every run and lift with its real line, the path of the sun on 12.1.2027, the hour at which every slope is lit, and the hours shown for a run.

Made for the picture, and to be said whenever the demo is shown:

- **Kazbek is taller by about 730 m** than in reality, and its ribs, cliffs and ice are deepened and partly simulated (`bake/kazbek.py`).
- **Detail finer than about 10 m is plausible, not measured.** It is built from the statistics of real alpine lidar in Colorado.
- The facades of the houses are a few types, not the real ones. Cabins, skiers, cars, snowcats and torches are staged.
- The sea of cloud is a mood, not a forecast. One of the two floodlit runs is only approximately placed (decision 110).
- The colours of every hour are composed by hand on top of the physical light (`bake/grade2.py`).

## How it is built

`bake/` (Python, run in a scratch folder with a virtual environment) makes `web/data/`; `web/` is the page. **`web/data/` is not stored in the repo** (20 MB, built from open sources). The order:

1. Sources: `dl_mid.py`, `s2get.py`, `list_s2.py` (Sentinel-2), `dem0.py` (Copernicus), `lid_get.py` (lidar), `ov.py`, `osmgeo.py` (vectors).
2. Relief: `sfs2.py` (shape from shading), `depit.py`, `amp.py` and `amp_mid.py` (fine relief), `rockfrac.py`, `forest.py`.
3. Winter surface: `surface.py` (3 m core), `surf_mid.py` (10 m), then `kazbek.py`.
4. Things: `wings.py`, `bheight.py`, `scene.py`, `ways.py`.
5. Light: `sunmap.py` (when the sun reaches every point), `aobake.py`, `sky.py` and `skyair.py`, `cloudtile.py`, then `grade2.py` writes the colours of the hours into `web/js/light.js`.
6. Packing: `encode_all.py`, `packbase.py`, and `manifest.sh` (writes `web/js/files.js`).

Three nested levels: 12.3 km at 3 m, 41 km at 10 m, 164 km at 80 m. Coordinates are UTM 38N metres from 42.51 N, 44.495 E.

`web/js/`: `gl.js` (WebGL helper), `data.js` (loading), `light.js` (sun, colours of the hour), `shade.js` (shared light and air), `terrain.js`, `shadow.js` (live shadows of the houses), `village.js`, `life.js` (lifts, skiers, lamps, torches, snowcats, cars), `clouds.js`, `ui.js` (fingers, clock, run sheet), `app.js` (the frame).

Looking without a phone (software rendering, slow): `shot.js` renders frames (`node shot.js out.png "t=1062&head=7"`), `set.sh` the fifteen pictures of the critic, `live.js` drives the page with fingers, `mem.js` counts graphics memory.

## The critic

A separate model that built nothing gets only the screenshots and answers two questions: is it breathtaking, and what looks fake. Round 1: 6 of 10. Round 2: 6 of 10, fourteen findings (foam instead of cloud, grey noon, soft Kazbek, bead chains at night, and more), all worked on.
