# Viral creative (S2), round 2: hooks, shot scripts, sound how-to (12.12.2026)

Status: **specs only, for Pini's approval. No file has been built, nothing posted or spent.** Builds on `VIRAL.md` (round 1): what holds there stays (formats table, the three cuts A, B, C, the rule that every re-cut is silent and the sound is added inside TikTok). This file fixes and deepens it. Pini operates the account and posts.

## 0. What changed from round 1 (read first)

1. **TikTok's own pages were read this time** (`ads.tiktok.com` is reachable now). Two round 1 doubts are settled, see section 3:
   - A **personal** account sees all sounds, and can switch the list to **Commercial Sounds**. A **business** account sees only Commercial Sounds. So the answer does not depend on the account type: Pini picks from Commercial Sounds either way.
   - **Disclosure is required, not optional:** a post that shows or demos a product must have `Disclose commercial content` on, or it "may be removed or restricted". TikTok says the label does not change how videos are recommended.
2. **The end card changes:** on TikTok there is no clickable link (`STRATEGY.md`, `docs/handoff/2026-12-11-tiktok-link/RESEARCH.md`), so no video for TikTok says `הקישור כאן למטה` (the reel's last sentence does; it must not be used on TikTok). The end card tells the viewer what to search in the store.
3. **Lift status stays in the caption** (Pini's rule), worded `כשיש נתונים עדכניים`. It is **not** on screen in any cut: no real screen backs it (the lifts screen `14-shelllifts` is never used, `design/promo-video/README.md`).
4. Hebrew lines were rewritten to read as a person, short and plain; five hook variants per cut, one recommended.
5. Still not verifiable from here: current trending sounds (the Creative Center pages are script-only and return an empty page), Hebrew hashtag volumes (only visible in the app), the exact Hebrew labels of TikTok's menus (the help pages are English). Each is marked where it matters.

## 1. Rules that apply to all three cuts

- **Picture:** only what already exists in `design/promo-video/`: the real Hebrew store screens (`13-shellrun`, `15-shellweather`, `12-record`, `10-menu`, `08-games`, `16-yaniv-table`), the app's mountain picture at its hours (`bg-morning`, `bg-noon`, `bg-after`, `bg-sunset`, `bg-night`, `bg-blue`), the app icon, the phone frame. Shot kinds as in the templates: `phone` (whole real screen in the phone), `det` (a plain crop of a real screen, nothing redrawn), `pic` (the mountain picture with a slow move), `brand` (icon and `גודי`). No new screens, no plates unless Pini sends them.
- **Crops that must stay:** weather = the three height rows only, crop `[24,1660,1271,670]` (hides the tab with the lifts label); menu = rows 2 and 3 only, crop `[40,1836,1240,790]` (hides the ski pass tile with its price `390`). `11-skipass` is never used.
- **Output:** 1080x1920, 30 fps, silent track (the round 1 encode settings), under 12 MB.
- **Text on screen:** Hebrew, at most about 7 words per line, two lines at most, readable with sound off. Keep it in the middle band of the frame, away from the bottom fifth (TikTok's caption and buttons) and the right edge (the like and share column). This safe area is an estimate, not a TikTok spec: Pini checks it in the post preview before posting.
- **Hook timing:** the hook line is on screen from frame 1 and the app is named by second 3 (round 1, section 1; sources disagree, plan for 1.5 s).
- **End card (all cuts):** icon, `גודי`, then on separate lines `בעברית · חינם`, `לאנדרואיד ולאייפון`, `מחפשים בחנות: Gudi`, and small `לא רשמי, אין קשר לאתר הסקי`. **Dependency:** a Hebrew search for `גודי` in Google Play finds the app only after the listing name change (`docs/handoff/2026-12-10-play-name-change/PASTE.md`); the Latin `Gudi` already is in the name, so the card shows the Latin word on its own line.
- **Claims:** no speed, prices, "official", "best", people on the map, real names, nothing about how it was coded; offline only for the map and the runs; unofficial is said on the end card and in the caption.

## 2. The three cuts

Second-by-second tables: `t` is the time on screen, `shot` names the template kind and the real asset, `text` is what is written on screen, `motion` is the pace. Implementation note for the re-cut builder (after approval only): A and B are new entries in `CUTS` of `ad.html` (beats with `head` and `cap`; the number badge in B is text only); C is a new `SCRIPT` in `reel.html` timed by characters per second when there is no narration. The builder decides the exact mechanism; nothing here needs new picture.

### Cut A: the question (15 s) — recommended first

**Five hooks (on screen from frame 1, over the first shot):**

| # | Hook | First shot it needs |
|---|---|---|
| A1 (recommended) | `כמה קר בפסגה בגודאורי?` | weather close-up |
| A2 | `בכפר שמש. ולמעלה?` | weather close-up |
| A3 | `איזה מסלול מתאים לי בגודאורי?` | run card close-up (swap shots 1 and 3) |
| A4 | `אין קליטה על ההר?` then `המפה והמסלולים עובדים בלי קליטה` | the 3D mountain (swap shots 1 and 2) |
| A5 | `טסים לגודאורי? זה מה שתרצו בטלפון` | weather close-up |

Why A1: it is the viewer's own question, and the answer (the three height rows) is on screen at the same moment, readable with sound off.

**Shots (with A1):**

| t (s) | shot | text | motion |
|---|---|---|---|
| 0.0–1.5 | `det` `15-shellweather`, crop of the three height rows, over `bg-noon` | `כמה קר בפסגה בגודאורי?` | the close-up rises in fast (0.4 s), no logo, no intro |
| 1.5–4.5 | same close-up, slow push in | `מזג אוויר לפי גובה` / `מהכפר ועד הפסגות` | hold; the hook text leaves, the answer text lands |
| 4.5–8.0 | `pic` the mountain (`bg-morning`, the `PIC2` pose of V-D) | `כל המסלולים והרכבלים` / `על המפה, גם בתלת־ממד` | hard cut, slow camera move |
| 8.0–11.0 | `phone` `13-shellrun` (the `B.run` pose) | `קושי, שיפוע ואורך` / `לכל מסלול` | the sheet rises over the mountain (V-D motion) |
| 11.0–13.0 | `phone` `12-record` (the `B.record` pose) | `מקליטים את יום הגלישה` | hard cut |
| 13.0–15.0 | `brand` end card (section 1) | end card lines | icon pops, lines in one after the other |

**Caption (draft, Pini fixes):**
```
כמה קר בפסגה? בניתי אפליקציה בעברית לגודאורי: מזג אוויר לפי גובה, מסלולים ורכבלים על המפה, הקלטת יום גלישה, ומצב הרכבלים כשיש נתונים עדכניים. חינם. מחפשים Gudi בחנות. לא רשמי.
```
**Hashtags:** `#גודאורי #סקי #סנובורד #גאורגיה #סקיבגאורגיה`

### Cut B: four things (22 s)

**Five hooks:**

| # | Hook |
|---|---|
| B1 (recommended) | `טסים לגודאורי? 4 דברים לטלפון` |
| B2 | `4 דברים שכדאי שיהיו לכם בהר` |
| B3 | `אפליקציה אחת לגודאורי. 4 דברים` |
| B4 | `מה יש באפליקציה בעברית לגודאורי?` |
| B5 | `4 שאלות שכל מי שטס לגודאורי שואל` (then each item is written as a question: `איפה המסלולים?`, `כמה הוא קשה?`, `כמה קר למעלה?`, `כמה גלשנו?`) |

Why B1: it names who it is for and promises a short count, so the viewer knows how long it lasts. The count as a reason to stay is a guess, not tested.

**Shots (with B1):**

| t (s) | shot | text | motion |
|---|---|---|---|
| 0.0–2.0 | `pic` the mountain (`PIC1` of V-D, `bg-morning`) | `טסים לגודאורי?` / `4 דברים לטלפון` | the V-D opening, tightened to 2 s |
| 2.0–6.0 | `pic` the mountain with the run names (`PIC2`) | badge `1` · `המסלולים והרכבלים על המפה` | camera pulls back into the phone |
| 6.0–10.0 | `phone` `13-shellrun` | badge `2` · `קושי, שיפוע ואורך לכל מסלול` | sheet rises |
| 10.0–14.0 | `det` `15-shellweather`, the three rows | badge `3` · `מזג אוויר לפי גובה` | close-up rises, slow push |
| 14.0–18.0 | `phone` `12-record` | badge `4` · `הקלטת יום גלישה, וסיכום בסוף` | sheet rises |
| 18.0–22.0 | `brand` end card, plus one line `המפה והמסלולים עובדים גם בלי קליטה` | end card lines | as in V-D |

Option (Pini decides, both stores carry the games since 10.12): insert 3 s after item 4, `phone` `08-games` then `16-yaniv-table`, text `ובערב: יניב ואליאס` (the cut becomes 25 s; the hook stays "4", the games come as an extra).

**Caption:**
```
4 דברים שיש באפליקציה בעברית לגודאורי. יש בה גם מצב הרכבלים כשיש נתונים עדכניים, וקבוצה עם נקודות מפגש. חינם. מחפשים Gudi בחנות. לא רשמי, אין קשר לאתר הסקי.
```
**Hashtags:** `#גודאורי #סקי #סנובורד #אפליקציה #סקיבגאורגיה`

### Cut C: I built this (about 26 s, silent text version; a narrated version when the voice file exists)

Round 1 said C waits for the narration file. Change: C can go out **silent with first-person text on screen** (Pini's words as captions), so it does not wait. When his voice file arrives, the same shots are retimed to it (`assets/narration.js`, as in `design/promo-video/README.md`). The reel lines `אתם חייבים להכיר`, `אל תטוסו בלי זה` and `הקישור כאן למטה` are **not** used: the first two are hype that does not fit a private creator, the third is false on TikTok.

**Five hooks:**

| # | Hook | Note |
|---|---|---|
| C1 (recommended) | `בניתי אפליקציה לגודאורי` | exactly the approved message's opening |
| C2 | `בניתי אפליקציה בעברית לגולשים בגודאורי` | longer, two lines |
| C3 | `זה לא מטעם אתר הסקי. אני בניתי את זה` | the honesty is the hook |
| C4 | `טסים לגודאורי? בניתי לכם משהו` | warm, friend to friend |
| C5 | `לא מצאתי אפליקציה בעברית לגודאורי, אז בניתי` | **only if this is true for Pini**; it is his story, not ours to invent |

**Shots (with C1):**

| t (s) | shot | text (first person) | motion |
|---|---|---|---|
| 0.0–2.0 | `pic` the mountain (`bg-morning`, plate slot `P4` if Pini ever sends his own clip) | `בניתי אפליקציה לגודאורי` | slow push, text from frame 1 |
| 2.0–4.0 | `brand` icon, `גודי`, chips `בעברית` `בחינם` | `קוראים לה גודי` | icon pops |
| 4.0–8.5 | `phone` `13-shellrun`, then `pic` the mountain (`bg-noon`) | `כל ההר בטלפון:` / `המסלולים והרכבלים` | hard cuts, punch in |
| 8.5–12.5 | `det` `13-shellrun` crop `[70,1324,1176,1319]`, then `[70,1690,1176,640]` | `רואים כמה המסלול תלול` / `לפני שנכנסים אליו` | close-ups as in the reel |
| 12.5–17.0 | `phone` `12-record`, then `det` `12-record` crop `[24,1397,1271,1040]` | `שמים את הטלפון בכיס` / `והיא מקליטה את היום` | as in the reel |
| 17.0–21.0 | `det` weather rows, then `det` menu rows 2 and 3 | `מזג אוויר לפי גובה` / `ואיפה אוכלים` | two quick close-ups |
| 21.0–26.0 | `brand` end card (`bg-night`), last line `אשמח לשמוע מה עובד ומה לא` | end card lines | no arrow down (the reel's `go` arrow points at a link that does not exist on TikTok) |

**Caption:**
```
בניתי אפליקציה בעברית לגולשים בגודאורי: מפה בתלת־ממד עם המסלולים והרכבלים, מצב הרכבלים כשיש נתונים עדכניים, מזג אוויר לפי גובה והקלטת יום. חינם. מחפשים Gudi בחנות. לא רשמי. אשמח לשמוע מה עובד ומה לא.
```
**Hashtags:** `#גודאורי #סקי #סנובורד #ישראלים #אפליקציה`

### Hashtags: how unsure this is

None of these were checked for volume (TikTok shows counts only in the app). Before the first post Pini types each in the app search, tab Hashtags, and keeps the ones that have posts; `#גודאורי` and `#סקי` are the core, the rest can change. 3 to 5 per post, never unrelated popular tags.

## 3. Sound: what TikTok says now, and what Pini does

**Verified on TikTok's pages (read 12.12.2026):**

| Rule | Source (read, with the page's date) |
|---|---|
| Businesses cannot use the general music library for commercial use, including organic posts; they use the Commercial Music Library (pre-cleared, free for businesses) | https://ads.tiktok.com/help/article?aid=10005905 (updated July 2025) |
| A business account sees only Commercial Sounds under Add Sound. A personal account sees all sounds, and can choose Commercial Sounds from the Sounds dropdown | https://ads.tiktok.com/help/article/how-to-use-the-commercial-music-library (updated July 2026) |
| Using the general library for business content on a personal account risks copyright infringement | https://ads.tiktok.com/business/en-US/blog/audio-library-royalty-free-music (TikTok blog, undated) |
| A post that promotes a product must have `Disclose commercial content` on; without it the post "may be removed or restricted". Steps: post screen, `Content disclosure and ads` (or `More options` first), turn on, choose `Your brand`, Save, Continue, Post. It can also be turned on later from the post's `More options`, `Ad settings` | https://ads.tiktok.com/help/article/how-to-turn-on-the-commercial-content-disclosure-setting-in-tiktok (updated January 2026) |
| TikTok counts demos, tutorials and product recommendations as commercial content; the disclosure label "will not affect the way our system recommends content" (stated for the paid partnership label) | https://ads.tiktok.com/help/article/about-the-commercial-content-disclosure-setting-for-advertisers (updated September 2025) |

**Conclusion:** a free app shown by its creator is a product demo, so: Commercial Sounds only (or Pini's own voice, or no music), and the disclosure on with `Your brand`, on every post. Whether the account is personal or business does not change this, only where the switch to Commercial Sounds is.

**Not verified:** the Hebrew wording of these menus (Pini's app may show Hebrew labels; the steps below give the English names on their own line), today's trending commercial sounds (Creative Center did not load here), and the label text the viewer sees.

**Which sound per cut (a suggestion, Pini listens and chooses):**
- A (15 s): a short upbeat instrumental, energy from the first beat, filter mood "happy" or "energetic", duration up to 30 s.
- B (22 s): a steady beat, so the four items fall on it, filter "upbeat" or "travel".
- C (26 s): calm and low, or nothing; with his voice later, music at about a fifth of the voice's volume.
- Never: a song from the general list that does not appear under Commercial Sounds, a sped-up or remix upload of a known song, music over his voice that hides the words.

### How to add the sound and the label (for Pini, Hebrew)

The menu names are written in English, each on its own line; in Hebrew they may be called a little differently.

1. פותחים את טיקטוק ולוחצים על הפלוס למטה, ובוחרים להעלות את הסרטון השקט מהגלריה.
2. למעלה במסך העריכה לוחצים על הוספת צליל:
   `Add sound`
3. אם החשבון אישי, רואים את כל הצלילים. פותחים את הרשימה שליד הכותרת ובוחרים את הצלילים המסחריים:
   `Sounds` ▾ → `Commercial Sounds`
   אם רואים רק צלילים מסחריים, החשבון עסקי, וזה בסדר.
4. מסננים לפי מצב רוח ואורך, שומעים כמה, ושומרים את אלה שאהבתם במועדפים. בוחרים אחד.
5. מכוונים את העוצמה: הסרטון שקט, אז הצליל יכול להיות מלא. בסרטון עם הקול שלך, המוזיקה נמוכה מאוד.
6. ממשיכים למסך הפרסום. מדביקים את הכיתוב ואת התגיות מהקובץ הזה.
7. מדליקים את סימון התוכן המסחרי:
   `Content disclosure and ads` (ואם לא רואים, קודם `More options`)
   → `Disclose commercial content` → `Your brand` → `Save` → `Continue`
8. מסתכלים בתצוגה המקדימה שהטקסט על המסך לא מוסתר מתחת לכיתוב או לכפתורים בצד, ורק אז מפרסמים.
9. אם אחרי הפרסום הצליל הושתק או הוסר, מחליפים לצליל מסחרי אחר ומפרסמים שוב.

## 4. Which cut first

**A first**, on the day in the strategist's plan (`STRATEGY.md`: Tue 15.12, `tiktok`), then **B** (Sun 20.12), then **C** (silent text version whenever Pini approves it; the narrated one when his voice file exists). Reasons: A is the shortest (the best chance of a full watch), opens on the viewer's own question, and has the fewest claims; B is closest to V-D, which Pini already approved; C carries the most trust but is the most personal, so it is best after the account has two posts. This is a recommendation; Pini chooses.

The captions and hashtags are in section 2 under each cut. TikTok counts nothing per source without a link: the dashboard source `tiktok` only counts people who reach `/app?s=tiktok` some other way, so success on TikTok is read in TikTok's own analytics (views, full watches, profile visits), and store installs show only as totals.

## 5. Questions for Pini (each changes the spec)

1. Which cut or cuts to build, and which hook in each (recommended: A1, B1, C1)?
2. The end card line `מחפשים בחנות: Gudi`: keep it? (Hebrew search finds the app only after the Play name change.)
3. Cut B: add the games beat (25 s) or keep it at 22 s?
4. Cut C: the silent text version now, or wait for his voice file? Is hook C5 true for him?
5. Hashtags: after checking them in the app search, any to drop?

After his answers I build only the approved cut(s) with the existing pipeline (retime and text, silent), report file names and lengths, and send anything that needs new picture to the manager.

## Sources

- TikTok primary, read 12.12.2026: the five `ads.tiktok.com` pages in the table of section 3.
- Not readable here: TikTok Creative Center trending and music pages (empty without scripts); `buffer.com` (blocked host).
- Format and hook sources: round 1, `VIRAL.md` section 1 (vendor blogs, summaries only).
- Repo: `design/promo-video/README.md`, `ad.html` (`CUTS`, `B`, `SH`), `reel.html` (`SCRIPT`, crops), `docs/handoff/2026-12-10-promo-message/MESSAGE.md`, `docs/handoff/2026-12-12-social-team/STRATEGY.md`, `docs/handoff/2026-12-10-play-name-change/PASTE.md`.
