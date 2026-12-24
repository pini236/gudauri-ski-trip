# Ski-day recordings: never delete, event checkpoints, a descent with no GPS (24.12.2026)

> **Current decisions, findings, status and the parallel plan are in `DECISIONS.md` in this folder (24.12.2026, 19:3xZ). This file keeps the history; where the two differ, `DECISIONS.md` wins. Replaced parts are listed in its section 7.**


Source: Pini's words, relayed from his Gudi channel (the data session `session_017QrNw8Yh2ipAPyyCQTitHY`), 24.12.2026 19:08 to 19:12Z. Translated; Pini's wording is the authority.

## What Pini asked

1. The app must never delete a user's recording, in any circumstance. Everything stays on the device. A delete the user chooses in the app stays.
2. Checkpoints go to the server every few minutes during a recording, so that if something fails or a day is lost there is something to show and restore. Not tons of data: events are enough (the runs skied), and enough for us to analyse what happened in each recording. He agreed this is "saving events during the recording".
3. A descent with no GPS reception must be saved too.
4. He gave no approval for a live deploy, a store upload, a new policy text, a store form or a visible screen change. Those stay with him.

## Verified in the code on `main` (24.12.2026)

- After Stop the app opens the end-of-day screen by itself (`MainActivity.kt` `onStop` -> `replaceTop(DayOf)`). `redesign/DayMountain.kt:176-181` (`unsaved`) then deletes a day that ended within 30 minutes and has no descent of 20 m or more with a reading inside the resort (`KeepRules.kt`), and tells `DayUpload` to drop it. Logged only through `Qa.log`, so invisible in PostHog and Sentry.
- iPhone: the same rule in `Shell/ShellDayEnd.swift` `settle()` (`DayStore.deleteDay`).
- Android also deletes in `dayrec/DayRec.kt:76-86` `cancel()`, called from `redesign/LiveDay.kt:364` and `:366`: the "far from the mountain" sheet dismissed, or the sample day chosen in it. The iPhone "far" case is not checked.
- Every other delete found is the user's own (days list, swipe, delete button, "delete all").
- `Uploader.one()` sends every finished, non-cut day. It does not check for a descent.
- Server, `actions.ts` `dayrec_day_put`: the daily, season and global caps (6, 60, 500) count a recording once, by `rec_id` (`private.dayrec_log`); a re-send of the same `rec_id` replaces the row and costs no quota. Stored size limit 16 KB, the app builds at most 12 KB and 200 sequence items. No read action exists (only put, delete, delete all, config), so a user cannot get a server row back today.
- The summary already holds: `health` (end reason, mode, recording seconds, points, coverage, `gaps` {n, total_s, max_s}, `baro`, analysis state), `totals`, and `seq`, the ordered runs, lifts and breaks by real key with seconds and a `cut` flag; no coordinates, no clock times.
- Live row: `dayrec_days` holds one real phone row (day 23.12, android 0.1.1553, 0 points, `no_points`, updated 24.12), so the phone-to-server path works.
- GPS holes: Android listens to the pressure sensor about once a second (`DayRecService.kt:232`) but writes the pressure only inside a GPS point (`:260`), so during a hole the height is measured and lost. iPhone records no pressure at all (`DayRecorder.swift` header, m-8 addition b).
- Not checked: the elapsed time differs by platform (Android counts first to last fix, iPhone wall clock).

## Work, in order

**P1, never delete (both platforms, no server or contract change, no new text).** Remove the end-of-day deletion and its upload drop on both platforms; the empty-mountain state for a day with no descents already exists. Audit every automatic delete path and list them (Android `cancel()` included: recommendation, keep the file). A test that a day with no descent stays. The sheet sentence that says a recording was not saved needs new wording, which Pini approves before merge. Branches only.

**P2, a kill at any moment leaves a readable day (both platforms).** The day file is appended continuously; prove it by a test, change code only if the test fails.

**P3, event checkpoints (architect first).** A partial summary of the recording so far, built from a snapshot of the file (never from the recorder's thread), sent every N minutes (suggest 5) under the same `rec_id`; a new `health.end` value for "still recording" (additive, fixtures `dayrec-day.json` and `dayrec-summary.json`, both clients). No coordinates, no clock times.

**P4, a descent with no GPS.** (i) Net height change across each GPS hole from the points on both sides (analysis only, both platforms, no recorder change): an unidentified descent with its drop, never a guessed run. (ii) Android only: write pressure-only samples during a hole (recorder file format change, analyser and shared fixtures change, risk to the recording, no field test before the trip). (iii) iPhone: needs a barometer, which reverses m-8 addition b (motion permission, store label). Not started.

## Questions for the architect

1. P3: does a mid-recording send respect "the upload never affects the recording"? Snapshot, background job, battery and request volume (about 12 small requests an hour per recording) against the free plan.
2. Restore: a guest identity dies with an uninstall or cleared app data, and no read action exists. Options: a read action plus a screen of restored days (canvas first); or the server copy only for our analysis and for signed-in users.
3. Clock times: keep none (the policy text says none are sent). Order and seconds are enough.
4. Is the `seq` list enough to show a user the runs they skied after a loss?
5. P4: verdict and order of (i), (ii), (iii); weather drift of the pressure against the 20 m threshold; phones with no pressure sensor; a recording with no fix at all.
6. Does the approved policy sentence cover a send while the recording runs (it may say after)?

## Waiting for Pini

Go for P1; the wording of the not-saved sheet; `cancel()` keep or not; the interval N; whether P4 (ii) and (iii) are worth the risk before the trip.

## Architect's verdict (follow-up 8, `e3d1c19c`, `docs/ARCHITECTURE.md` dayrec row)

Order: P1, P2, P4(i), P3. P4(ii) and P4(iii) after the trip.

- **P3 GO with conditions.** The upload code (outside the recorder, service and thread) reads a read-only snapshot of the day file: no lock, no write in the recorder folder, a half last line dropped. Android: a separate job. iPhone: a timer on its own queue. Every 15 minutes (not 5: Android's periodic floor and the free plan's call count), plus one at Stop, only if the summary changed; failures are dropped, no retry bursts. Server: `health.end` value `running`, additive, in both fixtures; a per-user put cap (about 150 a day) because replacements cost no quota; the server allow-list is deployed before any app sends it; a client treats `bad_shape` as stop for that recording. The switch still gates.
- **Restore:** the server copy is for our analysis only for now. A read action and a screen come after the trip (canvas, policy; a guest identity dies on uninstall). No restore is promised before then.
- **No clock times:** keep. `seq` is enough to list the runs and lifts in order with durations.
- **Policy:** the sentence must say "during and after". The approved text (`docs/PRIVACY.md`, lines 118 and 120) says "After a ski recording ends, a short report of it is sent", so P3 changes the policy text in four languages and Pini approves it. `/privacy` is not deployed yet.
- **P4(i) GO now, analysis only:** height on both sides of a hole (Android point pressure if present, else GPS altitude); an unidentified descent (empty `n`) only if the drop is 50 m or more and the hole is under 30 minutes; a recording with no fix at all is a kept day with no descents.
- **P1 note:** uninstall or cleared app data still removes the files; no code can prevent that.

## Two list items passed for planning (Pini said yes to passing them, 24.12.2026 19:17Z; planning only, not approved for building)

Both change what users see, so a canvas board and Pini's approval come first (rule 7). Neither delays P1.

1. **Several recordings on one date shown as one day with a shared summary** (each stays its own file). Verified by reading code: every file is its own day card on both platforms (`DayList.kt` `listed(...)` per file; iPhone `MyDaysV2.swift` one card per entry). The trip total counts cards that have a summary: Android `MyDaysRules.sum` returns `days.size`, iPhone calls the same rule, so a stop and restart (lunch break) counts as two ski days in "days" of the trip card. The records screen was not read; it matches by day id (one recording).
2. **Recordings with no descents in a separate group at the bottom of the list.** New finding: **the iPhone list already HIDES them** (`DayListRules.listed`, called at `MyDaysV2.swift:301`: a day is listed only with at least one descent and a drop of 20 m or more). Android lists every file (no such filter); only the trip sums use days with a summary. So after P1 the iPhone keeps a no-descent day on the phone but the user cannot see it in the list, only on the end-of-day screen right after Stop. P1 keeps this as is (changing the list is a visible change); the group at the bottom is the fix for it, and ties to P4(i) (a descent lost to missing GPS must not make a real ski day look empty).

**iPhone builder's interim finding (24.12.2026 19:22Z, branch `claude/dayrec-keep-ios` `9cf2bfc`, not merged):** on iPhone the end-of-day screen does not open the day either (only back and the sample), so after P1 a kept no-descent day is reachable nowhere in the UI. A zero-fix day is also skipped by the list (stats nil). Trip sums exclude it, records get nothing from it, the uploader sends it once closed. So the P1 brief's phone check "the day is in the list" is not true on iPhone: the file stays, but only a later list change (the bottom group) makes it visible. File-stays proof on iPhone is the app test `DayKeptTests` (runs in the manual `dayrec` run and on `main`). The list filter stays untouched.

Suggested order after P1: P2, P4(i) (architect order), the no-descent group (canvas first, can be drawn now while P1 builds, built after P4(i) because the same "no descents" definition changes), P3 (needs the policy text), same-date-as-one-day last, or after the trip (it changes how days are counted in the trip card, risk to the numbers Pini already tested). Pini decides the order.

## Pini's correction (24.12.2026 19:23Z, via the data channel; replaces the two list items above)

"I do not want a separate group for days without descents, and there is no such thing as a day without descents: everything is kept under the same day. A recording is no longer a day by itself; it is one recording out of several in that day." So: **no bottom group item (dropped)**; a **day = a calendar date** that holds all its recordings, with or without descents; each recording stays its own file and is visible inside its day (this also fixes the iPhone, where the list hides a no-descent recording today). The impact list and the risk before 10.1 are in the next section when written; nothing is approved for building, and the canvas comes first (rule 7).

## Day = a calendar date: impact map and plan (24.12.2026, from a read-only code sweep; planning only, nothing approved for building, canvas first)

Rule from Pini (19:24Z): a recording that spans midnight belongs to the date it **started**. Use ONE function for the list, the trip counts and the server row: the date of the recording's start in the recording's header time zone, default Asia/Tbilisi (`DaySummary.dayOf` on Android, `DayUploadSummary.day` on iPhone, case table `days` in `tools/fixtures/dayrec-summary.json`). Today the Android list uses a fixed Tbilisi zone (`DayParams.TZ`), the iPhone list a fixed `tbilisi` (`DayRecScreens.swift:97`), the server the header zone, so they only agree while every recording is made in Georgia. A resumed cut recording keeps its original start date (it stays in its file).

**Where "one recording = one day" is assumed today** (Android `A/` = `app/android/.../skiapp`, iPhone `I/` = `app/ios/Gudi`):
1. List and cards: Android `A/redesign/DayList.kt` (one card per file, no descent filter), iPhone `I/DayRec/MyDaysV2.swift:293-305` (one card per entry, hides no-descent via `DayListRules.listed`, tag hard-coded none so the record and cut tags never show on iPhone). Old Android list `A/dayrec/ui/DaysScreen.kt`.
2. Day screen and route key: the key is the recording's start ms everywhere (`Nav.kt` `days/<id>`, iPhone `.day(Int64)`, deep links, the notification extra, the end-of-day jump after Stop). The screen (card, film, story, share, delete) is all one recording.
3. Trip card: `days = days.size` (Android `MyDaysRules.sum`, iPhone `MyDaysRules.swift:88-89`), so a lunch-break stop and restart counts as two days; one drop bar per recording; menu count `LiveMenu.kt:122-129` and `LivePeople.kt:560` count files.
4. Records: per recording (`Records.kt`, iPhone `Records.swift`): "biggest day" is the biggest recording, so a per-date total would never match; the numbers come from `history.best`, never recomputed.
5. Share and film: one recording's data (`DayShare.kt`, `DayStory.kt`, iPhone `ShareSheet.swift`, `StoryFlow.swift`).
6. Moments and history: `history.days` and `trip.days` +1 **per recording**, `first`/`prev` per recording, and the "last ski day" test is true for EVERY recording of that date, so the end-of-trip moment could fire for each (a bug already today with a split day).
7. Server: already one row per recording with `day` = the start date, several rows per date are fine, the index `(user_id, day)` is not unique. Nothing changes, except that more than 6 recordings in one send-day hit `rate_limited`. A per-date summary would need a new action; not needed.
8. Delete: today one file. **iPhone has no reachable per-day delete** (the buttons are only in the old `DaysScreen`, which nothing builds); the iPhone delete also leaves `<start>.moments.json` behind.
9. Cut resume: stays inside its file; `unfinished()` takes the newest cut file of any date (Android), only the newest entry (iPhone).
10. On-phone storage keyed by recording: all derived files and the moments history/applied lists. No migration is needed for a grouping done at read time; existing recordings are untouched.
Existing grouping by date for recordings: none (only a test helper `tripDays` in `DayList.kt`).

**Proposed split.**
- **Step A (small, view only, the candidate before the trip):** the list and the trip count group by date. A date card shows the sums over its recordings (descents, drop, km, first start to last end); tapping it shows the recordings inside it (hours, descents, cut tag), each opening today's per-recording day screen unchanged. A recording with no descents is visible inside its date, so the iPhone visibility gap closes. Trip `days` = number of distinct dates. Records, film, share, moments, upload and the server are not touched. Needs: a canvas board (list card, the inside view, empty and one-recording cases, a cut tag, four languages), one shared grouping rule fixture used by both apps, a record tag on the date card that contains the record recording, menu counts by date.
- **Step B (large, after the trip):** one day screen over all the recordings of a date (film, story, share, records by date, moments counters by date, the "last ski day" test). It changes numbers Pini already tested; not before 10.1.

**Risk of step A before 10.1 (an estimate, nothing built):** medium. Visible list change on both platforms, the trip numbers move (lunch-break days stop counting twice), the record tag logic changes, the iPhone tags are unproven because they never showed. It must have Pini's canvas approval, then a full `android-qa` days part and iPhone shots before any store build. The freeze target is about 4 to 5.1 (estimate), so it only fits if the canvas is approved by about 27.12; otherwise it moves to after the trip and P1 alone ships.

**Suggested order:** P1 (building now) -> canvas for step A starts now in parallel (needs Pini's word on the designer and model) -> P2 and P4(i) -> step A build -> P3 checkpoints -> step B after the trip.

**Open for Pini:** whether "biggest day" in records stays per recording (as today) or becomes per date; whether step A goes before the trip; the designer's model.

## Pini's decisions of 24.12.2026 19:29 to 19:34Z (via the data channel; his own words in `author="user"` tags)

1. **Order:** the "day = date" change (step A) goes before the trip, if no big risk shows; if one does, tell him before building.
2. **Design of step A starts now** (canvas first, rule 7; his approval of the design itself is still needed).
3. **Checkpoints:** a save to the server every 15 minutes and at stop (the architect's interval, now Pini's too). Still gated: the server allow-list and per-user cap first, the policy text "during and after" in four languages with his approval, nothing live without his word, and P4(i) and the server work come before the app sends anything.
4. **Records:** "biggest day" becomes per date, in step B after the trip.
5. **Models:** this change is done with **Opus 5.6** sessions, precise, nothing affected missed, no regression ("the app's central feature").
6. **New list rule (replaces "a no-descent recording is visible inside its date"):** a day shows only recordings made in Gudauri that have a run recorded. Everything else is kept, and one entry at the bottom of the list lets the user view recordings without descents or outside Gudauri, each with date, length and where it was (or "no location received"). A descent with no GPS reception stays in its day, so its detection (P4(i)) is built before anything is hidden.

**Notes from me on 6 (needs the designer and Pini):** Android lists every recording today, so on Android this rule HIDES recordings that show now (a visible change on both platforms, not only iPhone). "Made in Gudauri" can reuse the `KeepRules` resort-box test (a reading inside the resort); "has a run recorded" is the same descents and drop test as today's iPhone filter, or the P4(i) detection once it exists. Suggested split inside step A: A1 groups by date and shows every recording inside its date (no hiding); A2 adds the hiding rule and the bottom entry after P4(i). Pini decides.

**End-of-trip summary shown twice (Pini asked why):** the moment is built when a recording is processed, on the trip's last ski day, for every recording with a descent that day (`Moments.kt` trip block, `MomentsStore.tripOf` returns `last` for the date). With a lunch-break split on the last ski day each recording gets its own summary. Proposed small fix, display only: show it only on the last recording of that date (the stored moments stay as they are). Step B would fix it as a side effect. Not Pini's decision yet.

**Model note:** relayed messages cannot make me open sessions; the designer and builders for this change open only when Pini tells me in my own session.

## The two waiting builds

Android 0.1.1553 (store file) and iPhone 1.3.3 build 105 both carry the deletion: not to be uploaded or submitted. After P1 merges: a new Android store file and a new TestFlight build. The deletion is probably in the published store versions too (the rule dates from the end of November; not checked per build). Trip 10.1.2027, so a freeze around 4 to 5.1 is the target (estimate).
