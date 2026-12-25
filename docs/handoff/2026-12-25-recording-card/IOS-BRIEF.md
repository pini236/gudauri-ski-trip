# L18 iPhone: the recording card with the data line, the accept flag and the send gate (build brief, 25.12.2026)

You are an Opus 5.6 builder. The Android twin (`claude/recording-card-android`, builder `session_017QrNw9ddDzDG3qC2XnRRnU`) is built and green on its branch; you port it to the iPhone on the same approved boards and the same shared cases. Reports go to the manager session (`session_01SJ69hvPgsv988fpVSzFq8z`) in English, at most ten lines and the branch head. Mock server only, simulator only, not on a device, nothing to Apple or TestFlight.

## Branch

Create `claude/recording-card-ios` from the current `main`, then merge `origin/claude/recording-card-android` into it (merge again before you finish if the Android builder pushes more). The branch then carries the Android lane and your port, so the manager merges ONE branch. The shared files are READ ONLY for you: `tools/fixtures/dayrec-summary.json` (the new list `disclosure`), `tools/dayrec/summary.py`, the new keys in `i18n/strings.json` (`app.rec_saved_note`, `app.rec_saved_ok`, `app.rec_phone_only`).

## Read first

1. `docs/handoff/2026-12-25-recording-card/ANDROID-BRIEF.md` (the full rule list: this port follows it point by point) and `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` section 26 (items 11 to 16).
2. `design/handoff/2026-12-24-days-by-date/README.md`, last section "The recording card with the data line" (boards `DD70` to `DD89`; the redrawn `DD77` and `DD86` carry the final closing rule).
3. `docs/ARCHITECTURE.md` follow-ups 26, 27 and 28.
4. The Android code to port: `dayrec/Disclosure.kt` (the flag), `redesign/DayStart.kt` (the card), `dayrec/ui/RecordUi.kt`, `dayrec/upload/Uploader.kt`, `Checkpointer.kt`, `DayUpload.kt`, and tests `DisclosureTest`, `UploaderTest`, `CheckpointerTest`, `DaySummaryTest`.

## What to build

1. **The card** on the recording start (`Gudi/DayRec/DayStartSheets.swift` and what presents it), per the boards: fresh install, update card at app open, accepted-not-yet, large text. The line `app.rec_saved_note`, the policy link, buttons `app.rec_first_go` (accepts and starts) and `app.rec_phone_only` (records, nothing sent); the update card has `app.rec_saved_ok` and `app.rec_first_later` (the latter only closes). The line also in About (`DD85`).
2. **Closing rule (Pini, DECISIONS 26 item 16):** closing a card before a recording (swipe, back gesture, tap outside) does NOT start the recording; nothing is sent; the card comes again at the next start. On the update card at app open closing only closes. Never during a recording.
3. **One accept flag per install**, written only by the accept buttons (never by the location permission), with the time of acceptance and a disclosure version (start at 1), excluded from the backup (`isExcludedFromBackup`). A new version shows the card again.
4. **Send gate (follow-ups 27, 28):** the upload worker (`Gudi/DayRec/Upload/` and `GudiDomain/DayUpload/`) reads the flag BEFORE it creates an identity or sends anything; no flag: nothing leaves and the work waits without failing; only recordings that STARTED at or after the acceptance time are sent, summary and checkpoints alike; `dayrec_day_put` gets the top-level integer `disclosure` (the stored version). The checkpoint switch (`DayCheckpointRules.live`) stays OFF.
5. **Shared cases:** a test over the new `disclosure` list of `tools/fixtures/dayrec-summary.json` (same results as the Android rule), plus tests for the flag and the gate with a fake client. The existing `cases` and `running` tests must stay green.
6. **QA shots** (he, and one at the largest text per the boards) through the existing QA routes; PARITY row.

## Hard rules

- Never touch: `DayRecorder.swift` and any recorder or analysis file, the day screen and list files of L17 iPhone (`DayOfDate.swift`, `DayPage.swift`, the timeline and chart files, `DayEndViews.swift`, `MomentsBook.swift`, `MomentsStore.swift`), `i18n/strings.json`, the shared fixtures and reference rules, `server/`. No new text without Pini: if a board needs one, stop and ask.
- Do not edit `docs/STATUS.md`. CI is the compiler: push the branch and read the `iOS` run (Linux tests, app build, app tests). A manual `ios.yml` run goes through the manager: ask first, at most one, name the shots. You are one of at most two iPhone branches on the Mac runner (the other is L17 iPhone, the day model).
- Never claim a screen looks right without a shot you read; say what no shot shows.
- Done when: `iOS` green on the branch including app build and app tests, and a report of at most ten lines with the head and what was not seen. The manager then merges the one branch; `/privacy` "during and after" must be live before a build that shows the line goes to users (Pini's separate word).
