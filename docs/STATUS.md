# Work status

**This document is mandatory for everyone working in the repo: read it before starting, and update it before finishing.**
The full rules are in `CLAUDE.md`, in the section "Mandatory for everyone working in the repo".

Last updated: 30.11.2026 (decision 91: the order of the next big tasks, Android bug fixes first, the promo video last; the weekly usage limit lifted; earlier 2.11.2026: round 21 on the site, route name by name, Gudauri data fixes; earlier 30.10.2026: decision 76: speed measurement and ski tracking; decision 75: the short link to the app, `/app`; decision 72: round 26, the Google Play sign; decision 71: iOS starts now, in the cloud; Apple: the guide to the account and the App Store, `docs/APPLE.md`; decision 69: round 24, like the official map, approved; decision 68: prototype of several ski resorts, Sölden on the site; decision 67: the map is not on the home screen; decision 66: infrastructure is a DevOps person; decision 65: round 20 approved; decision 64: no source/certainty in the panel; decision 63: no panorama; decision 62: round 18 approved; decision 61: vision for every ski resort; decision 60: store page and the "קבוצה" sign unchanged)

## Who is working on what now

**Mandatory (decision 45):** before starting work on an area, check here. Area taken: do not enter, send a message to the session that holds it. Area free: register the session and push to the main branch before starting. When done, return it to "free". The full rules are in `CLAUDE.md`, rule 11.

| Area | Folders | Who is working now | Session id | On what |
|---|---|---|---|---|
| Site | `site/`, `tests/`, the site's `tools/build-*` free (last session: `session_017QrNw9uUUH47AzK3jXibqU`) ; the feasibility session (buildings) only in `buildings3d.js` and `buildings.json` | `session_017QrNwACAZiKEHHSCgbVj19` (buildings) | (2.11.2026) Round 21 on the site merged, including the open end (`open`). The buildings in 3D behind `?b3d=1` (decision 77), in `site/js/buildings3d.js` and `site/data/buildings.json` only: the western cluster, roads and signs |
| Android | `app/android/` | UX pass part 1 (the menu), Sonnet, branch `claude/android-ux-part1`, shared with the other UX-pass part sessions (files: `redesign/LiveShelf.kt`, `LiveVillage.kt`, new menu file) (27.11.2026); otherwise free (last session: `session_01Gpr4L7H5gxaycQcxMRD5cE`; 22.11.2026 `is_internal` and `install_channel` in measurement, see the log; the POC code in `src/preview` is with the POC implementer) | `session_01Gpr4L7H5gxaycQcxMRD5cE` | **(13.11.2026)** diagnostic log in the test build, the counter counts from the touch, motion while waiting for the first reading and cropping of the day map merged to `main` (`23357b4f`); round 38 (minimum map size, "מחפשים מיקום") deferred to the design-language refactor. **(2.11.2026, after round 29)** story and insights, descent card, records, sample day, share image and route names on the map merged (after a green run); **remaining:** replay in 3D, the open end `open`, and testing on a phone. Round 31 and round 34 merged. (Decision 76, 30.10.2026) ski day: the recorder, the analyzer, the moments **and the round 29 screens** (entry "מקליטים", live screen, end of day, my days) are built, behind `BuildConfig.DAYREC_UI` (test build true, store build false), and therefore merged to `main` with nothing visible in the store. **Do not upload to Google Play a build with the feature until Pini submits the foreground service declaration and the privacy line is published (the manager session coordinates).** **In parallel (13.7):** accessibility, on branch `claude/android-a11y`, merges to `main` after a green run . **(1.11.2026)** the "תמיכה" row in About merged, accessibility 13.7 finished (except large text), and now performance (cold start and games) and gaps versus the site **(2.11.2026)** round 31 (places at stations), round 34 (snowball fight, corrected D) and showing the route name by `name` (PARITY section 17, `9491403a`) merged to `main` after a green run; the ski expert's data fixes merged, and the emulator script updated (`b7c771e6`). **Next:** route names of round 21 (PARITY section 16), after the site merges. |
| Android: share video (P.26) | `app/android/` only `redesign/DayShare.kt`, `StoryVideo.kt`, `StoryRules.kt` | free (merged to `main` 30.11.2026, `c4050dbc`, branch run 1092 green; last session: `session_017QrNw7LRpLLWHbWLCkMg5M`) | | DV1: the film plays at once in the card, 9:16 card in video mode; needs a phone check |
| Android: Kobi picture | `app/android/` only `redesign/PictureStage.kt`, `KobiPictures.kt`, the `kobi` part in `qa/run.sh` | free (merged 30.11.2026; last session: `session_017QrNw9qnxxjeuHAfH22Dwq`) | | Fix verified on the emulator (android-qa `kobi`, run 46392057744); the `kobi:` line stays on the screen of the tester build until Pini confirms the sharp picture on his phone |
| Android: shelf v2 (P.4, P.5, P.6) | `app/android/` only `redesign/LiveShelf.kt`, `ShelfRules.kt`, `ShelfStrip.kt`, `RunsButton.kt` flight target, the layers button and chip row in `LiveMountain.kt`, `LiveLens.kt` | free (merged 27.11.2026, branch `android` run 1089 green; last session: `session_017QrNw6HwU9N9gpr1yy4khY`) | | Not built: the close choreography (ticks falling back into the button); old `Chip`, `LensChips`, `LensSheet` are dead code to delete |
| Android: top pill (P.25) | `app/android/` only `redesign/TopPill*.kt`, the pill block in `LiveMountain.kt`, `Weather.kt` | free (merged 27.11.2026, `android` run 1041 green; last session: `session_017QrNwA2kWwzvtqMVDcqxWn`) | | |
| Android: day story and share, part 2 (P.12, P.15) | `app/android/` only `redesign/DayStory.kt`, `DayShare.kt`, `StoryRules.kt` (+ tests) | free (merged 27.11.2026, branch `android` run 1086 green; last session: `session_017QrNw8zSLvXvfUsWBFVG8Z`) | | Not built: the live in-card preview before the encoder finishes (DV1) |
| Android: my days (P.23, P.24) | `app/android/` only: `KeepRules.kt`, `EmptyEnd.kt`, `DayList.kt`, `RecordsScreen.kt` | free (merged 27.11.2026 in build 1079; last session: `session_017QrNw8xyHfXbaYkyWDT8HD`) | | |
| Android: runs button v4 (P.3) | `app/android/` only `redesign/RunsButton.kt`, the `Dock` in `LiveShelf.kt` | free (merged 27.11.2026 in build 1079; the thumbs asset waits for the architect) | | |
| Android: run card rest (P.9) | `app/android/` only `redesign/LiveRunFull.kt`, `RunCardView.kt`, `PeakScreen.kt` | free (merged 27.11.2026 in build 1081; last session: `session_017QrNw7gLPHLsFLw4ucLX1U`) | | |
| Android: redesign, second implementer (Sonnet) | `app/android/` only the four screens: pulsing search, opening on the picture, record button RX3, end screen without descents; branch `claude/android-redesign-s4` | the second implementer | `session_017QrNw6gpsVzdKmiHmWpPrc` | (25.11.2026) does not touch the seam (`ringband`, Ring shaders) or the `core` part in `qa/run.sh`: those are with the implementer on Opus |
| Android: run card fix | `app/android/` only `redesign/LiveRunFull.kt` (FootRow, RunSheets), `LiveSheets.kt` (`pullSheet`, `PullRules`) | free (merged 30.11.2026; last session: `session_017QrNw9G7ftUGupaafqSqQM`) | | |
| Android: run card (P.9) | `app/android/` only `redesign/LiveRunFull.kt`, `RunCard*.kt` | free (first part merged 27.11.2026 in build 1079) | | |
| Server | `server/` | the server session (Sonnet) | `session_014ke3f3CtfjLp4WS92ScS6L` | (2.11.2026) the MTA page parser and the matching table were written (`mta_status.ts`, off, not connected to `fetch_status`) in a separate session, branch `claude/mta-status-parser`, id `session_017QrNw7v1AacjP6x3vM7dbp`, which returns the row to "server" on merge. (1.11.2026) preparation for lift status for December (S-20); after it preparation for an encrypted daily backup (R-1), **off and without deployment**. `/api/weather` is running; `/api/status` waits for December. Actions on the live server only with Pini's approval |
| iOS: redesign parity audit (30.11.2026, big task 1) | `docs/handoff/2026-11-30-ios-parity/` only (read only on the code) | the audit session (Sonnet), branch `claude/ios-parity-audit` | `session_017QrNw7s6JGd1R4Uj4C7iji` | Brief `docs/handoff/2026-11-30-ios-parity/BRIEF.md`; produces `AUDIT.md` and `PLAN.md`; the architect prepares the iPhone plan after it (`docs/ROLE-ARCHITECT.md`, item 10) |
| iOS: I1a (peak pipeline, stage rules, fixtures) | `tools/build-ios-data.py`, `app/ios/Packages/GudiCore/`, `tools/fixtures/` (new files and the stage tests only); Android `PeakLightTest.kt` (test only) | free (merged 30.11.2026; last session: `session_017QrNw6nMm4xCCHuK36HpLo`) | | Brief `docs/handoff/2026-11-30-ios-i1a/BRIEF.md`; no screen; next on the iPhone: I1b (tokens, fonts, Dynamic Type) and I2a (picture stage), after the designer's boards and Pini's answers |
| iOS | `app/ios/` | free (last session: `01a2264e-d1c1-75c3-a46a-b6e4fdc03808`, 29.11.2026: redesigned location permission sheet implemented) | `01a2264e-d1c1-75c3-a46a-b6e4fdc03808` | **(13.11.2026) the ski day is complete in `main`, behind `#if DAYREC` and in the `variant=dayrec` build only**; regular build (1.0.x) unchanged. **Submission of 1.1:** manager session runs `ios-release` with `variant=dayrec` to TestFlight (approved 13.11.2026); nothing is sent to Apple without Pini approval (store declarations and privacy line) **Next big task (decision 91, Pini 27.11, recorded 30.11.2026): a full iPhone design with parity to every Android decision; the redesigned location sheet of 29.11 is the first example; audit against `docs/PARITY.md` and the redesign handoffs first, architect review, then builders per area; then the App Store upload.** |
| Canvas | `design/`, the canvas | free | | |
| Canvas: redesign | `design/redesign/` and a separate canvas (https://claude.ai/artifact/8NrAKy97KWRj3JWcxx41yQ) | the designer is working (`session_017QrNwAPwyrY12TRdaupPSb`): **the completion round approved in full (23.11.2026, decision 88);** the "המפה" page in the canvas (version 31): what was drawn and what remains, the navigation map, and eight open decisions with a recommendation; **parts 4 to 8 (on the mountain, what was described in words, the edges, languages and platforms, for everyone and on every screen) are in the canvas and handed over, and all approved (Pini, 23.11.2026); marked so in the canvas (version 43);** **only the games remain for the end (R11, R12, U12, U13 and the games from the inside), when Pini asks;** now (24.11.2026): only design of new and complex things; the design reviews of the implementer's builds moved to the design reviewer (`design/redesign/REVIEW.md`) | | |
| Canvas: iPhone adaptation (big task 1) | `design/redesign/tools/ip_boards.py`, `design/handoff/2026-11-30-ios-adaptation/` | free (boards in canvas version 103, waiting for Pini; last session: `session_017QrNw8bRzC4MfWy3GBrhZx`) | | `IP00`-`IP9`, six questions for Pini; handoff with nine parts; architect items listed in its README |
| Canvas: food map and meetup entry (P.27, P.28) | `design/redesign/tools/fm_boards.py`, `design/handoff/2026-11-30-redesign-food-map/` | free (last session: `session_017QrNw7bszwprAW5JxsvtLb`) | | Boards `FM00`-`FM17` in canvas version 102, waiting for Pini |
| Design reviewer (Opus 5.5) | design review checks of the implementer's builds, read only | the design reviewer (new decision, 24.11.2026) | `session_017QrNw7nFaumJ4hZW4rcMnk` | one review per part, per the boards and handoffs; parts 1 and 2 approved, parts 3 and 4 on the way. The designer (Fable 5.2) only designs new and complex things |
| Apple: account and App Store | `docs/APPLE.md` | the account-guidance session | `session_01AjoD5yuhiyvk3kHGBuQVt1` | **Version 1.0 of iOS was sent for Apple's review (1.11.2026, build 17, manual release)**; **until the answer: no other build is sent to Apple, and version 1.1 (ski day) does not enter `main`;** next: Apple's answer (up to 48 hours), manual release with approval, and then Sentry for iOS, sign in with Apple on the site and version 1.1 with the ski day |
| Android: pre-store layout fixes (30.11.2026) | `app/android/` only the top pill (`redesign/TopPill*.kt`, the pill block in `LiveMountain.kt`), `DayList.kt`, `MyDaysRules.kt`, the day screen top bar (`DayMountain.kt`), `DayShare.kt`/`StoryVideo.kt` only if the video check finds a bug; branch `claude/android-prestore-fixes` | the pre-store fix builder (Sonnet) | free (code on `claude/android-prestore-fixes`, not merged) | Brief `docs/handoff/2026-11-30-prestore-fixes/BRIEF.md`: the design reviewer's four blockers X1 to X4 (`design/redesign/review-release-2.md`); no strings, no `qa/run.sh`; not merged until `android` is green |
| Pre-store QA (30.11.2026) | `docs/handoff/2026-11-30-prestore-qa/`, `.github/workflows/android-qa.yml` and `app/android/qa/run.sh` only for the fixes the triage needs | the pre-store DevOps session (Sonnet), branch `claude/prestore-qa` | | Brief there; early triage run now, final run on the final `main` SHA; the old DevOps row below stays for the standing role |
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

- [x] 1. **(done 2.11.2026)** **Content and languages: the wording of "the story of the day"** (`moment.*` and `insight.*`, one voice, from `docs/handoff/2026-10-30-dayrec-moments-copy/insights.json`) into `i18n/strings.json` in four languages. Done when: `python3 i18n/check.py` is green. **Done:** 103 `moment.*` keys in `i18n/strings.json` (each version as a numbered key `.1`, `.2`; the app picks `seed` modulo the number of versions), outside the site bundle (`tools/build-site-strings.py`), and the Android and iOS builds pass. Item 2 is now open.
- [x] 2. **(done 2.11.2026, including replay in 3D and the "without permission" screen; only the raw log export remains, which waits for consent)** **Android: what remains of the ski day** (`docs/PARITY.md`, A-44), all behind `DAYREC_UI`: the story and insights screen, a card for each descent, personal records, end-of-trip card, sample day in history, share image, map under the live screen, weak GPS and no-permission states, hourglass `#A87300`, events `story_view` and `story_share` (first in `docs/GROWTH.md`). Done when: the emulator screenshots are green and every row in A-44 is marked.
- [x] 3. **(done 2.11.2026, including the open end, the arrows and the thin line)** **Android: route names on the map** (round 21, A-45): a decoding test of `label` and `shared`, and then drawing the name beside the line. Done when: map screenshots in Hebrew and English, day and night.
- [x] 4. **(done 3.11.2026, `10d59a25`: inert code in `main`, `ios.yml` green; the architect's condition 2 was met the same day: a simulator-only `variant=dayrec` run green, `d3eac7eb`, DevOps)** **iOS: merging the ski day code to `main` without it reaching Apple's review** (Pini's question, 2.11.2026). Merging to `main` uploads only to TestFlight (`ios-release.yml`), and submitting for review is a manual action by Pini. Therefore it is allowed to merge **inert code**: the domain, the log, the analyzer, the moments, the tests and `DayRecorder`. **Does not enter until 1.1:** the `UIBackgroundModes: location` rows and the temporary permission in `app/ios/project.yml` (a separation mechanism, for example a separate config file for the 1.1 build), and a guard in code before `allowsBackgroundLocationUpdates` (today it is read unconditionally and crashes without background mode). `AppModel` creates the recorder only when the `dayrec` capability exists, and it is already registered for Gudauri, so the run gate has to be in the build too and not only in the data. **Before code: an architect design review of the separation mechanism** (release chain and privacy, rule 11). Sent to the iOS session. Done when: `ios.yml` is green, the build's `Info.plist` has no background mode, and `main` contains the code. **Until Apple's answer on 1.0 arrives: do not merge `claude/ios-dayrec` as is.** **(2.11.2026) the separation pipeline is merged (`02d317ff`, DevOps, with the architect's approval): manual `variant` and a `plutil` gate; remaining are `project-dayrec.yml` and the iOS code from the iOS session.**
- [x] 5. **(done as far as possible; run 255 of `main` green. I-11 stays on the branch until Apple's answer.)** (3.11.2026: I-10, I-9 and I-12 merged to `main` after green runs on the branches; I-11 remains, which was built on the branch and is not merged until Apple's answer)** **iOS: closing gaps I-9 to I-12** (places near the stations, route display name, route names, round 34), each on its own branch and merged after a green run. Done when: `docs/PARITY.md` is marked.
- [x] 6. **(done 2.11.2026)** **Ski expert: the `open` field** (open end for route names): `research/map-open-ends.md` (five ends with a source), the architect approved, and the site session implemented and merged (`3f21262c`): manual `open: [{at,conf,src}]` in `tools/build-labels.py`, shared values in `tools/fixtures/labels-open.json` (`python3 tools/check-labels.py`), a fade of the last 130 m of the line in top view, only from medium (Soliko 2, Firni 2, Shino, New Goodaura); Firni 1 and `u1234557981` as low in the data without drawing; Sportuli 2 did not enter; not built in 3D. The site tests are green on the branch; the `main` run of the merge is in progress. **Remaining:** Android (A-45) and iOS (I-11, no merge until Apple's answer), rows in `docs/PARITY.md` section 16.
- [ ] 7. **Server: encrypted daily backup (R-1)**: the code is ready and off (`server-backup.yml`). Done when: only after a key from Pini (part B); until then nothing.
- [~] 8. **Companion character:** the first loop, the leaning pose and the "standing leaning" loop (step 3, 2.11.2026) were received; waiting for more poses from Pini's tool, for a short sequence (up to 36 frames, without the hand gestures, per the architect's ruling) and for feedback on the canvas (`design/characters/poses.md`); the license is closed. Done when: a pose for every row in the list, and then the architect's review (A-10 to A-12).
- [ ] 9. **Buildings in 3D:** continuing the POC per Pini's street pictures and the photo list for the trip; before removing `?b3d=1`: 30 frames per second on a mid-range phone.
- [x] 10. **(done 3.11.2026; "the 47 decisions" were a list in the team reports from 4.10.2026 and not a document in the repo, so there is nothing to mark row by row. The decisions themselves are recorded in the table "decisions made" and in the open questions; they were checked mainly against what has been closed since)** (earlier: partial, 3.11.2026: TEAM, GROWTH and the FEATURES gates were updated to what is clear; at the top of the first section in `docs/QA.md` a status note against 1.0 was added (not row-by-row marking, since nobody checked each row on the build itself); the "who is active" section in `docs/TEAM.md` was checked and is current; the 47 decisions were not checked)** **Review of the team documents not yet checked row by row:** the 47 decisions in `docs/TEAM.md` and `docs/GROWTH.md`, the version 1.0 gates in `docs/FEATURES.md`, and the pre-submission checklist in `docs/QA.md` (39 rows, none marked). Done when: marking what is already right and what is out of date.

**Part B: Pini's gates (start early, because they are what delays)**

- [x] 11. **(6.11.2026: Pini released, and the status in App Store Connect is "Ready for Distribution"; it may take up to 24 hours until the store page opens)** Apple's answer on 1.0. The link: https://apps.apple.com/app/gudi-gudauri-ski-map/id6825506333 (after release).
- [x] 12. **(done 13.11.2026 per the architect: the marking came off and the ski day is live on Google Play since 14.11, build 0.1.533)** **The privacy line for the ski day:** (6.11.2026) merged to `main` and published at `/privacy` in four languages with the marking "will enter in the next version" (Pini: the marking stays and comes off on the day the feature is turned on); both wording fixes are included. The "field testers" line was not published (Pini: postpone, until Google and Apple approve 1.1 and before recruiting the testers in December).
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


**M. Testing and release** (head of quality, `docs/QA.md`):
  - [ ] 1. **Which iPhone tests the builds from TestFlight** (model and system version)? Without it, rows 24 to 39 in the list cannot be marked before the App Store submission. (an iPhone that supports iOS 26, Pini's or a friend's who joins as an internal tester)
  - [ ] 2. **Who the testers in Gudauri in December are**, with which phones and when? (at least an Android with a barometer, an Android without a barometer and an iPhone)
  - [ ] 3. **Raw log export for testers, with written consent:** the conditions were set with the legal session and approved by the architect (31.10.2026): only in test builds, up to 15 testers aged 18 and over, the files with you until 31.3.2027 and not in the repo. Waiting for you: the consent wording, the line in the policy, and a check that training is off in your Claude account (`docs/handoff/2026-10-31-tester-log-consent/README.md`, `docs/QA.md`). Without it surf day cannot be calibrated from the field. (approve) **And how:** the export exists only in the test build on Android and in a separate build for testers on iPhone; the pipeline fails if it reaches the store build. iPhone testers join as internal users in your App Store Connect account, because for an external group Apple performs a review. **Do not send to Apple review a build marked for testers** (`docs/APPLE.md`).
  - [ ] 4. **On the trip (11 to 14.1.2027): one skier with two phones**, Android and iPhone, every day. Who? (yes)



**P. Pini's feedback list, 27.11.2026 (from the phone test of the new build; one place, tick when done).** Rule: design items go to the canvas first and wait for Pini's look (CLAUDE.md rule 7); builds only after approval. Designer = `session_017QrNw77yiLRaYaGhuEMWEh`, content = `session_019k19PuDmyzecDEFv7DGcdx`.
  - [x] **Built on 27.11.2026 and in `main`, phone test pending (Pini's checklist): P.3, P.4, P.5, P.6, P.9, P.12, P.13, P.15, P.16, P.19, P.20, P.21, P.23, P.24, P.25.** Full lines moved to `docs/STATUS-ARCHIVE.md` (30.11.2026).
  - [~] 17. **(Built 27.11.2026 and in `main` (3 px/pt set, architect approved), but Pini still sees no sharp Kobi picture, cause unknown. Build 1079 and later show a small diagnostic line: waiting for his screenshot. Open for the architect and Pini: q80 for every file needs a per-file ceiling of about 215 KB.)** **Kobi side in picture mode (Pini, 27.11.2026):** today the Kobi run is seen foreshortened at the top of the front picture, and tapping it only selects it; nothing turns. Pini wants a way to go to the other side of the ridge (picture mode too) and the Kobi picture in **high quality**. Seven side images exist (`site/img/peak/kobi/ba64acea9a/`, 327 KB total, architect ceiling 350 KB), not wired into the app (log 25.11: live fallback). Needs: designer board for the switch and sharper images; architect review if the size ceiling rises or the download contract changes; then one Sonnet builder. **Return to the front side (Pini): must exist; options he named: a back button at the top near the picture/live switch, or a tap on the compass; designer picks what feels best.**
  - [~] 22. **Games page: the "הטבלה של גודאורי 2027" button opened the old screen (Pini, 27.11.2026):** button hidden for now (`Redesign.kt:241` passes `onTable = null`); a new-design records table is a later design task (designer), not now. Not tested on a phone; merge after green `android`.
  - [~] 26. **(Merged to `main` 30.11.2026, `c4050dbc`, branch run 1092 green; needs a phone check)** **Share, video: the play circle showed nothing for about a minute and the card was narrow (Pini, 27.11.2026, two screenshots):** the film now plays at once in the card, drawn by the encoder's own scene (DV1), the card is 9:16 as large as the free height allows, the encoder runs behind it for share and save. Not verified: drawing speed of the scene on the main thread on a phone (if it janks, a pre-rendered frame sequence). Brief `docs/handoff/2026-11-27-share-video-2/`.
  - [~] 27. **(Bug fixed 30.11.2026 by the manager on `claude/android-food-buttons`, waiting for the branch run; the movable mountain is with the designer)** **Food screen (Pini, 27.11.2026, screenshot):** the location and picture/live buttons, the "צד Kobi" tag and the top pill showed over the sheet (`bare` in `LiveMountain.kt` did not count the food screen; the top row had no gate; the screen's back button sat on the pill's countdown ring): both gates now include `foodOpen`. **Open (designer `session_017QrNw7bszwprAW5JxsvtLb`, brief `design/handoff/2026-11-30-redesign-food-map/BRIEF.md`):** Pini wants to move the mountain to see where the 25 food places are (today pins show only above the 396 dp sheet and the mountain cannot be panned). Canvas first, then a builder.
  - [~] 28. **(Designer, same brief)** **Create a meetup: easier to find? (Pini, 27.11.2026):** a menu tile, or already accessible enough? Today three entries: the station sheet "נפגשים כאן" (`LiveLifts.kt:225`), the group sheet's meetups tab (`LivePeople.kt`), the village pin (`LiveVillage.kt:229`); no menu tile. Boards with a recommendation; Pini decides.
  - [~] 29. **(Builder `session_017QrNw9G7ftUGupaafqSqQM`, branch `claude/android-run-card-fix`, brief `docs/handoff/2026-11-30-run-card-fix/README.md`)** **Run card (Pini, 27.11.2026, Tatra 1 screenshot):** the stacked video frames of the foot row stick out of the row in Hebrew (`absoluteOffset` pushes them right in RTL), and a sideways swipe also moves the card up and down (`pullSheet` decides on the vertical move alone, and the horizontal run-to-run detector never gets the gesture). One axis per gesture, decided once. No new look, no new strings.
  - [~] 17b. **(Builder `session_017QrNw9qnxxjeuHAfH22Dwq`, branch `claude/android-kobi-render`, brief `docs/handoff/2026-11-30-kobi-render/README.md`)** **Kobi side, picture mode:** Pini's phone said all seven images arrived (`kobi init set=true rev=2f9091ad79 images=7 layer=true have=7`), yet the sharp picture does not show, so the fault is in the decode or the drawing. The builder adds an emulator step that turns to the Kobi side and screenshots it, then fixes. The per-file size cap (220 KB, 1.2 MB total) stays Pini's decision.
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
- 30.11.2026: **Android (Sonnet): X5 on `claude/android-prestore-fixes`: share video mode shows the film's own scene frozen (whole day, words in place) before the tap instead of the 4:5 still cropped to 9:16; the scene is built when video mode opens.** Not merged, not tested on a phone.
- 30.11.2026: **Android (Sonnet): X1 to X4 on `claude/android-prestore-fixes`, not merged, not tested on a phone.** Top pill grows with font (min height, title 2 lines, subtitle dropped first), weather word dropped before the season or at 1.3x; my-days totals 2x2 from 1.3x and numbers shrink instead of cutting; day top bar title padded 44 dp. Share video: only a still exists in the artifacts, not checked.
- 30.11.2026: **Design reviewer: second release pass says NO-GO for `fbdcc72d` on four layout bugs (`design/redesign/review-release-2.md`).** X1 top pill in large text, X2 top pill in English, X3 "my days" totals cut in large text, X4 day screen title under the X; the rest checked and fine (hints, Kobi, run card, shelf v2, trip, ski pass, food, group). DevOps early triage: 20 of 24 parts green, redesign3 and redesign4 stale scripts fixed, store,lang and redesign5 infra; a fix builder is opened, then the final run and the reviewer's re-check.
- 30.11.2026: **Design reviewer: release go/no-go, second pass (`design/redesign/review-release-2.md`, run 46393814457, store candidate `fbdcc72d`).** NO-GO on four small layout fixes: top pill unreadable in large text and cut in English, "my days" cuts 11,090 to 11,0 in large text, the X covers the first letter of the day screen title (store build). Story screen not shot (`store,lang` shots empty); hints, tile, Kobi fix, recording, village and night fine. No code changed.
- 30.11.2026: **Manager: Kobi fix merged to `main` (`fbdcc72d`), build 0.1.1105 published (preview and store, no tester lines).** Branch android and android-qa `kobi` were green; the emulator shots show the Kobi side turning and the compass above the card. Main android run 1105 green, core QA on it in progress; not tested on a phone. Pre-store full QA continues with DevOps.
- 30.11.2026: **Android (Sonnet): Kobi side compass and pill now sit 12 dp above the run card's top and follow it (measured with `onGloballyPositioned`); closed card keeps the designed place.** Branch `claude/android-kobi-render`, android-qa `kobi` run 46392057744 and android run 46392058566 green; not merged, not tested on a phone.
- 30.11.2026: **Android (Sonnet): Kobi side render fixed on `claude/android-kobi-render` (android-qa part `kobi`, run 46389734997 green), not merged.** Cause: `faceFor` compared the seen share of the run (1.0 on both faces) and a tie went to the front, so the tag never turned; the picture and decode were fine. Tie now goes to the face that draws the run longer (395 vs 128 pt). Not tested on a phone.
- 30.11.2026: **Manager: iOS I1a merged to `main` (`72d918a6`; branch runs iOS 46389838161 and Android 46389838136 green).** Row set to free. The designer's iPhone boards `IP00`-`IP9` (canvas v103) are in `main`, six yes/no questions wait for Pini; the architect is asked about four system items (stop App Intent, SKIPASS sheet, Photos add-only, stage camera with a sheet). Next after Pini: I1b and I2a.
- 30.11.2026: **Manager: pre-store QA handed to a new DevOps session `session_017QrNwAGqrDhkySRAzUHHCZ` (brief `docs/handoff/2026-11-30-prestore-qa/BRIEF.md`).** Early triage run of all `android-qa` parts on a branch at current `main`, then a final run on the SHA after the Kobi merge; `RESULT.md` says upload yes or no. Monday item 3398032752.
- 30.11.2026: **Architect: iPhone adaptation items approved with conditions (after Pini's yes).** Lock-screen "סיום" via `LiveActivityIntent` on the same stop path; SKIPASS via `SKStoreProductViewController` (no queries scheme); Photos add-only without metadata, label and policy unchanged; sheet camera as the food decision plus background interaction at peek and half. No code changed.
- 30.11.2026: **Designer (Opus): iPhone adaptation boards in the canvas (v103, page `iphone`, `IP00`-`IP9`), waiting for Pini (six yes/no questions).** Sheets, gestures, haptics, lock screen and island, Dynamic Type, system controls, links, safe areas, run profile; only where iOS differs.
  Handoff `design/handoff/2026-11-30-ios-adaptation/` (nine parts); architect: stop App Intent, StoreKit sheet, Photos add-only; new strings to content. Not checked on an iPhone.
- 30.11.2026: **Manager: weekly archive (82 KB to 56 KB).** Moved to `docs/STATUS-ARCHIVE.md`: the log lines of 27.11 to 29.11, the P items built on 27.11 (one index line stays), and the headers of closed Open-now groups. Open and partial items are unchanged.
- 30.11.2026: **Manager: build 0.1.1099 (main `54466636`, run 1099 green) published, preview and store files.** It holds the share video, the food screen without buttons over the sheet and the run card fix; the Kobi picture and the movable food mountain are not in it. Store file has no tester lines (`TESTER_EXPORT=false`, gate green). Not tested on a phone.
- 30.11.2026: **iOS I1a (Sonnet), branch `claude/ios-i1a`: no screen.** `tools/build-ios-data.py` packs `peak.json`, pictures, near set, live textures (gated 1.2 MB / 4 MB); `GudiData/PeakContract` (parse, project, visible, tap), `StagePick`, `GudiDomain/PeakLight`, new fixture `peak-light.json` and `tools/fixtures/README.md`; Android `PeakLightTest` reads it. Swift not run locally (none here): CI only. Radius: file says 24, handoff 22.
- 30.11.2026: **Architect: iPhone redesign Gate 0 approved with corrections (`docs/ARCHITECTURE.md`).** Both stages: picture first (I2a), live by evolving the existing Metal engine (I2b, parallel to the shell); same `peak.json`, assets and `Stage` methods as Android; shared rule fixtures; Heebo + system font; Sentry, video and release rules; order I1a, I1b, I2a, I3 with I2b, then I4-I6, I8. No code changed.
- 30.11.2026: **Architect: food screen with a movable mountain (P.27) approved with corrections, pending Pini's design yes.** One new `Stage` call `framePoints` (generalizes `showKeys`), gestures by region with glide cancel, pins via `toScreen` per frame without allocation, forced live under the 25.11 memory rule, redraw only on motion plus an emulator step. No code changed.
- 30.11.2026: **iOS parity audit done (read only):** `docs/handoff/2026-11-30-ios-parity/AUDIT.md` (518 rows: 207 missing, 243 old design) and `PLAN.md` (gate 0, then parts I1 to I11). Architect package, iPhone design boards and Pini decisions come first; not tested on a device.
- 30.11.2026: **Manager: big task 1 started, the iPhone parity audit (decision 91).** Read-only session writes `AUDIT.md` (every Android capability, state, gesture, decision against `app/ios/`) and `PLAN.md` (builder parts, gates); then the architect's iPhone plan, design adaptation boards where the platform differs, builders, and only then the App Store upload (Pini's gates).
- 30.11.2026: **Manager: run card fix merged to `main` (branch run 1096 green, `8521f260`).** Frames of the foot row use `offset` (stay inside the row in Hebrew); `PullRules.axis` decides one axis per gesture, the run-to-run swipe is read in the first pass and consumes sideways changes. Not tested on a phone; font scale 1.3 and 360 dp not checked.
- 30.11.2026: **Manager: Pini asked for a store build without internal lines; the store flavor never has them** (`TESTER_EXPORT=false`, `tools/check-android-store.sh` fails the store job otherwise). The `.aab` is at the `android-store` release; the manager tells Pini the version once the bug fixes are merged. Decision 91 records the order of the next big tasks.
- 30.11.2026: **Manager: share video (P.26) merged (`c4050dbc`); food screen gates (`claude/android-food-buttons`, branch run 1095); builders opened for the run card (P.29) and the Kobi render (P.17), designer for the movable food mountain and the meetup entry (P.27, P.28).** Main run 1093 builds the new preview and store files; android-qa 518 (core) and 519 (redesign) running.
- 30.11.2026: **Manager: the weekly usage limit (hit 27.11 14:26 UTC, reset 30.11 08:00 UTC) stopped every session for three days; Pini's messages of 27.11 16:17 to 16:35 (share video, food screen, Kobi line, run card, the plan of the next big tasks) were first seen on 30.11 08:43 UTC.** His screenshots and the briefs are in `docs/handoff/2026-11-30-pini-reports/`; open item A.5.
- 30.11.2026: **Designer (Opus): P.27 food screen and P.28 meetup entry in the canvas (v102, page `foodmeet`, `FM00`-`FM17`), waiting for Pini.** Recommended: a 214 peek sheet over a free live mountain (fit to pins, row/pin frames the place); a "+ מפגש" pill on the group tile. Handoff `design/handoff/2026-11-30-redesign-food-map/`; the camera with an open sheet goes to the architect before code.
  The shelf of version 2 and the strings are unchanged. Handoff `design/handoff/2026-11-27-redesign-run-button-v4/`; design tool only, not on a phone; Monday board not updated by me.
  Kobi at 3 px per point like the front measured 1.07 MB: the 350 KB ceiling goes to the architect; a painter round for the shaded side is flagged (ROADMAP). P.16/21/23/24/25 checked, nothing missing. No strings.
  P.16, P.17, P.19 and P.21 not designed here (session size, rule 12): brief in `design/handoff/2026-11-27-redesign-day-pages/BRIEF-next.md`.
  Found: the one-card story is a build issue (engine gives 4 story + 7 more for the sample day); the share circle is a bug (tap falls to the dismiss layer). Handoff `design/handoff/2026-11-27-redesign-day-pages/`; strings to content after approval.
