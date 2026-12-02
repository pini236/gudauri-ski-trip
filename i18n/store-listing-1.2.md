# iPhone 1.2.0: store text proposal (not entered)

Proposal for Pini's approval; nothing is typed in App Store Connect. Compared with `i18n/appstore-listing.md` (the 1.1 text) and, as a model, the Android `i18n/store-listing-2.0.md`. Sources: `docs/PARITY.md`, `docs/handoff/2026-11-30-ios-parity/PLAN.md` (I3 to I9, I7 merged 2.12.2026), `docs/APPLE.md` 5.9 and 5.10. **Before pasting, check every line against the 1.2.0 build** (the shell as the opening screen, the shelf, the food screen and the ski day must all be in it); Apple rejects text that does not match the build (guideline 2.3.1). Crash reports are not mentioned in user text. App Store Connect has no Georgian: the ka line is for the Georgian page in the store only if Apple adds it; Georgia gets the English page today. Ru without native review (decision 39).

## 1. What's New (limit 4,000)

### he (276 characters)
```
מה חדש בגרסה 1.2:
• ההר הוא המסך הראשון: בתמונה או בתלת־ממד חי
• מדף מסלולים: מיון לפי קושי, אורך, פתוחים, שלג חדש ושמש
• כרטיס מסלול חדש וטיסה מעל המסלול
• מסך אוכל: מזיזים את ההר ורואים איפה המקומות
• כפתור "מפגש" בתפריט לחברי קבוצה
• הקלטת גלישה: ציר זמן, סיפור היום ושיאים
```

### en (369 characters)
```
What's new in 1.2:
• The mountain is the first screen, as a picture or live 3D
• A runs shelf: sort by difficulty, length, open runs, new snow and sun
• A new run card and a fly-over of the run
• A food screen: move the mountain to see where the places are
• A "Meetup" button in the menu for group members
• Ski recording: a timeline, the story of your day and records
```

### ru (343 characters)
```
Что нового в 1.2:
• Первый экран — гора, картинкой или в живом 3D
• Список трасс: сортировка по сложности, длине, открытым, новому снегу и солнцу
• Новая карточка трассы и облёт трассы
• Экран еды: двигайте гору и смотрите, где находятся места
• Кнопка «Встреча» в меню для участников группы
• Запись катания: хронология, история дня и рекорды
```

### ka (365 characters)
```
რა არის ახალი 1.2-ში:
• პირველი ეკრანი არის მთა, სურათად ან ცოცხალ 3D-ში
• ტრასების სია: დახარისხება სირთულით, სიგრძით, ღია ტრასებით, ახალი თოვლითა და მზით
• ტრასის ახალი ბარათი და ტრასაზე გადაფრენა
• საჭმლის ეკრანი: გადაადგილეთ მთა და ნახეთ, სად არის ადგილები
• ღილაკი „შეხვედრა“ მენიუში ჯგუფის წევრებისთვის
• სრიალის ჩაწერა: დროის ღერძი, დღის ისტორია და რეკორდები
```

## 2. Does `appstore-listing.md` still describe the app? Changed lines only

**Obsolete note:** the 1.1 file says "the ski day is not on the iPhone yet" and keeps its line aside. The ski day shipped in 1.1; its line goes into the description now, in the corrected form below ("the lifts and runs you take", not "every").

**Unchanged:** names, keywords (bytes limit; the earlier idea to swap `meetup` for `tracker` still stands), the accuracy paragraph, "Unofficial app", OpenStreetMap and Open-Meteo credits, the groups, trip, weather, "where am I", lift-status and games lines, languages and offline lines.

### Subtitle (limit 30) and promotional text (limit 170, changeable without a release)
- **en** subtitle (29/30): `Runs, lifts and ski recording`
- **en** promo (138/170): `The mountain as a picture or live 3D, with every run and lift. Sort the runs, record your ski day, and set a meeting point for your group.`
- **he** subtitle (28/30): `מסלולים, רכבלים והקלטת גלישה`
- **he** promo (117/170): `ההר בתמונה או בתלת-ממד חי, עם כל המסלולים והרכבלים. ממיינים מסלולים, מקליטים את יום הגלישה וקובעים נקודת מפגש לקבוצה.`
- **ru** subtitle (26/30): `Трассы, подъёмники, запись`
- **ru** promo (143/170): `Гора картинкой или в живом 3D, со всеми трассами и подъёмниками. Сортируйте трассы, записывайте день катания и назначайте место встречи группе.`

### Description: bullets that change (replace the first two bullets and the "Where am I"-adjacent area; add the last two)

**en**
```
• The mountain is the first screen: as a picture or live 3D, lit by the hour of the day, with every run and lift.
• A runs shelf: sort by difficulty, length, open runs, new snow and sun, and the runs are painted on the mountain.
• A run card with elevation profile, steepness, length and drop, and a fly-over of the run.
• Ski recording: tap record and the app recognizes the lifts and runs you take. At the end of the day: a timeline, the story of your day, records and a picture to share. It all stays on your phone, and top speed is an estimate.
• A menu: your trip (a boarding pass with a countdown), your group, games, ski pass and food. Lifts and weather are also at the top of the screen.
```

**he**
```
• ההר הוא המסך הראשון: בתמונה או בתלת-ממד חי, באור של שעת היום, עם כל המסלולים והרכבלים.
• מדף מסלולים: ממיינים לפי קושי, אורך, מסלולים פתוחים, שלג חדש ושמש, והמסלולים נצבעים על ההר.
• כרטיס מסלול עם פרופיל גובה, שיפוע, אורך וירידה, ו"טיסה מעל המסלול".
• הקלטת גלישה: לוחצים על כפתור ההקלטה, והאפליקציה מזהה את הרכבלים והמסלולים שלך. בסוף היום: ציר זמן, סיפור היום, שיאים ותמונה לשיתוף. הכל נשאר בטלפון, והמהירות המרבית היא הערכה.
• תפריט: הטיול שלך (כרטיס עלייה למטוס עם ספירה לאחור), הקבוצה, משחקים, כרטיס סקי ואוכל. הרכבלים ומזג האוויר גם בראש המסך.
```

**ru**
```
• Гора — первый экран: картинкой или в живом 3D, в свете текущего часа, со всеми трассами и подъёмниками.
• Список трасс: сортировка по сложности, длине, открытым трассам, новому снегу и солнцу; трассы красятся прямо на горе.
• Карточка трассы: профиль высот, крутизна, длина и перепад, а также облёт трассы.
• Запись катания: нажмите кнопку записи, и приложение распознает подъёмники и трассы, которыми вы пользуетесь. В конце дня: хронология, история дня, рекорды и картинка, которой можно поделиться. Всё остаётся на телефоне, а максимальная скорость — оценка.
• Меню: ваша поездка (посадочный талон с обратным отсчётом), группа, игры, ски-пасс и еда. Подъёмники и погода также вверху экрана.
```

Old bullets removed: "The mountain in 3D or from above..." (replaced by the first), the "fly-down" wording inside the run bullet (moved to the run card bullet). The "Where am I" bullet stays; the "Lift status" bullet stays.

## 3. Reviewer notes for 1.2.0 (limit 4,000 bytes, English)

Replace `XXXXXX` with the review group's invitation code. Replaces the notes of `docs/APPLE.md` 5.10 e and carries the ski-day paragraph of 5.9 (Live Activity line only if the lock-screen part is in the build). Verify before submitting: the account-deletion path matches the menu of the build; the sample day is in "My days"; the settings switch for crash reports and analytics exists.

```
Gudi is an unofficial ski map of Gudauri, Georgia, built from OpenStreetMap and a real elevation model. It is not affiliated with the resort or the Mountain Trails Agency. The map, the run data and the five snow games are native and packaged with the app, so they work without signal and without an account.

How to review without being in Gudauri:
- The app opens on the mountain. Tap "Runs" to open the shelf and pick any run: you see it painted by steepness, its profile and a fly-over.
- Food and places: open the menu, tap food, and move the mountain to see where the places are (packaged data, no network needed).
- Sign-in is optional. Everything above works without an account. Groups: tap the group tile in the menu and enter XXXXXX to join a review group without sign-up. Creating a group needs Sign in with Apple (your own Apple ID works). A "Meetup" button on the group tile creates a meeting point.
- Ski recording (the record button): it starts only from the user's tap while the app is open, uses "While Using the App" location only (never "Always"), shows the system location indicator, and stops with Stop, at the end of a measured run, or after a period without movement. Location is processed and stored only on the device. No snow is needed: walk or drive a few minutes with the phone locked, then open the day (timeline, story, records). Outside Gudauri, segments are shown without lift and run names. To see a full day with lifts and runs, open My days and choose the sample day (marked "Sample"). No demo account is needed.
- Lift status: the resort publishes live status only in the ski season. Until then the app says there is no current information, on purpose.
- "Where am I" asks for location only while in use; outside the resort it says you are not in Gudauri. The location never leaves the phone.
- Account deletion: menu, the account row, "Delete the account" (two taps). It deletes the account on our server.
- Crash reports (Sentry, tracing off, no user identity, no tracking) and usage analytics (PostHog, EU, random install ID, no identify) can be switched off in Settings. No ads, no tracking, no in-app purchases.
- The app is in English, Hebrew, Russian and Georgian (language choice is in "me").

Contact: Pini Zolberg, pinisagent@gmail.com
```
Length: 2280 bytes.
