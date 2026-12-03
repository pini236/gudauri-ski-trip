# iPhone 1.2.0: everything to paste in App Store Connect (3.12.2026)

For Pini. Nothing here is typed or sent by the manager: every Apple action is Pini's. Texts come from `i18n/store-listing-1.2.md` (content session) and `i18n/appstore-listing.md`, **checked line by line against the build 85 code** (`app/ios` unchanged since `331fbe08`). The reviewer notes were corrected after that check (account deletion path, button names, "Example" label, one settings switch, sign-in path, "Finish").

App Store Connect: https://appstoreconnect.apple.com/apps/6825506333/distribution/ios/version/inflight

## 0. Before you start (once)

1. **Review group without approval.** The reviewer joins with a code and must NOT hit "Ask to join". In the app (or the site) open the "App Review" group, invitation settings: approval off. Dates in January 2027, one example meetup, at least two members. Copy its code from the Notes of version 1.1 (App Store Connect, 1.1, App Review Information); it replaces `XXXXXX` below.
2. **Sign in with Apple works end to end** on the TestFlight build (sign in, create a group, delete a test account). Miri's check on build 85 covers it.

## 1. The version

| Field | Value |
|---|---|
| New version | `1.2.0` (the `+` next to the iOS versions) |
| Build | **85** (version 1.2.0) |
| Version release | **Manually release this version** |
| Phased release for automatic updates | **on** |
| Sign-in required (App Review Information) | **off** (the whole app works without an account) |
| Contact | Pini Zolberg, `pinisagent@gmail.com`, phone with `+` country code |
| Age rating | no change (answers in `docs/APPLE.md` 5.10 a, expected 9+). If Apple shows new questions, answer them with "None" except cartoon violence "Infrequent" and contests "Infrequent" |

## 2. App Privacy (the one change)

`Crash Data`: **collected**, linked to the user: **no**, used for tracking: **no**, purposes: **App Functionality** and **Analytics**. `Performance Data`: not ticked. Everything else stays as in 1.1 (`docs/APPLE.md` 5.10 d). Privacy Policy URL unchanged: `https://gudauri-ski-trip.vercel.app/privacy` (the live page already carries the approved change).

## 3. Screenshots

From `ios-store-shots.yml`, branch `claude/ios-store-shots-new` (new shell, 11 candidates, en/he/ru). Pick at most 10 per language. Upload the **1320x2868** files (6.9 inch); the 1206x2622 set only if the form asks for it. Georgian is not an App Store language: Georgia sees English.

## 4. English (`en-US`, primary)

**Subtitle** (29/30)
```
Runs, lifts and ski recording
```
**Promotional text** (138/170; changeable later without a release)
```
The mountain as a picture or live 3D, with every run and lift. Sort the runs, record your ski day, and set a meeting point for your group.
```
**What's New**
```
What's new in 1.2:
• The mountain is the first screen, as a picture or live 3D
• A runs shelf: sort by difficulty, length, open runs, new snow and sun
• A new run card and a fly-over of the run
• A food screen: move the mountain to see where the places are
• A "Meetup" button in the menu for group members
• Ski recording: a timeline, the story of your day and records
```
**Description** (replace all)
```
A ski map of Gudauri, Georgia, built from real data.

• The mountain is the first screen: as a picture or live 3D, lit by the hour of the day, with every run and lift.
• A runs shelf: sort by difficulty, length, open runs, new snow and sun, and the runs are painted on the mountain.
• A run card with elevation profile, steepness, length and drop, and a fly-over of the run.
• Weather by altitude, from the village to the peaks, with the wind on the ridge and an estimate of wind closures.
• Where am I: your spot on the map and the run you're on. Your location never leaves your phone.
• Lift status when fresh data is available. When it isn't, the app says so.
• Ski recording: tap record and the app recognizes the lifts and runs you take. At the end of the day: a timeline, the story of your day, records and a picture to share. It all stays on your phone, and top speed is an estimate.
• A menu: your trip (a boarding pass with a countdown), your group, games, ski pass, your days and food. Lifts and weather are also at the top of the screen.
• Groups: invite friends with a link or a code, see everyone's flights, set meeting points at lift stations with a reminder, and compare game scores. Joining needs no sign-up.
• Five snow games: The Crew's Descent, Ski School, Fresh Snow, Snowball Merge and Snowball Fight.
• Day and night, following the time in Gudauri.
• English, Hebrew, Russian and Georgian.
• The map, the runs and the games work without signal.

Accuracy first: every line on the map comes from a real source (OpenStreetMap and elevation data). Where there is no source, the map doesn't guess.

Unofficial app. Not affiliated with the Mountain Trails Agency (MTA), the Gudauri ski resort or any official body. Run names and colors follow the official map, for identification only.

Map data © OpenStreetMap contributors (ODbL). Weather: Open-Meteo.com (CC BY 4.0).
```
Keywords and name: no change (`i18n/appstore-listing.md`).

## 5. Hebrew (`he`)

**Subtitle** (28/30)
```
מסלולים, רכבלים והקלטת גלישה
```
**Promotional text** (117/170)
```
ההר בתמונה או בתלת-ממד חי, עם כל המסלולים והרכבלים. ממיינים מסלולים, מקליטים את יום הגלישה וקובעים נקודת מפגש לקבוצה.
```
**What's New**
```
מה חדש בגרסה 1.2:
• ההר הוא המסך הראשון: בתמונה או בתלת־ממד חי
• מדף מסלולים: מיון לפי קושי, אורך, פתוחים, שלג חדש ושמש
• כרטיס מסלול חדש וטיסה מעל המסלול
• מסך אוכל: מזיזים את ההר ורואים איפה המקומות
• כפתור "מפגש" בתפריט לחברי קבוצה
• הקלטת גלישה: ציר זמן, סיפור היום ושיאים
```
**Description** (replace all)
```
מפת סקי לגודאורי, גאורגיה, שנבנתה מנתונים אמיתיים.

• ההר הוא המסך הראשון: בתמונה או בתלת-ממד חי, באור של שעת היום, עם כל המסלולים והרכבלים.
• מדף מסלולים: ממיינים לפי קושי, אורך, מסלולים פתוחים, שלג חדש ושמש, והמסלולים נצבעים על ההר.
• כרטיס מסלול עם פרופיל גובה, שיפוע, אורך וירידה, ו"טיסה מעל המסלול".
• מזג אוויר לפי גובה, מהכפר ועד הפסגות, עם הרוח ברכס והערכה לסגירות בגלל רוח.
• איפה אני: הנקודה שלך על המפה והמסלול שעליו נמצאים. המיקום לא יוצא מהטלפון.
• מצב הרכבלים, כשיש מידע עדכני. כשאין, כתוב שאין.
• הקלטת גלישה: לוחצים על כפתור ההקלטה, והאפליקציה מזהה את הרכבלים והמסלולים שלך. בסוף היום: ציר זמן, סיפור היום, שיאים ותמונה לשיתוף. הכל נשאר בטלפון, והמהירות המרבית היא הערכה.
• תפריט: הטיול שלך (כרטיס עלייה למטוס עם ספירה לאחור), הקבוצה, משחקים, כרטיס סקי, הימים שלי ואוכל. הרכבלים ומזג האוויר גם בראש המסך.
• קבוצה: מזמינים בקישור או בקוד, רואים את הטיסות של כולם, קובעים נקודות מפגש בתחנות הרכבל עם תזכורת, ומשווים שיאים במשחקים. מצטרפים בלי הרשמה.
• חמישה משחקי שלג: הירידה של החבר׳ה, בית הספר לסקי, שלג טרי, איחוד כדורי שלג וקרב כדורי שלג.
• יום ולילה לפי השעה בגודאורי.
• עברית, אנגלית, רוסית וגאורגית.
• המפה, המסלולים והמשחקים עובדים בלי קליטה.

דיוק לפני יופי: כל קו במפה מגיע ממקור אמיתי (OpenStreetMap ומודל גובה). איפה שאין מקור, המפה לא מנחשת.

אפליקציה לא רשמית. אין לה קשר ל-Mountain Trails Agency (MTA), לאתר הסקי גודאורי או לגוף רשמי כלשהו. שמות המסלולים וצבעיהם לפי המפה הרשמית, לזיהוי בלבד.

נתוני המפה © תורמי OpenStreetMap (ODbL). מזג אוויר: Open-Meteo.com (CC BY 4.0).
```

## 6. Russian (`ru`; no native review, decision 39)

**Subtitle** (26/30)
```
Трассы, подъёмники, запись
```
**Promotional text** (143/170)
```
Гора картинкой или в живом 3D, со всеми трассами и подъёмниками. Сортируйте трассы, записывайте день катания и назначайте место встречи группе.
```
**What's New**
```
Что нового в 1.2:
• Первый экран — гора, картинкой или в живом 3D
• Список трасс: сортировка по сложности, длине, открытым, новому снегу и солнцу
• Новая карточка трассы и облёт трассы
• Экран еды: двигайте гору и смотрите, где находятся места
• Кнопка «Встреча» в меню для участников группы
• Запись катания: хронология, история дня и рекорды
```
**Description** (replace all)
```
Карта горнолыжного курорта Гудаури (Грузия), построенная на реальных данных.

• Гора — первый экран: картинкой или в живом 3D, в свете текущего часа, со всеми трассами и подъёмниками.
• Список трасс: сортировка по сложности, длине, открытым трассам, новому снегу и солнцу; трассы красятся прямо на горе.
• Карточка трассы: профиль высот, крутизна, длина и перепад, а также облёт трассы.
• Погода по высоте, от посёлка до вершин, с ветром на хребте и оценкой закрытий из-за ветра.
• Где я: ваша точка на карте и трасса, на которой вы находитесь. Местоположение не покидает телефон.
• Состояние подъёмников, когда есть свежие данные. Когда их нет, приложение так и пишет.
• Запись катания: нажмите кнопку записи, и приложение распознает подъёмники и трассы, которыми вы пользуетесь. В конце дня: хронология, история дня, рекорды и картинка, которой можно поделиться. Всё остаётся на телефоне, а максимальная скорость — оценка.
• Меню: ваша поездка (посадочный талон с обратным отсчётом), группа, игры, ски-пасс, мои дни и еда. Подъёмники и погода также вверху экрана.
• Группа: приглашайте друзей ссылкой или кодом, смотрите рейсы всех, назначайте место встречи у станций подъёмников с напоминанием и сравнивайте рекорды в играх. Вступить можно без регистрации.
• Пять снежных игр: «Спуск компании», «Горнолыжная школа», «Свежий снег», «Слияние снежков» и «Снежная битва».
• День и ночь по времени в Гудаури.
• Русский, английский, иврит и грузинский.
• Карта, трассы и игры работают без связи.

Точность прежде всего: каждая линия на карте взята из реального источника (OpenStreetMap, модель рельефа). Где источника нет, карта не гадает.

Неофициальное приложение. Не связано с Mountain Trails Agency (MTA), курортом Гудаури или каким-либо официальным органом. Названия и цвета трасс соответствуют официальной карте и приводятся только для узнавания.

Картографические данные © участники OpenStreetMap (ODbL). Погода: Open-Meteo.com (CC BY 4.0).
```

## 7. App Review Information, Notes (English, replaces the 1.1 notes; replace `XXXXXX`)

Corrected against the code of build 85. Paste in the Notes field (limit 4,000 bytes).

```
Gudi is an unofficial ski map of Gudauri, Georgia, built from OpenStreetMap and a real elevation model. It is not affiliated with the resort or the Mountain Trails Agency. The map, the run data and the five snow games are native and packaged with the app, so they work without signal and without an account.

How to review without being in Gudauri:
- The app opens on the mountain (a picture, with a switch to live 3D). Tap "Runs" on the dock to open the shelf, then tap a run: it is painted by steepness and its card shows the elevation profile. "Fly over the run" starts a 3D fly-over.
- Food: open the menu from the dock and tap "Food and drink". The "On the mountain" tab can be panned, pinched and turned; "In the village" is a fixed picture with pins. The places are packaged data. "Navigate" and "Share" open Apple Maps.
- Everything above works without an account. Groups: in the menu tap "My group", choose "I have an invite code", enter XXXXXX, then your name and "Join the group". No sign-up is needed. Once in a group, the "Meetup" button on the group tile opens the meetup flow (choose a station and a time).
- Sign in with Apple is optional and needed only to create a group or delete an account. To sign in: menu, "Account", then the sign-in row (your own Apple ID works).
- Account deletion (after signing in): menu, "Account", "Delete the account", "Delete my account", then tap again to confirm. It deletes the account on our server.
- Ski recording (the record button on the dock, "Record skiing"): it starts only from the user's tap, uses "While Using the App" location only (never "Always"), shows the system location indicator, and stops with "Finish" (hold to finish on the mountain screen), at the end of a descent in "One descent" mode, or after 20 minutes without movement outside the resort (60 inside), with a warning first. Location is processed and stored only on the phone. A Live Activity on the Lock Screen and in the Dynamic Island shows the live numbers, updated by the app only, without push notifications. No snow is needed: walk or drive a few minutes with the phone locked, then open the day (timeline, story, records). Outside Gudauri, segments are shown without lift and run names. To see a full day with lifts and runs, open "My days" in the menu and choose the day marked "Example" (it is not counted in records).
- Lift status: the resort publishes live status only in the ski season. Before the planned opening the app shows a countdown and the planned date; with no report it says "No current information", on purpose, instead of guessing.
- "Where am I" asks for location only while the app is in use, after an explanation. Outside Gudauri it says you are not on the mountain. The location never leaves the phone.
- One switch in Settings, "Usage statistics and error reports", turns off both usage analytics (PostHog, EU) and crash reports (Sentry, tracing off). They use a random install ID, no identify, no tracking. No ads, no tracking, no in-app purchases.
- The app is in English, Hebrew, Russian and Georgian (the language button is in the menu).

Contact: Pini Zolberg, pinisagent@gmail.com
```

## 8. Order of clicks

1. Create version 1.2.0. 2. Pick build 85. 3. Per language (en-US, he, ru): subtitle, promotional text, What's New, description. 4. Screenshots per language. 5. App Review Information: notes (section 7), sign-in off. 6. App Privacy: Crash Data (section 2). 7. Version release: manual; phased release on. 8. Add for review, then submit.
