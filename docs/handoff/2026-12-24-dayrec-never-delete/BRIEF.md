# Ski-day recordings: never delete, event checkpoints, a descent with no GPS (24.12.2026)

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

## The two waiting builds

Android 0.1.1553 (store file) and iPhone 1.3.3 build 105 both carry the deletion: not to be uploaded or submitted. After P1 merges: a new Android store file and a new TestFlight build. The deletion is probably in the published store versions too (the rule dates from the end of November; not checked per build). Trip 10.1.2027, so a freeze around 4 to 5.1 is the target (estimate).
