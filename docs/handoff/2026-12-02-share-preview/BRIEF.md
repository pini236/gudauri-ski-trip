# Share preview of the app link `/app`: a spectacular image, round 38

**Owner of the task:** a new Opus session (Pini, 2.12.2026: "Opus is fine, no Fable needed"). Effort: high (new graphic design).
**Manager:** `session_01SJ69hvPgsv988fpVSzFq8z`. Replies to Pini are the manager's job; you report to the manager in at most ten lines.

## What Pini wants (his words, translated)

- When someone shares `https://gudauri-ski-trip.vercel.app/app` in WhatsApp, the preview must show **a really beautiful, spectacular image**, in the new design. Today WhatsApp shows only the old app icon (the page and `site/og.jpg` are served correctly, so the likely cause is WhatsApp's stored preview of the earlier link; a new file name fixes it).
- The image and the text must **show the app's abilities well and make them stand out**. Not "marketing" language, no hype, no hook line. Skiers care about: recording the ski day (the app recognizes the lifts and runs by itself; stays on the phone); a friends group and meetups on the mountain; weather; lift status; food places; exact details on every run (steepness, level, difficulty, videos). **Not** "3D lit by the hour of the day": that does not interest skiers.
- Natural Hebrew that **describes** each ability, not keyword fragments.

## What to make

1. Two candidate images, 1200x630, in the new design language (read `design/README.md`, `design/redesign/`, the store screenshots below). Real app renders only; do not invent geometry, do not draw a map by hand (accuracy rules in `CLAUDE.md`). No resort or MTA logos, no MTA official map. The app is unofficial.
2. Content: a hero from the real new-design renders (the painted mountain at golden hour is the strongest) plus **three sign tiles** in the app's own sign style (Karantina headings, the clip-path arrow sign): (1) `מקליטים את יום הגלישה` (2) `קבוצה ומפגשים עם החברים` (3) `כל מסלול: שיפוע, קושי וסרטונים`. Weather, lifts and food go in the description, not the image. Keep the word "Gudi" as the brand. Little text.
3. **WhatsApp crop:** the preview often shows a small centred square, so everything that matters sits in the central 630x630. File size under 300 KB (WhatsApp is strict), JPEG, sRGB. Output name `site/og-app.jpg` (a separate file: the home page keeps `og.jpg`).

## Sources

- Real new-design screenshots: GitHub Actions artifact `ios-store-shots` of run 46914284980 (artifact id 15628310651, `gh api repos/pini236/gudauri-ski-trip/actions/artifacts/15628310651/zip`; 1320x2868 and 1206x2622; he, en, ru). Best candidates: `03-sunset-he.png`, `02-today-he.png`, `07-group-he.png`, `06-meet-he.png`, `01-run3d-he.png`. If the artifact expired, ask the manager for a re-run of `ios-store-shots.yml`.
- The previous share image and its builder: `design/round27/` (`og.py`, `README.md`). Design notes of the link page: `design/round28/README.md`.
- Tools: ImageMagick works here; Python PIL is broken in some cloud sessions (check first).

## Process (CLAUDE.md rule 7: show first, wait for Pini)

1. Build the two candidates in `design/round38/` (README with what each is), and show them on the design canvas if the standard process allows it (`design/README.md`); also send the two PNG files to the manager so Pini can see them in the chat.
2. **Stop and wait** for Pini's choice. Nothing in `site/` changes before it.
3. After approval: write `site/og-app.jpg`; in `site/app.html` set `og:image` to `https://gudauri-ski-trip.vercel.app/og-app.jpg?v=1`, the alt text, and the approved title and description (the manager sends the approved text); update `site/README.md` if needed; run the app-link test only (`npm run test:quick -- tests/<the app-link spec>`); push the branch (not `main`); the manager merges after the branch run is green.
4. Register your row in `docs/STATUS.md` (Site: `site/app.html`, `site/og-app.jpg`; Canvas: `design/round38/`) before starting, return it to "free" at the end, add a log line (three lines at most), and add the round to `README.md` / `design/README.md` as the other rounds are.

## Do not

- Do not touch `site/index.html`, `site/og.jpg`, the apps, or any live service.
- Do not claim "live lift status": it is not connected before the season (STATUS item 18). The manager decides when "lifts" appears in the text.
- Do not add superlatives ("the best", "the only") or competitor names.
