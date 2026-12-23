# New Goodaura, the run as a film

A helmet camera ride down New Goodaura (from the Kikilo base station to the village), 47.6 seconds, 1280x720 at 25 fps, built entirely in code: `bpy` (Blender Cycles) renders, NumPy builds the ground, the snow, the people and the sound. No AI video, no downloaded models or pictures. Not part of the site or the apps.

The method follows the skill `blender-code-film` in https://github.com/hoodini/logan-view (MIT); no code was copied from it.

## What is real and what is reconstructed

| Part | Source |
|---|---|
| Line of the run, lifts, buildings | our own `site/data/runs-and-lifts.json` and `buildings.json` (OpenStreetMap, ODbL) |
| Shape of the mountain, the skyline | public elevation tiles (Terrarium, SRTM), about 30 m between points |
| Light | sun at azimuth 143, elevation 23, set by comparing shadows with the reference video; the Atrium hotel's shadow falls on the run where it does there |
| Order of the places, snow surface, signs of life | a helmet camera video Pini supplied, watched frame by frame every 2 seconds; not in the repo |
| Relief finer than 30 m, rocks, gullies, snow walls | computed, plausible, not measured |
| Lift tower positions, facades, people | approximate, by eye from the video; the towers are **not** map data and must not enter `site/data` |
| Sound | synthesised (wind, skis, edges, lift hum, voices) |

## Run

```
python3.13 -m venv v && v/bin/pip install bpy numpy scipy numba opencv-python-headless OpenEXR scikit-image
PY=$PWD/v/bin/python FILM_WORK=$HOME/new-goodaura-work ./make.sh        # or ./make.sh "5 7" for some of the shots
```

About three hours on four cores without a graphics card. Finished frames are skipped, so it can be stopped and started again. Working files and the film stay in `FILM_WORK`, never in the repo.

## The unbroken ride

`full/` renders the same run as one take, 2 minutes 12 seconds, with no cuts: one clock for the camera, the skiers and the lifts (`full.py`), rendered in nineteen pieces that share their snow and dissolve into each other over eight identical frames (`join_full.py`). `full.py plan` checks that nobody passes through the camera or another skier. Its own `snow.py` and `things.py` replace the ones above, because the snow has to agree between pieces. Run `./full/make.sh` after `./make.sh`.

## Files

`geo` projection, elevation, our map data; `world` the route and the shaped piste; `terr` mountain mesh and material; `flute`, `wild` avalanche gullies and off piste tracks; `snow` corduroy and ski tracks; `sky`, `cloudfix` sky; `people` skiers; `things` lifts, hotels, stations; `film` the eight shots; `grade` haze, motion blur, colour; `sound` the sound track.
