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
| iOS: fixes intake and ledger | `docs/handoff/2026-12-03-ios-feedback/`, `docs/handoff/*-ios-fixes-*`; the app code only through per-area builder sessions on `claude/ios-*` branches | the intake session, round 2 (Sonnet) | `session_017QrNw8ZMxy1VL1rQ5UHEks` (round 1: `session_017QrNw8mQWfB26HS1F2HSfK`) | (5.12.2026, replaces round 1 which passed 750K tokens) Pini now tests on his real iPhone from store build 1.2.0+86 and writes here; (3.12.2026) Pini tests iPhone 1.2.0 in the simulator: written to the ledger first, echoed back, routed (bug, parity, design via canvas, idea), reconciled before every build; one session per task to save tokens. Returns to free when the ledger has no open row |
| Promo launch: plan and store readiness | `docs/handoff/2026-12-06-promo-launch/`, stage 0 notes | the manager session | `session_01SJ69hvPgsv988fpVSzFq8z` | (6.12.2026) plan written; a Sonnet prep session writes the 1.2.1 and Google Play notes; the architect reviews the measurement proposal (stage 1); the video scripts are written with Pini first (ideas file `VIDEO-IDEAS.md`), Fable only after he approves a script. **(8.12.2026) Pini: games first, then a store version with them, then the launch; the link measurement and the video run in parallel, nothing dropped (checklist in the plan).** Returns to free when the posts are out |
| Site: `/app` link measurement (promo launch stage 1) | `site/app.html`, `site/js/app-link.js`, `tests/applink.spec.ts` | free | | (7.12.2026) merged to `main` (branch `claude/promo-app-measurement`, `tests` run 47785454914 green on `3d33d6c5`, architect approved with fixes); NOT deployed: it goes live only by manual deploy when Pini asks. The Apple `pt` token is still to come from Pini (the `PT` constant in `site/js/app-link.js`) |
| iOS: settings pane in the new shell | `app/ios/`, branch `claude/ios-settings` | Sonnet builder | `session_017QrNw6qN5HUpox89Rgc3pK` | (3.12.2026) Ledger I-9, I-10, I-11; brief `docs/handoff/2026-12-03-ios-fixes-settings/BRIEF.md` |
| iOS: weather tab of the Now sheet | `app/ios/`, branch `claude/ios-weather` | Sonnet builder | `session_017QrNw8F2uNigN4gEGvvR1N` | (3.12.2026) Ledger I-12; brief `docs/handoff/2026-12-03-ios-fixes-weather/BRIEF.md` |
| iOS: new trip form and new group | `app/ios/`, branch `claude/ios-trip-group` | Sonnet builder | `session_017QrNw9yovR4qTwXfvnZBLo` | (3.12.2026) Ledger I-14, I-20; brief `docs/handoff/2026-12-03-ios-fixes-trip-group/BRIEF.md` |
| iOS: pre-season sheet (I-13) | `app/ios/`, branch `claude/ios-season-sheet` | Sonnet builder | `session_017QrNw6hgEDtz31AyPNpTpB` | (3.12.2026) Pini-approved design (new canvas IX00-IX4); brief `docs/handoff/2026-12-03-ios-fixes-season-sheet/BRIEF.md`; based on `claude/ios-batch1` |
| Android: pre-season sheet ring and tiles (I-13) | `app/android/` season sheet and `i18n/strings.json` (3 keys), branch `claude/android-season-sheet` | Sonnet builder | `session_017QrNw5wfpizdo9CTzMuQwc` | (3.12.2026) same brief; architect checked (181e7d8) |
| Android: hidden internal switch in the new About screen | `app/android/` About screen only (`redesign/LivePeople.kt`), `docs/PARITY.md` row; branch `claude/android-internal-about`, not merged to `main` until the manager bundles the Android release | Sonnet builder | `session_017QrNwAKdGza6Vo9nZ5BAYi` | (3.12.2026) Pini asked; brief `docs/handoff/2026-12-03-android-internal-about/BRIEF.md`; returns to free when merged |
| Canvas | `design/`, the canvas | free | | |
| Canvas: redesign | `design/redesign/`; **new work on the new canvas (Pini, 3.12.2026): https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2** (repo `design/redesign/canvas2/`); the old canvas https://claude.ai/artifact/8NrAKy97KWRj3JWcxx41yQ is the archive (full at 512 files, nothing deleted) | the designer is working (`session_017QrNwAPwyrY12TRdaupPSb`): **the completion round approved in full (23.11.2026, decision 88);** the "המפה" page in the canvas (version 31): what was drawn and what remains, the navigation map, and eight open decisions with a recommendation; **parts 4 to 8 (on the mountain, what was described in words, the edges, languages and platforms, for everyone and on every screen) are in the canvas and handed over, and all approved (Pini, 23.11.2026); marked so in the canvas (version 43);** **only the games remain for the end (R11, R12, U12, U13 and the games from the inside), when Pini asks;** now (24.11.2026): only design of new and complex things; the design reviews of the implementer's builds moved to the design reviewer (`design/redesign/REVIEW.md`) | | |
| Design reviewer (Opus 5.5) | design review checks of the implementer's builds, read only | the design reviewer (new decision, 24.11.2026) | `session_017QrNw7nFaumJ4hZW4rcMnk` | one review per part, per the boards and handoffs; parts 1 and 2 approved, parts 3 and 4 on the way. The designer (Fable 5.2) only designs new and complex things |
| Games: the games page with seven games (design) | `design/games-page/`, branch `claude/games-page-six` `113f888` (design only, not merged) | free (session archived 8.12.2026) | | (8.12.2026) Done: canvas https://claude.ai/artifact/YNE5drsF8igwHKjGpsR3Kv (decisions 98 to 104: seven games, entries, names with a biblical set and a Chinese-style bots set, the אליאס tile as Pini's front art full bleed with snow); the final handoff list is in `docs/handoff/2026-12-08-games-page-and-score/PAGE-HANDOFF.md`; the picture stays in the canvas asset store, never in the public repo. Next: architect review with `DECIDED.md`, then builders |
| Games: Yaniv score display final, then אליאס climb (design) | `design/games-yaniv/score/`, `prototype-score/`, branch `claude/games-yaniv-score-final` (from `claude/games-score-redesign`); design only | free (session archived 8.12.2026; merged to `main` `641397ec`) | | (8.12.2026, decision 99) Pini: the progress line is not readable; a rotating ticking number drum; brief `SCORE.md` in the same handoff folder; Monday 3419598522. **Yaniv builders wait for this and the games page** (the card room row and the earlier score row are closed: card room parked, the old sessions archived) **(8.12.2026 08:02Z) done: the number wheels (`גלגלי מספרים`), branch `claude/games-yaniv-score-final` `01fc417`, not merged; playable https://claude.ai/artifact/3z4DcvvggdZD2EhJnoa3xs, stills page https://claude.ai/artifact/UWXmLtxTwAhRJaACrfwU4L, אליאס https://claude.ai/artifact/AZyadYg4rGs9jfTfrGXNot; waits for Pini's four answers.** |
| Games: shared fixtures and tools (G0) | `tools/fixtures/explain-rules.json`, the word-pack source and tool, the tile rule fixture, `licenses/sounds.md`, `docs/GROWTH.md` rows; no app code; branch `claude/games-fixtures` | free (G0 done, merged to `main` 8.12.2026; session ends) | `session_017QrNw7d3wj4XgbQShjhs5m` | (8.12.2026) plan `docs/handoff/2026-12-08-games-build/PLAN.md`; lands before the אליאס engines; returns to free when merged |
| Games: Yaniv on Android | `app/android/` new games package, `i18n/strings.json` (`yaniv.*`), `docs/PARITY.md`; branch `claude/yaniv-android` | free (Y-A done, merged to `main` 8.12.2026) | `session_017QrNw9DMUR9Jwg9ui1Gexd` | (8.12.2026) number wheels per `HANDOFF-CHANGES.md`; branch only, the manager merges; returns to free when merged. **Built (8.12.2026, not tried on a phone, report to the manager):** engine passes the fixtures, bots, table, call and reveal, wheels, setup with name sets, scoreboard, plain entry `games/yaniv` |
| Games: Yaniv on iPhone | `app/ios/` new games folder, `i18n/strings.json` (`yaniv.*`), `docs/PARITY.md`; branch `claude/yaniv-ios` | free (Y-I done, merged to `main` 8.12.2026) | `session_017QrNw9Jp8mxFX7cQvjpm9n` | (8.12.2026) same; nothing goes to Apple without Pini; returns to free when merged. Not tried on a phone or the simulator; report `docs/handoff/2026-12-08-games-build/YANIV-IOS.md` |
| Games: אליאס on Android (E-A) | `app/android/` new games package, `i18n/strings.json` (`explain.*`), `docs/PARITY.md`; branch `claude/explain-android` | free (E-A done, merged to `main` 8.12.2026) | `session_017QrNw77H3c3KbPKXsYPpwv` | (8.12.2026) engine on `tools/fixtures/explain-rules.json`, snowball clock, wheels on the stamp card, forehead mode; vector tile only (architect condition 9); branch only |
| Games: אליאס on iPhone (E-I) | `app/ios/` new games folder, `i18n/strings.json` (`explain.*`), `docs/PARITY.md`; branch `claude/explain-ios` | free (E-I done, merged to `main` 8.12.2026) | `session_017QrNwAXyvm9S1CXNaKGVD5` | (8.12.2026) same; nothing goes to Apple without Pini |
| Games: the games page, Android (P-A) | `app/android/` games page and entry screens, `i18n/strings.json`, `docs/PARITY.md`; branch `claude/games-page-android` | free (P-A done, merged to `main` 8.12.2026) | `session_017QrNw9d6UykAiZ2RVdfCB7` | (8.12.2026) seven tiles on the shared fixture; not built: the cloth-rise transition, a separate `משחק חדש` button (E3), a last-result line; report `docs/handoff/2026-12-08-games-page-build/REPORT-ANDROID.md` |
| Games: the games page, iPhone (P-I) | `app/ios/` games page and entry screens, `i18n/strings.json`, `docs/PARITY.md`; branch `claude/games-page-ios` | free (P-I done, merged to `main` 8.12.2026) | `session_017QrNw6wMVhsKPPwEnyHaL5` | (8.12.2026) same brief; nothing goes to Apple without Pini; not built: the cloth-rise transition; report `docs/handoff/2026-12-08-games-page-build/REPORT-IOS.md` |
| iOS: games QA states | `app/ios/` `GameRouter.swift`, `Games/Yaniv`, `Games/Explain` qa states only, `app/ios/qa/shots/games-review.txt`; branch `claude/ios-games-qa-states` | Sonnet builder | `session_017QrNwA8oueD8sQ7DoPaPxM` | (8.12.2026) screenshot states for the Yaniv table and wheels and the אליאס clock and forehead, for the design reviewer; brief `docs/handoff/2026-12-08-games-page-build/QA-STATES-IOS.md`; branch only, the manager merges |
| Games: page round 2, Android (P2-A) | `app/android/` games page, Yaniv and אליאס screens (results, status rule, cloth rise, new-game button), `i18n/strings.json`, `docs/PARITY.md`; branch `claude/games-page2-android` | Sonnet builder | `session_017QrNw9Sk87P4BzbLCV5WvX` (Fable) | (8.12.2026, Pini: add now) brief `docs/handoff/2026-12-08-games-page-build/ROUND2-BRIEF.md`, fixture `tools/fixtures/games-status.json`; branch only, the manager merges |
| Games: page round 2, iPhone (P2-I) | `app/ios/` same scope, plus a saved game for אליאס; branch `claude/games-page2-ios` | Sonnet builder | `session_017QrNw8Bek4PTuL2mysLPLK` (Fable) | (8.12.2026) same brief; merges `claude/ios-games-qa-states` if it lands first; nothing goes to Apple without Pini |
| Games: Yaniv design fixes, Android (Y-FIX-A) | `app/android/` `games/yaniv/` visuals and qa state, `i18n/strings.json` only for new keys; branch `claude/games-fix-yaniv-android` | Fable builder | `session_017QrNwAeY4ySMSgymoTNQ1e` (Fable) | (8.12.2026) fixes from `design/redesign/review-games-android.md`; brief `docs/handoff/2026-12-08-games-page-build/FIX-ANDROID.md`; branch only, the manager merges |
| Games: אליאס design fixes, Android (E-FIX-A) | `app/android/` `game/explain/` visuals, forehead screen and qa state; branch `claude/games-fix-explain-android` | Fable builder | `session_017QrNw9nzY4J8y3u3Gkzs8a` (Fable) | (8.12.2026) same brief |
| Apple: account and App Store | `docs/APPLE.md` | the account-guidance session | `session_01AjoD5yuhiyvk3kHGBuQVt1` | **Version 1.0 of iOS was released (6.11.2026); version 1.1 (ski day) was released to the public per Pini (30.11.2026; not checked in App Store Connect). Version 1.2.0 (build 86) submitted by Pini and approved by Apple (5.12.2026, per Pini; manual and phased release). Version 1.2.1 (build 89) submitted by Pini (8.12.2026, per Pini; not checked in App Store Connect; in Apple review).** Every Apple action is Pini's gate. Next: the iPhone redesign (decision 91; plan `docs/handoff/2026-11-30-ios-parity/PLAN.md`), then the 1.2.0 release with Sentry for iOS, and sign in with Apple on the site |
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
- [x] 22. **(Done 5.12.2026: version 1.2.0, build 86, approved by Apple per Pini)** **Upload the iPhone app to the App Store** (`docs/APPLE.md`, gates and declarations; nothing is sent to Apple without Pini). After 21.
- [~] 23. **Games (started 3.12.2026, decisions 94 and 95, design only).** Pini chose Yaniv with Assaf and the explaining game (`research/games-israeli.md`); both are in design at a perfect and spectacular standard (two Fable sessions, rows above; briefs `docs/handoff/2026-12-03-games-evening-design/`); **Yaniv and אליאס designs are merged (3.12.2026); round 2 (card room redone, a third card style, a readable score display) is in design (decision 97), and the Yaniv builders wait for it.** The descent redesign waits for his answers. Then architect, builders, stage 2 rooms. After 22 for the store upload.
- [~] 24. **The promo video** Pini asked for: a spectacular marketing video for Israelis flying to ski in Gudauri, showing what the app can do cleverly and its advantages, made with Fable. **(Pini, 6.12.2026: moved up, part of item 29; it shows only what the store builds do, no unbuilt games.)** Idea recorded in `docs/ROADMAP.md`.
- [ ] 25. **(Pini, 2.12.2026; after the iPhone upload and his Monday tasks)** A separate "My groups" screen (today the group tile opens "Me" when there is more than one group); canvas first. Details: `docs/ROADMAP.md`, small items.
- [ ] 26. **(Pini, 2.12.2026; after the iPhone upload, with P.28)** Meetup creation: product and UX thinking so that it is easy to find and clear, above all for a guest (a hook to sign in). Details: `docs/ROADMAP.md`, small items.
- [ ] 27. **(Pini, 2.12.2026, a correction)** Run videos play inside the app (both apps), no hand-off to YouTube. Architect review first, then a canvas board, then builders. Details: `docs/ROADMAP.md`, small items.
- [x] 28. **(Pini, 2.12.2026; done and checked by Pini in WhatsApp, 3.12.2026)** The share preview of `/app` (image, title, description) in the new design, highlighting only what is special, little text. Candidates in `docs/ROADMAP.md`, small items; canvas first, Pini approves, then implement (`site/app.html`, new `site/og-app.jpg`).
- [~] 29. **(Pini, 6.12.2026) Promo launch:** post the app link and a promo video in dedicated WhatsApp and Telegram groups of Gudauri skiers, measuring per group the visits, platform, store clicks and installs. Plan, stages and gates: `docs/handoff/2026-12-06-promo-launch/PLAN.md`. **Order (Pini, 8.12.2026): finish the games, then one store version that carries them, then the launch in the groups;** measurement, video, store images and the groups list run in parallel meanwhile (checklist in the plan, "Order and parallel tracks"); Pini posts, nobody else.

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
| 96 | Games have their own design language, not the app's |
| 97 | Games round 2: a real card room, a third card style, a readable score display, maximum effort |
| 98 | Games: Yaniv and אליאס are two ordinary games in the games list, no evening hub |
| 99 | Games: Yaniv in the `בד מודפס` look, אליאס with the snowball clock, a readable Yaniv score display |
| 100 | Yaniv: a clear mode label, name sets, and editable opponent names |
| 101 | Games: the אליאס tile is the real game picture, full bleed, with snow |
| 102 | The site: no new design or build for the games (apps only); the site stays as it is |
| 103 | The `/app` share link is mandatory and kept current at all times |
| 104 | Games: Pini approves the games page, entry screens, names and number wheels (two additions) |
| 105 | Games: the explaining game is called `אליאס` in the apps (Pini accepted the legal risk; the real box picture stays out) |
| 106 | Strong models (Fable to build, Opus to review) for work that needs precision and beautiful design |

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

- [ ] 6. **Yaniv design (3.12.2026): six questions** in `docs/handoff/2026-12-03-games-yaniv-design/DESIGN.md` and on the canvas https://claude.ai/artifact/WhEKb7ivfPrg68nDi4mW94 (prototype https://claude.ai/artifact/DgN528b6mzD4bVizDykZys): the new look (ink on cloth and paper), the score route with tokens instead of cable and cabins, your table's rules, names at the table (decision 55), the two shouted words (own recording needs the microphone and a policy line), an illustrator and a sound designer.
- [ ] 7. **אליאס design (3.12.2026): questions** on the canvas https://claude.ai/artifact/GAzNBDZ1Ls1nLm7S7yEbXa (board `Main`; prototype https://claude.ai/artifact/Nw1oE13dV4Uc1Em4ArcNCy): which of the three clocks (recommended: the skier's run), the store name (fallbacks `נו כבר` (recommended), `תסביר`, `מה שמו`), the two stations (a word for all teams, a round with no words at double), names on the trip board (decision 55), a recorded sound set, who reads the 475 sample words and the forfeits.
- [ ] 8. **Yaniv card room style (3.12.2026): four questions** in `design/games-yaniv/casino/README.md` (stills https://claude.ai/artifact/XdXVp5ztJ6vUFeuBMgW4RK, test copy https://claude.ai/artifact/7LgocFNe7icVT5s8grcXmY): is this the direction you meant and does it go in as a second style in settings (recommended: yes, after stage 1); the Hebrew name `חדר קלפים`; court figures as monograms or an illustrator (recommended: monograms for now); the four-colour suit switch off or on by default (recommended: off).
- [ ] 9. **Yaniv third style "Midnight" (4.12.2026): four questions** in `design/games-yaniv/third/README.md` (stills https://claude.ai/artifact/2vSdPMTidSqmM9A6AVLQDg, playable https://claude.ai/artifact/BRDPifJU4AX4gyvHvhTrf1): add it as a third style after stage 1 with the default unchanged (recommended: yes); the name `חצות` (yes); courts as drawn for tests and an illustrator before the store; lift the default deck (back, pips and ace now, woodcut courts only with the illustrator).
- [~] 11. **Games: the name `אליאס` is decided (Pini, 8.12.2026, decision 105, risk accepted); still open: the real אליאס box picture in the store builds (architect condition 9).** Builders ship our own red vector tile. The real picture in a store build risks rejection or takedown (Apple 5.2, Play IP) right before the launch, and a public CI build can be unpacked. Recommendation: keep the vector tile for the store; use the real picture only after a written legal check; the same gate for the name. Pini decides.
- [x] 5. **The account's weekly usage limit** (30.11.2026): **closed by Pini 3.12.2026, not relevant.** No action, nothing to raise again.
- [~] 10. **iPhone 1.2.1 build 89 submitted to Apple by Pini (8.12.2026, per Pini; not checked in App Store Connect, release mode not confirmed to the repo; he pasted What's New and checked the review notes himself).** Waiting for Apple's review; then Pini releases. Build 89 was not tried on a device before submitting (ledger rows stay IN-BUILD). Still open: I-32 and I-49 (search screen before recording), I-37 (max speed shows a dash), I-1 part 2, a re-shot of the games page header, the white thumb ring and the AX2 recording title (design review nits). The crash hunt hardening (`claude/ios-crash-hunt`, ledger I-57, I-58) is NOT in build 89: it waits for Sentry events from 1.2.1 (symbols) and goes into 1.2.2 if still needed.

**B. Actions only Pini can do**
- [~] 4. Apple: the three signing files are backed up and the Mac was cleaned (31.10.2026). **Remaining:** remove the Apple ID from Xcode when there is battery (`docs/APPLE.md`, 4.2 e). **Pini (2.11.2026): leaves it for now.**
- [ ] 5. **After there are screens for the surf day:** the foreground service declaration in Google Play, with a video (`docs/PLAY.md`, section 5; the text and script are ready).
- [ ] 7. **To make sure it was done (from 21.10.2026, for iPhone):** a `gudi-ios` project in Sentry with IP address storage prevention; an iOS client in the Google console, and its identifier in supabase (without it the Google button is hidden on iPhone).
  - **(2.12.2026, I11b ready) Needed from Pini for the Sentry part of the iPhone release:** ~~create the `gudi-ios` project with IP storage prevention and send the DSN~~ **done by Pini 2.12.2026 (project created, IP prevention on, DSN sent and set in `project.yml`)** (`docs/APPLE.md` 5.10 d); ~~approve the policy change in `docs/PRIVACY.md`~~ **approved by Pini 2.12.2026** (four languages, the sentence "iPhone app does not send crash reports yet" is removed, branch `claude/ios-i11b`); still needed: at submission the App Privacy label tick (Crash Data; App Functionality and Analytics; not linked; not tracking).
- [ ] 9. Read keys for PostHog and Sentry, so the team can read live data; and a check on the device of screen recording in the games in Android (`docs/handoff/2026-10-06-observability-ci/README.md`).
- [ ] 10. **Tests on the phone:** an invitation to a second phone and "אני על אותה טיסה" with a friend; the games in Android (feel, sound, vibration and performance); the sounds and vibration of the flight card.
- [ ] 15. **Usage readout follow-ups (3.12.2026):** (a) ~~sign in to the Sentry connector~~ **done by Pini 3.12.2026, Sentry read: no crash events from store builds, no crash-free percentage (no session data)**; (b) read the store numbers (Play Console: installs, active devices, Android vitals crash rate; App Store Connect: units, retention) to compare with the 107 users; (c) tell which of the 19 US users are friends or tests. Details: `docs/handoff/2026-12-03-usage-readout/REPORT.md`.
- [x] 14. **(Pini, 5.12.2026: submitted build 86 in version 1.2.0 and Apple approved it; not checked in App Store Connect; release is manual and phased, so it goes live when Pini presses release)** **iPhone 1.2.0 submission (Pini only; build 85 is on TestFlight, 2.12.2026):** **(3.12.2026) store screenshots re-shot in the new shell (11 candidates, en/he/ru; **Pini chose 10 per language and uploaded them to App Store Connect, told 4.12.2026**);** texts checked against build 85 and the reviewer notes corrected: everything to paste is in `docs/handoff/2026-12-03-ios-1-2-0-submission/PASTE.md` and a step page (https://claude.ai/artifact/35Qp6DN7ZSiYJZuEg9TtXm); **(4.12.2026, Pini: all the App Store Connect preparations were done on 3.12, and the fixes are approved after his simulator rounds, so the hold on submitting is lifted; not checkable from the repo.) What remains: **build 86 (batch 3, `main` `1768101d`, `ios-release.yml` run 47297013927) is uploaded to TestFlight (4.12.2026 08:35Z, Apple processes it first)**; he picks it in version 1.2.0 instead of build 85, and submits;** fixes went to a new build, ledger `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`; review group without admin approval and its code in place of `XXXXXX`; tick the App Privacy label (Crash Data); one phone check on TestFlight with Miri; pick build 85 and submit with manual release and phased release. The live site already carries the approved `/privacy` (deployed 2.12.2026, the architect's condition).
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
- 8.12.2026: **Two Fable fixers started for the Android games after the design review (Y-FIX-A `session_017QrNwAeY4ySMSgymoTNQ1e`: Yaniv wheels, table and round table; E-FIX-A `session_017QrNw9nzY4J8y3u3Gkzs8a`: אליאס setup, stamp card, snowball clock, forehead), brief `docs/handoff/2026-12-08-games-page-build/FIX-ANDROID.md`.** P2-A keeps results, status rule, cloth rise, new-game buttons, light status bar and the tile pictures. The iPhone review waits for the iPhone shots.
- 8.12.2026: **Design review of the games on Android started (Opus 5.5, `session_017QrNwAbMphumNPitSaqqM9`, branch `claude/review-games-android`) on the 12 DevOps shots (artifact 16157158937); DevOps full Android run on `d5d59eb2`: 20 parts green, redesign5 red ("app not running at the end", no crash in the log, looks like the known film memory leak, being re-run).** The forehead screen needs a qa hook (asked from P2-A); the iPhone review waits for the qa states and round 2.
- 8.12.2026: **Design review of the new games on Android (run 48036863213): Yaniv setup, table, round table and all אליאס screens NO-GO; the games page not judged (the scene shot the old page: no `qa.redesign` flag).** Top fixes: wheels as one tight drum, me first; snowball clock without a number and one big `נכון`; stations at row ends; light status bar; אליאס on the family components. `design/redesign/review-games-android.md`, branch `claude/review-games-android`.
- 8.12.2026: **Pini: for work that needs precision and beautiful design use strong models (decision 106).** Games page round 2 builders re-started on Fable 5.2 (P2-A `session_017QrNw9Sk87P4BzbLCV5WvX`, P2-I `session_017QrNw8Bek4PTuL2mysLPLK`, high effort; the Sonnet starts were archived before any push); logic-only work (QA states, fixtures) stays on Sonnet; the design reviewer stays Opus 5.5. Architect go on results kept on the phone, with three points added to the brief.
- 8.12.2026: **Architect: games results on the phone and the shared tile status rule: go** (`docs/ARCHITECTURE.md`): Yaniv win counted from the engine's `winner` (add tie and left-game fixture cases); inside the policy, no policy or store-label change. No code changed.
- 8.12.2026: **Pini: add game results now, one status rule for all seven games, plus the cloth rise and the new-game button.** Round 2 brief `docs/handoff/2026-12-08-games-page-build/ROUND2-BRIEF.md` and shared fixture `tools/fixtures/games-status.json`; Yaniv and אליאס keep results on the phone only (never sent); iPhone אליאס gets a saved game. Full runs and the design review wait for round 2.
- 8.12.2026: **DevOps games review scenes merged to `main` (Android part `gamesreview`, iOS `shots=games-review`, manual runs only); full runs on `d5d59eb2` dispatched: `ios.yml shots=all` 48033295629, `android-qa` 48033300141.** The iPhone Yaniv table and wheels and the אליאס clock and forehead need qa states in the game code: a small builder (`session_017QrNwA8oueD8sQ7DoPaPxM`, brief `QA-STATES-IOS.md`) adds them on `claude/ios-games-qa-states`; the design reviewer starts when the scenes exist.
- 8.12.2026: **Games page on iPhone (P-I) merged to `main`: seven tiles by the shared rule (`GamesPage.layout`, fixture test), vector tiles for Yaniv and אליאס, `חדש` stamp, in-progress dot, `ממשיכים` and `משחק חדש` for Yaniv; `iOS` run 48030658069 green on `78866bd`, not on a device.** Open: the Android and iPhone status words and keys differ (PARITY section 28); `app.games_new` kept as the Android text; ru and ka unread.
- 8.12.2026: **DevOps asked to add games review scenes (Android: games page, Yaniv setup, table and wheels, אליאס setup, clock and forehead; iPhone same list) and to run them once on `main` after P-I merges, for the design reviewer.** Android has no games scenes today; iPhone only the Yaniv setup.
- 8.12.2026: **Games page on Android (P-A) merged to `main`: the tile rule on the shared fixture (`GamesTilesTest`), seven tiles with status line, `חדש` stamp, 98 percent press, Yaniv and אליאס pictures drawn in code (0 asset bytes); `android` run 48029845399 and `iOS` green on the branch, not on a phone.** Not built: the cloth-rise transition, a separate `משחק חדש` button (E3), a last-result line (games keep no result record). The site strings build now leaves the app-only games out (`5bf2c120`); `tests` green on `main`.
- 8.12.2026: **Games page, seven games, built on `claude/games-page-android` (P-A, not merged, not on a phone): one pure tile rule held by the shared fixture, tiles with status line and `חדש` stamp, Yaniv and אליאס pictures drawn in code (0 bytes), alias opens `games/explain`.** Entry screens reuse the existing setups; the cloth-rise and a last-result line are not built. Report `docs/handoff/2026-12-08-games-page-build/REPORT-ANDROID.md`.
- 8.12.2026: **Games page on iPhone (P-I) built on `claude/games-page-ios` (not merged, not on a device): seven tiles by the shared rule (`GamesPage.layout`, fixture test), Yaniv and אליאס vector tiles, `חדש` stamp, status line, wide tail, accessibility rows; existing setups are the front screens.** Report `docs/handoff/2026-12-08-games-page-build/REPORT-IOS.md`; no cloth-rise transition yet.
- 8.12.2026: **Games page builders started: P-A (Android, `session_017QrNw9d6UykAiZ2RVdfCB7`) and P-I (iPhone, `session_017QrNw6wMVhsKPPwEnyHaL5`), one brief (`docs/handoff/2026-12-08-games-page-build/BRIEF.md`): seven tiles from the shared fixture, entry screens with the mode switch, vector tile for אליאס only.** After them: design reviewer per platform, a full `android-qa` and `ios.yml shots=all` run on the final SHA, Pini's phone test.
- 8.12.2026: **Yaniv on iPhone (Y-I) merged to `main` (fast-forward from `521a5cf1`): engine on the shared fixtures, bots, six name sets, number wheels with haptics, table, reveal, real-cards board, Rubik and Suez One (OFL); `ios.yml` run 48026544555 green (Linux tests, simulator build), not on a phone.** Unverified on a device: drag throw and card flight, Assaf shake, sheets, VoiceOver and large text. About 30 iOS-only `yaniv.*` keys overlap in meaning with Android keys (tidy later). Both games are now on both platforms; next the games page.
- 8.12.2026: **Yaniv on iPhone built on `claude/yaniv-ios` (not merged, not on a phone): engine and fixtures test, bots, name sets, number wheels, setup, table, real-cards board, Rubik and Suez One fonts, plain entry on the games page.** No Swift compiler in the cloud, so the first compile is `ios.yml`; report `docs/handoff/2026-12-08-games-build/YANIV-IOS.md`.
- 8.12.2026: **Yaniv on Android (Y-A) merged to `main`: engine on the shared fixtures, five bots, table, call, reveal and Assaf, number wheels, setup with five name sets and editable names, real-cards scoreboard, Rubik and Suez One (OFL), synth sounds (0 bytes); `android` run 48024797519 green on `ea93d43`, not on a phone.** A fixture bug was fixed (the reference replay drained the reshuffle decks in `yaniv-games.json`); the iPhone Yaniv builder must merge the regenerated fixture. strings.json merged key by key (124 added, 2,388 total).
- 8.12.2026: **אליאס on iPhone (E-I) merged to `main`: engine on the shared fixture (`ExplainTests`), snowball clock, wheels, forehead mode, app-private state, own Synth sounds; `iOS` run 48023440612 green (Linux logic tests and app build), not on a device or the simulator.** Name key `explain.name` set to `אליאס` (decision 105). Both apps now carry their own key sets (`game.explain.*` Android, `explain.*` iPhone, same texts); ru and ka copy the Hebrew/English text (Hebrew-only game). Open for DevOps: `ios.yml` path filters lack `content/games/**`.
- 8.12.2026: **Pini: the explaining game is called `אליאס` (decision 105, after the legal risk was stated).** Key `game.explain.name` changed from `נו כבר` to `אליאס` (he), PARITY section 29 updated; the real box picture is still out of every build and the repo until Pini decides after a legal check. If a store objects, one key goes back to `נו כבר`.
- 8.12.2026: **אליאס on Android (E-A) merged to `main`: engine on the shared fixture, snowball clock, stamp card with wheels, forehead mode (quarter-turn drawing, no orientation change), packs copy, own synth sounds (0 MB); `android`, `iOS`, `tests` green on `d347393e`.** The game name key is `נו כבר` until legal clears `אליאס` (condition 9); not on a device, not listed (the games page is a later session); ru and ka are English placeholders (unreachable outside Hebrew).
- 8.12.2026: **אליאס on Android built on `claude/explain-android` (not merged, not on a device): rules engine and fixture test (12 tests pass in a local Kotlin compile), snowball clock, stamp card with number wheels, forehead tilt, packs copy, `game_start`/`game_end` `explain`, synthesised sound (no assets).** The Gradle build and UI compile run only on CI (the cloud blocks the Android SDK host); the name key is `נו כבר` until the legal check; games page entry left to its session.
- 8.12.2026: **אליאס on iPhone built on `claude/explain-ios` (E-I, branch only, not merged, not on a device): engine and `ExplainTests` on the shared fixture, snowball clock, number wheels on the stamp cards, forehead mode (rotated screen, tested tilt), packs copied by `build-ios-data.py`, events, Synth sounds (0 new bytes); name key holds `נו כבר` (condition 9).** Open: `ios.yml` result, Rubik and Suez One not shipped, games page tile later.
- 8.12.2026: **Yaniv on Android built on `claude/yaniv-android` (not merged, not tried on a phone): the rules engine passes the shared fixtures (a JVM test), five bots, the table, call and reveal with Assaf, the number wheels, setup with name sets and editable names, the real-cards scoreboard, four languages (ru and ka unread), sounds synthesised in code (0 bytes).**
  Found and fixed a fixture bug: the reference replay drained the recorded reshuffles in `yaniv-games.json` (regenerated; only that field changes). Plain entry `games/yaniv`; the games page session wires the tile.
- 8.12.2026: **Games G0 (shared fixtures and tools) merged to `main` (`0d3065e7`): `explain-rules.json`, tile rule fixture, word-pack source and copy tool, sound register, GROWTH rows; 178 checks pass; session archived.** אליאס builders E-A (Android) and E-I (iPhone) started with the vector tile only; Yaniv builders Y-A and Y-I running; games page after both games per platform.
- 8.12.2026: **Games G0 done (branch `claude/games-fixtures`, not merged, docs and tools only): `tools/fixtures/explain-rules.json` (schema 1, snowball clock) and `games-page-tiles.json` from `tools/explain/`, one word-pack source `content/games/explain/packs.he.json` with `tools/build-games-data.py` (copy and match check), `licenses/sounds.md` register with `tools/check-sounds.py`, GROWTH rows `game_start` and `game_end` for `explain`.** Open: pack file is the design samples (native read pending); the Android asset folder is not git-ignored (builder decides).
- 8.12.2026: **Architect: games in the apps, Android go and iPhone go with conditions (`docs/ARCHITECTURE.md`, f536967); the real box picture and the name `אליאס` are a no-go in store builds until a written legal check (open item A.11).** Build plan and sessions: `docs/handoff/2026-12-08-games-build/PLAN.md`; G0 fixtures, Yaniv Android and Yaniv iPhone start now, אליאס builders after G0.
- 8.12.2026: **Architect: games in the apps (games page, Yaniv, אליאס, number wheels) go on Android and iPhone with conditions** (`docs/ARCHITECTURE.md`): אליאס fixtures before engines, one word-pack source, forehead screen drawn rotated (no orientation change),
  CC0 sound register and a 4 MB asset budget; **the real box picture is a no-go in any store build until a written legal check** (vector tile by default). No code changed.
- 8.12.2026: **PostHog "משתמשים אמיתיים" dashboard fixed (Pini: all tiles failed on his phone; not the phone).** PostHog now rejects `{filters}` on a saved view; the 14 tiles use `{filters.dateRange.from/to}` and all 16 compute (30 days: 79 real devices, 75 new, 10 returning; iPhone 35, Android 26, web 18). Rule for the new Launch dashboard in `docs/OPERATIONS.md`.
- 8.12.2026: **Pini's order: finish the games, then one store version with them, then the launch; link measurement and video run in parallel, nothing forgotten.** Plan updated with the parallel tracks and a checklist (`docs/handoff/2026-12-06-promo-launch/PLAN.md`); next: architect review of the games, then builders.
- 8.12.2026: **Both games design branches merged to `main` (`43596970`, `641397ec`, design only, no image data); both design sessions archived.**
- 8.12.2026: **Games page design done after Pini's answers (decision 104): the אליאס tile uses his front art full bleed (3 crops inside the red face, no name stamp, snow and the `חדש` stamp only; the picture is about 1:1 at 3x on the grid tile, the widest card fades to flat red); biblical names set (no דוד, משה or יהודה, to avoid group members' names) and a set of fictional Chinese-style bots (recommended wording: `בוטים בסגנון סיני`) added; picker of six sets.** Branch `claude/games-page-six` `113f888`, session archived.
- 8.12.2026: **Pini sent a better picture of the red אליאס game (front art 867 x 860, transparent corners; plus a small angled shot).** Uploaded to the private games-page canvas only (the repo is public, so no commit); the designer uses it as the full-bleed tile background, minus the logo and icon strip; sharpness on the widest tile (upscale about 1.25x at 3x) to be checked.
- 8.12.2026: **Pini approved the games page, entry screens, names and number wheels as recommended (decision 104), with two additions: a biblical names set in place of `שמות משלי`, and a set of AI bots with Chinese-style (fictional) names.** The `/app` fix-only deploy permission accepted as recommended. Promo-launch questions still open; nothing deployed. Both design sessions finish the last boards, then the architect review and builders.
- 8.12.2026: **The `/app` link check is live (decision 103): `.github/workflows/app-link-check.yml` (daily 05:41Z plus manual, read only), first run 48016032327 green on `main`; DevOps added it to the daily checks.** It goes red if `/app` is not 200, a store link or preview tag is missing, or a store page is not 200 (if a store blocks runner IPs it can go red on the store pages only; DevOps says which check).
- 8.12.2026: **Yaniv score display final done: the number wheels (a paper drum per seat, one click per point, heavy knocks for Assaf), recommended to replace both the route and the flip board; the same wheel for אליאס on the stamp card.** Branch `claude/games-yaniv-score-final` `01fc417` (not merged, design only), README `design/games-yaniv/score/README.md`; builder impact stage 1: Android +1, iPhone +1 day (site dropped, decision 102); a sound designer would lift the click; not felt on a real phone. Games page: the real red box photo is the full-bleed background of the אליאס tile in the private canvas (600x800, soft on 3x phones), the Yaniv tile 7 fixed.
- 8.12.2026: **Pini: the `/app` share link must stay and stay up to date at all times (decision 103).** Checked live now (08:02Z): 200, Play badge with the share referrer, App Store badge (id6825506333), preview tags and `og-app.jpg`; the live page is the version before the measurement build (that goes live on Pini's ask). Daily check added to OPERATIONS and an automated daily job asked from DevOps.
- 8.12.2026: **Pini: no design for the site now; leave the site as it is, maybe cancel it later (decision 102).** Yaniv and אליאס are apps only (Android and iPhone); the games-page site board (S1) is dropped, the site column of PARITY section 27 is "not planned". The `/app` link and the privacy and support pages are untouched (the stores and the promo use them).
- 8.12.2026: **Pini's "the 7 is off inside the Yaniv card" was the Yaniv tile picture on the games page (an RTL start-anchored SVG text put the 7 on the frame), not the real card faces; the games-page session fixes it, the score session's card-face task is cancelled.** Network: Pini allowed www.bug.co.il, www.zap.co.il and play-smart.co.il in the Default environment so the designer can fetch the real Hebrew game's picture (decision 101); the file is not committed.
- 8.12.2026: **Pini: the אליאס tile is the real game's picture as the whole background, with snow; legally fine per Pini (decision 101).** Version B had no photo (the session's network blocks the shop sites); the manager asks Pini to allow the hosts. Also sent to the designers: names and mode label (decision 100) and the Yaniv card face precision.
- 8.12.2026: **Pini: the Yaniv mode `מול הרכבלים` and the lift names are not clear; make it clear, or choose name sets automatically with sensible names, or let the player edit the names (decision 100).** Brief `NAMES.md` to the games-page session; the score session told. Games page: seven-game canvas done (https://claude.ai/artifact/YNE5drsF8igwHKjGpsR3Kv), אליאס red tile A and a marked B slot added; Yaniv score wheels first playable https://claude.ai/artifact/3z4DcvvggdZD2EhJnoa3xs.
- 8.12.2026: **Sentry GUDI-IOS-5 (first event of 1.2.1+89, symbolicated): a 3 s hang 6 s after launch on a development-kernel iPhone16,2 in Cupertino (ethernet, charging), with SwiftUI freeing text-layout caches and no app function in the frames.** Same device kind as GUDI-IOS-3: most likely Apple's review of 1.2.1 starting; no change to the build, watched (ledger I-58).
- 8.12.2026: **Pini: the אליאס tile should show the real Hebrew game (red) with a layer of snow over it.** Brief updated (`PAGE.md`): the session looks for the real game as a reference and designs two versions: our own red drawing (shippable) and a mock with the real photo (not shippable until legal clears the picture and the name; nothing is copied into the repo). Pini decides on the canvas.
- 8.12.2026: **Pini chose: Yaniv in the `בד מודפס` look, אליאס with the snowball clock (decision 99); the Yaniv progress line must be readable in real time (a rotating, ticking number drum is his idea).** Two design sessions started (briefs `docs/handoff/2026-12-08-games-page-and-score/`): the games page with seven games (five today plus Yaniv and אליאס), and the Yaniv score display then אליאס's climb. Card room and Midnight parked.
- 8.12.2026: **Pini: Yaniv and אליאס are two ordinary games in the existing games list, not an evening hub (decision 98).** The hub is not built; the trip board and the losers' card are parked (ROADMAP). Next: a canvas board for the games page with seven games (rule 7), then the score display decision.
- 8.12.2026: **Pini submitted iPhone 1.2.1 (build 89) to Apple (per Pini; not checked in App Store Connect).** Crash hunt builder finished (`claude/ios-crash-hunt` `f9b59bba`, `iOS` run 48008425847 green, NOT merged, not in build 89): no certain cause for GUDI-IOS-2/4 (build 86 has no symbols); hardening of NaN and infinity paths in the camera math, `peak.json` parsed off the main thread (I-57, I-58). Report `docs/handoff/2026-12-08-ios-crash-hunt/REPORT.md`; next step waits for Sentry events from 1.2.1.
- 8.12.2026: **Two new store alerts on 1.2.0+86 forwarded by Pini: GUDI-IOS-4 (fatal trap in a gesture update that triggers a layout pass, 10 s after launch, Jeddah, iOS 27.2.1; Sentry links it to GUDI-IOS-2, so two users on two iOS majors) and GUDI-IOS-3 (a 3 to 3.8 s launch hang on a development-kernel device in Cupertino, likely an Apple review device).** Neither can be symbolicated (build 86 has no symbols). Crash hunt builder started (`docs/handoff/2026-12-08-ios-crash-hunt/BRIEF.md`, ledger I-57 and I-58); build 89 (hardening and symbols) is still in TestFlight, not in the store.
- 7.12.2026: **Architect: the `/app` measurement build is approved with three fixes** (`docs/ARCHITECTURE.md`): drop `telegram` and `whatsapp` from the crawler filter (they hide Telegram in-app visitors),
  tag test events `is_internal`, one random id per view shared by its events. No code changed by the architect.
- 7.12.2026: **Pini: for now only Israeli WhatsApp and Telegram groups (Hebrew only); the promo video is made together with him: scripts and creative ideas first (the pains the app solves, the local Israeli advantage), only then a Fable production session.** Plan updated (`docs/handoff/2026-12-06-promo-launch/PLAN.md`, stages 2 and 3); the store texts branch merged (`STORE-NOTES.md`): Android Play images date from 2.10.2026 (before the redesign) and should be re-shot before the posts; iPhone screenshot 08 (games) is outdated.
- 7.12.2026: **`/app` measurement built (branch `claude/promo-app-measurement`, not merged, not deployed):** contract rows in `docs/GROWTH.md`; one `sendBeacon` per view (`app_link_view`, plus `app_download` `trigger: redirect` on phones, `badge` on clicks), kill switch, internal flag, hidden page and crawlers skipped; Play `utm_campaign=launch-2026`, Apple `ct`; `PT` empty until Pini sends it. 14 local tests pass.
- 6.12.2026: **Architect: promo `/app` measurement approved with conditions** (`docs/ARCHITECTURE.md`): GROWTH contract first, field `link_source`, one `sendBeacon` per view with no stored id
  and no library so the redirect never waits, same `s` value for Play and Apple `ct`, JS-only plus visible-page and crawler checks; inside the policy. No code changed.
- 6.12.2026: **Promo stage 0 store texts written (docs only): iPhone 1.2.1 What's New and reviewer notes, Google Play `0.1.1230` notes (he, en, ru), and a screenshot check (iPhone scene 08 games is outdated; Android store images are from 2.10.2026).** `docs/handoff/2026-12-06-promo-launch/STORE-NOTES.md`, branch `claude/promo-store-notes`, not merged; nothing sent to any store.
- 6.12.2026: **Pini asked to promote the app in WhatsApp and Telegram skier groups with a promo video and measurement per group (visits, platform, clicks, installs); stores first.** Plan `docs/handoff/2026-12-06-promo-launch/PLAN.md` (stage 0 stores, 1 measurement with architect review, 2 video with a canvas storyboard first, 3 kit, 4 launch); questions for Pini in the plan; nothing posted, nothing deployed.
- 6.12.2026: **iPhone version 1.2.1 build 89 uploaded to TestFlight from `main` `6424a8a1` (round 2 fixes I-34, I-36, I-39 to I-48, I-50 to I-56 and the two crash fixes; Sentry debug symbols uploaded for the first time; not tried on a device, not submitted to Apple).** Two failed attempts first: run 87 (the same-code gate needs the full run on `main`, not on a branch) and run 88 (Apple closed the 1.2.0 train after approving build 86; version bumped to 1.2.1). Design reviewer (`design/redesign/review-ios-round2.md`, run 47565144875): GO on top row, dock, menu tiles, pass, recording card, day page; NO-GO G1 games page header in the status bar (fixed in `d737dde2`, not re-shot); I-48 and I-44 not shot; nits: white thumb ring, AX2 recording title wraps.
- 5.12.2026: **Pini chose one build with all of round 2 plus the two crash fixes; merged into `claude/ios-batch4` (`b8c91744`: ios-gesture-traps with ios-storekit-modal, camera, chrome, games-page, pass-trip, record-card, day-film), ledger conflicts resolved row by row; the `iOS` push run and the full `ios.yml shots=all` run 47565144875 started.** Not on `main`, not on a device; the design reviewer and TestFlight come after the full run is green.
- 5.12.2026: **GUDI-IOS-2 builder done: no certain cause (the app frames have no symbols); `claude/ios-gesture-traps` `daf0d73` hardens the NaN-to-Int traps in the elevation, camera and run-choose code on top of the StoreKit fix; `iOS` run 47553144482 green; not merged.** Round 2 builder branches waiting for the one integration build: ios-day-film, ios-record-card, ios-pass-trip, ios-chrome, ios-camera, ios-games-page, ios-gesture-traps (ledger I-39 to I-56).
- 5.12.2026: **Second store crash GUDI-IOS-2 (ledger I-56, trap in a gesture closure, no function names): the Sentry symbol upload of the build 86 release failed (`--include-sources=false`); DevOps fixed `ios-release.yml` in `200c6ba` (a failed upload now stops the release before TestFlight; not yet tested live).** Builder `session_017QrNw72Ai3NJTNEzHGMziC` reviews the gesture code changed since build 85 on `claude/ios-gesture-traps`; same device and anonymous visitor as GUDI-IOS-1: NOT Pini's phone (his is an iPhone 14); a real user in Tel Aviv on an iPhone 17 class device (iPhone18,3), iOS 26.6.2, Hebrew, first seen 5.12 14:13Z on the App Store build 1.2.0+86, two crashes in four hours, kept using the app (my earlier guess that it was Pini was wrong).
- 5.12.2026: **Sentry GUDI-IOS-1 (fatal, store build 1.2.0+86, one event): closing the StoreKit page of the resort app crashed; fixed on `claude/ios-storekit-modal` `150b5511` (ledger I-39, `iOS` run green, not on a device, not merged).** Pini has many more finds on the store build: new intake session `session_017QrNw8ZMxy1VL1rQ5UHEks` (round 2, ledger from I-40) replaces the first intake session (archived, 758K tokens); Monday item 3414434251.
- 5.12.2026: **Pini: build 86 was submitted in iPhone version 1.2.0 and Apple approved it (not checked in App Store Connect; release is manual and phased).** Ledger rows stay IN-BUILD (TestFlight build 86), none VERIFIED row by row; open: I-1 part 2, I-37 (max speed shows a dash), design reviewer shell shots (run 47276394107).
- 4.12.2026: **iPhone build 86 (batch 3, 33 fixes) uploaded to TestFlight from `main` `1768101d`: full `ios.yml shots=all` run 47281982472 green on `de58cdfd` (docs-only difference), `ios-release.yml` run 47297013927 green, "Upload succeeded" 08:35Z; not submitted to Apple (Pini submits).** Nothing VERIFIED yet in the ledger; Pini asked to know the build number and what remains open.
- 4.12.2026: **Android `0.1.1230` built from `de58cdfd` (`android` run 47281948889 green; preview APK in release `android-preview`, store file `ski-store.aab` in release `android-store`), given to Pini to test on his phone and upload to Google Play himself.** Same Android code as `d914e4a5`, whose full `android-qa` run 598 was green (only 5 lines of `i18n/strings.json` differ). Not done: design reviewer on-device go/no-go for the I-3 back, the I-13 season sheet and the internal About; film memory still unsolved.
- 4.12.2026: **Android run 47280846598 on `b8d4cb04` failed (`MomentTextTest`, org.json): the batch 3 merge left three keys twice in `i18n/strings.json` (`app.season_tile_flight`, `_buy`, `_when_sub`; Python accepts duplicates, org.json does not). Duplicates removed (identical text), checks green; no store file was built from `b8d4cb04`. The fix changes a non-docs file, so the iOS same-code gate needs a new `ios.yml shots=all` run before TestFlight.**
- 4.12.2026: **Pini: merge all iPhone fixes to `main` and send to TestFlight; bring in the Android fixes too.** iPhone batch 3 merged to `main` (`b8d4cb04`, `iOS`, `android` and `tests` push runs started); full `ios.yml shots=all` run 47280906366 started for the same-code gate, TestFlight dispatch after it is green. Android: the 3.12 fixes (I-3 back, I-13 season sheet ring and tiles, hidden internal switch) were already on `main` since `d914e4a5` (3.12 13:45Z, run green); the earlier "not merged" note was wrong. Not merged: the film-memory branch (unsolved, temporary diagnostics).
- 4.12.2026: **iPhone batch 3 integration done (`claude/ios-batch3` `ff023d95`): `iOS` run 47275648771 and simulator run 47276383640 green, 33 ledger rows IN-BUILD, none VERIFIED, not on `main`; not in it: I-1 part 2, I-2 (store shots), I-3 (Android `claude/android-back-exit`), I-13 Android part.** Pini told; the last TestFlight upload is still 2.12 16:26 Israel time. Session `session_017QrNw9RisFPBUUT3GL2YCL` archived.
- 4.12.2026: **Card room redone: playable republished at the same link https://claude.ai/artifact/7LgocFNe7icVT5s8grcXmY (real CC0 card sounds, redrawn deck with original courts, baked felt and wood, brass and enamel plates).** Sent to Pini; stills, README and final report follow (`session_017QrNwAKeGtvNYorkiB9yyV`).
- 4.12.2026: **Score redesign, אליאס playable: five progress displays plus today's route behind a switch, "סיבוב בדיקה" plays the fixed 2/9/10-of-12 round: https://claude.ai/artifact/5HSRBNoWPWQgGgeeTDGnsn.** Sent to Pini; stills page, READMEs and builder-handoff change lists next (`session_017QrNwAYrmNJzZv9CcBTBYd`).
- 4.12.2026: **Yaniv third card style "Midnight" (`חצות`) done and merged (design only): playable https://claude.ai/artifact/BRDPifJU4AX4gyvHvhTrf1, stills https://claude.ai/artifact/2vSdPMTidSqmM9A6AVLQDg, files `design/games-yaniv/third/` and `prototype-third/`.** Pine cabin table by moon and stove, midnight foil stock, drawn court figures, 24 CC0 sounds reused from the card-room set; a before/after proposal to lift the default deck. After stage 1: site 2-3, Android 3-4, iPhone 3-4 days; courts and jokers by an illustrator 5-8 days. Not held on a phone, not listened to, Safari Ogg untested. Session `session_017QrNw7e4iWgGpGXNeoxySQ` archived.
- 4.12.2026: **iPhone status for Pini: not ready for testing as one build.** 30 ledger rows are FIXED-BRANCH, none VERIFIED or on `main`; the last simulator build (run 47118466452, `claude/ios-batch1` `8c31665d`, 3.12 13:42Z) lacks six later fixed branches (I-34 to I-38 and shots); build 85 on TestFlight predates all of it. Batch 3 integration session `session_017QrNw9RisFPBUUT3GL2YCL` merges them and builds once (`BATCH3.md`).
- 4.12.2026: **Yaniv third card style "Midnight" (`חצות`): first playable https://claude.ai/artifact/BRDPifJU4AX4gyvHvhTrf1 (switch in settings), sent to Pini; stills, faces and docs follow (`session_017QrNw7e4iWgGpGXNeoxySQ`).**
  voice not in stage 1 (and only on the phone with a Pini-approved policy line if chosen), Rubik and Suez One under OFL with the licence files and the decision 36 fallbacks. Rooms stay boards only. No code changed.
