# Group live location: members see each other on the mountain (design, 15.12.2026)

Canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `grp` ("מיקום חי בקבוצה (15.12)", canvas version 28), boards `GL00` to `GL19`. Source: `design/redesign/tools/gl_boards.py` (`python3 design/redesign/tools/gl_boards.py boards <live canvas.json>`; `preview <dir> <live canvas.json>` writes plain pages for a local screenshot). Real screenshots in `design/redesign/assets/gl/` (uploaded as canvas assets). Brief: `docs/handoff/2026-12-15-group-location/BRIEF.md` (the "UPDATE 15.12.2026 evening" section wins). Architect: `docs/ARCHITECTURE.md` M-15 (the simple version; M-14 where M-15 does not change it). **Design only. Nothing is built; nothing is approved by Pini yet (CLAUDE.md rule 7).**

The first round (timed sharing with a duration picker, off at every start, a new member pausing every share) was drawn and replaced the same evening when Pini asked for a simple version. This file and the canvas show only the simple version.

## Where the look comes from

Read in the shipped Android code and checked against the Android QA screenshots of 15.12.2026 (`android-qa`, part redesign3, run 49521661081, branch `claude/qa-skip-visible`; the tester line `KobiDiag` blurred out). `GL19` sets three real screens beside the new boards.

| New part | Built from (code) | Checked against |
|---|---|---|
| The group sheet, its head, the tab picker, member rows | `redesign/LivePeople.kt` `GroupSheet`, `PRow`, `Av`, `AccButton`, `SecondaryButton`; tokens `SheetInk` | `real-group-members.jpg`, `real-group-night.jpg` |
| A member on the mountain | `Av` (the person's letter on their colour, `PeopleRules.COLORS`) with the food pin's 2 dp white border (`LiveFood.PinDot`); chosen 40 with the 3 dp accent ring and the ink `NameTag`; names under it as the food map's halo text | food map boards of `svc` round 3 |
| My dot | `LiveWhere` (16, `#2F7BFF`, white ring 3, halo 7) | `mtn-day.jpg` |
| The pill on the mountain | `LiveShelf.Chip` chosen (ink; light at night like the night menu button), the cameras chip's row | `33-redesign-meet-group-flag` (cameras chip) |
| The group mode | the meetup mode: head bar (pill, sign at the start, X at the end) over the live model, list in the opaque sheet | `real-meet-where.jpg` |
| The person card | `PlaceHead` and the lift panel number row (30 light numerals), two 46 buttons (`LiveFood`) | `svc` place card |
| The card (consent) | `PSheet` (even dim, opaque sheet), `SignTrio`, `AccButton`, `TextLink` | `redesign-gate` (sign-in gate) |
| Member actions | the Material `ModalBottomSheet` of `Members` (title 17 bold, 54 rows, red last row), `RedConfirm` (two taps) | `real-member-menu.jpg` |
| Edge chip for a member off screen | `tools/maplabels/rules.js` `chip` (decision 109) | `sel` page |

The mountain picture is the live model screenshot (day and night are framed differently, so each mock person has a day and a night place). **Mock:** the people (the QA seed names), where they stand, the times and the distances. They stand beside real stations visible in the picture (the Kudebi top station, the Bidara top station, New Gudauri), placed by eye; "near Kudebi" is the kind of line the app would compute on the phone from `site/data/places.json`.

## The design in short (the simple version)

One card once per group, then it works by itself while the app is open on the mountain. No duration picker, no extend, no switching on at every start.

1. **The card (`GL4`, M-15).** Right after joining or creating a group, one sheet: `הקבוצה על ההר`, the group name, a preview of what others see (my circle and first name on a piece of the mountain), three signs `רק חברי הקבוצה`, `השם שלך ונקודה`, `רק כשהאפליקציה פתוחה בגודאורי`, one short line `עד 16 בינו׳ · עצירה בלחיצה במפה` (the consent ends the day after the trip; it says where to pause, as M-15 requires), `להצטרף למפה` and `לא עכשיו`. Never on by default, never inside the join form; "not now" keeps the person in the group. The system's "while using the app" prompt follows the yes.
2. **A member who said "not now" (`GL1`, `GL2`).** One box at the top of the group sheet: faces, `3 על ההר עכשיו`, names, and `להצטרף למפה` (opens the same card). The menu's group tile line says `3 על ההר עכשיו` (the meetup pill stays). Nothing on the mountain.
3. **On the mountain, by itself (`GL5`, M-15).** The pill is on the mountain whenever the app sends: my blue dot, `משותף עם גודאורי 2027`, and a pause end. No sending without the pill on screen. Members who joined the map show by themselves as their circles with first names. With two groups: `משותף עם 2 קבוצות`, one pause for all.
4. **Pause (`GL3`).** One tap on the pill's end: the pill turns outlined, `השיתוף עצור` with `המשך`; nothing is sent, and the others leave my map too (reciprocity).
5. **A new member (`GL6`, M-15).** A one-time line on the pill, `בקבוצה עכשיו גם תמר אברהם`, with the pause beside it: a notice, not a question. After their own yes on their card, the newcomer is a dot with a name like everyone (drawn); before it, they see nothing.
6. **The group on the mountain (`GL7` to `GL10`).** A tap on the pill opens the meetup mode's pattern: head bar `גודאורי 2027 · 4 על ההר` with X; the list by distance (`ליד Kudebi · עכשיו`, `1.6 ק״מ`); a stale member grey with `המיקום לא התעדכן · לפני 4 דק׳`; one quiet line `עוד 2 בקבוצה לא על המפה` (no names); the edge chip for a member off screen. A tap on a circle: it grows with the accent ring and the name tag; the card has `שנינו על המפה`, `מפגש כאן` (the existing meetup flow at their nearest station) and the three dots. Two groups (`GL9`, night): one group on the map at a time, chips in the sheet.
7. **Where marks meet (`GL11`).** Two or more that touch: the front circle plus a count circle, name `נועה ועוד 1`, a tap zooms (the food map's rule applied to people). A chosen lift's flag wins over a member's name. My dot is on top; a touching member slides 20 px aside. Stale after 60 s (half transparent, dashed white ring, grey name), off the map after 10 minutes (kept in the list). Names only when they do not collide, the one nearest the centre first.
8. **The group page when I am on the map (`GL12`).** The box: `אני ועוד 3 על ההר`, `עד 16 בינו׳`, `פתיחה על ההר` and `עצירה`. In the Members tab, members on the map carry a small badge and a place line; the others keep their flight line. One calm list.
9. **Edges (`GL13`).** Trip over (consent ends the day after the trip): the pill goes, the top pill's line says `הטיול נגמר. המפה של הקבוצה נסגרה` once. Next trip or another group: the same card once; nothing carries over. No permission: the pill stays, dashed, `אין הרשאת מיקום` with `הגדרות`. No signal: grey dashed `משותף · אין קליטה`, members go stale, nothing is sent late. Outside the area: `מחוץ לגודאורי · לא נשלח`, members stay. Left or removed: stops on the server at once, the top line says it once.
10. **Block and report (`GL14`, `GL15`).** `הסתרה הדדית מנועה כהן`: no location both ways, in every group (two taps, `RedConfirm`). Report: three reasons, then `שליחה במייל` opens an email to the support address with the name, the group and the reason, never a position (M-14 section 4); `גם הסתרה הדדית` is on by default in the same sheet. The person is not told.
11. **Large text (`GL16`).** The card at font scale 1.5: the trio becomes a column (`SignTrio`'s rule), the preview drops, the sheet scrolls.

**What follows the architect (M-15), marked `M-15` on `GL00`:** the consent end date (the day after the trip, or 30 days without dates), the pill always on screen while sending, the new-member line instead of a pause, foreground only. M-15 also asks for one line where an invite is shared, `יש בקבוצה ילדים? עדיף הזמנה עם אישור מנהל` (`app.loc_invite_hint`): it is in the strings but the invite screen is not drawn here.

**The main risk (M-15):** foreground only, so a phone in a pocket goes stale after a minute and leaves the map after 10 minutes. Said on `GL00`; test it on two phones.

## Questions for Pini (also on `GL00`)

1. Someone who answers "not now" on the card: do they see the others? **Recommended: no; only those on the map see the map.**
2. May a group member without a registered account (joined by code) take part? **Recommended: yes (the architect too); a guest with no group cannot.**
3. A member who has not joined the map: how do they show? **Recommended: only in the members list as today, and one quiet line in the mountain list ("2 more not on the map"); never on the map.**

## Accessibility (TalkBack and VoiceOver read the same)

- A member's circle: a button, `app.loc_member_a11y` ("נועה כהן, ליד Kudebi, עכשיו, 1.6 קילומטר ממך"); stale: name, `app.loc_stale`, the time.
- My dot: an image, "אני", not a button (as today).
- The pill: two buttons, `app.loc_pill_a11y` and `app.loc_pause_a11y` (paused: resume); the new-member line is announced once.
- The edge chip (`app.loc_off_screen_a11y` plus the direction) and the stack (`app.loc_more_n`, "a tap zooms").
- The card: the title first, then the group; the three signs are text, not buttons; `להצטרף למפה` is the main button, `לא עכשיו` the second.
- Order in the group mode: the head bar, then the list in the sheet by distance, then the map. A screen-reader user does not need the map.
- Red is never the only signal (report has a word and a sign).
- Motion: a circle moves to its new place in 300 ms with no trail; reduced motion: a cut with a 150 ms fade. No pulse, no blink.

## Strings (all new, `app.loc_*`; ru and ka for the content check; reworded 16.12.2026 to "share my location with the group", Pini)

Hebrew is gender-neutral by design (`משותף`, not `משתף`; `האדם הזה לא מוכר לי`). Counts go through plurals on each platform. Place and person names inside an isolate.

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.loc_card_title` | לשתף מיקום עם הקבוצה? | Share your location with the group? | Показывать группе вашу геопозицию? | გავუზიაროთ მდებარეობა ჯგუფს? |
| `app.loc_card_who` | רק חברי הקבוצה | Group members only | Только участники группы | მხოლოდ ჯგუფის წევრები |
| `app.loc_card_what` | השם והמיקום שלך | Your name and location | Ваше имя и геопозиция | თქვენი სახელი და მდებარეობა |
| `app.loc_card_when` | רק כשהאפליקציה פתוחה בגודאורי | Only while the app is open in Gudauri | Только пока приложение открыто в Гудаури | მხოლოდ როცა აპი გახსნილია გუდაურში |
| `app.loc_card_until` | עד {date} · עצירה בנגיעה אחת | Until {date} · pause with one tap | До {date} · пауза одним нажатием | {date}-მდე · პაუზა ერთი შეხებით |
| `app.loc_join` | לשתף מיקום | Share location | Показывать геопозицию | მდებარეობის გაზიარება |
| `app.loc_not_now` | לא עכשיו | Not now | Не сейчас | ახლა არა |
| `app.loc_pill` | מיקום משותף עם {group} | Location shared with {group} | Геопозиция видна группе «{group}» | მდებარეობა ზიარდება: {group} |
| `app.loc_pill_n` | מיקום משותף עם {n} קבוצות | Location shared with {n} groups | Геопозиция видна группам: {n} | მდებარეობა ზიარდება {n} ჯგუფთან |
| `app.loc_pill_a11y` | {text}. פתיחת הקבוצה על ההר | {text}. Open the group on the mountain | {text}. Открыть группу на горе | {text}. ჯგუფის გახსნა მთაზე |
| `app.loc_pause_a11y` | עצירת שיתוף המיקום | Pause sharing location | Приостановить показ геопозиции | მდებარეობის გაზიარების პაუზა |
| `app.loc_paused` | השיתוף עצור | Sharing paused | Показ на паузе | გაზიარება შეჩერებულია |
| `app.loc_resume` | המשך | Resume | Продолжить | გაგრძელება |
| `app.loc_pause` | עצירה | Pause | Пауза | პაუზა |
| `app.loc_joined` | בקבוצה עכשיו גם {name} | {name} is in the group now | {name} теперь в группе | {name} ახლა ჯგუფშია |
| `app.loc_on_mountain` | {n} על ההר עכשיו | {n} on the mountain now | На горе сейчас: {n} | მთაზე ახლა: {n} |
| `app.loc_me_and` | אני ועוד {n} על ההר | Me and {n} more on the mountain | Я и ещё {n} на горе | მე და კიდევ {n} მთაზე |
| `app.loc_until` | עד {date} | Until {date} | До {date} | {date}-მდე |
| `app.loc_open_mountain` | פתיחה על ההר | Open on the mountain | Открыть на горе | მთაზე გახსნა |
| `app.loc_mode_bar` | {group} · {n} על ההר | {group} · {n} on the mountain | {group} · на горе: {n} | {group} · მთაზე: {n} |
| `app.loc_near` | ליד {place} | Near {place} | У {place} | {place}-თან |
| `app.loc_in` | ב-{place} | In {place} | В {place} | {place}-ში |
| `app.loc_now` | עכשיו | now | сейчас | ახლა |
| `app.loc_ago_s` | לפני {n} שנ׳ | {n} s ago | {n} с назад | {n} წმ-ის წინ |
| `app.loc_ago_m` | לפני {n} דק׳ | {n} min ago | {n} мин назад | {n} წთ-ის წინ |
| `app.loc_stale` | המיקום לא התעדכן | Location not updated | Геопозиция не обновлялась | მდებარეობა არ განახლებულა |
| `app.loc_quiet` | עוד {n} בקבוצה לא משתפים מיקום | {n} more in the group are not sharing location | Ещё {n} в группе не показывают геопозицию | ჯგუფში კიდევ {n} არ აზიარებს მდებარეობას |
| `app.loc_from_you` | ממך | from you | от вас | თქვენგან |
| `app.loc_updated` | עודכן | updated | обновлено | განახლდა |
| `app.loc_both` | להראות את שנינו | Show us both | Показать нас обоих | ორივეს ჩვენება |
| `app.loc_meet_here` | מפגש כאן | Meet here | Встреча здесь | შეხვედრა აქ |
| `app.loc_more_n` | {name} ועוד {n} | {name} and {n} more | {name} и ещё {n} | {name} და კიდევ {n} |
| `app.loc_member_a11y` | {name}, {where}, {ago}, {dist} ממך | {name}, {where}, {ago}, {dist} from you | {name}, {where}, {ago}, {dist} от вас | {name}, {where}, {ago}, {dist} თქვენგან |
| `app.loc_off_screen_a11y` | {name}, מחוץ למסך | {name}, off screen | {name}, за краем экрана | {name}, ეკრანს მიღმა |
| `app.loc_no_perm` | אין הרשאת מיקום | No location permission | Нет доступа к геопозиции | მდებარეობაზე წვდომა არ არის |
| `app.loc_settings` | הגדרות | Settings | Настройки | პარამეტრები |
| `app.loc_offline` | מיקום משותף · אין קליטה | Location shared · no signal | Геопозиция видна · нет сети | მდებარეობა ზიარდება · კავშირი არ არის |
| `app.loc_outside` | מחוץ לגודאורי · לא נשלח | Outside Gudauri · not sent | Вне Гудаури · не отправлено | გუდაურის გარეთ · არ იგზავნება |
| `app.loc_trip_over` | הטיול נגמר. שיתוף המיקום נפסק | The trip is over. Location sharing stopped | Поездка закончилась. Показ геопозиции остановлен | მოგზაურობა დასრულდა. მდებარეობის გაზიარება შეწყდა |
| `app.loc_left_group` | יצאת מ{group}. המיקום לא משותף שם יותר | You left {group}. Your location is no longer shared there | Вы вышли из «{group}». Геопозиция там больше не видна | თქვენ დატოვეთ {group}. მდებარეობა იქ აღარ ზიარდება |
| `app.loc_hide` | הסתרה הדדית מ{name} | Hide from each other: {name} | Скрыть друг от друга: {name} | ურთიერთ დამალვა: {name} |
| `app.loc_hide_sub` | בלי מיקום, לשני הכיוונים, בכל הקבוצות | No location, both ways, in every group | Без геопозиции, в обе стороны, во всех группах | მდებარეობის გარეშე, ორივე მხრივ, ყველა ჯგუფში |
| `app.loc_hide_confirm` | לחיצה נוספת חוסמת | Tap again to block | Нажмите ещё раз | შეეხეთ კიდევ ერთხელ |
| `app.loc_report` | דיווח על {name} | Report {name} | Пожаловаться: {name} | საჩივარი: {name} |
| `app.loc_report_sub` | בלי הודעה ל{name}. נפתח מייל לצוות של Gudi עם השם והקבוצה, בלי מיקום. | {name} is not told. An email to the Gudi team opens with the name and the group, never a location. | {name} не узнает. Откроется письмо команде Gudi с именем и группой, без геопозиции. | {name} ვერ გაიგებს. გაიხსნება წერილი Gudi-ს გუნდთან სახელით და ჯგუფით, მდებარეობის გარეშე. |
| `app.loc_report_hide` | גם הסתרה הדדית | Also hide from each other | Также скрыть друг от друга | ასევე ურთიერთ დამალვა |
| `app.loc_r_harass` | המיקום שלי משמש להטריד אותי | My location is used to bother me | Мою геопозицию используют, чтобы мне досаждать | ჩემს მდებარეობას შემაწუხებლად იყენებენ |
| `app.loc_r_unknown` | האדם הזה לא מוכר לי | I don't know this person | Я не знаю этого человека | ამ ადამიანს არ ვიცნობ |
| `app.loc_r_other` | משהו אחר | Something else | Другое | სხვა |
| `app.loc_report_send` | שליחה במייל | Send by email | Отправить письмом | ელფოსტით გაგზავნა |
| `app.loc_menu_sub` | {n} על ההר עכשיו | {n} on the mountain now | На горе сейчас: {n} | მთაზე ახლა: {n} |
| `app.loc_invite_hint` | יש בקבוצה ילדים? עדיף הזמנה עם אישור מנהל | Kids in the group? Better invite with admin approval | В группе есть дети? Лучше приглашать с одобрением админа | ჯგუფში ბავშვები არიან? სჯობს მოწვევა ადმინის თანხმობით |

## For the architect (design-side needs)

1. What a client receives per member: the display name, the rounded point, `updated_at`, the group. Everything else on screen is computed on the phone: the place line (nearest station from `site/data/places.json`), the distance from me, stale (60 s) and gone (10 min). No heading, speed or history.
2. The "who sees whom" fixture (`tools/fixtures/live-share.json`, M-15) must cover the design's states: card yes and "not now", paused, consent ended, a newcomer before and after their yes (and the one-time notice), a member counted but not named, stale at 60 s and gone at 10 minutes, a hidden pair (both ways, every group), left or removed, outside the area.
3. The people-marks rule (stack, count, names, me on top, slide aside, stale and gone) wants one shared fixture like `tools/fixtures/food-clusters.json`, so both apps place marks the same way.
4. The mountain's chip row now holds the pill above the cameras chip: one owner for its layout, as asked for the cameras chip in the `svc` handoff.
5. `מפגש כאן` reuses the existing meetup creation at the member's nearest station; no new meetup data.
6. The card's preview crops the picture already in memory (no second 3D pass).

## Not done, honestly

- No iPhone screenshot was compared (the boards follow the Android code; the iPhone app follows the same design). Not held on a phone.
- The real screenshots carry the QA tester line, blurred out; the blur shows as a soft band at the top of `GL1`, `GL12` and the `GL19` real shots.
- The invite screen line (`app.loc_invite_hint`) is not drawn.
- The system location prompt is the system's own and is not drawn.
- ru and ka are not read by a speaker; the Hebrew is not yet read by the content session.
- Frame cost of up to about six moving circles on the live model is not measured.
