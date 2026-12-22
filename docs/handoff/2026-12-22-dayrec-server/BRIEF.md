# Ski-day recordings stored on the server (brief, 22.12.2026)

Status: NOT built. Waits for the architect review (rule 11) and Pini's approvals. Nothing is merged, deployed or submitted before his word.

## What Pini asked (via the data session, 22.12.2026)
- Store every user's ski-day recording in Supabase, the track itself, not only its length.
- Purpose, in his words: data analysis and checking that recording works as it should. This is the purpose the policy and the store forms must state.
- No new question to the user. On the recording card do not add "stored with us"; only drop the existing line `Everything stays on the phone`.
- Update what the store submission needs. Ask him before uploading old recordings that sit on phones.
- Wants an app in the stores with this as fast as possible.
- After it is stored, he wants to see exactly what a user did that day: which runs, which speeds, the whole route of the day, as the user sees it in the app (22.12.2026, 19:00Z).

## Facts checked in the repo
- Android keeps a day as `day-<startedAt>.jsonl` plus `<name>.analysis.json` and `<name>.moments.json`, in the app's own folder, excluded from backup (`dayrec/DayLog.kt`). The iPhone format was not checked.
- Today's analytics event `dayrec_stop` carries minutes and a reason only. No location (`docs/GROWTH.md`).
- Guests exist and merge into accounts (`merge_guest`), so a recording can hang on `auth.uid()`.

## Every line that says the recording stays on the phone (all would be false)
In the app (`i18n/strings.json`, he/en/ru/ka):
- `app.rec_perm_local` "Everything stays on the phone" (the card Pini named)
- `app.dayrec_text` "route and speed are kept on the phone"
- `app.days_empty` "Recordings are kept here, on the phone only"
- `app.records_private` "Only against yourself. Stays on the phone, sent to no one"
Pini asked only about the first. The other three must also lose the claim, with no replacement sentence about the server (his rule for the card).
In the store texts (`docs/PLAY.md` line ~263 foreground service declaration, `docs/APPLE.md` lines ~460, ~681 description "Everything stays on your phone", ~711 reviewer notes): all say stored only on the device.
In `docs/PRIVACY.md` "Ski recording (app only)" and the Location sentence at the top: "never leaves your device unless you choose to share it with a group". Policy text changes only with Pini's approval.

## Work, in order
1. Architect (rule 11): table and contract, upload action, size and rate limits, retention, deletion with the recording, the account and a guest merge, who can read (service role only, no client read), the Google prominent-disclosure risk of a silent upload, the Apple review risk. Questions to settle: send the raw `.jsonl` or the analysed result, when to upload (end of recording, on wifi), what to do with a failed upload.
2. Server (branch only, no live apply): one migration, one action, `server/CONTRACT.md`, tests. Live apply only on Pini's word.
3. Android and iPhone builders: drop the four lines, add the upload step, event for the upload, parity row in `docs/PARITY.md`. iPhone merges the Android shared commit.
4. Policy text in four languages (Pini approves), Play Data safety and location declaration, Apple App Privacy, store descriptions and notes that say "stays on your phone".
5. New versions: TestFlight under decision 112 (Pini submits), Android store file (Pini uploads).

## Hard rule: the upload must never touch the recording (Pini, 22.12.2026, 19:04Z)
- Nothing is sent while a recording runs. The upload starts only after the recording has ended and the file is closed (Android `DayLog.finish()` closes it), as a separate step, once the phone has a connection.
- The file on the phone stays the master. A failed or missing upload loses nothing and is retried later (next app open, or the next connection). It never delays, restarts or stops the recorder, and the recording screen never waits for it.
- No upload code runs inside the foreground service or the iPhone recorder. A separate small worker reads the finished files.
- Tests required: a recording made offline and in airplane mode; an upload that fails half way; a second recording started while the first is still waiting to upload; a recording cut by the phone closing the app (a cut file uploads once finished, as `finishCut` handles it).
- Pini, 19:05Z: "it must not affect the ski recording in any way, it is the most sensitive and important feature in the app." Treated as a no-go line for the builders and the reviewers:
  - Builders do not edit the recorder, its foreground service, the engine or the analysis (Android `dayrec/DayRecService.kt`, `DayLog.kt`, `DayEngine.kt`, `DayAnalysis.kt`; the iPhone `DayRecorder.swift` and its engine) except for one call after a finished day if the architect agrees it is needed. Upload code lives in new files.
  - The existing recording QA parts and unit tests pass unchanged, and the recording QA runs on the final commit before any build goes out.
  - A way to switch the upload off without a store release (a flag the app reads, with the upload off when the flag cannot be read), so a problem found after release can be stopped the same day. Architect to choose the mechanism.
  - Any doubt about touching the recorder: stop and ask Pini.
- Battery and data: one upload per day file, only on a connection, no polling. Roaming data in Georgia is a real cost for users, so the architect may require Wi-Fi only or a size cap.

## PostHog events for the upload (Pini, 22.12.2026, 19:07Z: "events and reports to PostHog so we know what happened")
- Project 291066. The contract is `docs/GROWTH.md`, so the rows are written there first, with the architect's review (a change to the measurement contract). No location, no coordinates, no speeds, no run names, no times of day in any event (the policy sentence about analytics stays true).
- Proposed events, one per recording, each with a random `rec_id` that is also stored on the server row (so a stored day can be matched to its events without any location):
  - `dayrec_upload` with `result` (`ok`, `failed`, `off` when the flag is off, `no_conn`, `too_big`, `no_consent_state` if the build cannot upload), `attempts`, `kb`, `ms`, `reason` (a short code, never free text), `app_version`.
  - `dayrec_upload_retry_scheduled` is not needed if `attempts` carries it.
  - The existing `dayrec_start` and `dayrec_stop` stay as they are.
- Failures of the upload also go to Sentry as one grouped error with the same reason code and no file content, so a bug in the upload shows up as an issue and not only as a count.
- The PostHog analyst (standing role) adds the dashboard tiles after the first events arrive: uploads per day, success rate, failure reasons, uploads per version. The upload flag state is visible as `off` events.
- The kill switch must itself be visible: when the flag is off, devices report `result: off` once a day, so we can confirm it took effect.

## How Pini views a day (proposal, to be settled with the architect)
- Store three things per recording, not only the raw track: the raw samples (`.jsonl`), the phone's own result (`.analysis.json`: runs, speeds, lifts) and the moments (`.moments.json`). The result file is what the app shows, so the viewer shows the same numbers without re-running the engine, and the raw file lets us check that the engine worked (the stated purpose).
- No client can read these rows (service role only). No web admin page and no key in any page.
- Pini asks the manager session for a user and a day; the manager reads the rows through the Supabase connection and draws a private artifact: the map with the route, the runs with their speeds, the lifts, the timeline, laid out like the app's day page. Fine for dozens of users. A real admin page is a separate decision, not part of this build.
- Needs from the app: an install-level id on each recording (random id already used for analytics, or `auth.uid()`) so a user can be picked, and the platform and app version.

## Design review request (template of `docs/ROLE-ARCHITECT.md`), ready to send
- Context: Pini wants every user's ski-day recording on the server, to analyse data and check that recording works, and to look at any user's day as the user sees it. Today the card, three more app strings, the policy and the store texts all say it stays on the phone. He wants the version in both stores as soon as possible (trip 10.1.2027).
- Decision proposed: one new table keyed by recording, rows written by one action under the caller's identity, read only by the service role; the raw samples, the result file and the moments stored together; the "stays on the phone" lines dropped with no replacement; policy and store forms updated to name the purpose.
- Alternatives to weigh: numbers only (rejected by Pini, the track is the point); upload the raw samples only and recompute (the engine must then exist on the server); tester-only export with consent (exists, but Pini wants all users).
- Consequences to settle: size per day and the upload limit, retention, deletion with the recording, the account and guest merge, upload timing and failure handling, the Google prominent-disclosure risk of a silent upload (Play Data safety, location declaration), the Apple App Privacy label and review notes, no location in PostHog or Sentry, `server/CONTRACT.md` and `docs/GROWTH.md` rows.
- How we know it works: a stored day opened in the viewer matches the day page on the phone; a deleted recording and a deleted account leave no rows.
- Pini approves the policy text; the live apply (migration, function) waits for his word.

## Not decided
- Old recordings on phones: ask Pini before any upload.
- Retention period.
- Whether the store forms are filled by Pini's agent (Play) and by Pini (Apple), as before.

## Pini's decisions after the architect's verdict (22.12.2026)
- **No sentence on the recording card (Pini, direct, about 20:10Z):** "I don't want to write the sentence at all, let's see if Google rejects it, let's move on." The architect's no-go on a silent upload (Google in-app prominent disclosure, Apple 5.1.1, privacy law, users told "stays on the phone") was put to him with the wording options. The architect's shortest compliant line, if he changes his mind: `המסלול נשמר גם אצלנו, כדי לשפר את האפליקציה`. The card line stays one string key, so adding it later is a text change. The manager asks him once more at the store-submission gate.
- The four phone-only claims still go (`app.rec_perm_local`, `app.dayrec_text`, `app.days_empty`, `app.records_private`), the policy and the store forms say honestly that the route is collected (his approval), and the permission strings do not say it stays on the phone.
- Server builder opened: `SERVER-BRIEF.md`. The Android and iPhone builders open when the contract is on the server branch.
- **Pini, minutes later (about 20:20Z):** he is open to a generic line of the kind other apps use ("the data is saved for quality control and improvement") instead of no sentence at all. The wording goes to the architect for a check; until it is settled the card builders get the final text from the manager, and the server work does not depend on it.
- **Pini, about 20:40Z, on the card line:** "start building everything, we talk about the line after it is all in work; it is only one line to add." His preferred wording is a generic one that says "the data" and not "the route": `הנתונים נשמרים אצלנו לצורך בקרת איכות ושיפור האפליקציה`. The manager's concern, put to him once: Google wants the line to say what is collected, and "the data" alone may be judged too vague. The architect checks the final wording at the submission gate. The builders add no line (`APP-BRIEF.md`).
- **Pini, about 20:25Z: option A approved** (every user gets an anonymous server identity), as the architect set it in follow-up 2 (`docs/ARCHITECTURE.md`): created only when a finished day waits, never at app start or by the recorder, once per install, reused; caps and cleanup as in his row. Pini asked to create it at app open for everyone (it could serve other features later); that goes to the architect as follow-up 3, the builders keep the architect's version with the creation in one function. Pini also asked why the day is a file and not a table row: the architect's row chose a private Storage bucket (a day is about 3 MB raw, 0.5 to 1 MB gzipped, and a table would fill the database that also runs groups, weather and lift status). Facts read 22.12: 71 identities (47 signed in, 24 guests), database 17 MB, Storage 0.
