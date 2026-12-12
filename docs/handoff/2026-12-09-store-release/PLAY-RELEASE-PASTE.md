# Google Play: release notes and declarations for the games release (9.12.2026)

For Pini. Nothing is sent by anyone but Pini. The store file is `ski-store.aab`, version **0.1.1303**, from release `android-store`. Not tried on a phone: the games are unverified on a device.

## 1. What is live now, and what changed since

Last version Pini confirmed live: `0.1.1213` (3.12.2026). `0.1.1230` was built on 4.12.2026 and given to Pini; whether it was uploaded is not recorded in the repo: if it was, delete the lines marked (1230) below.
Since `0.1.1213`: the Back button closes the run card and the pre-season sheet (1230), the pre-season sheet with a countdown ring and flight and ski pass tiles (1230), a new games page, Yaniv, אליאס, number wheels, results kept on the phone.

## 2. Release notes (limit 500 characters per language)

**iw-IL** (about 430)
```
• דף משחקים חדש עם שבעה משחקים
• יניב: משחק קלפים מול בוטים או עם חפיסה אמיתית, עם גלגלי מספרים בלוח הניקוד
• אליאס: משחק הסברים לקבוצות עם שעון כדור שלג ומצב מצח
• התוצאות נשמרות רק בטלפון
• לפני העונה: טבעת ספירה לאחור לפתיחת הרכבלים, עם אריחים לטיסה ולכרטיס הסקי
• כפתור החזרה סוגר את כרטיס המסלול ואת גיליון לפני העונה במקום לצאת מהאפליקציה
```
**en-US** (about 400)
```
• A new games page with six games
• Yaniv: a card game against bots or with a real deck, with number wheels for the score
• Results are kept on your phone only
• Pre-season: a countdown ring to the lifts opening, with tiles for your flight and ski pass
• Back now closes the run card and the pre-season sheet instead of leaving the app
```
**ru-RU** (about 420; unread by a native speaker)
```
• Новая страница игр с шестью играми
• Янив: карточная игра против ботов или с настоящей колодой, счёт показывают колёса с цифрами
• Результаты хранятся только на телефоне
• Перед сезоном: кольцо обратного отсчёта до открытия подъёмников, с плитками для рейса и ски-пасса
• Кнопка «Назад» закрывает карточку трассы и экран перед сезоном, а не выходит из приложения
```
Georgian (`ka-GE`): the earlier releases carried no Georgian notes; leave empty (the console falls back to the default language), or paste the English text.

## 3. Listing languages in the console

The listing already exists in Hebrew, English, Russian and Georgian (`docs/PLAY.md`). Release notes are asked per language the listing has: fill he, en, ru; for Georgian see above. Only the release notes change; title, short and full description stay (the full description's games line, if any, says "five snow games": update it to six, or seven in Hebrew, if you want it exact; it is not required for the release).

## 4. Declarations: unchanged, and why

- **Data safety:** unchanged (version "ג" in `docs/PLAY.md`, accounts stage). The games add no data type: results stay on the phone, and `game_start` and `game_end` are existing "App interactions" events with a few more fields and no names, cards or words (`docs/GROWTH.md`; inside the policy per the architect, 8.12.2026). No new permission in the manifest.
- **Content rating:** unchanged. A card game and a word game, no gambling with money (Yaniv has no stakes, no real-money play), no chat, no online play. If the questionnaire asks about simulated gambling: **No** (the cards are a score game with no betting). The snowball fight answer stays as before.
- **Foreground service and location declarations:** unchanged, nothing new.

## 5. Image slots

Phone screenshots: 5 to 8 (min 2). Candidates come from the store images session (`session_017QrNw9ZGYKofeQAVrtGSY9`), on an artifact. Order: the mountain, the "now" sheet, lifts, meetup or group, the games page, day recording. Yaniv table only if shot with the final card art. אליאס in the Hebrew listing only. The old set in `design/round9/export/store/` is from 2.10.2026 (before the redesign): replace all of it.
Feature graphic and icon: unchanged.

## 6. Release

Production track, **100 percent** rollout (Pini's rule, `docs/PLAY.md`, 26.11.2026), after the console's review. Not tried on a phone. The full `android-qa` run on the final `main` was green (the film-memory item 30 did not show up in that run, but is not solved).
