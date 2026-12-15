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
