# Viral creative (S2): formats, sounds, three re-cut specs (12.12.2026)

Status: **specs only, for Pini's approval. No file has been produced.** Pini operates the account and posts; nothing here is posted or spent.

## How reliable this is (read first)

- Every source below was found by web search on 12.12.2026. **I could only read the search-result summaries, not the pages**: the page fetch for `ads.tiktok.com` and `buffer.com` failed (host outside this session's network). So TikTok's own help pages are quoted from summaries and must be re-checked in the app (the check is one tap, listed under each rule).
- Marketing blogs are not primary. Numbers in them (for example "40% watch with sound off") come from one vendor each and are marked as such. Treat them as direction, not fact.
- **No current trending sound for ski content could be found** (the search says so itself). I do not invent song names. Pini finds today's sounds in the app with the method in section 2; trends move daily.
- `STRATEGY.md` (S1) had not landed when this was written. Audience, places and the two-week plan come from there; the specs below assume Israeli skiers who are deciding or packing for Gudauri, and should be re-checked against it when it lands.

## 1. Formats and hooks that fit an app demo

| Format | What it is | Copy | Do not copy | Source (fresh? ) |
|---|---|---|---|---|
| Outcome first | Show the finished result in the first 2 s, explain after | Open on the best real screen (the 3D mountain, the weather by height), not on a logo | A "before/after" with a made-up result | Opus blog, https://www.opus.pro/blog/tiktok-hooks-that-go-viral-2026 (2026, vendor; says outcome showcase is the top hook type; unverified) |
| Question hook | The first line is the viewer's own worry | `כמה קר למעלה בגודאורי?` then the answer on screen | Clickbait that the video does not answer | Influencer Marketing Hub, https://influencermarketinghub.com/viral-tiktok-hooks-examples/ (2026, vendor report) |
| Problem first | Name the pain, then the app as the answer | `לא יודעים איזה מסלול מתאים?` | Fear or "you will regret" tone | Same two sources |
| POV / person to person | Sounds like a friend, not an ad | The creator reel (script 3): one person telling friends | A fake person or actor (Pini's own rule: no AI presenter) | Opus blog; the guide says human-sounding hooks beat copy-sounding ones (vendor claim) |
| Text on the first frame | Readable with sound off | Big Hebrew text from frame 1 | Long text; more than about 7 words | Opus, https://www.opus.pro/blog/viral-tiktoks-first-3-seconds-2026 (vendor; the "about 40% start with sound off" figure is one blog's claim) |
| Core proposition early | Say what the thing is in the first 3 s | `אפליקציה בעברית לגודאורי` in the first seconds | Waiting until second 8 to say what it is | TikTok business guidance as quoted by https://teleprompter.com/blog/tiktok-3-second-rule (second-hand; check TikTok's own page) |

Hook timing: sources disagree (1.5 s vs 3 s) and none cites TikTok documentation. Plan for a hook that works in 1.5 s and keep the proposition by 3 s.

## 2. Sounds: rules, how Pini finds them, what to avoid

**Rules (from search summaries; confirm in the app before the first post):**

1. A TikTok **business account** can only use the **Commercial Music Library** for content that promotes a product. Source: TikTok help, https://ads.tiktok.com/help/article?aid=10005905 (summary only, not read; date unknown).
2. A **personal account** sees the general library, but if the post promotes a product the commercial-purpose test applies and the general library carries a copyright risk, per TikTok's business blog (summary of https://ads.tiktok.com/business/en-US/blog/audio-library-royalty-free-music). **Sources disagree on whether a personal account also sees the Commercial library; check the Add sound screen.** Recommendation: for these posts use only sounds from the Commercial Music Library, or no music, or Pini's own voice, whichever account type he has.
3. **Disclosure:** when a post promotes your own product, turn on **Commercial Content Disclosure** and choose `Your brand` (it adds a "Promotional content" label; per the summaries it does not reduce reach). Source: https://ads.tiktok.com/help/article/how-to-turn-on-the-commercial-content-disclosure-setting-in-tiktok (summary only). Needed: Pini checks the option exists on his account (Post screen, "More options").
4. Never use a track ripped from another platform and uploaded as the video's audio. The sound is added inside TikTok's editor, never baked into the file we hand Pini (the re-cuts are silent).

**Candidate sounds (no names, because no verified current list exists):**

| Candidate | Why | How Pini gets it |
|---|---|---|
| Pini's own narration (the existing narration file) | Own audio, no copyright question, matches the creator reel | Upload the video with the narration baked in by his own tool; this is his voice, not a third-party track |
| A calm or upbeat instrumental from the Commercial Music Library, low volume under narration | Safe for promotional use | In the editor: Add sound, then the Commercial Music Library or the filter for business use, search `upbeat`, `travel`, `adventure`, `winter` (search words are guesses, try them), listen, tap Favorites for the ones he likes |
| One trending sound that is marked usable for business | Trends can lift reach; only if it is marked as approved for business use | TikTok Creative Center trending songs, filter "Approved for business use" (Buffer, https://buffer.com/resources/how-to-find-trending-tiktok-sounds, 2026, vendor; summary only; the Creative Center may need a free business login). Pini picks from today's list himself and tells me the name; I will not guess one |

How to add in the app (summary of Buffer and Shopify guides, menu labels change, https://www.shopify.com/blog/how-to-find-trending-sounds-tiktok): tap +, record or upload the video, tap Add sound at the top, browse or search, tap Favorites to save, set the volume (original sound vs the added sound) so the narration stays clear.

**Avoid:** popular chart songs marked as not for business use; "sped up" or remix uploads of copyrighted songs; a sound that is loud over narration; any sound he cannot find in the in-app library. If a sound is muted or removed after posting, replace it in the editor and repost.

## 3. Three re-cut specs (retime and on-screen text only)

All use existing renders from `design/promo-video/` (pipeline: `render.mjs`, cut tables in `ad.html` and `reel.html`). **No new screens, no new claims.** Claims rules (PLAN.md rule 4) apply: no speed, no prices, no "official" or "best", no live lift claim; lift status is worded `כשיש נתונים עדכניים`. Output is silent 1080x1920; Pini adds the sound in TikTok. Every caption below is a draft in Hebrew for Pini to read and fix.

### Re-cut A: "the question" (15 s, from V-D short, 12 s, plus 3 s)

- **0 to 1.5 s:** the real weather screen (the three height rows, tab row cropped as in the reel), big text `כמה קר למעלה בגודאורי?`
- **1.5 to 5 s:** the weather by height settles on screen; text `מזג אוויר לפי גובה, מהכפר ועד הפסגות`
- **5 to 9 s:** the 3D mountain with the runs; text `כל המסלולים והרכבלים על המפה`
- **9 to 12 s:** the recording card; text `מקליטים את היום, ומקבלים סיכום`
- **12 to 15 s:** end card: `גודי`, `בעברית, חינם`, `באנדרואיד ובאייפון`, `לא רשמי`. The link is not in the video (TikTok link is the profile or the TikTok link session's answer).
- **Why it should work:** it opens on the viewer's own question and the answer is on screen by second 1.5, readable without sound; the shortest form, so the highest chance of a full watch (the form is directional in the sources, not proven).
- **Retime/text work:** the weather beat moves first; beat lengths change; new headline text. No new picture.
- **Caption:** `כמה קר למעלה בגודאורי? בניתי אפליקציה בעברית שמראה מזג אוויר לפי גובה, מסלולים ורכבלים. חינם, באנדרואיד ובאייפון. לא רשמי.`
- **Hashtags (a guess, not trend data; check search volume in the app):** `#גודאורי #סקי #גאורגיה #סנובורד #אפליקציה`

### Re-cut B: "four things in one app" (22 s, from V-D, 22.3 s, retimed)

- **0 to 2 s:** the mountain picture, text `נוסעים לסקי בגודאורי?` then immediately `הנה מה שיהיה לכם ביד` (the V-D opening, tightened).
- **2 to 18 s:** four beats of about 4 s, each with a number badge `1` to `4` and one short line: `1 המסלולים על המפה`, `2 מזג אוויר לפי גובה`, `3 הקלטת יום גלישה`, `4 הקבוצה והטיול`. Numbering makes the video skippable-proof: the viewer knows how long it lasts (a reason to stay is a guess; no source tested it).
- **18 to 22 s:** end card as in V-D (`המפה והמסלולים עובדים גם בלי קליטה`, only this offline claim).
- **Why it should work:** the closest to the approved V-D that Pini already liked, so the lowest risk; the counted structure gives a reason to watch to the end.
- **Retime/text work:** badges and shorter captions in the existing cut table; no new screens.
- **Caption:** `4 דברים שיש באפליקציה בעברית לגודאורי. חינם. לא רשמי.`
- **Hashtags:** `#גודאורי #סקי #אפליקציה #טיולים #סקיגאורגיה`

### Re-cut C: "I built this" (about 28 s, from the reel, 42.7 s, cut by sentence)

- **0 to 1.5 s:** the app's mountain picture, text `בניתי אפליקציה לגודאורי` (his own presentation as the creator; matches the approved message).
- **1.5 to 24 s:** keep the three reel sentences that best answer a skier's worry (weather by height, the run card, the recorded day); drop the rest. Needs the narration file: the cut points follow the measured sentence times in `assets/narration.js`. Without his narration the draft stays an estimate, so **this re-cut waits for the narration file**.
- **24 to 28 s:** the end card with `לא רשמי, אין קשר לאתר הסקי` and an invitation `אשמח לשמוע מה עובד ומה לא`.
- **Why it should work:** a person talking to friends is the format the sources credit most for trust, and it matches the group message; the cost is that it depends on his voice file and has the least safe timing.
- **Retime/text work:** sentence selection and caption timing only.
- **Caption:** `בניתי אפליקציה בעברית לגולשים בגודאורי. מפה, מזג אוויר לפי גובה והקלטת יום. חינם. אשמח לשמוע מה עובד ומה לא. לא רשמי.`
- **Hashtags:** `#גודאורי #סקי #סנובורד #אפליקציה #ישראלים`

**Recommendation:** produce A first (shortest, fastest, safest claims), then B; C when the narration file exists. This is a recommendation, not a decision: Pini chooses.

## 4. Open questions for Pini (answers change the plan)

1. Is the TikTok account personal or business? (It decides which music library applies.)
2. Does he see `Commercial Content Disclosure` in the Post screen, and will he turn it on with `Your brand`?
3. Which re-cut or cuts, and any Hebrew wording to change?
4. Will he use his own narration, a Commercial-library sound, or no sound?

After his approval I render only the chosen spec(s) with the existing pipeline and report the file names; anything needing new pictures goes to the manager.

## Sources (all found 12.12.2026, summaries only unless marked)

- https://www.opus.pro/blog/tiktok-hooks-that-go-viral-2026 and https://www.opus.pro/blog/viral-tiktoks-first-3-seconds-2026 (vendor blogs, 2026)
- https://influencermarketinghub.com/viral-tiktok-hooks-examples/ (vendor, 2026)
- https://teleprompter.com/blog/tiktok-3-second-rule (second-hand quote of TikTok guidance)
- https://ads.tiktok.com/help/article?aid=10005905 , https://ads.tiktok.com/business/en-US/blog/audio-library-royalty-free-music , https://ads.tiktok.com/help/article/how-to-turn-on-the-commercial-content-disclosure-setting-in-tiktok (TikTok primary, **not read**, summary only)
- https://buffer.com/resources/how-to-find-trending-tiktok-sounds , https://www.shopify.com/blog/how-to-find-trending-sounds-tiktok (how-to guides, 2026)
- https://www.soundstripe.com/blogs/tiktok-music-licensing-rules (vendor, music licensing; sources disagree with each other on personal accounts)
