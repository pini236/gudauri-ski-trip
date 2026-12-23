# גודאורי 2027: אתר ההיערכות

אתר היערכות לחופשת הסקי בגודאורי, גאורגיה (טיסה ב-10.1.2027), בשבילי ובשביל החברים.

- **האתר החי ב-claude.ai:** https://claude.ai/artifact/1uDUdt45A2c77zooPZBGYK
- **קנבס העיצוב:** https://claude.ai/artifact/TVdeDbFBhvFDZdhCKjcys4

## מה יש כאן

| תיקייה | מה בה |
|---|---|
| [`site/`](site/) | האתר עצמו, בארבע שפות: `index.html`, `css/`, `js/` (`i18n.js` בוחר שפה ומתרגם, `telemetry.js` מדידה ושגיאות, `snow.js` השלג על השלטים והכרטיסים), `i18n/` (קבצי השפה, נוצרים מ-`i18n/strings.json`), `data/` (הנתונים כקבצי JSON; `data/resorts.json` היא רשימת אתרי הסקי, וכל אתר מלבד גודאורי בתיקייה `data/resorts/<id>/`, החלטה 68) ו-`img/pano/` (בתוכה `soelden/` לאתר השני) (הנוף מהכפר, שבע שעות ביום בשני רוחבים). `audio/` הם צלילי כרטיס הטיסה. `games/` הם המשחקים, שנבנים מ-`design/` (ראו למטה) |
| [`app/android/`](app/android/) | אפליקציית האנדרואיד החדשה, נייטיב מלא (Kotlin עם Jetpack Compose, המפה ב-OpenGL ES 3). המפה, המשחק הראשון, דף הבית, "הטיול שלך", כניסה וקבוצות (מול השרת), בארבע שפות; נשארו המשחקים הנוספים, נקודת המפגש ומצב הרכבלים (`docs/STATUS.md`, שלב 13). משתמשת בנתוני האתר לקריאה בלבד. התכנון ב-[`docs/APP-NATIVE.md`](docs/APP-NATIVE.md); גרסת האייפון תהיה ב-`app/ios/` |
| [`server/`](server/) | השרת (Supabase): מבנה הנתונים וההרשאות, והשרת עצמו, פונקציה אחת ב-`TypeScript` עם כל הפעולות של החשבונות והקבוצות (החלטה 40), והבדיקות. הפרויקט פועל. ההסבר ב-[`server/README.md`](server/README.md), ואיך מדברים איתו (לכל אפליקציה ולאתר) ב-[`server/CONTRACT.md`](server/CONTRACT.md) |
| [`chatgpt/`](chatgpt/) | התיקייה שעליה עובד ChatGPT: אפליקציית האנדרואיד שלו (`chatgpt/android-native/`), להשוואה. Claude לא נוגע בה |
| [`i18n/`](i18n/) | ארבע השפות (עברית, אנגלית, רוסית, גאורגית): מילון מונחים ושמות המסלולים בכל שפה (`glossary.md`), כל המחרוזות של האתר בקובץ אחד (`strings.json`), דף החנות ברוסית ובגאורגית, ובדיקה (`python3 i18n/check.py`). הרוסית והגאורגית לא נבדקו על ידי דובר, ולפי החלטה 39 לא מחכים לזה (הסימון `check` בקובץ נשאר מידע). מחובר לאתר, למשחקים ולאפליקציה |
| [`tools/`](tools/) | כלים: `build-videos.py` בונה את קובץ הסרטונים ואת `research/videos.md` מ-`videos-curated.json`. `build-games.py` מעתיק את המשחקים שאושרו לאתר. `build-app-data.py` מעתיק את נתוני האתר לאפליקציות, לקריאה בלבד. `build-site-strings.py` בונה את קבצי השפה של האתר (`site/i18n/`) מ-`i18n/strings.json`, ו-`check-site-i18n.py` בודק שאין באתר טקסט בלי מפתח. `build-privacy.py` בונה את דף הפרטיות (`site/privacy.html`) מ-`docs/PRIVACY.md`, ו-`build-support.py` את דף התמיכה (`site/support.html`) מהמפתחות `support.*` ב-`i18n/strings.json`. `build-sitemap.py` בונה את `site/sitemap.xml` (כל שפה בכתובת משלה, עם `hreflang`). `build-resort.py` בונה אתר סקי נוסף מהמפה הפתוחה וממודל גובה, לפי קובץ ב-`tools/resorts/` (החלטה 68; דורש numpy, Pillow ו-scikit-image, ו-tifffile למודל גובה לאומי). **התהליך המלא לאתר חדש:** `.claude/skills/new-resort/SKILL.md`. ב-Sella Ronda: בחירת אזור מתוך Dolomiti Superski, הסרת שמות הסבבים, מסלול לפי שם, צבע מהרשימות הרשמיות (`research/resorts/sellaronda-official.json`) ומודל הגובה TINITALY של 10 מ׳. בקובץ ההגדרות גם מאגר רכבלים רשמי, אם יש (`lift_registry`, ב-Sölden של Land Tirol), וצעד הרשת לתלת-ממד (`mesh_stride`). **`tools/dayrec/`:** אלגוריתם הייחוס ליום הגלישה (החלטה 76): מנתח, מנוע רגעים, ערכי בדיקה ב-`tools/fixtures/dayrec-*`, והפירוט ב-`tools/dayrec/README.md`. `build-buildings.py` בונה את `site/data/buildings.json` למבנים בתלת-ממד (החלטה 77, מאחורי `?b3d=1`) |
| [`.claude/`](.claude/) | הכנת סשן בענן: התקנת כלי הבדיקה של האתר ושל ערכת הפיתוח של אנדרואיד (`hooks/session-start.sh`) |
| [`.github/workflows/`](.github/workflows/) | בדיקות האתר (`tests.yml`), בנייה וחתימה של אפליקציית האנדרואיד (`android.yml`), בדיקות השרת (`server.yml`) והמשימה היומית של השרת (`server-keepalive.yml`), בדיקות האייפון (`ios.yml`), חתימה והעלאה ל-TestFlight (`ios-release.yml`), צילומי החנות של האייפון בהפעלה ידנית (`ios-store-shots.yml`) ובדיקת אלגוריתם הייחוס (`dayrec.yml`). כל אחד רץ רק כשהתיקייה שלו משתנה |
| [`tests/`](tests/) | בדיקות Playwright. רצות אוטומטית בגיטהאב בכל דחיפה, בארבעת המצבים (`.github/workflows/tests.yml`) |
| [`research/`](research/) | כל המידע שנאסף: מסלולים, רכבלים, המסלולים החסרים, מקורות, ציוד, פרומפטים, ונותני שירות בגודאורי (`providers.md`) |
| [`docs/`](docs/) | סטטוס עבודה, כולל מי עובד על מה עכשיו ([`STATUS.md`](docs/STATUS.md); ההיסטוריה ב-[`STATUS-ARCHIVE.md`](docs/STATUS-ARCHIVE.md)), הוראות לכל שלב ([`HANDOFF.md`](docs/HANDOFF.md)) מפרט הפיצ'רים ([`FEATURES.md`](docs/FEATURES.md)) ורעיונות לעתיד ([`ROADMAP.md`](docs/ROADMAP.md)), ויישור הקו בין האתר, האפליקציות והשרת ([`PARITY.md`](docs/PARITY.md)). מבנה המערכת והחלטות טכניות: [`ARCHITECTURE.md`](docs/ARCHITECTURE.md), של ארכיטקט המערכת ([`ROLE-ARCHITECT.md`](docs/ROLE-ARCHITECT.md)), והצוות המקצועי ומי פעיל בו עכשיו ([`TEAM.md`](docs/TEAM.md)). תפעול השירותים החיים, מה עושים כשמשהו נופל, ויומן תקלות: [`OPERATIONS.md`](docs/OPERATIONS.md). תכנון לסשנים נפרדים: האפליקציה המקורית החדשה ([`APP-NATIVE.md`](docs/APP-NATIVE.md)) משתמשים, חיבור וקבוצות ([`USERS.md`](docs/USERS.md)) והצמיחה ([`GROWTH.md`](docs/GROWTH.md)). גוגל פליי ([`PLAY.md`](docs/PLAY.md)), אפל ו-App Store ([`APPLE.md`](docs/APPLE.md)) ומדיניות הפרטיות ([`PRIVACY.md`](docs/PRIVACY.md), טיוטה) |
| [`design/`](design/) | העיצובים: הסקיצות הראשונות, השפה המאוחדת, קבצי הקנבס, תצוגות מקדימות וצילומי מסך |
| [`design/new-goodaura-film/`](design/new-goodaura-film/) | קוד המקור של סרטון הגלישה במסלול New Goodaura (הסרטון עצמו לא בריפו) |

## מה האתר עושה

- **דף בית:** הנוף האמיתי מעל New Gudauri, מרונדר ממודל הגובה (`design/round3/panorama.py`), שמשתנה לפי השעה בגודאורי: בוקר, צהריים, שעת זהב, שקיעה ורודה ולילה עם כוכבים ואורות בכפר. כרטיס הטיסה כמו כרטיס עלייה למטוס: כרטיס הלוך וכרטיס חזור שלמים, אחד מאחורי השני, שמתחלפים בנגיעה, וספח עם ספירת ימים שנתלש בנגיעה, עם צלילים ורטט. בלילה הכרטיס כהה עם הדפס זוהר. ורשימת החברים. שלט הכוונה לחלקי האתר.
- **מפת מסלולים:** מודל תלת-ממדי של ההר האמיתי ומבט על עם תבליט וקווי גובה. כל המסלולים והרכבלים לפי המפה הרשמית של MTA. לחיצה על מסלול צובעת אותו ואת פני השטח סביבו לפי השיפוע מלמעלה למטה ופותחת פרטים: אורך, גבהים, פרופיל גובה עם גרירה, "מה מחכה לך", השוואה, חיבורים, מקור, רמת ודאות, סרטונים וטיסה במורד המסלול בתלת-ממד, עם נקודה ופס מיקום על המפה. לכל מסלול יש קישור ישיר לשיתוף (`#map/run/<שם>`).
- **מצב רכבלים:** מה פתוח עכשיו, מתוך `/api/status` (פונקציה שתיכתב כשהדף של MTA יעבוד בדצמבר). עד אז, ובכל פעם שאין נתון עדכני, שלטים מושלגים ו"אין מידע". לא מנחשים.
- **נקודת מפגש:** מתחילים בלי בחירה, ובוחרים תחנת רכבל, יום ושעה (ומבטלים בכפתור, בשטח ריק או בסיכה), ומקבלים כרטיס מפגש, דרכים להגיע אליה, ושיתוף לקבוצה בוואטסאפ, בתמונה או בקישור (`#meet/...`). בלי מסד נתונים.
- **משחקים** (`#games`): חמשת המשחקים, כל אחד בעמוד משלו (`site/games/<שם>/`): הירידה של החבר׳ה, בית הספר לסקי, שלג טרי, איחוד כדורי שלג וקרב כדורי שלג. השיאים נשמרים רק בדפדפן.
- **מדיניות פרטיות** (`/privacy`, באנגלית `/privacy#en`): נבנית מ-`docs/PRIVACY.md`, עם קישור מדף הבית ומעמוד האודות.
- **תמיכה** (`/support`, סבב 33): כתובת לפנייה, "אנחנו לא אתר הסקי" וחמש שאלות נפוצות בארבע השפות; ה-`Support URL` של App Store. קישור מעמוד האודות.
- **אודות והגדרות** (`#about`): צליל, רטט, מצב תצוגה ואיפוס שיאים (חלים גם על המשחקים, דרך `site/js/prefs.js`), מי בנה את האתר, וכל הקרדיטים והרישיונות.
- **יום ולילה:** כפתור עם שלושה מצבים, אוטומטי (לפי השעה והשקיעה בגודאורי), יום ולילה, ושעון גודאורי לידו. הבחירה נשמרת בדפדפן. גם ההר בתלת-ממד מואר לפי השעה: שמש וצל אמיתיים, שקיעה ואור ירח.

## מדידת שימוש ובדיקות

[לוח PostHog](https://eu.posthog.com/project/291066/dashboard/990610) מודד פתיחות ושימוש; הורדות והתקנות מהחנות נבדקות ב־Google Play Console. [הגדרות המדדים והשאילתות](docs/ANALYTICS.md). הקלטת Sentry באנדרואיד היא בהסכמה נפרדת, כבויה כברירת מחדל ומוגבלת למסכי משחקים; המפה ומידע אישי אינם מוקלטים.

תהליכי הבנייה והאמולטור תומכים בהרצת חלק שנכשל, שימוש ב־APK שכבר נבנה ומצב אבחון ידני. [תיעוד CI ו־Replay](docs/handoff/2026-10-06-observability-ci/README.md).

## להריץ מקומית

הנתונים נטענים ב-`fetch`, ולכן צריך שרת מקומי. אין שלב בנייה.

```
npm install
npm start
```

ואז לפתוח את הכתובת `http://127.0.0.1:4173`.

**בדיקות:** הבדיקה המלאה (ארבעת המצבים) רצה ב-GitHub בכל דחיפה. מקומית רק מה שהשתנה, במצב אחד: `npm run test:quick -- tests/<קובץ>.spec.ts` (אפשר להוסיף `-g "<שם>"`); `npm test` מריץ הכל בארבעת המצבים, וזה איטי בסביבת הענן. בדיקות השפות: `python3 i18n/check.py` ו-`python3 tools/check-site-i18n.py` (רצות גם ב-GitHub).

**משחקים:** המקור של כל משחק ב-`design/games/` (ומשחק הגלישה ב-`design/round4/game/`). אחרי כל שינוי במשחק, מעתיקים אותו לאתר:

```
python3 tools/build-games.py
```

- המודל התלת-ממדי טוען את three.js r128 מהאתר עצמו (`site/js/vendor/`). אם הוא לא נטען, האתר עובר אוטומטית למבט על.
- הגופנים נטענים מ-Google Fonts: Karantina ו-IBM Plex Sans Hebrew בעברית, ובשפות האחרות Oswald (כותרות ברוסית), Noto Sans Georgian ו-IBM Plex Sans (החלטה 36).

## פריסה ב-Vercel

אתר סטטי, בלי בנייה:

- **Framework Preset:** Other
- **Root Directory:** `site`
- **Build Command:** ריק
- **Deployment:** manual only (decision 93, 2.12.2026): `git.deploymentEnabled` is `false` in `site/vercel.json`; the manager session deploys on Pini's word, see `docs/OPERATIONS.md`, "Deploying the site".

**נתונים:** "הטיול שלך" נשמר בדפדפן בלבד (`gud-trip`), ודף הבית מציג את הכרטיס של מי שמסתכל או כרטיס ריק. הטיסה והשמות של החבר׳ה ירדו מהאתר (החלטה 27, סבב 12); עותק לקנבס ב-`design/data/trip.json`. הסרטונים ב-`site/data/videos-seed.json`. האתר מציג אותם לקריאה בלבד, ולעדכון עורכים את הקובץ ועושים commit. הפריסה ב-Vercel אוטומטית בכל מיזוג ל-`main`. התחברות ומסד נתונים הם רעיון לעתיד (`docs/ROADMAP.md`).

## נתונים ורישיונות

- **מסלולים, רכבלים, כפר, כבישים ופסגות:** © OpenStreetMap contributors, ברישיון ODbL.
- **גבהים ותבליט:** AWS Terrain Tiles (Terrarium), בעיקר SRTM.
- **שמות וצבעים של מסלולים:** לפי המפה הרשמית של MTA (Mountain Trails Agency). המפה עצמה היא יצירה מוגנת ולא נשמרת כאן.
- **גופנים:** SIL Open Font License. **three.js:** MIT.

פירוט מלא ב-[`research/sources.md`](research/sources.md).
