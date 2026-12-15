# Brief: a beautiful shareable "what is new this season" video and image (15.12.2026)

Owner: the manager session. Builder: one Opus session (effort high). Pini asked for this on 15.12.2026: "a picture or a short video that simulates what is new, beautifully; it does not have to be exactly like the app, it has to be beautiful and show what is new, so I can share it". Then he added: "also the live cameras".

**Nothing is posted, sent or spent by the builder.** Pini shares it himself, in WhatsApp and Telegram groups of Israeli skiers (Hebrew first).

## What to make

1. **A short vertical video**, 1080x1920, 12 to 18 s, H.264, 30 fps, with a silent AAC track (so Telegram does not loop it like a GIF), `+faststart`, under 12 MB. Silent: Pini adds sound himself inside his tool.
2. **One still image** that works alone as the share picture (1080x1350 and 1080x1920 versions), the strongest frame of the video or its own poster.
3. Hebrew first. If it costs little, an English cut with the same timing.
4. A private review page (an Artifact page) with the video, the stills and a download for each file. The rendered files do not go into the public repo; only the source (HTML or script, assets that are already in the repo) does.

## What it shows (only these, nothing else)

The six items MTA announced as new for 2026/27 (the six `announced: true` items in `site/data/whats-new.json`, sources in the file), plus the cameras:

1. **Tatra 3**, a new blue run (3 km per MTA).
2. **Kobi 3**, a new blue run (3 km per MTA), on the Kobi side.
3. **Two T-bars** replace the Khada and Snow Park chairs.
4. **A covered carpet** in the beginner area.
5. **Night lighting** on the New Goodaura slope.
6. **7.5 km of new snowmaking** (the snow guns are not new: never say "new snow guns", only the new km of snowmaking).
7. **Live cameras (Pini's addition):** watch the Soliko and Kudebi live streams inside the app.

## Hard rules (accuracy and honesty; the project's most important rules)

- **Nothing announced is open or running.** The T-bars, the carpet and the lighting are "being built, per MTA". Never "now open", "open now", "available", "lights up tonight". Words that are safe: "new this season", "announced for 2026/27", "being built" for lifts and lighting. The only date that is firm is the season opening, **20.12.2026** (MTA confirmed); say nothing about when a new thing opens.
- **No run line is presented as exact.** Rule 1: do not invent geometry. Rule 2: the official MTA map is a protected illustration, never copied or traced. Draw the mountain in our own art (the app's painted mountain renders, or a stylised mountain of your own) and show the new runs and lifts as a *stylised* line or icon, in the app's approximate look (hollow line, a four-point star on it), never as a surveyed route on a real map. No MTA picture anywhere.
- **No real footage of the cameras.** The two streams are a cafe's public YouTube channel (`Vitamin Cafe`); do not capture or show their picture. Draw a camera tile of your own (a frame, a small live dot, the camera's name) and the line "watch inside the app". Do not claim a stream is live right now; say the cameras can be watched in the app. (Playback inside the app is not yet proven on a phone; Pini decides when to post.)
- Do not name any person or friend. No prices. No passport, flight or personal detail.
- Do not say the games or anything else is new: only the list above.

## Look and text

- **Beautiful first.** Pini rejected earlier work as generic or off the app's language. This one may leave the app's exact screens, but it must feel like the same product: the app's painted mountain at dusk and night for the night lighting, snow white and the sign blue, Karantina for the headline word and IBM Plex Sans Hebrew for text (fonts are in the repo), the corduroy and star marks of the "new" look.
- **Story, not a list.** One idea that carries the eye from the top of the mountain down: each new thing arrives where it belongs on the mountain, one after the other (the tour order of `design/handoff/2026-12-14-new-this-season-tour/README.md`: the carpet and T-bars low, Tatra 3, night over New Goodaura, snow rising on Soliko and Kikilo, a turn to the Kobi side for Kobi 3), the cameras last, then the app name. Count-up for 3 km and 7.5 km is welcome.
- **Text:** native Hebrew, short, plain words, informative, not poetic and not marketing slogans. Examples of the register: `חדש העונה בגודאורי`, `מסלול כחול חדש: Tatra 3`, `7.5 ק״מ שלג חדש`. No sentence that explains the animation. Text must be read in under a second per line, large, in the safe area (phone UI covers the bottom 250 px and the top 200 px).
- End card: the app name `Gudi` and one line that it is on Android and iPhone. No link inside the picture (Pini adds his tagged link in the message).
- Must still read when played muted, small, in a WhatsApp preview. The first frame is the poster: make it the best still.

## Tools already in the repo

`design/promo-video/` has the frame-by-frame HTML renderer (`render.mjs`, Playwright screenshots plus `ffmpeg`), the app's clean mountain renders at seven hours of the day (see its README, "What is real and what is drawn"), fonts, and `reel.html` as a structure example. Reuse it; add your template under `design/promo-video/` (for example `new-season.html`). Chromium: `PW_CHROME=/opt/pw-browsers/chromium`.

## Delivery

- Branch `claude/whats-new-share-video`; docs and source only; **do not push to `main`** (the manager merges). No app or site code, no deploy.
- A short report in the same folder (`REPORT.md`): what you made, the file names and sizes, what is drawn versus real, anything you could not check (WhatsApp and Telegram playback is not checked from the cloud).
- Message the manager when the review page is ready (ten lines at most with the link). Report once at the end, or earlier only if stuck.
- Run the review (look at the frames yourself, at phone size, with the text safe areas) before you report; fix what you find.

## Status

Row in `docs/STATUS.md`; Monday item on the board `5105298795`.
