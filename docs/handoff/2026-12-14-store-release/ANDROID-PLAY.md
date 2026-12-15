# Google Play: release notes for the 14.12.2026 release

DRAFT for Pini. The Hebrew notes of the last release were Pini's own text, so the Hebrew below is a draft to edit. Nothing is sent by anyone but Pini. Store file: `ski-store.aab`, version `0.1.1448` built from `6127106b` (15.12.2026 08:28Z; `android` 49495875228 and full `android-qa` 49495875364 green on that SHA; last live: 0.1.1303). It carries the night glow on the lit line (New Goodaura 3), the camera view fix (MATCH_PARENT plus a visible failure panel), the equal menu tiles and the MTA data changes. Pini tried the preview of 0.1.1446 (same code except the night fix): tour centring, night and snow fine; Pini says the live cameras play in the app on his phone (his word, 15.12 ~09:40Z; the message with it was not recorded earlier), so the camera line in the notes stays. Pini decided to upload this file now (15.12 ~09:42Z) and uploads it himself.

## What a user sees that is new since 0.1.1303 (checked against STATUS log 12 to 14.12)

- "New this season" (`חדש העונה`): the things MTA announced for 2026/27, marked on the mountain. New runs are drawn as approximate routes. New lifts, the carpet and the lighting are being installed, so no text says they run.
- Useful places (toilets, ATMs, parking, help with a 112 dial row) and two camera live streams (Soliko, Kudebi) that play inside the app; cameras without a live stream are hidden.
- One movable food map, with chips (All, Village, Mountain).
- A lift's name flag on the mountain, a name pill on the run shelf, an edge chip, and a label on the Kobi side compass.
- Fix: a fresh lift report with every lift closed no longer hides the season countdown.
- Fix: food pins and lift marks no longer drift while you pan the map.
- Games: unchanged (not mentioned).

**Tour:** merged into both builds (manager).

## Release notes (limit 500 characters each)

**iw-IL** (draft, about 330)
```
• חדש העונה: מה ש-MTA הכריזה עליו לעונה, מסומן על ההר. מסלולים חדשים מוצגים כתוואי משוער
• מקומות שימושיים: שירותים, כספומט, חניה ועזרה עם חיוג ל-112
• מצלמות: צפייה בשידורים החיים של סוליקו וקודבי בתוך האפליקציה
• מפת אוכל אחת שאפשר להזיז, עם סינון לכפר ולהר
• שם הרכבל מוצג על ההר, וגם בכרטיסי המסלולים
• תיקון: ספירה לאחור לפתיחת העונה לא נעלמת כשכל הרכבלים סגורים
• סיור על ההר במה ש-MTA הכריזה עליו לעונה 2026/27
```
**en-US** (about 360)
```
• New this season: what MTA announced for 2026/27, marked on the mountain. New runs are shown as approximate routes
• Useful places: toilets, ATMs, parking and help with a 112 call
• Cameras: watch the Soliko and Kudebi live streams inside the app
• One food map you can move, with Village and Mountain filters
• Lift names show on the mountain and in the run shelf
• Fix: the season countdown no longer disappears while every lift is closed
• A tour of what MTA announced for 2026/27
```
**ru-RU** (unread by a native speaker)
```
• Новое в сезоне: то, что MTA объявила на 2026/27, отмечено на горе. Новые трассы показаны приблизительно
• Полезные места: туалеты, банкоматы, парковки, помощь со звонком на 112
• Камеры: прямые трансляции Soliko и Kudebi в приложении
• Одна карта еды, которую можно двигать
• Названия подъёмников видны на горе и в списке трасс
• Исправлено: отсчёт до открытия сезона не пропадает, когда все подъёмники закрыты
• Тур по новинкам 2026/27
```

**ka-GE** (draft by the manager, NOT read by a Georgian speaker; terms taken from the app's own `ka` strings: `ახალი ამ სეზონში`, `სასარგებლო ადგილები`, `ვებკამერები`; about 330; works only if Georgian is added as a Play listing language, which also needs a Georgian title, short and full description)
```
• ახალი ამ სეზონში: რაც MTA-მ 2026/27 სეზონისთვის გამოაცხადა, აღნიშნულია მთაზე. ახალი ტრასები მიახლოებით ტრასებად ჩანს
• სასარგებლო ადგილები: ტუალეტები, ბანკომატები, პარკინგი და დახმარება 112-ზე დარეკვით
• ვებკამერები: Soliko-სა და Kudebi-ის პირდაპირი ეთერი აპლიკაციაში
• ერთი რუკა კვების ობიექტებისთვის, რომელიც შეგიძლიათ გადაწიოთ, სოფლისა და მთის ფილტრით
• ამწეების სახელები ჩანს მთაზე და ტრასების სიაში
• გასწორდა: სეზონის გახსნამდე უკუთვლა აღარ ქრება, როცა ყველა ამწე დაკეტილია
• ტური იმაზე, რაც MTA-მ 2026/27-ისთვის გამოაცხადა
```

## Unchanged

Data safety, content rating, declarations: no new permission or data type was added in this range (not re-audited here; the manager confirms before submit). Screenshots: no change required.
