# Report: the share video and image "new this season" (15.12.2026)

Builder: `session_017QrNw68QV5KVJM1TtFGcVL` (Opus). Branch `claude/whats-new-share-video` (source and docs only; nothing posted, nothing deployed).
Review page (private): https://claude.ai/artifact/E8iihNHaeejXTWz479AS2W

## What was made

| File (not in the repo; on the review page) | What | Size |
|---|---|---|
| `gudi-new-season-he.mp4` | Hebrew, 1080x1920, 24.0 s on a 3.0 s grid (version 3), H.264 high 4.1, 30 fps, silent AAC, `+faststart` (version 2 of the page, 15.12) | 10.3 MB |
| `gudi-new-season-en.mp4` | English cut, same timing | 10.4 MB |
| `gudi-new-season-he-1080x1920.jpg`, `-en-` | the first frame (the poster) | 0.31 MB |
| `gudi-new-season-he-1080x1350.jpg`, `-en-` | the cover re-laid at 4:5 | 0.24 MB |

The story: the evening comes down on the mountain and each new thing arrives where it belongs, in the app's tour order.

**Pace (version 3, Pini 15.12):** each beat below is held to exactly 3.0 s in the video (cuts at 3, 6, 9, 12, 15, 18, 21 s; total 24.0 s) so a sound added in TikTok can land its beats on the cuts. `warp()` in the template maps video time to the story times below: lines come in at the same speed, every line stays fully drawn for about 2 s, the exit fade is the last 0.15 s. Silent track only.

| s (story time) | Beat | Hebrew text |
|---|---|---|
| 0 to 2.6 | Cover (sunset, every new line already drawn: the poster) | `גודאורי · 2026/27`, `חדש העונה`, `2 מסלולים חדשים · 3 מעליות חדשות`, `תאורת לילה · 7.5 ק״מ שלג מלאכותי`, `מעליות ותאורה בהקמה, לפי MTA`, `פתיחת העונה: 20.12` (the date pill set apart, below the qualifier; the manager's fix, so the poster alone does not read as the new things opening on 20.12) |
| 2.6 to 4.8 | Two T-bars and the carpet draw bottom to top, stars pop | `3 מעליות חדשות`, `2 מעליות גרירה ומסוע מקורה`, `בהקמה, לפי MTA` |
| 4.8 to 6.8 | Blue hour; Tatra 3 draws from the top, count 0 to 3.0 | `Tatra 3`, `3.0 ק״מ`, `מסלול כחול חדש`, map note `הקו משוער` |
| 6.8 to 9.0 | Night; lamps light up the New Goodaura slope from the bottom | `תאורת לילה`, `במדרון New Goodaura`, `בהקמה, לפי MTA` |
| 9.0 to 11.0 | A white band rises on Soliko 1, 2 and Kikilo 1, 2, a glint runs down, flakes lift; count to 7.5 | `שלג מלאכותי`, `7.5 ק״מ חדשים`, `ב-Soliko וב-Kikilo` |
| 11.0 to 13.0 | A turn to the Kobi side at dawn, into morning; Kobi 3 draws | `Kobi 3`, `3.0 ק״מ`, `מסלול כחול חדש בצד Kobi`, map note `הקו משוער` |
| 13.0 to 15.0 | Two drawn camera tiles (name, small red dot, play) | `מצלמות מההר`, `Soliko ו-Kudebi`, `צופים בהן בתוך האפליקציה` |
| 15.0 to 17.0 | End card: the icon | `Gudi` only (no Hebrew name; Pini, 15.12), `באנדרואיד ובאייפון` |

## Version 4b (15.12.2026): captions that stay put, one count per frame, night on the lit line

Brief `FIX-V4-BRIEF.md`; branch `claude/share-video-v4-fix` (from `claude/whats-new-share-video`, `main` merged); files `gudi-new-season-v4b-{he,en}.mp4` and stills on the review page.

- **Captions:** every line now enters and leaves by opacity and a vertical rise only (the 1.08 settle scale and the top-down clip are gone), and `#caps` and `#end` get the inverse of the beat punch, so the punch still scales the mountain but never the text. Cause of Pini's "the text moves sideways": the title's settle scale (up to 44 px in Hebrew, 48 px in English) plus the 3 percent punch at every cut.
- **Count-up:** tabular digits in a fixed box, and the number is read at the story time of the video frame (`FT`): `render.mjs --blur 3` mixes sub-frames 3i+1 to 3i+3 into frame i (checked with a numbered test clip), so all three show one number. Before, two numbers were blended in most counting frames.
- **Night:** the glow and the lamps were already on `litLines` `new-goodaura-3` in the source (since `96edd49`); the camera of the night stop was still centred on the old New Goodaura run (x 238), now on the lit line's box centre (from `new-season-geo.js`).
- **Measured** (Hebrew and English, every caption line, 720 frames times 3 sub-frames, text edges from the page layout after all transforms, entrance and exit included): before, titles moved 17 to 48 px and counts 15 to 23 px; after, 0.0 px on every line. On the rendered mp4s, per line in its own rows while fully opaque, from its fourth frame: 0 to 1 px on every title, chip and line, except two spots where non-text white enters the line's rows (a map star behind the Tatra 3 sub line, a snowflake left of the English `3 new lifts`). In a line's first frames the pixel edges vary because it is fading in and motion-blurred vertically, not because it moves sideways; the brief's fixed band (y 330 to 400) shows the same on two cards because the rising title crosses the band.
- **Looked at:** entrance, middle and exit of all eight beats in both languages, and the counting frames of Tatra 3 and Kobi 3 before and after (before: two numbers blended; after: one).
- **Unchanged:** timing, wording, cover, end card, rev 3 data. Not tested: WhatsApp, Telegram and TikTok playback.

## Version 5 (15.12.2026): the 3D flight, finished by Fable builder 2

Builder: `session_017QrNw9vUW5F88hm1sYhEXK` (Fable, high). Pini rejected version 4 ("looks the same", "the falling snow looks pathetic"). Version 5 is a different film: a camera flying over the site's own elevation model, no painted plates, no falling snow layer. The engine of `FLIGHT-HANDOFF.md` was kept and repaired.

| File (on the review page, not in the repo) | What | Size |
|---|---|---|
| `gudi-new-season-flight-he.mp4` | Hebrew, 1080x1920, 26.0 s, H.264 high 4.1 two-pass, 30 fps, silent AAC, `+faststart` | 10.61 MB |
| `gudi-new-season-flight-en.mp4` | English, same frames, same timing | 10.61 MB |
| `gudi-new-season-flight-he-1080x1920.jpg`, `-en-` | the first frame (the poster) | 0.23 MB |
| `gudi-new-season-flight-he-1080x1350.jpg`, `-en-` | the same first frame cropped to 4:5 (rows 130 to 1480; the captions sit inside) | 0.13 MB |

| s | Beat | Light | What the camera does | Hebrew text |
|---|---|---|---|---|
| 0 to 3 | Cover | sunset | above the hub, looking down the valley into the sun, the sea of cloud below, lifts running | `גודאורי · 26/27`, `חדש העונה`, `2 מסלולים חדשים · 3 מעליות חדשות`, `תאורת לילה · 7.5 ק״מ שלג מלאכותי`, `מעליות ותאורה בהקמה, לפי MTA`, `פתיחת העונה: 20.12` |
| 3 to 7 | Tatra 3 | sunset | follows the line as it draws from the hub down | `חדש`, `Tatra 3`, `3.0 ק״מ`, `מסלול כחול חדש`, `הקו משוער` |
| 7 to 10 | Lifts | dusk | the two T-bars and the carpet draw as hollow cables | `חדש`, `3 מעליות חדשות`, `2 מעליות גרירה ומסוע מקורה`, `בהקמה, לפי MTA` |
| 10 to 13.5 | Night lighting | blue hour to night | down the lit line to the village; lamps come on from the bottom up, moon over the valley | `חדש`, `תאורת לילה`, `במדרון New Goodaura`, `בהקמה, לפי MTA` |
| 13.5 to 17 | Snowmaking | night to first light | rises over Kikilo 1 as the guns start along the runs | `חדש`, `שלג מלאכותי`, `7.5 ק״מ חדשים`, `ב-Soliko וב-Kikilo` |
| 17 to 20.5 | Kobi 3 | dawn to sunrise | follows the line from the pass into the Kobi valley | `חדש`, `Kobi 3`, `3.0 ק״מ`, `מסלול כחול חדש בצד Kobi`, `הקו משוער` |
| 20.5 to 23.5 | Cameras | sunrise | two drawn tiles (our own 3D views from the Soliko and Kudebi top stations), a play mark, no "live" word | `מצלמות מההר`, `Soliko ו-Kudebi`, `צופים בהן בתוך האפליקציה` |
| 23.5 to 26 | End card | morning | over the pass, looking back at the resort | icon, `Gudi`, `באנדרואיד ובאייפון` |

Cuts sit on 3, 7, 10, 13.5, 17, 20.5 and 23.5 s (all on half seconds).

### What changed in the engine (against the hand-off's list of weak points)

- **No daylight.** Every beat is in low sun, dusk, night or dawn, where the engine is strong; the washed daylight snow is gone because the light is a crisp raking sun (sharp shadows, warm sun against blue sky fill), not because of a filter.
- **Rock** only on the model's truly steep ground, broken up finely, with snow on ledges (no blobs). The groomed snow is the model itself, smooth.
- **Scale:** the existing lifts as towers, cables and moving chairs and cabins (lines from `runs-and-lifts.json`; tower spacing and carriers are placed by rule, not surveyed; Khada and the old Snow Park chair are left out because the T-bars stand in their place); New Gudauri's 41 real buildings from `site/data/buildings.json` as volumes with snow roofs and lit windows; small houses inside the map's other village outlines.
- **Night:** lamp poles with a small warm head and a warm pool on the snow each (real point lights), a small moon with a halo, the village windows.
- **Snow guns:** a lance on a pole, a long cone of fine snow that drifts and settles; no work light.
- **Horizon:** outside the model's edge the ground sinks under the sea of cloud and a few soft invented snowy ridges stand far away in the haze. They are scenery, not a real place, and nothing is labelled there.
- **Captions:** Heebo, white on a soft top shade, the accent "new" capsule with the four-point star, white pills for the qualifiers; a counting number is set in fixed-width cells; a line has a 0.4 s entry and then does not move (the exit is a fade only); the first frame is complete (the poster).

### Rules checked (version 5)

- Only repo data is drawn: `terrain.json`, `runs-and-lifts.json`, `new-routes.json` (routes and `litLines`), `whats-new.json` (snow `refs`), `buildings.json`. No picture is an input; the MTA map is not used.
- The new runs and lifts are drawn in the approximate look (hollow line, hollow cable) and each run carries `הקו משוער`; lifts and lighting carry `בהקמה, לפי MTA`; snowmaking says only the new kilometres; the cameras say they are watched in the app, with no "live" word and no real stream.
- Captions sit between y 210 and 800; the camera tiles end at y 1400; the end card sits between y 500 and 1170.
- Stability, measured on the final mp4 by `flight-track.py` (the captions of each beat tracked against the first held frame, masked block match with a parabola fit): the largest shift in any hold window is **0.06 px** in both languages (the cameras beat, where the background under the text changes most); raw caption frames at the start and the end of a hold window are identical pixel for pixel (checked on four windows).

### Honest verdict (what the builder saw)

Seen on the finished Hebrew cut (frames 0, 170, 270, 380, 430, 450, 500, 600, 680, 779) and on contact sheets; the motion itself was not watched as a playing video.

- **Good:** the night beat (frame 380: the string of lamps with poles and warm pools down to the lit village, the moon over the sea of cloud), the snowmaking beat (frame 500: plumes along the run, the chairlift beside it), Kobi 3 (frame 600: the line dropping into the valley between rock walls under a lit peak). These have scale and mood.
- **Acceptable:** the cover (frame 0: sunset over the valley, the lines glowing on the snow, clean and readable, but the lower half is plain snow), Tatra 3 and the lifts beat (clean lines on smooth dusk snow), the cameras and end backgrounds.
- **Not reached:** it does not read as footage. It reads as a clean stylised 3D film. The near snow has no fine relief because the elevation model has a point every 40 m; there are no people, trees or snow texture. The white light at the tip of a line while it draws is bright.
- **What would lift it to footage-grade:** picture plates from Pini's own generator for the cover and the end card (our lines and captions composited on top), or a machine with a GPU and a finer elevation model. Neither exists here.

### Not proven (version 5)

- Playback inside WhatsApp, Telegram and TikTok (only `ffprobe`).
- In-app camera playback on a phone (as before).
- Russian and Georgian cuts were not made.

### Build (version 5)

```
export PW_CHROME=/opt/pw-browsers/chromium
node design/promo-video/flight-render.mjs sheet --step 1 --s .33            # a fast contact sheet
node design/promo-video/flight-render.mjs tiles                              # the two camera tiles
node design/promo-video/flight-render.mjs 3d --s .75 --part 0/2 &            # the flight frames, two processes,
node design/promo-video/flight-render.mjs 3d --s .75 --part 1/2              # about 75 minutes on 4 cores without a GPU
node design/promo-video/flight-render.mjs final he && node design/promo-video/flight-render.mjs final en
node design/promo-video/flight-render.mjs text he && python3 design/promo-video/flight-track.py he
```

## Version 4 (15.12.2026): the shipped app's language, more motion

- **Type and parts from the current app, not the old site** (Pini asked): Heebo for every line (variable, the app's font; no heading face), the season and the lengths as huge numerals at weight 300 (`26/27`, `3.0`, `7.5`), titles Heebo 800 fitted to one line, the app's tokens (`RedesignTokens.day`: ink `#0E2233`, accent `#6B3FD4`, surface pills with a hairline), the accent "new" capsule with the four-point star, ink name pills on the camera tiles, `Gudi` in Heebo 800 on the end card, the app icon the apps ship ("the sign in the mountains"). Karantina and IBM Plex (the old site's trail-sign voice) are gone from the template.
- **Cover** follows the app's tour cover: `חדש העונה`, `26/27`, `2 מסלולים חדשים · 3 מעליות חדשות`, `תאורת לילה · 7.5 ק״מ שלג מלאכותי`, `מעליות ותאורה בהקמה, לפי MTA`, then the date pill set apart.
- **Motion:** every caption line rises out of a mask (titles and numerals settle from a slight scale); each 3 s cut lands with a small zoom punch and a faint flash (none on the Kobi whip); camera moves ease in before the cut and land fast after it; light runs along the new lines; a warm sun at dusk; a deeper night grade so the lamps' bloom and the snow carry the frame; the snow guns' spray on the snowmaking runs; the camera tiles drift and their dot breathes; the icon pops with a snow burst.
- **Data:** the line paths are read from the shipped site data (`site/data/new-routes.json` rev 3, snow `refs` of `whats-new.json` rev 3, `main` `207b6640`): the carpet moved, snow is Soliko 1, Kikilo 1 and Kikilo 2. The night glow stays on New Goodaura until `litLines` lands.

## Real and drawn

- **Real:** the app's own painted mountain (`hero-sunset`, `hero-blue`, `hero-night`, `kobi-dawn`, `kobi-morning`, all already in the repo). The new lines are the approximate routes of decision 110 (`research/new-runs/approx/approx-routes.json`), projected with the app's own picture projection (`site/data/peak.json`, through the canvas tools) by `design/promo-video/new-season-geo.py`, and drawn in the app's approximate look (hollow line, hollow cable with stations, the four-point star). The night and snow light follow the real New Goodaura, Soliko and Kikilo runs of `site/data/runs-and-lifts.json`.
- **Drawn:** captions, the lamps and their glow, the snow band, glint and flakes, the falling snow, the camera tiles (crops of our own painted mountain in a frame; never the cafe's stream), the end card.
- Above the Kobi picture's top edge, the sky is a mirrored copy of the picture's own sky (the run sits high in that picture).

## Rules checked

- Nothing announced is called open, running or live: the lifts and the lighting carry `בהקמה, לפי MTA`; the only date is the opening, 20.12. The red dot on the camera tiles is a small mark next to the name, no "live" word, and the text says they are watched in the app.
- The snowmaking says only the new km (`7.5 ק״מ חדשים`); no "new snow guns".
- Every new run carries `הקו משוער` beside its line; no MTA picture anywhere; no person, price or flight detail; nothing else is called new.
- Safe areas: all captions sit between y 210 and 800, the lines and tiles end above y 1670 (looked at frame by frame at phone size).

## Not checked

- Playback inside WhatsApp and Telegram (only `ffprobe`: H.264, AAC silent track, `+faststart`, 10.3 MB).
- In-app camera playback is still not proven on a phone (C-Z); the video only says the cameras can be watched in the app. Pini decides when to post.
- The 4:5 still cuts the bottom of the Tatra 3 line at the frame edge (on purpose; the headline stays large).
- The Russian and Georgian cuts were not made.

## Build

```
python3 design/promo-video/new-season-geo.py                                # the line paths (new-season-geo.js, committed)
PW_CHROME=/opt/pw-browsers/chromium node design/promo-video/render.mjs n --blur 3   # Hebrew; ne for English
node design/promo-video/render.mjs n --still45                              # the 1080x1350 still
```
Template: `design/promo-video/new-season.html` (`?L=he|en`, `&fmt=45`). Output goes to `design/promo-video/out/` (ignored by git). A render takes about 3 minutes in the cloud.
