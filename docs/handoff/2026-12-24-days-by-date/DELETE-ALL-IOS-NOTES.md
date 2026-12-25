# iPhone "Delete everything": hand-off notes (25.12.2026)

Branch `claude/ios-delete-all`, brief `DELETE-ALL-IOS-BRIEF.md`. Behind `DaysByDate.on` (off). Mock data, not on a device.

- Rules and files: `GudiDomain/MyDays/DeleteEverything.swift` (`MyDaysRules.deletesAll`, `DeleteAllTaps`, `RecordingDelete.everything`). Line and app side: `Gudi/DayRec/DeleteAll.swift`; small hunks in `DatesList.swift` and `MyDaysV2.swift`.
- `everything` clears the history files itself instead of calling the app's `MomentsStore.clear` (the same two files), so "all gone" is tested on Linux.
- An analysis or a count already running when the user deletes writes after the delete. The same delete runs once more behind it in the day engine, and clears the history only if it counts a deleted recording.
- Server: `deletingAll` with `hasSession` as the shipped "delete all" does it. Someone signed in (for example for a group) who never sent a recording makes one `dayrec_delete_all`; with no session and nothing sent there is no call and no identity.
- A summary in the air at the moment of the delete can still add its own id behind "all" in the queue (`DayUploadStore.save`, existing): one more server delete, which is right, because that summary may arrive late.
- The flip commit must change `app.days_delete_all_sure` on `main` (both phones share it). Until then only the screenshots show the by-date sentence (`DatesQA.sure`, DEBUG).
- Shots: `app/ios/qa/shots/delall.txt` (`shots=delall`). DD97 is a table of what goes and has no screen; `DayUploadTests` covers it.
- Not proved: VoiceOver (what it reads after the first tap, and resting when the focus leaves), the 6 second return on screen, a real phone.
