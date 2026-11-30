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
| iOS: I2a-1 (picture stage) | `app/ios/Gudi/Stage/` (new), `app/ios/qa/shots/stage.txt`, the `stage:` route in `AppModel.swift` (DEBUG), `app/ios/Packages/GudiCore/` (pure rules and tests), new `tools/fixtures/` files on the branch only | Sonnet builder | `session_017QrNw9BGDazMYddHeRgFue` | (30.11.2026) Brief `docs/handoff/2026-11-30-ios-i2a1/BRIEF.md`. The picture half of the `Stage` behind a QA route; it does not replace the opening screen until I3. Branch `claude/ios-i2a1`, no push to `main` (the manager merges after the store upload) |
| iOS: I1b (type, Dynamic Type, tokens, haptics) | `app/ios/Gudi/UI/` (`Theme.swift`, new `SkiFont.swift` and `Tokens.swift`), `app/ios/Gudi/FX/`, `app/ios/Gudi/Resources/Fonts/`, `app/ios/licenses/`, `project.yml` (fonts), the text-size lines of `GudiApp.swift` and the `fixedType()` call sites, `app/ios/qa/shots/type.txt`, new `tools/fixtures/text-scale.json` on the branch only | Sonnet builder | `session_017QrNw62KrmNMFekBoFacAi` | (30.11.2026) Brief `docs/handoff/2026-11-30-ios-i1b/BRIEF.md`. Branch `claude/ios-i1b`, no push to `main` (the manager merges after the store upload). Does not touch `Gudi/Stage/` (I2a-1) |
| iOS | `app/ios/` | the redesign parts have their own rows; otherwise free (last session: `session_017QrNwAJnvVxSqGXRzSwcUn`, the font specimen, done; its branch `claude/ios-fontlab` is never merged) | | The ski day is complete in `main` behind `#if DAYREC` and the `variant=dayrec` build only (the 1.0.x build is unchanged); nothing goes to Apple without Pini. **Big task 1 (decision 91): the full iPhone design with parity to every Android decision**, parts per `docs/handoff/2026-11-30-ios-parity/PLAN.md`; then the App Store upload |
| Canvas | `design/`, the canvas | free | | |
| Canvas: redesign | `design/redesign/` and a separate canvas (https://claude.ai/artifact/8NrAKy97KWRj3JWcxx41yQ) | the designer is working (`session_017QrNwAPwyrY12TRdaupPSb`): **the completion round approved in full (23.11.2026, decision 88);** the "המפה" page in the canvas (version 31): what was drawn and what remains, the navigation map, and eight open decisions with a recommendation; **parts 4 to 8 (on the mountain, what was described in words, the edges, languages and platforms, for everyone and on every screen) are in the canvas and handed over, and all approved (Pini, 23.11.2026); marked so in the canvas (version 43);** **only the games remain for the end (R11, R12, U12, U13 and the games from the inside), when Pini asks;** now (24.11.2026): only design of new and complex things; the design reviews of the implementer's builds moved to the design reviewer (`design/redesign/REVIEW.md`) | | |
| Design reviewer (Opus 5.5) | design review checks of the implementer's builds, read only | the design reviewer (new decision, 24.11.2026) | `session_017QrNw7nFaumJ4hZW4rcMnk` | one review per part, per the boards and handoffs; parts 1 and 2 approved, parts 3 and 4 on the way. The designer (Fable 5.2) only designs new and complex things |
| Apple: account and App Store | `docs/APPLE.md` | the account-guidance session | `session_01AjoD5yuhiyvk3kHGBuQVt1` | **Version 1.0 of iOS was released (6.11.2026); version 1.1 (ski day) was released to the public per Pini (30.11.2026; not checked in App Store Connect).** Every Apple action is Pini's gate. Next: the iPhone redesign (decision 91; plan `docs/handoff/2026-11-30-ios-parity/PLAN.md`), then the 1.2.0 release with Sentry for iOS, and sign in with Apple on the site |
| Android: food map and meetup button (P.27, P.28) | `app/android/` only `redesign/LiveFood.kt`, `FoodRules.kt`, `Stage.kt`, `LiveStage.kt`, `PictureStage.kt` (`framePoints`), the group tile in `LiveMenu.kt`; branch `claude/android-food-map` | Sonnet builder | `session_017QrNwAP2fcFZ4S1Brga1cN` | (30.11.2026) Pini approved the design (low draggable sheet, tab always live, no switch or pill, "+ meetup" button). **Branch only: nothing merges to `main` merge when green and reviewed to Google Play** (built `7655da3f`, `android` green; the redesign3 re-shot and the design reviewer's look are next) (a push touching `app/android/` or `i18n/strings.json` publishes a new store build); the four strings wait on `claude/content-food-map` |
| Android: film memory (leak hunt) | `app/android/` only the film (flight over the run) and day-on-the-mountain scenes under `redesign/`, no Stage or ring shader change; branch `claude/android-film-memory` | Sonnet builder | `session_017QrNw9i67E4aaqQb3XyT1b` | (30.11.2026) Brief `docs/handoff/2026-11-30-film-memory/BRIEF.md`: native heap grows 80-105 MB per film and is not given back (DevOps run 46439723502). Branch only, merge to main when green and reviewed (the manager merges); architect: root-cause before the next store upload |
| Peak data contract (drawing details) | `tools/build-peak.py`, `site/data/peak.json`, `.github/workflows/peak-check.yml`, `tools/build-ios-data.py`, `docs/ARCHITECTURE.md` painted-mountain paragraph; branch `claude/peak-json-drawing` | Sonnet builder | (id follows) | (30.11.2026) Architect option A: pal, towers, cabins, stations, details, shadows and the four names move into `peak.json` (additive, no `rev` changes, ceiling 700 KB / 180 KB gzip). Unblocks iOS I2a-2; brief `docs/handoff/2026-11-30-peak-json-drawing/BRIEF.md`; no merge to `main` until `peak-check` is green |
| iOS rules R1 (mountain rules) | `app/ios/Packages/GudiCore/Sources/GudiDomain/{Shelf,RunCard,TopPill,Lens}/`, their tests, `tools/fixtures/<rule>.json`, matching Android `*Test.kt` only; branch `claude/ios-rules-r1` | Sonnet builder | (id follows) | (30.11.2026) Architect: pure logic ports, no screens, no simulator, no shared files; brief `docs/handoff/2026-11-30-ios-rules/BRIEF.md`; later parts use them, no re-port |
| iOS rules R2 (day rules) | `GudiDomain/{MyDays,Story,Hints,DayTitle}/`, tests, fixtures, matching Android `*Test.kt` only; branch `claude/ios-rules-r2` | Sonnet builder | (id follows) | (30.11.2026) Keep rule, my days, records, story, hints, day title; same brief; skips what `DayRec/` already covers |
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
- [x] 6. **After there are screens for the surf day:** Apple, for the lock screen (Live Activity): a second identifier `io.github.pini236.skiapp.live`, a second profile and a seventh secret (`docs/APPLE.md`, 5.9). **(Done before 7.11.2026, verified 13.11.2026 in build log run 50, per `docs/APPLE.md` 7 c; the audit of 30.11 found the two documents disagreed.)**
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
  - [x] 8. **(Built 27.11.2026: runs button A in `main` since build 1079, not tested on a phone)** **The run picker in the bottom bar (27.11.2026, Pini: "לאן יורדים?" looks like a text field but opens a list):** canvas page "הסרגל: בחירת מסלול (27.11)" (`DK00` to `DK6`, version 88), `design/handoff/2026-11-27-redesign-dock-runs/`. Three questions: which alternative, A a button "מסלולים" with the piste colours, the count and an up chevron, B four colour buttons, C run cards peeking above the bar (A); the word "מסלולים" instead of the question (yes); the count 28 on the button (yes). **Pini (27.11.2026): direction approved (run button A; layers removed into the shelf), wants a more beautiful, experiential v2 (canvas 90); his final look pending.**
  - [x] 9. **The shelf chips and the layers (27.11.2026, Pini: a chip tap shows nothing; the layers are not understood and the column jumps):** same canvas page (`SL00` to `SL8`, version 89), `design/handoff/2026-11-27-redesign-shelf-layers/`. Three questions: every shelf chip both orders the cards and paints the mountain, with a strip of all 28 runs and a "why" line on the card (yes); the layers: A move into the shelf as two more chips and the layers button goes, B stay with a name, a legend in the bar's slot and a column that never moves, C removed (A); "לפי קושי" as the one name (yes). **Approved (Pini, 27.11.2026): he loves the v2 shelf (canvas `SV3`-`SV6`: chips, sorting, the card re-order on a tap) and keeps it as drawn; the layers go into the shelf as chips. Not built until 27.11 afternoon (the first builder built only the button). **Built 27.11.2026 on `claude/android-shelf-v2` and merged to `main`; not tested on a phone; the close choreography is not built.**
  - [x] 10. **(Approved by Pini 27.11.2026, canvas RK; built 27.11.2026 and in `main`, build 1081, not tested on a phone)** **The run card (27.11.2026, Pini's five notes):** canvas page "כרטיס המסלול (27.11)" (`RK00` to `RK5`, version 92), `design/handoff/2026-11-27-redesign-run-card/`. Four questions: the floating card with the neighbours peeking and the dots under it (yes); the slope-coloured profile with the three numbers (yes); "טיסה מעל המסלול" instead of "לרדת בסרט" (yes); a foot row with video frames, the conditions and an up chevron instead of "סרטונים · 1" (yes).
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
  - [x] **Built on 27.11.2026 and in `main`: P.3, P.4, P.5, P.6, P.9, P.12, P.13, P.15, P.16, P.19, P.20, P.21, P.23, P.24, P.25.** Full lines moved to `docs/STATUS-ARCHIVE.md` (30.11.2026). **Phone-checked by Pini on build 1110 (30.11.2026), all good:** the runs button and the shelf chips (P.3, P.4), the new run card (P.9), the ridge of the day, the hints (P.19), the story and share (P.12, P.15), the far ring (P.1), the top pill and menu (P.25, P.2), the ski pass card (P.20), the games page without the table button (P.22), the ticket-office buttons and record-mode choice (P.21, P.16). **My days and records (P.23, P.24) also phone-checked, good (30.11.2026).**
  - [x] 17. **(Closed 30.11.2026: Pini checked build 1110 on his phone, "Kobi looks excellent"; the diagnostic `kobi:` line in the test build can now be removed. Earlier text:)** **(Built 27.11.2026 and in `main` (3 px/pt set, architect approved), but Pini still sees no sharp Kobi picture, cause unknown. Build 1079 and later show a small diagnostic line: waiting for his screenshot. Open for the architect and Pini: q80 for every file needs a per-file ceiling of about 215 KB.)** **Kobi side in picture mode (Pini, 27.11.2026):** today the Kobi run is seen foreshortened at the top of the front picture, and tapping it only selects it; nothing turns. Pini wants a way to go to the other side of the ridge (picture mode too) and the Kobi picture in **high quality**. Seven side images exist (`site/img/peak/kobi/ba64acea9a/`, 327 KB total, architect ceiling 350 KB), not wired into the app (log 25.11: live fallback). Needs: designer board for the switch and sharper images; architect review if the size ceiling rises or the download contract changes; then one Sonnet builder. **Return to the front side (Pini): must exist; options he named: a back button at the top near the picture/live switch, or a tap on the compass; designer picks what feels best.**
  - [x] 22. **(Phone-checked by Pini 30.11.2026, build 1110: good)** **Games page: the "הטבלה של גודאורי 2027" button opened the old screen (Pini, 27.11.2026):** button hidden for now (`Redesign.kt:241` passes `onTable = null`); a new-design records table is a later design task (designer), not now. Not tested on a phone; merge after green `android`.
  - [x] 26. **(Merged to `main` 30.11.2026, `c4050dbc`; Pini checked it on his phone 30.11.2026: looks good)** **Share, video: the play circle showed nothing for about a minute and the card was narrow (Pini, 27.11.2026, two screenshots):** the film now plays at once in the card, drawn by the encoder's own scene (DV1), the card is 9:16 as large as the free height allows, the encoder runs behind it for share and save. Not verified: drawing speed of the scene on the main thread on a phone (if it janks, a pre-rendered frame sequence). Brief `docs/handoff/2026-11-27-share-video-2/`.
  - [~] 27. **(Bug fixed 30.11.2026 by the manager, merged to `main`; Pini checked the food screen on his phone 30.11.2026: looks good; the movable mountain is with the designer)** **Food screen (Pini, 27.11.2026, screenshot):** the location and picture/live buttons, the "צד Kobi" tag and the top pill showed over the sheet (`bare` in `LiveMountain.kt` did not count the food screen; the top row had no gate; the screen's back button sat on the pill's countdown ring): both gates now include `foodOpen`. **Open (designer `session_017QrNw7bszwprAW5JxsvtLb`, brief `design/handoff/2026-11-30-redesign-food-map/BRIEF.md`):** Pini wants to move the mountain to see where the 25 food places are (today pins show only above the 396 dp sheet and the mountain cannot be panned). Canvas first, then a builder.
  - [~] 28. **(Designer, same brief)** **Create a meetup: easier to find? (Pini, 27.11.2026):** a menu tile, or already accessible enough? Today three entries: the station sheet "נפגשים כאן" (`LiveLifts.kt:225`), the group sheet's meetups tab (`LivePeople.kt`), the village pin (`LiveVillage.kt:229`); no menu tile. Boards with a recommendation; Pini decides.
  - [x] 29. **(Merged to `main`; Pini checked the Hebrew run card on his phone 30.11.2026: looks good; brief `docs/handoff/2026-11-30-run-card-fix/README.md`)** **Run card (Pini, 27.11.2026, Tatra 1 screenshot):** the stacked video frames of the foot row stick out of the row in Hebrew (`absoluteOffset` pushes them right in RTL), and a sideways swipe also moves the card up and down (`pullSheet` decides on the vertical move alone, and the horizontal run-to-run detector never gets the gesture). One axis per gesture, decided once. No new look, no new strings.
  - [~] 30. **Film memory growth must be solved, in parallel, not blocking (Pini, 30.11.2026).** `redesign2` native heap grows about 93 MB per film and 150 MB when the day is drawn, never released (emulator; 0.1.1141 was fine on Pini's phone). First fix (`af9b2046`, CPU-side copies) did not lower it (run 46444065451: 237 to 516 MB over three films). Builder `session_017QrNw9i67E4aaqQb3XyT1b`, branch `claude/android-film-memory`, bisecting per film. **If the second table does not drop, propose Opus to Pini.** Done when growth per film is near zero.
  - [x] 17b. **(Fixed and merged 30.11.2026, `fbdcc72d`; Pini's phone: Kobi excellent)** **(Builder `session_017QrNw9qnxxjeuHAfH22Dwq`, branch `claude/android-kobi-render`, brief `docs/handoff/2026-11-30-kobi-render/README.md`)** **Kobi side, picture mode:** Pini's phone said all seven images arrived (`kobi init set=true rev=2f9091ad79 images=7 layer=true have=7`), yet the sharp picture does not show, so the fault is in the decode or the drawing. The builder adds an emulator step that turns to the Kobi side and screenshots it, then fixes. The per-file size cap (220 KB, 1.2 MB total) stays Pini's decision.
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
- 30.11.2026: **Architect: iOS CI speed (DevOps) approved with conditions.** GudiCore tests in a pinned `swift:6.0.x` container (Mac core stays on `main`), a `shots` input (default all), push never cancels a manual run, cache keyed on Xcode + `project.yml` + `Package.resolved` with no cache in signed builds; no paid runners. No code changed.
- 30.11.2026: **Design reviewer: food screen re-look (`6b565f5a`, run 46448070275): GO.** The village tab shows the village picture with the 16 pins, no cut pins; the 1.5x scale is acceptable. Nit for the designer: the picture's baked names touch the pins. "+ meetup" pill still not shot (one shot in the next QA run). No code changed.
- 30.11.2026: **Architect: iPhone parallel build order.** Merge I1b then I2a-1; one QA-route registry, `AppModel`/`GudiApp` to I3 only, kit to I1b; two pure-rule builders (R1 mountain, R2 day) can start now on shared fixtures (food after the Android food-map merge); I2a-2, I2b, I3 after I1b + I2a-1; I4-I6, I8 after I3. No code changed.
- 30.11.2026: **Manager correction (Pini asked why I held an upload): "root cause of the film memory before the next store upload" is the architect's recommendation, not a block.** Pini decides every upload; the memory fix merges when its run is green and reviewed (decision 91 addendum 5). Phone check of 0.1.1141 showed no memory problem; the growth is measured on the emulator.
- 30.11.2026: **Manager: iPhone progress page for Pini (private artifact, `https://claude.ai/artifact/VK6iX8mBBRWdogGxXhouHE`).** Counts computed from `docs/handoff/2026-11-30-ios-parity/AUDIT.md` (518 rows: 24 equal, 244 old design, 207 missing) plus the route from `PLAN.md`; rebuilt from the scratchpad on request. Peak data builder reported `claude/peak-json-drawing` done (569 KB / 179 KB gzip); merge when the iOS run turns green.
- 30.11.2026: **Manager: Pini entered the new Google Play page (four-language texts, eight clean screenshots, Hebrew name `Gudi: מפת אתר הסקי בגודאורי`) and sent it to review together with 0.1.1141 (the dialog restarted the release review, about 35 min in).** `i18n/store-listing-2.0.md` is merged and is the live text; `docs/PLAY.md` points to it. Open: Play vitals crash/ANR emails (Pini); the feature graphic and app icon stay old for now (Pini, ROADMAP).
- 30.11.2026: **Content: store listing proposal for the redesign (build 0.1.1141)** in `i18n/store-listing-2.0.md` on branch `claude/store-listing-2.0` (not main; hold until the upload ends): short and full descriptions in four languages with character counts; waits for Pini's approval.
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
- 30.11.2026: **Manager: Pini chose the new design's font (Heebo) for the iPhone too**, after four side-by-side simulator renders. Recorded in decision 91 (addendum 4) and `PLAN.md` G0.3.
  Part I1b (font chain, Dynamic Type, tokens, haptics helper) opened on a branch, brief `docs/handoff/2026-11-30-ios-i1b/BRIEF.md`; Monday not updated yet.
- 30.11.2026: **Design reviewer: X7 re-check (run 46427729083, `155e2d19`): GO.** The no-descent end sheet shows one top row (X and the sample tag), nothing stacked, in storesmoke 05 (store, night) and redesign4 16/17. No code changed.
- 30.11.2026: **Design reviewer: NO-GO on build 1128 (X6 did not fix it): `EmptyEnd` draws its own top over the day bar, so the sample tag still covers the date (storesmoke 05, redesign4 16/17).** Manager fixed the cause as X7 (`173cc77f`, branch `claude/prestore-x7`); DevOps makes the new final candidate and runs the full QA.
  The file Pini uploads is therefore the next build, not 1128; he was told not to upload anything yet.
- 30.11.2026: **DevOps: pre-store QA done (`docs/handoff/2026-11-30-prestore-qa/RESULT.md`).** Candidate 155e2d19: 21 of 23 parts green, store smoke and store gate green; redesign2/3 flaky on the CI emulator (waiver by the architect); redesign2 shows the film's native heap growing 80-105 MB per run (app finding). Test fixes are on `claude/prestore-r3`, not merged.
- 30.11.2026: **Design reviewer: X6 re-check on build 0.1.1128 (run 46421573132): NO-GO.** The date is still hidden; the sample pill comes from `EmptyEnd.kt`'s own top row stacked over the day bar, so the title rule of `77bb3e66` cannot see it. Fix sent to the manager. No code changed.
- 30.11.2026: **Manager: iPhone part I2a-1 (the painted mountain, picture stage) opened for a Sonnet builder; content wrote the Google Play "What's new" for 0.1.1128.** I2a-1: `session_017QrNw9BGDazMYddHeRgFue`, branch `claude/ios-i2a1`, brief `docs/handoff/2026-11-30-ios-i2a1/BRIEF.md`; notes (he, en, ru, ka, under 500 characters): `docs/handoff/2026-11-30-play-release-notes/README.md`.
  Final pre-store QA run 46421573132: 19 parts green, redesign5 red (the one-minute video not made in 720 s, emulator alive), redesign, redesign3 running; DevOps classifies, then the reviewer's X6 look and, if needed, the architect.
- 30.11.2026: **Content: Google Play "What's new" for build 0.1.1128 drafted in four languages** (`docs/handoff/2026-11-30-play-release-notes/README.md`, under 500 characters each, docs only). Pini pastes it in Play Console.
- 30.11.2026: **Android (Sonnet): food screen with a movable mountain (P.27) and the "+ meetup" pill (P.28) built on `claude/android-food-map`, not merged, not tested on a phone.** Village count bug fixed (village view had no geo: now 16 village, 9 mountain, tested on the real files); `Stage.framePoints`; emulator step in `redesign3` looked at (peek, mountain tab, place card).
- 30.11.2026: **Content: four food-map/meetup keys on branch `claude/content-food-map` (not main, so the store build stays).** `app.menu_meet_btn`, `menu_meet_btn_a11y`, `menu_grp_no_meet` (plural {n}), `map_north_a11y`; `check.py` green.
- 30.11.2026: **Manager: Pini answered the last three questions: the flight strip needs nothing back (no speed button), the food screen is built as the low draggable sheet, my days and records are good on his phone; he also asked me to stop updating his checklist page.** Recorded in decision 91 (addendum 3). Food builder opened on a branch; the store build 1128 stays untouched until he uploads it.
- 30.11.2026: **Manager: Pini accepted every recommendation on the iPhone adaptation (IP1, IP4, IP7, IP9), the food screen questions (tab, no switch, "+ meetup") and the Google Play timing; no extra credit.** Recorded in decision 91 (addendum 2) and `PLAN.md` G0.3.
  Open for him: the food screen as a low draggable sheet (FM1), the fonts (side-by-side simulator renders in progress), the flight strip speed button (explained; yes/no), and one phone check of my days and records.
- 30.11.2026: **Manager: Pini checked build 1110 on his phone: Kobi, the runs button and shelf chips, the run card, the ridge, the hints, the story and share, the far ring, the top pill and menu, the ski pass, the games page and the ticket-office buttons all look good.** Not reported: my days and records (P.23, P.24).
  Kobi is confirmed sharp, so the on-screen `kobi:` line of the test build can be removed (leftovers task after the store upload). The store build never had it.
- 30.11.2026: **Manager: X6 merged to `main` (`77bb3e66`, branch run 1127 green).** `DayTitleRules`: one line, the time range then the title word drop first, the date is never cut; not seen on a screen (CI only). The new build and the final QA run (DevOps) follow; the reviewer re-checks storesmoke 05 and redesign4 16/17.
- 30.11.2026: **Design reviewer: build 1110 re-check says NO-GO on one new item, X6.** X1 to X5 fixed; after the X4 fix the "day on the mountain, example" tag hides the start of the date in the day top bar ("1.2026"), after every recording. New Sonnet builder on `claude/android-prestore-x6`; a new build and a final QA run follow.
  QA picture of run 46414203127 (app code equals 2cb16770): core and phone green; redesign5 loses its emulator after the video encode (DevOps proving it); redesign3 has one stale check (the reminder step; shot shows the new design correctly).
- 30.11.2026: **Design reviewer: re-check of build 1110 (main `2cb16770`, `review-release-2.md`).** X1 to X5 fixed (top pill in large text and English, my days 11,090, X over the day title, share card). New blocker X6: in the day top bar the sample-day tag now covers the date ("1.2026"), store build, after every recording. NO-GO on X6 only; story screen and ru/ka pill not verified. No code changed.
- 30.11.2026: **Manager: Pini asked to see the iPhone font choice before deciding** (new design font vs the iPhone system font, side by side, on a new-design screen). A Sonnet builder renders both in the iOS simulator on a throwaway branch (`claude/ios-fontlab`, never merged); images go to Pini; his answer unblocks I1b.
- 30.11.2026: **Manager: Pini approved the iPhone haptics rule (IP3) and asked why the fonts.** Answered: Heebo is alignment with the approved design (cost about 120 KB), the system font is the alternative; his answer unblocks part I1b.
  He also asked which open questions need the canvas first: the iPhone five (IP1, IP4, IP9 worth viewing) and the four food-screen ones (FM1 to FM4); the rest are general.
- 30.11.2026: **Content: iPhone parity gate G0.5 done (`726bd87f`).** All 2157 keys complete in he/en/ru/ka; `app.a_delete_more` added, two stale dock keys fixed; iPhone-only wording drafted in `docs/handoff/2026-11-30-ios-parity/content-draft.md`, entered after Pini approves the iPhone boards.
  Gap for part I2: `tools/build-ios-strings.py` skips the ten `poc.*` keys (peak badge, live, painted, hint); the stage needs them (noted in PLAN).
- 30.11.2026: **Content: iPhone parity gate G0.5 checked (manager request).** All keys exist in four languages with consistent plural and placeholder sets; added `app.a_delete_more` (app wording), repurposed stale `app.sr_dock_village` ("תפריט.") and `app.sr_dock_find` (runs button); iPhone-only wording drafted in `docs/handoff/2026-11-30-ios-parity/content-draft.md`, not entered. `check.py` green.
- 30.11.2026: **Manager: Pini answered the three iPhone questions (yes) and checked three Android fixes on his phone.** The iPhone opens on the mountain like Android, the language choice is in "me", version 1.1 is released (decision 91 addendum, PLAN G0.3, Apple row).
  Phone-checked and good: food screen (P.27 bug part), Hebrew run card (P.29), share video (P.26). Six IP00 questions, fonts, upload timing and the pre-season pill are still open for him.
- 30.11.2026: **Android (Sonnet): X5 on `claude/android-prestore-fixes`: share video mode shows the film's own scene frozen (whole day, words in place) before the tap instead of the 4:5 still cropped to 9:16; the scene is built when video mode opens.** Not merged, not tested on a phone.
- 30.11.2026: **Android (Sonnet): X1 to X4 on `claude/android-prestore-fixes`, not merged, not tested on a phone.** Top pill grows with font (min height, title 2 lines, subtitle dropped first), weather word dropped before the season or at 1.3x; my-days totals 2x2 from 1.3x and numbers shrink instead of cutting; day top bar title padded 44 dp. Share video: only a still exists in the artifacts, not checked.
- 30.11.2026: **Design reviewer: second release pass says NO-GO for `fbdcc72d` on four layout bugs (`design/redesign/review-release-2.md`).** X1 top pill in large text, X2 top pill in English, X3 "my days" totals cut in large text, X4 day screen title under the X; the rest checked and fine (hints, Kobi, run card, shelf v2, trip, ski pass, food, group). DevOps early triage: 20 of 24 parts green, redesign3 and redesign4 stale scripts fixed, store,lang and redesign5 infra; a fix builder is opened, then the final run and the reviewer's re-check.
- 30.11.2026: **Design reviewer: release go/no-go, second pass (`design/redesign/review-release-2.md`, run 46393814457, store candidate `fbdcc72d`).** NO-GO on four small layout fixes: top pill unreadable in large text and cut in English, "my days" cuts 11,090 to 11,0 in large text, the X covers the first letter of the day screen title (store build). Story screen not shot (`store,lang` shots empty); hints, tile, Kobi fix, recording, village and night fine. No code changed.
- 30.11.2026: **Manager: Kobi fix merged to `main` (`fbdcc72d`), build 0.1.1105 published (preview and store, no tester lines).** Branch android and android-qa `kobi` were green; the emulator shots show the Kobi side turning and the compass above the card. Main android run 1105 green, core QA on it in progress; not tested on a phone. Pre-store full QA continues with DevOps.
- 30.11.2026: **Android (Sonnet): Kobi side compass and pill now sit 12 dp above the run card's top and follow it (measured with `onGloballyPositioned`); closed card keeps the designed place.** Branch `claude/android-kobi-render`, android-qa `kobi` run 46392057744 and android run 46392058566 green; not merged, not tested on a phone.
- 30.11.2026: **Android (Sonnet): Kobi side render fixed on `claude/android-kobi-render` (android-qa part `kobi`, run 46389734997 green), not merged.** Cause: `faceFor` compared the seen share of the run (1.0 on both faces) and a tie went to the front, so the tag never turned; the picture and decode were fine. Tie now goes to the face that draws the run longer (395 vs 128 pt). Not tested on a phone.
- 30.11.2026: **Manager: iOS I1a merged to `main` (`72d918a6`; branch runs iOS 46389838161 and Android 46389838136 green).** Row set to free. The designer's iPhone boards `IP00`-`IP9` (canvas v103) are in `main`, six yes/no questions wait for Pini; the architect is asked about four system items (stop App Intent, SKIPASS sheet, Photos add-only, stage camera with a sheet). Next after Pini: I1b and I2a.
