# Capability test: "the storm that builds the mountain" (21.12.2026, version 2 on 22.12.2026)

A test of one model for Pini, not a decided promo. 19.5 s, 1080x1920, 30 fps, H.264, with sound. Branch only: not merged, not posted.

**Film:** a snow storm in the dark; the storm blows and the real mountain of Gudauri rises out of flat snow; the real runs light up from the summit down; a skier drops Tatra 2, takes off in slow motion against the sunrise; the camera lifts and the descent stays as a line on the mountain; the mountain bursts into snow and the snow becomes the name.

**Version 2 (Pini: the opening snow and the skier, his look and his skiing, were weaker; too much movement):** the opening is a night storm at a person's scale (wind about 8 m/s, flakes in focus and out of it, sheets of blown snow lit from behind). The skier is rebuilt: joints placed by two-bone inverse kinematics, cloth, pack, goggles, boots, shaped skis, a cast shadow. He skis 15 to 21 m/s with a turn every 1.5 s, leaning by the force of the turn; the camera follows a smoothed line with almost no shake. The descent got one more second.

**Everything is code.** No footage, no generated pictures, no 3D models, no samples. `shaders.js` (WebGL2: ray-marched terrain, a distance-field skier, up to 131,072 snow grains, motion blur, bloom), `film.js` (timeline, camera, light, words), `audio.py` (all sound synthesised with numpy, so no rights to clear), `prep.py` (inputs from `site/data/`).

## What is real and what is drawn

- Real, from `site/data/`: the elevation model, every run line and its colour, the lift lines, the line of Tatra 2 (`research.conf` high, blue).
- Drawn: heights x1.3, small relief and rock texture away from the runs (the model is a 40 m grid), the far ridges, the sea of cloud, the light, the skier and his speed, the whole descent line in the last shot (its weave around the run's centre and its speed colours are drawn, not a recording), cabins on the cables (chairs are drawn as the same light), the dashes at the run's edge.
- Khada and the old Snow Park lift are left out (reported dismantled). Tatra 3, Kobi 2 and Kobi 3 have no measured line, so they are not drawn and nothing says "all the runs".

## Words, and what each rests on

| Text | Source |
|---|---|
| `טסים לסקי בגודאורי?` / `גאורגיה` | the place |
| `זה ההר` / `אלה המסלולים` | elevation model and run lines in `site/data/` |
| `Tatra 2 · מסלול כחול` | `runs-and-lifts.json`, high confidence; also in MTA's list (`trail_keys.ts`) |
| `אתם גולשים` / `האפליקציה מקליטה` | recording is in both store apps (`docs/STATUS.md`, `app.rec_*`) |
| `ובסוף היום רואים הכול` | the day on the mountain (decision 84) |
| `האפליקציה לגולשים בגודאורי` | the wording already approved for the share image |
| `בעברית · בחינם` / `לאנדרואיד ולאייפון` | `docs/PLAY.md`, `docs/APPLE.md` |

Cut because not certain: number of runs and lifts, summit height, speeds, and Sadzele 2 as the hero run (MTA's own sources disagree on its colour).

**Look:** the redesign's language: Heebo, night `#0B1220` family with the purple accent, the run pill, the runs' colours, the day's speed scale (`DayPaint.DAY`) on the skier's line. Nothing from the old site look (signs, Karantina).

## Build

```
python3 prep.py
node render.mjs --frames 0,3,10.7 --scale .5     # stills
node render.mjs --video --out <dir>              # 585 frames; ranges with --from/--to run in parallel
./encode.sh <dir> gudi-storm.mp4
```
