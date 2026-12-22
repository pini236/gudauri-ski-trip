# Ski-day recordings upload: app builders brief, Android and iPhone (22.12.2026)

Android builder: branch `claude/dayrec-android`, **owns the shared files** (`i18n/strings.json` changes, `docs/PARITY.md` rows). iPhone builder: branch `claude/dayrec-ios`, does not edit the shared files, merges the Android shared commit. Branch only: the manager merges after green runs. Sonnet, medium effort. Nothing goes to Google Play or TestFlight from a builder, and nothing is tried on a phone or device: say so in your report.

Read first: `CLAUDE.md`, your platform's `CLAUDE.md`, `docs/handoff/2026-12-22-dayrec-server/BRIEF.md` (the hard rule, the events, the facts), the architect row "Ski-day recordings stored on the server" in `docs/ARCHITECTURE.md` (the spec; it wins over this brief), and `SERVER-BRIEF.md` (what the server builder delivers).

## The one rule (Pini: "the most sensitive and important feature in the app")

The upload must not affect the recording in any way.

- Do not edit the recorder: Android `dayrec/DayRecService.kt`, `DayLog.kt`, `DayEngine.kt`, `DayAnalysis.kt`, `DayRec.kt`, `IdleWatch.kt`, `MotionMeter.kt`, `ImpactBuffer.kt`; iPhone `Gudi/DayRec/DayRecorder.swift` and its engine. All upload code goes in NEW files (Android package `dayrec/upload/`, iPhone `Gudi/DayRec/Upload/`).
- Never open a day file while a recording is active. Read the recorder's "active" state read-only; if it has none you can read safely, stop and ask the manager.
- The "sent" mark is a new sidecar file. Never modify the day, analysis or moments files.
- `DayLog.delete(f)` and `deleteAll()` sit in a recorder file (`DayLog.kt`). Hook `dayrec_delete` at their callers (UI or model layer), through a new pending-delete queue file. If the only way is editing `DayLog.kt`, stop and ask the manager.
- The existing recording unit tests and QA parts pass unchanged, and the recording QA runs on your final commit.

## What to build

1. **Worker.** Scans for finished days (the analysis file exists, or the cut file was finished by `finishCut`), never while a recording is active. The decision for each day comes from the shared rule and cases in `tools/fixtures/dayrec-upload.json` (from the server branch). A day recorded before this version is never uploaded (store this version's first-launch time in a new preference key). Steps: gzip the samples, `dayrec_upload_begin`, upload to the signed URLs, `dayrec_upload_done`, write the sent mark. One try per app open or connection change, back-off, no polling. Any network up to 1.5 MB gzipped, larger waits for Wi-Fi.
   - Android: WorkManager (the architect's row names it; add `androidx.work:work-runtime-ktx`, pinned to a version at least two weeks old, and check the release build still passes R8).
   - iPhone: run at launch and when the app becomes active, finishing with `beginBackgroundTask`. No new background modes, entitlements or Info.plist keys without asking the manager (they change the store declarations).
2. **Server calls** through the app's existing server layer, never from a screen (pattern: Android `push/PushTokens.kt`; the iPhone push token code). The contract is `server/CONTRACT.md` on branch `claude/dayrec-server`; the manager tells you when it is there. Do not invent request shapes.
3. **`dayrec_delete(rec_id)`** when the user deletes one day or all days: best effort, queued, retried.
4. **Event `dayrec_upload`** as written in `docs/GROWTH.md` by the server builder, through the telemetry layer, and one grouped Sentry error per reason code (no file content, no location). `off` at most once a day. No location, speed, run name or time of day in any event.
5. **Strings (Android owns, iPhone merges).** Remove the claim that the recording stays on the phone: `app.rec_perm_local` (the card), `app.dayrec_text`, `app.days_empty`, `app.records_private`, and grep every other claim about the recording (`נשאר בטלפון`, `stays on the phone`, `not sent`, and the ru and ka versions). Claims about other things (language choice, games) stay. List every hit and what you did in the report. **No replacement sentence on the card for now**: its wording is Pini's, decided later. Keep the card laid out so one short line can be added later, and leave no hole where the old line was. The location permission strings on both platforms (Android strings, iPhone `InfoPlist.strings`) must not say the data stays on the phone: propose the changed text in your report and do not merge it, because the permission wording goes to Pini.
6. **Tests.** The four tests from `BRIEF.md` (a recording made offline and in airplane mode; an upload that fails half way; a second recording starting while the first waits to upload; a cut recording uploads once finished), unit tests of the worker against the shared fixture, and the existing tests unchanged. A `docs/PARITY.md` row (Android in its commit, iPhone marks its side).

## Not yours

The policy text and store forms (own session), the server, the wording of the card line. Report to the manager `session_01SJ69hvPgsv988fpVSzFq8z` in at most ten lines: branch head, CI result, what the fixture covers, and every place you were unsure. Mark your STATUS row free when done.
