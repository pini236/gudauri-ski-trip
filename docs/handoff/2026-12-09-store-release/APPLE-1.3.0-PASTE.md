# iPhone 1.3.0: everything to paste in App Store Connect (9.12.2026)

For Pini. Nothing here is typed or sent by anyone but Pini. Built from `docs/handoff/2026-12-06-promo-launch/STORE-NOTES.md`, `docs/handoff/2026-12-03-ios-1-2-0-submission/PASTE.md`, `docs/PARITY.md` (sections 26 to 29) and `docs/GROWTH.md`.
**Not checked against the 1.3.0 build on a device** (nothing here was tried on a phone). Every line says only what the build was made to do; if a game misbehaves on your phone, delete its line. Build: 91 (TestFlight, uploaded 9.12.2026 by `ios-release.yml` run 48281177286; it replaces build 90).

## 0. Before you start

1. **Version.** Create `1.3.0` with the `+` next to the iOS versions. Build: **91** (TestFlight, version 1.3.0). 1.2.1 (build 89) may still be in review: see `CHECKLIST-PINI.md`, step 1.
2. **Review group:** same as 1.2.0 and 1.2.1: approval off, dates in January 2027, one example meetup, at least two members. Its code replaces `XXXXXX` in the notes (from the Notes of version 1.1, App Review Information).
3. Release: **Manually release this version**, phased release **on**, sign-in required **off**.

## 1. What's New (limit 4000 characters; each is under 700)

What the build adds: a games page with seven games (six outside Hebrew), the card game יניב (Yaniv) against bots or with real cards, the word game אליאס (Hebrew only), a score display with number wheels, results kept on the phone. The court cards are the existing drawn figures.

**en-US**
```
What's new in 1.3:
• A new games page with six games, and a "Continue" button for a game in progress
• Yaniv, the card game: play against bots or with a real deck on the table, with a score display of number wheels that tick as points are added
• Your results are kept on your phone only
• Fixes: the status bar on game screens, the Yaniv cloth and bots' hands, text sizes
• Includes 1.2.1: two crash fixes, a tidier top row, dock and menu, a smoother 3D mountain
```

**he**
```
מה חדש בגרסה 1.3:
• דף משחקים חדש עם שבעה משחקים, וכפתור "ממשיכים" למשחק שנעצר באמצע
• יניב, משחק הקלפים: משחקים מול בוטים או עם חפיסה אמיתית על השולחן, עם לוח ניקוד של גלגלי מספרים שמתקדמים בכל נקודה
• אליאס, משחק ההסברים בקבוצות: שעון כדור שלג, וגם מצב מצח עם הטלפון על המצח
• התוצאות שלכם נשמרות רק בטלפון
• תיקונים: שורת המצב במסכי המשחקים, בד השולחן והקלפים של הבוטים ביניב, גדלי טקסט
• כולל את 1.2.1: שני תיקוני קריסה, שורה עליונה, כפתורים ותפריט מיושרים, והר תלת־ממדי חלק יותר
```

**ru** (unread by a native speaker, decision 39)
```
Что нового в 1.3:
• Новая страница игр с шестью играми и кнопка «Продолжить» для начатой игры
• Янив, карточная игра: против ботов или с настоящей колодой на столе; счёт показывают колёса с цифрами, которые тикают при каждом очке
• Ваши результаты хранятся только на телефоне
• Исправления: строка состояния на экранах игр, сукно стола и карты ботов в Яниве, размеры текста
• Включает 1.2.1: два исправления сбоев, ровные верхняя строка, кнопки и меню, более плавная 3D-гора
```

## 2. Description: the games line (the rest stays as in 1.2.0)

Replace the line "Five snow games ..." with these, per language. Everything else in the description is unchanged.

**en-US**
```
• Six games: Yaniv (cards, against bots or with a real deck), The Crew's Descent, Ski School, Fresh Snow, Snowball Merge and Snowball Fight. Results stay on your phone.
```
**he**
```
• שבעה משחקים: יניב (קלפים, מול בוטים או עם חפיסה אמיתית), אליאס, הירידה של החבר׳ה, בית הספר לסקי, שלג טרי, איחוד כדורי שלג וקרב כדורי שלג. התוצאות נשארות בטלפון.
```
**ru** (unread)
```
• Шесть игр: Янив (карты, против ботов или с настоящей колодой), Спуск друзей, Лыжная школа, Свежий снег, Слияние снежков и Бой снежками. Результаты остаются на телефоне.
```
Check the Russian game names against the in-app names before pasting (the keys are in `i18n/strings.json`); the English and Hebrew lines use the names in the 1.2.0 description.

Promotional text: **unchanged** (the story did not change; the games are one line of the description).

## 3. Reviewer notes (App Review Information, Notes; limit 4000 bytes)

Replaces the 1.2.1 notes. The 1.2.0 how-to-review part is kept. Confirm the button names against the build before pasting (not re-checked).

```
Gudi is an unofficial ski map of Gudauri, Georgia, built from OpenStreetMap and a real elevation model. It is not affiliated with the resort or the Mountain Trails Agency. The map, the run data and the games are native and packaged with the app, so they work without signal and without an account.

Version 1.3.0 adds games on top of 1.2.1 (fix release). What changed:
- A new games page. Yaniv is a new card game (against bots, or with a real deck on the table, no second device needed). The Hebrew word game is shown only when the app language is Hebrew.
- Game results are kept on the phone only. The app sends only the existing anonymous events game_start and game_end (game name, mode, number of seats or teams, result), never names, cards, words or scores of a person. They go through the existing Usage statistics switch in Settings.
- No new permission, no new data collected, no account needed, no purchases, no ads, no online play. The games make no network request.
- Also in this build: the 1.2.1 fixes (two crash fixes, alignment of the top row, dock and menu tiles, smoother 3D mountain).
What to test: open the app, tap the menu, then "Games", open Yaniv and start a game against bots.

How to review without being in Gudauri:
- The app opens on the mountain (a picture, with a switch to live 3D). Tap "Runs" on the dock to open the shelf, then tap a run: it is painted by steepness and its card shows the elevation profile. "Fly over the run" starts a 3D fly-over.
- Food: open the menu and tap "Food and drink". The places are packaged data. "Navigate" and "Share" open Apple Maps.
- Groups: in the menu tap "My group", choose "I have an invite code", enter XXXXXX, then your name and "Join the group". No sign-up is needed.
- Sign in with Apple is optional and needed only to create a group or delete an account (menu, "Account"). Account deletion: "Delete the account", "Delete my account", then tap again.
- Ski recording (the record button on the dock): starts only from the user's tap, uses "While Using the App" location only (never "Always"), and stops with "Finish", at the end of a descent in "One descent" mode, or after 20 minutes without movement outside the resort (60 inside), with a warning first.
- Lift status: published only in the ski season. Before opening the app shows a countdown; with no report it says "No current information", on purpose.
- "Where am I" asks for location only while the app is in use. The location never leaves the phone.
- One switch in Settings, "Usage statistics and error reports", turns off usage analytics (PostHog, EU) and crash reports (Sentry). Random install ID, no tracking.
- The app is in English, Hebrew, Russian and Georgian.

Contact: Pini Zolberg, pinisagent@gmail.com
```

## 4. App Privacy label

**Unchanged from 1.2.0** (Crash Data ticked, not linked, not tracking; Product Interaction and Device ID as before). Why: the game results stay on the phone; the two events `game_start` and `game_end` for Yaniv and אליאס add only fields (`mode`, `seats`, `teams`, `rounds`, `result`) to events that already exist, with no names, cards, words or sums (`docs/GROWTH.md`, rows `game_start` and `game_end`); the architect found it inside the policy (8.12.2026). The privacy policy and its URL do not change.

## 5. Screenshots (ten per language: he, en, ru)

The scene list and the images come from the store images session (`session_017QrNw9ZGYKofeQAVrtGSY9`, branch `claude/store-images-relaunch`, candidates on an artifact). Upload order, first to last (the first three show in search results):
1. the mountain with a run chosen
2. the home screen "today"
3. the new games page
4. Yaniv table (**only if the final card art is shot; otherwise skip and use a tenth from the list**)
5. weather
6. lifts
7. meetup
8. group
9. menu or ski pass
10. recording card

Sizes: the **1320x2868** files (6.9 inch). Georgia is not an App Store language (it sees English). אליאס is Hebrew only: show it only in the he set, never in en and ru. Replace the old games image (scene 08 of the 2.12 set). If the final list differs, follow the artifact, not this order.

## 6. Release

Manually release this version; phased release on. Submit only after the full checks are green on the same build (the manager says so in the checklist).
