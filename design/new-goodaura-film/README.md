# New Goodaura, a first-person run (film from code)

A 48 second, 1920x1080, 30 fps ride down the whole mapped line of New Goodaura (700 m), as if filmed by a skier, on a clear 10 January at about 11:15. Pini asked for it on 23.12.2026. Everything is code: Blender Cycles on the CPU, no stock pictures, no generated pictures. The method follows the `blender-code-film` skill of https://github.com/hoodini/logan-view (MIT); no code was copied from it.

The video itself is not in the repo (size). It was sent to Pini in the session.

## What is real and what is modelled

| Real, measured | Modelled by us, not measured |
|---|---|
| Terrain and every mountain in view: Copernicus GLO-30 | Detail finer than about 10 m: groomer ribs, ski tracks, snow banks, lumps |
| Where there is snow and rock: Sentinel-2, 7.1.2026 | Width of the run, the marker poles and their places |
| The run's line and the lifts' lines: `site/data/runs-and-lifts.json` | Pylon places, chair and cabin shapes, spacing, how many people ride |
| Building outlines at New Gudauri: `site/data/buildings.json` | Building facades, the hut, all skiers, clouds, sound |
| Sun position for the date and hour | |

The reference video (https://youtu.be/VoCR-h_-VKg) could not be watched: YouTube asks automated viewers to sign in, and that was not bypassed. Only its public still images, and those of seven other Gudauri videos, were looked at. None is stored here.

Not for the map: nothing here is a source for `site/data` (accuracy rule 1).

## Run it

```
python3 -m venv venv && . venv/bin/activate && pip install -r requirements.txt
GOODAURA_WORK=/some/folder src/make.sh
```

About 5 GB of working files. The render took about 13 s a frame on 4 CPU cores (about 5 hours in all) and resumes after a stop.

| File | What it does |
|---|---|
| `fetch.py`, `geo.py` | Download height and satellite, build the 10 m ground and its colour |
| `path.py`, `bake.py`, `snow.py` | The run line, the tracks in the snow, the snow surface per frame |
| `ride.py` | The skier's path, speed and head movement |
| `sky.py`, `scene.py`, `things.py`, `skier.py`, `shapes.py` | Light, terrain, lifts, village, poles, people |
| `dn.py`, `finish.py` | Noise removal, haze, sky, camera look |
| `sound.py` | Wind and skis, synthesised |

Credits to show with the film: Copernicus DEM GLO-30 (ESA, Airbus), contains modified Copernicus Sentinel data 2026, map data © OpenStreetMap contributors.
