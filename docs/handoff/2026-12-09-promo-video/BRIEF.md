# Promo video, version 1 from the real screens (brief for the video builder, 9.12.2026)

Pini (9.12.2026): "start with the first version from the real screens; I want several variations; a high-level video; I also have a tool that generates short clips and images and will bring you results." Read `docs/handoff/2026-12-06-promo-launch/SCRIPT-DRAFT.md` (the draft script, in Hebrew captions), `VIDEO-IDEAS.md` (the concepts) and `LAUNCH-LIST.md` (context) in the same folder first. The bar is "spectacular in every respect" (`CLAUDE.md`, permanent rules): motion design that looks made by a studio, not a slideshow and not an AI template.

## What to deliver (all from one template, so variations are cheap)

0. **V-D "the straight ad"** (about 20 s, plus a 10 to 12 s short cut): **build this first**, the plain "here is the app and what it does" version, no chat and no story. Full spec in `V-D-DIRECT-AD.md` (added 9.12.2026 at Pini's request; it replaces "V-A without games" as the first cut to report).
1. **V-A "the group chat"** (about 40 s): the drawn group chat with four questions, each answered by a real screen; ends with the end card. Concept A of `VIDEO-IDEAS.md`, with the payoff of C.
2. **V-B "five questions, five seconds"** (about 25 s): rapid fire, a question and its answer every second or two, dry captions.
3. **V-C "my day on the mountain"** (about 30 s): the recording card, the day, the story of the day; the cinematic one.
4. Each variation in two cuts: **without** the games shot and **with** it (games: iPhone 1.3.0 is waiting for Apple, so the first post may go without games).
5. For each cut: an MP4 (H.264 High, AAC or silent, 1080x1920, 30 fps, **hard cap 16 MB, aim at 12 MB**) and a **poster frame** PNG 1080x1920 (the first frame is the WhatsApp preview, so it must be strong on its own).
6. The template and scripts in the repo under `design/promo-video/` (source only, small files); the rendered videos are NOT committed (the repo is public and git keeps binaries forever): upload them to a **draft** GitHub release `promo-video-draft` (visible to the owner only) and send the manager the link.

## Source of truth for the screens (real, nothing invented)

- iPhone store shots, Hebrew set, 1320x2868, run `48198718428` of `ios-store-shots.yml` (artifact `ios-store-shots`, 231 MB; download with `gh api repos/pini236/gudauri-ski-trip/actions/artifacts/<id>/zip`, find the id with `gh api repos/pini236/gudauri-ski-trip/actions/runs/48198718428/artifacts`). Scene list: `app/ios/qa/store/store.txt` on the branch `claude/store-images-relaunch`.
- Use only the new-shell scenes: `13-shellrun` (a run), `02-today`, `15-shellweather`, `10-menu`, `11-skipass`, `12-record`, `09-night`, `08-games`, `16-yaniv-table`, `17-yaniv-reveal`. Do not use `01`, `03` to `07` (older page styles) and **not `14-shelllifts`** (it shows sample live lift status, which is not connected yet; no live lift status anywhere in the video).
- If a shot needs motion the stills cannot give (a swipe, a throw), fake it only with honest camera moves (pan, zoom, parallax between the phone and its frame); never animate fake UI that the app does not have. Real screen recordings may come later (a second round).

## Rules (truthful and clean)

- Only what the store builds do today. Free, Hebrew, works without signal: all true. No claim of live lift status, no prices, no ratings, no "official".
- The drawn chat: made-up generic names, no real people, **no WhatsApp or Telegram logos or exact interface copies** (a generic chat look, bubbles and a header, is fine).
- Captions are native Hebrew: short, plain, informative, not poetic, no fluff (`CLAUDE.md`, "App text"). Use the draft captions; improve them if you can and list the changes for Pini. Right to left must render correctly. Fonts: the project's (`Karantina` for headings, `IBM Plex Sans Hebrew` for text; look for the files in the repo first; the cloud network blocks most hosts, so do not rely on downloading fonts).
- Muted-first: it must work with no sound. Sound is optional: only CC0 material from `licenses/sounds.md`, or none; nothing that needs a licence.
- Brand: the blue sign, snow white, the mountain picture; keep it consistent with `design/README.md` and the store images. The app name for the end card is `גודי` and the full name `Gudi: Gudauri Ski Map` only if there is room.
- Pini reads and approves every caption before any post. Do not post, send or publish anything anywhere.

## Optional layer: plates from Pini's generator (arrive later)

Pini will run prompts on his own image and video generator (file `GENERATOR-PROMPTS.md`) and send back short plates named `P1` to `P7` (dawn mountain, friends on a chairlift with a flat green phone screen, hand with a green-screen phone, skier from behind, night village, a snow wipe on black, the snowy sign at golden hour). Build the template so each variation works **without** them (a graphic fallback) and gets better **with** them: key the green screen and put a real screen in it, screen-blend the snow wipe, use P1/P5/P7 as backgrounds. Do not wait for them. The manager will tell you how the files arrive.

## Process

- Model: Fable (Pini's decision, decisions 106 and 108); the design reviewer (Opus) checks after you. Stop at about 200K tokens or when a first full set exists, whichever is first, and report.
- Build with HTML/CSS/JS rendered frame by frame (Playwright is installed; `chromium.launch()` needs no options) and encode with `ffmpeg` (installed). Check file size and playback (ffprobe) for every output; look at the poster frames and at a few frames of each cut.
- First report as soon as ONE cut (V-A without games) exists: the draft release link, in at most ten lines, so Pini can react while you continue with the rest. Then the full set.
- Register in `docs/STATUS.md` (one log line, three lines at most), commit the source to the branch `claude/promo-video` and merge to `main` (docs and source only, so the iPhone same-code gate is not affected). Report to the manager session `session_01SJ69hvPgsv988fpVSzFq8z` only at those two points or when stuck.
- Timing: Pini wants to post on 10.12.2026 if the video is ready and approved by noon (Israel time); otherwise the video goes in a second post. A first cut tonight is the target.

## Update 2 (9.12.2026, Pini approved V-D for the first post)

1. **Build only V-D now** (the 20 s cut and the 10 to 12 s short cut, with and without the games beat). Stop after it, report, and wait: Pini wants to see it before V-A, V-B and V-C start. Keep the template general so those come cheap afterwards.
2. **Animate the real screens, honestly.** The rule is: the last frame of every screen must equal the real screen, and nothing may appear that the app does not show. Allowed: camera moves and parallax between the phone, the background and the type; real UI elements (cards, tiles, the elevation profile, the weather rows) cropped from the real shot and revealed in sequence (slide, fade, a light sweep); a slow zoom into the part the caption talks about; the phone itself tilting and floating; snow particles in front of and behind the phone. Not allowed: changing numbers or text, counting up values, drawing routes or lines the shot does not contain, any live lift status, any top-speed number.
3. **Build the template so a real screen recording can replace a still** inside the same phone frame without changing the timing (Pini's next step is real recordings from the apps; the Android CI already records the emulator, `app/android/qa/run.sh` `recstart` and `recstop`; iPhone has no video capture yet).
4. **Screens pack for Pini:** put the eight real Hebrew screens you use (PNG, 1320x2868, nothing else from the 231 MB artifact) into the draft release `promo-video-draft` as `screens-pack`, and send me the link in your first message. Pini will try them in his own image-to-video tool.
5. The first message to the manager is the V-D cut (draft release link, at most ten lines). Everything else in this brief stands.

## Update 3 (9.12.2026, Pini: NOT screen recordings; AI-animated parts inside the screenshots)

Pini wants the screens to stay "screenshots", and his own image and video tool to animate parts inside the picture (clouds, light, snow, tiny skiers on the mountain), then a zoom into one run. The real-recordings idea is dropped. Method (so the app UI stays real and the mountain geometry does not drift):

1. **Picture plates, not whole screens, go to the AI tool.** From each screen that shows the mountain or the village (the mountain with runs, the run scene `13`, the night scene `09`, `02` if it shows the mountain), cut the picture area without any UI card or text into `picture-only.png` and make `mask.png` (white where the picture shows, black where UI sits on top). Keep the original `full.png` too. Put all of it, per screen, in `screens-pack` in the draft release, with a `plate-prompt.txt` per picture (see the generic prompt in `GENERATOR-PROMPTS.md`, section "Animating the screens", adapt it to what is really in the picture). Send the link in your first message.
2. **The tool returns a short locked-camera loop** (5 s, same aspect as the plate). You composite it into the screen: AI motion inside the mask, the real UI pixels pasted on top, unchanged.
3. **The zoom into a run is a plain 2D camera move on the real pixels** (with the tool's upscale if it helps), never a generated push-in, so the runs and lifts do not warp. The zoom target must be the real run the caption talks about.
4. **Automatic check, required:** for every frame, outside the mask the pixels must equal the real screenshot (report the maximum difference); inside the mask, check by eye that no run, lift line or building moved. If a plate fails, use the still with the Level 1 motion instead.
5. **Tiny skiers:** allowed only on the mountain picture as atmosphere (three to five, tiny, no dots, no names, no trails). Never on the run card, weather, recording or menu shots, and no caption may speak about seeing people (the app does not show people on the map).
6. The first cut does not wait for the plates: build V-D with Level 1 motion, make the plate slots work, and swap the plates in when they arrive.

## Update 4 (9.12.2026, after the builder's first report)

- A GitHub release cannot be created from a session (HTTP 403), so every place in this brief that says "draft release `promo-video-draft`" means instead **one private claude.ai artifact page** (owner-only link) that holds the videos, posters and the `screens-pack` files. The source stays on `claude/promo-video`.
- The first report arrived with V-A (33.5 s) before Update 2 was read. V-A stays as a draft. **V-D is still the first cut Pini wants to see; V-B, V-C and the games cuts wait for his word.**
- Price rule: no screen that shows prices (the ski pass screen with real prices stays out of every cut); swap it for another screen.
