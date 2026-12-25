# Days by date: the list and the merged day screen (A1, A2, step B): design handoff

Canvas: https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `days`, boards `DD00` to `DD67`. Design only, nothing is built. **Approved by Pini, 24.12.2026** (his words: section 11 of the DECISIONS file below).
Brief: `docs/handoff/2026-12-24-days-by-date/BRIEF.md`; decisions D5 to D8 in `docs/handoff/2026-12-24-dayrec-never-delete/DECISIONS.md`.
Scope (D16, 24.12 19:46Z): ONE design, the list plus one day screen that merges all recordings of a date. The list and the day screen ship together. "Biggest day" per date is NOT decided (D9) and is not drawn.

Source of the look: `redesign/DayList.kt`, `redesign/EmptyEnd.kt` (android-qa run 51166222211) and `MyDaysV2.swift`, `DayEndViews.swift` (`ios.yml` run 49427872559, `main`). Day screens: `DayMountain.kt`, `DayRidge.kt`, `DayTimelineUi.kt` (same run, part redesign2) and `DayRec/DayRidge.swift`. `DD40` and `DD59` are those real screenshots. The merged day on the boards is the shipped sample day cut into 09:30 to 11:04 and 11:39 to 12:58, so its numbers can be set beside the same day recorded once. Do not take a reference from `ios.yml` runs of `claude/sleepy-cannon-irmhng`: that is an unapproved teal and amber look. All dates, hours and numbers are mock. Boards were checked by local renders, not on a phone.

Rebuild: `python3 design/redesign/tools/dd_boards.py boards <live canvas.json>` (or `preview <dir>`); the windows: `dd_windows.py`, pictures in `design/redesign/assets/dd/`.

## Decided (24.12.2026)

1. Delete one recording at a time (`DD60`). The whole-day delete (`DD61`) was not chosen.
2. The bottom entry is `הקלטות אחרות`.
3. A descent with no GPS signal shows only its minutes and the metres down (`DD63`, `DD66`).
4. **No fallback.** `DD7`, `DD8`, `DD9` and `DD28` are dropped, do not build them. If the merged day screen is not ready, the list stays exactly as it is today.
5. (25.12.2026) No row for time with no recording; a row only for a recording there with nothing to show, with its reason. `DD53B` is the dropped row, do not build it; `app.day_unrec` is not needed.
5. The same words on both phones (his two comments on the canvas, `DD1` and `DD2`):
   - The number of descents always has its word. Android's date card says `9 ירידות` (`app.md_runs`, exists in four languages), not `9`. The numbers wrap to a second line when they do not fit; nothing is cut.
   - iPhone uses the word of `app.md_runs` under its number in the trip card and the date card, in place of `app.rec_runs`, so singular, Russian and English (`runs`) match Android.
   - The records row is `השיאים`. Both phones read the same key today, `app.day_records` = `השיאים שלך`; Android only cut it for lack of room. Change the text of the key in four languages. It is also the title of the records page. `app.me_days_sub` ("Me") still says `השיאים שלך` inside a sentence and is not part of this.

## The rules

**A date card (`DD1`, `DD2`, `DD6`)**
- A date is the START date of the recording, in the time zone of the recording's header (default `Asia/Tbilisi`). Newest date first.
- Always today's card, and the whole card opens the day. With several recordings: the date's sums (descents, metres down, km), the highest top speed (iPhone), first start to last end, and `· 2 recordings`; the window holds the lines of all of them.
- Tags: a single recording keeps today's rule (record wins over cut). With several, both can show; the cut tag is of the first recording that was cut.
- Crossing midnight: `16:20–00:35 (13.1)`, no string.
- A recording not analysed yet, or whose analysis failed: date and hours only. It stays in its date and never moves to the bottom entry by itself.

**Trip card**
- "Days" is the number of distinct dates with at least one descent in Gudauri, one bar per date. The same count goes to the menu and "Me".
- iPhone: the label under the number becomes `ימים` (today `הימים שלי`); dates become `יום ה׳ · 14.1` as on Android (the QA scene shows `Thu`).

**The day screen**
- **One recording: today's screens, numbers, film, story and share, untouched (`DD59`).** The only addition is the delete line at the end of the page (`DD23`, `DD24`), on both phones.
- Several recordings are read together at display time, in the order of their start. Nothing recorded or already saved is rewritten or merged on disk.
- Numbers: descents, metres and km are sums; the top speed is the highest; "hours on the mountain" and "where the day went" add the recordings only. Time between recordings is never counted, not as a break either (same day recorded once: 3.5 h and 55 min of breaks; in two recordings: 2.9 h and 20 min).
- Mountain (`DD50`): all lines, one card, one top speed pin.
- Film (`DD51`): one film; it jumps from the end of one recording to the start of the next. No line is drawn between them.
- The ridge (`DD52`, `DD57`): recorded time only. Between recordings a seam of fixed width (40 on the chart, 14 on the small strip and in the film panel) between two dashed lines, with no length above it (removed by Pini, 25.12.2026 07:20Z); no ground is drawn in it. Fixed, so an evening recording does not squeeze the morning.
- Timeline (`DD53`, `DD54`, `DD58`; **changed by Pini, 25.12.2026**, DECISIONS section 16): **time with no recording gets no row.** The last row of the earlier recording has no spine line down (no line joins two recordings) and 12 of extra space follows it. If the earlier recording was cut, a row at its end time holds only the cut tag (`app.md_cut`), hollow node with the slash, no hours. The ridge seam is unchanged, its length above it included.
- **A recording outside Gudauri between two shown ones (`DD68`):** never on the chart or the timeline, its minutes sit inside the seam, it lives under Other recordings. With descents: no row. Without: the `app.md_rec_none` row with its hours.
- **A recording between two shown ones that has nothing to show (`DD67`)** gets a row at its start time: its reason as the title, its own hours under it, hollow node with the slash, no line, not a button. No descents: `app.md_rec_none`. No location: `app.md_loc_none`. No string exists for a failed analysis, so it stays as approved in `DD65`: its hours only, in the title's place. Still being analysed: `app.day_loading`, as in `DD65`. A recording outside Gudauri that has descents worked, so it gets no row. Such a recording before the first or after the last shown one gets no row (it is in Other recordings); a failed or unfinished one always has its row. Two of them: two rows. Never counted, the film and the ridge ignore it. No new string.
- Story and share (`DD55`, `DD56`): one of each for the date, from all its recordings. A "best of the day" moment appears once. The words, the pictures and the video are today's.
- After midnight (`DD62`): rows go by time, and a head with the new date comes before the first row after midnight. Today's chapters sort by hour, which would put 00:12 under "Morning" at the TOP of the day.
- One recording of the date not analysed yet (`DD65`): the day opens with the others, the numbers are of what is known, and in its place in the timeline a row says `app.day_loading` with its hours; it fills in when ready. If its analysis failed: its hours only. It is in `Recordings of the day` with `Delete` in both cases. Film, story and share wait until no recording is being analysed.
- A recording of the date with no descents is not in the day (except the one row above); it is in Other recordings.
- After Stop, the day of the recording opens, with everything of that date in it.

**A descent with no GPS signal (`DD63`, `DD64`)**
- The whole descent in a hole: title `6 min with no signal` (`app.rec_gap_len`, exists in four languages), a dashed line in place of the speed strip, only the metres down. No run name, km or speed. The node is dashed. The row is not a button, no film opens.
- A hole inside a recorded descent (joined into one by the architect's rule): the normal row plus a chip `4 min with no signal`; the film opens as today.
- A day whose only descent is a hole: the mountain with no lines, the numbers without km, no film, story or share buttons; the card opens the timeline.
- **The end of a one-descent recording (`DD66`)** whose descent is in a hole. Card: `app.run_saved`, then `app.rec_gap_len` where the run name is, the metres down as the big number, the line of why it stopped as today, and one button, `app.run_again`. No speed, time, km, small film, `The film` or `Share`; no line on the mountain. Notification (Android only; the iPhone has none): title `app.run_done_title`, text `6 min with no signal · 410 m down` from `app.rec_gap_len` and `app.rec_m_down`. No new string. Today's code would write `Off the runs · — km/h · 6:00` (`RunDone.kt`), and the iPhone card would have an empty name and 0 km/h (`ShellDayEnd.swift`). A descent only partly in a hole keeps today's card and notification.
- It counts as a descent, and its metres count. It never makes a longest-descent or speed moment.

**The bottom entry and "Other recordings" (`DD12` to `DD16`)**
- The list shows only recordings in Gudauri with a descent. Everything else is behind ONE entry after the last date and before the sample day, with its count. No entry when there is nothing in it.
- **This hides recordings that Android shows in the list today.** They stay on the phone and open from the entry.
- A flat list, newest first: date, where (`In Gudauri · no descents`, `Outside Gudauri`, `Outside Gudauri · 6 runs`, `No location received`), hours, length. No place names.

**A recording with no descents, or outside Gudauri**
- After Stop (`DD25` to `DD27`): today's end screen with one new line, `Saved in Other recordings`. One title on both phones: `app.empty_title` (the iPhone says `app.md_noride_title` today). The iPhone gets the delete button.
- Opened later (`DD20`, `DD22`): the same screen without the sample card and the saved line; the date and hours in place of "Today", a back button.
- Outside Gudauri with descents (`DD29`): the same screen with length, descents and metres. Not the day screen: our mountain has no ground there.

**Delete (only the user)**
- Several recordings: at the end of the timeline, `Recordings of the day`, a row for each with `Delete`; the second tap on `Delete?` deletes, and it returns to rest after 3 seconds (`DD60`, `DD60B`). When one is left, the page becomes the single-recording page. The day closes only when its last recording is deleted.
- One recording: `Delete recording` as the last line, second tap confirms (`DD23`, `DD24`).
- Android swipe on the list stays only on a date with one recording.
- `Delete everything` also deletes the other recordings, so its confirm line says so.
- After a delete everything that is shown is computed again.

**Accessibility and size**
- From text scale 1.3: trip numbers in two rows, the records chips wrap (`DD35`). At the accessibility sizes the window goes above the text (`DD36`). Nothing is clipped or cut with an ellipsis; the day's title may take two lines (`DD38`).
- Touch targets at least 44. The seam row reads its length and hours; a no-signal row reads its minutes and metres. Lines, strips and the chart are decoration, except the chart's one label.

## Boards

| Board | What |
|---|---|
| DD00 | יום הוא תאריך: סיכום ומה שהוחלט |
| DD1 | הרשימה · אנדרואיד |
| DD2 | הרשימה · אייפון |
| DD3 | הרשימה · לילה, אנגלית |
| DD4 | הרשימה · אייפון, לילה |
| DD6 | הכרטיס של תאריך, בכל המצבים |
| DD50 | היום, שתי הקלטות · אנדרואיד |
| DD51 | היום בדקה: סרט אחד, בלי הזמן שלא הוקלט |
| DD52 | הרכס של היום, שתי הקלטות |
| DD53 | ציר הזמן, המעבר בין ההקלטות |
| DD54 | אותו מעבר, כשההקלטה נקטעה · לילה |
| DD55 | סיפור אחד לכל היום |
| DD56 | תמונה אחת לכל היום |
| DD57 | הרכס של היום · אייפון |
| DD58 | ציר הזמן · אייפון |
| DD59 | תאריך עם הקלטה אחת: כלום לא משתנה |
| DD60 | מחיקה: הקלטה אחת, בסוף היום |
| DD60B | אחרי לחיצה אחת על ״מחיקה״ · אייפון |
| DD61 | לא נבחר · מחיקה של כל היום |
| DD65 | אחת ההקלטות עוד בעיבוד |
| DD23 | יום עם הקלטה אחת: מחיקה בסוף העמוד |
| DD24 | אחרי לחיצה אחת |
| DD62 | הקלטה שעברה חצות |
| DD63 | ירידה בלי קליטת GPS |
| DD64 | יום שכל הירידות בו בלי קליטה |
| DD66 | ירידה אחת בלי קליטה: הכרטיס בסוף וההתראה |
| DD67 | בין שתי הקלטות: שורה רק כשיש סיבה |
| DD68 | הקלטה מחוץ לגודאורי באמצע היום |
| DD53B | ירד, לא לבנות · השורה ״35 דק׳ בלי הקלטה״ |
| DD12 | הקלטות אחרות · אנדרואיד |
| DD13 | הקלטות אחרות · אייפון |
| DD14 | הקלטות אחרות · לילה |
| DD20 | פתיחת הקלטה בלי ירידות · אנדרואיד |
| DD21 | אחרי לחיצה על ״מחיקה״ |
| DD22 | פתיחת הקלטה בלי ירידות · אייפון |
| DD29 | פתיחת הקלטה מחוץ לגודאורי, עם ירידות |
| DD15 | אין ימי גלישה, יש הקלטות אחרות · אנדרואיד |
| DD16 | אין ימי גלישה, יש הקלטות אחרות · אייפון |
| DD25 | אחרי ״עצירה״, בלי ירידות · אנדרואיד |
| DD26 | אחרי ״עצירה״, בלי ירידות · אייפון |
| DD27 | אחרי ״עצירה״, בלי מיקום · לילה |
| DD30 | Русский |
| DD31 | ქართული |
| DD32 | ქართული · other recordings |
| DD33 | Русский · other recordings, iPhone |
| DD34 | Русский · the day |
| DD34B | ქართული · the end of the day |
| DD35 | טקסט גדול 1.3 |
| DD36 | טקסט גדול 2.0 |
| DD37 | טקסט גדול 2.0 · הקלטות אחרות |
| DD38 | טקסט גדול 1.6 · סוף היום |
| DD7 | ירד, לא לבנות · הרשימה בלי מסך יום מאוחד, אנדרואיד |
| DD8 | ירד, לא לבנות · אייפון |
| DD28 | ירד, לא לבנות · אחרי ״עצירה״, בלי ״הקלטות אחרות״ |
| DD9 | ירד, לא לבנות · הכרטיס עם שורות, בכל המצבים |
| DD40 | הרשימה מול האפליקציה האמיתית |
| DD41 | הטקסטים בארבע שפות |

## Strings

ru and ka are drafts, **unread by a speaker**. `app.md_cut`, `app.md_runs`, `app.rec_m_down`, `app.rec_minutes`, `app.empty_*`, `app.rec_gap_len`, `app.day_*`, `app.dt_*`, `app.tl_*`, `app.ridge_*`, `app.g_back`, `app.vill_back` are reused as they are.

| Key | Status | he | en | ru | ka |
|---|---|---|---|---|---|
| `app.day_records` | changed, both phones | השיאים | Records | Рекорды | რეკორდები |
| `app.md_recs` | new, plural | one: הקלטה אחת · two, other: {n} הקלטות | one: 1 recording · other: {n} recordings | one: {n} запись · few: {n} записи · many: {n} записей · other: {n} записи | {n} ჩანაწერი |
| `app.day_recs` | new | ההקלטות של היום | Recordings of the day | Записи за день | დღის ჩანაწერები |
| `app.md_rec_none` | new | בלי ירידות | No descents | Без спусков | დაშვებების გარეშე |
| `app.md_other` | new | הקלטות אחרות | Other recordings | Другие записи | სხვა ჩანაწერები |
| `app.md_other_sub` | new | בלי ירידות או מחוץ לגודאורי | No descents or outside Gudauri | Без спусков или вне Гудаури | დაშვებების გარეშე ან გუდაურის გარეთ |
| `app.md_loc_none` | new | לא התקבל מיקום | No location received | Геопозиция не получена | მდებარეობა არ მიღებულა |
| `app.md_dur_h` | new (an hour or more) | {h}:{mm} שע׳ | {h}:{mm} h | {h}:{mm} ч | {h}:{mm} სთ |
| `app.md_saved_other` | new (replaces app.md_nosave) | נשמרה ב״הקלטות אחרות״ | Saved in Other recordings | Сохранена в «Других записях» | შენახულია „სხვა ჩანაწერებში“ |
| `app.md_rec_delete` | new | מחיקת ההקלטה | Delete recording | Удалить запись | ჩანაწერის წაშლა |
| `app.days_delete_sure` | changed | למחוק את ההקלטה? לחצו שוב לאישור. | Delete this recording? Tap again to confirm. | Удалить запись? Нажмите ещё раз для подтверждения. | წაიშალოს ჩანაწერი? დასადასტურებლად კვლავ დააჭირეთ. |
| `app.days_delete_all_sure` | changed | למחוק את כל ההקלטות, גם את האחרות, ואת ההיסטוריה? לחצו שוב לאישור. | Delete all recordings, including Other recordings, and history? Tap again to confirm. | Удалить все записи, включая другие, и историю? Нажмите ещё раз для подтверждения. | წაიშალოს ყველა ჩანაწერი, სხვებიც, და ისტორია? დასადასტურებლად კვლავ დააჭირეთ. |

## Screens to change

| | Android | iPhone |
|---|---|---|
| Days list | `redesign/DayList.kt`: group by date, card opens the date, swipe only on a single recording, `Qa` scenes | `DayRec/MyDaysV2.swift`: group by date, card opens the date, date style, live record and cut tags (hard-coded off today) |
| Trip card and counts | `DayList.kt`, `LiveMenu.kt:122`, `LivePeople.kt:560` | `MyDaysV2.swift` and the places that read the trip count |
| Other recordings (A2) | new screen | new screen |
| End with no descents, and opening it later | `redesign/EmptyEnd.kt` | `DayRec/DayEndViews.swift` (`NoDescentEnd`) |
| The day over several recordings | `DayMountain.kt`, `DayRidge.kt` (chart, strip, chapters, `minuteGap`), `DayTimelineUi.kt` and `DayTimelineRules`, `DayStory`, the share picture and video, film clock in `DayPaint` | `DayRidge.swift`, `DayTimelineViews.swift`, `StoryPage.swift`, `ShareScene.swift`, `ShareVideo.swift`, `ReplayScreen.swift`, the route of the day |
| No-signal descent | `DescentRowView`, `RunFilm.kt`, `RunDoneCard.kt`, `RunDone.kt` (notification) | `DescentRowView`, the run film, `RunDoneCard` and `ShellDayEnd.swift` |
| Delete at the end of the day | `redesign/DayMountain.kt` | the ridge page |

The grouping, the hiding rule and the counts should be one shared rule with a fixture for both platforms (architect), not two readings of this file.

## Risks for the builders

1. **A date with one recording must not change.** Keep one path for it (today's), and prove numbers, film, story and share equal before and after, on the sample day and on a real file. `DD59` is the reference.
2. Most screens key on the recording's file or start id (route, delete, share, story, saved moments). A merged day needs its own key (the date) without renaming a file.
3. Saved moments are per recording. The day's story is chosen from them at display time; do not save a merged one, and do not run the counters (`Moments.tripAdd`, records, firsts) again when a day is opened.
4. **"Other recordings" depends on the no-GPS descent work.** Without it, a real ski recording with a GPS hole leaves the list.
5. A failed or unfinished analysis must not count as "no descents", or a ski day vanishes.
6. After P1 the Android no-descent sheet opens from the list too and says `Today · {time}` for an old recording.
7. Chapters sort by hour of day: rows after midnight jump to the top. The date head fixes it.
8. The seam must not be read as a GPS gap (`minuteGap`), a long break, or a joined descent, and no line may connect two recordings on the mountain, the ridge, the film or the share picture. Off-piste parts stay out of what is shared, for every recording.
9. Records stay per recording; "biggest day" per date is not decided. A date can show more metres than the record chip.
10. The trip count is used on the list, the menu, "Me" and the trip summary moment: one function.
11. Deleting a recording removes only its own files (the iPhone leaves `<start>.moments.json` today) and only its own server row.
12. Two recordings can overlap or touch after a phone clock change: a seam under a minute is not shown, and an overlap must not count time twice.
13. A recording being made now belongs to today's date; the day screen must not read it as finished.
14. Memory: a day of six recordings loads six tracks into the live model and the film, and the film already grows native memory. Measure with six.
15. Time zone: a phone in another zone must not move a recording to another date.
16. Android at large text cuts the km number and the records title today (`DD40`); `DD35` fixes both.
17. The night shot of the days list in android-qa is blank (taken before the picture loads); fix the scene before a design review.

The grouping, the hiding rule, the sums, the seam and the counts need one shared rule with a fixture for both platforms (`tools/fixtures/day-screen.json`, Android owns it; architect review first).

## The recording card with the data line (25.12.2026, `DD70` to `DD89`)

DECISIONS section 23, architect follow-ups 22 and 23. The card is the shipped one (`redesign/DayStart.kt`, `DayRec/DayStartSheets.swift`); generator `design/redesign/tools/dd_start.py`. Approved by Pini, 25.12.2026 (DECISIONS 26 item 16); not built.

- **The line** sits under the two tiles, straight above the start button: 14 regular, ink colour, no icon, not muted, never cut to one line. Under it the link, 14 bold violet underlined (`#7C4FE0` by day, `#B99CFF` at night on both phones), touch height 44.
- **The link** opens `/privacy` in the browser in the app's language, the same call as in About (`openPrivacy()`, `Site.privacy(lang)`). It does not start a recording; on return the card is still open with the chosen tile.
- **Shown once (`DD77`; Pini, DECISIONS 26; architect follow-ups 26 and 28):** the phone stores the acceptance with a disclosure version, apart from the location permission, which is never read as acceptance. Only the accept button counts; close, swipe and back do not. The card comes once more only when the version goes up (the line or what is sent changes) or after a reinstall; keep the acceptance out of the phone's backup.
  - *Fresh install, or location never allowed:* the start card on the first tap on record (`DD71` to `DD76`). Both buttons start with the chosen tile, after the system's location question: `app.rec_first_go` is start and acceptance, `app.rec_phone_only` starts without acceptance and replaces `app.rec_first_later` here (`DD86`, approved by Pini).
  - *Update, location already allowed:* the update card on the first open of the new version (`DD80` to `DD83`): title `app.rec_sign`, the line, the link, `app.rec_saved_ok`, `app.rec_first_later`. It starts nothing; it waits its turn after any other card at open.
  - *Location allowed, not accepted (Pini's A24):* at every recording start, never during one, the card of `DD87` to `DD89`: `app.rec_saved_ok` or `app.rec_phone_only`. Both start the recording.
  - *Closing by swipe, back or a tap outside (Pini approved this wording, 25.12.2026 09:35 Israel, DECISIONS 26 item 16):* on any card before a recording the recording does NOT start: nothing starts, nothing is sent, the card is still there to choose and comes again at the next start. A person who does not accept can record by pressing `app.rec_phone_only`. On the update card at app open closing only closes it.
  - *Gate on sending:* store the time of acceptance. Only recordings that STARTED at or after it are sent, summary and checkpoints alike; earlier days stay on the phone for good. Accepting during a recording is not possible.
  - *After acceptance:* no card, a tap on record records at once.
- **In About (`DD85`, recommended, not required):** the line is the second line of the existing privacy row, on both phones. Nothing else changes.
- **Large text (`DD75`, `DD76`):** the line, the link and both buttons are a fixed foot; title, rows and tiles scroll above it when there is no room. Title and rows wrap (the iPhone cuts them to one line today). iPhone: a detent of the content's height up to large, not `.medium`, which is too short for the new content.
- The older sheets (`dayrec/ui/RecordUi.kt` `PermissionSheet`, `DayRecScreens.swift` `PermissionSheet`) are fallbacks: remove or give them the line, no start without it.
- Gate: `/privacy` with the "during and after" text is live before any build that shows the line.

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.rec_saved_note` (new) | נתוני הגלישה לפי המיקום נשמרים אצלנו לצורך בקרה ושיפור השירות | Your ski data, based on your location, is saved with us for quality control and to improve the service | Данные о катании на основе геопозиции сохраняются у нас для контроля качества и улучшения сервиса | სრიალის მონაცემები, მდებარეობის მიხედვით, ჩვენთან ინახება ხარისხის კონტროლისა და სერვისის გაუმჯობესებისთვის |
| `app.rec_saved_ok` (new, update card) | אישור | I agree | Принимаю | ვეთანხმები |
| `app.rec_phone_only` (new) | להקליט רק בטלפון | Record on this phone only | Записать только на телефоне | ჩაწერა მხოლოდ ტელეფონში |
| `app.about_privacy` (exists) | מדיניות הפרטיות | Privacy policy | Политика конфиденциальности | კონფიდენციალურობის პოლიტიკა |

The Hebrew line is approved by Pini; so are the two button labels (25.12.2026). en, ru and ka are ours, unread by a speaker.

## iPhone: "Delete everything" (25.12.2026, `DD90` to `DD97`, waits for Pini; do not build before his approval)

DECISIONS 16, 19 and 25 (A19). Android has the line (`DD1`); this is the same line on the iPhone, in the iPhone's shipped delete look.

- **Where:** the last line of the list by date, under the sample day, as on Android (`DD90`). Centred red text, the look of the shipped `DeleteOne` (15 pt bold, minimum height 48, radius 16).
- **When it shows:** at least one date card and no recording running, the same rule as Android's `MyDaysRules.deletesAll`. Hidden while loading, on the empty list (also when only `Other recordings` is left; each of those has its own delete) and while a recording runs (`DD94`). If a recording starts while the list is open, the line goes and an armed line is disarmed; check again at the second tap.
- **Confirm:** the first tap arms the line in place (`DD91`, night `DD93`): white on `#D1342B`, the full sentence. The second tap deletes. It returns to rest after 6 seconds (not 3: the sentence is long), and when the screen closes. A second tap in the first 0.7 seconds is ignored, so a double tap cannot delete. With VoiceOver on, no timer: it rests when the focus leaves. When the armed line grows, scroll it fully into view.
- **What goes (`DD97`):** for every recording the shared per-recording delete (`RecordingDelete`: journal, result, `<start>.moments.json`, upload mark), then the history and its applied list (`MomentsStore.clear`: the records), the last share video, and an open question about a cut recording. Never the old `DayStore.deleteAll()` alone: it leaves the moments files and does not skip a running recording.
- **Server:** one `dayrec_delete_all`, not one delete per recording: `DayUploadStore.deletingAll` with every start BEFORE the files go. The per-recording delete queues its own server delete, so the order or a file-only variant must leave the queue holding only "all". Without a network it stays queued and is sent before any new summary (`DayUploader.sendDeletes` does this today). Someone who never sent anything makes no server call and no identity.
- **What stays:** the sample day, pictures and videos already saved or sent, the account, the groups, the flight.
- **After:** the empty list (`DD92`, today's empty state), no toast; the menu line, "Me", the trip card and the records are computed again.
- **Text:** nothing new. `app.days_delete_all` (as shipped) and `app.days_delete_all_sure` (the changed text of the strings table above, which goes in with the flip; both phones). Languages `DD95`, large text `DD96`.

## iPhone: the mountain picture on the day screen (`DD98` to `DD105`, 25.12.2026, waits for Pini)

Brief: `docs/handoff/2026-12-25-iphone-day-mountain/BRIEF.md`. Boards: `design/redesign/tools/dd_mtn.py`, pictures `dd_mtn_windows.py` (the iPhone's own frame rule, sample day, mock).

**Placement (one recommendation):** first on the ridge page, above the four numbers. Android also shows the mountain first and the numbers after it, and the iPhone keeps one page instead of a second screen. The picture, the numbers and the chart fit the first screen at the normal text size (402 x 874).

- **Picture:** full width, 4:5, radius 16, as `DayMapCard`. A flatter window (370 x 280) was tried and cuts the top of a full day. Day or night by the theme.
- **Tap:** anywhere on the picture opens the film; the button (`app.day_minute`, play sign, `#7C4FE0`) stays bottom right in every language, where the sample day has no lines. One accessible button. No pan or zoom: a drag scrolls the page.
- **Pin:** `FlewPin` with `app.film_top_speed`, kept inside the window (below the point if there is no room above).
- **Timeline:** neither moves the other. The picture scrolls away and the small strip sticks to the top as today; it appears when the numbers and chart are gone, not when the picture is.
- **Kobi side:** those descents are hidden by the ridge, so `app.day_kobi_side` counts them on a line under the picture. Text only: the phone has no packaged Kobi picture.
- **Several recordings (`DD100`):** one picture, all the lines, none joining two recordings, one pin (the date's top speed).
- **States (`DD104`):** loading holds the place; numbers and chart do not wait. Not all analysed: lines of what is read, no button until `DateDay.ready`. Cut: what was recorded. Some descents with no signal: no line for them on the mountain (as Android; their place is not known), dotted in the timeline (`DD63`). All of them with no signal (`DD101`): the bare mountain, no pin, button or share. No descents: this page does not open (`DD22`). No film on the phone (`Map3DView.available` false): no button and no tap. The picture cannot be read: no window, the page as today.
- **Large text (`DD103`):** the picture keeps its size, the button and the Kobi line grow, the pin's label does not.

**Reuse:** `MountainWindow`, `WinData.make` (with `pin`), `PaintedMountain.load`, `DayMapCard` (in the code, on the old `DayPage` only), `FlewPin`, `ReplayScreen` (dates: branch `claude/days-by-date-media-ios`), `DateDay.paint`. **New:** a `DayMapCard` that takes a ready `DayPaint.Day`, the button and tap, the pin's clamp, the Kobi count, hiding the runs for `DD101`, the strip's trigger. **No new text.**

**Check when building:** whether the film turns to the Kobi side when the dot goes there (by reading, it only moves the point it looks at); one decoded picture at a time, dropped when the page or the film opens over it.
