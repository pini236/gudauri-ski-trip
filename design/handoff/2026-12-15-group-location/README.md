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
4. **Pause (`GL3`).** One tap on the pill's end: the pill turns outlined, `שיתוף המיקום נעצר` with `המשך`; nothing is sent, and the others leave my map too (reciprocity).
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

## Round 2 (17.12.2026): the consent card, one card for one group or many

Canvas page `grp` (renamed "מיקום חי בקבוצה · כרטיס ההסכמה, סבב 2 (17.12)", **canvas version 35**), new boards `GL20` to `GL36` at the top of the page; round 1 (`GL00` to `GL19`) is kept below, unchanged, with `GL4` titled as the old card. Source: `design/redesign/tools/gl2_boards.py` (`boards <live canvas.json>`; `preview <dir> <live canvas.json>` writes plain pages for a local screenshot; it imports `gl_boards.py`). Comparison picture `design/redesign/assets/gl2/compare2.jpg` (Pini's screenshot with the tester line blurred, uploaded as a canvas asset). Brief: `docs/handoff/2026-12-17-group-location-card-2/BRIEF.md`. Architect: the 17.12 row "one consent card for several groups" in `docs/ARCHITECTURE.md` (go for A and B, five conditions). **Design only; nothing is built until Pini approves the canvas (rule 7). The new card wording goes to Pini (it is new text, though it keeps the meaning of the six policy sentences).**

### What Pini saw and what was wrong

Android 0.1.1480, four groups: four cards in a row (the mountain's `cardFor` returns the first due group, the card closes, the next one is due). The card did not say what happens: three icon words (`רק חברי הקבוצה`, `השם והמיקום שלך`, `רק כשהאפליקציה פתוחה בגודאורי`) and `עד 16 ינו׳ · עצירה בנגיעה אחת`. **A bug in his screenshot:** the preview box showed a `?` circle and no name, because `live.myMember(g.id)` found no member row for him when the card opened (Android draws `Av(null, null)`). The new card takes my name and colour from the signed-in account, not from the member list.

### The chosen structure: B (recommended), A drawn for comparison

- **One group (`GL21`):** one card. Title `לשתף מיקום עם הקבוצה?`, a small drawn picture (my circle and first name on a piece of mountain), four plain lines, the group in one row with its members small, `לשתף מיקום`, and `לא עכשיו` as a full button of the same size.
- **Several groups, B (`GL22`, `GL23`):** ONE card. Title `לשתף מיקום עם הקבוצות?`, the same picture and lines (plural), a header `הקבוצות שלך`, every due group in a row (name, up to five member circles and a `+N` circle, the first names that fit and `ועוד N`), each row with `להוציא` at its end. The button names the count: `לשתף עם 4 קבוצות`; taking a group out makes its row faint with `לא ישותף` and `להחזיר`, and the button says `לשתף עם 3 קבוצות`. With every group out the button is dead (half see-through) and reads `לשתף מיקום`. `לא עכשיו` is always live.
- **A (`GL24`, not recommended):** the same rows with an empty round check each, nothing chosen, the button dead with `בחירת קבוצות` until a group is chosen, then `לשתף עם N קבוצות`. Five taps for four groups; it reads like a form.
- **Why B:** one tap for the usual case, every group named on the card before the press, taking one out is one tap on that row (architect conditions 1 and 2). It is not a pre-checked box: the card has no boxes, the button names what it covers.
- **Members on the card:** the same circles (`Av`) and names the group page shows; never who is sharing now, never a place (architect). The row stops at five circles and a count; the names line shows as many first names as fit (Hebrew three, the others two at this width), then `ועוד N`.

### The text (Hebrew; all four languages in `GL35` and below)

Four lines with small icons (eye, phone, clock, pause), replacing the three signs and the date line:
1. `חברי הקבוצה שמשתפים גם הם יראו אותך במפה, עם השם שלך.` (plural card: `חברי הקבוצות ...`) = policy sentences 1 and 3.
2. `רק כשהאפליקציה פתוחה, ורק בגודאורי.` = sentence 2.
3. `עד 16 בינו׳, יום אחרי הטיול. אחר כך זה נסגר לבד.` (groups ending on different days: `עד יום אחרי הטיול של כל קבוצה. אחר כך זה נסגר לבד.`) = sentence 4.
4. `אפשר לעצור בכל רגע, בלחיצה על הפס במפה.` = sentence 5.
Gender-neutral (`אותך`, infinitives). The picture does part of the explaining (what the others see: my circle and name), so there is no extra explanatory line.

### After the press and later (`GL25` to `GL28`)

- **Each group is its own `live_share_consent` call** (no server change). All succeed: the card closes, then the system's location prompt once. **One fails (`GL25`):** the card stays open, the rows say `משותף` (green check) or `לא נשמר` (red sign and word), the main button becomes `לנסות שוב` (only the failed ones), the second `סגירה`. The others stay shared.
- **A group taken out** counts as "not now" for that group (`decline`), so it is not asked again until a new trip or until it is switched on by hand (architect condition 3).
- **A group joined later (`GL26`):** a card for that group only, with one line `המיקום שלך כבר משותף עם 3 קבוצות אחרות`; groups already decided are never re-asked.
- **Changing the choice (`GL27`):** a sheet `שיתוף מיקום`, `משותף עם 2 מתוך 4 קבוצות`, a switch row per group (circles, name, `עד 16 בינו׳` / `לא משותף` / `שיתוף המיקום נעצר`), and `עצירה בכל הקבוצות`. Switch off = pause in that group (`live_share_pause {group_id, paused: true}`); on for a paused group = resume; **on for a group never agreed (or declined, or ended) opens that group's own card** (`GL21`), never a silent consent. Reached from: the group page box (`GL28`, a link `בחירת קבוצות · משותף עם 2 מתוך 4 קבוצות`, only with two groups or more), the group mode sheet (one row at its top, same words), and settings (privacy). The pill's pause end still pauses every group in one tap (unchanged).

### States and rules (`GL29`, `GL33`, `GL34`)

| Case | What the card does |
|---|---|
| One group | `GL21`: no header, no `להוציא`, button `לשתף מיקום` |
| A group with only me | Row says `עוד אין חברים בקבוצה` with my circle; included (a newcomer sees me only after their own yes) |
| A group of 20 or more | Five circles and `+17`; three names and `ועוד 19`; the row never grows |
| Many groups / large text / long languages | The picture shows only when the whole card fits on the screen without scrolling (measured; Russian and Georgian with four groups already drop it, `GL31`, `GL32`). Still too tall: the sheet goes full height and scrolls, the buttons come after the last group (`GL33`), never a floating button over a hidden list |
| Different trip dates | Line 3 says "the day after each group's trip"; each date shows in the `שיתוף מיקום` sheet |
| Guest (joined by code) | Same card, name from the group. Guest with no group: no card |
| Permission denied after the yes | Unchanged from round 1 (`GL13`): pill `אין הרשאת מיקום` with `הגדרות`; the consent stays |
| Outside Gudauri today | The card shows as usual; the pill says `מחוץ לגודאורי · לא נשלח` |
| Next trip | The consent ends the day after the trip; a new card next time, nothing carries over |

### Strings (new and changed `app.loc_*`; ru and ka for the content check)

Plurals through each platform's plurals (he `one`/`two`/`other`, ru `one`/`few`/`many`). Group and person names inside an isolate.

| Key | Status | he | en | ru | ka |
|---|---|---|---|---|---|
| `app.loc_card_title` | unchanged | לשתף מיקום עם הקבוצה? | Share your location with the group? | Показывать группе вашу геопозицию? | გავუზიაროთ მდებარეობა ჯგუფს? |
| `app.loc_card_title_n` | new | לשתף מיקום עם הקבוצות? | Share your location with your groups? | Показывать вашу геопозицию группам? | გავუზიაროთ მდებარეობა თქვენს ჯგუფებს? |
| `app.loc_card_see` | new (replaces `_who`, `_what`) | חברי הקבוצה שמשתפים גם הם יראו אותך במפה, עם השם שלך. | Group members who share too will see you on the map, with your name. | Участники группы, которые тоже делятся, увидят вас на карте с именем. | ჯგუფის წევრები, ვინც ასევე აზიარებს, რუკაზე დაგინახავენ სახელით. |
| `app.loc_card_see_n` | new | חברי הקבוצות שמשתפים גם הם יראו אותך במפה, עם השם שלך. | Members of these groups who share too will see you on the map, with your name. | Участники групп, которые тоже делятся, увидят вас на карте с именем. | ჯგუფების წევრები, ვინც ასევე აზიარებს, რუკაზე დაგინახავენ სახელით. |
| `app.loc_card_open` | new (replaces `_when`) | רק כשהאפליקציה פתוחה, ורק בגודאורי. | Only while the app is open, and only in Gudauri. | Только пока приложение открыто и только в Гудаури. | მხოლოდ როცა აპი ღიაა და მხოლოდ გუდაურში. |
| `app.loc_card_end` | new (replaces `_until`) | עד {date}, יום אחרי הטיול. אחר כך זה נסגר לבד. | Until {date}, the day after the trip. Then it turns off by itself. | До {date}, дня после поездки. Потом выключится само. | {date}-მდე, მოგზაურობის მეორე დღემდე. შემდეგ თავად გამოირთვება. |
| `app.loc_card_end_each` | new | עד יום אחרי הטיול של כל קבוצה. אחר כך זה נסגר לבד. | Until the day after each group's trip. Then it turns off by itself. | До дня после поездки каждой группы. Потом выключится само. | თითოეული ჯგუფის მოგზაურობის მეორე დღემდე. შემდეგ თავად გამოირთვება. |
| `app.loc_card_stop` | new | אפשר לעצור בכל רגע, בלחיצה על הפס במפה. | You can pause any time: tap the bar on the map. | Пауза в любой момент: нажмите на полоску на карте. | პაუზა ნებისმიერ დროს: შეეხეთ ზოლს რუკაზე. |
| `app.loc_card_groups` | new | הקבוצות שלך | Your groups | Ваши группы | თქვენი ჯგუფები |
| `app.loc_card_alone` | new | עוד אין חברים בקבוצה | No one else in the group yet | В группе пока никого нет | ჯგუფში ჯერ სხვა არავინაა |
| `app.loc_card_out` | new | להוציא | Remove | Убрать | ამოღება |
| `app.loc_card_back` | new | להחזיר | Add back | Вернуть | დაბრუნება |
| `app.loc_card_out_line` | new | לא ישותף | Won't be shared | Не будет видна | არ გაზიარდება |
| `app.loc_card_also` | new, plural | one: המיקום שלך כבר משותף עם קבוצה אחת אחרת; other: המיקום שלך כבר משותף עם {n} קבוצות אחרות | Your location is already shared with {n} other group(s) | Ваша геопозиция уже видна ещё {n} группе/группам | თქვენი მდებარეობა უკვე ზიარდება კიდევ {n} ჯგუფთან |
| `app.loc_join` | unchanged | לשתף מיקום | Share location | Показывать геопозицию | მდებარეობის გაზიარება |
| `app.loc_join_n` | new, plural | one: לשתף עם קבוצה אחת; other: לשתף עם {n} קבוצות | Share with {n} group(s) | Показывать {n} группе/группам | გაზიარება {n} ჯგუფთან |
| `app.loc_not_now` | unchanged (now a button) | לא עכשיו | Not now | Не сейчас | ახლა არა |
| `app.loc_more_n` | existing, new use | {name} ועוד {n} | {name} and {n} more | {name} и ещё {n} | {name} და კიდევ {n} |
| `app.loc_saved` | new | משותף | Shared | Видна | ზიარდება |
| `app.loc_failed` | new | לא נשמר | Not saved | Не сохранено | ვერ შეინახა |
| `app.retry` | existing | לנסות שוב | Try again | Повторить | ხელახლა ცდა |
| `app.loc_done` | new | סגירה | Close | Закрыть | დახურვა |
| `app.loc_sheet_title` | new | שיתוף מיקום | Location sharing | Показ геопозиции | მდებარეობის გაზიარება |
| `app.loc_sheet_sub` | new, plural | משותף עם {n} מתוך {m} קבוצות | Shared with {n} of {m} groups | Видна {n} из {m} групп | ზიარდება {n} ჯგუფთან {m}-დან |
| `app.loc_not_shared` | new | לא משותף | Not shared | Не видна | არ ზიარდება |
| `app.loc_paused`, `app.loc_until` | existing | | | | |
| `app.loc_pause_all` | new | עצירה בכל הקבוצות | Pause in all groups | Пауза во всех группах | პაუზა ყველა ჯგუფში |
| `app.loc_choose_groups` | new | בחירת קבוצות | Choose groups | Выбрать группы | ჯგუფების არჩევა |
| `app.loc_card_row_a11y` | new | {group}, {members}. ייכלל בשיתוף | {group}, {members}. Included | {group}, {members}. Включена | {group}, {members}. ჩართულია |
| `app.loc_card_row_out_a11y` | new | {group}, לא ישותף | {group}, won't be shared | {group}, не будет видна | {group}, არ გაზიარდება |
| `app.loc_card_out_a11y` | new | להוציא את {group} מהשיתוף | Remove {group} from sharing | Убрать «{group}» из показа | {group}-ის ამოღება გაზიარებიდან |
| `app.loc_card_who`, `_what`, `_when`, `_until` | removed once both apps move | | | | |

Fit, with the app fonts (Heebo for he and en, Roboto for ru, Noto Sans Georgian for ka) at the card's width (354, text column 322), as drawn in the browser: the buttons are one line in all four; the four lines wrap to at most two lines each; the group name is one line; the names line is one line and in ka the longest row (`Work crew`, eight members) is cut with an ellipsis (the screen reader reads the whole row label). Hebrew and English were also measured with the app's own `heebo.ttf` (Hebrew button `לשתף עם 4 קבוצות` 133 px of 322). Drawn in `GL30` (en), `GL31` (ru), `GL32` (ka). The ru and ka boards keep the real Hebrew mountain screenshot behind the sheet.

### Accessibility

The title is read first, then the four lines, then the header and each row as one element (`app.loc_card_row_a11y`, or `_row_out_a11y` when taken out) with `להוציא` / `להחזיר` as its own button (`app.loc_card_out_a11y`); the circles are hidden from the reader (the names are in the row text). The main button's label already says the count. In the failure state each row's result word is part of its label. Red is never alone (a sign and a word).

### What changes in code (both apps; the Android builder owns the shared strings and fixture)

**Android** (`redesign/LivePeople.kt` `LiveShareCard`, `redesign/LiveMountain.kt` the card slot, `live/LiveShare.kt`):
1. `LiveShare.cardFor` (first due group) becomes `cardGroups(s, now): List<Group>`: every due group by the same rule as today; the mountain shows ONE `LiveShareCard(groups)` when the list is not empty. `liveCardDone` and `LiveAsk.card` take a list (the box and the `GL27` sheet open it with one group).
2. `LiveShareCard(groups)`: local `out: Set<String>`; the picture is a drawn `Canvas` (no image, no 3D), my circle and name from the account (fixes the `?`); the four lines replace `SignTrio` and the `Small` date line; rows in a `PBox`; `AccButton` with `app.loc_join` (one group) or `app.loc_join_n` (count of the included), disabled when none; `SecondaryButton` for `app.loc_not_now` (replaces `TextLink`).
3. The press: `consent(id)` per included group, each its own call and result; `decline(id)` for each taken-out group; all ok: close, then the permission prompt once; any failed: the `GL25` state, `app.retry` sends only the failed ids. "Not now": `decline` for every listed group.
4. Fit rule: show the picture only when the measured content fits the screen minus the top inset; the sheet already scrolls (`PSheet` has `verticalScroll`), and the buttons stay inside the scrolled column after the rows.
5. The `שיתוף מיקום` sheet (`GL27`) with `SwitchRow`s: off `pause(id, true)`, on for a paused group `pause(id, false)`, on otherwise opens the card for that group; `pauseAll(true)` for the bottom button. Entries: the group box link (`GL28`, two groups or more), the top row of the group mode sheet, the settings privacy section.
6. Measurement: one `loc_share_start` per press with `groups_count` = the groups that took (today one per consent call); no new event, no location or group id (the `docs/GROWTH.md` row stays as is).
7. Shared fixture: add cases to `tools/fixtures/live-share.json` for the card list (four due groups give one card; a declined or taken-out group is not listed again until a new trip; a group joined later gives a card with that group only; a consent that ended lists the group again).

**iPhone** (`Gudi/LiveLoc/LiveCard.swift`, `LiveLoc.swift` `cardDue`, the group sheet box): the same seven points; `LiveCard(groupIds:)`; `cardDue(_:)` becomes a list; the new sheet in `Gudi/LiveLoc/`; strings from the Android shared commit.

**Server:** no change (architect). **Policy:** no change in meaning; the card text is new and goes to Pini.

### Questions for Pini (also on `GL20`)

1. Several groups: one button with `להוציא` beside each group (B, `GL22`), or choose each group and then press (A, `GL24`)? **Recommended: B.**
2. Changing later: one `שיתוף מיקום` sheet with a switch per group (`GL27`), or only the per-group stop in each group page as today? **Recommended: the sheet.**
3. A group's row: circles and first names, or circles and a count only? **Recommended: circles and names.**

### Not done, honestly

- Drawn from the Android code and Pini's Android screenshot; the iPhone card was not compared on a device. Not held on a phone.
- The mountain behind the sheet is the 15.12 screenshot used by round 1 (the top pill reads `7 ימים לפתיחה`; Pini's reads 3).
- ru and ka not read by a speaker; the Hebrew lines are new and wait for Pini's read.
- Russian was checked only in the browser rendering with Roboto from Google Fonts; the Android font files for Cyrillic are the system's and are not in this container.

## Round 3 (17.12.2026): every text says "location"; the card as Pini chose (A, every group checked)

Canvas page `grp` (renamed "מיקום חי בקבוצה · סבב 3: הכל אומר ״מיקום״ (17.12)", **canvas version 38**). Source: `design/redesign/tools/gl3_boards.py` (`boards <live canvas.json>`; `preview <dir> <live canvas.json>`), which now writes every GL board and the page layout; the wording was changed in place in `gl_boards.py` (round 1) and `gl2_boards.py` (round 2), so the page has one vocabulary. Brief: `docs/handoff/2026-12-17-group-location-card-3/BRIEF.md`. **Design only; nothing is built until Pini approves the canvas (rule 7).**

**Pini approved version 38 (17.12) with every answer as recommended (entry C, the new wording, one sharing sheet), with one change: paused reads `שיתוף המיקום נעצר`, not `עצור` (canvas version 40, branch `claude/group-location-design-3b`).**

### What Pini said and what changed

Pini left eight comments on page `grp` (17.12, 06:45 to 06:54); the thread under all of them: the text does not say it is about sharing a **location**. Round 1 boards still carried the old wording although the shipped strings were reworded on 16.12.

- **One vocabulary built on `מיקום`**: `המיקום שלך משותף` (the pill, the group page box), `שיתוף המיקום נעצר`, `לשתף מיקום`, `מיקום חברי הקבוצה` (the group on the map), `X חברים משתפים מיקום` (counts). Every board on the page uses it, rounds 1 and 2 included. Old vs new on `GL37`; every string in four languages on `GL41` (the single table).
- **Removed boards** (no longer true): `GL4` and `GL16` (the old card and its large-text version; the round 2 card replaces them, `GL13` "next trip" now shows it), `GL18` and `GL35` (the two old string tables, replaced by `GL41`).
- **`GL6` new member:** the notice moved off the pill to one line under it (`המיקום שלך משותף גם עם תמר אברהם`, the newcomer's circle at its start, once): the pill keeps saying what it always says, and Russian and Georgian wrap to two lines instead of being cut.
- **`GL12` role label:** the shipped tag is a 20 dp bordered box at the row end whose text is not centred in it (`LivePeople.kt` `Members`, `Modifier.height(20.dp).border(...)` around a `Text`), so the word sits high; beside the round "on the map" badge it reads as two buttons. Now: a 22 dp pill without a border, right after the name on the name's line, text centred; the name ellipsizes, the tag never; the "on the map" sign becomes a pin at the start of the place line. Russian and Georgian use the short key that already exists, `group.admin` (`Админ`, `ადმინი`), not `app.g_role_admin` (`Администратор`, `ადმინისტრატორი`, which breaks the row). Plain members get no tag. Measured on `GL40` with the app's fonts.
- **`GL28` entry to the members on the map:** Pini's comment is on the button `פתיחה על ההר` ("open on the mountain"; his own ideas `מיקום חברי הקבוצה`, `צפייה במיקום חברי הקבוצה`, "maybe something visual"). The brief read it as the link line; both are redone. Three options: **C (recommended, `GL28`, `GL12`)** a small drawn map (104 dp, the members who share as their circles, my blue dot, a label `לראות את החברים במפה` with a chevron; the whole tile is the button); **A (`GL38`)** a text button `מיקום חברי הקבוצה`; **B (`GL39`)** a row with the faces `נועה, איתי ודנה במפה`. The link line is now `המיקום שלך משותף עם 2 מתוך 4 קבוצות · שינוי` (opens `GL27`).
- **`GL22` to `GL24`, the card, as Pini chose:** A, a round check per group, **all checked when the card opens**; the button names the count and updates (`לשתף מיקום עם 4 קבוצות`, then 3); one tap on a row unchecks it (the row goes faint); with none checked the button is dead and reads `לשתף מיקום`; `לא עכשיו` always live. B (`להוציא`) is gone. `GL20` (round 2 summary) records his answer; its open questions moved to `GL37`.

### Architect: pre-checked rows allowed, with conditions (17.12, `docs/ARCHITECTURE.md`)

It is not the banned pre-ticked box because the consent is the press of a button whose only purpose is sharing and whose label states the scope; the checks only set the scope. Conditions, all drawn: **(1)** the button names the action and the count (`לשתף מיקום עם 4 קבוצות`), follows the checks, dead at zero; **(2)** the card asks nothing else (never with joining, signing in or another yes); **(3)** nothing is sent and no consent row is written before the press, then one `live_share_consent` per still-checked group; **(4)** the whole row is the 44 dp target and a screen reader says "included, tap to leave out" per group (`app.loc_card_row_a11y`, `_row_out_a11y`); **(5)** "not now" is a full button of equal weight and **records nothing**; the 17.12 conditions still apply (every group named before the press, no fold or hidden scroll: the large-text card scrolls with the buttons after the last group, `GL33`; later groups get their own card; partial failure shown). Not allowed: a group already declined shown checked on a later card.

### Strings (change table; the Android builder owns `i18n/strings.json`, this designer does not edit it)

Plurals through each platform (he `one`/`two`/`other`, ru `one`/`few`/`many`). Hebrew gender-neutral (`שלך`, infinitives, `חברים` in the plural as `6 חברים` in the group head). Names inside an isolate. **ru and ka are not read by a speaker yet.** Where a long language does not fit: the group name ellipsizes, the words about the location never; the new-member line wraps to two lines. For the pill, ru and ka keep today's shipped text (it already says geolocation and is shorter).

| Key | Status | Boards | Was (he) | he | en | ru | ka |
|---|---|---|---|---|---|---|---|
| `app.loc_pill` | changed | GL5, GL7 | מיקום משותף עם {group} (בלוח: משותף עם גודאורי 2027) | המיקום שלך משותף עם {group} | Your location is shared with {group} | Геопозиция видна группе «{group}» (unchanged) | მდებარეობა ზიარდება: {group} (unchanged) |
| `app.loc_pill_n` | changed | GL9, GL27 | מיקום משותף עם {n} קבוצות | המיקום שלך משותף עם {n} קבוצות | Your location is shared with {n} groups | Геопозиция видна группам: {n} (unchanged) | მდებარეობა ზიარდება {n} ჯგუფთან (unchanged) |
| `app.loc_paused` | changed | GL3, GL27 | השיתוף עצור | שיתוף המיקום נעצר | Location sharing paused | Показ геопозиции на паузе | მდებარეობის გაზიარება შეჩერებულია |
| `app.loc_joined` | changed; now a line under the pill, up to two lines | GL6 | בקבוצה עכשיו גם {name} | המיקום שלך משותף גם עם {name} | Your location is now also shared with {name} | Ваша геопозиция видна и новому участнику: {name} | თქვენი მდებარეობა ახალ წევრსაც უზიარდება: {name} |
| `app.loc_on_mountain` | changed, plural | GL1 | {n} על ההר עכשיו | one: חבר אחד משתף מיקום עכשיו · other: {n} חברים משתפים מיקום עכשיו | {n} sharing their location now | Сейчас делятся геопозицией: {n} | ახლა მდებარეობას აზიარებს: {n} |
| `app.loc_menu_sub` | changed, plural | GL2 | {n} על ההר עכשיו | one: חבר אחד משתף מיקום · other: {n} חברים משתפים מיקום | {n} sharing location | Делятся геопозицией: {n} | მდებარეობა ჩანს: {n} |
| `app.loc_box_on` | new (replaces app.loc_me_and) | GL12, GL28 | אני ועוד {n} על ההר | המיקום שלך משותף עם הקבוצה | Your location is shared with the group | Ваша геопозиция видна группе | თქვენი მდებარეობა ჯგუფს უზიარდება |
| `app.loc_box_sub` | new, plural | GL12, GL28 | עד {date} | עד {date} · {n} חברים משתפים גם (one: חבר אחד משתף גם) | Until {date} · {n} more sharing | До {date} · делятся ещё: {n} | {date}-მდე · კიდევ აზიარებს: {n} |
| `app.loc_open_mountain` | changed (the label of the small map, C) | GL12, GL28 | פתיחה על ההר | לראות את החברים במפה | See the group on the map | Группа на карте | ჯგუფი რუკაზე |
| `app.loc_pause` | changed | GL12, GL28 | עצירה | עצירת שיתוף המיקום | Pause location sharing | Остановить показ геопозиции | მდებარეობის გაზიარების შეჩერება |
| `app.loc_pill_a11y` | changed | GL17 | {text}. פתיחת הקבוצה על ההר | {text}. לראות את החברים במפה | {text}. See the group on the map | {text}. Показать группу на карте | {text}. ჯგუფის ნახვა რუკაზე |
| `app.loc_mode_bar` | changed | GL7 to GL10 | {group} · {n} על ההר | {group} · {n} משתפים מיקום | {group} · {n} sharing location | {group} · делятся геопозицией: {n} | {group} · მდებარეობას აზიარებს: {n} |
| `app.loc_mode_title` | new (the board said הקבוצה על ההר) | GL7, GL9 | הקבוצה על ההר | מיקום חברי הקבוצה | Where the group is | Где группа | სად არის ჯგუფი |
| `app.loc_offline` | changed | GL13 | מיקום משותף · אין קליטה | אין קליטה · המיקום לא מתעדכן | No signal · location not updating | Нет сети · геопозиция не обновляется | უკავშიროდ · მდებარეობა არ ახლდება |
| `app.loc_outside` | changed | GL13 | מחוץ לגודאורי · לא נשלח | מחוץ לגודאורי · המיקום לא נשלח | Outside Gudauri · location not sent | Вне Гудаури · геопозиция не отправляется | გუდაურის გარეთ · არ იგზავნება (unchanged) |
| `app.loc_hide` | changed | GL14 | הסתרה הדדית מ{name} | הסתרת מיקום הדדית עם {name} | Hide locations from each other: {name} | Скрыть геопозиции друг от друга: {name} | მდებარეობების ურთიერთ დამალვა: {name} |
| `app.loc_hide_sub` | changed | GL14, GL15 | בלי מיקום, לשני הכיוונים, בכל הקבוצות | המיקום לא יוצג לאף צד, בכל הקבוצות | Neither of you sees the other's location, in any group | Никто из вас не увидит геопозицию другого ни в одной группе | ვერცერთი ვერ დაინახავს მეორის მდებარეობას, არცერთ ჯგუფში |
| `app.loc_report_hide` | changed | GL15 | גם הסתרה הדדית | גם הסתרת מיקום הדדית | Also hide locations from each other | Также скрыть геопозиции друг от друга | ასევე მდებარეობების ურთიერთ დამალვა |
| `app.loc_card_stop` | changed (round 2, not shipped) | GL21 to GL33 | אפשר לעצור בכל רגע, בלחיצה על הפס במפה. | אפשר לעצור את שיתוף המיקום בכל רגע, בלחיצה על הפס במפה. | You can pause location sharing any time: tap the bar on the map. | Показ геопозиции можно остановить в любой момент: нажмите на полоску на карте. | მდებარეობის გაზიარება ნებისმიერ დროს შეჩერდება: შეეხეთ ზოლს რუკაზე. |
| `app.loc_join_n` | changed (round 2, not shipped), plural | GL22, GL23 | לשתף עם {n} קבוצות | לשתף מיקום עם {n} קבוצות (one: לשתף מיקום עם קבוצה אחת) | Share location with {n} groups | Показывать геопозицию {n} группам | მდებარეობის გაზიარება {n} ჯგუფთან |
| `app.loc_sheet_sub` | changed (round 2, not shipped), plural | GL27, GL28 | משותף עם {n} מתוך {m} קבוצות | המיקום שלך משותף עם {n} מתוך {m} קבוצות | Your location is shared with {n} of {m} groups | Ваша геопозиция видна {n} из {m} групп | თქვენი მდებარეობა ზიარდება {n} ჯგუფთან {m}-დან |
| `app.loc_change` | new (replaces app.loc_choose_groups) | GL28 | בחירת קבוצות | שינוי | Change | Изменить | შეცვლა |
| `app.loc_card_row_a11y` | changed (round 2; architect 17.12 condition 4) | GL22 | {group}, {members}. ייכלל בשיתוף | {group}, {members}. כלולה בשיתוף. נגיעה מוציאה | {group}, {members}. Included. Tap to leave out | {group}, {members}. Включена. Нажмите, чтобы убрать | {group}, {members}. ჩართულია. შეეხეთ ამოსაღებად |
| `app.loc_card_row_out_a11y` | changed (round 2; architect 17.12 condition 4) | GL23 | {group}, לא ישותף | {group}, {members}. לא כלולה. נגיעה מחזירה | {group}, {members}. Not included. Tap to add back | {group}, {members}. Не включена. Нажмите, чтобы вернуть | {group}, {members}. არ არის ჩართული. შეეხეთ დასაბრუნებლად |
| `group.admin (role tag)` | reused, short key | GL12, GL40 | app.g_role_admin: מנהל (ru Администратор, ka ადმინისტრატორი) | מנהל | Admin | Админ | ადმინი |

New in round 2 and unchanged in round 3 (not shipped yet):

| Key | he | en | ru | ka |
|---|---|---|---|---|
| `app.loc_card_title_n` | לשתף מיקום עם הקבוצות? | Share your location with your groups? | Показывать вашу геопозицию группам? | გავუზიაროთ მდებარეობა თქვენს ჯგუფებს? |
| `app.loc_card_see` | חברי הקבוצה שמשתפים גם הם יראו אותך במפה, עם השם שלך. | Group members who share too will see you on the map, with your name. | Участники группы, которые тоже делятся, увидят вас на карте с именем. | ჯგუფის წევრები, ვინც ასევე აზიარებს, რუკაზე დაგინახავენ სახელით. |
| `app.loc_card_see_n` | חברי הקבוצות שמשתפים גם הם יראו אותך במפה, עם השם שלך. | Members of these groups who share too will see you on the map, with your name. | Участники групп, которые тоже делятся, увидят вас на карте с именем. | ჯგუფების წევრები, ვინც ასევე აზიარებს, რუკაზე დაგინახავენ სახელით. |
| `app.loc_card_open` | רק כשהאפליקציה פתוחה, ורק בגודאורי. | Only while the app is open, and only in Gudauri. | Только пока приложение открыто и только в Гудаури. | მხოლოდ როცა აპი ღიაა და მხოლოდ გუდაურში. |
| `app.loc_card_end` | עד {date}, יום אחרי הטיול. אחר כך זה נסגר לבד. | Until {date}, the day after the trip. Then it turns off by itself. | До {date}, дня после поездки. Потом выключится само. | {date}-მდე, მოგზაურობის მეორე დღემდე. შემდეგ თავად გამოირთვება. |
| `app.loc_card_end_each` | עד יום אחרי הטיול של כל קבוצה. אחר כך זה נסגר לבד. | Until the day after each group's trip. Then it turns off by itself. | До дня после поездки каждой группы. Потом выключится само. | თითოეული ჯგუფის მოგზაურობის მეორე დღემდე. შემდეგ თავად გამოირთვება. |
| `app.loc_card_groups` | הקבוצות שלך | Your groups | Ваши группы | თქვენი ჯგუფები |
| `app.loc_card_alone` | עוד אין חברים בקבוצה | No one else in the group yet | В группе пока никого нет | ჯგუფში ჯერ სხვა არავინაა |
| `app.loc_card_also` | המיקום שלך כבר משותף עם {n} קבוצות אחרות | Your location is already shared with {n} other groups | Ваша геопозиция уже видна ещё {n} группам | თქვენი მდებარეობა უკვე ზიარდება კიდევ {n} ჯგუფთან |
| `app.loc_saved` | משותף | Shared | Видна | ზიარდება |
| `app.loc_failed` | לא נשמר | Not saved | Не сохранено | ვერ შეინახა |
| `app.loc_done` | סגירה | Close | Закрыть | დახურვა |
| `app.loc_sheet_title` | שיתוף מיקום | Location sharing | Показ геопозиции | მდებარეობის გაზიარება |
| `app.loc_not_shared` | לא משותף | Not shared | Не видна | არ ზიარდება |
| `app.loc_pause_all` | עצירה בכל הקבוצות | Pause in all groups | Пауза во всех группах | პაუზა ყველა ჯგუფში |

Leaving (once both apps move):
- `app.loc_me_and` (replaced by app.loc_box_on)
- `app.loc_choose_groups` (replaced by app.loc_change)
- `app.loc_card_out, app.loc_card_back, app.loc_card_out_line, app.loc_card_out_a11y` (B, round 2; A has checks)
- `app.loc_card_who, _what, _when, _until` (round 2, once both apps move)

Every other `app.loc_*` string stays as shipped (they already say location or say nothing about it); the full list with all four languages is on `GL41`.

Fit (measured with PIL on the app's fonts: `heebo.ttf` for he and en, `noto_sans_georgian.ttf`, and `plex_sans.ttf` standing in for the system Roboto for ru): pill text budget about 290 px at 13 bold: he `המיקום שלך משותף עם גודאורי 2027` 211, en 244, ru 304 and ka 321 with the group name (the name ellipsizes; ru and ka keep their shorter shipped text); `שיתוף המיקום נעצר` 107 (ka 267); menu tile line 156 px at 12.5: he `3 חברים משתפים מיקום` 125, ru 141, ka `მდებარეობა ჩანს: 3` 128; card button at 16 bold in 322: he 179, ru 276, ka 310; the box title at 15.5 bold wraps to two lines in ka (326 of about 282); role tag: he `מנהל` 26 + 16 padding, ru `Админ` 38, ka `ადმინი` 46 (the long words 89 and 114).

### What changes in code (both apps; nothing is built until Pini approves)

**Android** (the builder owns the shared strings, `docs/PARITY.md` rows and fixtures):
1. Strings: the table above (and the `GONE` keys removed once both apps move).
2. `LiveShareCard(groups)` (round 2 point 2): rows get a round check (24 dp mark, 44 dp target, the whole row toggles, `Role.Checkbox`), local `checked: Set<String>` starting with every listed group; the main button `app.loc_join_n` with the checked count, disabled at zero; the press sends `consent(id)` for each checked group and `decline(id)` for each unchecked one; **"not now" records nothing on the server** (architect 17.12 condition 5; this replaces round 2 point 3's decline-all): the app keeps a local mark so the card does not come back during that trip, and the group page box and the `GL27` sheet still offer it. A group declined at a press is never shown checked on a later card. Row semantics: `Role.Checkbox`, label `app.loc_card_row_a11y` / `_row_out_a11y`.
3. The pill (`LiveShelf` chip): `app.loc_pill` / `_n`, paused `app.loc_paused`; the new-member notice is no longer the pill's text but a line under it (the top pill's transient line pattern, `ztoast` on the board), with the newcomer's `Av`, `app.loc_joined`, up to two lines, once.
4. Group sheet box (`LivePeople.kt` around line 1867): title `app.loc_box_on`, sub `app.loc_box_sub`; the entry per Pini's pick (C: a small drawn map, a `Canvas` with the members' `Av` at their positions projected onto a fixed crop, no 3D pass; A: `AccButton` with `app.loc_open_mountain`; B: a row of faces); `SecondaryButton(app.loc_pause)` full width; with two groups or more one line `app.loc_sheet_sub` + `app.loc_change` opening the `GL27` sheet.
5. `Members` rows: the role tag moves into the title line after the name (`Row` with the name `Text(maxLines = 1, overflow = Ellipsis, Modifier.weight(1f, fill = false))` then the tag, 22 dp, `contentAlignment = Center`, no border, `k.line` background), text from `group.admin`; the "on the map" sub line gets a 14 dp pin at its start.
6. Menu tile line `app.loc_menu_sub` (plural); group mode bar `app.loc_mode_bar`, sheet title `app.loc_mode_title`; edges `app.loc_offline`, `app.loc_outside`; block and report `app.loc_hide`, `_hide_sub`, `_report_hide`.
7. QA scenes for `GL12`/`GL28` (the box), `GL6` (the notice), `GL22` to `GL24` (the checks), and one in ru for the role tag.

**iPhone:** the same seven points in `Gudi/LiveLoc/` and the group sheet; strings from the Android shared commit; the role tag from `group.admin`.

**Server:** no change. **Policy:** no change in meaning (the six sentences); the visible Hebrew is new and goes to Pini.

### Questions for Pini (also on `GL37`, in Hebrew)

1. The way from the group page to the members on the map: the small map (C), a text button `מיקום חברי הקבוצה` (A), or the members' faces (B)? **Recommended: C.**
2. The new wording (table on `GL37`): approve? **Recommended: yes.**
3. Changing later: one `שיתוף מיקום` sheet with a switch per group (`GL27`), opened from the line `המיקום שלך משותף עם 2 מתוך 4 קבוצות · שינוי`? (round 2 question 2, still open) **Recommended: yes.**

### Not done, honestly

- Drawn from the Android code and the round 1 and 2 boards; nothing held on a phone or compared on an iPhone.
- The small map (C) is drawn with mock places; a real one needs the members' positions projected onto a fixed crop (a builder decision, no 3D pass).
- ru and ka not read by a speaker; ru widths measured with IBM Plex Sans in place of the system Roboto; the browser previews here had no web fonts, so the canvas (which loads them) may wrap slightly differently.
- `app.loc_ask_mountain` (the where-am-I sheet, `LiveWhere.kt`) is another feature's line and was not touched.
- Pini's eight canvas comments stay open: they were not sent to Claude, so this session cannot reply to or resolve them.
