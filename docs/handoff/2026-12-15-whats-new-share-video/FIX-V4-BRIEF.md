# Share video v4: fix the moving captions and the night glow (15.12.2026)

Builder: Opus, medium effort. Branch: `claude/share-video-v4-fix`. Nothing is published, posted or deployed by you; the manager delivers to Pini.

## Context

- **What:** the vertical "new this season" video for the Gudi app (Gudauri, season opens 20.12.2026), 24 s, Hebrew and English, 1080x1920, plus stills. Pini shares it himself in Israeli WhatsApp, Telegram and TikTok groups.
- **Which version:** v4, the informative one Pini likes: the app's own painted mountain pictures with the drawn approximate lines, captions, lamps, snow, camera tiles and the `Gudi` end card. Source: `design/promo-video/new-season.html` (with `new-season-geo.js`, `new-season-geo.py`, `render.mjs`) on branch `claude/whats-new-share-video` (head `bdaf4eb3`, not merged; v5 of the same branch is a 3D flight Pini rejected, out of scope). Delivered files: artifact https://claude.ai/artifact/E8iihNHaeejXTWz479AS2W, `gudi-new-season-he.mp4`, `gudi-new-season-en.mp4` and stills. Start with `git checkout -b claude/share-video-v4-fix origin/claude/whats-new-share-video`, then merge `origin/main` (the data below is on main).
- **Pini's words (15.12, he, on this video):** "when the text appears it moves a bit sideways; look at the text in Tatra 3 when it appears, you will see it moves." He also said the night part should be on the right line.

## Measured on the delivered Hebrew mp4 (caption band, white text, 30 fps)

Method: `docs/handoff/2026-12-15-whats-new-share-video/caption-band.py <mp4> <y0> <height>` prints the white-pixel left edge `x0`, right edge `x1` and centroid per frame (title band y 330 to 400; background snow can add noise).

- `3 מעליות חדשות` card, 3.27 to 3.53 s: the title's right edge goes 1024 to 1006 (18 px) while the left edge stays, so the block changes width as it settles.
- `Tatra 3` card, 6.27 to 7.03 s: the title enters from above (first frames cut at the top of the band); the count `0.0` to `3.0` draws each new digit over the old one (two digits visible at once, the unit `ק"מ` does not move); at about 7.0 s the whole block moves about 16 px left as the card leaves.
- `תאורת לילה` card, 9.27 to 9.57 s: left edge 212 to 220 and right edge 878 to 864 (14 px settle).

## What must be true after your change (acceptance)

1. On every caption card, from the first frame where its text is visible to the last, the title and every line of the block keep the same `x0` and `x1` (no more than 1 px change), at entrance and at exit. Check all cards, both languages, with the tool above or your own, and put before and after numbers in the report.
2. The count-up shows one readable number at any frame (no two digits drawn over each other), ends at its final value, and nothing around it moves while it counts.
3. The night glow sits on the lit line, not on the old New Goodaura line: `site/data/new-routes.json` (rev 4), array `litLines[]`, entry `new-goodaura-3`. Read the architect's rule in `docs/ARCHITECTURE.md` (15.12, "night glow on the right line"): `litLines` are used only for glow, lamps and framing. Nothing else about the night beat changes.
4. Everything else stays as in v4: timing on the 3 s grid, 24 s, the cover and the `Gudi` end card (English only, big), the captions' wording, the data of rev 3 (carpet position, snow on Soliko 1, Kikilo 1, Kikilo 2).

## Hard limits (project rules)

- Route lines are drawn only on the app's own painted mountain pictures. Never draw routes on other footage.
- MTA's official map is a protected picture: never store, copy, crop or use its pixels.
- Nothing may say or suggest that a new lift, the lighting or a new run is open or running; keep the existing qualifiers (`בהקמה, לפי MTA`). Snow guns are never called new.
- Language in the repo is English; text inside the video stays as it is.
- Context note, not a task: Pini said earlier that the snow looks cheap. Leave it unless your fix touches it; if you see an obvious cheap look, say so in one line.

## Deliver

- `gudi-new-season-he.mp4` and `gudi-new-season-en.mp4` (same names are fine in a new artifact version or under `-v4b`), stills 1080x1920 and 1080x1350 in Hebrew, published to the artifact page above (read it first, then add the files). Commit the source to the branch (media stays out of git, see `design/promo-video/.gitignore`).
- Look at three frames per card yourself (entrance, middle, exit) before sending.
- Report to the manager (`@parent` via `send_message`), at most ten lines: the before and after numbers per card, what you looked at, what is not proven (WhatsApp, Telegram and TikTok playback are not tested), and the file names.
- Update `docs/handoff/2026-12-15-whats-new-share-video/REPORT.md` with one short section "v4b". The manager updates STATUS and the board. Stop at about 200K tokens; no research agents.
- Out of scope: footage, sound, Russian or Georgian cuts, any app or site code.
