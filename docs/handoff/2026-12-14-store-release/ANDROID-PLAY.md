# Google Play: release notes for the 14.12.2026 release

DRAFT for Pini. The Hebrew notes of the last release were Pini's own text, so the Hebrew below is a draft to edit. Nothing is sent by anyone but Pini. Store file: `ski-store.aab`, version `AAB_VERSION` (last live: 0.1.1303). Not tried on a phone.

## What a user sees that is new since 0.1.1303 (checked against STATUS log 12 to 14.12)

- "New this season" (`חדש העונה`): the things MTA announced for 2026/27, marked on the mountain. New runs are drawn as approximate routes. New lifts, the carpet and the lighting are being installed, so no text says they run.
- Useful places (toilets, ATMs, parking, help with a 112 dial row) and a link to MTA's live cameras (shown as not live when they are off).
- One movable food map, with chips (All, Village, Mountain).
- A lift's name flag on the mountain, a name pill on the run shelf, an edge chip, and a label on the Kobi side compass.
- Fix: a fresh lift report with every lift closed no longer hides the season countdown.
- Fix: food pins and lift marks no longer drift while you pan the map.
- Games: unchanged (not mentioned).

**Tour:** the self-playing tour of the six announced items (branch `claude/whats-new-android-3`) was NOT on `main` when this was written. If the manager merges it before the build, add the tour line marked (tour) in each language.

## Release notes (limit 500 characters each)

**iw-IL** (draft, about 330)
```
• חדש העונה: מה ש-MTA הכריזה עליו לעונה, מסומן על ההר. מסלולים חדשים מוצגים כתוואי משוער
• מקומות שימושיים: שירותים, כספומט, חניה ועזרה עם חיוג ל-112, וקישור למצלמות החיות של MTA
• מפת אוכל אחת שאפשר להזיז, עם סינון לכפר ולהר
• שם הרכבל מוצג על ההר, וגם בכרטיסי המסלולים
• תיקון: ספירה לאחור לפתיחת העונה לא נעלמת כשכל הרכבלים סגורים
• (סיור) סיור אוטומטי על ההר בחידושים של העונה
```
**en-US** (about 360)
```
• New this season: what MTA announced for 2026/27, marked on the mountain. New runs are shown as approximate routes
• Useful places: toilets, ATMs, parking and help with a 112 call, plus a link to MTA's live cameras
• One food map you can move, with Village and Mountain filters
• Lift names show on the mountain and in the run shelf
• Fix: the season countdown no longer disappears while every lift is closed
• (tour) A tour of this season's new things
```
**ru-RU** (unread by a native speaker)
```
• Новое в сезоне: то, что MTA объявила на 2026/27, отмечено на горе. Новые трассы показаны как приблизительные маршруты
• Полезные места: туалеты, банкоматы, парковки и помощь со звонком на 112, а также ссылка на живые камеры MTA
• Одна карта еды, которую можно двигать, с фильтрами «Деревня» и «Гора»
• Названия подъёмников видны на горе и в списке трасс
• Исправлено: обратный отсчёт до открытия сезона не пропадает, когда все подъёмники закрыты
• (тур) Тур по новинкам сезона
```
Delete the line marked (tour) or (סיור) in each language unless the tour is in the build. Georgian: no notes, as before.

## Unchanged

Data safety, content rating, declarations: no new permission or data type was added in this range (not re-audited here; the manager confirms before submit). Screenshots: no change required.
