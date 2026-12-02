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

## Round 2 direction (Pini, 2.12.2026, after seeing candidates A and B)

Pini: the mountain in the picture looks very, very good (keep it), but the blue, green and red signs are the OLD site look. He does not want that. He wants it more spectacular and more impressive, built on the language of the NEW design.

What changes:
- **Remove** the sign post, the clip-path arrow signs and the blue, green and red sign colors. Those belong to the old site. (Real run colors inside the real mountain render stay, they are data.)
- **Use the new app's language** (see `design/redesign/README.md` and the store shots in run 46914284980, the he montage): the mountain as a full-bleed hero with real light, ink-navy bars and headers (Karantina, white text), snow-white cards with soft shadow, the glass top pill, the round red record dot of the recording bar, the dock, a selected run lit on the mountain (Tatra 2 card is the best example). One accent at most; otherwise ink, snow and the mountain's own light.
- **Make it spectacular:** bigger, brighter, more depth. Allowed: lighting, glow around the peaks, a soft vignette, light snow particles, shadows and a slight perspective on the real app fragments. Not allowed: invented geometry or fake UI; fragments must stay real crops of real renders (iOS run 46914284980 or the Android store shots from `qa/run.sh store`).
- **The three abilities stay, in Pini's order** (record the ski day and the app recognizes lifts and runs; a friends group and meetups on the mountain; exact details on every run), but shown as real app fragments (recording bar, meetup or group card, Tatra 2 run card) with at most a short Karantina caption, not signs. Weather, lift activity and food are in the text description, not in the image.
- Keep the Gudi wordmark small. Keep text inside the central 630x630 and the file under 300 KB.
- Deliver **two new candidates** (C: the night mountain Pini liked; D: a bright snowy day, golden hour only if a clean real render exists, no color grading that fakes it). If you need a cleaner shot (no pill or buttons) say exactly which one and the manager asks DevOps for a run. Same stop rule: show Pini, wait for his choice, touch `site/` only after.
- If you think this bar needs a stronger model (Fable) or a tool we lack, say so in one line instead of compromising.

Addendum (Pini, 2.12.2026): include the runs button of the dock (the "28 runs" button next to the record dot and the menu pill) in the image, so it is truly the same language as the app. Use the real dock fragment from the render, not a redraw.

## Round 3 direction (Pini, 2.12.2026, after seeing C, D, E)

Pini: the images still contain components in the OLD design language: the white card itself and the blue component with the run name (Tatra 2), and the same in the meetup card ("Goodaura" sign on a paper card).

Cause (manager): the Tatra 2 card and the meetup card were cropped from the 1.2.0 store shots, which come from LEGACY screens (`map:Tatra_2` is the old map screen with "(מפה רשמית)" in the card; `meet:...+card` is the old meetup card). The new shell has its own run card (`runs:card:Tatra_2`: glass frame, radius 28, profile, numbers, film button; spec `design/handoff/2026-11-27-redesign-run-card/README.md`), shelf, people sheets and day drawing.

Rules for round 3:
- **Source fragments only from the new shell**, from the green `ios.yml shots=all` run 46879840659 (`runs-*`, `shell-*`, `people-*`, `dayrec*`) or the Android store shots (`qa/run.sh store`). Never from `map:`, `meet:`, `home`, `grp:page`, `games` routes.
- **Forbidden in the image:** white paper cards, the clip-path sign shapes (blue, green, orange or red) with names, "(מפה רשמית)", the paper meetup card. If the new run card still has a coloured sign in its head, crop it out or choose a fragment without it (the profile and the three numbers, the shelf strip, the lit run on the mountain).
- **Allowed new-language pieces:** the glass top pill, the dock (record dot, runs button, menu pill), the shelf and its cards, the new run card body (profile, numbers), the lit selected run on the mountain, the day drawn on the mountain, the group and meetup sheets of the new shell, Kobi's tag.
- Keep the wide renders (`claude/share-preview-wide`) and the captions' ink bars. Before building, send the manager a one-line list of the fragments you chose and their source file names, with the new shell's file name each came from. The manager checks it against the rule, then the candidates go to Pini.

Addendum to round 3 (Pini, 2.12.2026): "and in general the square components". No hard-cornered rectangles anywhere in the image: this includes the ink caption bars of C, D, E. The new language is rounded: glass pills and cards with large radius (28 on cards, full pills for bars and buttons), soft shadow. Captions become rounded glass or ink pills, fragments are cropped with the new shell's own rounded corners (do not crop a rectangle out of a render; cut along the real rounded frame or mask it with the same radius).

## Round 4 direction (Pini, 2.12.2026, after seeing F and G)

Pini: the images came out not good at all. The mountain background is excellent, but these images must convince people to DOWNLOAD AN APP, so they must read as an app.

What was wrong (manager): floating fragments (a card, a row, the dock) on a mountain read as a poster of loose UI pieces, not as an app. People recognise an app by seeing the app: a phone showing the real screens.

Round 4 rules:
- **Keep the background Pini likes:** the live 3D mountain, full-bleed (route `live:<light>+wide=1`, run 46933295768). Darken or vignette only on the text side so the text reads.
- **Show the app as an app:** one big phone (real iPhone-style device frame drawn in code, thin rounded bezel, the screen's own rounded corners) with a real FULL-SCREEN render of the new shell, plus one or two more phones behind it, slightly rotated and overlapping, each with a different real screen. Candidate screens from the new shell only (ios.yml run 46879840659): the mountain with the dock and pill (`shell-he-night`, `shell-he-day`), the run card (`runs-card-he-*` or `runs-cardfull-he-*`), the ski day drawn on the mountain (`dayrec*` if clean), the group and meetup sheet (`people-meetups-he`). No hint overlays, no "Example" badges, no legacy routes (`map:`, `meet:`, `home`, `grp:page`, `games`).
- **Next to the phones:** the app icon (our own, from the repo), the word Gudi, ONE short plain Hebrew line (for example "האפליקציה לגולשים בגודאורי"), no list of features in the image (the features are in the description text). No store logos or badges; if a hint of availability is needed use a plain rounded pill "iPhone ו-Android" only if it fits.
- Everything rounded, no sign shapes, no hard-cornered boxes. Keep the important content (phone, icon, Gudi, the line) in the central 630x630; the full 1200x630 may carry the extra phone and the mountain.
- Deliver two candidates (night and day). Same rule as before: send the manager a contact sheet of the chosen screens and layout sketch first, the manager checks, then you build, push, tell the manager, and the manager forwards to Pini. No site/ change until Pini chooses.

## Approved description (Pini, 2.12.2026, his own wording)

Title stays `Gudi: מפת הסקי של גודאורי`. Description (og:description, twitter:description and the page text), Pini's text with only two punctuation fixes (a comma between "רמת קושי" and "שיפוע", and a hyphen in "תלת-ממד"):

הקלטת יום הגלישה שלכם כולל זיהוי הרכבלים והמסלולים שעברתם, עם סיכום יומי מלא. פתיחת קבוצה עם החברים לקביעת נקודות מפגש על ההר. מפת ההר בתלת-ממד, מזג אוויר, מצב הרכבלים, מקומות אוכל, פרטי מסלולים, רמת קושי, שיפוע וסרטונים אמיתיים. ויש אפילו משחקים.

Default alt text (Hebrew): "האפליקציה Gudi בשלושה טלפונים, על רקע ההר של גודאורי".
Not applied yet: Pini still has to choose the image (night or day, with or without the icon). `site/` stays untouched until then.

## Round 5 direction (Pini, 2.12.2026, after seeing N and D4)

Pini: (1) every phone should show something SPECIAL about the app, not just the mountain; (2) maybe also show that there are games.

- **Each phone = one special thing, in Pini's order of importance:** (a) the ski day: the recorded day with its summary (new-shell day screens: `dayrec3:ridge`, the day drawn on the mountain, `shell-rec-*`); (b) the group and the meetup points (`people-meetups-he`, the group sheet); (c) a run's details with slope, level and the real videos (`runs-cardfull-he-*`, open card with the video rows). If there is room for a fourth: weather, lift status or food from the new shell (`shell:food`).
- **Layout consequence:** in round 4 the back phones were covered and showed only a strip. Re-lay the phones so the special part of each screen is visible (e.g. three phones side by side, slightly rotated and overlapping only at the edges, the middle one a little larger). Keep the icon, Gudi and the line, and the central 630x630 rule; the main special thing must sit in the centre.
- **Sample badges:** a sample day carries the "Example" tag. For a marketing image prefer a real recorded day from a QA trip state if a clean one exists; if the only available day screen has the tag, tell the manager which and why before using it.
- **Games:** the games screens in the app are still in the OLD design (the colored sign arrows on a post; the games redesign is a later item). Do NOT put the games list screen in a phone. If a game-play screen exists that looks clean in the new language, you may show it; otherwise the games go only into the description text. Send the manager what you find.
- Same flow: contact sheet and layout sketch first, the manager checks, then build night and day, push, tell the manager. Description text is approved (see the section above); Pini may add "ויש גם משחקים" at the end, the manager will confirm.

## Round 6 direction (Pini, 2.12.2026, final steps)

Pini chose the DAY version ("more beautiful") and approved adding "ויש אפילו משחקים." to the end of the description (updated above). He asked why there are 4 phones and where the app name, the icon and maybe a short sentence are (they were a small row at the top, too easy to miss).
- **Build only the day image** (`og-d6.jpg`, plus `-400.png` check). The night version is dropped.
- **Three phones, not four:** the main mountain picture screen in the middle (largest, `shell-flag-he-day`), run details (`runs-cardfull-he-day`) and the ski day summary (`mydays-he-day`). The menu phone is dropped; groups are the meetup flag on the main screen and games, food and weather are in the sentence and the description.
- **A big brand block** with the room the fourth phone leaves: the app icon large (about 150 px), `Gudi` large in Karantina, the line `האפליקציה לגולשים בגודאורי` clearly readable, and ONE short sentence under it: `מקליטים את יום הגלישה, נפגשים עם החברים, ויש אפילו משחקים`. Keep the pill `לאייפון ולאנדרואיד`. The brand block must stay readable at the 400 px check size.
- The old "central 630x630" rule is relaxed: it is a 1.91:1 image for the large link card. Keep icon, name and the main phone as near the centre as the layout allows.
- Background unchanged (live 3D terrain); phone screens stay picture mode. Push, tell the manager the shots used; the manager forwards to Pini. After Pini's final yes: `site/og-app.jpg`, `site/app.html`, app-link test, branch push.

## Trim for WhatsApp (2.12.2026, evening, Pini)

On Pini's phone WhatsApp showed six lines and cut the end (`ויש אפילו ...`, 8 characters over). The description was shortened by 22 characters, the structure and the ending kept: `שלכם` and `שעברתם` removed, `, עם סיכום` became ` וסיכום`, and `פתיחת` removed. Live text:

הקלטת יום הגלישה, כולל זיהוי הרכבלים והמסלולים וסיכום יומי מלא. קבוצה עם החברים לקביעת נקודות מפגש על ההר. מפת ההר בתלת-ממד, מזג אוויר, מצב הרכבלים, מקומות אוכל, פרטי מסלולים, רמת קושי, שיפוע וסרטונים אמיתיים. ויש אפילו משחקים.

The next share test needs a new URL (WhatsApp caches by URL), for example `/app?s=w2`.

## Pini's own trimmed wording (2.12.2026, night)

After the first trim Pini sent his own version, which keeps `שלכם` and drops the `ה` of the lifts and runs. Live text (a comma added after `רכבלים`, and the hyphen in `תלת-ממד`, as in the earlier approved text); 230 characters (the first version had 247, the first trim 227):

הקלטת יום הגלישה שלכם, כולל זיהוי רכבלים, מסלולים וסיכום יומי מלא. קבוצה עם החברים לקביעת נקודות מפגש על ההר. מפת ההר בתלת-ממד, מזג אוויר, מצב הרכבלים, מקומות אוכל, פרטי מסלולים, רמת קושי, שיפוע וסרטונים אמיתיים. ויש אפילו משחקים.

## Title says app (2.12.2026, night, Pini)

Pini: the preview never says it is an app. The Hebrew title of `/app` is now `Gudi: אפליקציית הסקי של גודאורי` (was `Gudi: מפת הסקי של גודאורי`, the store name), and the line under the name on the page is `אפליקציית הסקי של גודאורי`. Hebrew only; en, ru and ka keep the store names. The share image already says `האפליקציה לגולשים בגודאורי`.
