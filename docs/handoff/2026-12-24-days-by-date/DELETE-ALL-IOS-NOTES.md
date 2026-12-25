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

## Run 51771929033, attempt 2 (`shots=delall`, head `f7233ae8d`)

App build, its gates, 9 app tests and the Linux tests green. Seen and as the boards: the resting line (he, en, ru, ka), the armed line (the same four, he at night, ru at text AX2, scrolled fully into view), no line while recording, no line when only "Other recordings" is left. **Not seen: the list after the delete (DD92).** `da-gone-he-day` is a pure white screen without even the page's title. That looks like the slow launch the workflow describes, but its blank check missed it (74 KB, over its 25 KB limit), so nothing shot it again and the cause is not proved. For the next run: `DeleteAllAppTests` (the app's own delete on made-up recordings) and a second shot of it.

**Merged 25.12.2026 (`a917aff74`).** Run 51780098081 attempt 2 on `d14587c27`: green, 10 app tests with 0 failures incl. `DeleteAllAppTests`. DD92 seen in light (`da-gone-he-day`); the night one (`da-gone-he-night`) caught the armed line (likely a timing gap between the two taps of the QA route, not proved); `da-rest-he-day` came out white (known cold-launch blank). VoiceOver, the 6 second return and a phone are not checked.
