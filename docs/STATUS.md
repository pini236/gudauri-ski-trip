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
| iOS: I2b (live Metal stage) | `app/ios/Gudi/Map3D/`, `Gudi/Stage/LiveStage.swift`, `StageSwapper.swift`, `GudiDomain/Stage/` (live rules), `app/ios/qa/shots/live.txt` | free (merged to `main` 30.11.2026 as `d71f4862`; last session `session_017QrNw8oM6ikF218PPDv1VT`) | | Report `docs/handoff/2026-11-30-ios-i2b/REPORT.md`: open are 30 fps, the ring shadow on a phone, the runs/lifts drape in the shader, and wiring `takeSnapshot` and `StageSwapper` into the shell (I3 session 2) |
| iOS: I3 (mountain-first shell) | `app/ios/Gudi/App/AppModel.swift`, `GudiApp.swift`, `Gudi/Shell/`, `app/ios/qa/shots/shell.txt` | free (session 1 merged to `main` 30.11.2026 as `e9619951`, behind the DEBUG `ShellFlag`; last session `session_017QrNw77TCtYJfuhtFdARx5`) | | Left for later sessions: compass and mode hint (after I2b), food/days tiles (I7/I8), Dynamic Island (I8), weather icon code, real-fix where-am-I test, hint glide, VoiceOver order. `AppModel`/`GudiApp` are now open to I4 to I8 builders: register a row first |
| iOS: I3 session 2 (shell wiring) | `app/ios/Gudi/App/AppModel.swift`, `GudiApp.swift`, `Gudi/Shell/`, `app/ios/qa/shots/shell.txt` | free (merged to `main` 30.11.2026; last session `session_017QrNw8W9yzW6jVmCjvDDLT`) | | Sole owner stays the shell: when I4, I5, I6 merge, a shell session wires their entry views (`RunShelfView`, `RunsButton`, `RunCardView`, `StationSheet`; `GroupSheet`, `GroupGate`; the I5 views). Open: Kobi tag and rotate hint need picture-stage calls |
| iOS: I3 session 3 (wire I4, I5, I6 into the shell) | `app/ios/Gudi/App/AppModel.swift`, `GudiApp.swift`, `Gudi/Shell/`, `app/ios/qa/shots/shell.txt` | free (merged to `main` 1.12.2026; last session `session_017QrNw9LSrp6QyAvfcRTWPo`) | | Report `docs/handoff/2026-11-30-ios-i3c/REPORT.md`: open are `RunsButton` in the dock, station tap and meetup flag (stage calls), Kobi tag, rotate hint, lifts pages, "+ meetup" pill, `ReminderPermission`; a later shell session picks them up; sole owner stays the shell |
| iOS: I8 (ski day screens) | `app/ios/Gudi/DayRec/` screens, `app/ios/qa/shots/dayrec.txt`, `GudiDomain` day rules | free (merged to `main` 1.12.2026; last session `session_017QrNw5uR8iqSHdyjHme27c`) | | Open: painted-mountain windows and day map (stage call), day ridge page, recorder and no-descent save wiring, a "recording" word key for the pill (content), Android `LiveStageTest` reading `live-stage.json`; the shell wires the entry views named in the log line |
| iOS: I5b (place and flight sheets, full trip form, StoreKit fallback) | `app/ios/Gudi/Trip/`, `Skipass/`, `Season/`, place and flight views, `app/ios/qa/shots/trip.txt` | free (merged to `main` 1.12.2026; last session `session_017QrNw6ooKnvRrPW7tRHbEw`) | | Report `docs/handoff/2026-12-01-ios-i5b/REPORT.md`: the shell wires `TripFormScreen(live: true)` and `PassEditor(edit:live: true)`; open: the StoreKit fallback in a simulator, device, VoiceOver |
| iOS: I3 session 4 (wire I5b, I6 and I8 entry views into the shell) | `app/ios/Gudi/App/AppModel.swift`, `GudiApp.swift`, `Gudi/Shell/`, `app/ios/qa/shots/shell.txt` | free (merged to `main` 1.12.2026; last session `session_017QrNw8whtGe7sAxXfVqYf3`) | | Wired: live trip form, lifts list and panel, reminders question, under `#if DAYREC` the recording pill, dock record button and hold-to-finish. Open: per-activity sheets and `NoDescentEnd` (I8b builds the feed), lift panel run colour swatch, ru pill truncation, `RunsButton` in the dock, station tap, meetup flag, Kobi tag, rotate hint, "+ meetup" pill; sole owner stays the shell |
| iOS: I9 (story, share, painted-mountain windows) | `app/ios/Gudi/DayRec/` story and share files, `app/ios/qa/shots/story.txt`, story/share rules in `GudiDomain` | free (merged to `main` 1.12.2026; last session `session_017QrNw7ZmFP9gut4x42BszQ`) | | Entry view `StoryFlow(start:sample:onSeeMountain:onBack:)`; `MountainWindow` is ready for the day map, my-days tiles and records. Open: records page, device and encoder speed, saved/failed states in motion, localized `NSPhotoLibraryAddUsageDescription` (InfoPlist.strings, English only now) |
| iOS: I8b (live activity feed, day map) | `app/ios/Gudi/DayRec/`, `GudiDomain/DayRec/`, `app/ios/qa/shots/dayrec2.txt` | free (merged to `main` 1.12.2026; last session `session_017QrNw6uxQKQEDVJctQvg4c`) | | Done: `DayRec.Feed`, `DayRecorder.feed`, `DayMapCard`. Open slices 3 and 4 went to I8c; the shell wires `DayRecorder.feed.stage(now:nearLift:)` to the per-activity sheets (`nearLift` via `LiveStageRules.nearBoarding`) |
| iOS: I8c (ridge, timeline, My days windows, records page) | `app/ios/Gudi/DayRec/`, `GudiDomain/DayRec/`, `app/ios/qa/shots/dayrec3.txt` | free (merged to `main` 1.12.2026; last session `session_017QrNwALtgmcjcdTbvnwBSo`) | | Entry views for the shell: `DayRidgeLoader(start:sample:onShare:onBack:)`, `RecordsLoader(onOpenDay:onRecord:onBack:)`, `DescentQuiet`, `StopWarningOverBreak`, `AutoStopLabel`. Open: ride film from a descent, ridge page "Example" badge at AX2, device and VoiceOver |
| iOS: I3 session 5 (shell leftovers that need the stage) | `app/ios/Gudi/App/AppModel.swift`, `GudiApp.swift`, `Gudi/Shell/`, small additions in `Gudi/Stage/`, `app/ios/qa/shots/shell.txt`, `stage.txt` | free (built on `claude/ios-i3e`, waits for the manager's merge; last session `session_017QrNw8WTbQUKboHtRdc4GP`) | | Done: runs button with window, station tap and ring, meetup flag, Kobi tag, rotate hint, break card, lift swatch colour, pill wrap. Open: standing/walking/near-lift sheets (need the day's four numbers from the recorder), `NoDescentEnd`, run-done card, compass hint, Kobi line tap |
| iOS: I4b (run card leftovers) | `app/ios/Gudi/Runs/`, `GudiDomain/{RunCard,Shelf}/`, `app/ios/qa/shots/runs.txt` | free (merged to `main` 1.12.2026; last session `session_017QrNw5xYewBc3GnuhLDAMh`) | | Done: open card height and conditions block, 14 packaged run-button thumbs (20 KB), ride button from the film line, `RunRideStrip` and `FilmClock` rules. For the shell after I3e: `RunCardView` `onRideStart(FilmLine)`, `onRideMove(Float)`, `onRideEnd(Bool)` and `WeatherNow` for the conditions; open: the shelf opening flight (no stub), a ru closed-card shot, device |
| iOS: batch 2 fixes (I4 R1-R4, I5 T1, I6 P1) | `app/ios/Gudi/Runs/`, `Trip/`, `Skipass/`, `Season/`, `Weather/`, `Group/`, `Meet/`, I6 lifts views, `app/ios/qa/shots/runs.txt`, `trip.txt`, `people.txt` | free (merged to `main` 1.12.2026; last session `session_017QrNw6Kg94rzKChU1t6vUu`) | | R4 (ru closed badge) not seen in a shot: add a ru closed-card shot in the next runs part; blank QA shots are a cold-launch flake (DevOps: retry a blank capture) |
| iOS: I4 (runs: shelf, runs button, run card) | `app/ios/Gudi/Runs/`, `Map/RunPanel.swift`, `app/ios/qa/shots/runs.txt` | free (merged to `main` 30.11.2026; last session `session_017QrNwABshcAMSAQYTHHBk2`) | | Open: opening flight animation, conditions block, ride film, packaged thumbs; the shell wires `RunShelfView`, `RunsButton`, `RunCardView`, `StationSheet`. Design note for the designer: the sun chip header reads "In the sun now" twice (copied from Android) and a card caption is cut to one line |
| iOS: I5 (trip, ski pass, season, weather) | `app/ios/Gudi/Trip/`, `Skipass/`, `Season/`, `Weather/`, `Home/TripPass.swift`, `Home/Pass.swift`, `app/ios/qa/shots/trip.txt` | free (merged to `main` 30.11.2026; last session `session_017QrNw7KjQJ1YmHqFgUbQFc`) | | Open for a later I5 part: place and flight sheets and the full trip form in the new look, the StoreKit fallback link; the shell wires `LiveSkipassView`, `LiveSeasonSheet`, `LiveTripPassView`, `WeatherIcon` |
| iOS: I6 (people: group, meetups, lifts pages) | `app/ios/Gudi/Group/`, `Meet/`, group parts of `Account/`, `app/ios/qa/shots/people.txt` | free (merged to `main` 30.11.2026; last session `session_017QrNw7NPspVPHmQ7GGqCRS`) | | Report `docs/handoff/2026-11-30-ios-i6/REPORT.md`: open are the meetup flag on the mountain, the meeting-point steps restyle; the shell wires `GroupSheet`, `GroupGate`, `Invitation`, `InviteView`, `MeView`, the lifts views |
| iOS: stage fixes (S1, L1, L2) | `app/ios/Gudi/Stage/`, `Map3D/`, `GudiDomain/Stage/`, `app/ios/qa/shots/stage.txt`, `live.txt` | free (merged to `main` 1.12.2026; last session `session_017QrNw7ZpDq3qtfzUdqqn8n`) | | Open: device and 30 fps (overlay ray test cost), the Kobi-side run choice in motion; the design reviewer re-looks before any TestFlight |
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
- 1.12.2026: **Manager: iPhone I3e merged to `main` (manual run 46588801628 `variant=dayrec shots=shell,stage` green on `449a934`; the merge with I4b was resolved in `RunsButton` and the shell now loads the packaged run thumb first, the hero cut stays the fallback; merged-result run recorded in the merge commit); iPhone implementation 17.25 of 19 units = 91%** (+0.5: station tap, meetup flags, Kobi tag, runs button in the dock, rotate hint). Left: the film and opening-flight stage calls, the I8c/I9 entry wiring, the per-activity sheets (the recorder needs to expose day numbers), compass hint, I10, I11, I7.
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
- 1.12.2026: **Manager: iPhone builder I3e started (`session_017QrNw8WTbQUKboHtRdc4GP`, brief `docs/handoff/2026-12-01-ios-i3e/BRIEF.md`) for the shell leftovers that need the stage: runs button in the dock, station tap, meetup flag, Kobi side tag, rotate and compass hints, per-activity sheets wiring, lift panel swatch colour.** Runs in parallel with I8c (DayRec); main iOS run on the I3d merge was green.
- 1.12.2026: **Design reviewer batch 3 (`design/redesign/review-ios-batch3.md`): I5b, I8, I9, shell session 4 and the I8b day map all GO, with fixes D1 (quiet descent has no run name), D2 ("Hold to finish" drawn as an empty box, not the filled button), S2 (share sheet does not grow at AX2), M1 (day map text does not grow at AX2).** D1, D2, S2, M1 go to the I8c builder as its first commit; the lift panel run swatch colour (placeholder) is open for the shell/lifts owner. Batch 2 findings P1 and R2 confirmed fixed.
- 1.12.2026: **Design reviewer: iPhone batch 3 (`design/redesign/review-ios-batch3.md`).** I5b GO (T1 fixed); I8 GO with two fixes (quiet descent has no run name; "hold to finish" drawn as an empty frame); I9 GO with one fix (share sheet does not grow at AX2); shell 4 GO (batch 2 P1 and R2 fixed); I8b GO with one fix (no growth at AX2). No code changed.
- 1.12.2026: **Manager: iPhone builder I8c started (`session_017QrNwALtgmcjcdTbvnwBSo`, brief `docs/handoff/2026-12-01-ios-i8c/BRIEF.md`) for the day ridge and timeline, My days windows, the records page and the 55/60 minute warning view.** I3d and I9 main iOS runs: I9 green, I3d pending.
- 1.12.2026: **Manager: iPhone I8b merged to `main` (live feed and the day map; slices 3 and 4 go to I8c); iPhone implementation 16.0 of 19 units = 84%** (+0.25). Left: I8c (ridge and timeline, My days windows, records page, 55/60 minute warning), I10, I11, I7, shell wiring of the feed to the per-activity sheets and the other shell leftovers.
- 1.12.2026: **iOS I8b (Sonnet), branch `claude/ios-i8b`: live activity feed (`DayRec.Feed`, fixture `live-feed.json`, `DayRecorder.feed`) and the day map on the painted mountain in the day screen (`DayMapCard`), behind `#if DAYREC`.**
  Not done yet: ridge page and timeline, My days windows, records page; the shell wires `feed` to the per-activity sheets.
- 1.12.2026: **Manager: iPhone shell session 4 merged to `main`; iPhone implementation 15.75 of 19 units = 83%** (+0.25: the lifts pages and the recording entry are reachable in the shell). Left: I8b (building), I10, I11, I7, the shell leftovers that need stage calls (runs button hero, station tap, meetup flag, Kobi tag, rotate hint), the per-activity sheets wiring after I8b.
- 1.12.2026: **iOS I3 session 4 (Sonnet), branch `claude/ios-i3d`: trip form live, lifts list and panel sheets, reminders question (U01) before the system prompt, recording pill, dock record button and hold-to-finish sheet (DAYREC).** Not wired: per-activity sheets and `NoDescentEnd` (the recorder has no live activity feed), `rec_word` for the pill, the ru/ka "..." nit (not found in the I3c report), "+ meetup" pill (the pane's own button exists). Gate: manual `variant=dayrec shots=shell` runs 46567747248 and, with the new shots (lifts, ask, rec, finish), 46570522711 green on `3989f4c`, shots viewed; no device or VoiceOver check.
- 1.12.2026: **Manager: iPhone builder I8b started (`session_017QrNw6uxQKQEDVJctQvg4c`, brief `docs/handoff/2026-12-01-ios-i8b/BRIEF.md`): the recorder live activity feed, day end screen and day map, ridge and timeline, My days windows and the records page.** I9 session archived; main iOS run on the I9 merge pending.
- 1.12.2026: **DevOps: film memory diagnostic (manual redesign2 runs on throwaway branches `claude/ci-film-memdiag*`, nothing merged).** Native heap +90 MB per film and the same on the 0.1.1141 commit `cb719f18` and with `swangle_indirect`; leaked native allocations about 24 KB each, Graphics 0; no call sites (heapprofd and malloc-debug gave none).
- 1.12.2026: **Manager: iPhone I9 merged to `main`; iPhone implementation 15.5 of 19 units = 82%** (I9 credited 1.5 of 2: records page, day map and my-days tiles still to use `MountainWindow`). Left: shell session 4 (building, shots under review), I10, I11, I7, the recorder live activity feed, the I8 leftovers (day map, ridge page), the I3c leftovers.
- 1.12.2026: **iOS I9 (Sonnet): story and share built on `claude/ios-i9` behind `#if DAYREC`: painted-mountain window, `DayPaint` port, story page and player, share picture and sheet, `AVAssetWriter` video with `Mp4Meta` check, Photos add-only, QA routes `story:*` and 15 shots.**
  Entry view for the shell: `StoryFlow(start:sample:onSeeMountain:onBack:)`; the day map, my-days tiles and records windows can now use `MountainWindow`. Gate: manual run 46568565875 green (after one XcodeGen download flake, re-run); 15 shots seen (he/en/ru/ka, AX2, night). Not done: records page, device and encoder-speed check, ru/ka Info.plist text (English only).
- 1.12.2026: **iOS shell session 4 (Sonnet), branch `claude/ios-i3d` (not merged yet): live trip form, lifts list and panel from the pill and menu tile, reminders question, and under `#if DAYREC` the recording pill (tap opens hold-to-finish) and the dock record button; manual `variant=dayrec shots=shell` run 46567747248 green on `1b0e1c8`.** Not wired: the per-activity sheets and `NoDescentEnd` (the recorder has no live activity feed, see ROADMAP), `app.rec_word` word, "+ meetup" pill. The builder is looking at the shots before the merge.
- 1.12.2026: **Manager: two more iPhone builders started: I9 (story, share, share video, painted-mountain window view; architect ruling (h) already covers the encoder) and shell session 4 (wires I5b, I6 leftovers and I8 entry views); briefs `docs/handoff/2026-12-01-ios-{i9,i3d}/BRIEF.md`.** Main iOS run 46565353379 (`4e0494a9`) green; the red one on `05f9d2ad` was an XcodeGen download failure.
- 1.12.2026: **iOS I5b (Sonnet) merged to `main`: place and flight sheets, the full trip form (`TripFormScreen(live: true)`, `PassEditor(edit:live: true)`) and the StoreKit fallback (web link when the store sheet fails to load) in the new look, behind the `trip:*` QA routes (store build unchanged).**
  Gate: manual `shots=trip` run 46563102054 (app tests, 29 shots) green on `611ed72`; the last commit is the report. Not seen: the fallback in a simulator, device, VoiceOver, reduce motion. **iPhone implementation 14.0 of 19 units = 74%** (I5 credited in full). Report `docs/handoff/2026-12-01-ios-i5b/REPORT.md`.
- 1.12.2026: **DevOps film-memory diag (run 46562490559): the growth is malloc native memory counted unreachable (140 to 818 MB, about +90 MB and 3300 allocations per film), not GL surfaces (Graphics row 0); Java heap flat.** Next: malloc-debug stacks on the film branch and the same metric on the 0.1.1141 store commit `cb719f18` (is the leak in what Google reviews?). Builder stays parked.
- 1.12.2026: **Content: key `app.rec_word` (he מקליט / en Recording / ru Идёт запись / ka იწერება) merged to `main` for the iPhone recording pill when no time is shown (I8); ru and ka marked for native review.** The shell owner wires it with `RecordingPill`.
- 1.12.2026: **iOS I8 (Sonnet): ski day screens merged to `main`, all behind `#if DAYREC` (the store build is unchanged): `LiveStageRules` with the shared fixture `live-stage.json` and tests, standing, walking and near-lift sheets, break card, run-done card, recording pill, hold-to-finish, record dock button states, the no-descent end screen, My days v2 (trip card, day cards, junk days hidden, records sheet, sample day), QA routes `dayrec:*` and 25 shots.**
  Gate: manual run 46561970197 (`variant=dayrec shots=dayrec`) green on `b50a462`; Linux core and gates green. Not done: painted-mountain windows and the day map (need a stage call), the day ridge page, wiring to the recorder and the no-descent save, Android `LiveStageTest` does not read `live-stage.json` yet; a "recording" word key for the pill is missing (shows `rec_sign`); no device, VoiceOver or 30 fps check. Entry views for the shell: `StandingSheet`, `NearLiftSheet`, `BreakCard`, `RunDoneCard`, `RecordingPill`, `HoldToFinish`, `RecordDockButton`, `NoDescentEnd`, `MyDaysScreen`.
- 1.12.2026: **Manager: iPhone I8 merged to `main`; iPhone implementation 13.75 of 19 units = 72%** (I8 credited 1.5 of 2). Left: I5b (built, awaiting its report), I9, I10, I11, I7, shell wiring of I5b/I8 entries and the I3c leftovers, the I8 leftovers (day map, ridge page, recorder wiring).
- 1.12.2026: **Manager: Android film memory, second table: no change (+93 MB native heap per film, 59 to 959 MB, run 46542787721).** The builder found the harness keeps the live model open from boot, so a film creates no new GL context; growth is inside the film (160 to 238 MB) and between films (+48 MB), Java heap flat. It cannot split it without a native profile; DevOps asked for one run with `dumpsys meminfo` (EGL/GL mtrack) and heapprofd on `claude/android-film-memory`. Working theory: emulator software-GL surfaces counted as native heap (Pini's phone showed no problem on 0.1.1141). The builder is parked until the profile; no stronger model yet.
- 1.12.2026: **DevOps: `ios.yml` retries a blank screenshot (cold-launch flake) up to twice, then fails (manual run 46556232972 green, branch `claude/ci-ios-shots-retry`, merged to `main`).** Blank = PNG under 0.8% of its pixel count in bytes; capture-only change, no gate loosened.
- 1.12.2026: **Manager: two more iPhone builders started, I8 (ski day screens, behind `#if DAYREC`) and I5b (place and flight sheets, full trip form, StoreKit fallback); briefs in `docs/handoff/2026-12-01-ios-{i8,i5b}/BRIEF.md`.** DevOps asked to retry blank captures in `ios.yml`. I7 waits for Pini, I9 after I8, I10 after the screens, I11 last.
- 1.12.2026: **iOS batch 2 fixes (Sonnet) merged to `main`: R1 sun/open header said once (`Shelf.groupTitleLeads`), R2 the QA run card gets the packaged videos (Tatra 2 shows 3), R3 shelf card and strip follow Dynamic Type, R4 badge on one line, T1 trip fields wrap to two lines, P1 `LiftRules.runsFrom` shows named runs only.**
  Gate: manual run 46549270463 (`shots=runs,trip,people`) green on `e44e327` (the last commit is docs only), re-run 46552958349 (`shots=runs`) green; R1, R2, R3, T1, P1 seen fixed in the shots. R4 not seen (the ru shot has no closed card); blank shots are a cold-launch flake (the workflow shoots at a fixed 6 s). No device, VoiceOver or 30 fps check.
- 1.12.2026: **Manager: iPhone batch 2 fixes merged to `main`; iPhone implementation stays 12.25 of 19 units = 64%.** Next: the reviewer re-looks at I4 and I6 (R4 needs a ru closed-card shot), then I5b, I8, I9, I10, I11, I7.
- 1.12.2026: **Manager: batch 2 fixes manual run 46549270463 (`shots=runs,trip,people`, `e44e327`) is green; the builder is reading the shots before the merge.** Android film memory builder waits for run 46549353524 (second mem table).
- 1.12.2026: **iOS I3 session 3 (Sonnet): the I4, I5 and I6 screens wired into the shell behind the DEBUG `ShellFlag`: the dock runs button opens the shelf, a chosen run opens the run card, ski pass, pre-season pill, trip pass, "me", group sheet or gate (no group), invitation and invite sheets (one at a time), weather icon in the pill; merged to `main`.**
  Gate: manual `shots=shell,runs,trip,people` run 46541997428 green on `e8f6123`, and `shots=shell` run 46549342821 green on `c58b952` (the last shell commit; the report commit is docs only). Not done: `RunsButton` in the dock (hero picture not wired), station tap and the meetup flag need picture-stage calls, Kobi tag, rotate hint, lifts pages, "+ meetup" pill, `ReminderPermission` wiring, ru/ka `...` nit; no device, VoiceOver or 30 fps check. Report `docs/handoff/2026-11-30-ios-i3c/REPORT.md`.
- 1.12.2026: **Manager: iPhone I3c merged to `main`; iPhone implementation 12.25 of 19 units = 64%** (I4 and I6 credited +0.25 each for being reachable in the shell). Left: batch 2 fixes (building), I5b, I8, I9, I10, I11, I7, and the I3c leftovers.
- 1.12.2026: **Manager: three builders (I3c, batch 2 fixes, Android film memory) had ended their turns while waiting for CI and were idle; woken by message at 01:00Z with their results (I3c manual run 46541997428 green, batch 2 compile 46543353415 green, film memory android-qa 46542787721 green).** Lesson: a builder that ends its turn on a pending run is never woken; builders are told to keep a background wait open. Main iOS run 46542687655 (stage fixes merge) is green.
- 1.12.2026: **Manager: the iPhone batch 2 fix builder finished the code (`claude/ios-b2fixes`, waiting for its compile and one manual run).** It found that Android has the same doubled sun-chip header; recorded in ROADMAP small items for the Android leftovers builder.
- 1.12.2026: **Design reviewer batch 2 (`design/redesign/review-ios-batch2.md`): stage fixes GO; I4 NO-GO (R1 doubled sun header, R2 videos not reaching the card, R3 AX2 shelf card cut, R4 Russian badge wraps); I5 GO with one fix (T1 AX2 trip card cut); I6 NO-GO on one fix (P1 raw map id listed as a run).** A fix builder was started for all of them (brief `docs/handoff/2026-12-01-ios-b2fixes/BRIEF.md`). No code changed by the reviewer.
- 1.12.2026: **Design reviewer: iPhone batch 2 (`design/redesign/review-ios-batch2.md`).** Stage fixes S1/L1/L2 GO; I4 runs NO-GO (double sun header, card says no videos, shelf card cut at AX2, ru "Закрыто" wraps); I5 GO with one fix (trip card cuts date and flight at AX2); I6 NO-GO on a raw map id "u1259783829" shown as a run name. Two shots were blank. No code changed.
- 1.12.2026: **Manager: the design reviewer was asked for batched look #2 (`design/redesign/review-ios-batch2.md`): stage fixes re-look, I4, I5, I6 shots from the manual runs above.** Stage fixes merged (`4fc17b8`), percentage unchanged at 62% (fixes add no part). Shell wiring I3c is building.
- 1.12.2026: **iOS stage fixes S1, L1, L2 (Sonnet) merged to `main`:** the live overlay, framing and gestures used 40 degrees field of view while Metal draws at 50 (now one value `fov_deg`), the framing uses the drawn lines, points behind terrain are hidden (overlay-side 12-step ray test, no shader pass), the live run sign was added, and S1 (the sign layer shrank to the sign at night) is fixed with a 12 pt clamp and `StageSignRules` tests.
  Gate: manual runs `shots=live` 46539905037 and `shots=stage` 46537081942 green on `8b0fba6` (the last commit is docs only). Not tested: device, 30 fps (the ray test reads about 12 elevation samples per drawn point), the Kobi-side run choice in motion. The design reviewer re-looks before any TestFlight.
- 30.11.2026: **Manager: iPhone I4 merged (62%); shell wiring session I3c started (`session_017QrNw9LSrp6QyAvfcRTWPo`, brief `docs/handoff/2026-11-30-ios-i3c/BRIEF.md`) to wire I4, I5, I6 into the shell.** Stage fixes (S1, L1, L2) still building; the I4 sun-chip header duplicate text and a one-line caption are for the designer.
- 30.11.2026: **iOS I4 (Sonnet): runs part (shelf v2 with six chips, strip and big-number cards; runs button with the hero-picture window; run card with RTL profile, foot row, videos, one-axis lock and run-to-run swipe; from-the-station sheet; `CardNav` rule with tests) merged to `main`, behind the `runs:*` QA route.**
  Gate: manual `shots=runs` run 46534769681 (app tests, 15 shots) green on `615b3da` (the last commit is docs only). Open: opening flight animation, conditions block (needs the I5 weather view wired), ride film, packaged thumbs (crop of the hero picture for now), swipe and pull gestures untested (static shots), device and 30 fps. Report in the branch STATUS row and PARITY.
- 30.11.2026: **Manager: iPhone I4 merged to `main`; iPhone implementation 11.75 of 19 units = 62%** (I4 credited 1.5 of 2). Left: stage fixes (building), shell wiring of I4/I5/I6 entry views, I5b, I8, I9, I10, I11, I7.
- 30.11.2026: **Manager: iPhone I6 merged to `main` (`280a049`); iPhone implementation 10.25 of 19 units = 54%** (I6 credited 1.5 of 2). Left: I4, stage fixes, shell wiring of I4/I5/I6 entry views, I5b, I8, I9, I10, I11, I7.
- 30.11.2026: **iOS I6 (Sonnet): people part (rules with shared fixtures `people-rules` and `meet-flag`, group sheet, gate, invitation, invite, me and sign-in, lifts sheet/panel/station sheet, meet picture 4x5, reminder question) merged to `main`, behind the `people:*` QA routes.**
  Gate: manual `shots=people` run 46531501996 (app tests, 22 shots) green on `989c578` (the last commit is docs only); Linux core and compile-only green. Open: the meetup flag on the mountain, the meeting-point steps restyle, no device or AX pass. Report `docs/handoff/2026-11-30-ios-i6/REPORT.md`.
- 30.11.2026: **iOS I5 (Sonnet): lanyard ski pass with tiles 1 to 14 and the ticket-office buttons (Apple Maps, StoreKit sheet; no query scheme, so no `project.yml` change), `WeatherIcon(code:)`, the pre-season sheet, the trip pass with its stub, native date and five-minute pickers, day limit 14; merged to `main`, behind the `trip:*` QA routes.** Gate: manual `shots=trip` run 46527688732 (app tests, 19 shots) green on `ce4b0d5` (the last commit is the report). Not done: place and flight sheets and the full `TripFormScreen` keep the old look, no StoreKit fallback link, no device, VoiceOver or reduce-motion pass. Entry views for the shell: `LiveSkipassView`, `LiveSeasonSheet`, `LiveTripPassView`, `WeatherIcon`. Report `docs/handoff/2026-11-30-ios-i5/REPORT.md`.
- 30.11.2026: **Manager: iPhone I5 merged to `main` (`f28a00d`); iPhone implementation 8.75 of 19 units = 46%** (I5 credited 0.75 of 1). The shell wires its entry views later.
- 30.11.2026: **Manager: iPhone I3 session 2 merged to `main` (`2c3142aa`); I3 is whole; iPhone implementation 8.0 of 19 units = 42%.** Reviewer finding H1 (AX2) is fixed in it; S1, L1, L2 are with the stage-fix builder; I4, I5, I6 are building (I4 waits for a Mac compile).
