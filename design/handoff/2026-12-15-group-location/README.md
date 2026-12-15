# Group live location: members see each other on the mountain (design, 15.12.2026)

Canvas https://claude.ai/artifact/SnXxS17YrWZgWZHv5aqQr2, page `grp` ("מיקום חי בקבוצה (15.12)", canvas version 26), boards `GL00` to `GL19`. Source: `design/redesign/tools/gl_boards.py` (`python3 design/redesign/tools/gl_boards.py boards <live canvas.json>`; `preview <dir> <live canvas.json>` writes plain pages for a local screenshot). Real screenshots in `design/redesign/assets/gl/` (uploaded as canvas assets). Brief: `docs/handoff/2026-12-15-group-location/BRIEF.md`, Task 1. **Design only. Nothing is built; nothing is approved by Pini yet (CLAUDE.md rule 7), and the architect's verdict (Task 2) is separate.**

## Where the look comes from

Read in the shipped Android code and checked against the Android QA screenshots of 15.12.2026 (`android-qa`, part redesign3, run 49521661081, branch `claude/qa-skip-visible`; the tester line `KobiDiag` blurred out). `GL19` sets three real screens beside the new boards.

| New part | Built from (code) | Checked against |
|---|---|---|
| The group sheet, its head, the tab picker, member rows | `redesign/LivePeople.kt` `GroupSheet`, `PRow`, `Av`, `AccButton`, `SecondaryButton`; tokens `SheetInk` | `real-group-members.jpg`, `real-group-night.jpg` |
| A member on the mountain | `Av` (the person's letter on their colour, `PeopleRules.COLORS`) with the food pin's 2 dp white border (`LiveFood.PinDot`); chosen 40 with the 3 dp accent ring and the ink `NameTag`; names under it as the food map's halo text | food map boards of `svc` round 3 |
| My dot | `LiveWhere` (16, `#2F7BFF`, white ring 3, halo 7) | `mtn-day.jpg` |
| The chips on the mountain | `LiveShelf.Chip` (36, surface and 1 dp line; ink when on), the same row as the cameras chip | `33-redesign-meet-group-flag` (cameras chip) |
| The group mode | the meetup mode: head bar (pill, sign at the start, X at the end) over the live model, list in the opaque sheet | `real-meet-where.jpg` |
| The person card | `PlaceHead` and the lift panel number row (30 light numerals), two 46 buttons (`LiveFood`) | `svc` place card |
| Consent | `PSheet` (even dim, opaque sheet), `SignTrio`, the tab picker as the duration picker, `SwitchRow` per group, `AccButton`, `TextLink` | `redesign-gate` (sign-in gate) |
| Member actions | the Material `ModalBottomSheet` of `Members` (title 17 bold, 54 rows, red last row), `RedConfirm` (two taps) | `real-member-menu.jpg` |
| Edge chip for a member off screen | `tools/maplabels/rules.js` `chip` (decision 109) | `sel` page |

The mountain picture is the live model screenshot (day and night are framed differently, so each mock person has a day and a night place). **Mock:** the people (the QA seed names), where they stand, the times and the distances. They stand beside real stations visible in the picture (the Kudebi top station, the Bidara top station, New Gudauri), placed by eye; "near Kudebi" is the kind of line the app would compute on the phone from `site/data/places.json`.

## The design in short

1. **Entry (`GL1`, `GL2`, `GL3`).** One box at the top of the group sheet, between the head and the tabs: the faces of who shares now, `2 על ההר עכשיו`, and one button `שיתוף המיקום שלי`. Nothing new on the mountain at rest. Two quiet echoes only while someone in the group shares: the menu's group tile line says `2 משתפים מיקום עכשיו` (the meetup pill stays), and a `הקבוצה · 2` chip with two faces appears beside the cameras chip. A tap on either opens consent (or the group mode if I already share).
2. **Consent (`GL4`).** One sheet: a preview of what others see (my circle and my first name on a piece of the mountain), three signs (`נקודה ושם`, `רק מי שמשתף בקבוצה`, `נעצר לבד`), the duration (`30 דק׳` / `שעה` / `שעתיים`, `שעה` chosen), and with more than one group a switch per group (the group it was opened from is on). `להתחיל לשתף`, `לא עכשיו`. No legal text on the screen; the policy line lives in `/privacy`. The system's own location prompt follows the first time ("while using the app" only).
3. **Sharing is on (`GL5`, `GL6`).** The chip turns ink: my blue dot, `מיקום משותף · 54 דק׳`, a divider and an X that stops in one tap. The cameras chip moves one row down. Members who share show on the main mountain while I share. A tap on the chip: a sheet with the minutes left and how many share with me (the lift panel numerals), their faces, `עוד שעה` and a red `עצירה`. Sharing is off again on every app start, like "where am I".
4. **The group on the mountain (`GL7` to `GL10`).** The meetup mode's pattern: the head bar `גודאורי 2027 · עוד 54 דק׳ שיתוף` with X; the circles with first names; the sheet lists who shares by distance (`ליד Kudebi · עכשיו`, `1.6 ק״מ`), a stale member grey with `המיקום לא התעדכן · לפני 4 דק׳`, and one quiet line `עוד 2 בקבוצה לא משתפים` (no names). A member outside the free map area gets the edge chip (`דנה ↓`), whose tap moves the map. A tap on a circle: it grows with the accent ring and the name tag; the card shows the place line, distance and "updated", `שנינו על המפה` (frames both) and `מפגש כאן` (the existing meetup flow at their nearest station), and the three dots. With two groups sharing (`GL9`, night): one group on the map at a time, chips at the top of the sheet choose it.
5. **Where marks meet (`GL11`).** Two or more that touch: the front circle plus a count circle (`+1`), name `נועה ועוד 1`; a tap zooms to them (the food map's clustering rule, applied to people). A chosen lift's flag wins over a member's name. My dot is always on top; a member touching it slides 20 px aside. Stale after 60 s without an update (half transparent, dashed white ring, grey name); off the map after 10 minutes, kept as a row in the list. Names only when they do not collide, the one nearest the centre first.
6. **The group page while I share (`GL12`).** The box says `אני ועוד 3 על ההר` and `עוד 54 דק׳ שיתוף`, with `פתיחה על ההר` and `עצירה`; in the Members tab, members who share get a small location badge and a place line instead of the flight line. One calm list.
7. **Edges (`GL13`).** A new member joins: the server holds my sharing in that group until I confirm; one sheet `בקבוצה עכשיו גם תמר אברהם` with `להמשיך לשתף` / `עצירה`; until then my chip is gone and the new member does not see me. Time ran out: the chip goes, the pill's line says `השיתוף נעצר. עברה שעה` for four seconds with `עוד שעה`. No permission: a red line in the consent sheet and `פתיחת ההגדרות` in place of the main button. No signal: the chip turns grey and dashed (`מיקום משותף · אין קליטה`), the minutes keep running, members go stale; nothing is sent late. Outside the Gudauri area: nothing is sent, the chip says `מחוץ לגודאורי · לא נשלח`, members stay. I left or was removed: sharing there stops on the server, my row is deleted, the pill's line says it once.
8. **Report and block (`GL14`, `GL15`).** The person card's three dots open the member-actions sheet: `הסתרה הדדית מנועה כהן` (the architect's block: no location both ways, in every group; two taps, `RedConfirm`) and the red `דיווח על נועה כהן`. Report (M-14 section 4): three reasons, then `שליחה במייל` opens the email app to the support address with the member's name, the group and the reason, never a position; `גם הסתרה הדדית` is on by default in the same sheet, so a report also hides the two from each other unless switched off. The person is not told.
9. **Large text, night, screen readers (`GL16`, `GL17`, `GL9`).** Font scale 1.5: the trio becomes a column (`SignTrio`'s own rule), the preview and the group switches move below the fold (the sheet scrolls). Night: the same parts with the night tokens; people keep their colours and the white border. Labels in `GL17` and below.

## Aligned with the architect's verdict (M-14, `docs/ARCHITECTURE.md`)

Stale after the app leaves the foreground ("last seen", gone after 10 minutes), the new-member pause (`paused_by_join`, one confirm sheet), the two-way block in every group, at most 2 hours (`עוד שעה` resets to one hour from now), report by email with name and group only, and anonymous group members may share (question 6). The main product risk, points going stale in pockets, is said on `GL00`.

## Questions for Pini (also on `GL00`)

1. To see others, must I share? **Recommended: yes (reciprocal).**
2. Who switches it on: each person for themselves, or an admin first opens it for the group? **Recommended: each person for themselves; no admin switch.**
3. A member who does not share: by name in the list, or not at all? **Recommended: one quiet line with a count, no names.**
4. On the mountain: the `הקבוצה` chip only while someone shares, and the circles on the main mountain while I share? **Recommended: yes to both; nothing new on the mountain without sharing.**
5. Two groups sharing: a colour per group, or one group on the map at a time? **Recommended: one at a time, chosen in the sheet (`GL9`); each person already has a colour.**
6. May a group member without a registered account (joined by code) share? **Recommended: yes (the architect too); a guest with no group cannot.**

## Accessibility (TalkBack and VoiceOver read the same)

- A member's circle: a button, `app.loc_member_a11y` ("נועה כהן, ליד Kudebi, עכשיו, 1.6 קילומטר ממך"); stale: name, `app.loc_stale`, the time.
- My dot: an image, "אני", not a button (as today).
- The sharing chip: two buttons, `app.loc_chip_a11y` and `app.loc_stop_a11y`; the minutes are announced when it opens, not every minute.
- The group chip, the edge chip (`app.loc_off_screen_a11y` plus the direction), the stack (`app.loc_more_n`, "a tap zooms").
- Consent: the title first; the three signs are text, not buttons; the duration picker is a tab group with "selected"; each group is a switch with on/off.
- Order in the group mode: the head bar, then the list in the sheet by distance, then the map. A screen-reader user does not need the map.
- Red is never the only signal (report has a word and a sign; "no permission" has the warning sign and words).
- Motion: a circle moves to its new place in 300 ms with no trail; reduced motion: a cut with a 150 ms fade. No pulse, no blink.

## Strings (all new, `app.loc_*`; ru and ka for the content check)

Hebrew is gender-neutral by design (`מיקום משותף`, not `משתף`; `האדם הזה לא מוכר לי`). Counts go through plurals on each platform. Place and person names inside an isolate.

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.loc_title` | שיתוף מיקום | Location sharing | Геопозиция | მდებარეობის გაზიარება |
| `app.loc_on_mountain` | {n} על ההר עכשיו | {n} on the mountain now | На горе сейчас: {n} | მთაზე ახლა: {n} |
| `app.loc_who_share` | {names} משתפים מיקום | {names} share their location | {names} делятся геопозицией | {names} აზიარებს მდებარეობას |
| `app.loc_me_and` | אני ועוד {n} על ההר | Me and {n} more on the mountain | Я и ещё {n} на горе | მე და კიდევ {n} მთაზე |
| `app.loc_start` | שיתוף המיקום שלי | Share my location | Поделиться геопозицией | ჩემი მდებარეობის გაზიარება |
| `app.loc_sees_dot` | נקודה ושם | A dot and your name | Точка и имя | წერტილი და სახელი |
| `app.loc_sees_group` | רק מי שמשתף בקבוצה | Only those sharing in the group | Только те, кто делится в группе | მხოლოდ ჯგუფში ვინც აზიარებს |
| `app.loc_sees_stops` | נעצר לבד | Stops by itself | Остановится само | თავისით ჩერდება |
| `app.loc_for` | לכמה זמן | For how long | На сколько | რამდენი ხნით |
| `app.loc_30` | 30 דק׳ | 30 min | 30 мин | 30 წთ |
| `app.loc_60` | שעה | 1 hour | 1 час | 1 სთ |
| `app.loc_120` | שעתיים | 2 hours | 2 часа | 2 სთ |
| `app.loc_with` | עם מי | With whom | С кем | ვისთან |
| `app.loc_go` | להתחיל לשתף | Start sharing | Начать | დაწყება |
| `app.loc_chip` | מיקום משותף · {min} דק׳ | Sharing · {min} min | Делюсь · {min} мин | ვაზიარებ · {min} წთ |
| `app.loc_left_min` | עוד {min} דק׳ שיתוף | {min} min of sharing left | Ещё {min} мин | დარჩა {min} წთ |
| `app.loc_chip_a11y` | שיתוף מיקום, עוד {min} דקות. פתיחה | Sharing location, {min} minutes left. Open | Геопозиция видна, осталось {min} мин. Открыть | მდებარეობა ზიარდება, დარჩა {min} წთ. გახსნა |
| `app.loc_stop` | עצירה | Stop | Остановить | შეჩერება |
| `app.loc_stop_a11y` | עצירת שיתוף המיקום | Stop sharing location | Перестать делиться геопозицией | მდებარეობის გაზიარების შეჩერება |
| `app.loc_shared` | המיקום שלי משותף | My location is shared | Моя геопозиция видна | ჩემი მდებარეობა ზიარდება |
| `app.loc_min_left` | דק׳ נשארו | min left | мин осталось | წთ დარჩა |
| `app.loc_share_back` | משתפים איתך | share with you | делятся с вами | გიზიარებენ |
| `app.loc_extend` | עוד שעה | One more hour | Ещё час | კიდევ ერთი საათი |
| `app.loc_group_chip` | הקבוצה · {n} | Group · {n} | Группа · {n} | ჯგუფი · {n} |
| `app.loc_mode_title` | הקבוצה על ההר | The group on the mountain | Группа на горе | ჯგუფი მთაზე |
| `app.loc_mode_bar` | {group} · עוד {min} דק׳ שיתוף | {group} · sharing, {min} min left | {group} · ещё {min} мин | {group} · დარჩა {min} წთ |
| `app.loc_near` | ליד {place} | Near {place} | У {place} | {place}-თან |
| `app.loc_in` | ב-{place} | In {place} | В {place} | {place}-ში |
| `app.loc_now` | עכשיו | now | сейчас | ახლა |
| `app.loc_ago_s` | לפני {n} שנ׳ | {n} s ago | {n} с назад | {n} წმ-ის წინ |
| `app.loc_ago_m` | לפני {n} דק׳ | {n} min ago | {n} мин назад | {n} წთ-ის წინ |
| `app.loc_stale` | המיקום לא התעדכן | Location not updated | Геопозиция не обновлялась | მდებარეობა არ განახლებულა |
| `app.loc_quiet` | עוד {n} בקבוצה לא משתפים | {n} more in the group are not sharing | Ещё {n} в группе не делятся | ჯგუფში კიდევ {n} არ აზიარებს |
| `app.loc_from_you` | ממך | from you | от вас | თქვენგან |
| `app.loc_updated` | עודכן | updated | обновлено | განახლდა |
| `app.loc_both` | שנינו על המפה | Both of us | Мы оба на карте | ორივე რუკაზე |
| `app.loc_meet_here` | מפגש כאן | Meet here | Встреча здесь | შეხვედრა აქ |
| `app.loc_more_n` | {name} ועוד {n} | {name} and {n} more | {name} и ещё {n} | {name} და კიდევ {n} |
| `app.loc_member_a11y` | {name}, {where}, {ago}, {dist} ממך | {name}, {where}, {ago}, {dist} from you | {name}, {where}, {ago}, {dist} от вас | {name}, {where}, {ago}, {dist} თქვენგან |
| `app.loc_off_screen_a11y` | {name}, מחוץ למסך | {name}, off screen | {name}, за краем экрана | {name}, ეკრანს მიღმა |
| `app.loc_joined` | בקבוצה עכשיו גם {name} | {name} is in the group now | {name} теперь в группе | {name} ახლა ჯგუფშია |
| `app.loc_joined_sub` | השיתוף ב{group} מחכה. להמשיך לשתף עם כל הקבוצה? | Sharing in {group} is on hold. Keep sharing with the whole group? | Показ в «{group}» на паузе. Продолжить для всей группы? | {group}-ში გაზიარება შეჩერებულია. გავაგრძელოთ მთელ ჯგუფთან? |
| `app.loc_keep` | להמשיך לשתף | Keep sharing | Продолжить | გაგრძელება |
| `app.loc_ended` | השיתוף נעצר. עברה שעה | Sharing stopped. The hour is up | Показ остановлен: час прошёл | გაზიარება შეჩერდა. საათი გავიდა |
| `app.loc_no_perm` | אין הרשאת מיקום. אפשר להפעיל בהגדרות, רק בזמן השימוש. | No location permission. Turn it on in settings, while using the app only. | Нет доступа к геопозиции. Включите в настройках, только при использовании. | მდებარეობაზე წვდომა არ არის. ჩართეთ პარამეტრებში, მხოლოდ გამოყენებისას. |
| `app.loc_offline` | מיקום משותף · אין קליטה | Sharing · no signal | Делюсь · нет сети | ვაზიარებ · კავშირი არ არის |
| `app.loc_outside` | מחוץ לגודאורי · לא נשלח | Outside Gudauri · not sent | Вне Гудаури · не отправлено | გუდაურის გარეთ · არ იგზავნება |
| `app.loc_left_group` | יצאת מ{group}. השיתוף בה נעצר | You left {group}. Sharing there stopped | Вы вышли из «{group}». Показ остановлен | თქვენ დატოვეთ {group}. გაზიარება შეჩერდა |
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
| `app.loc_menu_sub` | {n} משתפים מיקום עכשיו | {n} sharing location now | Делятся геопозицией: {n} | მდებარეობას აზიარებს: {n} |

## For the architect (design-side needs; the verdict is Task 2)

1. What a client receives per member: the display name, the rounded point, `updated_at`, the group. Everything else on screen is computed on the phone: the place line (nearest station from `site/data/places.json`), the distance from me, stale (60 s) and gone (10 min). No heading, speed or history, as in M-9 section 3.
2. The "who sees whom" fixture must cover the design's states: reciprocal visibility; a non-sharing member counted but not named; my sharing held per group after a member joins until I confirm; a hidden pair (both ways, every group); a reported pair (stops at once); left or removed.
3. The people-marks rule (stack, count, names, me on top, slide aside, stale and gone) wants one shared fixture like `tools/fixtures/food-clusters.json`, so both apps place marks the same way.
4. The mountain's chip row now holds up to three chips (sharing, cameras, group): one owner for its layout, as asked for the cameras chip in the `svc` handoff.
5. `מפגש כאן` reuses the existing meetup creation at the member's nearest station; no new meetup data.
6. The consent sheet's preview crops the picture already in memory (no second 3D pass).

## Not done, honestly

- No iPhone screenshot was compared (the boards follow the Android code; the iPhone app follows the same design). Not held on a phone.
- The real screenshots carry the QA tester line, blurred out; the blur shows as a soft band at the top of `GL1`, `GL12` and the `GL19` real shots.
- The person card's "near" line and the distances are mock; the real lines come from `places.json` on the phone.
- The system location prompt is the system's own and is not drawn.
- ru and ka are not read by a speaker; the Hebrew is not yet read by the content session.
- Frame cost of up to ~6 animated circles on the live model is not measured.
