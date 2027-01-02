# The mountain, live: a new 3D model of Gudauri (demo)

One live demo, asked for by Pini on 31.12.2026: a 3D model of the mountain at another level, realistic first and breathtaking above all, in a different concept from today's. It is a web page that opens in a phone browser and moves with a finger: https://claude.ai/artifact/NWPg7UeE2af1NS1uKcGEdF (private to Pini until he shares it). **The apps and the site are not changed by it.** Pini looks first and decides.

**State (2.1.2027): stopped at Pini's word, as it is.** What is still not good enough is listed at the end, under "Where it stopped".

## The concept: one true day

The mountain is not a map you turn; it is a day you hold. Two concepts were written separately (a Fable agent and an Opus agent) and joined into one:

- A finger up or down moves the hour, sideways walks around the mountain, two fingers bring it closer. The clock pill jumps to the next great moment of the day.
- It opens inside a cloud (that is also the loading screen), rises out of it toward Kazbek in the first light, and then the day runs by itself until a finger touches it. Left alone it also dives twice: to the skiers at noon and to the lit village in the evening.
- Pinch, or two taps, come up to 14 times nearer: houses, balconies, chairs with people on them, tracks in the snow.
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
- **Chosen:** real elevation, real snow and rock pattern, and a light that is computed: the sun's true path, a physical sky, shadows baked per point and hour, light bounced between slopes worked out live, and a sea of cloud that is a real volume. 24 MB in all.

### Data, licence, cost

| Source | Used for | Licence and cost |
|---|---|---|
| Copernicus DEM GLO-30 | the relief, 30 m | free; the licence gives a worldwide right to reproduce, adapt and distribute and asks for its notice. Its full text was read only through search extracts (the host is blocked here), so **read it once in full before a store release** |
| Sentinel-2 L2A, clear winter and summer scenes | relief refined by shading to about 10 to 20 m, pattern of rock, forest and snow | free and open, also commercially, with the notice "Contains modified Copernicus Sentinel data" |
| Sentinel-2, one picture of a real sea of cloud over Georgia (tile 38TMM, 4.11.2025, a window of 12 km) | the form of the cloud sea: cells, cracks and wrinkles | as above, with the notice "Contains modified Copernicus Sentinel data 2025" |
| USGS 3DEP lidar, 1 m, San Juan Mountains, Colorado | examples of fine alpine relief | public domain |
| USGS 3DEP lidar, 1 m, Teton Range, Wyoming (project `WY_GrandTetonNP_D22`) | shapes of real rock walls: Kazbek's face, and the rock bands on every steep slope | public domain |
| Overture Maps and OpenStreetMap | footprints of houses, roads, lifts, runs | ODbL: notice "OpenStreetMap contributors", and a derived database that is published has to stay open |
| Yale Bright Star Catalogue, the JSON edition by Bretton Wade | 7,918 real stars: place, brightness, colour | the catalogue is public data; the edition is MIT (copyright 2016 Bretton Wade), its notice is in the page |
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

True: the shape of the mountains down to about 10 to 20 m (the 30 m elevation model, sharpened by the shading in satellite pictures), where rock and snow lie, the place, outline and height of the houses, every run and lift with its real line and both its stations, the path of the sun on 12.1.2027, the hour at which every slope is lit, the hours shown for a run, and the stars of that night.

Made for the picture, and to be said whenever the demo is shown:

- **Kazbek is 730 to 800 m taller** than in reality, and the ridges behind it to the east are raised with it (`bake/kazbek.py`). **Its walls, buttresses and couloirs are not Kazbek's own:** they are the shapes of a scanned American range (the Tetons), laid on Kazbek's large form (`bake/kzhero.py`).
- **The rock on steep slopes around the ski area is borrowed too.** Where rock shows is real (from the satellite pictures and the slope); the shape of the ribs and ledges comes from the same scan (`bake/crag.py`).
- **Detail finer than about 10 m is plausible, not measured in Gudauri.** It is built from the statistics of real alpine lidar in Colorado, and runnels, drifts, tracks and the pattern of rock are simulated. Forest above about 1,700 m was taken out of the picture of the satellite where it was only shade.
- The facades, lift stations, towers, chairs and cabins are generic types, not the real ones. Skiers, cars, snowcats and torches are staged.
- The moon is a crescent one fifth lit on the true side of the sky, as on that evening, but it stands still; it is drawn only 4 degrees above the horizon so that it is in the picture, and its light comes from 17 degrees. The real one is 35 degrees high at 18:40 and 22 at 20:15 (worked out here with a short formula, not looked up).
- The sea of cloud is a mood, not a forecast. Its form is real but from another day and place: a cloud deck over Georgia photographed by satellite on 4.11.2025, its height worked out from its light, then calmed into the nearly level fog of a winter valley (`bake/cloudreal.py`, `bake/cloudcalm.py`). One of the two floodlit runs is only approximately placed (decision 110).
- The colours of every hour are composed by hand on top of the physical light (`bake/grade2.py`).
- **Not measured: speed on a real phone.** This environment has no graphics card, so every picture was drawn by software. The page lowers its own sharpness when a phone is slow. It holds about 0.60 GB of graphics memory, which an old iPhone may refuse; when a phone closes the page for want of memory, or takes its graphics away, the next start uses half-size textures for the snow's fine relief and the ski tracks (about 0.40 GB, the same picture to the eye; `?lite=1` forces it).

## How it is built

`bake/` (Python, run in a scratch folder with a virtual environment) makes `web/data/`; `web/` is the page. **`web/data/` is not stored in the repo** (24 MB, built from open sources). The order:

1. Sources: `dl_mid.py`, `s2get.py`, `list_s2.py` (Sentinel-2), `dem0.py` (Copernicus), `lid_get.py` (lidar), `ov.py`, `osmgeo.py` (vectors), the star catalogue.
2. Relief: `sfs2.py` (shape from shading), `depit.py`, `amp.py` and `amp_mid.py` (fine relief), `rockfrac.py`, `forest.py`, `forestfix.py`.
3. Winter surface: `surface.py` (3 m core), `surf_mid.py` (10 m), then the rock: `tet_get.py` (the scan), `kzhero.py` and `kzpack.py` (Kazbek and its close picture), `midpack.py`, `crag.py` with `cragcore.py` and `cragmid.py` (rock on every steep slope), `rockclean.py` (lone specks of rock on smooth snow go, above all beside houses), `packrelief.py core mid`.
4. Things: `wings.py`, `bheight.py`, `scene.py`, `ways.py`, `stars.py`.
5. Light: `sunmap.py` (when the sun reaches every point), `aobake.py`, `packlight.py`, then always `penumbra.py core mid far` (how soft every shadow's edge is, by the distance to the ridge that throws it), `rocktile.py` (rock seen from close), `wallbake.py` (a tile of the scanned wall itself, for all rock from near to far), `snowbake.py .25 3`, `snowbake2.py` and `snowpack.py` (a tile of the small forms of open slopes, from the same scan, as snow would leave them), `sky.py` and `skyair.py`, and `grade2.py`, which writes the colours of the hours into `web/js/light.js`.
   The cloud: `sea_list.py`, `sea_scan.py`, `sea_win.py`, `sea_view.py` (find a deck of cloud among the satellite pictures), `cloudreal.py` (close a window of it into a tile and work out its height from its light), `cloudcalm.py 49_90_42 E 30 .7,1.,.85,.50,.36,.26,.16 260` (slow swells, shallow hollows, little that is small), `cloudpack.py E`.
6. Packing: `packbase.py`, `pack64.py`, and `manifest.sh` (writes `web/js/files.js`). Step 3 and 5 pack their own files; `encode_all.py` is the older packer and must not be run over them. From the scan to the last file the chain is one script, `rebake.sh`.

Three nested levels: 12.3 km at 3 m, 41 km at 10 m, 164 km at 80 m. Coordinates are UTM 38N metres from 42.51 N, 44.495 E.

`web/js/`: `gl.js` (WebGL helper), `data.js` (loading), `light.js` (sun, colours of the hour), `shade.js` (shared light and air), `terrain.js`, `shadow.js` (live shadows of the houses), `village.js` (houses and lift stations), `life.js` (lifts, skiers, lamps, torches, snowcats, cars, run map), `clouds.js`, `stars.js`, `ui.js` (fingers, clock, run sheet, the day that runs by itself), `app.js` (the frame).

### How each part gets its look

- **Light.** The sun's true path on 12.1.2027; toward noon, only where the camera has the sun behind it, the light on the snow is turned up to 50 degrees aside, or the slopes would have no form. When the sun reaches a point is baked per point (two intervals a day), so every shadow in the day is right and costs one texture read. Light bounced between slopes is worked out live in a 40 m map. The colours of sky, sun and shade for every hour were composed by hand over a physical sky and are blended by the minute.
- **Snow.** Real relief; on open slopes the small forms of real ground (twenty slopes of the American scan, smoothed as snow smooths them, laid down the slope and along the wind), on flatter ground the wind's drifts; soft shadow edges with a light hem; shade that is warmer beside sunlit snow. Every run knows how far along it and how far across it each point lies (`TER.runs`, a small table made at the start from the real lines), so the passes of the groomer and the tracks of skiers follow it through every bend. A run is groomed smooth at night and is cut up through the day. Under houses, lift towers and people lies a small shade of contact (`LIFE.feet`).
- **Rock.** The shapes of a scanned alpine range, fitted to each slope by its steepness and direction: walls, ribs, ledges that hold snow, gullies. On Kazbek the rock of each height has its own face: broken walls below, clean ribs and facets above. A tile of the scanned wall, turned to the way down of each slope, gives the faces, clefts and snowy ledges that the relief is too coarse for; from close a second rock tile joins in, and every outcrop dissolves into ribs and stones instead of ending in a line. Far crests get finer triangles than their distance asks for, because they stand against the sky.
- **Shadow edges.** Sharp beside the ridge, wide far from it, somewhat wider than in nature because that reads better on a phone.
- **Runs on the map.** One constant colour each (green, blue, red, black as on the official map) with a thin pale edge, at every hour.
- **Houses.** Muted colours, window frames, glass that mirrors the sky by day and shows a lit room by night, snow with rounded eaves, a bank of snow at the foot, lamp light only near a lamp.
- **Cloud.** The form is a real one (see above), calmed to slow swells. At half the pixels the eye marches into the volume and learns how much fog there is, how far away it begins, and its light: how far the swells before it stand in the sun, how its skin leans to the sun, how open it lies to the sky. The side away from the sun is never dark, because light wanders through a cloud. Then, at full sharpness, only a breath of light on the small woolly forms of its skin is added. Over land thin cloud is a veil; the shore pours through the Cross Pass. The inside of the cloud is the loading screen: at the start the veil sinks past the eye and Kazbek's summit comes out of it first.
- **Night.** 7,918 real stars in their place, size and colour; the moon; windows that change through the evening, each village glowing into the cloud; two floodlit runs, eight snowcats with warm light ahead of them, cars, one train of torches from Kudebi at 17:47 to 18:36.
- **Close up.** Pinch or two taps come to 14 times nearer: every house with its real outline and height, balconies, parked cars, skiers, chairs with people on them, lift stations.
- **Left alone, the day runs by itself** and dives twice: at noon to the skiers, in the evening to the lit village. One finger takes over at once.

Looking without a phone (software rendering, slow): `shot.js` renders frames (`node shot.js out.png "t=1062&head=7"`), `set.sh` the eighteen pictures of the critic, `film.js` the day that runs by itself, `live.js 1`, `live.js 2` and `live.js 3` drive the page with fingers (three parts that can run side by side), `mem.js` counts graphics memory, `shot.js "out.png|t=780&head=7&p0=486&p1=966" --dpr=.4 --eval=probe/pop2.js` looks for jumps of light in a third of the day (then 966 to 1446 and 1446 to 1926; the three can run side by side), `--eval=probe/perf5.js` shows which part of a frame costs most (by software, so only the proportions mean something).

## The critic

A separate model that built nothing gets only the screenshots and answers two questions: is it breathtaking, and what looks fake. A fresh one every round, at maximum effort.

| Round | Breathtaking | Believable | What held it back, and was worked on next |
|---|---|---|---|
| 1 | 6 | (one mark) | first light, first cloud |
| 2 | 6 | (one mark) | foam instead of cloud, grey noon, soft Kazbek, bead chains at night |
| 3 | 7.5 | 6.5 | cloud looks solid, floodlights too early, shade too pale |
| 4 | 7 | 6.5 | cloud edges, rock in specks, dashes in the snow |
| 5 | 7 | 6 | the cloud is a surface, nothing is dark, Kazbek does not outshine its sky |
| 6 | 8 | 6.5 | finer lumps in the cloud, snow surface at noon, rock in strips, night lights |
| 7 | 7 | 6 | Kazbek's rock painted rather than built, cloud without contrast, snow with swirls from close |
| 8 | 7.5 | 6.5 | the cloud like fleece, ink holes, rock without ledges, white rims round the houses |
| 9 | 7.5 | 6.5 | the cloud still not a cloud (rebuilt after this round from a real one), snow like a fingerprint from close, far peaks in two flat tones, floodlights and torches |
| 10 | 7 | 6.5 | the cloud too hard, like snow or whipped cream (made into soft vapour after this round); dusk and night flat; light sources like beads and ribbons; brushed snow and soft rock from close |

Round 11 was not run: Pini asked to stop on 2.1.2027. What was changed after round 10 (the cloud as vapour, real small forms on open snow, brighter dusk and night, flood pools, torches in groups, snowcat light that follows the ground, single ski tracks, darker cracked rock from close) **was looked at only by the one who built it, not by a critic.**

## Where it stopped (2.1.2027)

Still not good enough, strongest first:

1. **Close range by day.** Houses read as good models, not as New Gudauri: generic facades, white roads and yards that should be ploughed grey, no dark line where a wall meets the snow, no smoke or steam, nobody at the foot of the lifts. Lift stations, chairs and cabins are simple generic shapes. Photos of the real ones would change this most.
2. **Steep snow at middle distance** still looks brushed in places (10:40 close up, the slope under the village).
3. **The golden hour** could be brighter and warmer: sunlit snow at 17:02 measures about (219,186,170), the critic wanted about (250,228,200).
4. **Small things:** the floodlit runs are slightly smoky from close, the near spur at 09:05 is a smooth plane, the run lines on the map are pale, the crescent is a little graphic.

Checked on the final version: loads and turns under a finger in the viewer's own frame at phone size, no errors; graphics memory 602 MB (442 MB with the lighter textures). Every gesture (the hour, the ring, pinch, one and two taps, a finger during a dive, the clock) on the page itself with no errors; the whole day in steps of three minutes without a jump of light (one was found and mended: at 18:13 the sea of cloud turned bright at once when the moon took over from the sun). **Never checked: a real phone** (speed, heat, memory).
