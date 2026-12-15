# Clear the table (15.12.2026)

Pini asked (15.12.2026, apps live in the stores): list everything postponed, marked "later", or never reached.
This file is an **index of pointers**, not a copy: every item lives in its own document (source in the last column), per the no-duplicates rule.
Built from two read-only scans (ROADMAP, PARITY, OPERATIONS, QA; and all ledgers) plus four checks I ran myself (marked **verified**).
Items an agent flagged "unclear" are listed as unclear. Nothing here was changed in any system.

## A. Before the opening (20.12) and before the trip (10.1)

| # | Item | Owner | Source |
|---|---|---|---|
| A1 | iPhone 1.3.1 build 97 in TestFlight (has tour parity 2); Pini tests on his phone, then submits. Build 95 in Apple review lacks it | Pini | ledger P-37 |
| A2 | Android: 0.1.1448 (waiting for Google) lacks the cover fix `57176a1e`; a new store build is needed, Pini uploads | manager builds, Pini uploads | P-37 |
| A3 | **Entry insurance line (30,000 GEL, since 1.1.2026) is not in the app anywhere (verified: 0 hits in `i18n/strings.json`)**. Needs Pini's wording, then practical info, trip card, season sheet | Pini decides text | ROADMAP:412, research 13.12 |
| A4 | **Server backup is off**: `server-backup.yml` runs only when repo variable `BACKUP_ENABLED` is `true` (verified); needs Pini's key and a restore test. Live accounts and groups exist now | Pini | STATUS Part A item 7, OPERATIONS:125 |
| A5 | **Measurement is blind to feature use**: the redesigned apps send no map, run, status, food or share events; no country, no `first_frame_ms` | architect + Pini (contract) | ROADMAP:691,712, analyst baseline |
| A6 | Apple age-rating answers (location sharing, dating) by 15.1.2027 | Pini | ROADMAP:711 |
| A7 | **OSM watcher for the new runs is not scheduled (verified: no workflow runs `tools/newruns`)**; real lines need a GPS recording after 20.12, an MTA answer, or OSM edits | manager (needs Pini's yes for a daily job) | new-runs-geometry-2/REPORT.md s.8 |
| A8 | Two drafts never sent: group message asking for a GPS recording, email to MTA | Pini sends | new-runs-geometry-2/REPORT.md s.6 |
| A9 | After 20.12 re-checks (trigger fires 21.12 07:00Z): T-bars, carpet, night lighting wording; Khada and old Snow Park removal; first OPEN lift in the status feed; `PENDING_CONFIRMATION`; MTA marks 7 snow trails, we light 3 | manager | trigger `trig_01XF49mf...`, STATUS C.18, ROADMAP:412,717 |
| A10 | Sadzele may be closed for seasons (single source): check, then decide wording | Pini decides | ROADMAP:410 |
| A11 | iPhone permission text is English only: `NSLocationWhenInUseUsageDescription` in `app/ios/project.yml`, no `InfoPlist.strings` (**verified**) | small builder | ROADMAP:452,500 |

## B. Known bugs and gaps, not blocking

iPhone
- I-32 and I-49: record start, separate GPS-search page only partly built (first-time sheet, blocked dialog, far-from-mountain sheet, notification ask) | LEDGER I
- I-37: recording view max speed shows a dash; painted day, speed ring, see-ridge not built | LEDGER I
- I-55: no two-finger tilt on the 3D model | LEDGER I
- I-57, I-58: crash GUDI-IOS-4 and the launch hang; hardening shipped, cause unconfirmed; branch `claude/ios-crash-hunt` not merged; waits for Sentry events from 1.2.1+ | LEDGER I
- P-12: Sentry alert rule 1615763 on `gudi-ios` never fired on a test | ledger P
- Yaniv saved-game card (E3), IY3, IE4, AX2 header chip, refused-entry haptic, other haptics; אליאס count-in and last-word screen differences | PORT-IOS-REMAINING.md
- Recorder has no live activity feed (standing, near lift, break, run-done sheets unwired); temperature tags over the mountain not built | ROADMAP:453, PARITY:606
- Picture-fallback cover and end of the tour still marginal (live model fine by numbers) | ledger C-1
- Menu sheet may lay out left to right in Hebrew (found by D1b, no ledger row) | STATUS 13.12
- a11y: XCUITest pass, Food VoiceOver, visible exit on sheets (Pini scoped it out), AX2 nits | ROADMAP:436,446,689

Android
- Film memory growth (+90 MB per film, emulator only; Pini's phone showed nothing); `android-qa` redesign5 red on `main` | STATUS P.30
- L-6 marks drift while panning: fix 2 partly merged (`381d4767`), later changes dropped (redesign3 hung); Pini has not retested. L-5 clusters not retested | ledger L
- 54-card gather in Yaniv not built | FIXES-REMAINING.md
- Old-design code (`home/`, MainActivity fallbacks, `Redesign.on` gate) still in the tree; `peak-poc.json` still in assets; Play size warning; Baseline Profile | ROADMAP:443,450,456,626
- Shelf nits batch: tags and lines over shelf cards, tap-on-run modal vs jump, "longest" chip, sun chip, large-text top pill, overlay tap-through audit | ROADMAP:438-454
- UX pass part 2 never reached: field editor sheets, baggage field, remove top "אני", village tap opens food | ROADMAP:464-465
- Menu tile heights: emulator printed one value (273 px); phone check owed | P-4

Both
- Run card of an approximate run has no share or from-to line (no data source, decision 110) | ROADMAP:716
- Lift status server job runs; an OPEN lift was never seen on the page | STATUS C.18
- Weather: `cloud_low`, snow/visibility layer, ridge-wind rule for Kudebi and Sadzele | ROADMAP:558,645

## C. Built, never tried on a real phone

- iPhone: 49 of 68 ledger rows IN-BUILD (I-4 to I-56; only I-2 VERIFIED); I-59 to I-68 merged but rows stale
- Tour on both apps (Tatra 3, T-bars, snow, night glow, Kobi 3 star, cover): CI shots and numbers only
- Launch feedback A1-A3 and I1-I3 (lift flag, shelf pill, edge chip, compass label, one food map): frame cost and memory unmeasured
- Games on both platforms: feel, sound, haptics; iPhone forehead tilt, silent-switch audio
- Camera player: Pini says it plays; CI never proved it (only Soliko and Kudebi have a YouTube link; more links owed by Pini)
- QA phone tables (iPhone pre-submission, ski-day states, two-phone flag) never filled | QA.md:11-79,220,301,313

## D. Parked features (each needs a Pini decision)

- Run videos play inside the app (architect said go; canvas board never drawn) | ROADMAP:424, STATUS item 27
- Separate "My groups" screen; meetup creation for guests; "+ meetup" pill on the iPhone group tile | STATUS items 25-26
- First-run hints, onboarding, hint measurement (Pini: judge after the January trip) | ROADMAP:469-471,553
- Hotels list with reviews, day planner in "what now" (L-4) | ROADMAP:413
- Descent redesign and its six questions (decision 107: after launch) | ROADMAP:709
- Native Hebrew read of the 475 אליאס words; Yaniv court-figure illustrator phase 2 (three lines, B recommended); shouts recording; card room and Midnight styles | ROADMAP:697-704
- Share card for new items; "first to ski Tatra 3" hooks | ROADMAP:411
- Block entry to the old-design site (selective); retire old site (decision 102) | ROADMAP:413-414
- Sign-in with Apple on the site; own domain; dedicated support address (K.8 closed: keep) | APPLE.md
- Premium Skipass tile (C-10), real snow-gun photo (C-6) | ledger C
- Play feature graphic 1024x500 and icon in the new design; App Store header | ROADMAP:455,548,566
- Live-mountain render ideas (30 km terrain ring, one graded mesh, sea of clouds, Kazbek label) | ROADMAP:482-510
- Alerts outside GitHub for the daily job; Sentry and PostHog quota alerts | OPERATIONS:126-127
- Lighter Android test and release process (Pini postponed) | ROADMAP:457
- Self-hosted Mac if the wait stays above 5 min; Xcode 27 before April 2027 | ROADMAP:427,448
- Tester raw-log export (consent wording, privacy line) and field calibration | QA.md:185-212
- Data: old map gaps (Soliko 2, Firni, Shino, Baby, Alpina), official-map name compare, first/last lift hours | ROADMAP:393-403,574,588

## E. Housekeeping (manager, no decision needed)

- Ledgers say OPEN or NEW for work that is merged: C-1 to C-12, L-1 to L-3, P-7 to P-10, G-1, I-3, I-13, I-59 to I-68. One sweep
- `KNOWN-ISSUES.md` item 4 is wrong (live lift status has run since 12.12)
- `docs/STATUS.md` is 243 KB (limit 60 KB) with duplicate table rows; move old log and finished rows to the archive
- Idle sessions that can be archived (work merged): `session_017QrNw6F3LYnDuWYWhzxXEx`, `session_017QrNw9xptTChvm97MPbArc`, `session_017QrNw86Ww1rDBvJ9UN2szx`, `session_017QrNw5zDrwy7jpjJomLjMb`, `session_017QrNw7AqrjWkpgRYdc8fiA`, `session_017QrNw82nhajtLWcYnPSGmq`, `session_017QrNw7qou55KsQvDdX1usr`, `session_017QrNw6yWECfLwNLmUMsN9V` (the last one is blocked and was superseded by A-W5 to A-W7)
- 94 remote branches not merged into `main`, most stale; deletion is Pini's (cannot be done from the cloud), `docs/handoff/2026-12-02-branch-cleanup/`
- Monday board: item 3438722850 (share video) and an item for the Android cover and build 97 are not updated
- Key table in `docs/OPERATIONS.md` is stale (Apple rows say "not created")
- PARITY iPhone "gap" cells that look stale (food shell, אליאס tile, WN tiles): one pass to close or confirm
