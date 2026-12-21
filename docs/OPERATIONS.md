# תפעול: השירותים החיים

המסמך של "תשתיות ענן ותפעול" (`docs/TEAM.md`, החלטות 52 ו-53): מה בודקים ואיך, מה עושים כשרכיב נופל, ויומן תקלות ומדידות.

**המספרים, היעדים ומגבלות התוכניות החינמיות** נמצאים ב-`docs/ARCHITECTURE.md`, סעיף 6, ולא מועתקים לכאן. הסיכונים ב-`docs/ARCHITECTURE.md`, סעיף 9 (למשל R-1, R-12). כאן רק מה שנמדד בפועל, ומתי.

**גבולות (מעודכן 6.10.2026, החלטה 66: התפקיד הוא איש DevOps):** קובצי הצנרת (`.github/workflows/`) הוא כותב ומשנה בעצמו, בענף, עד שהריצה ירוקה. בשירותים החיים הוא בודק בלבד: פריסה, מיגרציה, שינוי הגדרות, מחיקה או תשלום רק באישור מפורש של פיני (`CLAUDE.md`). שרשרת השחרור (`android.yml`: חתימה ופרסום) והוספת סוד או הרשאה: קודם סקירה אצל הארכיטקט. תיקון בקוד האפליקציה, האתר או השרת עובר לבעלי התחום; תוכן תסריטי הבדיקה אצל סשן האנדרואיד.

## הרכיבים

| רכיב | איפה | מי מחזיק את הקוד |
|---|---|---|
| האתר | Vercel, הפרויקט `gudauri-ski-trip` (הצוות `pini236s-projects`), תוכנית Hobby. הכתובת: https://gudauri-ski-trip.vercel.app | סשן האתר |
| השרת | סופבייס, הפרויקט `ski-app` (`vanuhuzuhnljvcoihvys`), פרנקפורט, תוכנית חינמית. הפונקציה `api` | סשן השרת |
| המשימה היומית | `.github/workflows/server-keepalive.yml`, כל יום ב-06:17 בשעון גריניץ', כותבת ל-`private.heartbeat` | סשן השרת |
| הבנייה והבדיקות | GitHub Actions: `tests`, `android`, `android-qa`, `server`, `server-keepalive` | לפי התיקייה |
| הקבצים בגרסאות הקבועות | `android-store` (קובץ החנות), `android-preview` (גרסת הבדיקה), `android-qa` ו-`android-qa-branch` (צילומי האמולטור) | סשן האנדרואיד |
| שגיאות | Sentry, הארגון `piniz` (אירופה, `de.sentry.io`): `gudi-android`, `gudi-web` | |
| מדידה | PostHog באירופה, הפרויקט 291066 | |
| חנות | גוגל פליי (בדיקה פנימית וסגורה) | סשן החנויות; לקונסולה אין לי גישה |

## הכלים שיש לי (4.10.2026)

| שירות | יש | אין |
|---|---|---|
| סופבייס | מצב הפרויקט, `SQL` לקריאה, ההמלצות לאבטחה ולביצועים, לוגים של 24 שעות, הפונקציות, המיגרציות | לוח השימוש (תעבורה, משתמשים פעילים בחודש לפי סופבייס, חיבורי זמן אמת בשיא). המשתמשים נספרים ב-`SQL` מ-`auth.users` |
| Vercel | פריסות, שגיאות בזמן ריצה, הגדרות הפרויקט, התיעוד | נתוני התעבורה מול 100GB |
| GitHub | ריצות, משימות, גרסאות קבועות | דקות ושימוש בחשבון (הריפו ציבורי, ולכן חינם) |
| Sentry | בעיות ואירועים, ספירה לפי פרויקט | המכסה של החשבון (מחשבים מספירת האירועים) |
| PostHog | `SQL` על האירועים | דף החיוב |
| גוגל פליי, אפל, קונסולת גוגל | אין | הכל דרך פיני |

**חסר:** שרת MCP אחד בסשן דורש התחברות, ולא נבדק מה הוא.

**קריאת נתוני שימוש (7.10.2026):** הגדרות המדדים ושאילתות לפתיחות, שימוש וחזרה נמצאות ב־[ANALYTICS.md](ANALYTICS.md); הורדות והתקנות שלא נפתחו נבדקות בקונסולת החנות. טבלת הכלים למעלה היא תמונת מצב היסטורית, והחיבור לכל שירות נבדק מחדש בסשן הנוכחי. מפתח משלוח אירועים וכתובת דיווח קריסות אינם הרשאת קריאה: לפני בקשת גישה בודקים חיבורים ואסימונים קיימים, בלי להדפיס את ערכיהם. גישה חסרה מספקים בחיבור מורשה או באסימון בעל הרשאת קריאה מצומצמת בהגדרות הסביבה, ולא בצ'אט או בקוד האפליקציה. בסשן הזה לא נקראו נתוני המדידה או החנות החיים.

## הבדיקה היומית

לפי הלוח ב-`docs/TEAM.md`, "שמירה קבועה". מתחילים מהבדיקה הקודמת (היומן למטה). אין חדש: שורה אחת לסשן המנהל.

1. **סופבייס**
   - מצב הפרויקט: `ACTIVE_HEALTHY`.
   - בשאילתה אחת: גודל מסד הנתונים (`pg_database_size`), משתמשים (`auth.users`, כולל `is_anonymous`), פעילים ב-30 יום (`last_sign_in_at`), קבוצות, חיבורים פתוחים (`pg_stat_activity`), ו-`max(beat_at)` מ-`private.heartbeat`.
   - ההמלצות לאבטחה ולביצועים: רק ממצא שלא ברשימת הצפויים למטה.
   - לוגים של 24 שעות: תשובות 4xx ו-5xx של הפונקציה (`function_edge_logs`), שגיאות ב-`postgres_logs`, וזמני הביצוע (חציון ו-95%).
2. **המשימה היומית:** הריצה המתוזמנת האחרונה של `server-keepalive` הצליחה, ו-`beat_at` עדכני מ-36 שעות.
3. **Vercel:** (פריסות ידניות בלבד מ-2.12.2026, ראו "Deploying the site"; אין פריסה אוטומטית לבדוק) הפריסה האחרונה של הייצור במצב `READY` והיא של ה-sha שביקש פיני; שגיאות בזמן ריצה ב-7 ימים; כמה פריסות ב-24 שעות (מול 100 ביום, ראו "פתוח"); ושהכתובות `/`, `/privacy`, `/account` ו-`/data/runs-and-lifts.json` עונות.
4. **GitHub Actions:** כשלים בענף הראשי מאז הבדיקה הקודמת, לפי תהליך; כשל שחוזר באותו חלק מדווחים לראש האיכות ולסשן המנהל. שלוש הגרסאות הקבועות קיימות ומעודכנות.
5. **Sentry:** בעיות חדשות שלא נפתרו, ומספר האירועים בחודש מול המכסה.
6. **PostHog:** מספר האירועים מתחילת החודש מול המכסה.
7. **מפתחות ותוקף:** הטבלה למטה; תזכורת 30 יום לפני.
8. **עלויות:** כל שינוי בתוכנית או בחיוב.

**ממצאים צפויים בהמלצות של סופבייס** (לא מדווחים): "גישה של אורחים" לשמונה הטבלאות (אורח הוא חבר מלא, `docs/USERS.md`); "טבלאות בלי כללי גישה" בסכמה `private` (רק השרת ניגש); "הגנה מסיסמאות שדלפו" (אין כניסה בסיסמה בכלל); "אינדקסים שלא שימשו" (מעט נתונים עדיין).

## כשמשהו נופל

לכל רכיב: איך יודעים, מה בודקים קודם, מה מותר לי, ומי מתקן. **שבור בייצור, דליפת סוד או סכנה לנתונים:** מיד לסשן המנהל, עם "דחוף" בתחילת ההודעה.

### האתר לא עולה, או פריסה נכשלה
- **איך יודעים:** הכתובת לא עונה 200; פריסה של `main` ב-`ERROR`; שגיאות בזמן ריצה.
- **קודם:** הפריסה האחרונה ומה השתנה בה; האם זו מגבלת הפריסות היומית (הפריסות נדחות ומחכות יום); האם נגמרה התעבורה החודשית (האתר נעצר עד החודש הבא).
- **החזרה לגרסה קודמת** (`rollback`) ב-Vercel היא שינוי בייצור: רק באישור פיני. הפריסה הקודמת התקינה מסומנת שם כמועמדת.
- **מתקן:** סשן האתר, דרך סשן המנהל.

### סופבייס מושהה או לא בריא
- **איך יודעים:** מצב שאינו `ACTIVE_HEALTHY`; מייל מסופבייס; האפליקציה והאתר לא מצליחים להתחבר.
- **מושהה** (שבוע בלי פעילות): ההפעלה מחדש היא פעולה על השרת החי, ולכן פיני מאשר. אחר כך: למה המשימה היומית לא מנעה את זה.
- **לא בריא:** סופבייס מטפל; בודקים את דף המצב שלהם ומעדכנים את סשן המנהל. אין לנו מה לעשות מעבר לזה בתוכנית החינמית.

### הפונקציה `api` מחזירה שגיאות
- **איך יודעים:** תשובות 5xx בלוג, או זמנים חריגים.
- **קודם:** הגרסה הפרוסה (היום 6) מול הקוד בריפו; האם השגיאות התחילו אחרי פריסה; שורת הלוג של כל בקשה (פעולה, תוצאה, זמן). **הלוגים נשמרים יום אחד:** מעתיקים את מה שצריך ליומן כאן לפני שהוא נמחק, בלי מזהים ובלי שמות.
- **החזרה לגרסה קודמת** של הפונקציה היא פריסה: רק באישור פיני, דרך סשן השרת.

### נתוני מזג האוויר ישנים (`/api/weather`)
- **איך יודעים:** `.github/workflows/weather-freshness.yml` (כל שעתיים) קורא את `/api/weather` הציבורי ונכשל, ופותח issue "Weather data on the server is stale", כש-`updated` חסר או ישן משלוש שעות. (עד 25.11.2026 ההתרעה לא הייתה קיימת בפועל: משימת `pg_cron` "מצליחה" גם כש-`fetch_weather` עונה 502, כי `pg_net` לא בודק, וכשל בהבאה משאיר את השורה הישנה.)
- **מה בודקים:** `select status_code, content from net._http_response order by created desc limit 5` (גוף ה-502 כולל `reason`), ולוגי הפונקציה `api` (`fetch_weather`). 25.11.2026: `open-meteo answered 503` כל שעה מ-20.11.
- **מה עושים:** הבאה ידנית היא כתיבה לשרת החי: רק באישור פיני. מפתח `OPEN_METEO_API_KEY` (סוד של הפונקציה, תוכנית בתשלום של Open-Meteo) מעביר ל-`customer-api.open-meteo.com`.

### Lift status stale (`/api/status`, written in English per CLAUDE.md, 12.12.2026)

Rule (not built yet): in December to April, at any hour (the job runs all day since 21.12.2026, before that 04:00 to 13:50 UTC), `updated` of `/api/status` older than 30 minutes is the alert (the job `fetch-status-10min` runs every 10 minutes, so three misses). Check: `select status_code, content from net._http_response order by created desc limit 5` and the `api` logs for `fetch_status` (`nothing readable` means the MTA page changed shape or is unreachable from the edge). The stored answer is kept on failure; clients already treat a report older than 30 minutes as no information. Rollback in `server/README.md`.

### המשימה היומית נכשלה או לא רצה
- **איך יודעים:** ריצה אדומה; או `beat_at` ישן מ-36 שעות. סשן השרת מוסיף (4.10.2026) issue בגיטהאב כשהריצה נכשלת, ותשובה `stale: true` כשעברו יותר מ-36 שעות מהדופק הקודם.
- **מה עושים:** הרצה ידנית מ-GitHub (`workflow_dispatch`) מחזירה את הדופק. זו כתיבה לשרת החי, ולכן רק באישור פיני או בידי סשן השרת.
- **הסכנה:** שבוע בלי פעילות משהה את הפרויקט. גיטהאב מכבה משימות מתוזמנות אחרי 60 יום בלי פעילות בריפו.

### כשל ב-GitHub Actions בענף הראשי
- **מה בודקים:** איזה חלק נכשל, והאם הוא נכשל גם בריצות קודמות. כשל אחד באמולטור יכול להיות של הסביבה, אבל אותו חלק שנכשל שוב הוא באג.
- **מי:** ראש האיכות ובעל התחום, דרך סשן המנהל. אני לא מריץ מחדש ולא משנה תהליכים.
- **הרצה חוזרת באותו קומיט (7.10.2026):** מריצים את העבודות שנכשלו באותה ריצה, כדי להשתמש בקובצי ההתקנה שכבר נבנו; הם נשמרים 14 יום. אם פג תוקפם נדרשת גם בנייה מחדש. החלפת תוצרי הניסיון הקודם מונעת התנגשות בהעלאת התוצאות.
- **אבחון ממוקד בידי בעל התחום:** באנדרואיד בוחרים תרחיש מסוים והפעלה מהירה של גרסת הבדיקה; זו ריצת אבחון שמדלגת על בדיקות הסיום של דיווח הקריסה ופתיחת גרסת השחרור. ההוראות ב־[מדריך בדיקות האמולטור](../app/android/qa/README.md). באתר אפשר לבחור מצב תצוגה, קובץ ובדיקה בתהליך הבדיקות; שמות תוצאות האבחון נפרדים מבדיקות החובה המלאות.
- **איפה הזמן הולך:** בתוצאות האמולטור הקובץ `timings.tsv` מפריד בין ההתקנה, התרחישים ובדיקות הסיום. מודדים ריצה עם מטמון אמולטור חם מול ריצה קרה; ביצירת מטמון ראשונה יש שני אתחולים, ואין להסיק ממנה לבדה שהמטמון אינו מועיל או שכבר הושג קיצור.

### קובץ חסר בגרסה קבועה
- הגרסאות נמחקות ונוצרות מחדש בכל בנייה (R-10), ולכן רגע של 404 בקישור הוא צפוי. חסר יותר מבנייה אחת: לסשן האנדרואיד.

### מכסה מתקרבת (Sentry, PostHog, Vercel, סופבייס)
- מ-80% מהמכסה: לסשן המנהל, עם הקצב והתאריך הצפוי להגיע ל-100%, ומה מייצר את הנפח.
- שגיאה אחת בלולאה יכולה לגמור את המכסה של Sentry ביום: מדווחים מיד.

### מפתח או סוד שדלף
- **דחוף** לסשן המנהל. לא מעתיקים את הסוד לשום מקום. ההחלפה אצל פיני (כספת GitHub, סופבייס, קונסולת גוגל), ואז בדיקה שהשירות עובד.

## מפתחות, תוקף ועלויות

| מה | תוקף או מועד | מצב |
|---|---|---|
| מפתח ההעלאה לגוגל פליי (`ski-app-upload`) | 10,000 ימים מ-1.10.2026 (`docs/PLAY.md`) | תקין |
| מפתח הבדיקה (`ski-app-test`) | נוצר על המק של פיני; תוקף לא רשום בריפו | לבדוק עם פיני |
| הסוד של לקוח האתר בגוגל (בסופבייס בלבד) | בלי תוקף, כל עוד לא מחליפים | תקין |
| המפתח הסודי של אפל לכניסה באתר | פג כל חצי שנה (`server/README.md`) | עוד לא קיים. כשייווצר: תאריך כאן, ותזכורת 30 יום לפני |
| חשבון המפתח של אפל | כ-99 דולר לשנה (`docs/FEATURES.md`) | עוד לא נפתח (החלטות 25, 31) |
| חשבון גוגל פליי | 25 דולר, פעם אחת | שולם |
| `SENTRY_AUTH_TOKEN` בכספת | אסימון אישי של פיני ב-Sentry (`github-android-mapping`), בלי תוקף כל עוד לא מבטלים | תקין (21.10.2026): המיפוי עלה ל-`gudi-android` בבנייה 0.1.287 |
| המשימות המתוזמנות ב-GitHub | נעצרות אחרי 60 יום בלי פעילות בריפו | פעילות יומית; לא בסיכון כרגע |
| דומיין | | אין (החלטה 28) |
| Vercel, סופבייס, Sentry, PostHog, GitHub | חינם | חינם. Vercel Hobby אוסר שימוש מסחרי (R-17) |

## פתוח

1. **Vercel: מגבלת 100 פריסות ביום.** **נסגר ב-2.12.2026 (החלטה 93): אין עוד פריסה אוטומטית, רק ידנית.** היסטוריה: טופל ב-7.10.2026 (ביומן למטה): דילוג כשהתיקייה `site/` לא השתנתה, ופריסה רק ל-`main` ול-`preview/**`. **נשאר לאמת:** שדחיפה לענף של סשן כבר לא יוצרת פריסה, ושדחיפה ל-`main` בלי שינוי ב-`site/` לא נבנית.
2. **אין גיבוי למסד הנתונים** (R-1, המלצה מ-1 בארכיטקטורה). **תהליך מוכן ומכובה (1.11.2026, `.github/workflows/server-backup.yml`, `server/README.md` "גיבוי")**; ממתין לפיני: סוד, מפתח ציבורי ושחזור ניסיון.
3. **אין התרעה שלא תלויה בגיטהאב** על המשימה היומית (R-12). סשן השרת מוסיף issue בכשל ובדיקת 36 שעות. בודק חיצוני חינמי (בדיקת זמינות) דורש חשבון של פיני: המלצה, לא חובה.
4. **אין התרעות מכסה** ב-Sentry וב-PostHog (`docs/ARCHITECTURE.md`, סעיף 6). בינתיים הבדיקה היומית.

## The `/app` share link: a mandatory live service (decision 103, 8.12.2026; written in English per CLAUDE.md)

`https://gudauri-ski-trip.vercel.app/app` (source `site/app.html`, `site/js/app-link.js`) is what Pini shares in WhatsApp and Telegram; it must always work and stay current, whatever happens to the rest of the site (decision 102).
**Daily check (add to the daily list, item 9):** fetch it with `web_fetch_vercel_url` (this container cannot reach `vercel.app` directly) and confirm: status 200; the Google Play badge link (`id=io.github.pini236.skiapp`, with its `referrer`) and the App Store badge link (`id6825506333`, with `ct` once the measurement build is live) are present; `og:title`, `og:description` and `og:image` are present and `og-app.jpg` answers 200; both store pages still exist (a store link that returns 404 means the id changed or the app was removed from the store: tell the manager at once).
**Automated:** a daily GitHub Actions job (DevOps, `app-link-check.yml`) does the same with `curl`, and goes red when any of it fails. A red run is read the same day.
**When something is wrong:** a broken store link or a wrong page is fixed on `main` (the smallest change, `tests/applink.spec.ts` green) and goes live by the manual deploy below; the manager tells Pini the moment it is wrong and when it is fixed. **Never** move, rename or remove `/app` before a replacement already works and Pini has said so (`vercel.json` rewrites included).

## Push to group admins: what CI needs from Pini (architect M-16, 16.12.2026; English per CLAUDE.md)

Nothing here is created by DevOps; Pini does each step, and every secret is added in GitHub, never in chat or the repo.

1. **Android, one new repository secret `GOOGLE_SERVICES_JSON_B64`** (Settings, Secrets and variables, Actions): the Firebase `google-services.json` of the project, base64 on one line (`base64 -w0 google-services.json`; on a Mac `base64 -i google-services.json | tr -d '\n'`). `android.yml` writes it to `app/android/app/google-services.json` in both the preview and the store jobs, only when the secret exists, so builds without it are unchanged. In Google Cloud restrict the key to the Android package `io.github.pini236.skiapp` (and `.test` for the preview) and the signing fingerprints. The Firebase Gradle plugin side belongs to the Android push builder (applied only when the file exists).
2. **iPhone, the App Store provisioning profile must carry Push.** The release job signs by hand with the secret `IOS_PROFILE_BASE64`. A profile keeps the capabilities the App ID had when the profile was made. Push Notifications has been on the App ID `io.github.pini236.skiapp` since 21.10.2026 (`docs/APPLE.md`), so the current profile most likely already grants `aps-environment`; it cannot be read from the repo. `ios-release.yml` now has a gate that, once `Gudi.entitlements` carries `aps-environment`, fails the archive unless the signed app and the embedded profile both say `production` (no-op before that). If it fails: in the Apple developer portal edit the App Store profile (no change needed, only regenerate it), download it, base64 it and replace `IOS_PROFILE_BASE64`. The Live Activity profile is separate and unaffected.
3. **APNs key for the server** (not CI, for the server session): an APNs authentication key (.p8, Keys, Apple Push Notifications service) with its key id and team id, and a Firebase service account for FCM v1; they become Supabase function secrets only with Pini's approval of the server deploy.
4. `env` is `sandbox` only in development builds; TestFlight and store builds use `production`.

## Deploying the site (decision 93, 2.12.2026; written in English per CLAUDE.md)

**There are no automatic deployments.** `git.deploymentEnabled` is `false` in `site/vercel.json`, so a push to any branch, `main` included, creates nothing. The live site changes only when Pini asks, and the manager session (or DevOps, if the manager hands it over) deploys it. Nobody deploys on their own initiative.

1. **Before:** `main` has a green run for the change (CLAUDE.md, "Tests"). Note the full sha of `main` (`git rev-parse origin/main`).
   Then run the map-data gate on that sha: `python3 tools/check-map-data.py` must end with `0 errors` (no invented line can reach a phone through `site/data`; architect 13.12.2026). Never deploy on a red gate.
2. **Deploy:** the Vercel connection, `create_deployment`, `teamId` `team_qwrboMpOhKh3ImqejEGVl7ST`, `requestBody`:
   `{"name":"gudauri-ski-trip","project":"gudauri-ski-trip","target":"production","gitSource":{"type":"github","org":"pini236","repo":"gudauri-ski-trip","ref":"main","sha":"<full sha>"}}`.
   The CLI alternative (a machine with a Vercel login): `vercel deploy --prod` from the **repo root** (the project's Root Directory is `site`; running it inside `site/` doubles the path).
3. **After:** `list_deployments` shows the deployment `READY` with that sha; fetch the live page with `web_fetch_vercel_url` (this container cannot reach `vercel.app` directly) and check what changed; then a log line in `docs/STATUS.md`.
4. **Limit:** Hobby, 100 deployments a day, rolling; canceled and skipped ones count. A refused deployment says `Deployment rate limited`; wait, do not retry in a loop.
5. **Rollback:** unchanged (Pini only, see "When something fails").
6. **Back to automatic deployments:** set `"deploymentEnabled": { "**": false, "main": true, "preview/**": true }` in `site/vercel.json` (the value from 7.10.2026 to 2.12.2026).

Verified on 2.12.2026: a manual production deployment of `main` (03797ff8) created through `create_deployment` while the Git integration was off.

## יומן

- 8.12.2026: **PostHog dashboard "משתמשים אמיתיים" (1140113) showed "Couldn't load this tile" on Pini's phone; not the phone.** PostHog now rejects the `{filters}` placeholder in a SELECT that reads a saved view (`real_events`): "Cannot use 'filters' placeholder in a SELECT clause that does not select from the events ... table"; the tiles had worked since 22.11, only the two tiles without `{filters}` still loaded. Fix: the 14 affected insights now use `timestamp >= {filters.dateRange.from} AND timestamp <= {filters.dateRange.to}` (the dashboard range and a changed range both apply; 79 devices in 30 days, 29 in 7). **Rule for every new SQL insight on a saved view (the "Launch" dashboard too): never `{filters}`, use these two placeholders.** The older dashboard 990610 was unaffected. Details in the 8.12 log of `docs/STATUS.md`.
- 2.12.2026: **Site deployments are manual only (decision 93).** 81 deployments in 24 hours (68 canceled, all from session pushes, `[skip ci]` included) ended in `Deployment rate limited` and held back the share-preview deploy; Pini cancelled the automatic push. `git.deploymentEnabled: false`; the first manual production deploy went through `create_deployment`. The Ignored Build Step idea (`claude/vercel-ignore-docs`) is dropped: canceled and skipped deployments count toward the limit anyway.
- 6.11.2026: **תשתיות: `ios-release.yml` מתקין את פרופיל ה-Live Activity (סוד שביעי)** (באישור הארכיטקט). רק `variant=dayrec` קורא את `IOS_PROFILE_LIVE_BASE64` (נכשל בלעדיו), מתקין את הפרופיל, מוסיף ל-`ExportOptions` את `${BUNDLE_ID}.live` ומוחק בסוף; בנייה רגילה זהה. **נשאר:** יעד ההרחבה והחתימה הידנית שלו ב-`project-dayrec.yml` (סשן האייפון); אחריו ריצה אחת של `variant=dayrec` עד הארכיון בלי העלאה; לא להפעיל `dayrec` לפני שערי פיני (הצהרות, מזהה `.live`, הסוד).

- 6.11.2026: **תשתיות: סרטון להצהרת השירות בחזית ושני שערי חנות** (באישור הארכיטקט, בלי סודות חדשים). הסצנה `dayrecvideo` ב-`android-qa.yml` (הפעלה ידנית בלבד, GPS מומצא) מקליטה מהאמולטור ומפרסמת את התוצר `dayrec-service-video` ל-30 יום; ריצה 221 ירוקה, 1.4MB, להורדה מדף הריצה ב-Actions. שער אנדרואיד (`tools/check-android-store.sh` ב-`android.yml`): נכשל אם `DAYREC_UI` לא כבוי בגרסת החנות או אם `TESTER_EXPORT`/`RAW_LOG_EXPORT` דולקים. שער אייפון (`tools/check-ios-store-binary.sh` ב-`ios-release.yml`, בנייה רגילה): נכשל על `TesterExport`, `RawLogExport`, `DayRecorder` או `allowsBackgroundLocationUpdates` בקובץ. **שמות מוסכמים:** אנדרואיד `TESTER_EXPORT` ו-`RAW_LOG_EXPORT`; אייפון `TesterExport` ו-`RawLogExport`. **נשאר:** בסרטון אין קטע 'מודדים ירידה' (אין נקודת כניסה לבדיקה); השער באנדרואיד ירוץ לראשונה בדחיפה ל-`main`.

מהחדש לישן. מדידות ותקלות. בלי סודות, בלי מזהים של משתמשים ובלי שמות.

- **3.11.2026, `ios.yml` מקבל קלט `variant` (ידני בלבד; `plain` ברירת מחדל), לתנאי 2 של הארכיטקט (מ-13).** ב-`dayrec` XcodeGen רץ עם `project-dayrec.yml`, והשער בודק את ה-`Info.plist` בכיוון `dayrec`. סימולטור בלבד: בלי חתימה, בלי העלאה, בלי שליחה לאפל. נבדק: ריצה 41561100546 (ענף `claude/ops-dayrec-sim`, `variant=dayrec`) ירוקה: בנייה עם `project-dayrec.yml`, שער `dayrec` ובדיקות לוגיקה עברו, וההרצה בסימולטור הסתיימה (18 דקות).
- **2.11.2026, הפרדת קוד יום הגלישה באייפון מבנייה 1.0 (מ-13).** `ios-release.yml` מקבל קלט `variant` בהרצה ידנית בלבד (`plain` ברירת מחדל, `dayrec`); דחיפה ל-`main` בונה תמיד `plain`. ב-`dayrec` XcodeGen רץ עם `project-dayrec.yml`. שער על ה-`Info.plist` של האפליקציה המהודרת (`tools/check-ios-variant.sh`): ב-`plain` נכשל אם יש מצב רקע של מיקום או ההרשאה הזמנית; ב-`dayrec` נכשל אם חסר אחד מהם או שגרסת השיווק 1.0. אותו שער על בניית הסימולטור ב-`ios.yml`. סביבת `ios-release` נשארת מוגבלת ל-`main`. **בנייה של `dayrec` ב-TestFlight לא נשלחת לסקירה של אפל כל עוד בנייה 17 בסקירה** (ובכלל לא בלי תשובת אפל על 1.0). נבדק: ריצת `ios.yml` 41539899606 ירוקה; הארכיטקט אישר.

- **31.10.2026, צנרת האמולטור ב-`main`, וצילומי App Store לאייפון.** (1) שיפורי האמולטור (ניסיון חוזר אחד לכשל תשתית בלבד, בחירת חלקים אוטומטית `auto` לפי `.github/qa-parts.tsv`, זוגות חלקים) מוזגו ל-`main` אחרי ריצה ירוקה (`android-qa`, ריצה 169). (2) `.github/workflows/ios-store-shots.yml` (הרצה ידנית או דחיפה ל-`main` ששינתה את `app/ios/qa/store/store.txt`): בונה את האייפון בסימולטור על `macos-26`, מצלם את הרשימה בשני הגדלים שאפל דורשת (1320 על 2868 ו-1206 על 2622), משטח את ערוץ האלפא (אפל דוחה אותו) ומפרסם תוצר `ios-store-shots` ל-30 יום. אין סודות, אין חתימה והרשאה רק לקריאה. מחכה 30 שניות אחרי ההתקנה, כי בהפעלה ראשונה הסימולטור מציג באנר מערכת. הריצה ארוכה: כ-25 דקות, ובעומס עד 20 דקות המתנה למכונת מק. כשל בשם המכשיר מדפיס את רשימת המכשירים. נבדק בענף: ריצה 4 ירוקה. (3) `dayrec.yml` נסקר לבקשת הסשן שלו: המלצה להצמיד את `actions/checkout` לקומיט.

- **7.10.2026, מדידה והרצות אבחון:** נוספו בקוד ובתהליכים ספירת פתיחה ראשונה, פיילוט הקלטות משחקים בהסכמה נפרדת, שימוש חוזר בתוצרי בנייה בעת הרצת עבודות שנכשלו, ריצות ממוקדות ומדידת זמני אמולטור. ההגדרות ב־[ANALYTICS.md](ANALYTICS.md), [GROWTH.md](GROWTH.md) ובמדריך בדיקות האמולטור. לא נמדד כאן שיפור זמן בריצה חיה, ולא נקראו ספירות משתמשים מהשירותים.
- **7.10.2026, מגבלת הפריסות ב-Vercel (פיני: "יש deployment rate limit, אתה יכול לטפל בזה?").** ב-22 שעות 99 פריסות, 46 מהן של ענפים של סשנים ו-78 מבוטלות; גם פריסה שהבדיקה ביטלה נספרת, כי היא כבר נוצרה. בגלל המגבלה האתר החי נתקע על `cf432f4` (המקרא והתלת-ממד לא עלו), ואחת הפריסות של `main` (`12d4c34`) בוטלה בטעות בגלל החלופה `HEAD^` בפקודת הדילוג. **שונה בהגדרות הפרויקט (סשן המנהל, דרך החיבור ל-Vercel):** (1) "דילוג על פריסה כשהתיקייה לא השתנתה" (`enableAffectedProjectsDeployments`) דלוק, כדי שדחיפה שלא נוגעת ב-`site/` לא תיצור פריסה בכלל; **נבדק: לא מונע פריסה של ענף** (דחיפה של מסמכים בלבד לענף של סשן עדיין יצרה פריסה); (2) פקודת הדילוג משווה לפריסה האחרונה שהצליחה (`VERCEL_GIT_PREVIOUS_SHA`), ובלעדיה בונה, בלי `HEAD^`. אחר כך פריסה ידנית של `main` (`98a0873`) לייצור, באישור פיני, והאתר החי מגיש את המקרא והתלת-ממד. **ואחר כך, באישור פיני:** כלל ב-`site/vercel.json` שמכבה פריסות לענפים של הסשנים: `git.deploymentEnabled` עם `"**": false`, ופריסה רק ל-`main` ולענפים ששמם מתחיל ב-`preview/`. **מי שצריך תצוגה מקדימה לפיני** (למשל לבדיקה בטלפון לפני מיזוג) דוחף את הענף גם בשם `preview/<נושא>`. הבדיקות ב-GitHub לא תלויות ב-Vercel (שרת מקומי, `tools/serve.mjs`).

- **6.10.2026, ריצת האמולטור ב-GitHub Actions (לבקשת פיני, דרך סשן המנהל; קריאה בלבד).** 58 ריצות מ-3.10 עד 6.10 (36 ידניות, 22 מדחיפות ל-`main`): כ-2,260 דקות מחויבות ביחד, חציון 26 דקות לריצה וממוצע 39 (בנייה כ-300, האמולטורים כ-1,890, הפרסום כ-70). המאגר ציבורי, ולכן הדקות בחינם. זמן קיר חציוני 11.5 דקות, מקסימום 63 דקות (ריצות 126 ו-128, כשכמה ריצות רצו יחד). **כשלים:** מתוך 31 ריצות כושלות כמעט הכל כשלי תסריט אחרי שינוי מסך (טקסט או נגיעה שהתסריט מחפש ושינו), ופעם אחת (ריצה 148, החלק `school`) האמולטור לא עלה (הורדת תמונת המערכת נכשלה ו"אין חיבור לפורט 5554"). הכי הרבה כשלים: `run` (10), `home` (8), `phone` (7), `school` ו-`games` (4 כל אחד). **מגבלה:** בתוכנית החינמית של GitHub 20 עבודות במקביל; ריצה מלאה היום היא 17 עבודות (בנייה, 15 אמולטורים, פרסום), ולכן ריצה של ענף יחד עם ריצה של `main` (וגם `tests` ו-`android`) מתנות זו את זו. מפעילים גדולים יותר זמינים רק בתוכנית Team או Enterprise של ארגון, ואין כאלה כאן.

- **5.10.2026, פריסות תצוגה מקדימה ב-`ERROR`** (פיני קיבל כמה התראות בשעה): הסיבה הייתה ההגדרה של סשן המנהל, "לבנות רק כשהתיקייה `site/` משתנה" (החלטה 56). Vercel משכפל את הריפו בעומק קטן, ולכן ה-commit של הפריסה הקודמת לא תמיד נמצא בו (`fatal: bad object`), והפקודה יצאה בקוד 128, ש-Vercel מסמן כשגיאה במקום "דילוג". **תוקן:** כשה-commit הקודם חסר משווים ל-`HEAD^`, וכל שגיאה של `git` נחשבת "לבנות" (קוד 1). נבדק על שכפול בעומק 5. בלי השפעה על הייצור: נכשלו רק פריסות של ענפים, והאתר החי לא השתנה. **לשים לב:** הפקודה בהגדרות הפרויקט ("Ignored Build Step") יוצאת רק ב-0 (דילוג) או ב-1 (בנייה).
- **4.10.2026, בדיקת בסיס** (06:05 עד 06:15 בשעון גריניץ', קריאה בלבד):
  - **סופבייס:** `ACTIVE_HEALTHY`, פוסטגרס 17. מסד הנתונים 12MB. 3 משתמשים (אחד אורח), כולם פעילים ב-30 יום. 2 קבוצות, 2 חברויות, 21 שורות ביומן הפעולות. 13 חיבורים פתוחים מתוך 60. הפונקציה `api` בגרסה 6: 43 קריאות ב-24 שעות, 42 עם 200 ואחת 403 (בשעת בדיקה של סשן השרת), בלי 5xx; זמן ביצוע: חציון 413ms, 95% ב-1,181ms, מקסימום 1,688ms. שגיאה אחת ב-`postgres_logs` באותה שעה. ההמלצות: רק הצפויים (למעלה). הדופק האחרון: 3.10, 23:30.
  - **המשימה היומית:** הריצה המתוזמנת האחרונה 3.10 ב-11:41 (היעד 06:17, איחור של כחמש וחצי שעות), הצליחה. הריצה של 4.10 עוד לא הגיעה בזמן הבדיקה.
  - **Vercel:** הפריסה האחרונה של `main` במצב `READY`. אין שגיאות בזמן ריצה ב-7 ימים. `/` ו-`/privacy` עונות 200 בכ-0.4 שניות; `/account` מפנה (307) ל-`/#account/delete`; `/data/runs-and-lifts.json` עונה 200; `/api/status` עונה 404 (צפוי: אין עדיין רכיב, R-5). **131 פריסות בכ-14 שעות** (פתוח, 1).
  - **GitHub Actions בענף הראשי:** `tests` ו-`android` ירוקים בריצה האחרונה. `android-qa` אדום בארבע מהריצות האחרונות (102, 97, 96, 88); בריצה 102 נכשל רק החלק `status` ועשרה חלקים עברו. `server` נכשל פעם אחת (ריצה 64) ועבר אחריה. הגרסאות הקבועות: `android-store` ו-`android-preview` ב-0.1.111, `android-qa` מ-4.10.
  - **Sentry:** 56 אירועים ב-30 יום, כולם ב-`gudi-android`; ב-`gudi-web` אפס. שתי בעיות פתוחות: `GUDI-ANDROID-1` (אירוע בדיקה מכוון מהאמולטור, 54 אירועים, אחד לכל ריצה) ו-`GUDI-ANDROID-2` (תוקן ב-2.10 לפי `docs/STATUS.md`, אבל לא סומן כפתור ב-Sentry).
  - **PostHog:** 3,601 אירועים ו-183 אנשים מ-28.9 (כולל האמולטור וגרסאות בדיקה).
- **21.10.2026, `ios.yml` ו-`ios-release.yml` נסקרו וכתבו (DevOps, החלטה 66).** `ios.yml` (`macos-26`, Xcode 26.6, XcodeGen נעוץ עם sha256 שמכשיל על גיבוב ריק או שגוי): אפליקציה 4:19 דקות, לוגיקה 1:20. `ios-release.yml` (חתימה והעלאה ל-TestFlight, סביבה `ios-release` מוגבלת ל-`main`, נסקר ואושר בארבעה תנאים אצל הארכיטקט): ריצה 1 על `main` (22.10.2026, 3:55 דקות) הצליחה. **עלות:** דקות macOS חינמיות כל עוד הריפו ציבורי; אם הריפו יהפוך לפרטי, דקת macOS נספרת פי 10 מול Linux ותוכנית חינמית תיגמר מהר. **תוקף:** תעודת ההפצה והפרופיל פגים אחרי שנה (`docs/APPLE.md`, 4.2), ואז מחליפים ומעדכנים שלושה סודות בסביבה.
- **22.10.2026, השיפורים של האמולטור מעל הגרסה של `main` (DevOps).** הענף הקודם (`claude/ops`, 6.10.2026) לא מוזג, כי סשן אחר מיזג בינתיים גרסה משלו (מטמון אמולטור נקי, תוצרים להרצה חוזרת, החלטה 70) והקובץ התנגש בשבעה מקומות. נשארו מהענף הקודם ונבנו מחדש מעליה: **ניסיון חוזר אחד לכשל תשתית** (`UNSTABLE`), **בחירה לפי קבצים** (`auto`) ו**איחוד שלושה זוגות של חלקים קצרים** (12 אמולטורים במקום 15). **לא נבנו מחדש:** בניית גרסת השחרור במקביל לבניית הניפוי (בגרסה של `main` שתיהן בעבודה אחת, 4.6 דקות במקום 2.2; הרווח כשתי דקות לריצה, והמחיר שכפול של עבודת האמולטור כולה), ופעולה מקומית משותפת (`qa-part`), כי בגרסה של `main` יש שלבי מטמון שלא כדאי לפצל. **ממצא שנשאר:** `phone` לבדו הוא החלק הארוך (8 עד 11.5 דקות, אצל סשן האנדרואיד).


## האצת ריצת האמולטור (DevOps, 24.11.2026, לבקשת פיני דרך סשן המנהל)

**מדידה (ריצה 382 בענף, 24.11.2026):** הבנייה 7.4 דקות; `redesign` 31.5 דקות (אמולטור 29.4); `redesign2` 22 דקות (אמולטור 20.6); הפרסום 1 דקה; סך הכל כ-40. הצוואר הוא `redesign`. הכנת האמולטור (התקנת SDK ושחזור התמונה השמורה) 1 עד 1.7 דקות לכל חלק. ריצה על `main` בלי חלקי `redesign` (ריצה 378) כ-22 דקות.

| # | שינוי | חיסכון צפוי | מי | סקירת ארכיטקט |
|---|---|---|---|---|
| 1 | ניסיון חוזר לכל החלק רק כשהכשל הוא של האמולטור (ANR של חלון המערכת, adb שאיבד את המכשיר, התקנה), עם סימון UNSTABLE, ובלי כשל של האפליקציה ביומן; לא אחרי 20 דקות (`.github/scripts/qa-attempt.sh`, **בענף `ops-qa-speed`**) | מונע ריצה מחדש של 20 עד 40 דקות בכשל כזה | DevOps | כן (שינוי בתהליך הבדיקה) |
| 2 | פיצול `redesign` לשלושה חלקים של עד 15 דקות (`redesign`, `redesign2`, `redesign3`): דורש שהמבצע יפצל את התסריט ב-`app/android/qa/run.sh`; אז תוספת שורה ל-`qa-plan.py` ולרשימת המותר, ותקרת 40 דקות לכולם | הריצה כולה מ-40 ל-כ-25 דקות | המבצע (run.sh), DevOps (צנרת) | לא |
| 3 | הכנה לפני כל חלק: סגירת חלונות מערכת, המתנה לעומס נמוך, בדיקת מוכנות של המסך הראשון לפני הנגיעה הראשונה | פחות כשלים של "נגיעה ראשונה נבלעה" (הסיבה העיקרית לניסיונות חוזרים) | המבצע (run.sh; חלק כבר קיים: ההמתנה לעומס) | לא |
| 4 | בענף רק החלקים שהקבצים שהשתנו נוגעים בהם (כבר קיים: `auto` ו-`qa-parts.tsv`); ריצה מלאה ב-`main`. **החלטה פתוחה:** חלקי `redesign` לא רצים ב-`main`/`all` (החלטה מ-24.11.2026) ועכשיו הם חלק מהחנות | `main`: 22 דקות אם נשארים מחוץ; כ-40 אם נכנסים | מנהל, ארכיטקט | כן |
| 5 | מטמון של התקנת SDK (emulator ותמונת המערכת), במקום להתקין בכל חלק | 1 עד 1.7 דקות לכל חלק | DevOps | לא |
| 6 | הרצה חוזרת של חלק שנכשל בלבד: כלי GitHub "Re-run failed jobs" כבר עושה זאת (הפרסום מורכב מהחלקים של אותה ריצה) | חלק אחד במקום הכל | מי שמפעיל | לא |

**סקירת כל הצנרת (24.11.2026):** `docs/CI-AUDIT.md`: טבלה לכל workflow, ממצאים, יעד מספרי וסדר יישום.

## גיבוי חזרה מהחנות לפני העיצוב (24.11.2026)

- **הקומיט:** `de070d61d13e3f266980e060b7eda17a082f7eae`, האחרון של החנות לפני העיצוב החדש. אין תג (דחיפת תג מהסשן חסומה; הארכיטקט אישר SHA במקום תג, f70d9478).
- **הוכחה:** `android-store-smoke`, ריצה 4, `mode=rollback`, `ref` זה, `version_code` 1000: חבילת חנות נבנתה, ו-`versionCode` שנבנה שווה לקלט. נחתם במפתח ניפוי; לא הועלה.
- **חזרה בפועל:** הדרך היא revert ב-`main` דרך `android.yml` (מספר ריצה חדש הוא `versionCode` גבוה); לבנות מאותו SHA רק כשצריך, עם `versionCode` מעל מה שבחנות באותו רגע; בלי force-push ל-`main`.

## רשימת שחרור: לפני כל העלאה לחנות (הארכיטקט, d696a6ae, 25.11.2026)

הבדיקות בדחיפה מצומצמות לפעילות העיקרית (פיני, 25.11.2026); לכן לפני כל העלאה לחנות:
1. **אנדרואיד (aab לגוגל פליי):** ריצה ידנית של כל חלקי `android-qa`, כולל `redesign*` ו-`storesmoke` (התקנה נקייה של בניית החנות, נחתמת במפתח ניפוי בלבד; משלים את `android-store-smoke` ואינו מחליף אותו) (`scenario` ברשימה, או לפי חלק), **ירוקה על אותו קומיט** שממנו נבנה ה-aab. חלק אדום חוסם עד תיקון או החלטה מפורשת של פיני.
2. **אייפון (`ios-release`) (החלטה 111, 15.12.2026; English per CLAUDE.md):** a green `iOS` push run on `main` on the release commit, or on an ancestor where only docs, design, research and Markdown differ (the job "App build" must have run and passed: Linux logic tests, gates, simulator build and app tests, about 30 to 40 minutes end to end). `ios-release.yml` looks it up itself and records the run id in the summary; it fails otherwise. The full `shots=all` run (about 2.5 hours) is no longer a release condition; it stays a by-hand run for the design review (recommended weekly).
3. עשן `android-store-smoke` ושער החנות כרגיל.
4. **Site deployed? (architect, 2.12.2026, decision 93; English per CLAUDE.md):** the site is deployed by hand, so before any store upload or submission that depends on a site file (Kobi pictures by `rev`, `site/data` the apps download, peak data, `/privacy` and the App Privacy label) the manager deploys `main` to production and checks that the latest production deployment is `READY` and carries the sha with the change ("Deploying the site"). An app that expects a new `rev` from an old site falls back to live mode. CI site tests run on a local server and are not affected.
5. **המלצה (לא תנאי):** ריצה מלאה אחת בשבוע, גם בלי שחרור, כדי לתפוס התדרדרות מוקדם.

**Gate widened (decision 112, 15.12.2026):** `ios-release.yml` runs `tools/check-ios-release-gate.sh`: the newest `ios.yml` run in this repo (not a fork; push or manual; on `main` or `claude/*`; success) whose job "App build" and its steps "Build for the simulator" and "App tests" all succeeded, on a commit whose diff to the release commit is only docs, design, research or Markdown (`tools/check-ios-same-code.sh`; ancestry not needed, workflows and strings count as code). A branch push run only compiles (app tests skipped), so it never counts; a manual run (`shots=<part>`) or a `main` push run does. The release summary names the run id, event, branch and both commits. **TestFlight gate (decision 111, architect 15.12.2026):** a green `iOS` push run on the release commit (same-code allow-list), the symbols upload, `shots=<part>` runs looked at for every changed part, Pini's TestFlight pass (cold start, both stages pan and pinch, the changed screens, a recording start and stop, one game, background and back), manual phased release with pause on a new fatal issue. `shots=all` is a manual tool. The release record lists the shots run ids. The `gates` job of every `iOS` run also runs `tools/check-ios-isolation.sh`, which since 15.12.2026 fails on a new system delegate or callback (`locationManager`, `urlSession`, `userNotificationCenter`, `authorizationController`, `presentationAnchor`, `productViewController`, `webView`, ...) declared in a `@MainActor` file without `nonisolated`; the reviewed existing ones are in `tools/ios-isolation-baseline.txt`, and a new one needs a row in `app/ios/qa/system-boundaries.md`.


## iOS Mac runners: measurement of 1.12.2026 (DevOps, written in English per CLAUDE.md)

Zero-cost question (standard macOS runners are free on this public repo; nothing is bought). Read-only measurement of the last 24 h of `ios.yml` (156 runs, 312 `macos-26` jobs). `ios.yml` is unchanged; Pini decides on 2.12.2026 after a night of runs.

- **Queue wait** (job created to started), 133 app jobs that started: median 0.1 min, p75 0.1, p90 5.1, worst 10.1. Queue is not the main cost; 22 app jobs ended "cancelled", 16 of them never started (no steps).
- **Run time:** push app job (compile only) median 4.0 min (max 20.8); manual run (simulator, shots, tests) median 21.0 min (max 47.2). The manual run length is the cost.
- **macos-15 probe** (throwaway run 46764129162): started in 3 s while `macos-26` waited 7.5 min in the same minute, but its image has Xcode only up to 26.3 (iOS 26.0 to 26.2 runtimes), not the pinned `Xcode_26.6`. Possible only for a compile-only push check with an older SDK, and only if the architect accepts it.
- **Duplicates:** 81 SHAs had a started app job; 38 of them had both a push run and a manual run (the push runs on those used 134 of 513 push Mac minutes; manual runs used 1,196 min in total).
- Proposals: (a) fan-out of the manual run to three jobs, see `docs/handoff/2026-12-02-ios-fanout/PROPOSAL.md` (for the architect, no code on `main`); (b) optional `macos-15` compile-only push check; (c) builders do the manual run only and push UI branches with `[skip ci]`.

## iOS simulator app for Pini's Mac (DevOps, 3.12.2026, written in English per CLAUDE.md)

`.github/workflows/ios-simulator-app.yml`, manual dispatch only: builds the Release configuration for the iOS Simulator (arm64 and x86_64), runs the no-test-bundle check, zips `Gudi.app` and uploads it as the artifact `gudi-simulator` (7 days). No signing, no secrets, nothing sent to Apple; not a gate and not part of any release. The run summary prints the Xcode and SDK version, the minimum simulator runtime and a five-line how-to in Hebrew. Dispatch: `gh api -X POST repos/pini236/gudauri-ski-trip/actions/workflows/ios-simulator-app.yml/dispatches -f ref=main`.
Note: any file outside docs, design, research and Markdown that changes after the green push run (this workflow file included) means the next release waits for the push run of the new commit (same-code gate, decision 111).
