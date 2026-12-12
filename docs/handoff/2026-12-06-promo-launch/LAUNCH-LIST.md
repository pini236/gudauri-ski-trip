# Launch list: to do and to discuss (9.12.2026, Pini asked)

Companion to `PLAN.md` (stages) and the manager's checklist there. This file is the one place for everything that must be done or decided before, during and after the first post. Tick `[x]` when done. Owner in brackets. Pini posts; nobody else posts anywhere.

State on 9.12.2026: Android `0.1.1303` (games) is published on Google Play (per Pini). iPhone 1.3.0 build 91 is Waiting for Review (per Pini). Posting waits for both stores to carry the games (the iPhone release is manual: Pini presses Release).

**Live checklist (tick and status, updated by Pini and the manager): https://claude.ai/artifact/7b3jKivMug1ftgT441ZV1m** (53 items with how to verify each). This file holds the background and the decisions; the page holds the live status.

**Added 9.12.2026 after Pini asked "did we forget anything" (checklist items A10, A11, B10, C6, C7, C8, D7, D8, F6):** the apps are available for download in Israel in both stores; a clean-phone install test from the link as a brand-new user; in-app share links lead to `/app` (check only; a code change only in the next version); ready answers to common questions in the groups (free, unofficial, needs internet, who made it, privacy); an introduction and disclaimer line in the post; a plan for posts after the first (link, video, games after the iPhone release, a reminder before 10.1); images for the post as the fallback if the video is not ready; a playback check of the video in WhatsApp and Telegram; a morning run on the post day.

## Pini's answers to the ten decisions (9.12.2026)

1. Groups: groups Pini is already in; he asks each owner for permission to post; he knows some owners. He lists them (C1).
2. Link address: stay with the current `vercel.app` address (closes STATUS K.5). New: Pini wants to block entry to the old-design site so it does not hurt users' experience. Not needed before the first post (the posted link `/app` goes to the stores); must be selective (store-required pages, `/app`, invite and account links, app link files, `/api` and data files must keep working), so architect review and a canvas demo first, after the post (checklist G4).
3. Support address: no problem, keep the current one (closes K.8).
4. The message: written later together (C4).
5. The video: worked on together today (D1).
6. Timing: Pini wants to post tomorrow, 10.12.2026. Apple may not have approved 1.3.0 by then; the message must not promise games on iPhone until the release. Recommendation: tomorrow's post is text and link only, the video follows in a second post (D6).
7. Success: installs and usage; Pini wants an expert to define it: the PostHog analyst writes `SUCCESS.md` (B6).
8. Bug documentation: a Monday board plus a session that documents and routes reports; blockers go to the manager at once, iPhone items to the iPhone fixes intake session (E1, E2).
9. The name `אליאס` stays.
10. Google Play: the release went out to 100%, so there is no rollout to halt; a serious bug means a fix release. Apple release is phased and can be paused.

## A. Gates before the first post (nothing goes out until all are ticked)

- [ ] Apple approves 1.3.0; Pini presses Release (manual, phased). [Pini]
- [ ] A phone pass on both platforms before the public push: Yaniv (tap to throw, bots, reveal, Assaf), אליאס (clock, forehead mode), group join, ski recording start and finish, 3D mountain pan and pinch, background and return. Nothing of the games was tried on an iPhone, and the Android store build was only partly tried. Bugs go to the intake session. [Pini, intake session]
- [ ] Apple campaign token (`pt`) from App Store Connect (Analytics, Campaigns), set in `site/js/app-link.js`. [Pini sends, manager sets]
- [ ] Manual deploy of the `/app` measurement build, then one test visit per platform with a test source and a check that the events arrive. [Pini's word, manager deploys]
- [ ] PostHog "Launch" dashboard built and checked, plus the pre-launch baseline. [PostHog analyst, `session_017QrNw7AXznqgp2nf7ADshx`]
- [ ] Store listing images: Google Play still shows the 2.10.2026 set (no games page; the clean games-page shot is missing); iPhone English and Russian still show the old games image. [manager, DevOps, Pini uploads]
- [ ] Store listing texts check: the Play full and short description and the App Store subtitle must not describe five games or old features. [manager]
- [ ] Group links created and tested, one per group: `https://gudauri-ski-trip.vercel.app/app?s=<group>`; one preview check in WhatsApp and one in Telegram (image, title, description). [manager, Pini]
- [ ] Sentry alerts reach someone for new issues in store builds; daily `/app` check green. [DevOps]

## B. Decisions for Pini (to talk through)

1. **Groups.** Which Israeli WhatsApp and Telegram groups, their size and rules (many ban links), and whether Pini knows the admin. Known: SNOW.ORG.IL on Telegram (about 1,800). Ask each admin before posting; a link without approval is deleted as spam. Facebook groups and snow.org.il / travel agencies: later, not now.
2. **The link address.** The link lives on a `vercel.app` address and cannot be replaced once it is spread (STATUS item K.5, decision 28). Decide before the first post whether to move to a domain now or accept the address.
3. **Support address.** `pinisagent@gmail.com` is public in the stores and the policy; a launch exposes it more (K.8). Keep or open a dedicated address.
4. **The message.** One sentence on what it is: a free, unofficial ski map and trip tool for Gudauri, made by a skier, no ads, works without signal. Posted by Pini as himself or as the team. No promise of live lift status (not connected yet).
5. **The video.** Tone (funny, cinematic or both), real annoying stories from planning the trip, text only or a Hebrew voice and whose, which concept (recommended: A "the WhatsApp group" with the payoff of C "my day on the mountain"). Games can now be shown (Yaniv, אליאס). Fable production starts only after Pini approves a script, and only on his word (decisions 106 and 108; the usage-limit incident of 8.12).
6. **Timing.** One wave or one group first to catch problems, day of week and time (not Shabbat), relative to the flight on 10.1.2027 and when Israelis book. Posting after the iPhone release, not before.
7. **What success means.** Installs, first opens, group joins or shares; targets for 24 hours and 72 hours; what we do if it is far below or far above.
8. **Feedback and support in the groups.** Who answers questions, how fast, where bugs go (intake session, ledger), a short "known issues" list in case someone asks.
9. **The game name `אליאס`.** Risk accepted (decision 105); the fallback is one key. A public launch raises exposure; confirm Pini is still comfortable.
10. **Release safety.** Google Play rollout percentage (ask what it went out at), halting a rollout; Apple phased release can be paused. Who decides to pause and on what signal (for example a crash spike in Sentry).

## C. Work to do (owner)

- [ ] Video: script with Pini, canvas storyboard for his approval, capture list from the 1.3.0 builds, Fable production, cuts (9:16, 30 to 45 s, under 16 MB, subtitles baked in). [manager with Pini]
- [ ] Distribution kit: Hebrew messages per group (native-sounding, short, no fluff, Pini reads each), and a groups sheet (group, platform, size, admin asked, answer, link source, posted on) in this folder. [manager]
- [ ] Capacity check before the wave: Vercel Hobby (static site and the daily deployment cap), Supabase free plan (groups, function calls, pausing), PostHog free quota, Sentry quota. [architect, DevOps]
- [ ] Re-shoot of Play images and the missing iPhone en and ru games image. [manager]
- [ ] Remaining iPhone ledger items that a new user may meet: Yaniv saved-game card (E3), search screen before recording (I-32, I-49), max speed dash (I-37). Decide what ships in 1.3.1. [manager, intake session]
- [ ] Apple age-rating answers (location sharing, dating) before 15.1.2027; not blocking. [Pini, manager prepares]

## D. During and after the first post

- [ ] Pini posts per group after the admin says yes. [Pini]
- [ ] First 48 hours: Sentry and PostHog watched, fixes for what breaks. [manager, analyst, DevOps]
- [ ] Hebrew readout to Pini at 24 hours and 72 hours: visits, platform, store clicks, first opens by group; limits stated (a click is not an install; iPhone installs per group come only from App Store Connect, aggregated and a day late). [analyst, manager]
- [ ] Reply to people in the groups, collect feedback into the ledger. [Pini, intake session]
- [ ] Monday update once a day; STATUS log line for every action. [manager]

## E. Later, not now (kept so nothing is lost)

Russian and English groups and message variants; Facebook groups; partnerships with snow.org.il and travel agencies; a native Hebrew read of the 475 אליאס words; the descent redesign; lift status for the season (S-20); a domain if the app succeeds; paid ads (not planned).
