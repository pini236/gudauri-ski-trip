# Work status

**This document is mandatory for everyone working in the repo: read it before starting, and update it before finishing.**
The full rules are in `CLAUDE.md`, in the section "Mandatory for everyone working in the repo".

Last updated: 2.12.2026 (decision 93: the site is deployed by hand only; STATUS trimmed from 115 KB to the 60 KB limit, older log and finished rows moved to the archive and the iOS plan; earlier updates are in the log and the decisions index)

## Who is working on what now

**Mandatory (decision 45):** before starting work on an area, check here. Area taken: do not enter, send a message to the session that holds it. Area free: register the session and push to the main branch before starting. When done, return it to "free". The full rules are in `CLAUDE.md`, rule 11.

| Area | Folders | Who is working now | Session id | On what |
|---|---|---|---|---|
| Site | `site/`, `tests/`, the site's `tools/build-*` free (last session: `session_017QrNw9uUUH47AzK3jXibqU`) ; the feasibility session (buildings) only in `buildings3d.js` and `buildings.json` | `session_017QrNwACAZiKEHHSCgbVj19` (buildings) | (2.11.2026) Round 21 on the site merged, including the open end (`open`). The buildings in 3D behind `?b3d=1` (decision 77), in `site/js/buildings3d.js` and `site/data/buildings.json` only: the western cluster, roads and signs |
| Android | `app/android/` | the sub-area rows below hold the taken parts (food map, pre-store fixes); anything else is free: register a row before starting | | Finished Android areas (UX pass, redesign parts, share, Kobi, run card, my days) are merged and their rows are in `docs/STATUS-ARCHIVE.md` |
| Server | `server/` | the server session (Sonnet) | `session_014ke3f3CtfjLp4WS92ScS6L` | (2.11.2026) the MTA page parser and the matching table were written (`mta_status.ts`, off, not connected to `fetch_status`) in a separate session, branch `claude/mta-status-parser`, id `session_017QrNw7v1AacjP6x3vM7dbp`, which returns the row to "server" on merge. (1.11.2026) preparation for lift status for December (S-20); after it preparation for an encrypted daily backup (R-1), **off and without deployment**. `/api/weather` is running; `/api/status` waits for December. Actions on the live server only with Pini's approval |
| iOS: finished parts (I3, I3g, I3h, I3i, I7, I7b, I7c, I10, I10b, I11a, I11b, hint fixes, I1b, I2a-1, I2a-2, I2b, I3 sessions 2 to 5, I4, I4b, I5, I5b, I6, I8, I8b, I8c, I9, stage fixes, batch 2 fixes, rules R1 and R2) | see the iOS plan | all free, all merged to `main` | | Their rows and open items are in `docs/handoff/2026-11-30-ios-parity/PLAN.md`, sections "Finished parts (moved from STATUS, 1.12.2026)" and "Finished parts (moved from STATUS, 2.12.2026)". Finished Android, peak data, pre-store and share-preview rows are in `docs/STATUS-ARCHIVE.md`, section "Finished area rows and log of 1 to 2.12.2026". Register a new row here before starting any new iOS part |
| iOS | `app/ios/` | the redesign parts have their own rows; otherwise free (last session: `session_017QrNwAJnvVxSqGXRzSwcUn`, the font specimen, done; its branch `claude/ios-fontlab` is never merged) | | The ski day is complete in `main` behind `#if DAYREC` and the `variant=dayrec` build only (the 1.0.x build is unchanged); nothing goes to Apple without Pini. **Big task 1 (decision 91): the full iPhone design with parity to every Android decision**, parts per `docs/handoff/2026-11-30-ios-parity/PLAN.md`; then the App Store upload |
| iOS: 1.2.0 store screenshots in the new shell | `app/ios/qa/store/store.txt` only, branch `claude/ios-store-shots-new`, no app code | the manager session | `session_01SJ69hvPgsv988fpVSzFq8z` | (3.12.2026) Pini asked for new-design store images (the 2.12 set is mostly old screens). A scene list in the new shell, run on `ios-store-shots.yml` from the branch (no push to `main`, so the build-85 same-code gate stays intact); Pini chooses; returns to free after |
| iOS: fixes intake and ledger | `docs/handoff/2026-12-03-ios-feedback/`, `docs/handoff/*-ios-fixes-*`; the app code only through per-area builder sessions on `claude/ios-*` branches | the intake session (Sonnet) | `session_017QrNw8mQWfB26HS1F2HSfK` | (3.12.2026) Pini tests iPhone 1.2.0 in the simulator and throws problems here: written to the ledger first, echoed back, routed (bug, parity, design via canvas, idea), reconciled before every build; one session per task to save tokens. Returns to free when the ledger has no open row |
| iOS: settings pane in the new shell | `app/ios/`, branch `claude/ios-settings` | Sonnet builder | `session_017QrNw6qN5HUpox89Rgc3pK` | (3.12.2026) Ledger I-9, I-10, I-11; brief `docs/handoff/2026-12-03-ios-fixes-settings/BRIEF.md` |
| iOS: weather tab of the Now sheet | `app/ios/`, branch `claude/ios-weather` | Sonnet builder | `session_017QrNw8F2uNigN4gEGvvR1N` | (3.12.2026) Ledger I-12; brief `docs/handoff/2026-12-03-ios-fixes-weather/BRIEF.md` |
| iOS: new trip form and new group | `app/ios/`, branch `claude/ios-trip-group` | Sonnet builder | `session_017QrNw9yovR4qTwXfvnZBLo` | (3.12.2026) Ledger I-14, I-20; brief `docs/handoff/2026-12-03-ios-fixes-trip-group/BRIEF.md` |
| iOS: fix batch 1 (integration) | `claude/ios-batch1` (merge of the seven iOS fix branches of 3.12) | the intake session | `session_017QrNw8mQWfB26HS1F2HSfK` | (3.12.2026) One branch for one simulator build for Pini; not merged to `main` (the build-85 same-code gate stays); the design reviewer checks before merge; returns to free when merged or dropped |
| iOS: pre-season sheet (I-13) | `app/ios/`, branch `claude/ios-season-sheet` | Sonnet builder | `session_017QrNw6hgEDtz31AyPNpTpB` | (3.12.2026) Pini-approved design (new canvas IX00-IX4); brief `docs/handoff/2026-12-03-ios-fixes-season-sheet/BRIEF.md`; based on `claude/ios-batch1` |
| Android: pre-season sheet ring and tiles (I-13) | `app/android/` season sheet and `i18n/strings.json` (3 keys), branch `claude/android-season-sheet` | Sonnet builder | `session_017QrNw5wfpizdo9CTzMuQwc` | (3.12.2026) same brief; architect checked (181e7d8) |
| Android: hidden internal switch in the new About screen | `app/android/` About screen only (`redesign/LivePeople.kt`), `docs/PARITY.md` row; branch `claude/android-internal-about`, not merged to `main` until the manager bundles the Android release | Sonnet builder | `session_017QrNwAKdGza6Vo9nZ5BAYi` | (3.12.2026) Pini asked; brief `docs/handoff/2026-12-03-android-internal-about/BRIEF.md`; returns to free when merged |
| Canvas | `design/`, the canvas | free | | |
| Canvas: redesign | `design/redesign/`; **new work on the new canvas (Pini, 3.12.2026): https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2** (repo `design/redesign/canvas2/`); the old canvas https://claude.ai/artifact/8NrAKy97KWRj3JWcxx41yQ is the archive (full at 512 files, nothing deleted) | the designer is working (`session_017QrNwAPwyrY12TRdaupPSb`): **the completion round approved in full (23.11.2026, decision 88);** the "המפה" page in the canvas (version 31): what was drawn and what remains, the navigation map, and eight open decisions with a recommendation; **parts 4 to 8 (on the mountain, what was described in words, the edges, languages and platforms, for everyone and on every screen) are in the canvas and handed over, and all approved (Pini, 23.11.2026); marked so in the canvas (version 43);** **only the games remain for the end (R11, R12, U12, U13 and the games from the inside), when Pini asks;** now (24.11.2026): only design of new and complex things; the design reviews of the implementer's builds moved to the design reviewer (`design/redesign/REVIEW.md`) | | |
| Games: Yaniv with Assaf design | `design/games-yaniv/`, `docs/handoff/2026-12-03-games-yaniv-design/`, branch `claude/games-yaniv-design`; design only | Fable 5.2 session | `session_017QrNw8xEPidKCxfVZXqM1L` | (3.12.2026, decision 95) canvas, playable prototype, motion, sound and haptics tables, fixtures spec; brief `docs/handoff/2026-12-03-games-evening-design/` |
| Games: אליאס (explaining game), evening hub, trip board | `design/games-explain/`, `docs/handoff/2026-12-03-games-explain-design/`, branch `claude/games-explain-design`; design only | Fable 5.2 session | `session_017QrNw6HNF7MApMtd2b4cE6` | (3.12.2026, decision 95) same bar; owns the hub, the trip board and the forfeit ritual for both games |
| Design reviewer (Opus 5.5) | design review checks of the implementer's builds, read only | the design reviewer (new decision, 24.11.2026) | `session_017QrNw7nFaumJ4hZW4rcMnk` | one review per part, per the boards and handoffs; parts 1 and 2 approved, parts 3 and 4 on the way. The designer (Fable 5.2) only designs new and complex things |
| Apple: account and App Store | `docs/APPLE.md` | the account-guidance session | `session_01AjoD5yuhiyvk3kHGBuQVt1` | **Version 1.0 of iOS was released (6.11.2026); version 1.1 (ski day) was released to the public per Pini (30.11.2026; not checked in App Store Connect).** Every Apple action is Pini's gate. Next: the iPhone redesign (decision 91; plan `docs/handoff/2026-11-30-ios-parity/PLAN.md`), then the 1.2.0 release with Sentry for iOS, and sign in with Apple on the site |
| Android: release 2 (leftovers and download size) | `app/android/` fix-forward only if Pini's phone test finds something, `docs/handoff/2026-12-01-android-release2/` | free (builder archived 1.12.2026) | | (2.12.2026) **Uploaded to Google Play by Pini (store file `0.1.1213`, same code as `0.1.1212`); live in Google Play (Pini, 3.12.2026).** The hold on Android pushes to `main` is lifted; a new Android code push builds the next store file
| Android: film memory (leak hunt) | `app/android/` only the film (flight over the run) and day-on-the-mountain scenes under `redesign/`, no Stage or ring shader change; branch `claude/android-film-memory` | Sonnet builder | `session_017QrNw9i67E4aaqQb3XyT1b` | (30.11.2026) Brief `docs/handoff/2026-11-30-film-memory/BRIEF.md`: native heap grows 80-105 MB per film and is not given back (DevOps run 46439723502). Branch only, merge to main when green and reviewed (the manager merges); architect: root-cause before the next store upload |
| Infrastructure and CI | `.github/workflows/`, `docs/OPERATIONS.md` | the DevOps person (permanent) | `session_01B7WsKFuWhyvYcU9VQLfMRW` | (Decision 66) the emulator pipeline (retry, `auto`, part pairs) and `ios-release.yml` and `ios-store-shots.yml` (App Store screenshots) merged. Live services: read only |
| Architecture | `docs/ARCHITECTURE.md`, `docs/ROLE-ARCHITECT.md` | the system architect (permanent) | `session_01JUxNys6FzfkFTAFyHbYdCe` | The baseline is done (`docs/ARCHITECTURE.md`). A-2, A-6 and A-7 approved (decision 58); the contract of `/api/weather` and `/api/status` approved with corrections (5.10.2026). Available for questions and design reviews |
| Ski day: algorithm | `tools/dayrec/`, `tools/fixtures/dayrec-*` | free (last session: `session_017QrNw79sojt4mVesBZ6HbJ`) | | Car driving, the moments engine (30.10.2026) and the field-day command (`field.py`, 31.10.2026) on the main branch; next: Android and iOS implement against `dayrec-moments.json`, and the wording in the language file after Pini's tone |
| 3D map: buildings | `research/3d-buildings.md`, `design/round30/`, `site/data/buildings.json`, `site/js/buildings3d.js`, `tools/build-buildings.py`, `tools/buildings/` | the feasibility session | `session_017QrNwACAZiKEHHSCgbVj19` | (Decision 77) the realistic POC on the main branch, behind `?b3d=1` (1.11.2026); waiting for Pini's response and for pictures of the buildings without a picture. Before removing the flag: 30 frames per second on a mid-range phone |
| Places at stations: data | `research/places.md`, `tools/build-places.py`, `research/places/` | free (last session: the ski expert) | `session_018h1GMPbYZpMqn9Hk2S3fXL` | (1.11.2026) advance preparation for round 31, and data only, without `site/`: certainty A or B only. The file structure first goes through review with the architect, and merges only after Pini approves round 31 |
| Languages | `i18n/` | shared: each session adds only keys of its own area | | |
| Documents | `docs/`, `README.md`, `CLAUDE.md` | shared: merge the main branch before every push, and on conflict keep both sides | | |

## The ordered work list (2.11.2026, at Pini's request)

**This list is the order in which we go all the way, from the work of 30.10 to 2.11.2026 and what remains of it.** The details of each item stay in their place (`docs/PARITY.md`, `docs/ROADMAP.md`, "everything waiting for Pini" below); here only the order, the owner and when the item counts as done. Mark `[x]` when finished. Created after an alignment pass over `docs/PARITY.md`.

**Part A: can be taken all the way now, without a Pini gate** (in order)

*(Finished items 1 to 6 and 10 to 12 moved to `docs/STATUS-ARCHIVE.md`, section "Finished items of the ordered work list", 30.11.2026, to keep this file small.)*

- [ ] 7. **Server: encrypted daily backup (R-1)**: the code is ready and off (`server-backup.yml`). Done when: only after a key from Pini (part B); until then nothing.
- [~] 8. **Companion character:** the first loop, the leaning pose and the "standing leaning" loop (step 3, 2.11.2026) were received; waiting for more poses from Pini's tool, for a short sequence (up to 36 frames, without the hand gestures, per the architect's ruling) and for feedback on the canvas (`design/characters/poses.md`); the license is closed. Done when: a pose for every row in the list, and then the architect's review (A-10 to A-12).
- [ ] 9. **Buildings in 3D:** continuing the POC per Pini's street pictures and the photo list for the trip; before removing `?b3d=1`: 30 frames per second on a mid-range phone.

**Part B: Pini's gates (start early, because they are what delays)**

- [~] 13. **(Google Play declaration approved, per the architect, 26.11.2026; Apple Live Activity items remain)** **Store declarations:** Google Play, foreground service declaration with a video (`docs/PLAY.md`, section 5); Apple, a second id for Live Activity, a profile and a seventh secret (`docs/APPLE.md`, 5.9).
- [ ] 14. **Exporting the raw log to testers:** approval of the consent wording, the line in the policy, and checking that training is off in the account (`docs/handoff/2026-10-31-tester-log-consent/README.md`); without it calibration from the field is impossible.
- [ ] 15. **The tone of "the story of the day"** (one voice, approved in direction); **canvas approval:** round 32 (character), speeds table and people on the map (waiting, decision 80).
- [ ] 16. **Cleanup:** deleting merged branches on GitHub (Pini); read keys for PostHog and Sentry; sign in with Apple on the site (not urgent).
- [ ] 17. **Phone tests:** which iPhone tests from TestFlight, who the testers in December are, one skier with two phones on the trip (`docs/QA.md`).

**Part C: in December and in the field**

- [ ] 18. **Lift status (S-20):** an MTA page from an active day, connecting the parser (off and merged) to `fetch_status`, deployment with Pini's approval.
- [ ] 19. **Ski day calibration in snow:** driving in a car first, then the testers and the trip (11 to 14.1.2027), and at the end the field test.
- [ ] 20. **Places at stations in the field:** checking toilets, signs and restaurants near Bombora, and floors for buildings.

**Part D: the next big tasks, in Pini's order (his message of 27.11.2026, recorded 30.11.2026; decision 91)**

Before any of them: **the Android bug fixes Pini reported** (run card frames and axis lock, food screen buttons, the Kobi side picture; section P items 27 to 29 and 17), and **a store build without internal diagnostics** (already the case: the `store` flavor never shows the tester lines, CI gates it; Pini uploads it himself, the manager tells him the version when the fixes are merged).

- [ ] 21. **A complete iPhone design.** Every product, design and experience decision made for Android (decisions 83 to 90, the redesign canvas, the UX pass, section P) must apply to the iPhone app, nothing missed; "to be taken very seriously". Order of work: an audit (every Android screen and rule against `docs/PARITY.md`, `design/handoff/*`, `design/redesign/`), the iOS state (`app/ios/`, the 29.11 location sheet is the first example), an architect review (rule 11: more than one platform), then Sonnet builders per area with the design reviewer checking, then the QA of `ios.yml`. Done when: the parity table has no open design row for iPhone and Pini has seen it on his iPhone. **(30.11.2026) Audit done:** 518 rows, plan with gate 0 and parts I1 to I11 in `docs/handoff/2026-11-30-ios-parity/` (`AUDIT.md`, `PLAN.md`); next the architect package (stage, `peak.json`, fixtures, fonts, release), design adaptation boards, and three confirmations from Pini.
- [ ] 22. **Upload the iPhone app to the App Store** (`docs/APPLE.md`, gates and declarations; nothing is sent to Apple without Pini). After 21.
- [~] 23. **Games (started 3.12.2026, decisions 94 and 95, design only).** Pini chose Yaniv with Assaf and the explaining game (`research/games-israeli.md`); both are in design at a perfect and spectacular standard (two Fable sessions, rows above; briefs `docs/handoff/2026-12-03-games-evening-design/`); the descent redesign waits for his answers. Then architect, builders, stage 2 rooms. After 22 for the store upload.
- [ ] 24. **The promo video** Pini asked for: a spectacular marketing video for Israelis flying to ski in Gudauri, showing what the app can do cleverly and its advantages, made with Fable. **Last in the queue**, so it includes all the final designs. Idea recorded in `docs/ROADMAP.md`.
- [ ] 25. **(Pini, 2.12.2026; after the iPhone upload and his Monday tasks)** A separate "My groups" screen (today the group tile opens "Me" when there is more than one group); canvas first. Details: `docs/ROADMAP.md`, small items.
- [ ] 26. **(Pini, 2.12.2026; after the iPhone upload, with P.28)** Meetup creation: product and UX thinking so that it is easy to find and clear, above all for a guest (a hook to sign in). Details: `docs/ROADMAP.md`, small items.
- [ ] 27. **(Pini, 2.12.2026, a correction)** Run videos play inside the app (both apps), no hand-off to YouTube. Architect review first, then a canvas board, then builders. Details: `docs/ROADMAP.md`, small items.
- [x] 28. **(Pini, 2.12.2026; done and checked by Pini in WhatsApp, 3.12.2026)** The share preview of `/app` (image, title, description) in the new design, highlighting only what is special, little text. Candidates in `docs/ROADMAP.md`, small items; canvas first, Pini approves, then implement (`site/app.html`, new `site/og-app.jpg`).

## Decisions (index)

Full text: `docs/DECISIONS.md`. Read a decision only when the task needs it. A new decision: add the full row there and one line here.

| # | Topic |
|---|---|
| 1 | Source of truth |
| 2 | Shared data |
| 3 | Privacy |
| 4 | Address |
| 5 | The next part of the site |
| 6 | Supabase project |
| 7 | Vercel protection |
| 8 | The mountain's story |
| 9 | Hotel location on the map |
| 10 | Slope coloring thresholds |
| 11 | Cancelled |
| 12 | Target audience |
| 13 | New |
| 14 | Android |
| 15 | Approved screens |
| 16 | Round 3 |
| 17 | Games on the site |
| 18 | Canvas before code |
| 19 | The flight card |
| 20 | Round 8 |
| 21 | About and settings |
| 22 | New original app |
| 23 | Growth |
| 24 | Management in monday |
| 25 | Native apps |
| 26 | Site and app |
| 27 | Users and groups |
| 28 | Server |
| 29 | Schedule |
| 30 | The ChatGPT folder |
| 31 | Distribution, signing and stores |
| 32 | Measurement and languages |
| 33 | Google Play: policy and language |
| 34 | Repo structure |
| 35 | The app does not imitate the site |
| 36 | Round 10 |
| 37 | Visitor ID on the site |
| 38 | Distribution and recruitment timing |
| 39 | Speaker check |
| 40 | Server code |
| 41 | Language picker on the site |
| 42 | Round 12: account and group on the site |
| 43 | Round 13: small fixes |
| 44 | Round 14: group management on the site |
| 45 | Several sessions working in parallel |
| 46 | Answers on site gaps |
| 47 | Language in the app |
| 48 | Language on the site: English by default and a fixed button |
| 49 | Round 16: polishing the design on the site |
| 50 | Alignment between the clients |
| 51 | System architect |
| 52 | The professional team |
| 53 | Permanent guard in every area |
| 54 | A very lean team |
| 55 | No names in the games in the app |
| 56 | Answers on the team's decisions |
| 57 | Full alignment with a single owner, and weather and location before the season |
| 58 | Round 19, weather and location, and open questions |
| 59 | "איפה אני" and the weather on the site, and the privacy line |
| 60 | The store page and the "קבוצה" sign |
| 61 | Vision: every ski resort |
| 62 | Round 18: alignment in the canvas |
| 63 | The panorama |
| 64 | Source and certainty in the run panel |
| 65 | Round 20: less text and the trip form |
| 66 | Cloud infrastructure and operations is a DevOps person |
| 67 | The map is not on the main screen |
| 68 | Prototype for several ski resorts |
| 69 | Round 24: like the official map |
| 70 | Measurement, recordings and test improvement |
| 71 | The iPhone starts now, in the cloud |
| 72 | Round 26: the app on Google Play |
| 73 | Round 27: name and sharing for everyone, and opening to Google |
| 74 | The icon in the tab and the store page |
| 75 | Round 28: short link to the app |
| 77 | Answers on the canvas and forward (31.10.2026) |
| 76 | Speed measurement and ski tracking |
| 79 | All sessions on Sonnet |
| 80 | The team works freely until a Pini gate |
| 81 | No technique feedback |
| 82 | Every action is documented |
| 83 | Redesign: round 3 chosen, "The mountain, the choice and the day" |
| 84 | Redesign: round 4, surf day, approved |
| 85 | Redesign: Android POC, one screen |
| 87 | Fable only for building the missing screens |
| 88 | Redesign: the completion round approved |
| 78 | App Store: version 1.0 without the surf day, and privacy for iPhone |
| 89 | A menu instead of the village as the menu (UX pass) |
| 90 | Separation between design review and new design |
| 91 | The next big tasks in order: iPhone design, App Store, games, promo video last |
| 92 | The "by lift" shelf chip is removed (both apps); default becomes by difficulty |
| 93 | The site is deployed by hand only (no automatic Vercel deployment) |
| 94 | Games: two tracks (a new game; a full redesign of the descent) and the strongest model for the hard parts |
| 95 | Games: Yaniv with Assaf and the explaining game go to design at a perfect and spectacular standard |

## Stages

The full history of the stages (0 to 15) is in `docs/STATUS-ARCHIVE.md`. The current tracking is in the "organized work list" above and in "everything waiting for Pini" below.

## Flight details (from the group's booking confirmation)

Not stored in the repo: passport numbers, birth dates, phone, email, payment details and booking number.

| | Outbound | Return |
|---|---|---|
| Date | 10.1.2027 | 15.1.2027 |
| Route | Tel Aviv to Tbilisi | Tbilisi to Tel Aviv |
| Departure | 16:00 | 01:35 (in the night between 14 and 15 January) |
| Landing | 20:35 | 02:15 |
| Flight number | 897, operated by Smartwings | 892, operated by Israir |

- Airline: Israir. Economy class.
- Baggage in the booking: carry-on only.
- **Full ski days:** 11 to 14 January, meaning four days. On arrival day we land at 20:35, and the return flight leaves at night.
- Documented booking: 5 passengers.

## The group members (6)

Yehuda Wexler, Dubi Albom, Sharulik Lapkovich, Moishi Bokchin, Yehuda Hirsch, Pini Zolberg.

**Decided:** to display the full names on the public site (in stage 3).


## Open now

**Archive:** stages 0 to 15, old items from "open now", closed decisions, and the log before 24.11.2026 moved to `docs/STATUS-ARCHIVE.md` (25.11.2026, to save tokens). Read it only when history is needed.

**Everything waiting for Pini (the single place; updated 31.10.2026).** Every question, dilemma or action waiting for Pini, from all sessions. The recommendation in parentheses, the details in the linked file. A new question from any session goes in here. The shared canvas: https://claude.ai/artifact/TVdeDbFBhvFDZdhCKjcys4 (version 119).

**A. What is blocking work now (most urgent)**
- [ ] 3. **The tone of the moments** (round 29, question 11): the texts are ready in three tones and four languages (`docs/handoff/2026-10-30-dayrec-moments-copy/`), and displayed in the canvas in row t.

- [x] 5. **The account's weekly usage limit** (30.11.2026): **closed by Pini 3.12.2026, not relevant.** No action, nothing to raise again.

**B. Actions only Pini can do**
- [~] 4. Apple: the three signing files are backed up and the Mac was cleaned (31.10.2026). **Remaining:** remove the Apple ID from Xcode when there is battery (`docs/APPLE.md`, 4.2 e). **Pini (2.11.2026): leaves it for now.**
- [ ] 5. **After there are screens for the surf day:** the foreground service declaration in Google Play, with a video (`docs/PLAY.md`, section 5; the text and script are ready).
- [ ] 7. **To make sure it was done (from 21.10.2026, for iPhone):** a `gudi-ios` project in Sentry with IP address storage prevention; an iOS client in the Google console, and its identifier in supabase (without it the Google button is hidden on iPhone).
  - **(2.12.2026, I11b ready) Needed from Pini for the Sentry part of the iPhone release:** ~~create the `gudi-ios` project with IP storage prevention and send the DSN~~ **done by Pini 2.12.2026 (project created, IP prevention on, DSN sent and set in `project.yml`)** (`docs/APPLE.md` 5.10 d); ~~approve the policy change in `docs/PRIVACY.md`~~ **approved by Pini 2.12.2026** (four languages, the sentence "iPhone app does not send crash reports yet" is removed, branch `claude/ios-i11b`); still needed: at submission the App Privacy label tick (Crash Data; App Functionality and Analytics; not linked; not tracking).
- [ ] 9. Read keys for PostHog and Sentry, so the team can read live data; and a check on the device of screen recording in the games in Android (`docs/handoff/2026-10-06-observability-ci/README.md`).
- [ ] 10. **Tests on the phone:** an invitation to a second phone and "אני על אותה טיסה" with a friend; the games in Android (feel, sound, vibration and performance); the sounds and vibration of the flight card.
- [ ] 15. **Usage readout follow-ups (3.12.2026):** (a) ~~sign in to the Sentry connector~~ **done by Pini 3.12.2026, Sentry read: no crash events from store builds, no crash-free percentage (no session data)**; (b) read the store numbers (Play Console: installs, active devices, Android vitals crash rate; App Store Connect: units, retention) to compare with the 107 users; (c) tell which of the 19 US users are friends or tests. Details: `docs/handoff/2026-12-03-usage-readout/REPORT.md`.
- [ ] 14. **iPhone 1.2.0 submission (Pini only; build 85 is on TestFlight, 2.12.2026):** **(3.12.2026) store screenshots re-shot in the new shell (11 candidates, en/he/ru, sent to Pini; he picks up to 10 per language);** texts checked against build 85 and the reviewer notes corrected: everything to paste is in `docs/handoff/2026-12-03-ios-1-2-0-submission/PASTE.md` and a step page (https://claude.ai/artifact/35Qp6DN7ZSiYJZuEg9TtXm); do not submit build 85 before his simulator round ends (fixes go to a new build, ledger `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`); review group without admin approval and its code in place of `XXXXXX`; tick the App Privacy label (Crash Data); one phone check on TestFlight with Miri; pick build 85 and submit with manual release and phased release. The live site already carries the approved `/privacy` (deployed 2.12.2026, the architect's condition).
- [ ] 13. **Sign-in with Apple on the site** (`docs/APPLE.md`, step 7 and section 3): a service identifier for the site, a key, and configuration in supabase. On iPhone it already works without it. The secret on the site expires after 180 days, and needs renewing. (Not urgent; after the iPhone submission)




**F. Companion character** (`design/characters/README.md`; the sketches in `design/characters/shots/` and in the canvas, page "סבב 32"):
  - [ ] 2. The personality (dry, laughs at itself)
  - [ ] 3. A name for the character (not now)
  - [ ] 4. Where (site and both apps; in surf day moments only in the apps)
  - [ ] 5. Order (surf day first, then the home page and empty states)
  - [ ] 6. "פה נפלת": Pini asked for a joke, branding recommends neutral (a light text with "לא נפלתי", and the character shakes off snow without words)
  - [ ] 7. Final drawing (sketches now, final drawing after the design language is chosen, J below)
  - [ ] 9. **Who draws the character** (the illustrator, 31.10.2026: for the level Pini asks for, a full human character that stays the same character in every pose, he won't get there with SVG and code): A. a human illustrator, paid and reached externally, with a character sheet, layered files and transfer of rights, while our illustrator writes the guidelines for them; B. an image generator that Pini operates himself (hard to keep the same character; check commercial license); C. a combination: a generator to choose a direction, and a human illustrator for the final character. (A, or C)

**G. AI** (`research/ai.md` and `docs/AI-PRODUCT.md`, section 5):
  - [ ] 1. A paid account with a cloud AI provider (not before the season)
  - [ ] 2. Day data to the cloud only with consent, and never coordinates (yes)
  - [ ] 3. Don't lead with the word "AI" in marketing (yes)
  - [ ] 4. Bring back the route planner (decision 11) as part of "מה עכשיו" (yes)
  - [ ] 5. One level question at launch, saved only on the phone (yes)
  - [ ] 6. A canvas for a meetup of a group with mixed levels (yes)
  - [ ] 7. What counts as success in the first season (activation on the first day and sharing, not retention)
  - [ ] 8. Your trip (10 to 15.1.2027) as a field test, with three questions for the friends (yes)
  - [ ] 9. Places at the stations as content, not as AI (yes)
  - The tone of "הסיפור של היום" is question 11 in round 29 (C above).

**H. New ideas from Pini awaiting a decision** (`docs/ROADMAP.md`):
  - [ ] 1. **A weekly speed table** for everyone in Gudauri. Conflicts with the architect's condition 9 (no speed tables, for safety), and requires a server and sending data about the person. (A weekly table of cumulative descent or number of runs; speed only within your group. After the decision: architect, legal and canvas)
  - [ ] 2. **A name for a guest at launch**, even without registration (decide together with 1)
  - [ ] 3. **Shared off-piste lines**: check now with the ski expert and legal, or after surf day? (after; meanwhile they are saved only with the skier)
  - [ ] 4. **People on the map**: the scope (name and location only for group members, only for whoever turned it on, for a limited time; for strangers at most a number)

**I. The Gudauri map**

**Not now: other ski resorts** (Pini, 31.10.2026: focus on what is relevant to the app in Gudauri). Kept here so they don't get lost, and are not being worked on:
  - **Round 25, a readable map at a large resort** (`design/round25/README.md`): valleys across the whole mountain (A), a chip for each valley (B), valleys also in 3D and on the phone circling the mountain (D), and the list divided into valleys; "list first" (C) no. (A, B and D)
  - **The next ski resorts** (`research/resorts.md`, "שאלות לפיני"): the order (Mayrhofen first), Hermon (not now), the southern hemisphere (not now), Bakuriani (quietly, when there is a structure for multiple resorts), Israeli demand (counting flights, without reaching out externally).
  - **Sella Ronda:** the Sellaronda circuit on the map (yes, via canvas and architect); a link to the official maps of Val Gardena and Arabba (only Pini can download); languages for the site in Italy (Italian and German).
  - **Data corrections from the ski expert's check (31.10.2026):** in the lower segment of Dantercepies Variante the color is red and not blue; Kids Fun Line La Crusc is a park, and therefore leaves the data, and the tool will always skip anything that is not `downhill`. In 33 and 34 in Sölden and the four runs of Arabba the lines are correct, and therefore stay (`research/resorts/sellaronda-official-compare.md`, `research/resorts/soelden-official-compare.md`)

**J. Design, name and branding**
  - [ ] 1. **A new design language** for the whole site: five languages in a separate canvas (https://claude.ai/artifact/9yxrGgytb2Gmi4i1UqEhST), three questions on the opening page there (which language, what stays from today, and whether it moves to the apps).
  - [ ] 2. **Design language audit:** 15 suggestions in the "מה לאשר" board (https://claude.ai/artifact/TW8xaEsc2EjqodwLcrMzaw, `design/audit/README.md`). Some of them will change if a new language is chosen.
  - [ ] 5. **B9, text in a frame (26.11.2026):** canvas page "ב9 · טקסט במסגרת" (`B900` to `B93`, version 74). Two questions: after 30 s the search line joins "מחפש מיקום" in one frame (`B91`) or a second pill (`B93`) (one frame); the ski pass head stays as is, a page over a veiled mountain (yes).
  - [ ] 3. **The app name:** Pini wants a creative name; today `Gudi: Gudauri Ski Map` (decision 56: stays for now). And until there is a final name: translate the name that appears under the icon per language?

**K. Small old items**
  - [ ] 1. Service providers and advertising: the questions in `research/providers.md`, "שאלות פתוחות לפיני" (the criterion for recommendation, heli-ski and paragliders). After the system works end to end (decision 38).
  - [ ] 2. Enforce at least two admins in a group? (don't enforce, only suggest)
  - [ ] 3. Delete the merged branches on GitHub: 52 listed with one command in `docs/handoff/2026-12-02-branch-cleanup/` (the cloud cannot delete branches); and end the GitHub session whose cookie was pasted into the chat
  - [ ] 4. Delete from PostHog and Sentry URLs with invite codes that were sent before the fix of 4.10.2026 (yes)
  - [ ] 5. The site address before distribution: stay with the Vercel address or move to a domain, because a link that has already been distributed is hard to replace (`docs/GROWTH.md`; decision 28: a domain only if the app succeeds)
  - [ ] 6. **Two old recommendations of the architect** (`docs/ARCHITECTURE.md`, M-3 and M-4): a written contract for the data the apps read from the site (only adding fields, the address stays), and an app version number that doesn't reset. (approve; in practice we already work accordingly, for example with the new cable speed field)
  - [ ] 7. **An open invitation shows the members' names** to whoever holds the code, and they are hidden only when admin approval is required (`docs/ARCHITECTURE.md`, T-4). Always hide? (leave: "אני כבר בקבוצה" needs the list, and the risk is low)
  - [ ] 8. **A dedicated support address** instead of `pinisagent@gmail.com`, which appears in the policy, in the stores and on the support page (`docs/ROADMAP.md`). (leave until there is a domain)
  - [ ] 9. **Measuring open time from the field (`first_frame_ms` in `app_open`, without identifying details)** to improve the cold open based on real data and not on the emulator; a change to the measurement contract (`docs/GROWTH.md`), requires your approval and architect review. (recommendation: yes; the idea is in `docs/ROADMAP.md`)
  - [ ] 10. **A lighter Android test and release process (the architect's five recommendations, 30.11.2026, `docs/ROADMAP.md` small items):** Pini: not clear to him, postpone if not critical. **Postponed (30.11.2026);** the manager brings it back after the first new-design store upload, with an example.


**M. Testing and release** (head of quality, `docs/QA.md`):
  - [x] 1. **(Pini, 2.12.2026: Miri, from the internal group "Gudi", iOS 26.)** ~~Which iPhone tests the builds from TestFlight~~ (model and system version)? Without it, rows 24 to 39 in the list cannot be marked before the App Store submission. (an iPhone that supports iOS 26, Pini's or a friend's who joins as an internal tester)
  - [ ] 2. **Who the testers in Gudauri in December are**, with which phones and when? (at least an Android with a barometer, an Android without a barometer and an iPhone)
  - [ ] 3. **Raw log export for testers, with written consent:** the conditions were set with the legal session and approved by the architect (31.10.2026): only in test builds, up to 15 testers aged 18 and over, the files with you until 31.3.2027 and not in the repo. Waiting for you: the consent wording, the line in the policy, and a check that training is off in your Claude account (`docs/handoff/2026-10-31-tester-log-consent/README.md`, `docs/QA.md`). Without it surf day cannot be calibrated from the field. (approve) **And how:** the export exists only in the test build on Android and in a separate build for testers on iPhone; the pipeline fails if it reaches the store build. iPhone testers join as internal users in your App Store Connect account, because for an external group Apple performs a review. **Do not send to Apple review a build marked for testers** (`docs/APPLE.md`).
  - [ ] 4. **On the trip (11 to 14.1.2027): one skier with two phones**, Android and iPhone, every day. Who? (yes)



**iPhone feedback ledger (3.12.2026): `docs/handoff/2026-12-03-ios-feedback/LEDGER.md` is the single place for everything Pini finds testing the iPhone app; write first, echo back, reconcile before every build.**

**P. Pini's feedback list, 27.11.2026 (from the phone test of the new build; one place, tick when done).** Rule: design items go to the canvas first and wait for Pini's look (CLAUDE.md rule 7); builds only after approval. Designer = `session_017QrNw77yiLRaYaGhuEMWEh`, content = `session_019k19PuDmyzecDEFv7DGcdx`.
  - [~] 27. **(Bug fixed 30.11.2026 by the manager, merged to `main`; Pini checked the food screen on his phone 30.11.2026: looks good; the movable mountain is with the designer)** **Food screen (Pini, 27.11.2026, screenshot):** the location and picture/live buttons, the "צד Kobi" tag and the top pill showed over the sheet (`bare` in `LiveMountain.kt` did not count the food screen; the top row had no gate; the screen's back button sat on the pill's countdown ring): both gates now include `foodOpen`. **Open (designer `session_017QrNw7bszwprAW5JxsvtLb`, brief `design/handoff/2026-11-30-redesign-food-map/BRIEF.md`):** Pini wants to move the mountain to see where the 25 food places are (today pins show only above the 396 dp sheet and the mountain cannot be panned). Canvas first, then a builder.
  - [~] 28. **(Designer, same brief)** **Create a meetup: easier to find? (Pini, 27.11.2026):** a menu tile, or already accessible enough? Today three entries: the station sheet "נפגשים כאן" (`LiveLifts.kt:225`), the group sheet's meetups tab (`LivePeople.kt`), the village pin (`LiveVillage.kt:229`); no menu tile. Boards with a recommendation; Pini decides.
  - [~] 30. **Film memory growth must be solved, in parallel, not blocking (Pini, 30.11.2026).** `redesign2` native heap grows about 93 MB per film and 150 MB when the day is drawn, never released (emulator; 0.1.1141 was fine on Pini's phone). First fix (`af9b2046`, CPU-side copies) did not lower it (run 46444065451: 237 to 516 MB over three films). Builder `session_017QrNw9i67E4aaqQb3XyT1b`, branch `claude/android-film-memory`, bisecting per film. **If the second table does not drop, propose Opus to Pini.** **(1.12.2026) DevOps diag: the same +90 MB per film is in the 0.1.1141 store code and with `swangle_indirect`; no call sites obtained (heapprofd and malloc debug gave none); emulator only, Pini's phone showed nothing. Opus proposed to Pini with the recommendation not now: first a measurement on a real phone (Android Studio Profiler, native allocations).** Done when growth per film is near zero.
  - [ ] 14. Before store upload (standing): QA re-run on `30bd7454` (DevOps), full `android-qa` and `ios.yml` on the same SHA, design reviewer go/no-go, Pini tests on a phone. The branch (`865ee175`, `a2d1d49f`, `30bd7454`) must be merged to `main` after `android` is green.

**Open questions (answered during the season, not now):**
- At what ridge wind does MTA close Kudebi and Sadzele? Learn from comparing the forecast to the actual status at the start of the season.
- What does the MTA page look like when the season is open, and is there JSON behind it.

**New fact from the document:** the group will stay in New Gudauri, right next to the lifts.

**Sync:** the features document in Claude Docs contains a line that is no longer accurate ("Stage 1 in Claude Code is finished. Stages 2 and 3 are in planning"). In practice stages 1 to 4 were done, and stage 3 was reduced. Update it there, or decide that the document is a historical snapshot.

- **Videos:** YouTube blocked the viewing pages, and therefore the proof is the title or the description snippet in the search results. Watch a few videos before trusting everything, and mark in `tools/videos-curated.json` what to remove. After editing: `python3 tools/build-videos.py`.
- **Runs without a video:** Sportuli 1 and 2, Sadzele 1 and 3, Firni 2, Khada, Zuma, Baby, Bombora. Some of them are found only in videos without a number (see candidates in `research/videos.md`). They can be added manually if Pini knows which run is shown.

- The share image `site/og.jpg` is created with the command `python3 design/round27/og.py --site` (round 27, decision 73: golden hour, the GUDAURI sign with a thin layer of snow and snow at the foot of the pole, without dates). When replacing it, bump the `?v=` in `og:image` in `site/index.html`, so that WhatsApp and Google read it again.
- When reaching the personalization stage: add a `Store` layer that replaces reading the files (see `docs/HANDOFF.md`, stage 3, and `docs/ROADMAP.md`).
- `vercel.json` is in `site/` and not in the root, because the Root Directory in Vercel is `site`.

## Log
- 3.12.2026: **אליאס: first playable prototype (private artifact https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy; hub, setup, rounds, cable climb, forehead mode, forfeit and trip board).** It still has the sunset clock; the session was asked for the three-clock-concept version in the games' new language.
- 3.12.2026: **Yaniv: first playable prototype in the new look (private artifact https://claude.ai/artifact/DgN528b6mzD4bVizDykZys; real rules, 1 to 5 lift bots, motion, effects, sound).** Design language `design/games-yaniv/DESIGN-LANGUAGE.md` on branch `claude/games-yaniv-design`; Pini was shown it in the session; canvas and handoff docs continue.
- 3.12.2026: **Pini told the Yaniv session (19:12Z): nothing from the old design language, and the games get their own new design language** (`design/games-yaniv/DESIGN-LANGUAGE.md`, shared with the explaining-game session); `COMMON.md` updated.
- 3.12.2026: **Manager: Pini named the explaining game `אליאס` (store name needs a legal check, it is a boxed game's mark) and rejected the sun as the clock.** The design session designs three different clock concepts with a switch in the prototype; briefs on `main` updated, Monday update added.
- 3.12.2026: **Manager: decision 95. Pini loved Yaniv with Assaf and wants the explaining game at the same standard: "perfect and spectacular", with motion, effects, full design and sound.** Two Fable 5.2 design sessions opened (Yaniv `session_017QrNw8xEPidKCxfVZXqM1L`; explaining game, hub and trip board `session_017QrNw6HNF7MApMtd2b4cE6`); briefs `docs/handoff/2026-12-03-games-evening-design/`; design only; architect told about stage 2 rooms.
- 3.12.2026: **Games round 3 done and merged (docs and mock only): `research/games-israeli.md`, mock `research/games-israeli-mock.html` (private artifact https://claude.ai/artifact/GfH1otcvYuMbdBjKshYo11).** Chosen: Yaniv (with Assaf), an explaining game under our own name (working name `תסביר`; never "Alias"), Eretz-Ir as a cheap third. Stage 1 = Yaniv against bots offline plus a scoreboard for real cards, and the explaining game on one passed phone (about 15 to 18 builder-days per platform); stage 2 = Yaniv rooms on Supabase realtime (architect and contract first, about 25 to 30 days). Five questions for Pini; trademarks and Yaniv rules from memory need a legal and rules check before the canvas. Session `session_017QrNw6onLVohMEUN9WuZgU` archived.
- 3.12.2026: **Manager: Pini rejected all the round 1 and 2 mock games and proposed a new direction: Israeli group games (Yaniv with Assaf, Alias), with the user experience as the main point.** The new-game ideas of rounds 1 and 2 stay in `research/` (Full Chair stays on the ideas list). Round 3 opened (Fable 5.2, high): choose two or three, compare implementations (own phones in a room, one phone, bots, real cards with an app), design the experience, a playable mock; brief `docs/handoff/2026-12-03-games-israeli-group/BRIEF.md`. The descent redesign (track 2) still waits for his answers.
- 3.12.2026: **Games track 2 done and merged (design only): new canvas "Gudi: משחקים" https://claude.ai/artifact/8ALs2VCjVg8fka18a2ECUE (28 boards, 20 phone screens, six questions for Pini) and a feel-only playable prototype https://claude.ai/artifact/CusPJ6pgmEEYPRmCdM5DiE.** One ski day on six real runs in six lights, one finger, the friends repeat every move; storm instead of avalanche, no hard fail. Docs: `docs/handoff/2026-12-03-games-redesign-descent/` (DESIGN.md, HANDOFF.md, about 20 to 27 builder days), source `design/games-redesign/`. Needs the architect before code; waiting for Pini. Session `session_017QrNw6u5ZqX1rnK3bngbC7` archived.
- 3.12.2026: **Games round 2 done and merged (docs and mock only): `research/games-ideas-2.md`, mock `research/games-ideas-2-mock.html` (private artifact https://claude.ai/artifact/GHAAc5XQmv7QL2QuL6YtXM).** 33 raw ideas, six pitches: No Two Alike (snow crystal), What Does It Say (Georgian signs as a cipher), The Road 1837, Tamada, Tomorrow, Cable. Recommends building the first two, The Road as a separate flagship decision; gates: a Georgian speaker, illustration (same gap as the companion character), maybe a round 3 for the evening pair. Session `session_017QrNw9QjaMgHajmRjU895i` archived.
- 3.12.2026: **Manager: Pini tried the games mock: he understood the direction, prefers "Full Chair" (kept on the ideas list, not chosen to build), and expected much more brilliance and content.** Round 1 narrowed to a safe mechanic because its brief said one mechanic buildable by mid-January. Round 2 opened (`session_017QrNw9QjaMgHajmRjU895i`, Fable 5.2, high): 25+ raw ideas, six pitches, a mock of the top one or two; brief `docs/handoff/2026-12-03-games-new-game-round2/BRIEF.md`.
- 3.12.2026: **Manager: Pini did not follow the game ideas, so a small playable mock of both was built (`research/games-new-mock.html`, published as a private artifact https://claude.ai/artifact/Tuy2PgQwDZvcGqoTa7LBti).** Rough sketch only (five-run schematic mountain, ten-chair round), not the design and not the real map; no app or site code. Pini decides the five questions after trying it.
- 3.12.2026: **Games track 1 done and merged (docs only): `research/games-new.md`.** Recommends "The Whole Mountain" (`כל ההר`): four 90 s ski days on the painted mountain, a fork choice with one thumb, all 28 runs to light; reserve "Full Chair" (`כיסא מלא`). Five questions for Pini; a playable prototype is proposed before the final canvas; the architect is needed before code. Session `session_017QrNw6KDNKyVbmQBrHdkCN` archived.
- 3.12.2026: **Decision 94 (Pini): the games start now in two parallel tracks, on the strongest model.** (1) research and concept for a new game, (2) a full redesign of the friends' descent on its own new canvas; Fable 5.2, high effort; canvas first, no code before his approval. Item 23 of Part D moves from "after the upload" to "started, design only". Briefs in `docs/handoff/2026-12-03-games-*`.
- 3.12.2026: **Manager: Pini closed the weekly-usage-limit item (A.5): not relevant.** Marked closed in "Open now"; not to be raised again.
- 3.12.2026: **Manager: Android release 3 merged to `main` (`d914e4a5`; branch run green on `d35a786`: android, unit tests, iOS).** In: Back closes the run card and the season sheet (I-3), the pre-season sheet ring and tiles (I-13, three new keys), the hidden `is_internal` long press in the new About screen. The store file builds from `main`; Pini uploads it after the design reviewer's on-device check of the season sheet, the full `android-qa` on the final SHA and his phone test.
- 3.12.2026: **Manager: correction. Android `0.1.1213` is already live in Google Play (Pini told the manager; the manager had wrongly said it was still in review).** The wait-for-Google condition for the Android release 3 upload is dropped; what remains before Pini uploads is the design reviewer's on-device check of the season sheet, the full `android-qa` on the final SHA, and his phone test.
- 3.12.2026: **Manager: Android release 3 integration branch `claude/android-release3` (`d35a786e`).** The internal-switch branch failed CI (a missing `detectTapGestures` import; fixed by the manager in `c3f0f8b2`); `claude/android-back-exit`, `claude/android-season-sheet` and it merged, one conflict in `LiveSeason.kt` resolved keeping both the BackHandler and the ring/tiles. Waiting for CI before the merge to `main`.
- 3.12.2026: **Manager: Pini looked at the pre-season sheet boards (IX1 to IX4) again and chose to keep the ring head as approved (I-13); no design change, builds on both platforms stay as they are.**
- 3.12.2026: **Manager: Android builder opened for the hidden `is_internal` switch in the new About screen (`session_017QrNwAKdGza6Vo9nZ5BAYi`), Pini's request.** Branch only; the manager will bundle it with `claude/android-back-exit` (I-3) and `claude/android-season-sheet` (I-13) as one Android release. `main` equals the store code `0.1.1213` today (no Android change since).
- 3.12.2026: **Manager: Sentry read after Pini re-signed in.** Android 5 unresolved issues, all test or emulator noise (1 to 3 events), iPhone and web 0; no session data, so no crash-free rate; the iPhone has no crash reporting until 1.2.0. Added to `REPORT.md`. Found: the hidden `is_internal` long press is missing in the new Android About screen (`redesign/LivePeople.kt`), present only in the old `home/Soon.kt`; offered a small fix to Pini.
- 3.12.2026: **Manager: usage readout done and merged (partial).** PostHog `real_events`: 107 real users (web 54, Android 29, iPhone 24), 14 active on 2+ days, flat weekly users (6 to 12 per platform); lift status and run card most used; day recording 7 starts, 3 stops. **Sentry not read** (no tool in the session; the manager's Sentry connection was refused, needs Pini's sign-in). Report `docs/handoff/2026-12-03-usage-readout/REPORT.md`; session `session_017QrNw6mRwxovucT2zkvN16` archived.
- 3.12.2026: **Manager: usage-readout session opened (`session_017QrNw6mRwxovucT2zkvN16`, Sonnet, medium), Pini's request.** Read only on PostHog (`real_events`) and Sentry; anonymous aggregates; brief and deliverable in `docs/handoff/2026-12-03-usage-readout/`; the manager merges and relays to Pini.
- 3.12.2026: **Manager: iPhone 1.2.0 submission prepared and the fixes track opened.** Paste package, step page, corrected reviewer notes (account deletion path, "Example", one settings switch), new-shell store shots (run 47079901343, sent unreviewed at Pini's request), simulator app by DevOps (run 47079628318), feedback ledger and the intake session `session_017QrNw8mQWfB26HS1F2HSfK`, new canvas for new work (decision of Pini). Monday item added; STATUS area rows registered.
- 3.12.2026: **Designer: new canvas boards showed no mountain** (pictures are assets of the old canvas, ids do not resolve on the new one): 16 pictures copied in, `canvas2/assets.json` + `tools/canvas2_assets.py` remap; IX1 to IX4 republished (version 4).
- 3.12.2026: **Designer: I-13 approved by Pini (boards IX00 to IX4); builder handoff `design/handoff/2026-12-03-trip-pass-sheet/README.md`** (iPhone content-sized floating sheet, Android ring and tiles, states, 3 new keys with he/en/ru/ka, accessibility). The intake session starts the builders.
- 3.12.2026: **Architect: no objection to the pre-season sheet I-13 on both apps.** Condition: the ring and the two tiles reuse the shared rules and fixtures (`season-countdown.json`, `skipass-calc.json`), the flight days come only from the trip saved on the phone, no per-platform price logic. No code changed.
- 3.12.2026: **Designer: new design canvas for new work (Pini): https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, repo `design/redesign/canvas2/`;** the old canvas stays as the archive. I-13 (pre-season sheet, boards IX00 to IX4, page `ixfb`) moved there and waits for Pini; I-1 dropped (ROADMAP item). Tools now write to `canvas2/` by default.
- 3.12.2026: **DevOps: new manual workflow `ios-simulator-app.yml` (Release app for the iOS Simulator as a zip artifact for Pini's own Mac, 7 days, no signing, no secrets, no gate or release change); row in `docs/OPERATIONS.md`. Run 47079628318 green: artifact `gudi-simulator` (29 MB, 7 days), version 1.2.0, arm64 and x86_64, needs an iOS 17.0 or newer simulator runtime.**
- 3.12.2026: **Pini checked the `/app` share preview in WhatsApp: fine.** The share preview work (image, description, title) is closed; ordered item 28 done. Nothing else open on it.
- 2.12.2026: **Share preview title says app (Pini):** Hebrew title of `/app` `Gudi: אפליקציית הסקי של גודאורי` and the line under the name; Hebrew only, `i18n/strings.json` (`applink.title`, `applink.sub`), `site/app.html`, the og:title test. Branch `claude/share-title-app` (24 checks green on `08e8f408`), merged to `main` as `b955decb` (`[skip ci]`); live since manual deployment `dpl_2gCiUQ1PpT4Fae6Kj9AhGyTJjr2t`, tags checked. Pini tests with `/app?s=w5`.
- 2.12.2026: **Share preview description: Pini's own trimmed wording is live** (230 characters; a comma added after `רכבלים` and the hyphen in `תלת-ממד`). 13 checks green on `fb9f9b3f`, then manual production deployment `dpl_mkzPEPvXbYKShWP2TFYC4bj9ifQm`, live tags checked. Pini tests with `/app?s=w4`; if WhatsApp still cuts it, drop `פרטי מסלולים,`.
- 2.12.2026: **Share preview description trimmed and live** (Pini's phone showed six lines and cut `ויש אפילו ...`, 8 characters over): 247 to 227 characters, structure and ending kept (`site/app.html`, 3 tags). All 8 branch-run checks green on `d7e219fe`, then manual production deployment `dpl_2ae4PouyMMCd5p5j1dv5iMbmSiBz`; live tags checked. Pini shares `/app?s=w2` (WhatsApp caches by URL).
- 2.12.2026: **Architect: no objection to manual Vercel deploys (decision 93), two release conditions:** the live site must be deployed before any store upload or submission that depends on a site file (Kobi picture `rev`, `site/data` the apps download, the privacy page), and now: deploy `main` before the iPhone 1.2.0 submission so `/privacy` carries the approved crash-report change. No code changed.
- 2.12.2026: **Share preview of `/app` is live** (manual deployment `dpl_DXKKiGas3LWY9G4nPgFj1QuWMLEn`, `main` `03797ff8`, READY; the rate limit had cleared for API deployments). Checked live: og and twitter tags with Pini's description, `og-app.jpg?v=1` as `image/jpeg`. The planned 22:30Z retry is cancelled.
- 2.12.2026: **Decision 93 (Pini): the site is deployed by hand only.** `git.deploymentEnabled: false` in `site/vercel.json` (pushed as `03797ff8`, no deployment created); I deploy `main` to production only when Pini asks (`create_deployment`, procedure in `docs/OPERATIONS.md`). CLAUDE.md rule 6 and the Vercel paragraph changed; DevOps's `claude/vercel-ignore-docs` is dropped. Architect told.
- 2.12.2026: **Share preview of `/app` merged to `main` (c4955c6a, branch run green on 7c3258c: four modes, unit tests, language and string gates; `[skip ci]` on the merge so no Android store file or iOS run starts). Vercel did NOT deploy it: status `Deployment rate limited, retry in 24 hours`; the live page still has the old tags. Cause: every push to `main` deploys, `[skip ci]` does not stop Vercel (many docs and draft pushes today). No more pushes to `main` except what the retry needs; Pini does not share the link until the live check passes.**
- 2.12.2026: **Share preview of `/app` implemented on branch `claude/share-preview-r38` (+ `preview/share-preview-r38`): `site/og-app.jpg` (Pini's approved `og-d6.jpg`, 170 KB), `site/app.html` og and twitter tags with his description and the alt text, the image and seven abilities on the page (new `applink.f_*` keys, four languages, ru/ka unchecked), app-link test 16/16 green locally (phone-light, desktop-light).**
  `site/og.jpg` and the home page untouched; the manager merges to `main` after the preview check.
- 2.12.2026: **Share preview round 6: `design/round41/shots/og-d6.jpg` (day only, Pini's choice): three picture-mode phones (meetup-flag mountain, run card, my days) and a large brand block (icon, Gudi, the line, the games sentence, the iPhone/Android pill); sent to the manager to forward to Pini. After his yes: `site/og-app.jpg` and `site/app.html`.**
- 2.12.2026: **Pini chose the day version of the share image and added "ויש אפילו משחקים." to the end of the description; he asked why four phones and where the name, icon and a short sentence are. Round 6 rules in the BRIEF: day only, three phones, a big brand block with the icon, Gudi, the line and one short sentence.**
- 2.12.2026: **Share preview round 5: `design/round41/shots/og-n5.jpg` (night) and `og-d5.jpg` (day): three phones side by side over the live mountain, one special thing each (my days with the summary in the middle, the menu with the group tile, a run card with slope and videos), icon, Gudi, one line and the iPhone/Android pill on one row; the manager's three fixes applied, sent to the manager to forward to Pini.**
- 2.12.2026: **Pini (share image): every phone must show a special thing of the app (ski day with its summary, group and meetup points, run details with videos), and maybe mention the games. Round 5 rules in the BRIEF; the games list screen is still in the old design (colored signs on a post), so games go into the text unless a clean game-play screen exists.**
- 2.12.2026: **Pini approved the share-preview description in his own wording (kept `מצב הרכבלים`; only a comma and a hyphen added), recorded in the BRIEF. Round 4 images (`og-n.jpg` night, `og-d4.jpg` day: live mountain background, three real new-shell phones, icon, Gudi, one line) sent to Pini; waiting for his choice of image, the icon yes/no, and the iPhone store screenshots decision.**
- 2.12.2026: **Share preview round 4 draft: `design/round41/shots/og-n.jpg` (night) and `og-d4.jpg` (day): the live mountain full-bleed, one big phone with a real new-shell screen and two phones behind (run card, recording), the app icon, Gudi, one line and a "לאייפון ולאנדרואיד" pill; screens and layout sent to the manager for a check first, not to Pini.**