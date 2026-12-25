# iPhone "Delete everything" (build brief, written 25.12.2026; the session opens only when the gate below is met)

You are an Opus 5.6 builder. Pini approved the boards `DD90` to `DD97` on 25.12.2026 10:21 (Israel). One line at the end of the iPhone list by date that deletes everything, two taps, hidden while a recording runs. **Delete only by the user's two taps; nothing else may ever delete a recording** (DECISIONS D1, `KeepRecordingsTest`-style guard on Android; keep the iPhone's delete-path guard test green and extend its allow-list for this one call site).

## Gate (do not start before all are true; the manager tells you)
1. L17 iPhone is merged to `main` (it edits `DatesList.swift` and the records hunks of the same list). 2. A free Mac slot (at most two iPhone branches at once). 3. Branch `claude/ios-delete-all` from `main`.

## Read first
`docs/STATUS.md` (rules), `design/handoff/2026-12-24-days-by-date/README.md` section "iPhone: Delete everything" (the whole spec), canvas page `days` boards `DD90` to `DD97` (`https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2`), `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md` items 16, 19, 25 (A18, A19) and 26 item 20. Android reference (merged): `MyDaysRules.deletesAll`, the delete flow in `DayList.kt` and `OtherRecordings.kt`.

## Scope (all of it behind the existing `DaysByDate.on` flag, with the flag off nothing changes)
- The line, the rule when it shows, the armed state, the 6 second return to rest, the 0.7 second ignored second tap (the designer's call, approved as such), VoiceOver without a timer, scrolling the armed line into view: exactly as the README section.
- What goes: for each recording the shared per-recording delete (`RecordingDelete`), then history and applied list (`MomentsStore.clear`), the last share video and the open question about a cut recording. **Never `DayStore.deleteAll()` alone** (leaves moments files, does not skip a running recording).
- Server: ONE `dayrec_delete_all` through `DayUploadStore.deletingAll` with every start BEFORE the files go, so the queue ends holding only "all"; offline it stays queued and goes before any new summary (`DayUploader.sendDeletes`); someone who never sent anything makes no server call and no identity. Tests with a fake client for: all gone, a running recording refuses, offline then online, never-sent makes no call, the order.
- Text: nothing new (`app.days_delete_all`; `app.days_delete_all_sure` changes in the manager's flip commit, and your flag-on QA route may use the by-date words by a local override only).

## You do not touch
Recorder, analysis, upload and checkpoint files beyond the one `deletingAll` call, `i18n/strings.json`, shared fixtures (read only), the day screen and moments files, `docs/STATUS.md`. Add the `docs/PARITY.md` row (iPhone delete-all, closes the gap) in your branch.

## Proof you owe
Linux tests above; the guard test; `iOS` push run green incl. App build; ONE QA route per board `DD90` to `DD97` (rest, armed, night, hidden while recording, empty list, languages, large text), shots looked at by you against the boards; one manual `shots=` run only after you ask the manager. Report in at most ten lines: head SHA, runs, what you saw, what you did not see. Branch only; the manager merges after a green run and a diff read. Not on a device.
