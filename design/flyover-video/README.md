# Flyover video, made only in code (23.12.2026)

A vertical 20 s one-take flight down to New Gudauri for TikTok. Draft: nothing is posted, Pini approves the video and every caption. The rendered files are not in the repo (public repo).

**Real:** elevation (Copernicus GLO-30), winter snow, rock and forest (Sentinel-2, 11.3.2026), the run (`New Goodaura 1`, then `Goodaura 2` to the village, OSM), the New Goodaura lift line and stations, building footprints (`site/data/buildings.json`).
**Procedural or estimated:** lift tower positions (not mapped in OSM), detail finer than the data, facades, people, snow surface, tracks, edge poles, weather.

Credits needed when it is posted: "Contains modified Copernicus Sentinel data 2026", Copernicus DEM, (c) OpenStreetMap contributors.
Method and `lib.py`, `lut.py`: hoodini/logan-view (MIT), which adapts Squirrel View by Daniel Zambrini (MIT); see `LICENSE-logan-view` and `THIRD_PARTY_NOTICES.md`.

Order (Python 3.13; `pip install bpy opencolorio numpy scipy scikit-image opencv-python-headless OpenEXR Pillow rasterio pyproj`; `GDATA` sets the data folder): put the Copernicus tile N42 E044 in `data/dem.tif`, then `fetch.py`, `terrain.py`, `path.py`, `bake_people.py`, `lut.py -- data/agx.npz`, `shoot.py OUT FRAMES SPP SCALE` (resumable), `grade.py EXR PNG all`, `sound.py OUT.wav`.
