# Handoff to the promo video builder: everything said so far (9.12.2026, evening)

**Pini's decision (9.12.2026):** all planning of the promo videos from now on is done directly between Pini and the video builder session (`session_017QrNw7DkEkQtEFKL3PoFxZ`, Fable), not through the manager session. The manager keeps the launch around it (the groups, posting, the `/app` deploy, measurement, store state, the intake of reports). **Pini does not want the builder stopped: finish what you are doing now, then open the conversation with him** (a short message in Hebrew, see the end).

Read this file first, then `BRIEF.md` (its Updates 1 to 4 are the current state), `V-D-DIRECT-AD.md`, `GENERATOR-PROMPTS.md`, `docs/handoff/2026-12-06-promo-launch/SCRIPT-DRAFT.md`, `VIDEO-IDEAS.md`, `LAUNCH-LIST.md`, and `docs/handoff/2026-12-09-posthog-analyst/SUCCESS.md`. Where this file and an older file disagree, this file wins; where Pini says something to you directly, that wins.

## 1. What the video is for

- Pini is posting the app link in Israeli WhatsApp and Telegram groups of Gudauri skiers (Hebrew only, for now), to get **installs and real use**. He asks each group owner's permission first; some he knows. He wants to post **tomorrow, 10.12.2026**, and the video goes in the first message **only if he has approved it by noon Israel time**; otherwise the first message carries the link alone and the video follows in a second message.
- The video is shared **together with the link and a short message** (the message is written separately). It has to explain the app in a few seconds to someone who has never heard of it, and play with no sound in WhatsApp (the first frame is the preview).
- Audience: Israelis flying to ski in Gudauri (flights from 10.1.2027), many already in groups planning the trip. Their real questions: weather up top, which runs, how to get around, where to eat, tracking the day.
- The app: Gudi, "מפת הסקי של גודאורי". Free, Hebrew (also English, Russian, Georgian), Android and iPhone. State today: Android 0.1.1303 is live on Google Play (per Pini); iPhone 1.2.1 is live and **iPhone 1.3.0 (the games) is waiting for Apple's review**, so games are on Android but not yet on iPhone. The `/app` link page is the short link; its measurement build is merged but not deployed until Pini says.

## 2. What Pini said, in order (translated; his words, not paraphrase where quoted)

1. "We need a video that presents the app's advantages, to share together with the link and the message."
2. "Start with the first version from the real screens. I want several variations; I want a high-level video; I have access to a tool that makes short videos and images at a high level, so you can send me a prompt that I'll run there and bring you the results."
3. "Think of at least one direction that is simply an ad for the app, no sophisticated scripts, just a video that advertises the app and what it does."
4. "I approve going with the direct version for the first post. I want to start from that version to see how it looks before we start the other versions. And, maybe take the app's screens and animate them: if you have a direction for how, and you need my help doing it in a tool that knows video and image generation, tell me."
5. "I don't want screen recordings. I want it to be, as if, images from screenshots, but a tool that specialises in AI video and images does the animations of parts inside the image. If there is an image of the mountain, it can animate skiers there, and then zoom in to a specific run. Again, all based on how the images look, but with the animations done, so it is much more alive and beautiful."
6. "All the planning of the videos and everything I will do with the strong Fable session, not with you. Pass him all the information and all our talks, so I can start with him. If he is in the middle of work, don't stop him; as soon as he finishes what he is doing now, we do it." (This is why this file exists.)

Earlier decisions that still hold (from the plan, `docs/handoff/2026-12-06-promo-launch/PLAN.md`): only Israeli Hebrew groups for now; the video is made together with Pini, ideas and scripts first; the first version shows only what the store builds do today; Fable builds and Opus reviews (decisions 106 and 108); Pini approves every caption and every cut before anything is posted; **nobody but Pini posts anything**.

## 3. What the manager recommended and why (opinions, not orders; Pini decides)

- **V-D, the straight ad, goes in the first post.** Reasons: it is the easiest to approve, has no joke that can land wrong in a group, is easy to explain to a group owner who asks "what is this?", and is the fastest to finish before noon. The chat version (V-A) is the one more likely to be shared between friends, so it suits a second post. This is judgment, not measurement.
- **Honest screens.** The last frame of every screen equals the real screen; nothing is shown that the app does not do. See `BRIEF.md` Update 2, 3 and `V-D-DIRECT-AD.md` for the claims list. The hard "no" list: **no live lift status** (not connected), **no top-speed number** (an estimate), **no prices** (not even a screen that shows them), no ratings or "official" or "best", no people on the map (the app does not show people), no WhatsApp or Telegram logos, no real names. **Offline:** only "the map and the runs work without signal"; weather and groups need a connection.
- **The AI tool is used on picture plates only**, with a locked camera, and the real UI is pasted back on top, because generators warp small Hebrew text and move lines; the zoom into a run is a 2D move on the real pixels so runs and lifts never warp. Whether Pini's tool keeps a picture still enough is **unknown**: nobody has tried it yet; he will test one plate when `screens-pack` is ready.
- **Quality bar** (`CLAUDE.md`): "spectacular in every respect", not a slideshow and not an AI template; native Hebrew captions, short and plain, not poetic; right to left checked on every frame.

## 4. State of the work (from the builder's own first report, 15:52Z)

- V-A without games exists as a draft (33.5 s, 10.65 MB). V-B, V-C and the games cuts were rendering. Caption changes from the draft that Pini has not read yet: "כמה קר שם למעלה?" instead of the Tuesday forecast, "אדום" dropped (the run shown is blue), the lift question replaced by "איך נדע כמה גלשנו כל יום?". The manager told you to put V-D first and stop polishing B, C and the games cuts; **Pini's message above supersedes the manager's redirect where they differ: finish what you are doing, then follow Pini.**
- Hosting: creating a GitHub release is refused for a session (403); use one private claude.ai artifact page for videos, posters and `screens-pack` (decided in `BRIEF.md` Update 4).
- Source: branch `claude/promo-video`, `design/promo-video/`. Real screens: store shots run `48198718428`, and the painted mountain at seven hours from `ios.yml` run `46879840659`.
- Pini has the generator prompts (`GENERATOR-PROMPTS.md`: scenes P1 to P7, stills S1, S2, and the two "animating the screens" prompts). He may already be generating plates; he will bring the files to you.

## 5. Things that are not yours (keep them out of scope)

Posting, group choice and the admin-ask message, the `/app` deploy, the Apple `pt` token, per-group links and the PostHog dashboards (the analyst), store texts and images, the intake of reports from the groups. Report to the manager (`session_01SJ69hvPgsv988fpVSzFq8z`, at most ten lines) only when a cut is approved for posting or when you are stuck; Pini talks to you directly for everything else. Everything you write in the repo is English; to Pini you write Hebrew.

## 6. Your first message to Pini (after you finish the current work)

Short, in plain Hebrew: what exists now and where to open it (the artifact link, one line per cut), what you recommend to look at first, the three things you need from him, and nothing else. Do not repeat this handoff to him.
