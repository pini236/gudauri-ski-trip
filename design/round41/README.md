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
