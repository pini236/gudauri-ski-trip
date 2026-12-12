# Promo video from the real screens (9.12.2026)

**Current state (9.12.2026, evening): Pini plans the videos directly with the builder session.** He approved the direct ad (V-D) for the first post and asked for an influencer-style recommendation cut (V-E) with a Hebrew narration from his own tool. The review page (private, owner only): https://claude.ai/artifact/RS74YVoNxVdKeSEY5TPs6o. Nothing is posted; Pini approves every caption.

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
- **With Pini's files (9.12.2026, late):** `python3 design/promo-video/prep3.py --hook … --pocket … --dusk … --narration … --music …` cuts his three clips into frames (`clip` shots: the skier, the phone into the pocket, the mountain that turns to dusk), writes the measured narration times (`assets/narration.js`, a start and end per clause; captions follow them) and mixes voice and music into `assets/reel-mix.m4a`; then `render.mjs r --blur 3 --audio design/promo-video/assets/reel-mix.m4a`. Result: 41.9 s, 11.1 MB, with sound. The times in `prep3.py` belong to that one recording. No speech recogniser is reachable from the cloud, so word times inside a clause are spread by letter count.
- **Not checked:** playback inside WhatsApp and Telegram; the sound itself (nobody in the cloud can listen: levels are set by measurement only).

## The group chat with the friend who knows (`reel.html?v=q`, cut `q`)

Pini (10.12.2026): the reel came out well but would not make people install; the first group-chat idea was the right direction, with better execution, authentic Israeli Hebrew, the influencer voice, flowing motion and a mountain that really turns and zooms (a render, not a zoom on a picture). He also said beauty comes before accuracy in the video: the app is where accuracy lives.

- **Story:** a group chat a week before the flight (four questions, own chat look, invented names), one member answers "wait, I have this in Gudi", the phone shows the real screen over a live 3D mountain, the camera dives in and flies one continuous take over the mountain while each question is answered by a drawn, animated component in the app's light look; the chat comes back with the reactions and the link card.
- **The 3D mountain (`m3d.js`, data from `prep4.py`):** three.js r128 from `site/js/vendor/`, the project's elevation model (40 m, smoothed to a 20 m mesh), runs and lifts from `site/data/runs-and-lifts.json` as ribbons in the slope, sun shadows, snow and rock by slope, sky dome, peak labels. It is a film look, brighter and richer than the app's own 3D; lines come only from the data (nothing invented). `python3 design/promo-video/prep4.py` writes `assets/m3d-data.js`; `m3d-test.html` (cut `m`) is a full-frame test page.
- **The answers (`WG` in `reel.html`), after Pini's word that cropped screenshots looked cut out (10.12.2026):** `run` (the profile of the red run Kudebi 1 computed from the elevation model, drawn on from the top, with a marker that travels the profile and the same marker on the run on the mountain; the camera looks across the run so the mountain and the profile read the same way), `wx` (temperature at three heights, the values from the app's screen of that day, revealed from the village up), `food` (the count from the app's tile, and pins at the real places of `site/data/places.json`), `rec` (the recording: the lift and the run are ticked as the yellow trace passes them). They are illustrations of the app's screens, not copies; the window stage before the dive still shows the real screenshot.
- **Chat header:** the group name is Pini's (`גולשים בגודאורי`) and the picture is his (`assets/group.jpg`, not committed).
- **Render:** `node design/promo-video/render.mjs q --blur 2 --audio <file>`; Chromium runs WebGL in software (the `GL` launch arguments in `render.mjs`), about 2 s a frame.
- **Script:** the `SCRIPT_Q` array (chat messages, narration sentences, camera keyframes `cams`, question bubbles and cards `items`). Narration timing is an estimate until Pini records it; then clause times go into `assets/narration.js` under key `q`, as for the reel.
- **Claims kept:** as in the reel (no lifts tab, no prices, no ski pass tile, no real names, no chat app logos).
- **Open:** Pini's word on the script and his narration; sounds chosen by ear by Pini (cue list given to him in chat); not checked in WhatsApp or Telegram.

## The recommendation narration with the 3D mountain (`reel.html?v=x`, cut `x`)

Pini (10.12.2026): he liked the recommendation reel's script and narration best and asked for a version that joins them with the execution of the group chat cut. `SCRIPT_X` reuses the reel's sentences and the measured narration times (`assets/narration.js`, key `n`), so all its times are seconds of that one recording: the skier clip and the phone window, the brand card, the dive and one take over the mountain (the lines thicken on "all the runs and all the lifts"), the red run's component, Pini's pocket clip, then a second take with the recording, the weather, the food pins and a small "no reception, the map keeps working" component, and the reel's end card. Render: `node design/promo-video/render.mjs x --blur 2 --audio design/promo-video/assets/reel-mix.m4a` (the same mix as the reel).

## Pini's longer text over the 3D mountain (`reel.html?v=y`, cut `y`)

Pini (10.12.2026) rewrote two sentences of the recommendation script himself and asked for the video to follow, with the execution raised: the recording sentence now lists every run, every lift, every break, a full daily summary and "even if you fell"; the list sentence names weather at every station, lift status, food, meetups with friends and games, and ends "the app works without reception". **The wording is Pini's decision** (he was told that live lift status is not in the store builds, that only the map works offline, and that weather is by three heights; he kept his text), so the earlier claims rules do not apply to this cut's narration.

- **Word-tied timing:** every cut, camera key and component in `SCRIPT_Y` is placed with `at(sentence, 'words', offset)`, the moment those words are spoken. Word times come from `words()` (spread by letters inside each measured clause, or inside the sentence while the timing is an estimate), so when the narration arrives only its clause times go into `assets/narration.js` under key `y`. A shot may end on a word (`ew`), and a sentence may keep the previous shot for its first words (`keep`).
- **New components:** `recbtn` (one press starts the recording), `day` (run, lift and break rows land on their words while a full day is traced on the mountain: Soliko and Kudebi up, Kudebi 1 and Soliko 1 down; the break pin stands at the real cafe on the Kudebi top), `sum` (the day's height line, four numbers and a "you fell here" tag; the numbers are an illustration), then a row of pills with marks on the mountain: `wxp` (temperature tags at the three heights the app reports), `lifts` (a mark on every lift's top station; illustration only), `food`, `meet`, `games` (the two real Yaniv screens as small phones) and `sig`.
- **Narration (11.12.2026):** Pini's recording is 53.7 s; `python3 design/promo-video/prep5.py --narration … --music …` writes its measured clause times into `assets/narration.js` (key `y`) and mixes `assets/y-mix.m4a`. A `|` in the text marks a spoken pause that has no comma. The match of pauses to clauses is by position and length only (nobody in the cloud can listen); it assumes Pini recorded the text as sent.
- **Render:** `node design/promo-video/render.mjs y --blur 2 --audio design/promo-video/assets/y-mix.m4a`: 54.3 s.

## 09:59 in Gudauri (`pov.html`, cut `p`): a TikTok content video, 12.12.2026

Not an ad: the moment before the lifts open, as a POV. The clock counts **real seconds** 09:59:57, 58, 59 over the skier who waits at
the bottom of the first lift; the drop of the sound is 10:00 (`נפתחו!`, the lifts light up); the whole day of `day.html` (same route,
skier, trail, measured numbers; no lunch stop) is cut on the beat: lifts one beat, runs two, the last run a bar that pulls back to the
whole day; the summary card lands on beat 20 with the app's mark and, a beat later, the store line; the last two beats are 09:59 again
(`ומחר שוב`) on the first frame's view, so the loop joins. The app shows only as the thing that records (the red dot, the counters, the card).

- **Sound:** exported silent; Pini adds the sound inside TikTok. Two numbers tie the picture to it: `drop` (seconds from the start of
  the sound to its drop) and `bpm` (tempo after the drop). Default `drop=3&bpm=128`: 15.19 s (3 s + 26 beats).
  Other sound: `GQ='drop=2.4&bpm=140' ./render-par.sh p <seconds> 4 2` (the length is printed by `node render.mjs p --frames 0`).
- **Which sound (checked 12.12.2026, TikTok's own pages):** a business account sees only the Commercial Music Library; Promote takes
  only an original sound or a commercial one; a personal account that promotes a business with general-library music risks
  infringement. So the default is a build-and-drop track from Commercial Sounds, 125 to 140 BPM. Trend lists (search summaries only,
  the sites were blocked): `Huss Huss Huss` rising ("locked in" clips, fits the wait), `Can I Ride` at its peak (a dance, no
  wait-then-drop). No ski-specific sound trend was found. Nobody measured a drop time: Pini reads it in the app, or sends the file.
- **Layout:** always the TikTok one (`tt`): nothing under the caption or the buttons; the card is narrowed to stay left of the buttons.
- **Languages:** `GLANG=en|ru|ka` as for `day.html`; the new lines (`pov`, `again`) were not read by a native Russian or Georgian speaker.
- Assets (not committed): `python3 prep4.py` (the mountain), `assets/icon.png` (512 px, from the iOS app icon).
- Not checked: the video against any real sound (nobody in the cloud can listen); playback inside TikTok.

## A ski day on two viral sounds (`day.html`, cut `n`): Pini's idea, 10.12.2026

A whole day in 36.6 s, cut to the sound: the quiet part of "Run" is the wait before the lifts open (10:00 to 17:00, Pini's fact),
the shout is 10:00, its drop is the morning; the calm elevator sound is the lunch stop; eight bars of the elevator's own drop are
the afternoon (five bars), the summary card (two bars) and the end card (one bar), and a last hit rings out under the end card.
One clock runs through it. Script, the measured hit times and the mixes: `scripts/README.md`, section 7 (mix 5).

- **The day's route** joins real lifts and runs (`DAY` in `day.html`): Soliko, Kudebi, Kudebi 1, Kudebi, Kudebi 3 and 2, Kudebi
  (lunch at the top), Kudebi 1 and Sadzele 3 to the Sadzele lift, the summit, Sadzele 3, the Sadzele lift again, Sadzele 1 (black),
  Snow Park, Goodaura 1 to the village. Short gaps between an end and the next start are crossed on the snow. **The numbers
  (6 descents, 13.3 km, 2,416 m of descent, 6 lifts) are measured from that drawn route**, not invented; the fall tag and the
  30-minute stop are illustration.
- **Light by the hour** (`m3d.js`, `create({day:true})`, `light(h)`): colour keys from before sunrise to night, and sun shadows
  made every half hour along the sun's path and cross-faded, so the shadows move through the day. Cloud shadows cross the snow
  and the sky clouds drift (`uT`, `cloudK`); a snow layer over the picture falls slowly in the quiet parts and streaks in the fast ones.
- **Camera (Pini, 11.12: the skiing was not always visible):** every lift and every run gets its own view, found by search
  (`solve`): the camera stands on the low side of the line, the whole line must lie inside the safe part of the screen, and a view
  is kept only if no fold of the ground hides the line (rays against the elevation model). Inside a shot the camera barely moves;
  between shots it is thrown (0.13 s each side of the hit). A small push and shake on every hit.
- **Who is on the line (Pini, 11.12: not a dot; not a yellow disc with an icon; then: a flat drawn figure was out of proportion
  with the run and the mountain, it must adapt to the mountain, the topography and what it is doing):** a small 3D skier built in
  `m3d.js` (`create({figure:true})`, state passed as `render(c,{figure})`). Its size is in metres, seen in true perspective and held
  between 78 and 145 px; it stands on the slope under it (terrain normal), faces the way the line goes, crouches lower and carves
  deeper the steeper the line is (one turn a beat, weaving to both sides of the line, plus a lean into real bends of the run), is lit
  by the hour's sun and sky and goes dark in the shade, and throws a soft shadow away from the sun. On a lift the same skier sits on
  a chair that hangs from the cable; at the fall it tumbles in the air over its shadow. It is drawn in a second pass with its own
  depth (skis never sink; the chair can hang under a cable 14 m up), so a ridge in front does not hide it. Powder (`drawSpray`,
  2D puffs) is thrown to the outer side of each turn, more on steep snow.
- **Graphics in the app's new design language (Pini asked, 11.12, whether the old one was used by mistake: it was).** The first
  builds drew the clock, counters and cards in Karantina (the old site's headline font) with a yellow and navy outline look. Now:
  Heebo, big light numbers, floating glass surfaces with a hairline, full pills, ink `#0E2233`, the purple `#6B3FD4` as the one
  accent (values from `RedesignTokens.day` and `GudiType` in `app/ios`). **Cut `y` was moved too (Pini asked):** overrides under `#stage.nl` in `reel.html`
  (white Heebo captions with the key words on a purple pill, light cards with light numbers, glass pills, the light trail instead of
  the yellow line); rendered 11.12 (54.3 s, 11.3 MB). The other `reel.html` cuts (`r`, `x`, `q`) keep the old caption look.
- **The day's line is a trail of light (Pini, 11.12: the gold line was not good enough, in colour and in execution).**
  `m3d.js`, `create({trail:true})`, `trailMat`: one wide ribbon whose cross-section is drawn in the shader (a soft glow, a
  saturated body with a darker edge, a white core); the colour runs from violet in the morning to pink in the evening along the
  day; pulses of light flow toward the head; the head is wider and whiter; the line behind the skier cools (thinner, less glow)
  and the whole day lights up again at the lunch stop and in the last wide view (`fresh`). The centre line is rounded by two
  rounds of corner cutting, each new point keeping its share of the original length, so the line still ends under the skier.
  Lifts light up in light purple at 10:00.
- **Sound rights:** both sounds are commercial recordings. Planned exports: one with the sound (WhatsApp, Telegram, if Pini decides
  so) and a silent one to which the sound is added inside TikTok or Instagram.
- Render: `./render-par.sh n 36.6 4 2 assets/n-mix-5.m4a` (four ranges at once, joined by one final encode; Pini asked for the
  shorter wait; the mix is not committed). `node render.mjs n --ratio 1 --frames 9.3,20` gives fast stills.
- **Other languages (12.12.2026, Pini asked: English and Russian speakers who fly to Gudauri, and Georgian locals):**
  `day.html?lang=en|ru|ka`, rendered with `GLANG=en ./render-par.sh n 36.6 4 2 assets/n-mix-5.m4a` (files `gudi-promo-n-<lang>.mp4`).
  The words are the `TX` table at the top of the script; the terms are the app's own from `i18n/strings.json` (`app.rec_now`,
  `app.lift_label`, `app.day_sum_descents`, `app.day_sum_drop`, `app.search_step_summary`), the rest (the opening line, "Open!", the
  fall tag, the lunch break, the end line and chips) were written here and **were not read by a native Russian or Georgian speaker**.
  Layout turns left to right; type as `GudiType`: Heebo for Latin, Roboto for Cyrillic (the Android system face; OFL, from
  `npm pack @fontsource-variable/roboto`, file `roboto-cyrillic-wght-normal.woff2` copied to `assets/roboto-cyrillic.woff2`, not
  committed), Noto Sans Georgian for Georgian. Run and lift names stay in Latin letters, as on the mountain. The sound is the same mix.
- **WhatsApp export (11.12.2026):** WhatsApp recompresses every video sent from the gallery (its HD switch only raises the ceiling to
  720p), and its own downscale of the 1080x1920 file smeared the thin lines and the text. A 720x1280 export from the same parts
  (`scale=720:1280:flags=lanczos`, crf 17, maxrate 2600k for cut n and 1950k for cut y, under 14 MB), sent with HD on, worked for Pini
  (his word, on his phone; which of the two cuts he sent is not recorded). Files `out/gudi-promo-<cut>-whatsapp.mp4`, not committed.
- **TikTok layout, cut `nt` (`day.html?tt=1`, 11.12.2026):** Pini opened a TikTok account and posted cut n; its counters sat under
  TikTok's name and caption, and the end arrow pointed at a link a new account cannot have (a URL in the bio text is not clickable;
  the clickable "Website" field needs about 1,000 followers on a personal account, per third-party guides, not TikTok's own text).
  `nt` moves the counters up and left (y 1316 to about 1470, x 40 to 900), drops the clock row 38 px, keeps the searched cameras'
  action above y 1270, and replaces the end arrow with a pill "חפשו Gudi בחנות האפליקציות". Same timeline and sound as `n`.
  Render: `./render-par.sh nt 36.6 4 2 assets/n-mix-5.m4a`. Not checked: that a store search for "Gudi" finds the app first.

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

Files: `reel.html` (the reel and the group chat cut), `m3d.js` and `prep4.py` (the 3D mountain), `prep3.py` (Pini's clips, narration times, the mix), `index.html` (the template: scenes `chat`, `feature`, `title`, `endcard`; the cuts `cutA`, `cutB`, `cutC` hold every caption), `render.mjs`, `prep.py`. `assets/`, `out/` and `plates/` are ignored by git.
