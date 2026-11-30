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
| iOS: I2a-1 (picture stage, first half) | `app/ios/Gudi/Stage/`, `GudiDomain/Stage/` | free (merged to `main` 30.11.2026 as `85e240a1`; manual run 46463239649 green on `6272e0ad`; last session `session_017QrNw9BGDazMYddHeRgFue`) | | Report `docs/handoff/2026-11-30-ios-i2a1/REPORT.md`: names, towers, cabins, stations, details, shadows and the selection moment go to I2a-2; the live sky colours to I2b |
| iOS: I2a-2 (picture stage, second half) | `app/ios/Gudi/Stage/` (not `LiveStage.swift`), `GudiDomain/Stage/`, `app/ios/qa/shots/stage.txt` | free (merged to `main` 30.11.2026 as `57224ea1`; last session `session_017QrNw6vzAX1TFaXkccxHy5`) | | Report `docs/handoff/2026-11-30-ios-i2a2/REPORT.md`; fixture `tools/fixtures/stage-moment.json` is read by iOS only, Android tests do not read it yet |
| iOS: I2b (live Metal stage) | `app/ios/Gudi/Map3D/`, `Gudi/Stage/LiveStage.swift`, `GudiDomain/Stage/` (live rules), `app/ios/qa/shots/live.txt` | Sonnet builder (session 2; slice 1 renders on the simulator, run 46492129701) | session_017QrNw8oM6ikF218PPDv1VT | (30.11.2026) Brief `docs/handoff/2026-11-30-ios-i2b/BRIEF.md`: the live model, ring, sky and seven lights, camera, selection moment, the one-at-a-time swap rule. Riskiest part; if the Metal port stalls the manager asks Pini about a stronger model. Branch `claude/ios-i2b` |
| iOS: I3 (mountain-first shell) | `app/ios/Gudi/App/AppModel.swift`, `GudiApp.swift`, `Gudi/Shell/`, `app/ios/qa/shots/shell.txt` | free (session 1 merged to `main` 30.11.2026 as `e9619951`, behind the DEBUG `ShellFlag`; last session `session_017QrNw77TCtYJfuhtFdARx5`) | | Left for later sessions: compass and mode hint (after I2b), food/days tiles (I7/I8), Dynamic Island (I8), weather icon code, real-fix where-am-I test, hint glide, VoiceOver order. `AppModel`/`GudiApp` are now open to I4 to I8 builders: register a row first |
| iOS: I1b (type, Dynamic Type, tokens, haptics) | `app/ios/Gudi/UI/Kit/`, `FX/`, `Resources/Fonts/`, `GudiDomain` tokens | free (merged to `main` 30.11.2026 after reviewer GO; last session `session_017QrNw62KrmNMFekBoFacAi`) | | The kit is not used by any real screen yet; open notes in `docs/handoff/2026-11-30-ios-i1b/REPORT.md` (1.11 group-screen growth cause unknown, long-press pill, reduced motion/transparency, device) |
| iOS | `app/ios/` | the redesign parts have their own rows; otherwise free (last session: `session_017QrNwAJnvVxSqGXRzSwcUn`, the font specimen, done; its branch `claude/ios-fontlab` is never merged) | | The ski day is complete in `main` behind `#if DAYREC` and the `variant=dayrec` build only (the 1.0.x build is unchanged); nothing goes to Apple without Pini. **Big task 1 (decision 91): the full iPhone design with parity to every Android decision**, parts per `docs/handoff/2026-11-30-ios-parity/PLAN.md`; then the App Store upload |
| Canvas | `design/`, the canvas | free | | |
| Canvas: redesign | `design/redesign/` and a separate canvas (https://claude.ai/artifact/8NrAKy97KWRj3JWcxx41yQ) | the designer is working (`session_017QrNwAPwyrY12TRdaupPSb`): **the completion round approved in full (23.11.2026, decision 88);** the "המפה" page in the canvas (version 31): what was drawn and what remains, the navigation map, and eight open decisions with a recommendation; **parts 4 to 8 (on the mountain, what was described in words, the edges, languages and platforms, for everyone and on every screen) are in the canvas and handed over, and all approved (Pini, 23.11.2026); marked so in the canvas (version 43);** **only the games remain for the end (R11, R12, U12, U13 and the games from the inside), when Pini asks;** now (24.11.2026): only design of new and complex things; the design reviews of the implementer's builds moved to the design reviewer (`design/redesign/REVIEW.md`) | | |
| Design reviewer (Opus 5.5) | design review checks of the implementer's builds, read only | the design reviewer (new decision, 24.11.2026) | `session_017QrNw7nFaumJ4hZW4rcMnk` | one review per part, per the boards and handoffs; parts 1 and 2 approved, parts 3 and 4 on the way. The designer (Fable 5.2) only designs new and complex things |
| Apple: account and App Store | `docs/APPLE.md` | the account-guidance session | `session_01AjoD5yuhiyvk3kHGBuQVt1` | **Version 1.0 of iOS was released (6.11.2026); version 1.1 (ski day) was released to the public per Pini (30.11.2026; not checked in App Store Connect).** Every Apple action is Pini's gate. Next: the iPhone redesign (decision 91; plan `docs/handoff/2026-11-30-ios-parity/PLAN.md`), then the 1.2.0 release with Sentry for iOS, and sign in with Apple on the site |
| Android: film memory (leak hunt) | `app/android/` only the film (flight over the run) and day-on-the-mountain scenes under `redesign/`, no Stage or ring shader change; branch `claude/android-film-memory` | Sonnet builder | `session_017QrNw9i67E4aaqQb3XyT1b` | (30.11.2026) Brief `docs/handoff/2026-11-30-film-memory/BRIEF.md`: native heap grows 80-105 MB per film and is not given back (DevOps run 46439723502). Branch only, merge to main when green and reviewed (the manager merges); architect: root-cause before the next store upload |
| Peak data contract (drawing details) | `tools/build-peak.py`, `site/data/peak.json` | free (merged to `main` 30.11.2026; last session `session_017QrNw7Eb694a6MRzZJcSTU`) | | (30.11.2026) 569 KB / 179 KB gzip, no `rev` changed; Android moves off `peak-poc.json` in its next Android part, then the POC file is deleted |
| iOS rules R1 (mountain rules) | `app/ios/Packages/GudiCore/Sources/GudiDomain/{Shelf,RunCard,TopPill,Lens}/`, their tests, `tools/fixtures/<rule>.json`, matching Android `*Test.kt` only | free (merged to `main` 30.11.2026, Linux GudiCore job and `android` green; last session `session_017QrNw7WUp1ofcrEuTCbkqk`) | | (30.11.2026) fixtures `lens`, `chosen-onscreen`, `run-card`, `runs-crop`, `film`, `shelf`, `top-pill` shared by Android and iOS tests |
| iOS rules R2 (day rules) | `GudiDomain/{MyDays,Story,Hints,DayTitle}/`, tests, fixtures, matching Android `*Test.kt` only | free (merged to `main` 30.11.2026, GudiCore and `android` green; last session `session_017QrNw6v47DKPNxokgoCEDK`) | | Later iPhone parts I4, I5, I8, I9 use these rules; no re-port |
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
  - [~] 30. **Film memory growth must be solved, in parallel, not blocking (Pini, 30.11.2026).** `redesign2` native heap grows about 93 MB per film and 150 MB when the day is drawn, never released (emulator; 0.1.1141 was fine on Pini's phone). First fix (`af9b2046`, CPU-side copies) did not lower it (run 46444065451: 237 to 516 MB over three films). Builder `session_017QrNw9i67E4aaqQb3XyT1b`, branch `claude/android-film-memory`, bisecting per film. **If the second table does not drop, propose Opus to Pini.** Done when growth per film is near zero.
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
- 30.11.2026: **Manager: iPhone I2a-2 merged to `main` (`57224ea1`); iPhone implementation 6.5 of 19 units = 34%.** Main iOS run 46496389228 on the I3 merge is green. I2b session 2 continues (ring, names, village, swap wiring, final gate).
- 30.11.2026: **iOS I2a-2 (Sonnet): details, shadows, towers, cabins, stations, names and the selection moment (veil, running light, corridor, near picture, beads, sign, haptics) from `peak.json`; merged to `main`.** Gate: manual `shots=stage` run 46503232333 (app tests, stage shots) green on `4285a7c0`; Linux core and compile-only green. Derived on the phone: slope pieces and the 12 close-up runs (no `sel` in `peak.json`); no startPlace glide when switching runs mid-moment; not tested on a device or at 30 fps. Report `docs/handoff/2026-11-30-ios-i2a2/REPORT.md`.
- 30.11.2026: **Manager: iPhone I3 shell merged to `main` (`e9619951`); iPhone implementation 6.0 of 19 units = 32%** (I3 credited 1.5 of 2, rest waits on I2b/I7/I8). Gate: manual `shots=shell` run 46491829495 green. I2b slice 1 (terrain, sky, horizon) renders on the simulator; a fresh session continues it.
- 30.11.2026: **iOS I3 (Sonnet): mountain-first shell (dock, menu sheet, top pill, "me", hints, far card, button column, where-am-I box) on `claude/ios-i3`, behind the DEBUG `ShellFlag`; merged to `main`.** Gate: manual run 46491829495 (`shots=shell`, app tests, 12 shots) green on `2d591876`; compile-only and Linux GudiCore green. Open for I3 session 2: compass and mode hint (needs I2b), food/days tiles (I7/I8), Dynamic Island (I8), weather icon code, real-fix where-am-I test, hint glide, VoiceOver order.
- 30.11.2026: **Manager: the first I2a-2 builder never started (the repo was not attached to it; I did not check for 1.5 hours); a new one with the repo attached is `session_017QrNw6vzAX1TFaXkccxHy5`.** I2b has the terrain and sky drawing on a simulator run, I3 has the shell green on a manual run and Linux; main's two simulator runs (`8132df3c`, `85e240a1`) were cancelled in the queue, not red.
- 30.11.2026: **Manager: iPhone I2a-1 (picture stage, first half) merged to `main` (`85e240a1`); iPhone implementation 4.5 of 19 units = 24%.** Gate: manual run 46463239649 green on `6272e0ad` (GudiCore, simulator build, app tests, stage shots); the design look is batched. Briefs written and builders opened for I2a-2, I2b (live Metal) and I3 (shell), in parallel as the architect set.
- 30.11.2026: **Manager: food screen no longer prints a lift name that is empty (Pini's phone: "ליד התחנה התחתונה של" with nothing after it); merged to `main` (branch `android` run 1166 green).** Cause: the two magic carpets have no name in the data. Replay over the 25 real food places: 24 name a real lift or run; Dunkin' Donuts and one more sit at a carpet-only station and now say "near the bottom station" alone (a village place there says nothing). iPhone I7 carries the same rule (`PLAN.md`).
- 30.11.2026: **Manager: QA shot of the menu as a group member (the "+ meetup" pill) merged to `main`.** Debug-only `qa.redesign menu` command and one redesign3 step; `android` 46462414093 and android-qa 46462423225 green; design reviewer's last open food-map note is closed.
- 30.11.2026: **Manager: Mac pool probe finished (DevOps).** The `macos-26` probe job started after 19.1 min in the queue; the other two labels were cancelled while still queued (also 19 min), so no label is faster. Probe branch `claude/ci-mac-probe` is throwaway and never merged (Pini deletes old branches). Week of measurement: ROADMAP small items.
- 30.11.2026: **Architect: conditions for a possible self-hosted Mac runner (not a purchase approval; Pini decides cost after a week of policy C).** Only branch push events, no fork PRs, ephemeral per job, no secrets, signing or uploads, isolated network, compile jobs only. No code changed.
- 30.11.2026: **Manager: iOS push policy C merged by DevOps (`8132df3c`) and verified (branch run 46463954492).** A branch push now runs Linux core 1.4 min, gates, and one compile-only Mac job 3.5 min (was 15.7 min), but it still waited 11 min for a Mac; the probe jobs on three labels all stayed queued 19 min, so the pool is one shared cap. Paid options (larger runners, other Mac CI, rented Mac mini as self-hosted) are Pini's decision; recommendation: measure a week first.
- 30.11.2026: **DevOps: iOS CI speed merged to `main` (`8132df3c`, architect-approved with conditions).** GudiCore tests on Linux (`swift:6.0.3`, 1.4 min, no Mac wait); a branch push or PR runs only Linux core + a compile-only Mac build (3.5 min with the derived-data cache, was 15.7); simulator, app tests and screenshots only on `main` and manual runs (`gh workflow run ios.yml --ref <branch> -f shots=<lists>`, default all); a push never cancels a manual run. Mac pool probe: the label makes no difference (one shared queue). `shots` input not yet verified on a real run. I11 pipeline prep (`release` variant) approved, on `claude/ci-ios-release-prep`, not merged. Details: `docs/handoff/2026-11-30-ci-ios-speed/PROPOSAL.md`.
- 30.11.2026: **Architect: batched iOS design review is consistent with the compile-only conditions.** Each UI part keeps its own small `shots=` run before merge; the reviewer looks per about three UI parts or stage boundary and before any TestFlight build for Pini. No code changed.
- 30.11.2026: **Manager: Pini agrees with compile-only branch runs and wants designer screenshots batched.** One focused `shots=` run per about three merged UI parts or per stage boundary, not per change; architect confirmed: each UI part still needs its own small `shots=` smoke run before merge, the design look is batched and happens before any TestFlight build reaches Pini (`PLAN.md`, merge gate).
- 30.11.2026: **Manager: iPhone rules R1 (shelf, run card, film, runs crop, top pill, lens, chosen limits) merged to `main`; iPhone implementation 4.25 of 19 units = 22%.** Gate: Linux GudiCore job 142007084843 and `android` run 46463865506 green; no Mac run needed for rules-only parts.
- 30.11.2026: **Manager: iOS merge gate recorded (architect, `docs/ARCHITECTURE.md` "iOS CI, branch runs compile-only").** A branch push runs Linux GudiCore plus a compile-only Mac build; an iOS part merges only after a manual `shots=<list>` run on its branch head is green (run id in the merge note); a red `main` iOS run is fixed before the next iOS merge. DevOps pushed `claude/ci-ios-speed-2`; rules-only parts (R1) gate on the Linux job alone.
- 30.11.2026: **Manager: `android` run 46459513252 on `main` (`de7e6920`, manual) green: food map, peak.json drawing details and I1b together; a new preview build is published.** iOS I1b simulator run 46456580470 also green. Linux GudiCore merged by DevOps (`d0c401d7`); the Mac pool is saturated (probe pending).
- 30.11.2026: **Architect: iOS branch runs compile-only approved with conditions** (merge only after a green manual run with app tests and the part's shots on the branch head; red iOS `main` fixed before the next iOS merge; pre-store full run unchanged). No code changed.
- 30.11.2026: **Manager: iPhone rules R2 (keep, day title, hints, my days, records, story) merged to `main`; R1 built, waiting in the Mac queue.** iPhone implementation **21%** (R2 merged 0.5, R1 built 0.25).
- 30.11.2026: **Manager: Pini decided to delete the old Android design only after Google approves 0.1.1141 (ROADMAP small items).** Store build shows only the redesign; old screens are debug-only fallbacks. iPhone rules R1 built on `claude/ios-rules-r1`, waiting in the Mac queue (18%).
- 30.11.2026: **Manager: iPhone I1b (fonts, Dynamic Type, tokens, kit, haptics) and the peak.json drawing details merged to `main`; design reviewer GO.** iPhone implementation **17%** (formula in PLAN.md). Next: I2a-1 rebase and merge, R1/R2 rules ports running, I2a-2 after.
- 30.11.2026: **Manager: Pini asked that every iPhone progress update carries the implementation percentage.** Fixed formula (19 units, merged full, built-green half) in `docs/handoff/2026-11-30-ios-parity/PLAN.md`; 13% at 16:00, shown on the progress page. Recomputed at every merge.
- 30.11.2026: **Design reviewer: iPhone I1b foundations (`claude/ios-i1b` @ `87f1b60f`, run 46448859733): GO (`design/redesign/review-ios-i1b.md`).** Fonts render in all four scripts, tokens equal Android (tested), kit fine in day and night; the 120 pt number wrap at AX2 is the known fix. No code changed.
- 30.11.2026: **Architect: iOS I11 pipeline prep approved (`claude/ci-ios-release-prep`).** Variant `release` (1.2.0+, both location keys, no tester export) fails safe until the split is retired; manual-only until then; App Store actions stay Pini's. No code changed.
- 30.11.2026: **iOS rules R2 (Sonnet): day rules ported to `GudiDomain` (keep rule, day title, hint timing, my days, trip colours, records, story) with seven shared fixtures read by Android and iOS tests; `DayRec/` already covered nothing of them.**
  Branch `claude/ios-rules-r2`, not merged; the GudiCore job is the check (no Swift in the cloud). Skipped: `DayPaint`/`ListedDay` file reading (UI-side), `WhereRules.atResort` copied into `KeepRules` only.
- 30.11.2026: **Architect: iOS CI speed (DevOps) approved with conditions.** GudiCore tests in a pinned `swift:6.0.x` container (Mac core stays on `main`), a `shots` input (default all), push never cancels a manual run, cache keyed on Xcode + `project.yml` + `Package.resolved` with no cache in signed builds; no paid runners. No code changed.
- 30.11.2026: **Design reviewer: food screen re-look (`6b565f5a`, run 46448070275): GO.** The village tab shows the village picture with the 16 pins, no cut pins; the 1.5x scale is acceptable. Nit for the designer: the picture's baked names touch the pins. "+ meetup" pill still not shot (one shot in the next QA run). No code changed.
- 30.11.2026: **Architect: iPhone parallel build order.** Merge I1b then I2a-1; one QA-route registry, `AppModel`/`GudiApp` to I3 only, kit to I1b; two pure-rule builders (R1 mountain, R2 day) can start now on shared fixtures (food after the Android food-map merge); I2a-2, I2b, I3 after I1b + I2a-1; I4-I6, I8 after I3. No code changed.
- 30.11.2026: **Manager correction (Pini asked why I held an upload): "root cause of the film memory before the next store upload" is the architect's recommendation, not a block.** Pini decides every upload; the memory fix merges when its run is green and reviewed (decision 91 addendum 5). Phone check of 0.1.1141 showed no memory problem; the growth is measured on the emulator.
- 30.11.2026: **Manager: iPhone progress page for Pini (private artifact, `https://claude.ai/artifact/VK6iX8mBBRWdogGxXhouHE`).** Counts computed from `docs/handoff/2026-11-30-ios-parity/AUDIT.md` (518 rows: 24 equal, 244 old design, 207 missing) plus the route from `PLAN.md`; rebuilt from the scratchpad on request. Peak data builder reported `claude/peak-json-drawing` done (569 KB / 179 KB gzip); merge when the iOS run turns green.
- 30.11.2026: **Manager: Pini entered the new Google Play page (four-language texts, eight clean screenshots, Hebrew name `Gudi: מפת אתר הסקי בגודאורי`) and sent it to review together with 0.1.1141 (the dialog restarted the release review, about 35 min in).** `i18n/store-listing-2.0.md` is merged and is the live text; `docs/PLAY.md` points to it. Open: Play vitals crash/ANR emails (Pini); the feature graphic and app icon stay old for now (Pini, ROADMAP).
- 30.11.2026: **Content: store listing proposal for the redesign (build 0.1.1141)** in `i18n/store-listing-2.0.md` on branch `claude/store-listing-2.0` (not main; hold until the upload ends): short and full descriptions in four languages with character counts; waits for Pini's approval.
- 30.11.2026: **Peak data (Sonnet): `peak.json` now carries `pal`, `details`, `shadows`, `names`, lift `towers`/`cabins`/`stations` and the front `zoom` (569 KB raw, 179 KB gzip), no `rev` changed.** `build-peak.py` fails above 700/180 KB and `--check` asserts shared values; iOS data build 3251 KB of 4096. Branch `claude/peak-json-drawing`, not merged; Android unchanged.
- 30.11.2026: **Architect: the drawing details (colours, towers, cabins, stations, details, shadows, names) move into `site/data/peak.json` (option A, additive, same `rev`, `--check`), ceiling 700 KB raw / 180 KB gzip; Android leaves `peak-poc.json` in its next part and the file is deleted.** Unblocks iOS I2a-2. No code changed.
- 30.11.2026: **Android QA (Sonnet): store screenshots fix on `claude/android-store-shots`: `qa.stats off` hides the tester `kobi:` line; `store()` shoots the sample day and story first, file names keep the list order.** Run 46448355672 (3b74cdf): nine real shots, day and story distinct. Not merged.
- 30.11.2026: **Manager: Pini cancelled the 48 h merge hold ("no delays, we fix forward"); decision 91 addendum 5.** Android branches (food map and strings, film memory fix, store shots) merge as soon as green and reviewed; architect told.
- 30.11.2026: **Manager: Pini sent Android 0.1.1141 (the new design) to Google review at 100% (~15:00Z).** The manager's 48 h hold on Android merges is cancelled by Pini (decision 91, addendum 5): everything merges as soon as its branch is green and reviewed; problems are fixed forward.
  Store page next: texts proposal (`claude/store-listing-2.0`) shown to Pini in Hebrew; screenshots from `android-qa` store run 46442673515 are not usable yet (test-only `kobi:` line in every shot, day and story shots failed under the memory growth).
- 30.11.2026: **A/B finished: redesign2 failed on both 77bb3e66 and 155e2d19 (runner or emulator instability), so the last fix is not the cause; architect: no halt, and the waiver covers THIS upload only.**
  Before the next store upload: root-cause redesign2 (DevOps memory run on the day-drawn step, branch `claude/prestore-mem2`, plus the "film did not close" step seen on 77bb3e66). Content's store texts proposal is on `claude/store-listing-2.0` (not main).
- 30.11.2026: **Architect: waiver condition 3 met (A/B: `redesign2` fails on both `49b64cd1` and `155e2d19`, so X7 is not the cause); Pini rolled out at 100%.** `redesign2` is now red on `main` regardless of the fix: a blocker to root-cause (memory on the day-drawn step) before the next store upload, not a standing waiver. No code changed.
- 30.11.2026: **Manager: Pini is uploading 0.1.1141 to Google Play at 100% (his choice; the architect's 20% condition not followed, architect told).** Walked him through the upload with links; the store page (new screenshots, texts in four languages) is a second pass: `android-qa` part `store` dispatched on `main` (run 46442673515), content writes `i18n/store-listing-2.0.md`.
  A/B: run 46439013581 (155e2d19) redesign2 failed again with the device vanishing (screenshot FAILs, app not running at the end); the older-code run 46439007785 is still running.
- 30.11.2026: **Manager: Pini installed the test build 0.1.1141 on his phone, found everything good, and asked to go ahead with the store upload.** Answered yes (the store file is the same code, still published); recommended 20% staged rollout for 48 h as the architect's waiver condition, his choice. A/B runs 46439007785 and 46439013581 still running; merges stay on hold until he confirms the upload.
- 30.11.2026: **Design reviewer: food screen and "+ meetup" (`claude/android-food-map` @ `7655da3f`, run 46435111031): NO-GO (`design/redesign/review-food-map.md`).** Blocker: the "בכפר" tab shows the pins on a blurred surface with no village picture (shot 03). The mountain tab, panning, half sheet and place card match the boards. The "+ meetup" pill was not shot (the QA user is a guest). No code changed.
- 30.11.2026: **Manager: store candidate merged to `main` as `cb719f18` (tree-equal to the tested `155e2d19`); store file 0.1.1141 published at 14:26Z.** Full QA: 20 of 22 parts green, store smoke and store gate green, reviewer GO on X7.
  redesign2 lost the emulator twice at one step (qemu died, no app fault, no tombstone; A/B of `77bb3e66` vs `155e2d19` running); redesign3 is green with the harness retry on the same app code.
- 30.11.2026: **Architect: waiver for redesign2 granted (`0deb22a4`), Pini may upload 0.1.1141.** Conditions: redesign3 infra or green; staged rollout 20 percent until 48 h of Play vitals and Sentry show nothing new (Pini decides; he chose 100 percent on 26.11); halt if the A/B shows 155e2d19 failing where 77bb3e66 passes; DevOps and Android measure the app's memory at the day-drawn step.
- 30.11.2026: **Architect: waiver for store candidate `cb719f18`: upload may go now, A/B as evidence.** Conditions: `redesign3` green or classified first, 20% staged rollout for 48 h of clean vitals and Sentry, halt if the A/B blames `155e2d19`, memory on the day-drawing step stays an open risk. No code changed.
- 30.11.2026: **Manager: Pini asked to ease the QA gate; the architect's five recommendations are recorded and Pini postponed them (not critical).** Candidate `cb719f18` (tree-equal to the tested `155e2d19`) is in `main` and the store file is building; the full pre-store run stays the rule until then.
  Recorded in `docs/ROADMAP.md` (small items) and STATUS K.10.
- 30.11.2026: **Architect: faster Android release recommended (Pini decides).** Full run only before store; pre-store = `core` + `storesmoke` + changed-area parts, full for this first new-design release, shared-code changes and weekly; same-code evidence by tree hashes; release from a frozen tested SHA by dispatch, tagged, no merge hold. No code changed.
- 30.11.2026: **iOS (Sonnet): part I1b foundations on `claude/ios-i1b`, not merged, not built or run (no Swift/simulator in the cloud; CI decides).** Heebo (+122 KB), font chain by character (`FontScript`), Dynamic Type to AX2 for new parts (`GudiText`, `GudiNumber`, 130% cap), redesign tokens, haptics (`select/success/error/impact`), kit (buttons, glass, skeleton, name pill) and a DEBUG sheet (`kit` route, `qa/shots/i1b.txt`). Shared `tools/fixtures/text-scale.json` read by a new Android test-only file (`TextScaleFixtureTest.kt`).
- 30.11.2026: **Manager: Pini chose the new design's font (Heebo) for the iPhone too**, after four side-by-side simulator renders. Recorded in decision 91 (addendum 4) and `PLAN.md` G0.3.
  Part I1b (font chain, Dynamic Type, tokens, haptics helper) opened on a branch, brief `docs/handoff/2026-11-30-ios-i1b/BRIEF.md`; Monday not updated yet.
- 30.11.2026: **Design reviewer: X7 re-check (run 46427729083, `155e2d19`): GO.** The no-descent end sheet shows one top row (X and the sample tag), nothing stacked, in storesmoke 05 (store, night) and redesign4 16/17. No code changed.
- 30.11.2026: **Design reviewer: NO-GO on build 1128 (X6 did not fix it): `EmptyEnd` draws its own top over the day bar, so the sample tag still covers the date (storesmoke 05, redesign4 16/17).** Manager fixed the cause as X7 (`173cc77f`, branch `claude/prestore-x7`); DevOps makes the new final candidate and runs the full QA.
  The file Pini uploads is therefore the next build, not 1128; he was told not to upload anything yet.
- 30.11.2026: **DevOps: pre-store QA done (`docs/handoff/2026-11-30-prestore-qa/RESULT.md`).** Candidate 155e2d19: 21 of 23 parts green, store smoke and store gate green; redesign2/3 flaky on the CI emulator (waiver by the architect); redesign2 shows the film's native heap growing 80-105 MB per run (app finding). Test fixes are on `claude/prestore-r3`, not merged.
  Final pre-store QA run 46421573132: 19 parts green, redesign5 red (the one-minute video not made in 720 s, emulator alive), redesign, redesign3 running; DevOps classifies, then the reviewer's X6 look and, if needed, the architect.
- 30.11.2026: **iOS (Sonnet): I2a-1 picture stage on `claude/ios-i2a1` (not merged, not tested on a device).** Picture, lifts, runs, pan, pinch, pick behind the DEBUG route `stage:<light>`; names, towers and cabins wait for the contract (`peak.json` lacks them), see `docs/handoff/2026-11-30-ios-i2a1/REPORT.md`.
- 30.11.2026: **Manager: Pini answered the last three questions: the flight strip needs nothing back (no speed button), the food screen is built as the low draggable sheet, my days and records are good on his phone; he also asked me to stop updating his checklist page.** Recorded in decision 91 (addendum 3). Food builder opened on a branch; the store build 1128 stays untouched until he uploads it.
- 30.11.2026: **Manager: Pini accepted every recommendation on the iPhone adaptation (IP1, IP4, IP7, IP9), the food screen questions (tab, no switch, "+ meetup") and the Google Play timing; no extra credit.** Recorded in decision 91 (addendum 2) and `PLAN.md` G0.3.
  Open for him: the food screen as a low draggable sheet (FM1), the fonts (side-by-side simulator renders in progress), the flight strip speed button (explained; yes/no), and one phone check of my days and records.
  Kobi is confirmed sharp, so the on-screen `kobi:` line of the test build can be removed (leftovers task after the store upload). The store build never had it.
  QA picture of run 46414203127 (app code equals 2cb16770): core and phone green; redesign5 loses its emulator after the video encode (DevOps proving it); redesign3 has one stale check (the reminder step; shot shows the new design correctly).
  He also asked which open questions need the canvas first: the iPhone five (IP1, IP4, IP9 worth viewing) and the four food-screen ones (FM1 to FM4); the rest are general.
  Gap for part I2: `tools/build-ios-strings.py` skips the ten `poc.*` keys (peak badge, live, painted, hint); the stage needs them (noted in PLAN).
  Phone-checked and good: food screen (P.27 bug part), Hebrew run card (P.29), share video (P.26). Six IP00 questions, fonts, upload timing and the pre-season pill are still open for him.
