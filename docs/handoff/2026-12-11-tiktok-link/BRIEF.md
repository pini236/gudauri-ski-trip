# TikTok: a clickable link to the app (brief for the TikTok session, 11.12.2026)

## The task
Pini (the owner, Hebrew speaker, Israel) opened a NEW TikTok account just for this app and uploaded the promo video (the narration cut). He cannot put a clickable link to the app anywhere (bio, caption, comment). Find the fastest way that follows TikTok's current rules and walk him through it, step by step, in Hebrew, one short step at a time, screen by screen (he is on a phone). Pini does every action himself in his own account: you never log in, never ask for a password or code, and never post.

## The link (do not change the `s` value)
```
https://gudauri-ski-trip.vercel.app/app?s=tiktok
```
It sends Android to Google Play, iPhone to the App Store, and shows both badges on a computer. `s=tiktok` names the source: the PostHog "Launch" dashboard counts visits and store clicks per source, so TikTok is counted apart from the groups. Keep this exact link and say if TikTok forces a shorter or wrapped one (a wrapper breaks nothing, but tell the manager).

## What to find out (verify on TikTok's current help pages, name the source of every claim; do not answer from memory)
1. Link in bio: what is needed today for a new account in Israel (follower threshold, switching to a Business account, any other condition), and the exact steps.
2. Whether a link in the video caption or in a comment is clickable, and what TikTok does with a plain-text link.
3. Other official ways to send viewers to a site (profile website field, CTA or link features, Shop or ads options). Paid promotion (Spark Ads and the like) only as an option to describe with the cost; nothing is spent without Pini's explicit yes.
4. A fallback for the time before a link is allowed (for example wording in the caption such as "the link is in the profile" is only valid when it is true).
5. Test, once the link is live, on an iPhone and an Android: tap it from inside TikTok's in-app browser and check that it reaches the store page (an in-app browser can block or wrap a store redirect). Report what happens; if it fails, propose a fix to the manager, do not edit the site.

## Caption and wording
Follow the approved message in `docs/handoff/2026-12-10-promo-message/MESSAGE.md`: first person, a private person who built the app, short, Hebrew, not a business post. Keep `מצב הרכבלים` in the text (Pini's standing rule; the data is not live yet). Do not claim: top speed, prices, "official", "best", people on the map, real names; the only offline claim is the map and the runs. Say it is unofficial and has no link to the ski resort. A short caption with 3 to 5 relevant Hebrew hashtags is fine; no clickbait and no fake urgency.

## Rules
- Replies to Pini in Hebrew only (plain, short; no Hebrew and English in one sentence, put terms and links on their own line). Everything you write in the repo is English.
- No account name, email or any account detail in the repo or in messages to other sessions.
- Small result is enough: do not research TikTok growth or algorithms, only the link problem. Sonnet, medium effort.
- Before you finish: add a log line (max three lines) to `docs/STATUS.md`, tick the row you were given, and send the manager a short summary (max 8 lines: what worked, which steps, what is still not possible and why).
- Manager session: `session_01SJ69hvPgsv988fpVSzFq8z`. Nobody except Pini posts anything.
