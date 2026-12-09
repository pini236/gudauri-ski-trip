# Promo launch plan (Pini, 6.12.2026)

**9.12.2026: the full to-do and to-discuss list for the launch is `LAUNCH-LIST.md` in this folder (gates before the first post, decisions for Pini, work by owner, after the post, later).**

**Goal:** post the app link and a promo video in dedicated WhatsApp and Telegram groups of Gudauri skiers, and measure per group how many opened the link, on which platform, clicked a store button, and installed. **Order:** stores first, then measurement and video in parallel, then the kit, then posting (Pini posts; nobody else posts anywhere).

## Order and parallel tracks (Pini, 8.12.2026: "finish the games, then a store version, then start the launch in the groups; do not forget what the launch needs")

**Main line:** (1) finish the games (architect review of `docs/handoff/2026-12-08-games-page-and-score/DECIDED.md`, then Android and iPhone builders, design review, a full run), (2) one new store version for each store that carries the games, (3) launch in the groups. **The launch waits for step 2** (the 1.2.1 and `0.1.1230` versions are the stage 0 below; the games version is the one the posts point to).

**Parallel tracks that run now, while the games are built (so nothing is left for the last day):**

| Track | Now | Waits for | Owner |
|---|---|---|---|
| Link measurement (`/app` page events) | built and merged to `main`, not deployed | the Apple `pt` token from Pini; Pini's "deploy"; the PostHog "Launch" dashboard built and checked first | manager (dashboard, deploy), Pini (`pt`) |
| PostHog dashboards readable | `real_events` dashboard fixed on 8.12 (see `docs/OPERATIONS.md`, incident log): the saved view rejects `{filters}`, tiles now use the date range placeholders; the same rule applies to the new "Launch" dashboard | nothing | manager |
| Promo video | scripts and ideas with Pini (`VIDEO-IDEAS.md`); **the games are now in the store version, so the video may show Yaniv and אליאס once they are built** (recommended: script now, capture the games scenes after the games build; Pini decides) | Pini's script approval, then the canvas storyboard, then Fable production | manager with Pini |
| Store images | Android Play images date from 2.10.2026; iPhone scene 08 (games) is outdated; both are re-shot **after** the games build, in one pass | the games build | manager and DevOps |
| Groups list and admin approvals | list the groups Pini knows (Israeli, Hebrew, WhatsApp and Telegram) | Pini | Pini |
| Distribution kit (messages, groups sheet) | draft in Hebrew after the video script | the video script | manager |

**Do not forget (checklist, tick when done):** [ ] `pt` token set in `site/js/app-link.js` · [ ] "Launch" dashboard on project 291066, checked against real events after the deploy · [ ] manual deploy of `/app` (Pini's word) and one test visit per platform · [ ] store images re-shot after the games build · [ ] video approved and cut (9:16, under 16 MB, subtitles baked in) · [ ] groups listed and admins asked · [ ] Sentry watched for 48 hours after the first post · [ ] the `/app` daily check (decision 103) green.

## Stage 0: the stores carry the fixes (first; Pini's gates)

| | Live now | Ready | What Pini does | Not in it |
|---|---|---|---|---|
| iPhone | 1.2.0 build 86 (approved 5.12 per Pini; manual, phased release; not checked in App Store Connect) | **1.2.1 build 89 in TestFlight** (round 2 fixes, both crash fixes, Sentry symbols; ledger rows IN-BUILD 1.2.1) | test it, create version 1.2.1 in App Store Connect, paste the notes, submit (Apple review) | I-32/I-49 search screen, I-37 max speed dash, I-1 part 2 |
| Android | Google Play `0.1.1213` (3.12) | **`0.1.1230`** from `de58cdfd` (main has no Android code change since, checked 6.12) | test it, upload `ski-store.aab` to Google Play (release `android-store`) | film memory leak (unsolved, emulator only, not a regression for users) |

- Prep session (Sonnet): "what's new" for iPhone 1.2.1 and Google Play in he/en/ru (plain words, no fluff), reviewer notes from `docs/handoff/2026-12-03-ios-1-2-0-submission/PASTE.md` adjusted, a check that the store screenshots still show the real screens (round 2 changed the top row, dock, menu, games page, ski pass).
- **Done when:** both new versions are public in the stores and Pini says so. We do not post before.

## Stage 1: measurement (parallel with 0; architect review first, rule 11)

**Today** (`docs/GROWTH.md`, rows "קישור לאפליקציה לשיתוף" and "מקור ההגעה"): `/app?s=<source>` sends each phone to its store; the Play link carries `referrer=utm_source=<s>&utm_medium=app_link`, which Google Play Console shows by source and which Android sends once as `app_open` `source`; the page itself measures nothing; the App Store campaign tag `ct` is not counted without a provider token `pt`; iPhone has no in-app source (no ad id, by design).

**Proposal:**
1. **Page events** (through `telemetry.js`, respecting the kill switch, `sendBeacon`, no identifiers): `app_link_view` {`source` from `s`, `platform_guess` android|ios|desktop, `lang`}; `app_download` {`store` play|appstore, `source`} on the redirect and on a badge tap. Internal visits excluded. New fields go into the GROWTH.md contract first.
2. **One link per group:** `https://gudauri-ski-trip.vercel.app/app?s=wa-<name>` or `tg-<name>` (names per the GROWTH.md channel table), plus a campaign `utm_campaign=launch-2026` passed through the Play referrer.
3. **Apple:** Pini gets the provider token `pt` from App Store Connect (Analytics, Campaigns); `/app` adds `ct=<source>&pt=<token>` to the App Store link; App Store Connect then shows units per source (aggregated, delayed a day).
4. **PostHog dashboard "Launch"** (manager builds it with the PostHog connection): views, store clicks and first opens by source, platform, language, country and referrer; daily; a Hebrew readout to Pini at 24h and 72h.
5. **Honest limits to tell Pini:** a click is not an install; iPhone installs per group come only from App Store Connect (aggregated); WhatsApp preview fetches and bots must not count (check in PostHog); numbers are indicative, not exact.
6. **Privacy:** only a source tag and platform guess, no identifiers; expected inside the approved policy. The architect and legal confirm; any policy wording change is Pini's approval.
7. **Deploy:** the site is deployed by hand only (decision 93); the page change goes live when Pini asks.

### Stage 1 status (7.12.2026) and the deploy checklist

Built and merged to `main` (`5696edd6`; `tests` run 47785454914 green; architect approved with three fixes, `docs/ARCHITECTURE.md` 1ea5d56). **Not deployed.** Link format per group: `https://gudauri-ski-trip.vercel.app/app?s=<group>` (lowercase, letters, digits, `_`, `-`, up to 40 characters; a group, never a person).

Before the manual deploy (Pini asks; the manager deploys, `docs/OPERATIONS.md`):
1. The Apple provider token `pt` from Pini, set in the `PT` constant of `site/js/app-link.js` (until then Apple shows nothing per group).
2. Both stores carry the new versions (stage 0), and the Google Play images are re-shot (they date from 2.10.2026).
3. The PostHog "Launch" dashboard is built on project 291066 (not the default project) and checked against real events after the deploy: one graph per new event (`app_link_view` by `link_source` and `platform_guess`, `app_download` by `link_source` and `store`, a funnel view to download by the shared id, Android first opens by source). Internal and test events excluded.
4. After the deploy: one test visit from a phone per platform with a test `s`, and check that the events arrive.

## Stage 2: the promo video (made with Pini; Fable produces after he approves a script)

**Pini, 7.12.2026:** the scripts and creative ideas are worked out together with him first (the pains the app solves, the local Israeli advantage); notes in `VIDEO-IDEAS.md`. No storyboard or render session starts before he approves a script.

- Shows only what the store builds really do (painted mountain by the hour, runs and lifts, meeting points and the group, ski day recording and the film, weather and lift status, food, runs with real videos). **No games redesign, nothing unbuilt.**
- Real captures from 1.2.1 (iPhone simulator, CI) and `0.1.1230` (Android emulator); a capture list comes from the storyboard.
- Cuts: vertical 9:16 main (30 to 45 s), square for Telegram if needed; WhatsApp limit 16 MB; subtitles baked in (muted autoplay); Hebrew only for now, text layers still kept editable; CC0 music and sounds only.
- **Gate:** the storyboard goes to the design canvas for Pini's approval before any render.

## Stage 3: the distribution kit

- Per group: ask the admin first (GROWTH.md rule 1; a link without approval is deleted as spam), present it as a free unofficial tool, no ads.
- Short messages in Hebrew only for now (native-sounding, short, no fluff), one link per group, the video attached or linked.
- A groups sheet (name, platform, language, admin asked, link source, posted on) in this folder.

## Stage 4: launch and readout

- Pini posts, per group, after the admin says yes. First 48 hours: daily numbers, Sentry watched (symbols now uploaded), fixes for what breaks.
- Capacity is fine for a first wave (Vercel Hobby static site, Supabase free plan); recheck after the first day.

## Questions for Pini (recommendation in brackets)

1. ~~Which groups, and in which languages?~~ **Answered (Pini, 7.12.2026): for now only Israeli WhatsApp and Telegram groups, so Hebrew only (no Russian or English variants for now). Which groups exactly: still to list (GROWTH.md lists SNOW.ORG.IL on Telegram, 1,804 members, as the most active Israeli community found).**
2. ~~Start the Fable storyboard now?~~ **Changed (Pini, 7.12.2026): the scripts are written together first.**
3. The Apple provider token `pt` from App Store Connect (Analytics, Campaigns): please send it when you can.
4. Posting starts only after both new versions are public in the stores? (yes)

## The manager's own checklist (8.12.2026, at Pini's request: "a short list, nothing missed")

**Games build** (`docs/handoff/2026-12-08-games-build/PLAN.md`)
- [ ] Watch the four builders (Y-A, Y-I, E-A, E-I); when one reports, check its CI result and merge to `main` only when green, then free its STATUS row and update Monday.
- [ ] Start the games-page builders (P-A, P-I) when both games of a platform are merged.
- [ ] Design reviewer per platform, then a full `android-qa` and `ios.yml` run on the final SHA, then hand the build to Pini for a phone test.
- [ ] Ask Pini for the open inputs when they matter: native read of the 475 Hebrew words, Russian and Georgian reads, sound designer or CC0 only, the picture and name decision (A.11).

**Store versions**
- [ ] Android: build the store file, tell Pini the version; iPhone: the same-code gate (full `ios.yml shots=all` on `main`), `ios-release.yml` to TestFlight, tell Pini the build number. Pini uploads and submits (Apple first, review takes days).
- [ ] Store images re-shot after the games (Android Play images date from 2.10.2026; iPhone scene 08), and the What's New texts (he, en, ru).
- [ ] 1.2.1 in Apple review: watch Sentry for new events; the crash hunt hardening goes to 1.2.2 only if still needed. Android `0.1.1230`: Pini decides whether to upload it or skip to the games version.

**Promo launch**
- [ ] PostHog "Launch" dashboard on project 291066 (use the date range placeholders, never `{filters}` on a view), checked on real events after the deploy.
- [ ] Deploy the `/app` measurement build only on Pini's word, with the Apple `pt` token set; one test visit per platform; the daily `/app` check stays green (decision 103).
- [ ] Video: script and ideas with Pini (`VIDEO-IDEAS.md`), canvas storyboard for his approval, Fable production after that; the games scenes captured after the games build.
- [ ] Kit: Hebrew messages per group and a groups sheet, after Pini lists the groups and admins approve.
- [ ] After the first post: 48 hours of Sentry and PostHog watching, a Hebrew readout to Pini at 24 and 72 hours.

**Housekeeping**
- [ ] STATUS is 67 KB (limit about 60 KB): at the end of the week move the log older than a week to `docs/STATUS-ARCHIVE.md`.
- [ ] Monday: one update a day and at the end of each stage; every action documented (STATUS log line, three lines at most).
