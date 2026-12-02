# Work status

**This document is mandatory for everyone working in the repo: read it before starting, and update it before finishing.**
The full rules are in `CLAUDE.md`, in the section "Mandatory for everyone working in the repo".

Last updated: 30.11.2026 (decision 91: the order of the next big tasks, Android bug fixes first, the promo video last; the weekly usage limit lifted; earlier 2.11.2026: round 21 on the site, route name by name, Gudauri data fixes; earlier 30.10.2026: decision 76: speed measurement and ski tracking; decision 75: the short link to the app, `/app`; decision 72: round 26, the Google Play sign; decision 71: iOS starts now, in the cloud; Apple: the guide to the account and the App Store, `docs/APPLE.md`; decision 69: round 24, like the official map, approved; decision 68: prototype of several ski resorts, Sölden on the site; decision 67: the map is not on the home screen; decision 66: infrastructure is a DevOps person; decision 65: round 20 approved; decision 64: no source/certainty in the panel; decision 63: no panorama; decision 62: round 18 approved; decision 61: vision for every ski resort; decision 60: store page and the "קבוצה" sign unchanged)

## Who is working on what now

**Mandatory (decision 45):** before starting work on an area, check here. Area taken: do not enter, send a message to the session that holds it. Area free: register the session and push to the main branch before starting. When done, return it to "free". The full rules are in `CLAUDE.md`, rule 11.

| Area | Folders | Who is working now | Session id | On what |
|---|---|---|---|---|
| Site | `site/`, `tests/`, the site's `tools/build-*` free (last session: `session_017QrNw9uUUH47AzK3jXibqU`) ; the feasibility session (buildings) only in `buildings3d.js` and `buildings.json` | `session_017QrNwACAZiKEHHSCgbVj19` (buildings) | (2.11.2026) Round 21 on the site merged, including the open end (`open`). The buildings in 3D behind `?b3d=1` (decision 77), in `site/js/buildings3d.js` and `site/data/buildings.json` only: the western cluster, roads and signs |
| Android | `app/android/` | the sub-area rows below hold the taken parts (food map, pre-store fixes); anything else is free: register a row before starting | | Finished Android areas (UX pass, redesign parts, share, Kobi, run card, my days) are merged and their rows are in `docs/STATUS-ARCHIVE.md` |
| Server | `server/` | the server session (Sonnet) | `session_014ke3f3CtfjLp4WS92ScS6L` | (2.11.2026) the MTA page parser and the matching table were written (`mta_status.ts`, off, not connected to `fetch_status`) in a separate session, branch `claude/mta-status-parser`, id `session_017QrNw7v1AacjP6x3vM7dbp`, which returns the row to "server" on merge. (1.11.2026) preparation for lift status for December (S-20); after it preparation for an encrypted daily backup (R-1), **off and without deployment**. `/api/weather` is running; `/api/status` waits for December. Actions on the live server only with Pini's approval |
| iOS: finished parts (I1b, I2a-1, I2a-2, I2b, I3 sessions 2 to 5, I4, I4b, I5, I5b, I6, I8, I8b, I8c, I9, stage fixes, batch 2 fixes, rules R1 and R2) | see the iOS plan | all free, all merged to `main` | | Their rows and open items were moved to `docs/handoff/2026-11-30-ios-parity/PLAN.md`, section "Finished parts (moved from STATUS, 1.12.2026)". Register a new row here before starting any new iOS part |
| iOS: I3g (rest of the shell and ski-day screens) | `app/ios/Gudi/App/AppModel.swift`, `GudiApp.swift`, `Gudi/Shell/`, `Gudi/DayRec/` (entry wiring), `app/ios/qa/shots/shell.txt` | free (merged to `main` 1.12.2026; builder `session_017QrNw8u2ehQpk98b6QnpCj`) | | Not built, for later sessions: compass hint, shelf opening flight, run-done why-line, ru closed-card shot (R4) |
| iOS: I3h (leftovers of the shell and ski-day screens) | `app/ios/Gudi/App/AppModel.swift`, `GudiApp.swift`, `Gudi/Shell/`, `Gudi/DayRec/` (entry wiring), small additions in `Gudi/Stage/`, `Map3D/`, `app/ios/qa/shots/shell.txt`, `runs.txt` | free (merged to `main` 2.12.2026; builder `session_017QrNw8nJpzPisGeCJY68CV`) | | Not built, for later sessions: compass hint (no Android source or string), live-model raise, shelf button-to-panel flight (A-121) |
| iOS: I7 (food screen with a movable mountain, places, "+ meetup") | `app/ios/Gudi/Food/`, additive `framePoints` in `app/ios/Gudi/Stage/`, `app/ios/qa/shots/food.txt`, GudiCore rules | free (merged to `main` 2.12.2026; builder `session_017QrNw8YLhDzdfCwbsE8WVz`) | | Not built, for later sessions: painted village picture (village tab frames on the live model; 16 pins overlap), where-am-I distance sort and frame-me-with-nearest, north-up call (compass tap is a no-op), group tile line "n friends, no meetup yet", card zoom looks tight; no device or VoiceOver check |
| iOS: I10 (accessibility and languages pass) | `app/ios/Gudi/` all except `Gudi/Food/`, `app/ios/qa/` (inert audit hook), `app/ios/qa/shots/i10.txt`, `a11y.txt` | free (merged to `main` 2.12.2026; builder `session_017QrNw6DLtaCEayySFo7qJU`) | | Not built, for later sessions: VoiceOver on the device, XCUITest audit (DevOps, architect-approved; the in-app hook goes away once it works), `Gudi/Food/` labels, AX2 run-done primary button peeks under the dock at rest |
| iOS: I7b (food leftovers) | `app/ios/Gudi/Food/`, `app/ios/qa/shots/food.txt`, GudiCore food rules, the food entry in `ShellView.swift` | free (merged to `main` 2.12.2026; builder `session_017QrNwARV1KF1M777CEsvrf`) | | Not built, for later sessions: ticket office and parking pins, shadows on the village layer, where-am-I shot (no QA location), device check |
| iOS: I7c (village pins fit, batch 10 V1) | `app/ios/Gudi/Food/`, `app/ios/qa/shots/food.txt`, GudiCore food rules | free (merged to `main` 2.12.2026; builder `session_017QrNwANCpDW4yWemV9h5YV`) | | Not built, for later sessions: ticket office and parking pins, painted-village shadows, device check; the village buildings still crop at the right edge (pins fit) |
| iOS: I10b (run-done card AX2: button row above the dock) | `app/ios/Gudi/DayRec/DayLiveScreens.swift` (`RunDoneCard`), `Gudi/Shell/ShellView.swift` run-done case, `app/ios/qa/shots/i10.txt` | free (merged to `main` 2.12.2026; builder `session_017QrNw642oDU7EcPZTufdQ1`) | | Not built, for later sessions: nothing from batch 11; AX3 pill wraps to four lines in ru (nit, ROADMAP) |
| iOS: I11b (Sentry crash reports for iPhone, privacy files) | `app/ios/Gudi/App/CrashReporting.swift`, `Gudi/PrivacyInfo.xcprivacy`, `project.yml` package entry, GudiCore `CrashScrub`, `docs/PRIVACY.md`, `docs/APPLE.md` 5.3/5.10, `docs/GROWTH.md` | free (merged to `main` 2.12.2026; builder `session_017QrNw8miNbh8k7D8LQpjFk`, archived) | | sentry-cocoa 9.35.0 pinned; DSN is empty so reports are off until Pini sends the `gudi-ios` DSN (manager sets `SENTRY_DSN` in `project.yml`); DevOps adds the dSYM upload and copies `Package.resolved` into the generated workspace |
| iOS: I11a (retire the plain/dayrec split, delete superseded old screens) | `app/ios/project.yml`, `Gudi/` (flag and DAYREC removal), `app/ios/qa/shots/*.txt` | free (merged to `main` 2.12.2026; builder `session_017QrNwA9626SBKgadb8qqd1`) | | Done: one project at 1.2.0, shell always on, only `HomeView.swift` deleted (`docs/handoff/2026-12-02-ios-i11a/DELETE-LIST.md`). Not built: a shot of meetup swipe-delete; `Home/*` is mostly dead code until the redraws of Hero, Pass, TripPass and SeasonBoard land; the first Release archive must be checked for the DEBUG-only paths listed in the log |
| iOS: I3 (mountain-first shell) | `app/ios/Gudi/App/AppModel.swift`, `GudiApp.swift`, `Gudi/Shell/`, `app/ios/qa/shots/shell.txt` | free (session 1 merged to `main` 30.11.2026 as `e9619951`, behind the DEBUG `ShellFlag`; last session `session_017QrNw77TCtYJfuhtFdARx5`) | | Left for later sessions: compass and mode hint (after I2b), food/days tiles (I7/I8), Dynamic Island (I8), weather icon code, real-fix where-am-I test, hint glide, VoiceOver order. `AppModel`/`GudiApp` are now open to I4 to I8 builders: register a row first |
| iOS | `app/ios/` | the redesign parts have their own rows; otherwise free (last session: `session_017QrNwAJnvVxSqGXRzSwcUn`, the font specimen, done; its branch `claude/ios-fontlab` is never merged) | | The ski day is complete in `main` behind `#if DAYREC` and the `variant=dayrec` build only (the 1.0.x build is unchanged); nothing goes to Apple without Pini. **Big task 1 (decision 91): the full iPhone design with parity to every Android decision**, parts per `docs/handoff/2026-11-30-ios-parity/PLAN.md`; then the App Store upload |
| Canvas | `design/`, the canvas | free | | |
| Canvas: redesign | `design/redesign/` and a separate canvas (https://claude.ai/artifact/8NrAKy97KWRj3JWcxx41yQ) | the designer is working (`session_017QrNwAPwyrY12TRdaupPSb`): **the completion round approved in full (23.11.2026, decision 88);** the "המפה" page in the canvas (version 31): what was drawn and what remains, the navigation map, and eight open decisions with a recommendation; **parts 4 to 8 (on the mountain, what was described in words, the edges, languages and platforms, for everyone and on every screen) are in the canvas and handed over, and all approved (Pini, 23.11.2026); marked so in the canvas (version 43);** **only the games remain for the end (R11, R12, U12, U13 and the games from the inside), when Pini asks;** now (24.11.2026): only design of new and complex things; the design reviews of the implementer's builds moved to the design reviewer (`design/redesign/REVIEW.md`) | | |
| Design reviewer (Opus 5.5) | design review checks of the implementer's builds, read only | the design reviewer (new decision, 24.11.2026) | `session_017QrNw7nFaumJ4hZW4rcMnk` | one review per part, per the boards and handoffs; parts 1 and 2 approved, parts 3 and 4 on the way. The designer (Fable 5.2) only designs new and complex things |
| Apple: account and App Store | `docs/APPLE.md` | the account-guidance session | `session_01AjoD5yuhiyvk3kHGBuQVt1` | **Version 1.0 of iOS was released (6.11.2026); version 1.1 (ski day) was released to the public per Pini (30.11.2026; not checked in App Store Connect).** Every Apple action is Pini's gate. Next: the iPhone redesign (decision 91; plan `docs/handoff/2026-11-30-ios-parity/PLAN.md`), then the 1.2.0 release with Sentry for iOS, and sign in with Apple on the site |
| Android: release 2 candidate (leftovers and download size) | `app/android/` fix-forward only if Pini's phone test finds something, `docs/handoff/2026-12-01-android-release2/` | free (builder archived 1.12.2026) | | (1.12.2026) **Merged to `main`; store file now `0.1.1212` (`31437186`, with the shelf fixes and the shelf tags; 0.1.1206 was replaced), reviewer GO; waiting for Pini's phone test and upload.** Do not push code or non-`[skip ci]` commits to `main` Android paths meanwhile (a build replaces the store file)
| Android: shelf fixes (dotted lit runs, tap behind the shelf) | `app/android/` only `redesign/PictureStage.kt` (`drawFocus`), `LiveMountain.kt` (`onPreTap`, `MountainPick`), `app/android/qa/run.sh` shelf steps | free (merged to `main` 1.12.2026; builder `session_017QrNwAVf2YYkXYCgr8Rpxi`, archived) | | (1.12.2026) Brief `docs/handoff/2026-12-01-android-shelf-fixes/BRIEF.md`; branch run `android` 46710481037 and `android-qa` `redesign` 46711734775 (shelf steps) green; the merge builds the next store file |
| Android: shelf tags (tag on its run, tags under the shelf cards) | `app/android/` only `redesign/LiveShelf.kt` (`RunTag`, `RankDiscs`), `LiveMountain.kt` (the shelf's tag calls and their order), `app/android/qa/run.sh` shelf steps | free (merged to `main` 2.12.2026; builder `session_017QrNwAbvZTc91Zyd1vimbA`) | | (2.12.2026) Brief `docs/handoff/2026-12-02-android-shelf-tags/BRIEF.md`; branch runs `android` 46776123948 and `android-qa redesign` 46782313787 green on `bc6824d5`; reviewer GO (`design/redesign/review-android-shelf-tags.md`); the merge builds the next store file |
| Android: film memory (leak hunt) | `app/android/` only the film (flight over the run) and day-on-the-mountain scenes under `redesign/`, no Stage or ring shader change; branch `claude/android-film-memory` | Sonnet builder | `session_017QrNw9i67E4aaqQb3XyT1b` | (30.11.2026) Brief `docs/handoff/2026-11-30-film-memory/BRIEF.md`: native heap grows 80-105 MB per film and is not given back (DevOps run 46439723502). Branch only, merge to main when green and reviewed (the manager merges); architect: root-cause before the next store upload |
| Peak data contract (drawing details) | `tools/build-peak.py`, `site/data/peak.json` | free (merged to `main` 30.11.2026; last session `session_017QrNw7Eb694a6MRzZJcSTU`) | | (30.11.2026) 569 KB / 179 KB gzip, no `rev` changed; Android moves off `peak-poc.json` in its next Android part, then the POC file is deleted |
| Android: store screenshots of the new design | `app/android/qa/run.sh` `store()` | free (merged to `main` 30.11.2026, `3c4c1e0b`; last session: `session_017QrNw7QGFGrMhGfGXdRuuW`) | | (30.11.2026) Eight clean 1080x1920 shots for the Play page; Pini uploaded them. Re-run `store` on any branch run to refresh |
| Android: pre-store layout fixes (30.11.2026) | `app/android/` only the top pill (`redesign/TopPill*.kt`, the pill block in `LiveMountain.kt`), `DayList.kt`, `MyDaysRules.kt`, the day screen top bar (`DayMountain.kt`), `DayShare.kt`/`StoryVideo.kt` only if the video check finds a bug; branch `claude/android-prestore-fixes` | the pre-store fix builder (Sonnet): X1-X5 merged (`2cb16770`); **X6 (day top bar date hidden by the sample tag) merged to `main` as `77bb3e66` (branch run 1127 green)**; **X7 (the real cause: the no-descent end sheet `EmptyEnd` draws its own top row over the day bar) fixed by the manager (`173cc77f`, one condition in `DayMountain.kt`) and merged with the DevOps QA scripts as `cb719f18` (tree-equal to the tested `155e2d19`); store file 0.1.1141 published 30.11.2026 14:26Z; architect waiver `0deb22a4` for redesign2 (see the log)** | free | Brief `docs/handoff/2026-11-30-prestore-fixes/BRIEF.md`: the design reviewer's four blockers X1 to X4 (`design/redesign/review-release-2.md`); no strings, no `qa/run.sh`; not merged until `android` is green |
| Pre-store QA (30.11.2026) | `docs/handoff/2026-11-30-prestore-qa/`, `.github/workflows/android-qa.yml` and `app/android/qa/run.sh` only for the fixes the triage needs | free (done 30.11.2026; last session: the pre-store DevOps session) | | RESULT.md there; test-side fixes on `claude/prestore-r3`, the qa retry (`claude/prestore-qaretry`) waits for Pini's upload |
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
- [ ] 23. **Redesign the games.** A special session; Pini decides first whether it is worth doing with Fable (decision 87 limits Fable to building missing screens). After 22.
- [ ] 24. **The promo video** Pini asked for: a spectacular marketing video for Israelis flying to ski in Gudauri, showing what the app can do cleverly and its advantages, made with Fable. **Last in the queue**, so it includes all the final designs. Idea recorded in `docs/ROADMAP.md`.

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

- [ ] 5. **The account's weekly usage limit** (30.11.2026): it was reached on 27.11 at 14:26 UTC and every session stopped until 30.11 at 08:00 UTC; at last week's pace it will be reached again mid-week (it resets Mondays 08:00 UTC). If more credit can be added, it prevents another stop; the big tasks of Part D (iPhone design above all) are heavy. Decision: Pini.

**B. Actions only Pini can do**
- [~] 4. Apple: the three signing files are backed up and the Mac was cleaned (31.10.2026). **Remaining:** remove the Apple ID from Xcode when there is battery (`docs/APPLE.md`, 4.2 e). **Pini (2.11.2026): leaves it for now.**
- [ ] 5. **After there are screens for the surf day:** the foreground service declaration in Google Play, with a video (`docs/PLAY.md`, section 5; the text and script are ready).
- [ ] 7. **To make sure it was done (from 21.10.2026, for iPhone):** a `gudi-ios` project in Sentry with IP address storage prevention; an iOS client in the Google console, and its identifier in supabase (without it the Google button is hidden on iPhone).
  - **(2.12.2026, I11b ready) Needed from Pini for the Sentry part of the iPhone release:** create the `gudi-ios` project with IP storage prevention and send the DSN (`docs/APPLE.md` 5.10 d); ~~approve the policy change in `docs/PRIVACY.md`~~ **approved by Pini 2.12.2026** (four languages, the sentence "iPhone app does not send crash reports yet" is removed, branch `claude/ios-i11b`); still needed: the DSN, and at submission the App Privacy label tick (Crash Data; App Functionality and Analytics; not linked; not tracking).
- [ ] 9. Read keys for PostHog and Sentry, so the team can read live data; and a check on the device of screen recording in the games in Android (`docs/handoff/2026-10-06-observability-ci/README.md`).
- [ ] 10. **Tests on the phone:** an invitation to a second phone and "אני על אותה טיסה" with a friend; the games in Android (feel, sound, vibration and performance); the sounds and vibration of the flight card.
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
  - [ ] 3. Delete 21 merged branches on GitHub (the list is in "פתוח עכשיו", "הצעה לפיני: ניקוי ענפים")
  - [ ] 4. Delete from PostHog and Sentry URLs with invite codes that were sent before the fix of 4.10.2026 (yes)
  - [ ] 5. The site address before distribution: stay with the Vercel address or move to a domain, because a link that has already been distributed is hard to replace (`docs/GROWTH.md`; decision 28: a domain only if the app succeeds)
  - [ ] 6. **Two old recommendations of the architect** (`docs/ARCHITECTURE.md`, M-3 and M-4): a written contract for the data the apps read from the site (only adding fields, the address stays), and an app version number that doesn't reset. (approve; in practice we already work accordingly, for example with the new cable speed field)
  - [ ] 7. **An open invitation shows the members' names** to whoever holds the code, and they are hidden only when admin approval is required (`docs/ARCHITECTURE.md`, T-4). Always hide? (leave: "אני כבר בקבוצה" needs the list, and the risk is low)
  - [ ] 8. **A dedicated support address** instead of `pinisagent@gmail.com`, which appears in the policy, in the stores and on the support page (`docs/ROADMAP.md`). (leave until there is a domain)
  - [ ] 9. **Measuring open time from the field (`first_frame_ms` in `app_open`, without identifying details)** to improve the cold open based on real data and not on the emulator; a change to the measurement contract (`docs/GROWTH.md`), requires your approval and architect review. (recommendation: yes; the idea is in `docs/ROADMAP.md`)
  - [ ] 10. **A lighter Android test and release process (the architect's five recommendations, 30.11.2026, `docs/ROADMAP.md` small items):** Pini: not clear to him, postpone if not critical. **Postponed (30.11.2026);** the manager brings it back after the first new-design store upload, with an example.


**M. Testing and release** (head of quality, `docs/QA.md`):
  - [ ] 1. **Which iPhone tests the builds from TestFlight** (model and system version)? Without it, rows 24 to 39 in the list cannot be marked before the App Store submission. (an iPhone that supports iOS 26, Pini's or a friend's who joins as an internal tester)
  - [ ] 2. **Who the testers in Gudauri in December are**, with which phones and when? (at least an Android with a barometer, an Android without a barometer and an iPhone)
  - [ ] 3. **Raw log export for testers, with written consent:** the conditions were set with the legal session and approved by the architect (31.10.2026): only in test builds, up to 15 testers aged 18 and over, the files with you until 31.3.2027 and not in the repo. Waiting for you: the consent wording, the line in the policy, and a check that training is off in your Claude account (`docs/handoff/2026-10-31-tester-log-consent/README.md`, `docs/QA.md`). Without it surf day cannot be calibrated from the field. (approve) **And how:** the export exists only in the test build on Android and in a separate build for testers on iPhone; the pipeline fails if it reaches the store build. iPhone testers join as internal users in your App Store Connect account, because for an external group Apple performs a review. **Do not send to Apple review a build marked for testers** (`docs/APPLE.md`).
  - [ ] 4. **On the trip (11 to 14.1.2027): one skier with two phones**, Android and iPhone, every day. Who? (yes)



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
- 2.12.2026: **Manager: DevOps release dry run (`ios-release.yml` `archive_only`, run 46822249677, main `e88a360e`) is green end to end: signing, archive, plist gates (both location keys, 1.2.0, no tester export, no test bundle), nothing uploaded. DEBUG-only paths: 21 `#if DEBUG` blocks in 12 files compile out; the Release shell, hints and live clock are not verified by CI (needs TestFlight or a Release simulator shot run). I11b (Sentry for iPhone, policy approved by Pini) merged into `main` through a merged-result branch run; `SENTRY_DSN` stays empty (reports off) until Pini sends the `gudi-ios` DSN.**
- 2.12.2026: **Pini sent the last uploaded iPhone build: TestFlight "1.1 (62)"; the internal group "Gudi" already has 2 testers.** The next release build number must be above 62 (DevOps checks `github.run_number`, adds a base only if it is not). Still needed from Pini: the Sentry DSN and which tester has an iPhone with iOS 26.
- 2.12.2026: **Pini approved the privacy policy change for iPhone crash reports (the sentence "iPhone app does not send crash reports yet" removed in he, en, ru, ka; `docs/PRIVACY.md` lines 36, 131, 226, 321, `site/privacy.html` rebuilt on branch `claude/ios-i11b`).** The branch merges to `main` after DevOps's release dry run on the exact head `e88a360e` is done (no pushes to `main` meanwhile); the DSN is still needed from Pini, and the App Privacy label tick is his at submission.
- 2.12.2026: **Manager: iPhone accessibility audit by XCUITest (DevOps, branch `claude/ios-a11y-uitest`, manual run 46812839286 `shots=i10` green on `33a96a0b`) merged to `main`: report only, manual job, `GudiUITests` never in an archive (`check-ios-no-tests.sh` gate), no new package, the inert in-app `QAAudit` hook and `a11y-collect.sh` removed (architect condition c). It scans 20 screens of the new design (he/en, day/night) with 10 to 86 elements each, so nothing is "not measured": about 76 small targets (under 44 pt) and 5 unlabeled, report in `ios-screenshots/a11y-uitest.txt`. I10 now counts 0.5 of 1 (audit real; the findings, `Gudi/Food/` labels and a VoiceOver check on the device are open): 16.775 of 19 units = 88%.**
- 2.12.2026: **Design reviewer: iPhone batch 14, I11a (`design/redesign/review-ios-batch14.md`, run 46811240133): GO.** All must-not-lose items present (Sign in with Apple and Google, meetup delete icon, join link, invite code and WhatsApp, account sign-out and delete). **Manager: the plain cream above the group sheet in `people-meetups`, `people-members` and `people-flights` is the QA harness (`PeopleQAScreen` draws its own snow background; not changed by I11a), not a lost DEBUG path.** No code changed.
- 2.12.2026: **Design reviewer: iPhone batch 14, I11a (`design/redesign/review-ios-batch14.md`, run 46811240133): GO.** Must-not-lose items present (Sign in with Apple, meetup delete, join link, invite, account delete), dock and people screens as before. Check: the group sheet shots show no mountain behind them (compare with a pre-I11a shot). No code changed.
- 2.12.2026: **Manager: iPhone I11a merged to `main` (manual runs 46807783683 `shots=shell,runs` on `e5186cc` and 46811240133 `shots=shell,people` on `6c315eb` green; shots seen: the shell with the dock, the sign-in sheet with Apple and Google, the meetups list with the delete icon, the join screen). One build now: `project-dayrec.yml` and the `variant` input are gone, version 1.2.0, `ios-release.yml` is still manual only. DevOps: first real check is an `archive_only` run on `main`; the first Release build also runs the shell for the first time without the DEBUG paths (QARoute, hints, live clock). iPhone stays 86%; I11 release steps left: Sentry merge after Pini, build number, store assets, full QA on one SHA, TestFlight.**
- 2.12.2026: **Architect: iPhone Crash Data label purposes are App Functionality and Analytics, as the Android form (I11 row corrected).** No code changed.
- 2.12.2026: **Manager: iPhone I11b (Sentry crash reports) built on `claude/ios-i11b` (head `6472f4e`, run 46807361833 green: compile, GudiCore `CrashScrubTests`, gates); code read by me: PII, screenshot, view hierarchy, tracing, network breadcrumbs and session tracking off, DSN empty means off, simulator, QA and tests silent, events and breadcrumbs scrubbed. Not merged: waits for Pini (policy text, DSN) and the architect's confirmation of the label purposes (App Functionality only, or also Analytics as the Android form).** I11a (retire the split) started.
- 2.12.2026: **iOS I11a (Sonnet), branch `claude/ios-i11a`: one project (`project.yml` 1.2.0, Live Activity, background location), shell always on, `DAYREC` conditions removed; only `HomeView.swift` deleted (`DELETE-LIST.md`).**
  Part 1 manual run 46807783683 `shots=shell,runs` green on `e5186cc`; DEBUG-only paths in the report.
- 2.12.2026: **DevOps: I11 workflow edits on branch `claude/ios-i11a` (not on `main`): `variant` input and `project-dayrec.yml` steps removed from `ios.yml` and `ios-release.yml`, `check-ios-variant.sh` is one release check (both location keys, version above 1.1), `check-ios-store-binary.sh` keeps only the no-tester-export check, the Live Activity profile is always required in `ios-release.yml`.** Waits for the I11a builder's manual `ios.yml` run.
- 2.12.2026: **Design reviewer: iPhone batch 13, I10b (`design/redesign/review-ios-batch13.md`, run 46804887154): GO, AX1 closed.** Run-done buttons sit above the dock at en AX2 and ru AX3, content scrolls between the pill and the buttons; normal size unchanged. No code changed.
- 2.12.2026: **Manager: iPhone I10b merged to `main` (manual run 46804887154 `shots=i10` green on `a167bc18`; shots seen: run-done at AX2 en and AX3 ru with the three buttons pinned above the dock, normal size unchanged). Reviewer batch 11 AX1 closed in code; iPhone stays 86%. I11a (retire the plain/dayrec split) can start; I11b (Sentry) already running on its branch.**
- 2.12.2026: **iOS I11b (Sonnet), branch `claude/ios-i11b` (merged to `main` 2.12.2026): `CrashReporting.swift` (sentry-cocoa 9.35.0, DSN from Info.plist, off when empty, nothing from simulator/QA/tests, switch closes it), `CrashScrub` in GudiCore + tests, `Crash Data` in the privacy manifest, the "iPhone does not send crash reports yet" sentence removed in four languages.**
  Policy lines are Pini's to approve; compile (run 46807361833) and Linux tests green.
- 2.12.2026: **Manager: iPhone I11 (release) plan approved by the architect with conditions (log above). Briefs written and two builders registered: I11a (retire the plain/dayrec split, delete only audit-superseded screens; starts after I10b merges) and I11b (Sentry for iPhone, branch only until Pini approves the policy text); DevOps does workflows, gates, version/build number, dSYM and store shots. Live Activity id, profile and seventh secret were verified done on 13.11.2026 (APPLE.md), so no ask to Pini.** Pini-only steps are in `docs/handoff/2026-12-02-ios-i11/PLAN.md` item 7.
- 2.12.2026: **Architect: iOS I11 release plan approved with conditions.** Delete only superseded old screens (games and the "must not be lost" list stay, checked by shots); Sentry pinned with PII, screenshots, replay and tracing off and breadcrumbs scrubbed, privacy files changed together; TestFlight only from CI, manual and phased release by Pini; Live Activity items verified before asking Pini. No code changed.
- 2.12.2026: **DevOps: I11 (iPhone release) plan written for the manager and the architect, `docs/handoff/2026-12-02-ios-i11/PLAN.md` (one build, gates, 1.2.0, Sentry for iPhone with privacy changes, store assets, full QA on one SHA, Pini steps). No workflow changed.** Docs only.
- 2.12.2026: **Design reviewer: iPhone batch 12, I7c (`design/redesign/review-ios-batch12.md`, run 46802694759): GO.** V1 fixed (all village pins on screen above the sheet), compass turns north up, where-am-I reorders nearest first. Nits: the village frame hugs the right edge (centre with about 24 pt margin), no location dot in the sort-after shot (QA has no location). No code changed.
- 2.12.2026: **Manager: iPhone I7c merged to `main` (manual run 46802694759 `shots=food` green on `85342791`; shots seen: all 16 village pins in view in he day and en night, compass pair turned then north-up, where-am-I sort pair). Buildings of the painted village still crop at the right edge; design reviewer asked for batch 12. iPhone stays 16.275 of 19 units = 86%.** Left: I10b (AX2 run-done button row), I11 (release), leftovers inside parts.
- 2.12.2026: **iOS I10b (Sonnet), branch `claude/ios-i10b`: run-done card at large text pins its three buttons above the dock and scrolls only the content (AX1); normal size unchanged.**
- 2.12.2026: **Design reviewer: iPhone batch 11 (I10, `design/redesign/review-ios-batch11.md`): L1 and L2 fixed, GO; AX1 at AX2 the run-done primary button sits half behind the dock (not acceptable): pin the button row above the dock. Manager: I10 merged; small builder I10b (`session_017QrNw642oDU7EcPZTufdQ1`) on AX1.**
- 2.12.2026: **Design reviewer: iPhone batch 11, I10 final (`design/redesign/review-ios-batch11.md`, run 46800834976): L1 and L2 fixed (ru and ka wrap, same size as en), ru re-shots fine, run-done head below the pill. One small fix AX1: at AX2 "Another descent" sits half behind the dock at rest; pin the button row above the dock and scroll only the content.** No code changed.
- 2.12.2026: **Manager: iPhone I10 merged to `main` (manual run 46800834976 `shots=i10` green on `3aac108a`; shots seen: ka and ru shell and shelf lines wrap without "...", ru closed strip head whole, AX2 run-done head under the pill (its primary button peeks under the dock at rest, scrolls); the merge with I7b auto-merged `ShellView.swift`, so a merged-result run follows). I10 stays 0 in the percent (architect: until the audit reports real elements): 16.275 of 19 units = 86%.** Left: I11 (release), I7c (village pins), leftovers inside parts. Design reviewer asked for batch 11.
- 2.12.2026: **iOS I7c (Sonnet), branch `claude/ios-i7c`: village pins fit (V1): the picture centres on the pins and `FoodMap.relax` spreads them inside the window under the buttons and above the peek sheet (Android's +34 right shift ran them off the edge); QA pairs for compass (`turn`, `north`) and where-am-I (`you`, DEBUG only).**
  Awaiting the manual `ios.yml` run `shots=food`.
- 2.12.2026: **Design reviewer: iPhone batch 10 (I7b, `design/redesign/review-ios-batch10.md`): FD1, FD2, live mountain at AX2, group tile line and the village tab GO; NO-GO on V1 (the village shows only 7 of the 16 pins and the buildings run off the right edge); compass tap and where-am-I sort need a before/after pair. Manager: I7b was already merged; fix goes to a small builder I7c (`session_017QrNwANCpDW4yWemV9h5YV`).**
- 2.12.2026: **Design reviewer: iPhone batch 10, I7b (`design/redesign/review-ios-batch10.md`, run 46800249745): FD1, FD2, live mountain tab, group tile line and the village tab without mirroring are fixed; NO-GO on V1: only 7 of the 16 village pins are on screen (frame off-centre or stacked pins).** Compass tap and where-am-I sort not verifiable from stills. No code changed.
- 2.12.2026: **Manager: iPhone I7b merged to `main` (manual run 46800249745 `shots=food` green on `d6048837`; shots seen: peek lit as day, painted village with pins spread, village card, mountain card with a station and a run in view); iPhone implementation 16.275 of 19 units = 86%** (I7 credited 0.9 of 1; I10 is still 0 until the audit reports real elements). Live-model light in the shots now follows the day/night flag (day 12:00, night 22:00), real devices follow the clock. Left: I10 final run, I11 (release), leftovers inside parts. Design reviewer asked for batch 10.
- 2.12.2026: **Architect: iOS XCUITest accessibility audit (DevOps) approved with conditions.** Manual job only, report-only, never in a release archive, no new package; the I10 in-app hook is removed once it works; making it a failing gate is a separate review. No code changed.
- 2.12.2026: **Manager: Mac queue decision: no fan-out for now. DevOps numbers for the night (41 ios.yml runs): queue wait median 0.1 min, worst 10.1, 0 cancelled-never-started; manual app job median 16.3 min (day before 21.0), push job median 3.6. Proposal kept in `docs/handoff/2026-12-02-ios-fanout/PROPOSAL.md`. The I10 audit hook (inert, report-only) was approved by the architect with three conditions (zero scanned elements print "not measured"; DevOps builds the XCUITest audit; I10 does not count toward the percent until it reports real elements).**
- 2.12.2026: **Design reviewer: iPhone batch 9, I10 (`design/redesign/review-ios-batch9.md`, run 46798450952): NO-GO on two string-fit fixes: L1 the top pill's weather and lift lines end in "..." in ru and ka at normal size, L2 the run card's highlight line is cut in ru and ka.** RTL, AX3, ridge in four languages and the batch 7 nits are fine; `i10-shell-ru` is blank (re-shoot). No code changed.
- 2.12.2026: **Architect: iPhone I10 report-only a11y hook may merge as inert** (DEBUG-only `QAAudit`, `|| true` per shot). Conditions: a run that scans 0 elements prints "not measured", never "clean"; DevOps owns the XCUITest-based audit as a follow-up, and I10 is not counted done until it reports real elements. No code changed.
- 2.12.2026: **Manager: Design reviewer batch 8 (I7 food, `design/redesign/review-ios-batch8.md`): GO on the structure, two fixes FD1 (the mountain is lit as night in the day shots) and FD2 (card zoom too tight) sent to the I7b builder with the open items; I10 and I7b run in parallel, I10 skips `Gudi/Food/`.**
- 2.12.2026: **iOS I10 (Sonnet), branch `claude/ios-i10`: top pill read the century as the hour (moon by day, no fresh-snow line) fixed; run-done card scrolls at AX2; picture names stay under the pill; DEBUG audit `QAAudit` + `qa/a11y-collect.sh` (ios.yml shots step, small `-qaAudit` edit for DevOps to review); list `i10.txt`.**
  Run 46798450952 (`i10`) green, shots seen (pill over Bidara at AX3, run-done at AX2). The in-app audit scans 0 elements (SwiftUI nodes are not exposed without the AX runtime): needs an XCUITest target (project.yml, DevOps). **The audit is inert until DevOps adds that target: a screen with 0 elements prints "not measured"; I10 does not count toward the percent until the audit reports real elements.** Not done: device VoiceOver, `Gudi/Food/`, he/ru/ka shots not all viewed.
- 2.12.2026: **Manager: iPhone builders started: I10 (accessibility and languages pass, `session_017QrNw6DLtaCEayySFo7qJU`, brief `docs/handoff/2026-12-02-ios-i10/BRIEF.md`) and I7b (food leftovers, `session_017QrNwARV1KF1M777CEsvrf`, brief `docs/handoff/2026-12-02-ios-i7b/BRIEF.md`); I10 skips `Gudi/Food/` until I7b merges. Compass hint has no Android source (nothing to port) and the shelf button-to-panel flight (A-121) was never built on Android either: both stay in PLAN as optional, not blocking I11. Next: I11 (release) after both merge.**
- 2.12.2026: **Design reviewer: iPhone batch 8, I7 food screen (`design/redesign/review-ios-batch8.md`): GO on structure (peek and half, tabs 9/16, card, menu tile, "+ Meetup" pill, ru, AX2), two fixes: FD1 the day shots light the mountain as night (likely the real clock, not the app's day moment), FD2 the card zoom is too tight.** Known opens (village picture, sort, north up, group tile line) before release. No code changed.
- 2.12.2026: **Manager: iPhone I7 merged to `main` (manual run 46787225194 `variant=dayrec shots=food` green on `a79c0a8d`; shots seen: peek, village, card, menu pill with the food tile and the "+ meetup" pill); iPhone implementation 16.125 of 19 units = 85%** (I7 credited 0.75 of 1: painted village picture, where-am-I sort, north-up and the group tile line are open). Left: I10 (accessibility and languages), I11 (release), the open leftovers inside parts. Design reviewer asked for batch 8.
- 2.12.2026: **iOS I7b (Sonnet), branch `claude/ios-i7b`: painted village tab (7 pictures packed, pins spread, `FoodMap.spread`), where-am-I distance sort + frame me with the 3 nearest, compass tap goes home (and `LiveStage.northDeg` now works), group tile "n friends, no meetup yet", card zoom floor 800 m.**
  FD1: the live clock is pinned by the shot day/night flag (noon or 22:00), FD2: the card keeps the nearest station in view.
  Village layer is vector (roads, buildings, runs, wires), no shadows. Not built: ticket office and parking pins; no device check. Run 46797439671 green on `caac13f`.
- 2.12.2026: **Manager: Android store file `0.1.1212` published (main `31437186`, `android` run 46787635440 green, `ski-store.aab` 16,283,229 bytes; preview apk 0.1.1212 too). It replaces 0.1.1206 and carries the shelf tags fix (tag on its own run, tags and discs under the cards, selected disc on top); waiting for Pini's phone test and upload. Monday item closed.**
- 2.12.2026: **Manager: Android shelf tags merged to `main` (branch runs `android` 46776123948 and `android-qa redesign` 46782313787 green on `bc6824d5`; the first qa run failed only on the known slow-load step 'redesign layer back'; reviewer GO with T1 fixed: selected disc on top, no overlap at shared stations; shots seen: Tatra 1 pill on the leftmost long run, discs 1 and 5 separate). The merge builds the next store file; Pini told after the build.**
- 2.12.2026: **Design reviewer: Android shelf tags (`1a5ec6a5`, run 46769956234): GO (`design/redesign/review-android-shelf-tags.md`).** Tag pill on its own run (Tatra 1, Tatra 2, Baby), lines and discs cut under the shelf cards. Small fix T1: disc 5 covers disc 1 at a shared start; draw the selected disc on top and push touching discs apart. No code changed.
- 2.12.2026: **Manager: Android shelf tags builder done on `claude/android-shelf-tags` (head `8be988ac`; `android` 46762775852 and `android-qa redesign` 46763738017 green): the pill is centred on its run's middle point, tags and discs draw under the cards. Shots 45 and 49 seen (Baby tag on its run, disc half under the card). Not yet seen with Tatra 1 as the middle card (Pini's case); builder asked for that shot before the merge.**
- 2.12.2026: **Design reviewer: iPhone batch 7 (`design/redesign/review-ios-batch7.md`): I3h GO (RD1 buttons, sample numbers line, ru closed badge, top pill parity, stage raise). Four non-blocking nits (moon icon by day, AX2 run-done under the island, AX2 pill over a label, ru pill shot) are in ROADMAP small items for I10.**
- 1.12.2026: **Design reviewer: iPhone batch 7 (`design/redesign/review-ios-batch7.md`): GO.** RD1 fixed (filled "Another descent" with the dot, outlined secondaries, why-line, AX2 wraps), sample numbers line, ru closed badge (R4), top pill, stage raised under sheets. Nits: a moon icon for "clear" by day, AX2 card covers the pill, no ru pill shot. No code changed.
- 1.12.2026: **iOS I7 (Sonnet), branch `claude/ios-i7`: food rules and village split (16/9, shared fixture `food.json`), `framePoints` on the live stage, `FoodLayer`, food tile and "+ meetup" pill in the menu.**
  Wired into the shell (food tile, pill, `shell:food`); manual run 46787225194 `shots=food` green on `a79c0a8d`, 7 shots seen (peek, half en night, card, village, ru, ax2, menu pill). Open: painted village, where-am-I sort, north-up, group line; no device check.
- 2.12.2026: **Manager: iPhone I3h merged to `main` (manual run 46762559282 `shots=shell,runs` green on `6940527c`; shots seen: run-done buttons per RD1, the top pill spans the width at AX2, the sample row has its numbers line). Left on iPhone: compass hint (needs a spec: no Android source), shelf button-to-panel flight (A-121), live-model raise, I7 wiring and shots, I10, I11. Design reviewer asked for batch 7; I7 builder told to wire `ShellView`.**
- 1.12.2026: **DevOps: iOS Mac runner measurement (queue wait median 0.1 min, p90 5.1, worst 10.1; manual run median 21 min is the cost; macos-15 starts in 3 s but has Xcode only to 26.3, our pin is 26.6; 38 of 81 SHAs had both a push and a manual run), in `docs/OPERATIONS.md`; fan-out proposal for the architect in `docs/handoff/2026-12-02-ios-fanout/PROPOSAL.md`. `ios.yml` unchanged; docs only.** Pini decides on 2.12 from the night's run times.
- 2.12.2026: **DevOps: iOS Mac measurement (24 h, 133 app jobs): queue wait median 0.1 min, p90 5.1, worst 10.1; the cost is run length (manual median 21 min, push median 4); 22 app jobs cancelled, 16 never started; macos-15 starts at once but has Xcode 26.3 at most (we pin 26.6); 38 of 81 SHAs ran both a push and a manual run. Proposal: fan-out to 3 parallel shot jobs (21 to about 13 min). No `ios.yml` change tonight; decide in the morning (Pini: see if it is still a bottleneck).**
- 2.12.2026: **iOS I7 (Sonnet), branch `claude/ios-i7`: food rules (fixture `food.json`, 16 village / 9 mountain), `framePoints` on the live stage, food screen layer, menu food tile and "+ meetup" pill; GudiCore and the Mac compile are green.** Not wired: `ShellView` (held by I3h; steps in `WIRING.md`), so no shots yet; painted village picture, where-am-I sort and north-up call open; pins redraw per frame (architect wanted motion only).
- 2.12.2026: **Manager: Pini asked to speed up the iOS Mac bottleneck for free. Repo is public, so standard macOS runners cost nothing; the limit is GitHub's pool and 5 concurrent macOS jobs. DevOps asked to measure queue waits, test macos-15 for the compile-only job, and propose build-once-then-parallel shot files (architect review before any `ios.yml` change). Self-hosted Mac stays unbought.**
- 2.12.2026: **Manager: Pini circled the tag in a second screenshot ("Tatra 1" lies on Tatra 2's line). Spec changed for the shelf tags builder: the pill is centred on its run's middle point (not dot-on-line with the name beside it).**
- 2.12.2026: **Android shelf tags (Sonnet), branch `claude/android-shelf-tags`: the shelf tag pill is centred on the run's middle point (`RunTag onLine`), and tags and rank discs are drawn before the shelf so the cards cover them; new QA shot `redesign-shelf-long-next`.**
  Awaiting `android` and `android-qa redesign`; not merged.
- 2.12.2026: **Manager: Pini's phone (00:37): on the shelf every run name tag sits beside its run (`RunTag side = 44`), so "Tatra 1" reads as the next run; plus the reviewer's tags-over-the-cards. One builder for both (`claude/android-shelf-tags`, brief `docs/handoff/2026-12-02-android-shelf-tags/BRIEF.md`); the merge replaces store file 0.1.1206. Pini's wording read as the approval of the tag on its run (rule 7); the reviewer checks the shots.**
- 1.12.2026: **Manager: Pini: no action on the Apple Mac pool queue ("we are already near the end"). The one-week measurement reminder of 7.12 (policy C) was deleted; nothing else changes. Queue waits stay as they are.**
- 1.12.2026: **Manager: correction: iPhone I7 (food screen) is NOT waiting for Pini; he accepted the food boards on 30.11.2026 (decision 91 addenda 2 and 3) and the Android version is merged. The PLAN row said otherwise (stale). I7 builder started, brief `docs/handoff/2026-12-01-ios-i7/BRIEF.md`.**
- 1.12.2026: **Manager: Pini compared the iPhone top pill with Android: the parts are centred with wide margins instead of spanning the pill. Cause: `TopPillView.swift` has natural-width parts inside `maxWidth: .infinity`; Android gives the lifts part `weight(1f)`. Sent to the I3h builder (after RD1), with he and en shots.**
- 1.12.2026: **Design reviewer: iPhone batch 6 (`design/redesign/review-ios-batch6.md`): F1, S1 and the no-descent end GO (nit: sample row lacks the numbers line); run-done card NO-GO RD1 (the three buttons are bare text; match Android: filled accent "Another descent" with the record dot, outlined Film and Share, 52 pt, wrap at AX2).** RD1 and the nit went to the I3h builder first, with he-day and AX2 shots.
- 1.12.2026: **Design reviewer: iPhone batch 6 (`design/redesign/review-ios-batch6.md`): F1 and S1 fixed (GO), no-descent end GO, run-done card NO-GO on RD1 (its three buttons have no weight: Android has a filled 52 dp "Another descent" with the record dot and two outlined secondaries).** No code changed.
- 1.12.2026: **iOS I3h (Sonnet), branch `claude/ios-i3h`: picture stage raises the mountain 120 pt under the shelf and station sheets (A-176, `StageGeo.raised` + test); run-done why-line wired (`lastAutoReason`); ru all-closed shelf shot; batch 6: RD1 run-done buttons, sample numbers line, top pill spans the width. Manual run 46762559282 `shell,runs` green on `6940527`.**
  Not built: compass hint (no Android source or string; the mode hint exists), live-model raise (`Lens`/`Moves` need the shift), shelf button-to-panel flight (A-121); no device check.
- 1.12.2026: **Manager: iPhone I3g merged to `main` (manual run 46723855421 `shots=shell` green on `70c8e32c`; shots seen: the film shows the 76 pt strip and the dot (F1 fixed), the no-descent end (not saved, back to the mountain), the run-done card with saved note and three buttons). Percent corrected, see `PLAN.md`: the earlier 95% counted leftover work above the part sizes; with the fixed formula it is 15.25 of 19 = 80%; I7 (food), I10 (accessibility) and I11 (release) are not started.** Design reviewer asked for batch 6.
- 1.12.2026: **Manager: Android store file `0.1.1206` published (main `cfd59539`, `android` run 46718995923 green, `ski-store.aab` 16,281,254 bytes; preview apk 0.1.1206 too). It replaces 0.1.1202 and carries the shelf fixes; waiting for Pini's phone test and upload. Monday item closed.**
- 1.12.2026: **Design reviewer: Android shelf fixes GO (`design/redesign/review-android-shelf-fixes.md`): lit runs solid, a tap with the shelf open selects nothing; double-tap zoom accepted. One small fix to ROADMAP: mountain tags and lines draw over the shelf cards (clip at the shelf top).**
- 1.12.2026: **Design reviewer: Android shelf fixes (`cfd59539`, run 46711734775): GO (`design/redesign/review-android-shelf-fixes.md`).** Lit runs solid with a case, a tap with the shelf open selects nothing. One small fix: mountain tags and lines draw over the shelf cards. No code changed.
- 1.12.2026: **Manager: Android shelf fixes merged to `main` (branch run `android` 46710481037 green; `android-qa` `redesign` 46711734775 shelf steps green, the Kobi-sign step is the known load flake); shots 47 and 48 seen: lit runs solid with a case, a swallowed tap leaves the lit group as it was (a double tap still zooms, as a pinch does). The merge builds the next store file; Pini waits for it instead of 0.1.1202. Design reviewer asked to look at the two shots.**
- 1.12.2026: **Android shelf fixes (Sonnet), branch `claude/android-shelf-fixes`: lit runs drawn in two passes (all cases, then all cores), and a modal sheet now swallows taps in `onPreTap` before the stage picks or frames; QA step uses real `adb input tap` and a `redesign-shelf-long` shot.**
  Awaiting `android` and `android-qa redesign` runs; not merged.
- 1.12.2026: **Manager: Pini's phone test of release 2 (19:56) found two Android bugs: the lit runs on the shelf look like dots (`PictureStage.drawFocus` draws case and core interleaved) and a tap on a run with the shelf open still selects it (the stage picks before the ignored callback; the QA step called the callback directly). Builder started, brief `docs/handoff/2026-12-01-android-shelf-fixes/BRIEF.md`; the merge replaces store file 0.1.1202, so Pini should wait for it.**
- 1.12.2026: **iOS I3g (Sonnet) done on `claude/ios-i3g` (head `70c8e32`; manual run 46723855421 `shots=shell` green, earlier `shell,runs` 46709257956): F1/S1 fixed, run-done buttons never cut and the map buttons give way to the day end.** Row "iOS: I3g" is free once the manager merges. Not built: compass hint, shelf opening flight, run-done why-line, ru closed-card shot.
- 1.12.2026: **iOS I3g (Sonnet): review fixes F1 and S1: the shell film shots now open the card riding, so the 76 pt strip replaces the card (the real tap path already did); the shelf chip row scrolls the saved choice into view; shelf shots renamed `diff`.**
- 1.12.2026: **iOS I3g (Sonnet), branch `claude/ios-i3g`: no-descent end with the P.23 save rule (`ShellDayEnd`, `KeepRules`), run-done card after a one-descent measurement (auto stop now in the recorder), "meet here" on the station sheet, tap on the Kobi line.**
  Not built: compass hint (no Android source or string), shelf opening flight (no spec; no stub), run-done "why stopped" line; no device check.
- 1.12.2026: **Design reviewer: iPhone batch 5 (`design/redesign/review-ios-batch5.md`): film over a run NO-GO on F1 (the full run card stays open during the film; show only the 76 pt flight strip), shelf without by-lift GO with S1 (the selected sun chip is half off the left edge).** Dot fix confirmed. Both fixes went to the I3g builder first; nits: shot names say `lift`, ru closed badge (R4) not shot.
- 1.12.2026: **Design reviewer: iPhone batch 5 (`design/redesign/review-ios-batch5.md`).** Film over a run NO-GO (F1: the full run card stays open during the film instead of the flight strip; dot fix confirmed); shelf without by-lift GO with one fix (S1: selected sun chip half off the edge). No code changed.
- 1.12.2026: **Manager: iPhone I3g builder started (`session_017QrNw8u2ehQpk98b6QnpCj`, brief `docs/handoff/2026-12-01-ios-i3g/BRIEF.md`): run-done card, no-descent end and save rule, meetup entry from the station sheet, compass hint, Kobi line tap, shelf opening flight. Design reviewer asked for iPhone batch 5 (I3f, film dot, shelf).**
- 1.12.2026: **DevOps: `redesign` re-run on `7dff50c1` (run 46700217964): Kobi-sign step green (first red was load timing), 71 shots present; one end check left ("no flushed in the log after 20s", the Sentry flush marker; emulator up, no FATAL).** Net: nothing in release 2 points at a regression; redesign5 vanishing emulator reproduced on the 0.1.1141 tree. Branches for Pini's cleanup: `claude/ci-release2-shots`, `claude/ci-r5-control`, `claude/ci-film-memdiag*`. Release-2 builder archived.
- 1.12.2026: **DevOps: redesign5 (share video) control run on the 0.1.1141 tree (`cb719f18`, run 46700212383) is red with the same signature (video made, then the emulator goes offline), so the vanishing emulator is runner-side and not new in release 2; no OOM evidence.** Release 2 (store file `0.1.1202`) is ready for Pini's phone test and upload; a `redesign` re-run for the Kobi-sign step (46700217964) is the last open item. Keep `[skip ci]` on docs pushes to `main` so the store file is not rebuilt.
- 1.12.2026: **Design reviewer: Android release 2 GO on store file `0.1.1202` (`2cca4d7f`; run 46692403049): A1 fixed, sun header once he/en, video rows, large-text phone shelf readable.** Open before Pini uploads: redesign5 (share video) red three times with the emulator vanishing after the video is saved (DevOps control run on the 0.1.1141 commit and a `redesign` re-run for the Kobi-sign step are running); large-text top-pill nits go to ROADMAP.
- 1.12.2026: **Design reviewer: Android release 2 final (run 46692403049, store 0.1.1202): GO (`design/redesign/review-android-release2.md`).** A1 fixed (selected chip in view), sun header once in he/en, new video rows and the large-text shelf fine. Pre-existing for the next release: at large text the top pill overlaps a peak name and its lift-status line spills below it. No code changed.
- 1.12.2026: **Manager: Android chip-scroll fix (reviewer A1: the selected shelf chip was off the edge on the phone) merged to `main` (`android` run green on `01b0ead9`, unit test `ChipScrollTest`); the new merge sha is the release 2 candidate, the store file `0.1.1197` is replaced by the next build; DevOps runs the shelf shots (sun he/en, large text phone, video rows) and redesign5 on it, then reviewer GO.**
- 1.12.2026: **Manager: iPhone shelf without the by-lift chip merged to `main` (decision 92; manual run 46683375655 `shots=runs` green on `c60db5b2`, shelf shots seen: selected chip "לפי קושי" at the right edge, order easy, long, open, snow, sun, normal and AX2); main iOS push run 46675910128 green on the re-run (attempt 2). iPhone implementation stays 18.0 of 19 units = 95%.** Shot file names still say `lift` (cosmetic).
- 1.12.2026: **Design reviewer: Android release 2 partial (`design/redesign/review-android-release2.md`, run 46676032000): NO-GO on one fix.** A1: on the phone the selected chip "לפי קושי" is scrolled off the right edge. Chip order, the shelf modal (no pick behind), the food screen and the share card are fine; sun header, large-text phone shelf and video rows wait for shots. No code changed.
- 1.12.2026: **Manager: Monday board updated (once today): new items "Android release 2 (0.1.1197)" and "iPhone design parity 95%", update on the 0.1.1141 item. Android release 2: store file 0.1.1197 built from `7554edcb` (aab 16,280,493 bytes, no size gain claimed); DevOps full android-qa 23 of 24 green (redesign5 share video re-run 46687025461); reviewer and release notes (five bullets) in progress. Main iOS push run 46675910128 was cancelled with no steps (Mac pool queue): re-run once.**
- 1.12.2026: **iOS shelf (Sonnet), branch `claude/ios-shelf-no-lift`: the "by lift" chip is gone (decision 92): `ShelfSort.chips` and `initial(id)`, the chip row draws `chips`, fallbacks go to by difficulty, one GudiCore test on the shared fixture.** Chip order easy, long, open, snow, sun (sun last, Pini). Manual run 46683375655 `shots=runs` green on the final head.
- 1.12.2026: **Manager: Pini decided to remove the "by lift" shelf chip (decision 92); the sun chip stays for now. Shared fixture got the additive keys `chips` and `initial` (first-open default becomes by difficulty). Android part goes to the release-2 builder, iPhone to a small builder; brief `docs/handoff/2026-12-01-shelf-no-lift/BRIEF.md`.**
- 1.12.2026: **Manager: Android release 2 branch merged to `main` (branch runs `android` 46669376936 and `android-qa core,redesign` 46669374213 green on `695d3ef8`); store file builds from `main`; next DevOps pre-store QA on the merge sha (with the shots not yet seen: sun header, video rows, large text), reviewer go/no-go, then Pini tests and uploads.**
- 1.12.2026: **DevOps: `ios.yml` App tests step first stops and removes the app the last screenshot left running, and prints a test.log progress line every 5 minutes (three manual runs on `claude/ios-filmdot` hung there to the 20 min cap); merged to `main`.** Suspected cause, not proven: the busy app. No gate changed.
- 1.12.2026: **Manager: iPhone film dot fixed and merged to `main`: the dot was drawn 59 pt too low (its view did not ignore the safe area); manual run 46662743303 `shots=shell` (four film shots: he, en, ru; dot seen above the card in 20% and 70%); iPhone implementation 18.0 of 19 units = 95%** (+0.25). The step "App tests, system-boundary handlers" hung to its 20 min cap on the branch (three runs, not the debug code; passes in about 4 min on `main` push runs): DevOps asked to look; merged anyway per decision 91 addendum 5, control run on `main` (manual 46674835227, `shots=shell`) follows; the merge commit carried `[skip ci]`, so no push run exists.
- 1.12.2026: **Android builder: release 2 branch `claude/android-release2`: sun/open strip head said once (`Shelf.groupTitleLeads`, fixture `shelf.json` `titleLeads`), a11y labels from `app.runs_button` and `app.run_profile_a11y`, video rows 96x54, `DebugProbesKt.bin` excluded from packaging.**
  Also: shelf modal (no run pick behind it), no by-lift chip (order easy, long, open, snow, sun); `peak-poc.json` is still read (`PeakData.load`), so it stays.
- 1.12.2026: **Manager: Pini decided to remove the "by lift" shelf chip (decision 92); the sun chip stays for now. Shared fixture got the additive keys `chips` and `initial` (first-open default becomes by difficulty); Pini then asked for the sun chip to go last: order easy, long, open, snow, sun. Android part goes to the release-2 builder, iPhone to a small builder; brief `docs/handoff/2026-12-01-shelf-no-lift/BRIEF.md`.**
- 1.12.2026: **Manager: Pini says the shelf chips "by lift" (not very informative) and "in the sun now" (not sure) may not be needed; recorded in ROADMAP small items with a recommendation (remove it, default becomes "by difficulty"); waits for Pini's decision (rule 7).**
- 01.12.2026: **Content: Google Play "What's new" draft for Android release 2** in `docs/handoff/2026-12-01-android-release2/RELEASE-NOTES.md` (four languages, under 500 characters; to confirm against the final build list). Docs only.
- 1.12.2026: **Manager: Google released 0.1.1141 to everyone (Pini); Pini wants the next Android version with all the fixes. Main already has the food screen with the movable mountain, the "+ meetup" pill and the unnamed-lift fix (not in 0.1.1141). Builder started for release 2 (`claude/android-release2`, brief `docs/handoff/2026-12-01-android-release2/BRIEF.md`): sun chip header, a11y labels, video rows, download-size items.** Then: DevOps pre-store QA on the candidate sha, design reviewer go/no-go, release notes from content, Pini tests and uploads.
- 1.12.2026: **iOS film dot fix-forward (Sonnet), branch `claude/ios-filmdot`: the film ran all along; the dot was drawn 59 pt too low (its view did not ignore the safe area, the stage does) and hid behind the run card; fixed, plus a second QA film shot at 70 percent.**
  Awaiting the final `shots=shell` run; the App tests step hung on the branch with debug code, see the report.
- 1.12.2026: **DevOps: `ios.yml` uploads the screenshot artifact even when the App tests step fails or times out (`!cancelled()`); the job still ends red; merged to `main`.**
- 1.12.2026: **Manager: iPhone I3f merged to `main` (manual runs 46604604423 `shell,stage,live` and 46604608757 `runs,dayrec3` green on `0a48897`, then `shell,stage,live` 46613869419 green on the final code `ded4faa`; the later commits touch only `ShellFilm.swift` and `ShellView.swift`); iPhone implementation 17.75 of 19 units = 93%** (+0.5: entry views, live day numbers, film stage calls built, the film itself unverified). **Known defect: the blue film dot is missing in the `shell-film` QA shot in three runs; fix-forward builder started.** Left: the film dot, run-done card, no-descent end, compass hint, Kobi line tap, meetup entry, I10, I11, I7.
- 1.12.2026: **iOS I3 session 6 (Sonnet), branch `claude/ios-i3f`: the film over a run (live camera along the line, finger scrub/stop, dot), shelf and station sheets fly back, day entry routes (ridge, story, records), `DayRecorder.numbers` and the live sheets over the mountain.**
  Not done: run-done card, no-descent end, compass hint, Kobi line tap, meetup entry; no device or 30 fps check; QA state for the live sheets.
- 1.12.2026: **DevOps: `ios.yml` app job `timeout-minutes` 40 to 60 (run 46598591056, five shot files, used the whole 40 min and ended cancelled with every step green); merged to `main`.** No gate changed; the screenshot step keeps its own 30 min cap.
- 1.12.2026: **Manager: iPhone I3f built (`claude/ios-i3f`, head `0a48897`): film over a run, day entry views, recorder day numbers; the five-file manual run 46598591056 passed every step but hit the 40 min job timeout (shown cancelled), so the builder re-runs it as two runs (`shell,stage,live` and `runs,dayrec3`); DevOps asked to raise the job timeout to 60.** The blue dot is not visible in the film shot: the builder checks it before the merge.
- 1.12.2026: **Manager: iPhone batch 4 fixes merged to `main` (manual run 46597499688 `variant=dayrec shots=runs,dayrec3` green on `c1a3614`): C1 conditions tiles wrap at AX2, ridge badge and stop-warning at AX2 fixed; iPhone implementation stays 17.25 of 19 units = 91%.** Open: a ru closed-card shot with a closed card first (R4 still not seen), device and VoiceOver.
- 1.12.2026: **iOS batch 4 fixes (Sonnet), branch `claude/ios-b4fixes`: conditions tiles grow at AX2 (C1), ru closed-badge shot added, ridge page pushed below the two-line pill and the stop warning stacked under the break line at AX2.** Awaiting the manual run `shots=runs,dayrec3`.
- 1.12.2026: **Design reviewer batch 4 (`design/redesign/review-ios-batch4.md`): I4b, I8c, I3e all GO; one fix C1 (conditions tiles cut a line at AX2), nits: ru closed-card shot still missing, AX2 "Example" badge behind the pill, AX2 warning sheet covers the break line. Builder for these fixes started (`session_017QrNw7wQkfoZe4uZ3SkM5b`, brief `docs/handoff/2026-12-01-ios-b4fixes/BRIEF.md`).**
- 1.12.2026: **Design reviewer: iPhone batch 4 (`design/redesign/review-ios-batch4.md`).** I4b GO with one fix (conditions tiles cut at AX2; batch 2 R1 fixed); I8c GO (batch 3 D1, D2, S2, M1 all fixed; two AX2 nits); I3e shell leftovers GO in he/en/ru/ka, night and AX2. No code changed.
- 1.12.2026: **Manager: iPhone I3e merged to `main` (manual run 46588801628 `variant=dayrec shots=shell,stage` green on `449a934`; the merge with I4b was resolved in `RunsButton` and the shell now loads the packaged run thumb first, the hero cut stays the fallback; merged-result manual run 46592158554 `shots=shell,runs` green on `657848a`); iPhone implementation 17.25 of 19 units = 91%** (+0.5: station tap, meetup flags, Kobi tag, runs button in the dock, rotate hint). Left: the film and opening-flight stage calls, the I8c/I9 entry wiring, the per-activity sheets (the recorder needs to expose day numbers), compass hint, I10, I11, I7. STATUS cut from 68 KB to 41 KB (finished iPhone rows to PLAN.md, older log to the archive).
- 1.12.2026: **Manager: iPhone I3e merged to `main` (`657848a`, merged-result run 46592158554 green) and builder I3f started (`session_017QrNw9mC8pdkPUDBUsXicb`, brief `docs/handoff/2026-12-01-ios-i3f/BRIEF.md`): film over a run, shelf opening flight, I8c/I9 entry views, the recorder's day numbers. Design reviewer asked for batch 4 (I4b, I8c, I3e).**
- 1.12.2026: **iOS I3 session 5 (Sonnet), branch `claude/ios-i3e`: runs button with hero window in the dock, station tap (`onPreTap`) with ring, meetup flags (`MeetFlags.pick`), Kobi side tag, rotate hint (`kobiTag()` added to `MountainStage` with a default), break card, lift run colours, top pill wraps.**
  Not done: the other live sheets (no day numbers from the recorder), `NoDescentEnd`, run-done, compass hint; no device or 30 fps check.
- 1.12.2026: **DevOps: `ios.yml` push and PR path filters now include `tools/assets/**` and `tools/build-runs-thumbs.py` (packaged run thumbs of I4b); merged to `main`.** Filter change only.
- 1.12.2026: **Manager: iPhone I4b merged to `main` (manual run 46586947539 `shots=runs` green on `90426d3`, 23 shots seen); iPhone implementation 16.75 of 19 units = 88%** (+0.25). Left: I3e (final run pending), the film and opening-flight stage calls after I3e, I10, I11, I7. Accepted: 14 thumbs at 20 KB (under the approved 42 KB); video rows 96x54 per the handoff (Android code draws 92x52, noted in ROADMAP); DevOps to add `tools/assets/**` to the ios.yml path filter.
- 1.12.2026: **iOS I4b (Sonnet), branch `claude/ios-i4b`: open run card with the conditions block and 96x54 video rows, packaged runs-button thumbs (14 files, 20 KB, `tools/build-runs-thumbs.py`), the ride button from the film line and the 76 pt flight strip with the shared `FilmClock` rules (fixture `film.json`).**
  Stage calls for the manager: `onRideStart(FilmLine)`, `onRideMove(d)`, `onRideEnd(completed)` on `RunCardView`; the shelf's opening flight is not built.
- 1.12.2026: **Manager: iPhone builder I4b started (`session_017QrNw5xYewBc3GnuhLDAMh`, brief `docs/handoff/2026-12-01-ios-i4b/BRIEF.md`) for the run card leftovers (open height, conditions block, videos rows, packaged thumbs, film button and strip rules); the camera flight stage calls wait for I3e to merge.** I8c session archived.
- 1.12.2026: **Manager: iPhone I8c merged to `main` (manual run 46579931495 `variant=dayrec shots=dayrec3` green on `7cecfe6`, 23 shots seen; reviewer batch 3 fixes D1, D2, M1, S2 seen fixed); iPhone implementation 16.5 of 19 units = 87%** (I8 whole, I9 records page done). Left: I3e (building), I10, I11, I7, the shell wiring of `DayRidgeLoader`, `RecordsLoader`, `DescentQuiet`, `StopWarningOverBreak`, device checks. Open nit: the ridge page at AX2 keeps the "Example" badge partly behind the two-line pill.
- 1.12.2026: **iOS I8c (Sonnet), branch `claude/ios-i8c`: day ridge page and timeline (`DayTimelineRules` + tests), My days windows, records page and the 55-minute stop notice, all behind `#if DAYREC`.**
  Entry views: `DayRidgeLoader`, `RecordsLoader`, `MyDaysScreen` (windows inside), `StopWarningOverBreak`, `AutoStopLabel`. Not done: ride film from a descent, device and VoiceOver; run id in the report.
