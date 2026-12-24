# Dayrec 24.12.2026: one checklist of findings, decisions, fixes and the parallel plan

Purpose (Pini, 19:35Z): everything found and decided since the problems were found today, in one place, so that nothing is missed. The manager keeps it current; builders report to the manager, who updates the rows. Times are UTC. "Data channel" = Pini's words relayed by the data session (`session_017QrNw8Yh2ipAPyyCQTitHY`); his own words are in the original messages, this file translates.
Status words: BUILDING (a builder is on it), PLANNED (approved, not started), DESIGN (canvas first), WAITING-PINI, DONE (merged and checked), UNCONFIRMED (reported, not verified by the manager).
"Proof" = the test or phone check that closes the row. A row is not DONE until its proof is recorded here.

## 1. Findings

| # | Finding | Source and confidence | Fixed by |
|---|---|---|---|
| F1 | Drive test on 0.1.1553: 15 minutes shown as 4 | Reported by Pini; cause by code reading only: Android counts elapsed time first to last GPS fix, iPhone counts wall clock. UNCONFIRMED, not reproduced | not assigned (ROADMAP small items); check after P1 |
| F2 | The same drive recording never reached the server | Hypothesis, not observed: the end-of-day screen probably deleted it. The only phone row on the server is the 23.12 walk (0 points), which was NOT deleted and uploaded on 24.12 | P1 (the cause is removed either way) |
| F3 | Why the deletion exists: added around 27.11 because the list filled with 35 test days (data session; "P.23" in the code). The code deletes the file and cannot tell "did not ski" from "no reception" | Code read (Android `DayMountain.kt` ~176-181, iPhone `ShellDayEnd.settle` ~45); the history of the rule is from the data session | P1 |
| F4 | Android far-from-Gudauri sheet: dismissing it or choosing the sample day calls `DayRec.cancel()`, which deletes the recording (`LiveDay.kt:364,366`, `DayRec.kt:76-86`). iPhone: the far sheet appears before recording starts, so nothing to delete there (builder confirms) | Code read | P1 Android |
| F5 | iPhone list hides a recording with no real descent (`DayListRules.listed`, `MyDaysV2.swift:301`); the end screen does not open the day either, so after P1 such a day is kept but reachable nowhere in the iPhone UI. iPhone has no reachable per-day delete (buttons only in the old unbuilt `DaysScreen`); its delete also leaves `<start>.moments.json` behind. iPhone record and cut tags are hard-coded off. Android lists every file | Code read by a sweep and by the P1 iPhone builder | A1 and A2 (visibility); delete: not assigned |
| F6 | Trip card counts a stop and restart as two days (Android `MyDaysRules.sum` `days.size`, iPhone same rule); menu counts files (`LiveMenu.kt:122`, `LivePeople.kt:560`) | Code read | A1 |
| F7 | End-of-trip summary is built for every recording with a descent on the last ski day (`Moments.kt` trip block ~454, `MomentsStore.tripOf`); the trip day counter is +1 per recording (`Moments.tripAdd`), so it also feeds the summary's days, the 2-day minimum rule and the first-colour day number. Same on iPhone | Code read | L3 and L4 below |
| F8 | Android records barometer pressure about once a second but writes it only inside a GPS point (`DayRecService.kt:232,260`); iPhone records no barometer. A GPS hole therefore loses height on both | Code read | P4 (ii) and (iii) after the trip |
| F9 | Uninstall or cleared app data still removes the files; no code can prevent that. A guest identity dies on uninstall, so the server copy cannot be reached by that user after it | Architect | restore screen, after the trip |

## 2. Decided by Pini

| # | Decision | When | Status | Branch or commit | Proof |
|---|---|---|---|---|---|
| D1 | The app never deletes a recording by itself, in any circumstance. Everything stays on the device. Only the user deletes. Build approved on both platforms, no store upload | 19:08Z and 19:15:57Z ("yes, let him start") | BUILDING | Android `claude/dayrec-keep-android` `a99df5e4`; iPhone `claude/dayrec-keep-ios` `9cf2bfc` (neither merged) | Android: unit test and a QA step that a no-descent day is still there after the end screen; iPhone: app test `DayKeptTests`; phone check: stop a short recording with no descent, reopen the app, the file is kept (Android: shows in the list; iPhone: the file is kept, not visible until A2) |
| D2 | The server gets a short list of events during a recording (not tons of data): enough to show the runs skied and for us to analyse each recording | 19:09Z | PLANNED (gated, see section 5) | none yet | server test of the new `running` value; a recording killed mid-way leaves a row |
| D3 | Interval: every 15 minutes and once at stop | 19:33:47Z ("yes to both") | PLANNED (gated) | none yet | same as D2 |
| D4 | A descent with no GPS reception is saved | 19:11Z | PLANNED (P4 (i)) | none yet | shared fixture cases: gap under 30 minutes, drop 50 m or more |
| D5 | A day is a calendar date and holds all its recordings. A recording is never a day by itself. No separate group for days without descents | 19:23Z | DESIGN (A1) | none yet | canvas approved by Pini; grouping fixture on both apps |
| D6 | A recording that spans dates belongs to the date it started (start date in the recording's header time zone, default Asia/Tbilisi, the server's rule) | 19:24Z | PLANNED | none yet | shared date cases, fixture `dayrec-summary.json` `days` extended |
| D7 | List rule: a day shows only recordings made in Gudauri that have a run recorded. Everything else is kept behind ONE entry at the bottom of the list, with date, length and location (or "no location received"). No-GPS descents stay in the day, so their detection comes first | 19:30Z (replaces the earlier "visible inside its date" idea) | DESIGN (A2) | none yet | canvas approved; the entry lists every hidden recording |
| D8 | "Day = date" (step A) goes before the trip unless a big risk shows; if one does, tell Pini before building. Design starts now | 19:33:47Z | DESIGN | none yet | the manager's risk note, below |
| D9 | "Biggest day" in records becomes per date, in step B. WHEN it enters is NOT decided (19:46Z: no decision yet) | 19:33:47Z, timing open since 19:46Z | PLANNED, timing open | none | n/a |
| D10 | End-of-trip summary appears once, after the last recording of the last ski day, fixed before the trip, both apps | 19:34:59Z | PLANNED (L3, L4) | brief `docs/handoff/2026-12-24-trip-summary-once/BRIEF.md` | shared fixture cases; phone check: two recordings on the last ski day, the summary only on the second |
| D11 | The work on this change is done with Opus 5.6 sessions, precise, nothing affected missed, no regression ("the app's central feature") | 19:29Z | rule | n/a | n/a |
| D12 | Run everything that can run in parallel, without the workers stepping on each other | 19:36Z | rule, section 6 | n/a | n/a |
| D13 | Standing limits unchanged: no list build before he approves the design; nothing live on the server and no store or TestFlight upload without his own yes | earlier | rule | n/a | n/a |
| D14 | Timing: everything discussed today is fixed within the next day or two, nothing waits and nothing is delayed; if test data is missing, use mock data or find another way | 19:37Z (data channel) | rule, plan in section 8 | n/a | mock proof is labelled as mock; a real phone run is still his |
| D15 | No user restore screen for now ("מסך שיחזור לא צריך כרגע"); server saves every 15 min and at stop stay (D2, D3), so a restore can be built later | 19:42:58Z (answered W4, relayed by the data session, his words verbatim) | DECIDED, nothing to build | n/a | n/a |
| D16 | Step B: ONE screen per day that merges all recordings of that date, intended BEFORE the trip (not after, as section 6 said). Sensitive area: no bug may break today's day behaviour or anything already counted. Words relayed by the data session with his Allow card | 19:46:22Z | DIRECTION DECIDED; design first, build only after he approves the canvas | design: same canvas as A1/A2 (one design, not two) | a date with ONE recording shows exactly today's numbers, film, story and share; no saved recording is rewritten; same cases on Android and iPhone; "biggest day" per date NOT decided yet (D9) |

## 3. Proposed by the architect or the manager, not decided by Pini

| # | Item | Status | Proof |
|---|---|---|---|
| P1 | Order after P1 (architect follow-up 8, `docs/ARCHITECTURE.md`): P2, P4 (i), then P3 | PLANNED | n/a |
| P2 | Prove a recording survives the app being killed at any moment | PLANNED, after P1 merges (shares `qa/run.sh`) | a test that kills the process and reads the day |
| P3 | Checkpoints: read-only snapshot of the day file outside the recorder (no lock, no write in the recorder folder, a half last line dropped); Android a separate job, iPhone a timer on its own queue; only if the summary changed; failures dropped, no retry bursts; `health.end` value `running` (additive, in both fixtures); per-user put cap about 150 a day; server allow-list deployed before any app sends it; client treats `bad_shape` as stop for that recording; the switch still gates | PLANNED, gated | server and fixture tests, then a phone run |
| P4 (i) | No-GPS descent, analysis only: height on both sides of the hole (Android point pressure if present, else GPS altitude); an unidentified descent (empty `n`) only if the drop is 50 m or more and the hole under 30 minutes; never a guessed run; a recording with no fix at all is a kept day with no descents | PLANNED (architect GO now) | shared fixture |
| P4 (ii), (iii) | Android pressure-only samples during holes; iPhone barometer | after the trip | n/a |
| P5 | Step A split: A1 groups by date and shows every recording inside its date (nothing hidden); A2 adds the hide rule and the bottom entry after P4 (i) | proposed, Pini not asked explicitly | n/a |
| P6 | End-of-trip fix as display-time rule plus counting by distinct dates (`last_day` in `history.trip`), stored moments untouched | PLANNED | see D10 |
| P7 | Restore screen for the user, after the trip (needs a read action, canvas and policy text) | proposed | n/a |

## 4. Waiting for Pini

W1 Design approval (canvas) for A1, A2 AND the unified day screen (D16), including the bottom entry text in four languages. W2 Hebrew privacy text "during and after" (four languages; ru and ka unread by a speaker); `/privacy` is not deployed. W3 Wording of the "recording was not saved" sheet after P1 (proposed text from the builder goes to him; nothing invented). W4 Restore screen: ANSWERED 19:42:58Z, not needed for now (D15); no policy sentence for a restore purpose is needed until it is built. W7 iPhone moments history is built only when a story is opened (Android: when the recording ends): count earlier unopened dates of the trip too? It changes numbers on ordinary iPhone days (records, first colour, new runs), so NOT done in the summary-once lane; recommendation yes, parity with Android, small change with tests (ROADMAP small items). W5 Anything live on the server (allow-list, cap, migration), and any store or TestFlight upload. W6 Whether the Android store AAB and the iPhone build are rebuilt as soon as P1 and L3 merge.

## 5. Do not ship

Android store file and preview `0.1.1553` and iPhone 1.3.3 build 105 carry the deletion: not to be uploaded or submitted. New builds only after P1 (and L3) merge. The published store versions probably carry the deletion too (the rule dates from the end of November); not checked per build.

## 6. Parallel work plan

Principle: one branch per item, each file has one owner at a time, shared fixtures have one owner, merge to `main` only after the branch run is green, one merge at a time, each branch merges `main` in before its CI run. Models: Opus 5.6 (D11). Nothing here is opened yet except L1 and L2; sessions open when Pini says so in the manager session.

| Lane | What | Session | Branch | Owns (files) | Must not touch | Starts when | Merge order |
|---|---|---|---|---|---|---|---|
| L1 | P1 Android | running `session_017QrNw6ihFGTV2FzbsLqsxg` | `claude/dayrec-keep-android` | `redesign/DayMountain.kt` (delete block), `dayrec/DayRec.kt` `cancel()`, `redesign/LiveDay.kt` far sheet, `redesign/KeepRules.kt`, `qa/run.sh` step | recorder files, `server/`, `i18n/strings.json`, list files | now | 1 |
| L2 | P1 iPhone | running `session_017QrNw9gU8ZVfV9k51KD368` | `claude/dayrec-keep-ios` | `Shell/ShellDayEnd.swift`, its callers, `GudiDomain` KeepRules, test `DayKeptTests` | `DayRecorder.swift`, `server/`, `i18n/strings.json`, `MyDaysV2.swift` | now | 1 |
| L3 | Summary once + trip days by date, Android (owns the moments fixtures) | new | `claude/trip-summary-android` | `dayrec/Moments.kt`, `dayrec/MomentsStore.kt`, `tools/fixtures/dayrec-moments*.json`, `tools/dayrec/` moments rules | `DayMountain.kt` (filter in the moments load layer instead), recorder files, `dayrec/upload/`, list files | now | 2 |
| L4 | Same, iPhone (merges L3's shared commit) | new | `claude/trip-summary-ios` | `GudiDomain/DayRec/DayRecMoments.swift`, `Gudi/DayRec/MomentsStore.swift` | the shared fixtures, `DayRecorder.swift`, `MyDaysV2.swift` | after L3's fixture is pushed | 2 |
| L5 | A1 and A2 design (canvas, no code) | new designer | `claude/days-by-date-design` | canvas page for the days list, `design/handoff/2026-12-24-days-by-date/` | all app code | now | any (docs) |
| L6 | P4 (i) no-GPS descent analysis, Android (owns the analysis fixture) | new | `claude/dayrec-gap-android` | analysis code for descents across a hole, a new fixture `tools/fixtures/dayrec-gap.json`, `tools/dayrec/` gap rule | moments files (L3), recorder files, `dayrec/upload/` | now | 3 (after L3) |
| L6i | Same, iPhone | new | `claude/dayrec-gap-ios` | its analysis code | shared fixtures | after L6's fixture is pushed | 3 |
| L7 | Server for P3: allow-list `running`, per-user cap, contract, `dayrec-day.json` fixture. No live apply | new | `claude/dayrec-checkpoint-server` | `server/` dayrec files, `server/CONTRACT.md` dayrec section, `tools/fixtures/dayrec-day.json`, `docs/GROWTH.md` rows | app code | now (architect verdict exists) | 4 |
| L8 | Policy text "during and after" (he, en, ru, ka) and store-form notes. Not deployed | new | `claude/dayrec-policy-checkpoints` | `docs/PRIVACY.md`, `site/privacy.html` via `tools/build-privacy.py`, `docs/PLAY.md`, `docs/APPLE.md` notes | code | now; Hebrew goes to Pini before merge | any (docs) |
| L9 | P2 kill-survival tests | after L1 and L2 merge | `claude/dayrec-kill-proof` | new test files, one `qa/run.sh` step | `run.sh` edits while another branch is at the head of the queue | after 1 | 5 |
| L10 | P3 app checkpoint job, Android first (owns `dayrec-summary.json` changes), then iPhone | new | `claude/dayrec-checkpoint-android`, `-ios` | `dayrec/upload/` new job file, iPhone `Gudi/DayRec/Upload/` | recorder files, `DaySummary.dayOf` (read only) | after L7's contract is on `main`, after L6 and L1 merged | 6 |
| L11 | A1 build (group by date, trip count by date; Android owns a new fixture `tools/fixtures/days-by-date.json`, iPhone follows) | new | `claude/days-by-date-android`, `-ios` | `redesign/DayList.kt`, `redesign/MyDaysRules.kt`, `LiveMenu.kt` count, `LivePeople.kt` count, iPhone `MyDaysV2.swift`, `MyDaysRules.swift`, `i18n/strings.json` (new keys) | `DayMountain.kt`, moments files, recorder files; reads the date rule from `DaySummary.dayOf` | after Pini approves the canvas | 7 (after L3) |
| L12 | A2 build (hide rule, bottom entry) | new | `claude/days-hide-entry-*` | list files again | as L11 | after L11 and L6 merged, canvas approved | 8 |
| L13 | Release builds: new Android store file and preview, iPhone TestFlight (decision 112 gate) | manager | `main` | n/a | n/a | after L1, L2, L3, L4 (and L11 if ready) merged, branch and full runs green | after 2 |
| L14 | Step B build: one screen per day over all recordings of the date (D16). The user restore screen is OUT (D15) | new, two sessions (Android owns the fixture, iPhone follows) | `claude/day-screen-android`, `-ios` | day screen files, route `days/<id>`, new fixture `tools/fixtures/day-screen.json` | recorder files, moments files, P1 files | after Pini approves the canvas AND the architect has looked (rule 11) | after L11 |

Shared files, one owner: `docs/STATUS.md`, Monday, this file: the manager only (builders put their log line in the report). `i18n/strings.json`: the Android builder of the item; the iPhone builder merges it. `tools/fixtures` files: as the owner column. `qa/run.sh` and `.github/qa-parts.tsv`: scenes go in new functions, conflicts are resolved by the manager at merge, only the branch at the head of the merge queue edits shared parts. `docs/PARITY.md` rows: the Android builder of the item. Recorder files (`DayRecService.kt`, `DayLog.kt`, `DayEngine.kt`, `DayRecorder.swift`): nobody. `DayAnalysis.kt` and the iPhone analysis: L6 only.
Capacity limit (my rule, not Pini's): at most two iPhone branches run CI on the Mac runner at the same time; the runner often has no machine (queue, not code).
Risk of step A before 10.1 (estimate, no big risk found for A1): medium; A2 depends on L6 and the canvas and may land after the freeze (about 4 to 5.1, estimate); the manager tells Pini before building A2 if it will not fit.

## 7. Replaced plans (do not follow these in `BRIEF.md`)

- "Two list items passed for planning": item 2 (a separate group for no-descent days) was dropped by Pini at 19:23Z; item 1 (same-date recordings as one day) became D5 and D6.
- "Pini's correction" section: its list rule was replaced by D7 at 19:30Z.
- "Suggested order after P1" and "Proposed split" in the impact section: replaced by section 6 here (A1 and A2).
- "Pini's decisions of 19:29 to 19:34Z", note on the end-of-trip summary "not Pini's decision yet": out of date; D10 is approved.
- The two 23.12 ROADMAP items on proving the upload with a fake GPS day: superseded by D1 and P2.

## 8. Two-day plan (Pini 19:37Z, planning only; estimates are mine, not measured)

Reading: the timing replaces the "after the trip" placements for the hiding rule (A2), no-GPS descents (P4 (i)), the server saves (P3) and step B. Not waived: no regression, his approval of the list design, the Hebrew privacy text, anything live on the server, store and TestFlight uploads. The restore screen is still his open question.

**Wave 1, target done and merged by the evening of 26.12 (estimate):** L1 and L2 (P1), L3 and L4 (summary once, trip days by date), L5 then L11 (A1, if the canvas is approved by the morning of 25.12), L6 and L6i (no-GPS descents, analysis and fixtures), L7 (server allow-list and cap on a branch, no live apply), L8 (policy text), L9 (kill-survival tests, after P1 merges).
**Wave 2, target 27 to 29.12 (estimate):** L10 (P3 app checkpoints, both platforms; needs L7 on `main`, L6 merged and the live server step), L12 (A2: hiding rule and the bottom entry; needs L6 merged), the first part of step B (records per date, `Records.kt` and `Records.swift`, only if Wave 1 is green).
**Does not fit the two days with no regression (my judgment):** step B in full (one day screen over all recordings of a date: film, story, share, moments counters by date; everything keyed by the recording's start id). Proposed: after Wave 2, only if Pini still wants it before the trip. Also not in the two days: the user restore screen (needs a read action on the server, a canvas, the architect and a policy text; open question W4), P4 (ii) and (iii) (pressure samples during holes; the architect put them after the trip because they change the recorder).
**Step B update (19:46Z, D16): Pini wants the one-screen-per-day work BEFORE the trip, so "after Wave 2" above becomes a plan, with estimates of mine, not measured.** Today is 24.12, the flight is 10.1 (17 days); my store freeze guess is 30.12 to 5.1. Fits only if: the canvas (list plus the unified day screen) is approved by about 27.12; the Android builder owns the new fixture and finishes about 31.12; the iPhone port follows to about 3.1 (Mac runner queue is the risk); full QA green on both; Pini checks on his phone about 4 to 5.1. Review times at Google and Apple are theirs and unknown to me. **Fallback, stated now:** step B merges only when fully green; otherwise the store build carries A1 only (days grouped by date, the date card opens the list of its recordings) and step B ships after the trip. No test is cut to make the date.
**What is missing to start:** (1) one canvas with the list AND the unified day screen (the designer is told); (2) Pini approves it; (3) the architect looks (rule 11, a capability on both platforms; he has not seen step B); (4) a shared fixture for the day screen numbers (owner: the Android builder); (5) a "same as before" proof per area: film, story, share, moments counters, records, delete; (6) a design answer on user delete inside a merged day (one recording or the whole day; today the iPhone has no reachable per-day delete); the impact map in `BRIEF.md` lists every place that keys on the recording start id.
**Why the real phone is still needed:** mock and synthetic recordings prove the logic and the screens (rules, fixtures, QA scenes); they do not prove real GPS and sensor behaviour. Pini's check on his phone stays the last step, and every row proved only on mock data says so here.
**Mock data the builders may use:** synthetic recording files (a split day, a midnight crossing, a gap in reception, outside Gudauri, no fix at all, killed mid-recording), the Android emulator's mock location and mock sensors (QA), the existing replay and field-day tools in `tools/dayrec/`, the sample day. Nothing is invented as real data.
**Release path (estimate):** store freeze about 30.12 to 4.1; Android file built from `main` after the wave is green, uploaded by Pini; iPhone TestFlight upload by the manager under decision 112 when the `iOS` run on identical code is green, submitted by Pini. Review times at Google and Apple are theirs; the trip flies 10.1.
**Open design risk found while planning:** the bottom entry shows "where each recording was". A place NAME would need a map or geocoding service (a new external service: architect, rule 11). Plan: no service; show "outside Gudauri" or "no location received", and at most the nearest known resort from our own data. The designer must stay inside this.

## 9. What the manager needs from Pini, exactly, and when

Now (in the manager session, in his own words): 1. open the first sessions: L3 and L4 (summary once), L5 (designer), L6 (and L6i later), L7 (server branch), L8 (policy text), on Opus 5.6.
Within about 12 to 24 hours: 2. the canvas for the days list (A1 and A2, including the bottom entry text in four languages). 3. the Hebrew privacy text "during and after".
Before Wave 2 goes to a phone: 4. his word to apply the server step live (allow-list and cap, after the architect re-reads the real code); the summary switch stays as it is. 5. the same for any new migration if the architect asks for one.
Before the store: 6. Android upload by him; TestFlight upload (the manager starts it, decision 112) and App Store submission by him; the Apple age-rating questions before 15.1.
Open questions: 7. restore screen: ANSWERED, not needed for now (D15). 8. records "biggest day" per date inside Wave 2 or after the trip. 9. only if the P1 builders propose new text for the "not saved" sheet, his approval of that text.

## 10. Gap builder (L6) open points, 24.12.2026 19:49Z, and what the manager did with them

Shared fixture pushed: `claude/dayrec-gap-android` `f2c5e6f` (`tools/fixtures/dayrec-gap.json`, 26 mock cases; `hole` 50 m and 1800 s in `dayrec-params.json`; `tools/dayrec/gap.py`; all 25 older cases unchanged). A hole descent is a normal `descent` segment with `"gap": true`, no legs, distance 0, no speed; run only in the saved end-of-day result.

| # | Point | Disposition |
|---|---|---|
| 1 | BLOCKS THE MERGE: a day whose only descent is in a hole makes a "longest descent, 0.0 km" moment and stores `longest_m = 0` for good | Manager: L3 (and L4 on iPhone) leave `gap` segments out of `longest_m` and `longest_descent`, with the Python reference and a fixture case. L6 does not merge before that |
| 2 | Timeline row and run film show "Part off the runs" and 0.0 km for a hole descent | Visible change, rule 7: shown on the canvas first (designer told to add one board). Builder keeps the display change in its own commit; merges only after Pini approves. Proposed text uses the existing `app.rec_gap_len`, metres down only, no film |
| 3 | If only the START of a run is lost the day counts 2 descents for one run | ARCHITECT (follow-up 9, `1d00e8a1`): YES, join. A hole descent with nothing between it and a recorded descent (no lift, stop or ascent) is ONE descent: the gap part stays as a segment inside, the run key comes from the recorded part, count 1. Between stops or a lift it stays its own unnamed descent. Fixture cases for start, middle and end |
| 4 | GPS-altitude-only phones: a bad first altitude after an indoor break could look like a 50 m drop at the same spot | ARCHITECT: YES, a guard of 150 m horizontal between the fixes on both sides of the hole, on every phone (barometer too); a real 50 m drop on our pistes is at least about 250 m along the ground. Fixture case |
| 5 | `analysis` version not raised, so days already analysed keep their old result | ARCHITECT: raise it once after both platforms merge; recompute lazily on the phone (on open or by the upload worker, never while recording); the server row is replaced under the same `rec_id`, no quota cost |

L6i (iPhone port) waits: two iPhone branches already use the Mac runner (P1 iPhone and L4) and the Moments fix in item 1 goes first.

