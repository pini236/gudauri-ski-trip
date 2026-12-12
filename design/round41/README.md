# Round 41: the share preview of the app link `/app`
(Numbered 41: the brief said round 38, which is already the live-screen round of 13.11.2026.)

**The request (Pini, 2.12.2026):** when `https://gudauri-ski-trip.vercel.app/app` is shared in WhatsApp, a spectacular image in the new design that shows what the app does. Brief: `docs/handoff/2026-12-02-share-preview/BRIEF.md`. **Waiting for Pini's choice; nothing in `site/` has changed.**

Both candidates are 1200x630, built only from real app renders: crops of the iOS store screenshots (run 46914284980, Hebrew, 1320x2868), cut by `crop.sh` into `src/`. No geometry is drawn by hand, no resort logo, no official map. The three signs are the app's own sign (Karantina, the left arrow clip-path, piste colours). Everything that matters sits in the central 630x630 (WhatsApp's small square).

| | Candidate | What it shows |
|---|---|---|
| A | **Night, a sign post** (recommended) | The night mountain (Bidara, Sadzele, Kudebi, the runs), a post with Gudi on its plate and the three signs. Least text, reads from far, the strongest picture |
| B | **Night, three app windows** | The same mountain behind; each sign beside a real window: the record bar, a meetup card, the Tatra 2 card (length, drop, steepest part) |

Signs: `מקליטים את יום הגלישה`, `קבוצה ומפגשים עם החברים`, `כל מסלול: שיפוע, קושי וסרטונים`; under Gudi: `אפליקציה לגולשים בגודאורי`. Weather, lifts and food go in the description, not the image.

Files in `shots/`: `og-a.jpg`, `og-b.jpg` (the share files, JPEG sRGB progressive, about 80 to 95 KB, under WhatsApp's 300 KB), `og-*.png` (the same, lossless), `og-*-sq.png` (the central square), `og-*-400.png` (the size of a chat preview).

The golden-hour painted mountain the brief names is not in the store shots as a clean render (`03-sunset` is a dusk view under the map's buttons, and `02-today` is dimmed by a hint), so both use the night render, which is the cleanest. A golden-hour version needs a clean render first (an Android or iOS QA shot without overlays).

## How it is built

```
sh design/round41/crop.sh <unzipped ios-store-shots artifact>   # once: src/*.jpg
node design/round41/build.mjs                                   # shots/og-a.*, og-b.*
```

After Pini chooses: copy the chosen `shots/og-<x>.jpg` to `site/og-app.jpg`, and in `site/app.html` set `og:image` to `https://gudauri-ski-trip.vercel.app/og-app.jpg?v=1` (a new file name, so WhatsApp reads it again), with the alt text and the approved title and description.

## Round 2 (Pini, 2.12.2026): keep the mountain, the new design language

Pini on A and B: the mountain is very good, but the blue, green and red arrow signs are the old site; he wants it more spectacular, in the new app's language. Direction: `docs/handoff/2026-12-02-share-preview/BRIEF.md`, "Round 2 direction".

The arrow signs are gone. The hero is now the app's own painted mountain (the picture stage, a clean QA render with no pill or buttons: `stage-night`, `stage-after`, `stage-sunset` of `ios.yml` run 46879840659, 1206x2622). The three abilities are real crops of the app's fragments, each under one short ink caption (Karantina, white on ink): the dock of the app (the red record dot, the runs button "28 מסלולים", the menu pill; Pini's addendum, cut from the night store shot `09-night-he`) under `מקליטים את היום, והמסלולים מזוהים לבד`, a meetup card (`קבוצה ומפגשים עם החברים`), the Tatra 2 card with length, drop and the steepest part (`שיפוע, קושי וסרטונים לכל מסלול`). Gudi sits small in a glass pill. Added light only: a glow behind the peaks, a soft vignette, light snow at night; the sides take the render's own edge colours row by row.

| | Candidate | |
|---|---|---|
| C | **Night** (recommended) | The mountain Pini liked, the strongest contrast for the white cards and the red dot; the dock is the night one, so it sits most naturally here |
| D | **Bright snowy day** | The same frame in the afternoon light |
| E | Sunset (extra) | The app's own sunset light, not a colour grade; offered because a clean render exists |

Files: `shots/og-c.jpg`, `og-d.jpg`, `og-e.jpg` (80 to 90 KB), with `.png`, `-sq.png` and `-400.png` as before. Build: `sh design/round41/crop.sh <ios-store-shots dir> <ios-screenshots dir>`, then `node design/round41/build2.mjs`.

**The limit:** the painted mountain exists only as a portrait phone render, so in a 1200x630 frame it stands in the middle and the sides are its edge colours. A landscape render of the same stage (iPad or iPhone in landscape, at night, noon and sunset) would fill the whole width without fades; that needs a DevOps QA run, not a stronger model.

## Round 3 (Pini, 2.12.2026): only the new shell, nothing square

Pini on C, D, E: the white card, the blue run-name sign and the paper meetup card are still the old look (they came from the legacy store-shot scenes); then, no square components at all. Rules: BRIEF "Round 3 direction" and its addendum.

- **Hero:** the live (3D) mountain filling the whole 1200x630, no side fade. The painted picture cannot do it (it covers its frame, so a wide frame shows only a band of the portrait painting); the live camera widens with the frame. Rendered by a DEBUG-only QA route `live:<light>+wide=1` on branch `claude/share-preview-wide` (never merged to `main`), `ios.yml shots=share` run 46933295768. The sunset key rendered blank there, so this round has night and day only.
- **Fragments, all from the new shell (`ios.yml` run 46879840659), all rounded:** the dock (`shell-he-night.png` / `shell-he-day.png`, fully round), the next-meetup row of the group sheet (`people-meetups-he.png`, radius 28), the run card body with the profile and the three numbers, head cut away (`runs-card-he-day.png`, radius 28). Captions are ink pills. Checked by the manager on `shots/frag-check.png`.
- Files: `shots/og-f.jpg` (night, recommended), `shots/og-g.jpg` (bright day), 140 and 159 KB. Build: `node design/round41/build3.mjs`.

## Round 4 (Pini, 2.12.2026): it must read as an app

Pini on F and G: the mountain background is excellent, but loose fragments do not read as an app. Direction: BRIEF "Round 4 direction".

- Background: the live 3D mountain full-bleed (as F/G), shaded only on the text side.
- One big phone (frame drawn in code: thin dark bezel, the screen's rounded corners) with a real full-screen new-shell render (`shell-he-night` / `shell-he-day`), and two phones behind it, rotated, with `shell-run-he-day` (a run card over the mountain) and `shell-rec-he-day` (the dock while recording). All from `ios.yml` run 46879840659; no hints, no Example badges, no legacy routes. `shots/screens-r4.png` shows the four screens.
- Beside the phone: the app icon (`app/ios` AppIcon), Gudi, one line "האפליקציה לגולשים בגודאורי", and a glass pill "לאייפון ולאנדרואיד" (Hebrew only, so no mixed-direction line). Main phone, icon and text sit in the central 630x630; the two back phones lean out to the left.
- Files: `shots/og-n.jpg` (night) and `shots/og-d4.jpg` (day), 139 and 161 KB. Build: `node design/round41/build4.mjs`.

## Round 5 (Pini, 2.12.2026): each phone shows one special thing (draft)

Three phones side by side over the live mountain, the middle one larger: (a) the ski days with their summary (`mydays-he-day`: 3 days, 21 descents, 8420 m, 46.3 km, each day with its drawn day), (b) the group, through the menu sheet over the mountain (`shell-menu-he-day`: the group tile, the days, lifts and weather, food; the manager's fix: `people-meetups-he` had an empty top third), (c) a run's details with slope, conditions and real videos (`runs-cardfull-he-day`). Above them in one row: the icon, Gudi, the line and the "לאייפון ולאנדרואיד" pill. Contact sheet: `shots/screens-r5.png` (also `records-he-day`, a clean alternative for (a), and the game screen `descent-play-he`, not used: it carries the old arrow sign). Files: `shots/og-n5.jpg`, `shots/og-d5.jpg`; build `node design/round41/build5.mjs`.

Manager's fixes (2.12.2026): no overlap that cuts a number or a label (phones side by side, ±4°), the right phone is now the menu sheet, and the night background is lifted (brightness 1.45, grading only). `mydays-he-day` keeps its small "דוגמה" tag as an honest marker (manager).

Pini's change (2.12.2026): the big middle phone is the mountain picture screen. It is `shell-flag-he-day` (pill, dock, and a group meetup flag "18:15" on the mountain), with the ski days (`mydays-he-day`) on the right and the run card (`runs-cardfull-he-day`) on the left. A fourth phone for the group does not fit the central 630 at a readable size (each side phone would drop to about 130 px wide), so the group shows as the meetup flag on the main screen and in the description text.

Final round 5 layout (2.12.2026, after Pini's "and not 3D"): every phone shows the picture mode only (the shell QA routes wait for the picture stage; `shell:live` is never used); the background stays the live 3D terrain (Pini). Phones: middle `shell-flag-he-day` (the mountain picture, pill, dock, meetup flag 18:15), left `runs-cardfull-he-day`, right `mydays-he-day`, and a fourth, `shell-menu-he-day` (group tile, lifts and weather, food), outside the central square on the far right.

## Round 6 (Pini, 2.12.2026): the day version, three phones, a big brand block

Pini chose the day version. `shots/og-d6.jpg` (170 KB, with `-400.png`): the live 3D terrain by day behind; three phones in picture mode (middle and largest `shell-flag-he-day`, left `runs-cardfull-he-day`, right `mydays-he-day`); on the right a brand block: the icon at 150 px, Gudi in Karantina at 120 px, the line "האפליקציה לגולשים בגודאורי" on one line, the sentence "מקליטים את יום הגלישה, / נפגשים עם החברים, ויש אפילו משחקים" (broken after the first comma) and the pill "לאייפון ולאנדרואיד". Build: `node design/round41/build6.mjs`.
