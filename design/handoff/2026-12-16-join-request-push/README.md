# Push to a group admin on a join request (design, 16.12.2026)

Canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `push` ("התראה למנהל על בקשה להצטרף (16.12)", canvas version 31), boards `PU00` to `PU10`. Source: `design/redesign/tools/pu_boards.py` (`python3 design/redesign/tools/pu_boards.py boards <live canvas.json>`; `preview <dir> <live canvas.json>` writes plain pages for a local screenshot). Icons for the lock screens: `design/redesign/assets/pu/` (uploaded as canvas assets). Brief: `docs/handoff/2026-12-16-join-request-push/BRIEF.md`. **Design only. Nothing is built; nothing is approved by Pini yet (CLAUDE.md rule 7).** The architect's verdict on the route and payload is separate; nothing here depends on APNs direct vs FCM.

## What the code check found (design side)

- **There is no requests tab.** Requests are a box at the top of the Members tab (Android `redesign/LivePeople.kt` `Members`, R06, about line 1385; iPhone `Group/Sheet/GroupPanes.swift` about line 317). The group opens on Meetups or Flights (`PeopleRules.openingTab`), so an admin can open the group and never see the box. This is part of why 6 requests waited.
- **An ask sheet for notifications already exists** for meetup reminders (U01: Android `LivePeople.kt` `asking` ModalBottomSheet; iPhone `Meet/NotifAsk.swift` `NotifAskSheet`), and so does the blocked state (U03: struck bell, `app.notif_off`, settings link). The push ask reuses both layouts, word for word in structure, so the app asks about notifications one way.

## Where the look comes from

| New part | Built from (code) | Checked against |
|---|---|---|
| The ask sheet (`PU1`, `PU8`) | `LivePeople.kt` `asking` sheet: bell in a 52 accent circle, title 21 bold, `Small`, a context row on `line`, `AccButton`, the after line, `TextLink` in ink2; iPhone `NotifAskSheet` (same parts, centred) | code only (no QA shot of the reminders sheet was pulled) |
| The quiet row and the blocked row (`PU2`, `PU3`) | U03 row (`EdgeGlyph BELL_OFF`, two lines, `TextLink` `loc.denied_action_phone`) | code |
| The requests box (`PU5`, `PU7`) | `Members` R06: 22 box, `app.g_requests` title, `Av` 36, `app.g_request_join` and sub, `AccButton` + `SecondaryButton` | code; the sheet head, tabs and rows from `gl_boards.py` (checked against `real-group-members.jpg`) |
| The group tile (`PU6`) | `LiveMenu.kt` `MTile` and `groupLine`, on the real night menu (`sc3/menu-night.jpg`) | the screenshot |
| Lock screens (`PU4`) | the phones' own; drawn plain, no wallpaper; app icon from `site/apple-touch-icon.png`, Android small icon from `ic_launcher_mono.png` | n/a |

Mock: names (QA seed style), counts. Real: the group sheet and menu screenshots (Android, 15.12.2026).

## The design in short

1. **The ask (`PU1`).** Only for an admin, once, right after the admin's first approve or decline of a request (the moment they have just seen why it helps). Never at first launch, never for a non-admin, never for an admin who has not yet had a request. If the phone already allows notifications (for example from meetup reminders), no sheet at all: the token registers quietly and `notif_permission` is `already`. The sheet: bell, `לדעת כשמישהו מבקש להצטרף?`, one line, a preview of the alert itself (icon, title, body, the exact words the phone will show), `להדליק התראות`, the line that the phone asks next, `לא עכשיו`. Our sheet first, then the system dialog (Android 13+ `POST_NOTIFICATIONS`, iPhone `requestAuthorization`); below Android 13 no system dialog, so after the yes the token just registers.
2. **After "not now" (`PU2`).** Never asked again on its own. A quiet row at the bottom of the requests box: bell, `התראה על בקשה חדשה`, `כבויה · הבקשות יחכו כאן`, link `להדליק` (it goes straight to the system dialog). If there are no requests, the box shows with only this row for an admin (the box title stays; nothing else changes for members).
3. **Blocked in the phone (`PU3`).** U03's struck bell, `ההתראות כבויות בטלפון`, `בקשה חדשה תחכה כאן`, `להגדרות` (Android: the app's notification settings; iPhone: `openNotificationSettingsURLString`). On Android the push uses its own channel `בקשות בקבוצה`, so if only that channel is off the same row shows.
4. **The alert (`PU4`).** No name, no group name: title `בקשה חדשה בקבוצה שלך`, body `מישהו מחכה לאישור שלך.`; when several requests arrive, a later alert replaces the earlier one (one collapse key per group, the 10 minute rule) and the body stays the same: M-16 forbids a count in the payload, so `app.push_body_n` is dropped. Same words for a join request and an "I'm already in the group" (reclaim) request. **Architect M-16 overrides this point:** the server sends no text and no language; iPhone shows the alert from a `loc-key`, Android builds it from the app's own `app.push_*` strings, so there is no `lang` on the token row.
5. **The tap (`PU5`, `PU7`).** Opens that group on the Members tab; the requests box is at the top with a 3 dp accent ring for 1.2 s (reduced motion: no ring, focus moves to the box). The Members tab carries a count (`2`). Recommended (question 2): an admin with pending requests always opens the group on Members, from anywhere, not only from the alert.
6. **In the app, push or not (`PU6`).** The menu's group tile line becomes `{n} בקשות מחכות` with a count on its icon circle, for an admin only. Precedence of the tile line: a meetup now (`app.vill_grp_meet`) stays first, then requests, then today's lines. With two groups: the sum over the groups the person runs. This works with no keys, no push and for admins who said no.

## Edges (`PU9`)

- Already allowed: no sheet, `already`.
- Another admin handled it before the tap: Members opens; instead of the box one status line `הבקשה כבר טופלה` (`app.push_handled`); nothing else.
- No longer an admin: the group opens as usual, no box; the server stops sending.
- Two groups: the alert has no group name; the tap opens the right group (opaque id in the data, if the architect allows it; else it opens the menu's group list).
- Signed out or account deleted: the token is deleted on the server; no more alerts.
- iPhone with "Show Previews: When Unlocked": the phone shows only "Notification"; nothing to hide anyway.
- No keys yet (before 17.12): nothing is sent; the tile and tab counts still work.

## Accessibility (TalkBack and VoiceOver read the same)

- Group tile: `app.push_tile_a11y` ("הקבוצה שלי, 2 בקשות מחכות לאישור"); the count circle is hidden from the reader (said in words).
- Members tab: `app.push_tab_a11y` ("חברים, 2 בקשות מחכות"), a selected tab.
- Ask sheet: title first, then the line; the alert preview is one image `app.push_ask_preview_a11y` ("כך תיראה ההתראה: …"); `להדליק התראות` primary, `לא עכשיו` secondary.
- Quiet row: one button `app.push_row_a11y`; blocked: "ההתראות כבויות בטלפון. פתיחת ההגדרות".
- Large text (`PU8`, font scale 1.5 / AX2): the sheet scrolls, the preview stays; the menu is already one column from 1.3.
- RTL: names inside isolates; the count sits after the tab label in reading order.

## Questions for Pini (also on `PU00`)

1. When to ask the admin? **Recommended: right after their first approve or decline of a request.** Alternative: when they switch on "מנהל מאשר כל מצטרף" in the invite (earlier, but before any request exists; and reclaim requests can come without it).
2. A group with pending requests opens straight on Members (admins only)? **Recommended: yes.** Today it opens on Meetups or Flights, where the box is not visible.
3. A number on the app icon on the home screen? **Recommended: no.** The count lives only in the app (tile and tab); an icon number stays after another admin handled the request and needs one more permission line on iPhone.

## Measurement

As the brief: one event `notif_permission {state: granted | denied | already | skipped}` per decision (`skipped` = "not now"), no ids, nothing about a request; contract row in `docs/GROWTH.md` before code (server builder's job).

## Strings (proposed, `app.push_*`; NOT in `i18n/strings.json`; ru and ka for the content check)

Existing keys reused: `loc.ask_later` (`לא עכשיו`), `loc.denied_action_phone` (`להגדרות`), `app.notif_off` (`ההתראות כבויות בטלפון`), `app.g_requests`, `app.g_request_join`, `app.g_tab_members`. Hebrew is gender-neutral where it can be (`מישהו מחכה` is the plain form). Counts go through plurals on each platform.

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.push_ask_title` | לדעת כשמישהו מבקש להצטרף? | Know when someone asks to join? | Сообщать, когда кто-то просит вступить? | გაცნობოთ, როცა ვინმე გაწევრიანებას ითხოვს? |
| `app.push_ask_text` | הטלפון יודיע לך, גם כשהאפליקציה סגורה. בלי שמות על המסך הנעול. | Your phone tells you, even when the app is closed. No names on the lock screen. | Телефон сообщит, даже когда приложение закрыто. Без имён на экране блокировки. | ტელეფონი შეგატყობინებთ, აპი დახურული რომ იყოს, მაშინაც. დაბლოკილ ეკრანზე სახელების გარეშე. |
| `app.push_ask_go` | להדליק התראות | Turn on alerts | Включить уведомления | შეტყობინებების ჩართვა |
| `app.push_ask_after` | אחרי ״להדליק התראות״ הטלפון ישאל אם לאשר התראות. | After “Turn on alerts” your phone will ask whether to allow notifications. | После «Включить уведомления» телефон спросит, разрешить ли их. | „შეტყობინებების ჩართვის“ შემდეგ ტელეფონი გკითხავთ, დაუშვას თუ არა ისინი. |
| `app.push_ask_preview_a11y` | כך תיראה ההתראה: {text} | This is how the alert looks: {text} | Так будет выглядеть уведомление: {text} | შეტყობინება ასე გამოჩნდება: {text} |
| `app.push_title` | בקשה חדשה בקבוצה שלך | A new request in your group | Новый запрос в вашей группе | ახალი მოთხოვნა თქვენს ჯგუფში |
| `app.push_body` | מישהו מחכה לאישור שלך. | Someone is waiting for your OK. | Кто-то ждёт вашего подтверждения. | ვიღაც თქვენს დადასტურებას ელოდება. |
| ~~`app.push_body_n`~~ (dropped, M-16: no count in the payload) | {n} בקשות מחכות לאישור שלך. | {n} requests are waiting for your OK. | Запросов ждут вашего подтверждения: {n}. | {n} მოთხოვნა თქვენს დადასტურებას ელოდება. |
| `app.push_channel` | בקשות בקבוצה | Group requests | Запросы в группе | ჯგუფის მოთხოვნები |
| `app.push_channel_sub` | כשמישהו מבקש להצטרף לקבוצה שאתה מנהל | When someone asks to join a group you run | Когда кто-то просит вступить в вашу группу | როცა ვინმე ითხოვს თქვენს ჯგუფში გაწევრიანებას |
| `app.push_row` | התראה על בקשה חדשה | Alert on a new request | Уведомление о новом запросе | შეტყობინება ახალ მოთხოვნაზე |
| `app.push_row_off` | כבויה · הבקשות יחכו כאן | Off · requests wait here | Выключено · запросы ждут здесь | გამორთულია · მოთხოვნები აქ დაელოდება |
| `app.push_row_on` | להדליק | Turn on | Включить | ჩართვა |
| `app.push_blocked_sub` | בקשה חדשה תחכה כאן | A new request will wait here | Новый запрос будет ждать здесь | ახალი მოთხოვნა აქ დაელოდება |
| `app.push_row_a11y` | התראה על בקשה חדשה, כבויה. להדליק | Alert on a new request, off. Turn on | Уведомление о новом запросе выключено. Включить | შეტყობინება ახალ მოთხოვნაზე გამორთულია. ჩართვა |
| `app.push_handled` | הבקשה כבר טופלה | This request was already handled | Этот запрос уже обработан | ეს მოთხოვნა უკვე განხილულია |
| `app.push_tile_n` (plural) | {n} בקשות מחכות | {n} requests waiting | Ждут запросы: {n} | {n} მოთხოვნა ელოდება |
| `app.push_tile_a11y` (plural) | הקבוצה שלי, {n} בקשות מחכות לאישור | My group, {n} requests waiting for approval | Моя группа, запросов ждут подтверждения: {n} | ჩემი ჯგუფი, {n} მოთხოვნა დადასტურებას ელოდება |
| `app.push_tab_a11y` (plural) | חברים, {n} בקשות מחכות | Members, {n} requests waiting | Участники, ждут запросы: {n} | წევრები, {n} მოთხოვნა ელოდება |

Note: `app.push_channel_sub` uses the masculine `שאתה מנהל`, as the Android channel description is system text; a neutral alternative is `כשמישהו מבקש להצטרף לקבוצה בניהולך`.

## For the builders (after Pini approves)

- Android and iPhone builders wait for the group live location builders (same group sheet files), per the brief.
- The opening-tab change (question 2) touches `PeopleRules.openingTab` on both platforms; add a case to its tests.
- The tile precedence (meetup now, then requests) is a small pure rule; put it next to `groupLine` with a unit test.
- The requests count for the tile needs the pending count per group the person runs; today the menu reads only the cached group list. Whether that comes from `myGroups()` or a new field is the server builder's call (contract change, architect).
