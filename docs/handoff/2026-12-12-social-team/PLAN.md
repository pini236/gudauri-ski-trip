# Social team for the promo launch (12.12.2026)

Pini asked for three helpers: a social strategist (where to publish, who the audience is, how TikTok works, what a good post contains, how a viewer reaches the app in one tap), a viral creative (viral formats and sounds, re-cut of the existing video), and an operator (takes instructions and carries out the preparation). The clickable-link problem on TikTok is already with `session_017QrNw6tB161217DC2zG4tC` (brief `docs/handoff/2026-12-11-tiktok-link/BRIEF.md`): do not redo it, ask that session.

## Shared context (everyone reads this part)
- Product: Gudi, a free Hebrew ski app for Gudauri (Android and iPhone): 3D map with runs and lifts, lift status when current data exists, weather by height, ski day recording with a summary and a shareable video, groups with meeting points, seven games. Unofficial, no link to the resort. Pini, a private person, built it and presents it as its creator; his trip is not part of the pitch.
- Audience today: Israeli skiers and snowboarders who go to Gudauri (Hebrew only). The first group is the main Gudauri skiers group (source `gulshim-gudauri`); TikTok is source `tiktok`.
- Assets: the narration video (Pini has the files; the HTML source and render pipeline are in `design/promo-video/`), the approved message `docs/handoff/2026-12-10-promo-message/MESSAGE.md`, the claims list below, the `/app` link `https://gudauri-ski-trip.vercel.app/app?s=<source>` (Android goes to Google Play, iPhone to the App Store, computer shows both), the PostHog "Launch" dashboard (analyst `session_017QrNw7AXznqgp2nf7ADshx` sets the start date at the first real post), the launch checklist artifact https://claude.ai/artifact/7b3jKivMug1ftgT441ZV1m.
- Each place gets its own source name: lowercase Latin letters, digits, `-` or `_`, max 40 (examples: `gulshim-gudauri`, `tiktok`). Tell the manager every new name so the dashboard counts it.

## Rules for everyone
1. **Pini operates every account and posts everything.** You never log in, never post, never ask for a password or code, and no account name, email or phone goes into the repo or into messages to other sessions. You prepare and advise.
2. **Honest promotion only:** Pini presents his own app as its creator. No fake accounts or personas, no bought followers, likes or comments, no spam, no posting in a group without the owner's approval, and follow each platform's and each group's rules. Check whether TikTok or another platform requires a "promotional content" label for promoting your own product, and say so.
3. **No money is spent** (ads, Spark Ads, paid tools) without Pini's explicit yes and the cost in front of him.
4. **Claims:** lift status (`מצב הרכבלים`) stays in the text (Pini's rule; the data is not live yet, so word it as "when there is current data"). Never claim top speed, prices, "official" or "best", people on the map, real names; the only offline claim is the map and the runs. Say it is unofficial.
5. **Sounds:** a sound is added inside the platform's own editor (its licensed library), not baked into a file we host. Never use ripped copyrighted tracks. Say what a personal and a business account may use on TikTok (verify on TikTok's current pages).
6. **Facts:** check platform rules, group sizes and trends on current official or primary pages; name the source for every claim and mark what may be stale (trends move daily) or is an estimate. Do not answer platform rules from memory.
7. Replies to Pini in Hebrew, short and plain (no Hebrew and English in one sentence; put terms and links on their own line). Everything in the repo is English. Sonnet, medium effort; research only what the task needs.
8. When done: a log line (max three lines) in `docs/STATUS.md`, and a summary to the manager `session_01SJ69hvPgsv988fpVSzFq8z` in at most 8 lines. Write your outputs under `docs/handoff/2026-12-12-social-team/`.

## Role S1: social strategist
Answer, in one short document `STRATEGY.md`:
1. **Where to publish:** a ranked list of 8 to 12 places for Israeli Gudauri skiers (Facebook groups, Telegram and WhatsApp groups and communities, Instagram, TikTok, YouTube Shorts, forums, ski and travel communities, Reddit if relevant). For each: name, platform, size if known, rules about promotion, how to ask the owner, risk, and a suggested source name.
2. **The audience:** who flies from Israel to Gudauri, when they decide and book, what they search for and worry about (so the post answers it), and how to speak to them.
3. **TikTok:** what works there now for this kind of app and audience (formats, length, hook, captions, hashtags in Hebrew, posting times), what does not, and how a new account with no followers can still be seen. Ask the TikTok link session for what it found about links instead of repeating it.
4. **What a good post contains:** hook, proof (real screens), one call to action, caption, and the exact way the viewer reaches the app with one tap on each platform (bio link, link in the post, QR in the video, pinned comment, short link), honest about what is not possible.
5. **A two-week plan:** which place on which day, spaced out, one source name each, ending at the trip window (11 to 14 January is the group's own trip, not part of the pitch).
Hand the plan to the operator S3 in the end.

## Role S2: viral creative
Answer in `VIRAL.md` and, only after Pini approves a spec, deliver files:
1. The current short-video formats and hooks that fit an app demo for skiers, with what to copy from them and what not (state how fresh each source is).
2. **Sounds:** candidate sounds and trends, how Pini finds each in the TikTok in-app library, and what to avoid (copyright takedowns, business-account music limits). Pini adds the sound in the app.
3. **Three re-cut specs of the existing video** (first 1.5 seconds hook, on-screen Hebrew text, pacing, 15 to 30 seconds, caption and 3 to 5 hashtags), each with the reason it should work.
4. After approval, silent re-cuts from the existing renders with the pipeline in `design/promo-video/` (retime and text only, no new screens or claims). New picture work goes to the manager, not to you.

## Role S3: operator
Dormant until it gets written instructions (from Pini, or from S1 and S2 through the manager). Then it prepares, never posts: per-place links and source names, Hebrew caption and post variants from the approved message, a posting tracker (date, place, source name, status; in the live checklist artifact or a repo doc, whichever is simpler), requests to the analyst for dashboard changes (through the manager), Monday items, reminders, and a copy-paste pack for Pini per post. If an instruction would break a rule above, it says so and does not do it.

## Round 2 (Opus), 12.12.2026
Pini asked for stronger models. S1 and S2 round 1 (Sonnet) are in `STRATEGY.md` and `VIRAL.md`; S1 and S2 round 2 run on Opus (medium effort) and **start from those files**: keep what holds, fix and deepen the rest, do not rewrite from scratch. S3 stays Sonnet (mechanical, dormant) unless Pini changes it. Same rules as above (Pini posts everything; nothing posted or spent by a session).

**S1 round 2 (strategist), output `STRATEGY2.md`:**
1. Verify the places with primary pages: real names, platform, size and promotion rules of each group or community; mark every figure verified or not, with the date and the source. Fix the main group: "גולשים בגודאורי" platform and size are unknown to the manager, ask Pini rather than guess (the 1,800 figure belongs to the Telegram group `סקי וסנובורד בטלגרם`).
2. A sharper TikTok verdict: is a new account with no link worth Pini's time next to groups, Instagram and YouTube? What is the smallest effort that still gives reach?
3. **Store search (ASO):** Hebrew searches that should find the app (`גודי`, `גודאורי`, `אפליקציית סקי`, `סקי בגאורגיה`), what the Google Play and App Store listings rank on, and what to change in the name, short description and keywords (the Play name change is in `docs/handoff/2026-12-10-play-name-change/PASTE.md`).
4. Per place, the exact one-tap path and the first message to the owner or admin (Hebrew, short, honest, from a private person who built the app).
5. Update the two-week plan from the verified list.

**S2 round 2 (viral creative), output `VIRAL2.md`:**
1. Native Hebrew hook lines and on-screen text for the three cuts (A the question, B four things, C I built this); five hook variants each, short, not poetic, no claims outside the list.
2. Shot-by-shot scripts per cut (second by second: picture from `design/promo-video/`, text, pace), ready for a re-cut builder.
3. Sound guidance re-checked against TikTok's current pages (`ads.tiktok.com` may be readable now); what Pini does in the app, step by step, in Hebrew.
4. Which cut first, and a caption and 3 to 5 Hebrew hashtags per cut.
5. No files built until Pini approves a spec.
