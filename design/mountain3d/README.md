# The mountain, live: a photographic 3D model of Gudauri (demo)

Work in progress (started 31.12.2026). A web page that renders the Gudauri massif for any minute of one winter day, moved with a finger.

- `bake/`: Python scripts that build the data (elevation, snow surface, rock, sun times, sky, scene) from open sources.
- `web/`: the page. Plain WebGL2, no library. `web/data/` is built by the scripts and is not stored in the repo.
- `shot.js`: renders frames without a phone (software WebGL).
