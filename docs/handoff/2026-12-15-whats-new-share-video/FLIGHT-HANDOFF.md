# Hand-off: the share video as a real 3D flight (15.12.2026, Fable builder 1)

Builder: `session_017QrNwAPce2xdp98pmvyD5N` (Fable, high). Stopped at its token line with the engine working and the
video NOT finished. Branch `claude/whats-new-share-video`. Nothing posted, nothing sent to Pini, v4 on the review page is untouched.

## What exists and works

A ray-marched 3D flight over our own elevation model, rendered in headless Chromium (software WebGL, no GPU needed):

| File (all under `design/promo-video/`) | What |
|---|---|
| `season-flight.html` | the page: `?mode=3d` (live flight), `final` (pre-rendered frames under the captions), `text` (captions on black); `?L=he|en`, `?s=` canvas scale, `?q=0` one sample |
| `flight/terrain.js` | decodes `site/data/terrain.json`, bicubic x4, bakes sky visibility and slope |
| `flight/gl.js` | the renderer: terrain march, snow and rock, sky with cirrus, stars and moon, haze, the sea of cloud, the lines (hollow run, hollow cable, snow band), lamp point lights, sprites, sub-frame accumulation, bloom and tone map |
| `flight/env.js` | light presets by hour (`gold`, `sunset`, `blue`, `night`, `dawn`, `sunrise`, `morning`) and their blending |
| `flight/scene.js` | the data (approximate routes, lit line, snowmaking runs, lamps, snow guns, the map mask of groomed runs, roads and village), the eight beats, a camera per beat, what is drawn when |
| `flight/overlay.js`, `flight/overlay.css` | **stub**: the captions are not written yet |
| `flight-render.mjs` | `sheet` (fast contact sheet), `stills`, `3d` (frames to `out/flight/`, `--part i/n` for parallel processes), `tiles`, `final`, `text` |

Beats (26 s, cuts on half seconds): cover 0-3, Tatra 3 3-7, lifts 7-10, night lighting 10-13.5, snowmaking 13.5-17, Kobi 3 17-20.5, cameras 20.5-23.5, end card 23.5-26. Light runs sunset, blue hour, night, dawn, sunrise, morning.

Data rules kept: only `new-routes.json` routes and `litLines` (`new-goodaura-3`) and the snow `refs` of `whats-new.json` are drawn; existing runs, roads and village outlines come from the repo's own data; no picture of any kind is an input.

## Plain verdict (seen on full-size stills and contact sheets, not on a finished cut)

- It is a different thing from v4: a real camera flying over the real shape of the mountain, with moving light. Dusk, night and dawn already have mood: the Tatra 3 line racing toward the sunset, the lamps coming on as a string of warm pools with the village lit behind, Kobi 3 dropping into the shadowed valley with lit peaks.
- It is **not yet "spectacular and realistic"**. It reads as good stylised CG, not as footage. The weak points, worst first:
  1. **Daylight snow is washed and mottled** (cover, cameras, end card). Suspects: the soft-shadow penumbra on grazing slopes (`shadow()`, `k=9`), too little contrast between sun and sky light, too bright exposure in `gold` and `morning`.
  2. **Rock patches are still blobs** with hard edges. The 40 m model has few true cliffs; rock should follow slope and fine noise only, or be dropped on the ski side.
  3. **Snow guns read as street lamps** from far (the work light sprite is larger than the plume). Smaller light, denser and longer plume, closer camera.
  4. **Lamp glare is white**; the warm pools on the snow are right. Warm the glare, add a faint light cone.
  5. Cover and end card are too far and too flat; they must be the best frames (the first frame is the poster).
  6. No skiers, lift cables or buildings give scale. The existing lifts (real data) as thin cables with towers would help most.
- Render cost: 6 to 13 s a frame at 1080x1920 (2 to 3 sub-frames), about 5.5 s a frame with two parallel processes on this 4-core machine. A full 26 s cut is 780 frames: **about 75 minutes** with `--part 0/2` and `--part 1/2`. Hebrew and English share the 3D frames; only the caption pass (fast) differs.
- What would lift it most, if Pini wants footage-grade realism: a machine with a GPU (the same code runs 50 to 100 times faster, so path-traced light or a 10 m model become possible), or a higher-resolution elevation model (ours is 40 m; hosts for open 10 to 30 m models are not on the allowlist), or picture plates from Pini's generator for the cover and end card. None is required to finish this version.

## What is left, in order

1. **Look pass** on the six points above (each is a small change in `gl.js`, `env.js` or `scene.js`; check with `flight-render.mjs stills 1.5,5.6,12.9,15.6,19.6,22,25`, about a minute).
2. **Captions** in `flight/overlay.js` (`Flight.overlay(el, lang)` returns `{ seek(t) }`): Heebo from `app/ios/Gudi/Resources/Fonts/heebo.ttf` (already in `overlay.css`), tokens ink `#0E2233`, accent `#6B3FD4`, run blue `#1B6FDB`; texts and their register are in `REPORT.md` (the v4 table) and in `new-season.html`. Rules: captions between y 210 and 800; a counting number sits in a fixed-width box (Heebo digits are proportional); after its 0.4 s entry a line must not move at all; `הקו משוער` beside each new run; `בהקמה, לפי MTA` on lifts and lighting; no "live" word on the cameras; the end card is `Gudi` in English with the icon (`app/ios/Gudi/Assets.xcassets/AppIcon.appiconset/icon-1024.png`).
3. **Camera tiles**: `flight-render.mjs tiles` writes two of our own 3D views (`out/flight/tile-soliko.jpg`, `tile-kudebi.jpg`) for the tiles of the cameras beat (never the cafe's stream).
4. **Full render**: two processes `3d --part 0/2` and `3d --part 1/2`, then `final he` and `final en` (two-pass H.264, under 11 MB), `text he|en` for the stability tracker (no caption may jump more than 1 px while held; measure on the final mp4 too).
5. Stills 1080x1920 and 1080x1350, publish to the review page https://claude.ai/artifact/E8iihNHaeejXTWz479AS2W with `url`, update `REPORT.md` and `design/promo-video/README.md`, push, report to the manager.

## Not proven

- No finished cut exists; motion was judged from contact sheets and one short test clip of the night beat.
- The mp4 size at this much whole-frame motion (v4 was still plates): the two-pass encode is written but untested.
- WhatsApp, Telegram and TikTok playback, as before.
