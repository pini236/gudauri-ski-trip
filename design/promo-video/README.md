# Promo video from the real screens (9.12.2026)

**Current state (9.12.2026, evening): Pini plans the videos directly with the builder session.** He approved the direct ad (V-D) for the first post and asked for an influencer-style recommendation cut (V-E) with a Hebrew narration from his own tool. The review page (private, owner only): https://claude.ai/artifact/RS74YVoNxVdKeSEY5TPs6o. Nothing is posted; Pini approves every caption.

## "New this season" as a 3D flight (15.12.2026, `season-flight.html`, version 5)

A 26 s vertical film (Hebrew and English) flown over the site's own elevation model, ray-marched in headless Chromium on software GL: `flight/terrain.js` (the model, smoothed and upsampled), `flight/gl.js` (terrain, snow and rock, sky, sea of cloud, the approximate lines, lamp light, buildings as height, a thin-geometry pass for lift towers, cables, carriers and poles, sprites, bloom), `flight/env.js` (light by hour), `flight/scene.js` (what is where, the eight beats, a camera per beat), `flight/overlay.js` and `.css` (captions). Only repo data is drawn (`terrain.json`, `runs-and-lifts.json`, `new-routes.json`, `whats-new.json`, `buildings.json`); no picture is an input. Commands, the beat table, what is real and what is placed by rule, and the honest verdict: `docs/handoff/2026-12-15-whats-new-share-video/REPORT.md`, "Version 5". Build: `flight-render.mjs` (`sheet`, `stills`, `view`, `tiles`, `3d`, `final`, `text`) and `flight-track.py` (caption stability). The frames take about 75 minutes on 4 cores; output goes to `out/` (not committed).

## "New this season" share video (15.12.2026, `new-season.html`, cuts `n` and `ne`)

A 24 s vertical share video (3.0 s beat grid, version 4 in the shipped app's language: Heebo, thin numerals, app tokens) and still of the six MTA-announced items plus the live cameras: the app's painted mountain from sunset to night, each new line drawn where it belongs (the approximate routes of decision 110, projected by `new-season-geo.py` with the app's own picture projection), a turn to the Kobi side at dawn, drawn camera tiles, the end card. Report, captions and the real/drawn list: `docs/handoff/2026-12-15-whats-new-share-video/REPORT.md`. Review page (private): https://claude.ai/artifact/E8iihNHaeejXTWz479AS2W

## V-D "the direct ad" and V-E "the recommendation", first try (`ad.html`)

| File | Cut | Length | Size |
|---|---|---|---|
| `gudi-promo-d.mp4` | V-D, the direct ad | 22.3 s | 9.1 MB |
| `gudi-promo-ds.mp4` | V-D short cut (the mountain, weather, recording, end card) | 12.0 s | 6.3 MB |
| `gudi-promo-d-games.mp4` | V-D with the games beat (only after the iPhone 1.3.0 release) | 25.7 s | 10.2 MB |
| `gudi-promo-e.mp4` | V-E, silent draft, captions timed by an estimate | 26.1 s | 9.6 MB |
| `gudi-promo-e-games.mp4` | V-E with the games sentence | 28.3 s | 10.2 MB |

- **Look:** snow white, the headline word in Karantina in the sign blue, one phone that stays on screen. The opening is the app's own clean mountain picture full screen; the camera pulls back and it becomes the phone's screen.
- **Motion on the screens (Level 1, honest):** each beat's real sheet (cut from the real shot by its own outline, table `SH` in `ad.html`) rises over the previous screen, the rest of the screen dissolves in, a light sweep passes once, and the camera moves. Nothing is redrawn and no number changes.
- **Check (required by the brief):** `node render.mjs d --check` renders every settled screen flat at 1320x2868 and it is compared with the real screenshot: **maximum difference 0** on `13-shellrun`, `15-shellweather`, `12-record`, `10-menu` (9.12.2026).
- **Captions of V-D** are the spec's (`docs/handoff/2026-12-09-promo-video/V-D-DIRECT-AD.md`); one change: the games line is `יניב, אליאס ועוד משחקים` (Yaniv on the screen is against bots, so not "with the friends"). The end card uses the allowed offline line `המפה והמסלולים עובדים גם בלי קליטה`.
- **V-E narration script and the voice instructions** are on the review page and in `ad.html` (`CUTS.e`, the `say` lines). No Hebrew text-to-speech exists in the cloud environment, so Pini runs it in his tool. When the audio arrives: measure the sentence times (`ffmpeg -af silencedetect`), write them to `assets/narration.js` as `window.NARR={n:[[start,end],...],dur:<seconds>}` (key `g` for the games cut), and render with `--audio <file>`; the running captions follow the measured times.
- **Open with Pini:** the menu screen shows `390` on the ski pass tile (a price; the camera can frame it out); whether he films a five-second opening himself for V-E (stronger than any narration; an AI-generated presenter is not recommended: a fake person recommending the app can cost trust in the groups).
- **Research note for V-E:** the builder cannot watch videos; the structure comes from written guides on app recommendation videos (a hook in the first two or three seconds that names the situation, the real app on screen, captions that match the voice, one clear next step, under 30 s). Sources: https://www.gotolstoy.com/blog/how-to-structure-ugc-ads , https://motionapp.com/blog/how-to-write-ugc-ad-scripts , https://openclip.app/use-cases/ugc-ads-for-mobile-apps , https://create.microsoft.com/he-il/learn/articles/how-to-structure-video-more-views

### Plates from Pini's video tool (the picture only, never the UI)

`prep2.py` writes the screens pack to `assets/pack/`: `A1-mountain-day/` (`picture-only.png`, the app's clean morning render aligned to screen 13, status bar strip replaced by mirrored sky; `mask.png`, white where the picture shows on screen 13; `mask-fullbleed.png`, white except the four name labels; `full.png`; `plate-prompt.txt`), `A2-mountain-night/` and `screens/` (the eight real Hebrew screens). Screens 15, 12, 10 and 09 show another view of the mountain under a veil and have no clean render, so they get no plate. A returned loop goes to `plates/A1-*.mp4`; `prep.py` cuts it to frames and `ad.html` plays it under the real labels and UI (ping-pong, so no loop seam). **Not tested with a real plate yet** (the frame cutter of `prep.py` crops to 1080x1920; a plate for `ad.html` must keep the 1320x2868 aspect: adjust when the first file arrives).

## The recommendation reel (`reel.html`, cut `r`): replaces V-E

Pini rejected V-E twice (9.12.2026): first the execution and the Hebrew, then script 2, which turned into a comma-chopped feature list after the opening. The reel is a separate template, and its script 3 is one person telling friends about an app they just found, in long flowing sentences, with no list of capabilities.

- **Render:** `PW_CHROME=/opt/pw-browsers/chromium node design/promo-video/render.mjs r --blur 3` (`games` adds the evening sentence; `--blur N` renders N sub-frames per frame and mixes them for motion blur). Current draft: 42.7 s, 10.5 MB, silent, captions timed by an estimate of 16 characters a second.
- **Look:** full bleed and dark; a hard cut with a small punch-in on every shot; shots are `pic` (the sharp mountain picture with a slow move), `phone` (the real screen in a phone), `det` (a close-up that is a plain crop of the real screen, nothing redrawn) and `brand`. Captions pop two or three words at a time and the spoken word turns yellow.
- **Script and shots** are the `SCRIPT` array at the top of the file: one entry per narrated sentence (`say`), each with its shots and their share of the sentence (`f`). Narration timing comes from `assets/narration.js` exactly as for V-E (below).
- **Claims kept:** the weather close-up shows only the three height rows (the tab row with the lifts label is cropped out); the menu close-up shows rows 2 and 3 only (no ski pass tile with its price); the offline sentence speaks of the map only.
- **Plate slots** (optional clips from Pini's video tool): `P4` a real skier for the first two seconds, `A1` the day mountain, `A2` the night mountain. Not tested with a real file yet.
- **Not checked:** playback inside WhatsApp and Telegram; the script read aloud (no Hebrew voice in the cloud).

## Earlier drafts, on hold until Pini asks (`index.html`): V-A, V-B, V-C

Before any use: V-B without games shows the ski pass screen with prices (must be swapped), and the end chip was changed to `המפה עובדת בלי קליטה`.

Brief: `docs/handoff/2026-12-09-promo-video/BRIEF.md`. One HTML template draws every cut frame by frame; Playwright screenshots the frames and `ffmpeg` encodes them. **Nothing here is posted anywhere; Pini approves every caption first.** The rendered videos are not in the repo (public repo): they are in the draft GitHub release `promo-video-draft`.

## The cuts

| File | Variation | Length | Games shot |
|---|---|---|---|
| `gudi-promo-a.mp4` | V-A, the group chat | 33.5 s | no |
| `gudi-promo-a-games.mp4` | V-A | 39.3 s | yes (games page, then the Yaniv table) |
| `gudi-promo-b.mp4` | V-B, five questions | 25.2 s | no (question 3 is the ski pass) |
| `gudi-promo-b-games.mp4` | V-B | 25.2 s | yes (question 5 is the evening; the ski pass is out) |
| `gudi-promo-c.mp4` | V-C, one day on the mountain | 32 s | no |
| `gudi-promo-c-games.mp4` | V-C | 37.6 s | yes (21:00, Yaniv table and reveal) |

Each has `-poster.png`, the exact first frame (the WhatsApp preview). MP4: H.264 High, 1080x1920, 30 fps, a silent AAC track (so Telegram treats it as a video and not as a looping GIF), `+faststart`, bitrate capped for 12 MB.

## What is real and what is drawn

- **Real:** every phone screen is an untouched iPhone Hebrew store shot (run `48198718428`): `15-shellweather`, `13-shellrun`, `10-menu`, `12-record`, `11-skipass`, `08-games`, `16-yaniv-table`, `17-yaniv-reveal`. The only motion on a screen is a camera move of the whole phone (enter, push-in, a slow tilt down) and a dissolve between two real screens. `14-shelllifts` is never used; no live lift status anywhere.
- **Real:** the background is the app's own painted mountain at seven hours of the day (the clean `stage-*.png` renders of `ios.yml` run `46879840659`, the same source as the approved share image, `design/round41/`), sharp or blurred.
- **Drawn:** the group chat (generic bubbles, made-up names עומר, תמר, איתי, מאיה; no messenger logo or interface copy), the captions, the snow, the phone frame, the question panels, the end card (the app icon, `גודי`, the line of the approved share image).
- Fonts: Karantina and IBM Plex Sans Hebrew from `app/ios/Gudi/Resources/Fonts/`. Accent: the app's purple `#6A3ED3`, sampled from the screens.

## Captions (Hebrew, for Pini to approve; changes from `SCRIPT-DRAFT.md` and why)

| Cut | Question or clock | Caption |
|---|---|---|
| V-A open | headline `שבוע לפני גודאורי`; chat: `כמה קר שם למעלה?`, `איזה מסלול לא יהרוג אותי?`, `איפה אוכלים שם?`, `איך נדע כמה גלשנו כל יום?`; reply `יש לזה אפליקציה.` | |
| V-A | `כמה קר שם למעלה?` | `מזג אוויר לפי גובה` / `מהכפר ועד הפסגה` |
| V-A | `איזה מסלול לא יהרוג אותי?` | `קושי, שיפוע ופרופיל גובה` / `לכל מסלול על ההר` |
| V-A | `איפה אוכלים שם?` | `הטיול, הקבוצה, האוכל וכרטיס הסקי` / `הכול במקום אחד` |
| V-A | `איך נדע כמה גלשנו כל יום?` | `מקליטים את היום, והטלפון בכיס` / `האפליקציה מזהה לבד רכבלים וירידות` |
| V-A games | `ומה עושים בערב?` | `בערב: יניב ואליאס` / `משחקים באפליקציה, גם בלי קליטה` |
| V-B | title `5 שאלות על גודאורי` / `תשובה אחת` | |
| V-B | `כמה קר למעלה?` | `מזג אוויר לפי גובה` |
| V-B | `איזה מסלול מתאים לי?` | `קושי, שיפוע ואורך` |
| V-B (no games) | `כמה עולה סקיפס?` | `מחשבון כרטיס סקי` |
| V-B | `איפה אוכלים?` | `25 מקומות, בכפר ועל ההר` |
| V-B | `כמה גלשתי היום?` | `מקליטים, והטלפון בכיס` |
| V-B games | `ומה עושים בערב?` | `יניב ואליאס` |
| V-C | `06:30` `בוקר בגודאורי` | `יום אחד על ההר` |
| V-C | `07:30` `בודקים מזג אוויר` | `לפי גובה, עד הפסגה` |
| V-C | `09:00` `בוחרים מסלול` | `קושי, שיפוע ופרופיל גובה` |
| V-C | `09:15` `מתחילים להקליט` | `הטלפון בכיס` / `האפליקציה מזהה לבד רכבלים וירידות` |
| V-C | `13:00` `הפסקת צהריים` | `25 מקומות לאכול` / `בכפר ועל ההר` |
| V-C | `16:00` to `21:00` (the mountain turns to night) | `יום גלישה מלא` |
| V-C games | `21:00` `ערב עם החבר'ה` | `יניב ואליאס` / `משחקים באפליקציה, גם בלי קליטה` |
| End card (all) | | `גודי` / `האפליקציה לגולשים בגודאורי` / `בעברית` · `חינם` · `גם בלי קליטה` / `לאייפון ולאנדרואיד` |

Changes from the draft, each because the real screen must back the words:

1. `מה מזג האוויר ביום שלישי?` became `כמה קר שם למעלה?`: the screen shows the mountain now, by altitude, not a forecast for a named day.
2. `איזה מסלול אדום לא יהרוג אותי?` lost the word `אדום`: the run on the screen (Soliko 1) is blue and easy.
3. `מי יודע איך מגיעים לרכבל?` is out (no screen answers it without lift status); `איך נדע כמה גלשנו כל יום?` leads into the recording instead.
4. `כל מסלול צבוע לפי תלילות, עם פרופיל גובה` became `קושי, שיפוע ופרופיל גובה` (shorter, and all three are on the card).
5. `יניב מול בוטים, או אליאס עם החבר'ה` became `יניב ואליאס` (short; no number of games in the caption, because the menu screen of the same store set still says five).
6. The end line uses the wording of the approved share image (`האפליקציה לגולשים בגודאורי`), with the three facts as chips.

## Open points for Pini and the manager

- **The ski pass screen shows real prices** (MTA list of 15.11.2026). It is only in `gudi-promo-b.mp4`; the caption names no price. If any price on screen is unwanted, use the games cut of V-B or swap the question (one line in `cutB`).
- **V-C has no day summary or "story of the day" screen:** the allowed new-shell list has none. V-C is the day as a timeline (weather, run, recording, food, night); the real day film needs a capture of the new-shell day screens (round 2).
- The sample numbers on the screens (for example -21° at Sadzele, 390 for four days) are the store shots' data; no caption repeats them as a claim.
- Chat names are generic; the Yaniv screens show the app's own bot names.
- Not done: sound (silent track only), real screen recordings, the plates (below). Playback was checked with `ffprobe` only, not inside WhatsApp or Telegram (checklist item of the launch list).

## Plates from Pini's generator (optional, arrive later)

Put the files in `design/promo-video/plates/` named `P1-a.mp4` ... (`P1`, `P4`, `P5`, `P7` are used as backgrounds; `S1`, `S2` stills work the same way) and run `prep.py` again: it cuts them to 1080x1920 frames and the template picks them up (`plate:` on a scene; with no file the painted mountain stays). **Not built yet:** the green-screen phone shots (`P2`, `P3`) need the real footage to track the screen corners, and the `P6` snow wipe (screen blend); both are a short job once the files exist.

## Build

```
# once: the real renders (not committed)
gh api repos/pini236/gudauri-ski-trip/actions/artifacts/16237033941/zip > shots.zip      # ios-store-shots, run 48198718428
gh api repos/pini236/gudauri-ski-trip/actions/artifacts/15609693510/zip > qa.zip         # ios-screenshots, run 46879840659 (stage-*.png)
python3 design/promo-video/prep.py <unzipped shots dir> <dir with stage-*.png>            # writes design/promo-video/assets/
# render (PW_CHROME=/opt/pw-browsers/chromium in the cloud environment)
node design/promo-video/render.mjs a            # V-A; b, c likewise
node design/promo-video/render.mjs a games      # the cut with the games shot
node design/promo-video/render.mjs a --frames 0,7,14   # stills only, to check a change
```

Files: `index.html` (the template: scenes `chat`, `feature`, `title`, `endcard`; the cuts `cutA`, `cutB`, `cutC` hold every caption), `render.mjs`, `prep.py`. `assets/`, `out/` and `plates/` are ignored by git.
