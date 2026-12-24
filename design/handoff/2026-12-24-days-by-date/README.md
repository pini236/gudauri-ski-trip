# Days list by date (A1 and A2): design handoff

Canvas: https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `days`, boards `DD00` to `DD41`. Design only, nothing is built. **Waits for Pini (rule 7).**
Brief: `docs/handoff/2026-12-24-days-by-date/BRIEF.md`; decisions D5 to D8 in `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md`.
On the boards A1 is called "שלב 1" and A2 "שלב 2" (not the same as "step A / step B" in DECISIONS: step B, one day screen per date and records per date, is not drawn here).

Source of the look: `redesign/DayList.kt`, `redesign/EmptyEnd.kt` (android-qa run 51166222211) and `MyDaysV2.swift`, `DayEndViews.swift` (`ios.yml` run 49427872559, `main`). `DD40` sets the new boards beside those screenshots. Do not take a reference from `ios.yml` runs of `claude/sleepy-cannon-irmhng`: that is an unapproved teal and amber look. All dates, hours and numbers are mock. Boards were checked by local renders, not on a phone.

Rebuild: `python3 design/redesign/tools/dd_boards.py boards <live canvas.json>` (or `preview <dir>`); the windows: `dd_windows.py`, pictures in `design/redesign/assets/dd/`.

## Questions for Pini (on DD00)

1. Several recordings in one date: open inside the card at once (`DD1`, recommended) or closed until a tap (`DD5`)?
2. The name of the bottom entry: `הקלטות אחרות` (recommended)?
3. Delete one recording also at the end of its own page, on both phones, with two taps (recommended)? The iPhone has no reachable delete today; the Android swipe stays.

## The rules

**A date card**
- A date is the START date of the recording, in the time zone of the recording's header (default `Asia/Tbilisi`). Newest date first; inside a date, earliest recording first.
- One recording: exactly today's card; the whole card opens the recording.
- Two or more: the same head with the date's sums (descents, metres down, km), the highest top speed (iPhone), first start to last end, and `{n} recordings`; all the date's lines in the one window. Then one row per recording, at least 52 high: hours, descents and metres, its own cut tag, chevron. A row opens that recording.
- The head of a multi-recording card is not a button (no chevron) until there is a day screen per date (step B). Why rows inside the card and not a screen in between: today's day screen is per recording, so an extra screen would hold only this list.
- More than 4 recordings: the first 3 rows, then `{n} more recordings`, which opens the rest in place. 4 or fewer: all shown.
- The record tag sits on the head, the cut tag on the recording's row, so both can show. A single-recording date keeps today's rule (record wins).
- Crossing midnight: `16:20–00:35 (13.1)`, the end date in brackets, no string.
- A recording with no descents, inside a multi card (A1): the row says `No descents`. A date with only such recordings is today's no-descent card.
- A recording not analysed yet, or whose analysis failed: date and hours only, stays in its date. It never moves to the bottom entry by itself.
- A descent over a GPS hole counts in its date (P4 (i)). With unknown km it adds metres and a descent, no km.

**Trip card**
- "Days" is the number of distinct dates with at least one descent in Gudauri, one bar per date. The number is the same in A1 and A2. The same count goes to the menu and "Me".
- iPhone: the label under the number becomes `ימים` (the noun of `app.md_days`), today it says `הימים שלי`; dates become `יום ה׳ · 14.1` as on Android (today the QA scene shows `Thu`).

**A2: the hiding rule and the bottom entry**
- A date card shows only recordings in Gudauri with a descent. Everything else is behind ONE entry after the last date and before the sample day, with its count. No entry when there is nothing in it.
- **This hides recordings that Android shows in the list today.** They stay on the phone and open from the entry.
- The screen: a flat list, newest first: date, where (`In Gudauri · no descents`, `Outside Gudauri`, `Outside Gudauri · 6 runs`, `No location received`), hours, length. No place names.
- No ski days but there are other recordings: today's empty state plus the entry (`DD15`, `DD16`).

**A recording with no descents**
- After Stop (`DD25` to `DD28`): today's end screen, with one new line saying it is saved: A1 `Recording saved`, A2 `Saved in Other recordings`. Same title on both phones: `app.empty_title` (the iPhone says `app.md_noride_title` today). The iPhone gets the delete button.
- Opened later (`DD20`, `DD22`): the same screen without the sample card and the saved line; the date and hours in place of "Today", a back button.
- A recording made outside Gudauri WITH descents opens its ordinary day page, not this screen.

**Delete (only the user, one recording at a time)**
- No-descent screen: the `Delete` button, second tap `Delete?` on red (`DD21`), returns to rest after 3 seconds.
- Ordinary recording: the last line of its page (`DD23`), the second tap confirms (`DD24`). Drawn on the iPhone; Android gets the same last line.
- Android swipe: on the card for a single recording, on the ROW in a multi card (`DD6`). Never on a whole date.
- `Delete everything` also deletes the other recordings, so its confirm line says so.
- After a delete the list, sums, trip card, records and the count of the entry are computed again; a date with no recordings left disappears.

**Accessibility and size**
- From text scale 1.3: trip numbers in two rows, the records chips wrap, a recording row puts the hours above the numbers (`DD35`). At the accessibility sizes the window goes above the text (`DD36`). Nothing is cut with an ellipsis or by clipping.
- Touch targets at least 44; a row reads as one button: hours, descents, metres, cut time. The head of a multi card reads as a heading.
- Window lines and the speed strip are decoration for a screen reader.

## Boards

| Board | What |
|---|---|
| DD00 | יום הוא תאריך: סיכום ושלוש שאלות |
| DD1 | שלב 1 · אנדרואיד, כל הרשימה |
| DD2 | שלב 1 · אייפון, כל הרשימה |
| DD3 | שלב 1 · אנדרואיד, לילה, אנגלית |
| DD4 | שלב 1 · אייפון, לילה |
| DD5 | חלופה: ההקלטות סגורות עד לחיצה |
| DD6 | הכרטיס של תאריך, בכל המצבים |
| DD10 | שלב 2 · אנדרואיד, כל הרשימה |
| DD11 | שלב 2 · אייפון, כל הרשימה |
| DD12 | הקלטות אחרות · אנדרואיד |
| DD13 | הקלטות אחרות · אייפון |
| DD14 | הקלטות אחרות · לילה |
| DD15 | אין ימי גלישה, יש הקלטות אחרות · אנדרואיד |
| DD16 | אין ימי גלישה, יש הקלטות אחרות · אייפון |
| DD20 | פתיחת הקלטה בלי ירידות · אנדרואיד |
| DD21 | אחרי לחיצה על ״מחיקה״ · אנדרואיד |
| DD22 | פתיחת הקלטה בלי ירידות · אייפון |
| DD23 | סוף העמוד של הקלטה רגילה · מחיקה |
| DD24 | סוף העמוד · לחיצה ראשונה, מבקש אישור |
| DD25 | אחרי ״עצירה״, בלי ירידות · אנדרואיד |
| DD26 | אחרי ״עצירה״, בלי ירידות · אייפון |
| DD27 | אחרי ״עצירה״, בלי מיקום · לילה |
| DD28 | שלב 1 · אחרי ״עצירה״, בלי ירידות |
| DD30 | Русский |
| DD31 | ქართული |
| DD32 | ქართული · other recordings |
| DD33 | Русский · other recordings, iPhone |
| DD35 | טקסט גדול 1.3 |
| DD36 | טקסט גדול 2.0 |
| DD37 | טקסט גדול 2.0 · הקלטות אחרות |
| DD40 | מול האפליקציה האמיתית |
| DD41 | הטקסטים בארבע שפות |

## Strings

ru and ka are drafts, **unread by a speaker**. `app.md_cut`, `app.md_runs`, `app.rec_m_down`, `app.rec_minutes`, `app.empty_*`, `app.g_back`, `app.vill_back` are reused as they are.

| Key | Status | he | en | ru | ka |
|---|---|---|---|---|---|
| `app.md_recs` | new, plural | one: הקלטה אחת · two, other: {n} הקלטות | one: 1 recording · other: {n} recordings | one: {n} запись · few: {n} записи · many: {n} записей · other: {n} записи | {n} ჩანაწერი |
| `app.md_more_recs` | new (n is always 2 or more) | עוד {n} הקלטות | {n} more recordings | Ещё записей: {n} | კიდევ {n} ჩანაწერი |
| `app.md_rec_none` | new | בלי ירידות | No descents | Без спусков | დაშვებების გარეშე |
| `app.md_other` | new | הקלטות אחרות | Other recordings | Другие записи | სხვა ჩანაწერები |
| `app.md_other_sub` | new | בלי ירידות או מחוץ לגודאורי | No descents or outside Gudauri | Без спусков или вне Гудаури | დაშვებების გარეშე ან გუდაურის გარეთ |
| `app.md_loc_none` | new | לא התקבל מיקום | No location received | Геопозиция не получена | მდებარეობა არ მიღებულა |
| `app.md_dur_h` | new (an hour or more) | {h}:{mm} שע׳ | {h}:{mm} h | {h}:{mm} ч | {h}:{mm} სთ |
| `app.md_saved` | new, A1 only (replaces app.md_nosave) | ההקלטה נשמרה | Recording saved | Запись сохранена | ჩანაწერი შენახულია |
| `app.md_saved_other` | new, A2 (replaces app.md_saved) | נשמרה ב״הקלטות אחרות״ | Saved in Other recordings | Сохранена в «Других записях» | შენახულია „სხვა ჩანაწერებში“ |
| `app.md_rec_delete` | new | מחיקת ההקלטה | Delete recording | Удалить запись | ჩანაწერის წაშლა |
| `app.days_delete_sure` | changed | למחוק את ההקלטה? לחצו שוב לאישור. | Delete this recording? Tap again to confirm. | Удалить запись? Нажмите ещё раз для подтверждения. | წაიშალოს ჩანაწერი? დასადასტურებლად კვლავ დააჭირეთ. |
| `app.days_delete_all_sure` | changed | למחוק את כל ההקלטות, גם את האחרות, ואת ההיסטוריה? לחצו שוב לאישור. | Delete all recordings, including Other recordings, and history? Tap again to confirm. | Удалить все записи, включая другие, и историю? Нажмите ещё раз для подтверждения. | წაიშალოს ყველა ჩანაწერი, სხვებიც, და ისტორია? დასადასტურებლად კვლავ დააჭირეთ. |

## Screens to change

| | Android | iPhone |
|---|---|---|
| Days list | `redesign/DayList.kt`: group by date, rows, swipe on the row, `Qa` scenes | `DayRec/MyDaysV2.swift`: group by date, rows, show no-descent recordings (A1), date style, live record and cut tags (hard-coded off today) |
| Trip card and counts | `DayList.kt`, `LiveMenu.kt:122`, `LivePeople.kt:560` | `MyDaysV2.swift` and the places that read the trip count |
| Other recordings (A2) | new screen | new screen |
| End with no descents, and opening it later | `redesign/EmptyEnd.kt` | `DayRec/DayEndViews.swift` (`NoDescentEnd`) |
| Delete at the end of a recording's page | `redesign/DayMountain.kt` | the ridge page |

The grouping, the hiding rule and the counts should be one shared rule with a fixture for both platforms (architect), not two readings of this file.

## Risks for the builders

1. **A2 depends on the no-GPS descent work (P4 (i)).** Without it, a real ski recording with a GPS hole goes to "Other recordings". Ship A2 only after it.
2. A failed or unfinished analysis must not count as "no descents"; otherwise a ski day vanishes from the list.
3. After P1 the Android no-descent sheet opens from the list too and says `Today · {time}` for an old recording. Fix in A1.
4. Records and moments are per recording. The trip card and head sums are per date, so a date can show more metres than the record chip. Do not change records here (step B); the records tile must keep working.
5. The trip count changes from recordings to dates on the list, the menu, "Me" and the trip summary moment. All must use one function (`Moments.tripAdd` is changing in the trip-summary task).
6. iPhone delete leaves `<start>.moments.json` behind; the new delete must remove the recording's own files and nothing of another recording.
7. The server copy of one recording follows the existing per-recording delete; a date never deletes several.
8. A multi card with many lines: one window must draw the lines of all the date's recordings; measure the time with six.
9. Time zone: a phone in another zone must not move a recording to another date.
10. Android today at large text cuts the km number and the title of the records row (seen in the real screenshot on `DD40`). `DD35` fixes both.
11. The night screenshot of the days list in android-qa is captured before the picture loads and is blank; fix the scene before a design review.
12. The end-screen wording is new text in four languages; Pini approves the Hebrew with the canvas.
