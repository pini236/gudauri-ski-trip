# Store notes for stage 0: iPhone 1.2.1 and Google Play 0.1.1230 (6.12.2026)

For Pini. Text only: nothing is typed, uploaded or submitted by anyone but Pini. Sources: the ledger rows marked `IN-BUILD (TestFlight 1.2.1 build 89)` in `docs/handoff/2026-12-03-ios-feedback/LEDGER.md`, `git log` and `git diff` of `app/android` between `6717a479` (0.1.1213) and `de58cdfd` (0.1.1230), and `docs/handoff/2026-12-03-ios-1-2-0-submission/PASTE.md`.

**Caveat:** build 89 has not been tried on a device (ledger). Every bullet below says only what the fix was built to do. If Pini finds one that does not work on his phone, delete its bullet.

## 1. iPhone 1.2.1: What's New (create version 1.2.1 in App Store Connect; Apple closed 1.2.0)

Left out on purpose: the film lift animation (I-44, a design reviewer could not judge it from stills), the notification note on the recording card (I-48, not shot), and the 3D model tilt (a known gap). Add them back only after Pini sees them.

**en-US**
```
What's new in 1.2.1:
• Fixed two crashes: closing a store page, and a swipe on the home screen
• The top row, the bottom buttons and the menu tiles are now the same size and aligned
• The ski pass page no longer overlaps the top bar
• A run card now flies in to the run, the run cards swipe the right way in Hebrew, and moving the 3D mountain is smoother
• A new games page
```

**he**
```
מה חדש בגרסה 1.2.1:
• תוקנו שתי קריסות: סגירת דף חנות, ותנועת החלקה במסך הראשי
• השורה העליונה, הכפתורים למטה והאריחים בתפריט באותו גודל ובאותו קו
• דף כרטיס הסקי כבר לא עולה על הסרגל העליון
• כרטיס מסלול מתקרב אל המסלול, גלילת כרטיסי המסלולים בכיוון הנכון בעברית, והזזת ההר בתלת־ממד חלקה יותר
• דף משחקים חדש
```

**ru**
```
Что нового в 1.2.1:
• Исправлены два сбоя: закрытие страницы магазина и свайп на главном экране
• Верхняя строка, нижние кнопки и плитки меню теперь одного размера и на одной линии
• Страница ски-пасса больше не накладывается на верхнюю панель
• Карточка трассы приближает камеру к трассе, карточки трасс листаются в правильную сторону на иврите, а 3D-гора двигается плавнее
• Новая страница игр
```

## 2. Google Play: release notes for `0.1.1230` (limit 500 characters per language)

The Android code changes since `0.1.1213` are small (four files): the pre-season sheet and the Back button. The hidden internal switch in About is for testers only and is not mentioned. Dates in the sheet follow the phone language.

**en-US**
```
• Pre-season: a countdown ring to the lifts opening, with tiles for your flight and ski pass
• Back now closes the run card (from the full card to the short one first) and the pre-season sheet, instead of leaving the app
```

**he**
```
• לפני העונה: טבעת ספירה לאחור לפתיחת הרכבלים, עם אריחים לטיסה ולכרטיס הסקי
• כפתור החזרה סוגר את כרטיס המסלול (קודם מהכרטיס המלא לקצר) ואת גיליון לפני העונה, במקום לצאת מהאפליקציה
```

**ru**
```
• Перед сезоном: кольцо обратного отсчёта до открытия подъёмников, с плитками для рейса и ски-пасса
• Кнопка «Назад» теперь закрывает карточку трассы (сначала с полной на короткую) и экран перед сезоном, а не выходит из приложения
```

## 3. iPhone 1.2.1: reviewer notes (App Review Information, Notes; replaces the 1.2.0 notes)

Based on section 7 of `PASTE.md`, with a "what changed" paragraph added and the 1.2.0 text kept. **Not re-checked against the build 89 code** (the 1.2.0 notes were checked against build 85): before pasting, a session or Pini should confirm the button names (Runs, menu, Food and drink, My group, Account) still match build 89. The review group code stays a placeholder: replace `XXXXXX` with the code from the Notes of version 1.1 (App Store Connect, App Review Information). The group needs approval off, dates in January 2027, one example meetup and at least two members. Limit 4,000 bytes.

```
Gudi is an unofficial ski map of Gudauri, Georgia, built from OpenStreetMap and a real elevation model. It is not affiliated with the resort or the Mountain Trails Agency. The map, the run data and the five snow games are native and packaged with the app, so they work without signal and without an account.

Version 1.2.1 is a fix release on top of 1.2.0 (approved). What changed:
- Two crashes fixed: closing the store page of another app (shown from the games), and a rare crash on the home screen during gestures.
- Alignment and size of the top row, the dock buttons and the menu tiles; the ski pass page no longer overlaps the top bar.
- A run card flies the camera in to the run; the run cards swipe in the right direction in Hebrew; the 3D mountain moves more smoothly.
- A new games page; the recording card and the day page are tidier.
What to test: open the app, tap "Runs" and a run (the camera flies in), open the menu (equal tiles) and "Ski pass", then "Games". Nothing else changed in data, permissions or privacy.

How to review without being in Gudauri:
- The app opens on the mountain (a picture, with a switch to live 3D). Tap "Runs" on the dock to open the shelf, then tap a run: it is painted by steepness and its card shows the elevation profile. "Fly over the run" starts a 3D fly-over.
- Food: open the menu from the dock and tap "Food and drink". The "On the mountain" tab can be panned, pinched and turned; "In the village" is a fixed picture with pins. The places are packaged data. "Navigate" and "Share" open Apple Maps.
- Everything above works without an account. Groups: in the menu tap "My group", choose "I have an invite code", enter XXXXXX, then your name and "Join the group". No sign-up is needed. Once in a group, the "Meetup" button on the group tile opens the meetup flow (choose a station and a time).
- Sign in with Apple is optional and needed only to create a group or delete an account. To sign in: menu, "Account", then the sign-in row (your own Apple ID works).
- Account deletion (after signing in): menu, "Account", "Delete the account", "Delete my account", then tap again to confirm. It deletes the account on our server.
- Ski recording (the record button on the dock, "Record skiing"): it starts only from the user's tap, uses "While Using the App" location only (never "Always"), shows the system location indicator, and stops with "Finish" (hold to finish on the mountain screen), at the end of a descent in "One descent" mode, or after 20 minutes without movement outside the resort (60 inside), with a warning first.
- Lift status: the resort publishes live status only in the ski season. Before the planned opening the app shows a countdown and the planned date; with no report it says "No current information", on purpose, instead of guessing.
- "Where am I" asks for location only while the app is in use, after an explanation. Outside Gudauri it says you are not on the mountain. The location never leaves the phone.
- One switch in Settings, "Usage statistics and error reports", turns off both usage analytics (PostHog, EU) and crash reports (Sentry, tracing off). They use a random install ID, no identify, no tracking. No ads, no tracking, no in-app purchases.
- The app is in English, Hebrew, Russian and Georgian (the language button is in the menu).

Contact: Pini Zolberg, pinisagent@gmail.com
```

Other App Store Connect fields for 1.2.1: App Privacy is unchanged from 1.2.0 (Crash Data ticked already, per `PASTE.md` section 2); manual release and phased release as in 1.2.0; description, subtitle and promotional text unchanged (no feature was added).

## 4. Store screenshots against the round 2 changes

**iPhone** (`app/ios/qa/store/store.txt`, 10 scenes, he/en/ru; Pini uploaded 10 per language on 4.12.2026, and I do not know which 10, so the list below is by scene). The set was shot in the new shell on 3.12, before round 2. Round 2 changed the top row (I-36), the dock (I-41), the menu tiles (I-51), the games page (I-42), the ski pass page (I-34, I-50) and the recording card (I-46, I-48). I did not open any image; this is from the scene list and the ledger.

| Scene | Shows | Status |
|---|---|---|
| 01 run 3D, 03 sunset, 04 weather | mountain with top row and dock | slightly outdated (sizes and alignment of the top row and dock; at store size the difference is small) |
| 02 today, 09 night | home with top row and dock | slightly outdated, same reason |
| 05 lifts | status sheet over the mountain | slightly outdated, same reason |
| 06 meet, 07 group | meetup card, group page | not touched by round 2 |
| 08 games | the old signpost page | **outdated**: the games page has a new design (I-42) |
| 10 location ask | system-style sheet over the 2D map | not touched, except the top row behind it |
| (none) | menu, ski pass, recording card | not in the set, although all three changed and are good store material |

**Android** (Google Play): the five images in `design/round9/export/store/` (`1-run`, `2-sunset`, `3-map`, `4-fly`, `5-ticket`) were chosen on 2.10.2026, before the redesign (`docs/PLAY.md`, line 158). I did not find a newer Android set in the repo. They probably show the old shell and the old ticket page; the live listing was not checked.

**Recommendation: re-shoot, but not as a blocker for the 1.2.1 submission.**
1. iPhone: the 1.2.1 text above does not depend on the pictures, so submit 1.2.1 with the current set. Only scene 08 is clearly wrong; replace it at least.
2. Then re-shoot the full set from build 89 or later with `ios-store-shots.yml` from a branch (not a push to `main`, so the same-code gate stays intact), and add three scenes: the menu, the ski pass and the recording card. The same pictures can feed the promo video capture list (stage 2).
3. Android: a new set from the current build is worth doing before the posts, because people who arrive from the groups see the Google Play page first. Needs an emulator run; a builder or DevOps session, not this one.
