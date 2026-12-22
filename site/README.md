# האתר

אתר סטטי בלי שלב בנייה. `index.html` הוא תבנית בלבד, והקוד והנתונים בקבצים נפרדים.

## מבנה

| קובץ | מה הוא |
|---|---|
| `index.html` | המבנה של הדפים (בית, מפה, נקודת מפגש, משחקים, ואודות והגדרות) ושכבת טעינה |
| `vercel.json` | כותרות אבטחה (כולל מדיניות אבטחת התוכן, R-3), `noindex` ומטמון לנתונים. Vercel קורא אותו מתיקיית ה-Root, שהיא `site`; השרת המקומי (`tools/serve.mjs`) שולח את אותן כותרות |
| `app.html` | הקישור הקצר לאפליקציה (`/app`, סבב 28, החלטה 75), לשיתוף: בראשו תגיות התצוגה בעברית (וואטסאפ קורא רק את 300 הקילובייט הראשונים, ובדף של גוגל פליי הן מופיעות אחרי כמגה-בייט), ו-`js/app-link.js` מעביר לגוגל פליי עם `utm_medium=app_link` ו-`utm_source` מ-`?s=` (ברירת מחדל `share`). אייפון ואייפד עוברים ישר ל-App Store (סבב 37), ומחשב נשאר בדף עם שני התגים, בלי מעבר אוטומטי. עיצוב משלו, `css/app-link.css`, ו-`noindex` |
| `privacy.html` | מדיניות הפרטיות (`/privacy`, באנגלית `/privacy#en`). **לא עורכים כאן:** נבנה מ-`docs/PRIVACY.md` בפקודה `python3 tools/build-privacy.py` |
| `sitemap.xml` | **לא עורכים כאן:** נבנה בפקודה `python3 tools/build-sitemap.py` (כל שפה בכתובת משלה, `hreflang`; בדיקה ב-`tests/seo.spec.ts`) |
| `support.html` | דף התמיכה (`/support`, סבב 33), באותה מעטפת של דף הפרטיות ועם `js/privacy.js`. **לא עורכים כאן:** נבנה מ-`support.*` ב-`i18n/strings.json` בפקודה `python3 tools/build-support.py` |
| `og.jpg` | תמונת שיתוף (מקור ב-`../design/round27/og.py`, הפקודה `python3 design/round27/og.py --site`) |
| `og-app.jpg` | The share image of `/app` only (Enamel, 22.12.2026): `../design/enamel/tools/og-app.html` shot at 1200x630, with real screens in `../design/enamel/og-app/`. Bump `?v=` in `app.html` when it changes. `app.html` also shows it to a desktop visitor, with the list of abilities (`applink.f_*`). |
| `favicon.svg`, `favicon-32.png`, `apple-touch-icon.png` | הסמל בלשונית ובמסך הבית: סמל האפליקציה (סבב 9, מס׳ 10), מאותו מקור (`../design/round9/export.py`, הפקודה `python3 design/round9/export.py --site`) |
| `css/site.css` | כל העיצוב. הצבעים מוגדרים כמשתנים ב-`:root` |
| `js/relief.js` | הספרייה `GudRelief`: טעינת מודל הגובה, חישובי גובה ושיפוע, תבליט דו-ממדי ותצוגה תלת-ממדית (three.js) |
| `js/i18n.js`, `js/lang-picker.js` | ארבע השפות: `i18n.js` בוחר שפה (קישור, בחירה שמורה, דפדפן), קובע כיוון וגופנים ומתרגם דף ומשחקים מ-`i18n/*.json`; `lang-picker.js` הוא הבורר בעמוד ההגדרות. הקבצים ב-`i18n/` נוצרים מ-`../i18n/strings.json` בפקודה `python3 tools/build-site-strings.py` (לא עורכים אותם) |
| `js/telemetry.js` | מדידת שימוש (PostHog) ושגיאות (Sentry), בלי פרטים מזהים ועם מתג כיבוי בהגדרות (החלטות 32 ו-37) |
| `js/prefs.js` | ההגדרות של צליל ורטט (`gud-prefs` בזיכרון הדפדפן). נטען ראשון באתר ובכל משחק, ומשתיק צליל או רטט אם כובו |
| `js/app.js` | הסקריפט הראשי: טעינת הנתונים (מודל הגובה ברקע, ו-three.js רק כשנכנסים למפה, R-11), הניווט בין הדפים, המפה הדו-ממדית, פאנל הפרטים, סינון, כרטיס הטיסה וסרטונים |
| `js/account.js` | חשבונות וקבוצות (סבב 12): כניסה, חשבון, מחיקת חשבון, הזמנה וקבוצה, מול השרת (`server/CONTRACT.md`). אורח לא פונה לשרת |
| `js/buildings3d.js` | מבנים בתלת-ממד ב-New Gudauri (POC, החלטה 77): נטען רק עם `?b3d=1`, ורק כשהמצלמה ליד הכפר. הנתונים ב-`data/buildings.json`, נבנים ב-`python3 tools/build-buildings.py` מ-`tools/buildings/`. הפירוט ב-`research/3d-buildings.md`, סעיף 8 |
| `js/vendor/supabase-2.117.2.js` | הספרייה הרשמית של סופבייס (MIT), נטענת רק כשיש חיבור או כשמצטרפים |
| `js/vendor/three-r128.min.js`, `posthog-1.436.1.no-external.js`, `sentry-8.38.0.min.js` | three.js (MIT), PostHog (MIT, הגרסה בלי תוספים חיצוניים) ו-Sentry (MIT), בגרסה נעוצה, מהאתר עצמו ולא משרת אחר (R-3). שדרוג: להחליף את הקובץ ואת השם בקוד |
| `js/privacy.js`, `games/<שם>/game.js` | הסקריפטים של דף הפרטיות ושל כל משחק, בקובץ נפרד, כי המדיניות לא מריצה סקריפט שכתוב בתוך הדף. נבנים בכלים, לא עורכים כאן |
| `img/pini.png` | התמונה ב"מי בנה", מהאתר עצמו ולא מגיטהאב |
| `data/terrain.json` | מודל הגובה (DEM), תמונת התבליט, קווי גובה, סביבה (כפר, כבישים, מים) ופסגות |
| `data/videos-seed.json` | הסרטונים |
| `games/<שם>/index.html` | חמשת המשחקים, כל אחד קובץ אחד. **לא עורכים כאן:** הם נבנים מ-`design/` בפקודה `python3 tools/build-games.py`, שמוסיפה גם קישור חזרה לעמוד המשחקים |
| `games/thumbs/` | תמונות הכרטיסים בעמוד המשחקים |
| `audio/ticket-*.wav` | צלילי כרטיס הטיסה: קריעה, החלקה והנחה. המקורות והרישיונות ב-`design/round7/audio/CREDITS.md`, והקרדיט מוצג בתחתית דף הבית |
| `data/runs-and-lifts.json` | המסלולים והרכבלים, בקואורדינטות `[lat, lon]`, כולל חיבורים ומחקר ההשלמה |

## הרצה מקומית

הנתונים נטענים ב-`fetch`, ולכן צריך שרת. מהשורש של הריפו:

```
npm install
npm start
```

ואז לפתוח את הכתובת `http://127.0.0.1:4173`.

## בדיקות

```
npm run test:quick -- tests/<קובץ>.spec.ts    # מקומית: מה שהשתנה, במצב אחד (אפשר להוסיף -g "<שם>")
npm test                                         # הכל, בארבעת המצבים (איטי בסביבת הענן)
python3 tools/check-site-i18n.py                 # שכל הטקסט מקובץ השפות, והעברית ב-HTML זהה לו
```

בדיקות Playwright בארבעה מצבים: מחשב וטלפון, בהיר וכהה. **הבדיקה המלאה רצה ב-GitHub בכל דחיפה** (`.github/workflows/tests.yml`), ושם ממתינים לה לפני מיזוג. הצילומים נשמרים ב-`test-results/`.

הבדיקות רצות מול `tools/serve.mjs`, ששולח את אותן כותרות כמו Vercel (כולל מדיניות אבטחת התוכן) ודוחס כמו Vercel. כל בדיקה נכשלת על הפרה של המדיניות (`tests/csp-listen.ts`), ו-`tests/csp.spec.ts` עובר על כל הדפים והמשחקים. **מקום חדש שהאתר פונה אליו** (שרת, סקריפט, תמונה, מסגרת) **חייב שורה במדיניות ב-`vercel.json`**, וסקירה של הארכיטקט אם זה שירות חדש.

## האפליקציה בגוגל פליי

השלט "אפליקציה לאנדרואיד" בסוף עמוד השלטים מוביל לגוגל פליי (סבב 26, החלטה 72), עם `referrer` שמזהה התקנה מהאתר (`utm_medium=home_board`). במחשב מתחתיו קוד QR עם `utm_medium=home_qr` (`img/play-qr.svg`, נוצר בפקודה `python3 tools/build-play-qr.py`), ולידו התג הרשמי של גוגל פליי בשפת הדף (`img/badges/play-<שפה>.png`, הקבצים של גוגל כמו שהם, רק בלי השוליים השקופים; לא משנים בהם כלום). באייפון, ובאתר סקי שאין לו את היכולת `app`, השלט לא מוצג.

## אתרי סקי בבדיקה

אתר שמסומן `"hidden": true` ב-`data/resorts.json` (היום Sölden ו-Sella Ronda) לא מוצג למבקר מבחוץ: הוא רואה רק את גודאורי, בלי בורר. הכתובת `?resort=<id>` עדיין פותחת אתר כזה, עם `noindex`. כדי לראות את כולם בבורר: `?preview=1`, שנשמר בדפדפן (`?preview=0` מבטל).

## מדידה מאירופה

בדפדפן שאזור הזמן שלו באירופה, PostHog רץ מהזיכרון בלבד (`persistence: memory`): שום מזהה מבקר לא נשמר, וכל ביקור נספר כחדש (`docs/ARCHITECTURE.md`, מ-5).

## ניווט

שני דפים באותו קובץ: `#home` (ברירת מחדל) ו-`#map`. המפה, והמודל התלת-ממדי בפרט, נבנים רק בפעם הראשונה שנכנסים לדף המפה.

## טיסה וסרטונים

קבצי נתונים בריפו, בלי מסד נתונים ובלי התחברות. האתר מציג אותם לקריאה בלבד.

- **"הטיול שלך"** (`#trip`): טופס שנשמר רק בדפדפן (`localStorage`, המפתח `gud-trip`), והכרטיס בדף הבית נבנה ממנו (`MYTRIP` ו-`TRIPFORM` ב-`js/app.js`). בלי טיול: כרטיס ריק ושלט מצב העונה.
- **חשבונות וקבוצות** (`#signin`, `#account`, `#account/delete`, `#join/<קוד>`, `#group`): `js/account.js`. הכתובות `/j/<אסימון>`, `/join/<קוד>` ו-`/account` מפנות לשם (`vercel.json`). מזהה הלקוח של גוגל לאתר נכנס ל-`GOOGLE_CLIENT_ID` בראש הקובץ.
- הטיסה והשמות של החבר׳ה כבר לא באתר (פיני, 2.10.2026). עותק לבוני הקנבס הישנים ב-`design/data/trip.json`, שלא נפרס.
- `data/videos-seed.json`: סרטונים לפי מסלול, מוצגים כנגן מוטמע (תמונה ממוזערת שנטענת מיוטיוב). נוצר אוטומטית מ-`../tools/videos-curated.json` (ראו `research/videos.md`).

לסרטונים עורכים את `tools/videos-curated.json` ומריצים `python3 tools/build-videos.py`.

## ערכות צבע

כל הצבעים מוגדרים כמשתנים ב-`:root`. מצב כהה מוגדר גם דרך `prefers-color-scheme` וגם דרך `data-theme="dark"`. פני השטח בתלת-ממד תמיד מושלגים, ולכן התוויות בתלת-ממד שומרות על הצבעים הבהירים גם במצב כהה.
