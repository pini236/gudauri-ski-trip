# השרת: Supabase

השרת של שלב 13.5: חשבונות, קבוצות, הזמנות, טיסות, מפגשים ושיאים. המפרט ב-`docs/USERS.md`, וההחלטות ב-`docs/STATUS.md` (26 עד 28, 34, 40). **איך מדברים איתו (לכל אפליקציה ולאתר): `server/CONTRACT.md`.**

**מצב (2.10.2026): הפרויקט קיים ופועל.** הפרויקט `ski-app` בארגון `ski-app`, בפרנקפורט, בתוכנית החינמית:

```
https://vanuhuzuhnljvcoihvys.supabase.co
```

המפתח הציבורי (מיועד לאפליקציות, לא סוד):

```
sb_publishable_BpJiIkRbIob7U6xa_Xt_9A_AJqtoupz
```

## איך זה בנוי (החלטה 40)

שני חלקים:

1. **מסד הנתונים:** הטבלאות, ההרשאות לכל שורה, ושומרים קטנים (טריגרים) שמונעים מצבים לא חוקיים. האפליקציות **קוראות** ממנו ישירות, כדי לקבל עדכונים בזמן אמת ולעבוד בלי קליטה. ההרשאות מסננות לכל אחד רק את מה שמותר לו.
2. **השרת:** פונקציה אחת של סופבייס, בשפת `TypeScript`, שמבצעת את **כל הפעולות** (יצירת קבוצה, הצטרפות, ניהול, מחיקת חשבון ועוד). כל פעולה רצה כיחידה אחת: או שהכל קורה, או ששום דבר. פונקציה אחת לכל הפעולות, כדי שמופע אחד חם ישרת את כולן (פחות המתנה של "התחלה קרה").

```
POST https://vanuhuzuhnljvcoihvys.supabase.co/functions/v1/api/<פעולה>
```

בגוף הבקשה `JSON`. החיבור של המשתמש בכותרת `Authorization`, והמפתח הציבורי בכותרת `apikey`.

**כל אפליקציה שולחת גם את הכותרת הזו**, כדי שהשרת ירוץ בפרנקפורט, ליד מסד הנתונים:

```
x-region: eu-central-1
```

בלעדיה השרת רץ במקום הקרוב לטלפון, וכל שאילתה חוצה עד פרנקפורט. נמדד: מהשרת שלי בארה"ב, פעולה לקחה 1.6 שניות בלי הכותרת, ו-0.5 עד 0.6 שניות איתה (כולל הדרך מארה"ב). הקריאה הראשונה אחרי הפסקה לוקחת כ-1.8 שניות (התחלה קרה).

## מה יש כאן

| קובץ | מה בו |
|---|---|
| `CONTRACT.md` | **החוזה:** איך מדברים עם השרת (לאפליקציות, לאתר ולכל סשן) |
| `CLAUDE.md` | הוראות לסשן שעובד על השרת |
| `supabase/functions/api/actions.ts` | כל הפעולות |
| `supabase/functions/api/push.ts` | Push to group admins: APNs and FCM senders (M-16) |
| `supabase/functions/api/index.ts` | הכניסה: מי פונה (בדיקת החיבור מול סופבייס), שורת לוג לכל בקשה |
| `supabase/functions/api/deno.json` | הספריות (גרסאות נעולות) |
| `supabase/migrations/` | מבנה הנתונים וההרשאות (`*_schema.sql`), וטבלת היומן (`*_server_code.sql`) |
| `supabase/config.toml` | הגדרות הפרויקט המקומי: אורח, גוגל ואפל, בלי מייל, וכמה דרכי התחברות לחשבון אחד. הסודות רק ממשתני סביבה |
| `supabase/tests/` | בדיקות מסד הנתונים (pgTAP): מי רואה מה, ומה אסור לכתוב ישירות |
| `tests/api.test.ts` | בדיקות הפעולות (`Deno`), מול מסד נתונים אמיתי |
| `tests/smoke.ts` | בדיקה מבחוץ: מעלה את השרת ופונה אליו כמו אפליקציה |
| `test.sh` | מריץ את כל הבדיקות |
| `tests/shim/supabase.sql` | תחליף מינימלי למה שיש בסופבייס, כדי להריץ על פוסטגרס רגיל בלי דוקר |

## הבדיקות

**נבדק גם על השרת האמיתי (2.10.2026):** אורח נכנס, ראה קבוצת בדיקה זמנית, הצטרף, קרא אותה, שמר שיא, עזב (והקבוצה נמחקה), ומחק את החשבון. לא נשאר כלום.

ב-GitHub הן רצות בכל שינוי בתיקייה (`.github/workflows/server.yml`), בשלוש עבודות:
- מסד הנתונים והפעולות על מסד הנתונים האמיתי של סופבייס.
- אותו דבר על פוסטגרס רגיל.
- כל סופבייס המקומי עם השרת רץ, ופנייה אליו כמו אפליקציה: אורח נכנס, פעולות עם חיבור ובלי, מחיקת חשבון.

מקומית (פוסטגרס 16 עם pgTAP, ו-`Deno`):

```
DB_URL=postgresql://postgres:postgres@127.0.0.1:5432/postgres server/test.sh --fresh
```

**מה נבדק:**
- **מסד הנתונים:** הרשאות בכל טבלה; מי שלא מחובר לא רואה כלום; מי שמחוץ לקבוצה לא רואה ממנה כלום; כל קבוצה רואה רק את הטיסה שהחבר בחר לה; אי אפשר לכתוב ישירות לטבלאות שהשרת אחראי עליהן.
- **הפעולות:** ניהול רק למנהלים; מנהל חייב להיות רשום; תמיד נשאר מנהל כשאפשר; הזמנה בקוד ובקישור, ביטול, תוקף, הגבלת שימושים ואישור ידני; **ניחוש קוד** (חסימה אחרי 5 טעויות ברבע שעה, 20 ביום, ובלם כללי של 300 בשעה לקודים הקצרים בלבד); "אני על אותה טיסה"; מנהל שממלא טיסה עד שהחבר משנה; "אני כבר בקבוצה"; אורח שהופך לחשבון קיים; מחיקת חשבון מלאה; המשימה היומית.

## מבנה הנתונים

שמונה טבלאות: `profiles`, `trips`, `groups`, `group_members`, `invites`, `join_requests`, `meetups`, `scores`. מה בכל אחת, מי רואה ומי משנה, והמגבלות: `server/CONTRACT.md`, "הטבלאות" ו"המגבלות".

בסכמה הפנימית (`private`, לא חשופה לאפליקציות): ניסיונות קוד, כרטיסי מיזוג, המונה של המשימה היומית, ו**יומן הפעולות** (`audit_log`).

## לוגים

- **שורה לכל בקשה** בלוג של הפונקציה, בלוח הבקרה תחת Edge Functions, ואז `api`, ואז Logs: הפעולה, מזהה המשתמש, התוצאה וכמה זמן לקח. בלי שמות, קודים או אסימונים. **בתוכנית החינמית נשמר יום אחד.**
- **יומן הפעולות** (`private.audit_log`) לכל פעולה רגישה: יצירת קבוצה, הצטרפות, בקשות ואישורים, הוצאה, מינוי מנהל, טיסה שמנהל הזין, מיזוג אורח, מחיקת חשבון, וניסיונות קוד שנחסמו. נשמר 180 יום. מי שמוחק את החשבון נמחק גם מהיומן.

## החוזה: מה אפשר לבקש מהשרת

**הכל ב-`server/CONTRACT.md`:** כל פעולה עם השדות, התשובה והשגיאות; הטבלאות ומי רואה ומשנה מה; הזהות (אורח, גוגל, אפל, מיזוג); זמן אמת; העותק המקומי והעבודה בלי קליטה; המגבלות; והמימוש באנדרואיד ובאייפון ובאתר. כל שינוי בשרת מעדכן אותו (הכללים בראש המסמך).

## כניסה עם גוגל: צעד אחר צעד

מה שפיני עושה פעם אחת, כדי שאפשר יהיה להיכנס עם גוגל באפליקציה (ובהמשך באתר). כל המזהים בדרך ציבוריים, **חוץ מהסוד של לקוח האתר**, שנכנס רק לסופבייס.

**1. פרויקט בקונסולת גוגל**

- נכנסים לקונסולה עם החשבון של פיני: https://console.cloud.google.com/
- למעלה, בבורר הפרויקטים: "New project". שם: `ski-app`. אפשר גם להשתמש בפרויקט שגוגל פליי יצר, אם יש כזה.

**2. מסך ההסכמה** (מה שהאדם רואה כשהוא נכנס)

- נכנסים לכאן ולוחצים "Get started": https://console.cloud.google.com/auth/overview
- **App name:** השם של האפליקציה (בינתיים `Gudi: Gudauri Ski Map`). **User support email:** `pinisagent@gmail.com`.
- **Audience:** `External`.
- **Contact information:** אותה כתובת.
- אחרי היצירה, בלשונית Branding (https://console.cloud.google.com/auth/branding):
  - **Application home page:** `https://gudauri-ski-trip.vercel.app`
  - **Privacy policy link:** `https://gudauri-ski-trip.vercel.app/privacy`
  - **בלי לוגו:** לוגו מחייב בדיקה של גוגל שלוקחת ימים. אפשר להוסיף אחר כך.
- בלשונית Data Access (https://console.cloud.google.com/auth/scopes): "Add or remove scopes", ולסמן רק את שלוש הבסיסיות: `openid`, `.../auth/userinfo.email`, `.../auth/userinfo.profile`. אין צורך בבדיקה של גוגל בשבילן.
- בלשונית Audience (https://console.cloud.google.com/auth/audience): **"Publish app"**, כדי שכל אחד יוכל להיכנס. בלי זה רק משתמשי בדיקה שהוספו ידנית (עד 100) יכולים.

**3. ארבעה לקוחות** (https://console.cloud.google.com/auth/clients, ואז "Create client")

| סוג | שם (רק לך) | מה למלא |
|---|---|---|
| `Web application` | `supabase` | ב-Authorized redirect URIs: `https://vanuhuzuhnljvcoihvys.supabase.co/auth/v1/callback`. **שומרים את ה-Client ID ואת ה-Client secret** |
| `Android` | `android test` | Package name: `io.github.pini236.skiapp.test`. SHA-1: `2E:11:21:B1:B5:75:23:FB:FD:D1:AD:69:36:AE:0E:D1:BE:16:32:E3` (מפתח הבדיקה) |
| `Android` | `android upload` | Package name: `io.github.pini236.skiapp`. SHA-1: `19:FE:D7:8F:23:B5:2C:06:D3:7A:14:A8:DF:A5:B4:3F:AC:F9:EA:8D` (מפתח ההעלאה) |
| `Android` | `android play` | Package name: `io.github.pini236.skiapp`. SHA-1 של **מפתח החתימה של גוגל פליי**: `64:9F:4A:17:85:FF:67:90:E1:06:08:52:5E:A8:D4:DB:D3:6F:23:9C` (נרשם 3.10.2026). הנתיב בקונסולה: מוגן על ידי Play, הגנה של חנות Play, ניהול של חתימת האפליקציה. קודם: אחרי ההעלאה הראשונה, בקונסולת גוגל פליי, תחת Test and release, ואז App integrity, ואז App signing. **בלי הלקוח הזה, הכניסה לא תעבוד באפליקציה שהותקנה מהחנות** |

את שתי טביעות ה-SHA-1 הוציא Claude מהקבצים החתומים שבגרסאות ב-GitHub, וטביעות ה-SHA-256 שלהם תואמות למה שרשום ב-`docs/APP-NATIVE.md`. אם תרצה לבדוק בעצמך, על המק:

```
keytool -list -v -keystore <קובץ המפתח> -alias ski-app-test
```

**4. בסופבייס** (https://supabase.com/dashboard/project/vanuhuzuhnljvcoihvys/auth/providers?provider=Google)

- להדליק את Google.
- **Client IDs:** ה-Client ID של לקוח האתר, ואחריו, מופרדים בפסיקים, של שלושת לקוחות האנדרואיד. לקוח האתר **ראשון**.
- **Client Secret:** הסוד של לקוח האתר. **רק כאן:** לא בריפו, לא בצ'אט ולא בשום קובץ.
- **Skip nonce checks:** להשאיר כבוי. באנדרואיד האפליקציה שולחת את הבדיקה הזו (באייפון, כשנגיע, ייתכן שיהיה צריך להדליק).
- לשמור.

**5. ל-Claude:** רק ה-Client ID של לקוח האתר (הוא ציבורי). הוא נכנס לאפליקציה, כי חלון הכניסה של אנדרואיד מבקש אסימון בשבילו.

**מצב (3.10.2026):** כל השלבים בוצעו, כולל הלקוח הרביעי (גוגל פליי, `android play`), ופיני נכנס עם גוגל מהאפליקציה שהותקנה מהחנות. גוגל דלוק בסופבייס (נבדק). לקוח האתר:

```
116975370454-2f0dqvfn3obp9i0j24r8pn71h230c6q8.apps.googleusercontent.com
```

באפליקציה הוא ב-`account/GoogleSignIn.kt`. **הלקוח הרביעי, אחרי ההעלאה הראשונה:** בקונסולת גוגל פליי, Test and release, ואז App integrity, ואז App signing: מעתיקים את ה-SHA-1; יוצרים לקוח Android עם `io.github.pini236.skiapp` וה-SHA-1 הזה; ומוסיפים את המזהה שלו לסוף הרשימה בסופבייס.

**אפל:** בסעיף הבא.

## כניסה עם אפל: צעד אחר צעד

מה שפיני עושה פעם אחת. **שני שלבים נפרדים:** קודם האייפון, שלא צריך שום סוד ולוקח שתי דקות; והאתר אחר כך, כשיהיה בו כפתור (דרך הקנבס), עם סוד שפג כל חצי שנה. בדקתי מול המדריך של סופבייס ("Sign in with Apple", 30.10.2026): באפליקציה מקורית לבד "אין צורך בהגדרות ה-OAuth".

**שלב א: האייפון (עכשיו)**

1. **באפל אין מה לעשות:** היכולת `Sign In with Apple` כבר מסומנת על המזהה `io.github.pini236.skiapp` (`docs/APPLE.md`, סעיף 2.3), והאפליקציה כבר מבקשת אותה (`Gudi.entitlements`).
2. **בסופבייס:** https://supabase.com/dashboard/project/vanuhuzuhnljvcoihvys/auth/providers?provider=Apple
   - להדליק את Apple (`Enable Sign in with Apple`).
   - **Client IDs:**
     ```
     io.github.pini236.skiapp
     ```
   - **Secret Key (for OAuth):** להשאיר ריק. הוא רק לאתר.
   - לשמור.
3. **לבדוק:** בגרסה מ-TestFlight, באייפון: השלט "קבוצה" או עמוד החשבון, ואז "המשך עם אפל". אחרי הכניסה, בדף החשבון מופיעה אפל ב"דרכי כניסה". אם מופיעה שגיאה, צילום מסך ל-Claude.

**אין סוד ואין תוקף בשלב הזה:** האפליקציה שולחת לסופבייס את אסימון הזהות מהחלון של אפל, עם nonce, וסופבייס בודק שהוא נחתם על ידי אפל ושהוא מיועד למזהה שברשימה. שום אסימון של אפל לא נשמר אצלנו (תנאי הארכיטקט למחיקת חשבון, `docs/APPLE.md`, סעיף 3.3).

**שלב ב: האתר (אחר כך)**

כשיהיה באתר כפתור "המשך עם אפל" (סשן האתר, דרך הקנבס): Services ID, מפתח `.p8` וסוד, לפי `docs/APPLE.md`, סעיפים 3.1 עד 3.3. **אז Client IDs משתנה:** ה-Services ID **ראשון**, ואחריו המזהה של האפליקציה:
```
io.github.pini236.skiapp.web,io.github.pini236.skiapp
```
(סופבייס משתמש בראשון בשביל האתר; האפליקציה עובדת עם כל מזהה ברשימה, בכל סדר.) הסוד פג אחרי 180 יום, ורק הכניסה באתר נשברת אז; באפליקציה לא.

**לא מסמנים** "Server-to-Server Notification Endpoint" באפל: סופבייס לא תומך בזה ומבקש להשאיר ריק.

## פריסה

- **מסד הנתונים:** המיגרציות ב-`supabase/migrations/` מוחלות דרך החיבור של Claude לסופבייס. היסטוריית המיגרציות בשרת שונה מהקבצים (נבדק ב-3.10.2026, `list_migrations`): בשרת שמונה שורות (`schema`, `functions_require`, `functions_clean_name`, `functions_invites_internal`, `functions_members_internal`, `audit_log`, `limits_search_path`, `meetup_client_id`), עם חותמות זמן של רגע ההרצה; בריפו ארבעה קבצים (`schema`, `server_code`, `limits_search_path`, `meetup_client_id`). מאז נוספה בשני המקומות `limits_and_indexes` (3.10.2026; בשרת בגרסה `20261003224712`, בריפו `20261003120000`), **פיני יישר את ההיסטוריה ב-3.10.2026** (הסקריפט שלמטה): מאז בשרת שורה לכל קובץ, באותה גרסה ובאותו שם (נבדק ב-`list_migrations`). הסיבה: החלק הראשון הוחל בחלקים לפני החלטה 40, והמחיקה של הפונקציות הישנות הורצה בעורך השאילתות. **התוצאה במסד הנתונים זהה לקבצים,** אבל הכלי של סופבייס (`supabase db push`) היה מנסה להחיל את הקבצים מחדש ונכשל. **ליישור** (פיני מריץ בעורך השאילתות, אחרי שכל המיגרציות שבסקריפט הוחלו; זו מחיקה, ולכן לא דרך החיבור של Claude): מוחקים את שורות ההיסטוריה ומכניסים במקומן שורה לכל קובץ, באותה גרסה ובאותו שם:

```sql
begin;
delete from supabase_migrations.schema_migrations;
insert into supabase_migrations.schema_migrations (version, name) values
  ('20261001120000', 'schema'),
  ('20261002120000', 'server_code'),
  ('20261002130000', 'limits_search_path'),
  ('20261002140000', 'meetup_client_id'),
  ('20261003120000', 'limits_and_indexes');
commit;
```

כל מיגרציה חדשה אחר כך: מחילים דרך החיבור, ואז מתקנים את הגרסה בשורה שלה לגרסה של הקובץ. זה עדכון ולא מחיקה, ולכן Claude עושה את זה בעצמו דרך החיבור (`update supabase_migrations.schema_migrations set version = '<גרסת הקובץ>' where name = '<השם>'`; כך נעשה ב-`profile_name_to_groups`, 3.10.2026).
- **כתובת הרשת של הקורא** (לספירת ניחושים לפי כתובת, R-13): הקוד לוקח `cf-connecting-ip`, ואם אין `x-real-ip`, ואם אין את **האחרונה** ב-`x-forwarded-for` (זו שהפרוקסי הוסיף; הראשונה היא מה שהקורא שלח). בלי כתובת אמינה לא סופרים לפי כתובת, ורושמים ביומן. **תנאי אחרי הפריסה הראשונה של זה (הארכיטקט, 4.10.2026):** לשלוח שלוש בקשות עם כל אחת משלוש הכותרות מזויפת, ולוודא ש-`ip_key` ב-`private.invite_attempts` זהה בכולן. **אם הוא משתנה, להחזיר מיד את התקרה הכללית עד שיש תיקון.** **נוסה ב-5.10.2026 ונכשל:** `cf-connecting-ip` מזויפת נחסמת בשער, אבל `x-real-ip` מזויפת ו-`x-forwarded-for` מזויפת שינו את המפתח. המתג הוחזר לכבוי (גרסה 10). לפני הניסיון הבא: לגלות איזו כותרת השער באמת מוסיף ובאיזה סדר, ולתקן את `clientIp` בהתאם.
- **השרת:** נפרס דרך החיבור של Claude לסופבייס (`api`, בלי בדיקת חיבור בשער, כי הפונקציה בודקת בעצמה). פריסה אוטומטית מ-GitHub דורשת אסימון גישה של פיני (`docs/ROADMAP.md`).

## Live location (M-14, M-15; 15.12.2026; LIVE since 17.12.2026, `api` v15)

What is in the repo: migration `20261215120000_live_share.sql` (`live_shares`, `live_positions`, `live_blocks`, the visibility function `private.can_see_live`, the position guard: own row, active share, Gudauri box, 5 s rate, accuracy rounded up to 10 m; a trigger that deletes my point with my last active share; `private.live_cleanup()` and its `pg_cron` job `live-cleanup-1min`, scheduled by the migration only where `pg_cron` exists), the five `live_*` actions in `functions/api/actions.ts`, the contract section "Live location" in `CONTRACT.md`, and `tests/live.test.ts` (every case of `tools/fixtures/live-share.json` on the real rules, the actions, the cascades, the row rules, the cleanup). The action rows are in the authorization matrix in `tests/api.test.ts`.

**Deploy (done 17.12.2026 on Pini's word, after the architect reviewed this migration; the manager ran it. Deploy source: commit `d54bc4f0`, NOT `main` once push code is on it: `main`'s `api` touches `public.push_tokens` in `merge_guest` and the daily cleanup, so it must wait for the push migration):**
1. Apply the migration through the Supabase connection, then set its version to `20261215120000` in `supabase_migrations.schema_migrations` (see "פריסה" above).
2. Check: `select jobname, schedule from cron.job where jobname = 'live-cleanup-1min'` (one row, every minute); `select private.live_box()`.
3. Deploy `api` with all its files (`deno.json`, `index.ts`, `actions.ts`, `weather.ts`, `mta_status.ts`, `trail_keys.ts`). Old apps are unaffected (nothing they call changed).
4. Nothing else: no secret, no new job outside the migration.

**Rollback before any app uses it:** `select cron.unschedule('live-cleanup-1min')`, then `drop table public.live_positions, public.live_shares, public.live_blocks` and the `private.live_*`, `private.has_active_share`, `private.can_see_live` functions (a deletion: Pini pastes it in the SQL editor), and deploy `api` from the previous `main`.

## Push to group admins (M-16; 16.12.2026, branch only, NOT deployed)

What is in the repo: migration `20261216230000_push_tokens.sql` (`push_tokens`, one row per device, no grants to apps, deleted with the account; `push_sent`, the 10-minute slot per group; three numbers in `private.limits()`: `push_tokens_per_user` 10, `push_collapse_min` 10, `push_token_days` 60), the actions `register_push_token` and `unregister_push_token`, `notifyAdmins` in `functions/api/actions.ts` (after the commit of a pending `join_group` or `request_reclaim`, through `EdgeRuntime.waitUntil`), the two providers in `functions/api/push.ts` (APNs direct with an ES256 token signed by Web Crypto; FCM HTTP v1 with an RS256 assertion exchanged for an OAuth token cached about 55 minutes), the guest merge moving tokens, the keepalive deleting tokens older than 60 days, the contract section "Push to group admins" in `CONTRACT.md`, and `tests/push.test.ts` (the actions, the collapse, the requester left out, dead tokens on APNs 410 and `BadDeviceToken` and FCM `UNREGISTERED` and `NOT_FOUND`, account deletion, guest merge, missing secrets, and both providers against a stand-in network with keys made in the test).

**The five secrets (Supabase dashboard, Edge Functions, Secrets; values are Pini's, never in the repo or a chat):**

| Name | What |
|---|---|
| `APNS_KEY_P8` | The whole `.p8` file from Apple Developer (Keys, with Apple Push Notifications service), including the `BEGIN` and `END` lines |
| `APNS_KEY_ID` | The key's 10-character id |
| `APNS_TEAM_ID` | The Apple team id |
| `APNS_TOPIC` | The iPhone app's bundle id |
| `FCM_SERVICE_ACCOUNT_JSON` | The whole JSON of a Firebase service account (Project settings, Service accounts, Generate new private key) |

Without the four APNs secrets nothing goes to iPhones; without the FCM secret nothing goes to Android. Each missing side is logged once per cold start (`{"push":"off","platform":...,"reason":"missing_secret"}`), and the join works as before.

**Deploy (only on Pini's word; the manager runs it):**
1. Apply the migration through the Supabase connection, then set its version to `20261216230000` in `supabase_migrations.schema_migrations` (see "פריסה" above). Check: `select private.limits() ->> 'push_tokens_per_user'` is `10`; `select count(*) from public.push_tokens` is `0`.
2. Pini sets the five secrets (`supabase secrets set ...` or the dashboard). Setting them needs no redeploy; the function reads them at its next cold start.
3. Deploy `api` with all its files (`deno.json`, `index.ts`, `actions.ts`, `push.ts`, `weather.ts`, `mta_status.ts`, `trail_keys.ts`). Old apps are unaffected: they never register a token, so no one is sent anything.
4. Check, once an admin's app has registered: a test join request on a group of Pini's, one notification on the phone, then the function log shows `{"push":"join_request","ok":1,...}` and no token in any line. Not checked yet: that the Edge runtime's `fetch` speaks HTTP/2 to APNs (Apple requires it); if APNs refuses, the log shows the status, and the join still works.

**Rollback before any app uses it:** deploy `api` from the previous `main` (the actions disappear; the apps' calls answer `unknown_action`, which they ignore), then `drop table public.push_tokens, public.push_sent` and restore the previous `private.limits()` from `20261215120000_live_share.sql` (a deletion: Pini pastes it in the SQL editor). Unsetting the secrets alone stops every send.

## Ski-day day summaries (23.12.2026, live since that day as `api` v26)

Replaces the file upload of 22.12.2026 (which is on the live project, switched off, with nothing stored). What is in the repo: migration `20261223120000_dayrec_light.sql` (checks the old upload is empty and stops otherwise, then drops the bucket, `dayrec_uploads`, the file queue, the quota guard and its job; creates `public.dayrec_days`; the new switch `dayrec_summary`, off, in `private.limits()`; retention on the new table), the actions `dayrec_day_put`, `dayrec_day_delete`, `dayrec_delete`, `dayrec_delete_all` and the always-`off` `dayrec_upload_begin` and `_done`, the allow-list `functions/api/dayrec_allow.mjs` with its fixture (`tools/fixtures/dayrec-day.json`, `tools/dayrecday/test.js`), the contract section "Ski-day day summaries", `tests/dayrec.test.ts` and `supabase/tests/03_dayrec.test.sql`. `sweep_dayrec` is gone (it was never scheduled).

**Deploy (only on Pini's word; the manager runs it):**
1. Before: `select count(*) from public.dayrec_uploads` and `select count(*) from storage.objects where bucket_id = 'dayrec'` are both `0` (the migration checks too).
2. Apply the migration, then set its version to `20261223120000` in `supabase_migrations.schema_migrations`. It drops tables and deletes the empty bucket: if the connector's approval does not arrive, Pini pastes it in the SQL editor.
3. **Deploy `api` with all its files at once, right after** (the new file `dayrec_allow.mjs` is one of them). Between the two steps the live v25 fails on account deletion and guest merge (it names the dropped table); the apps retry both.
4. Check: `select private.limits() ->> 'dayrec_summary'` is `false`; `select jobname from cron.job where jobname like 'dayrec%'` is only `dayrec-retention-daily`; `GET /functions/v1/api/dayrec_config` answers `{"upload":false,"summary":false}`.

**The switch** (a separate step, on Pini's word; off again the same way with `false`): run in the SQL editor
`do $$ declare d text := pg_get_functiondef('private.limits()'::regprocedure); begin execute replace(d, '''dayrec_summary'', false', '''dayrec_summary'', true'); end $$;`
and check `select private.limits() ->> 'dayrec_summary'`. **A later migration that replaces `private.limits()` must keep the live value.**

**Reading (the manager, service role only):** `select day, platform, app_version, summary, updated_on from public.dayrec_days order by updated_on desc`.

**Rollback:** turn the switch off (every `dayrec_day_put` answers `off`). The table can stay.

### Checkpoints (24.12.2026, branch only, NOT deployed)

Migration `20261224210000_dayrec_checkpoints.sql` (the count `private.dayrec_puts`, `dayrec_puts_per_day` 150 and `dayrec_puts_final_extra` 30 in `private.limits()`, retention) and two function files: `dayrec_allow.mjs` (`health.end` `running`) and `actions.ts` (the cap; a late checkpoint never replaces the end). Rules: `server/CONTRACT.md`, "Checkpoints".

**Deploy (only on Pini's word, after the architect re-read it; before any app sends `running`):**
1. Note `select private.limits()`.
2. Apply the migration, then set its version to `20261224210000`. It adds two numbers to `private.limits()` as it stands on the server, so the live switch keeps its value; it stops, changing nothing, if the function is not as expected. The function already deployed (v26) works on with it.
3. Check: `select private.limits()` is the same as before plus `"dayrec_puts_per_day": 150` and `"dayrec_puts_final_extra": 30`; `select count(*) from private.dayrec_puts` is `0`.
4. Deploy `api` with all its files. **Never before step 2:** without the table every `dayrec_day_put` fails (500), though nothing else does.

**Rollback:** deploy the previous `api` files; the table and the numbers may stay, nothing reads them. If apps already send `running`, the previous function answers those `bad_shape`: the apps stop the checkpoints of that recording and still send its final summary, so no day is lost.

### The accepted card, `disclosure` (25.12.2026, branch only, NOT deployed)

`dayrec_day_put` refuses a send without `disclosure` (`bad_shape`; `server/CONTRACT.md`, "The accepted card"). Two function files, `dayrec_allow.mjs` and `actions.ts`; no migration and no change to the switch. The files also hold the checkpoint code, so the deploy is the one above, migration first (step 4 there).

**After the deploy (only on Pini's word):** the test builds without the card (Android preview `0.1.1553`, iPhone build 105) are refused, and mark those recordings as never to be sent. **Rollback:** the previous `api` files; they ignore the field.

## מזג אוויר ומצב רכבלים (החלטה 58)

מה בריפו: מיגרציה `20261005120000_weather_status.sql` (שתי טבלאות שמורות בשרת, וספי הסיכון בטבלה עם רישום ביומן הפעולות), `functions/api/weather.ts` (המרה וחישוב), הפעולות `weather`, `status` (קריאה ציבורית) ו-`fetch_weather`, `fetch_status` (רק עם סוד), ו-`tests/weather.test.ts`. **פריסה, באישור פיני בלבד, בסדר הזה:** (1) המיגרציה; (2) הסוד `FETCH_SECRET` בלוח הבקרה (Edge Functions, Secrets); (3) הפונקציה `api`; (4) משימה מתוזמנת בעורך השאילתות (`pg_cron` ו-`pg_net`, פעם בשעה ל-`fetch_weather`), והרצה ידנית ראשונה. **הסוד נשמר ב-Vault של סופבייס, והפקודה קוראת אותו משם (`vault.decrypted_secrets`) ושולחת אותו בכותרת `x-fetch-secret`; הוא אף פעם לא כתוב כטקסט בפקודה, כי פקודות `pg_cron` נשמרות גלויות ב-`cron.job`** (הערת סשן המנהל, 5.10.2026); (5) הפניה `/api/weather` ו-`/api/status` ב-`site/vercel.json` (סשן האתר), ובדיקה בתצוגה מקדימה ש-`x-vercel-cache` הוא `HIT` ושהשער של סופבייס לא דורש `apikey` לפונקציה בלי בדיקת חיבור. התרעה אם `updated` ישן משלוש שעות: `docs/OPERATIONS.md`.

## מה פיני מגדיר בלוח הבקרה

אף סוד לא נכנס לריפו. בלוח הבקרה של הפרויקט, תחת Authentication:

1. **Sign In / Providers:**
   - **Anonymous sign-ins:** להדליק. בלי זה אורחים לא יכולים להצטרף לקבוצה. **הודלק (פיני, 2.10.2026), ונבדק על השרת האמיתי: אורח נכנס, מצטרף ועוזב.**
   - **Allow manual linking:** להדליק.
   - **Email:** לכבות הרשמה במייל.
   - **Google:** ראו "כניסה עם גוגל: צעד אחר צעד" למעלה.
   - **Apple:** מזהה שירות ומפתח מ-Apple Developer, כשחשבון אפל קיים. **המפתח הסודי של אפל לאתר פג כל חצי שנה.**
2. **Rate Limits:** כניסות אנונימיות לשעה לכל כתובת (ברירת מחדל 30; להשאיר). CAPTCHA רק אם יהיה ניצול.
3. **URL Configuration:** כתובת האתר וכתובות החזרה של האפליקציות (כמו ב-`config.toml`).

## המשימה היומית

בתוכנית החינמית, פרויקט בלי מספיק פעילות שבוע מושהה (החלטה 28). `.github/workflows/server-keepalive.yml` רץ ב-GitHub פעם ביום וקורא לפעולה `keepalive`, שכותבת למסד הנתונים. פעם ביום היא גם מנקה אורחים שאינם בשום קבוצה (30 יום), ניסיונות קוד ישנים ויומן ישן. GitHub מכבה משימות מתוזמנות בריפו בלי פעילות 60 יום, ושולח מייל לפני.

## בדיקת האבטחה של סופבייס (2.10.2026)

- **תוקן:** פונקציה אחת (`limits`) בלי נתיב חיפוש קבוע (`*_limits_search_path.sql`).
- **צפוי, בכוונה:** "גישה של אורחים" לטבלאות הקבוצה: אורח הוא חבר מלא בקבוצה (`docs/USERS.md`), וההרשאות מראות לו רק את הקבוצות שלו (נבדק). "טבלאות בלי כללי גישה" בסכמה הפנימית: רק השרת ניגש אליהן, ולאפליקציות אין אליהן גישה בכלל.

## מצב הרכבלים: חיבור בדצמבר (S-20)

**Live (12.12.2026, deployed by the manager session with Pini's approval):** `api` v14 (from `main` `7e802cd4`, six files: `deno.json`, `index.ts`, `actions.ts`, `weather.ts`, `mta_status.ts`, `trail_keys.ts`). First manual run answered 200: 13 lifts and 24 trails, all closed. The job, exactly as it runs (jobid 2; **since 21.12.2026 17:11Z it runs all hours: `cron.alter_job(2, schedule := '*/10 * * 12,1-4 *')`, Pini approved, so the evening and night report "all closed" instead of going stale at 13:50Z; it was `*/10 4-13 * 12,1-4 *`, which is also the rollback**):

```sql
select cron.schedule('fetch-status-10min', '*/10 * * 12,1-4 *', $$
  select net.http_post(
    url := 'https://vanuhuzuhnljvcoihvys.supabase.co/functions/v1/api/fetch_status',
    headers := jsonb_build_object('content-type','application/json','x-fetch-secret',
      (select decrypted_secret from vault.decrypted_secrets where name = 'fetch_secret')),
    body := '{}'::jsonb,
    timeout_milliseconds := 40000)
$$);
```

Only December to April (every hour of the day since 21.12.2026; before that 04:00 to 13:50 UTC, which left the report older than 30 minutes, "no report", every evening). Off season the page says all closed, so do not run it then. **Rollback:** deploy `main` at `121ae079` (four files: `deno.json`, `index.ts`, `actions.ts`, `weather.ts`; v13 equals it) and `select cron.unschedule('fetch-status-10min')`; the stored row stays and ages out (clients treat a report older than 30 minutes as no information). **Alert rule (to build, DevOps):** `updated` older than 30 minutes, at any hour from 21.12.2026, is the alert (`docs/OPERATIONS.md`).

**פעיל מ-12.12.2026 (api v14; עודכן 12.12.2026, `docs/handoff/2026-12-12-lift-status-source/REPORT.md`):** המקור הוא דף האתר החדש של MTA, `https://mta.ski/en/resorts/gudauri-kobi` (גודאורי וקובי בדף אחד, נגיש מהענן; הדף הישן `status.mta.ski` לא נגיש ולא בשימוש). `functions/api/mta_status.ts` (`extractPage`, `buildStatus`, `MTA_LIFT_TO_OURS`) קורא את `operationalInventory.assets[]` (רכבלים ומסלולים: `name`, `effectiveStatus`, `reason`) ואת `generatedAt` (הערך של `updated`). בדיקות: `tests/mta_status.test.ts` מול `tools/fixtures/mta-status-gudauri-kobi-2026-12-12.json`. `fetch_status` ב-`actions.ts` מחובר, ו-`/api/status` מחזיר את השורה השמורה (404 רק לפני ההבאה הראשונה). **רק מה שנצפה:** `CLOSED` הוא סגור (נצפה, 12.12.2026, הכול סגור); `OPEN` הוא פתוח לפי טבלת הטקסטים של הדף עצמו אבל לא נצפה בנתונים; כל ערך אחר (`DISRUPTED`, `PENDING_CONFIRMATION`, `UNKNOWN`) נשמט, לא פתוח ולא סגור. שני נכסים באותו שם חייבים להסכים, אחרת השם נשמט (למשל שני רכבלי `KOBI`). `Ski Way` לא ממופה.

**כשהעונה פתוחה, בסדר הזה (פריסה וסודות רק באישור פיני):**
1. **לתפוס את הדף ביום פעיל:** `https://mta.ski/en/resorts/gudauri-kobi`, בשעות שרכבל אחד לפחות פתוח. לשמור את אובייקטי `assets` ו-`generatedAt` בלבד ב-`tools/fixtures/`, כמו הקובץ מ-12.12.2026.
2. **לאשר את הערכים:** ש-`OPEN` הוא באמת הערך של רכבל פתוח (ומה `PENDING_CONFIRMATION` ו-`DISRUPTED`), ולהוסיף בדיקה מהקובץ האמיתי; לבדוק ש-`lastVerifiedAt` מתעדכן ביום.
3. **טבלת ההתאמה:** רכבלים בדף בלי התאמה (`MTA_LIFT_GAPS`: Alpina, Bombora, n1, No Name, Beginners Ski Area), ולנו Khada בלי נכס בדף. בלי מקור לא מוסיפים התאמה.
4. **(בוצע בענף `claude/server-s20`, 12.12.2026) לחבר ל-`fetch_status`:** כמו `fetchWeather`: הבאת הדף (`AbortSignal.timeout`), `buildStatus` (עם טבלת שם מסלול למפתח מ-`runs-and-lifts.json`), ו-`insert ... on conflict` ל-`private.lift_status_cache`. `null` או כשל משאירים את התשובה הקודמת (502 `fetch_failed`), כמו במזג האוויר. בדיקת שרת עם דף מדומה, ו-`npm test` ירוק.
5. **(בוצע 12.12.2026, ראו למעלה) פריסה:** הפונקציה `api`, ואז משימה ב-`pg_cron` לפי המשימה של מזג האוויר (הסוד מ-Vault), כל 10 דקות בשעות הרכבלים (בגודאורי UTC+4, כלומר 04:00 עד 13:00 UTC), והרצה ידנית ראשונה.

```sql
select cron.schedule('fetch-status-10min', '*/10 4-13 * 12,1-4 *', $$
  select net.http_post(
    url := 'https://vanuhuzuhnljvcoihvys.supabase.co/functions/v1/api/fetch_status',
    headers := jsonb_build_object('content-type','application/json','x-fetch-secret',
      (select decrypted_secret from vault.decrypted_secrets where name = 'fetch_secret')),
    body := '{}'::jsonb)
$$);
```
6. **האתר והלקוחות:** הפניה `/api/status` ב-`site/vercel.json` (סשן האתר; היום רק `/api/weather` מופנה). הלקוחות כבר קוראים את הכתובת.
7. **התרעה:** `updated` ישן ביותר מ-30 דקות בשעות הרכבלים (`docs/OPERATIONS.md`).

## פתוח

- ~~13 פונקציות `SQL` ישנות בשרת~~: **נמחקו** (2.10.2026, פיני הריץ בעורך השאילתות). נשארו בשרת רק 11 הפונקציות של המיגרציה הראשונה (בדיקות ההרשאה והשומרים).
- **זמני תגובה:** למדוד שוב מישראל ומהטלפון, בשימוש אמיתי (ראו למעלה, הכותרת `x-region`).

## גיבוי

**מוכן ומכובה (1.11.2026, R-1, `docs/ARCHITECTURE.md` מ-1):** `.github/workflows/server-backup.yml` מוציא פעם ביום עותק של הטבלאות של השרת (`public`, `private`, והזהויות שהן מפנות אליהן ב-`auth`), **מצפין אותו במפתח ציבורי** (`age`) ושומר 14 יום. הריפו ציבורי, וקבצים מצורפים לריצה בריפו ציבורי פתוחים לכל מי שמחובר לגיטהאב, ולכן שום עותק לא עולה בלי הצפנה. התהליך **לא רץ** עד שפיני מפעיל אותו; לא נוסה, כי חסרים לו הסוד והמפתח.

**להפעלה (פיני, פעם אחת):**
1. ליצור זוג מפתחות במחשב: `age-keygen -o backup-key.txt`. השורה `# public key: age1...` היא הציבורית. **הקובץ עצמו הוא המפתח הפרטי: לשמור אותו רק אצלך, מחוץ לגיטהאב** (בלעדיו אי אפשר לשחזר).
2. בגיטהאב (Settings, Secrets and variables, Actions): סוד `BACKUP_DB_URL` עם מחרוזת החיבור של **Session pooler** של הפרויקט (בלוח הבקרה של סופבייס: Connect; לא "Direct connection", כי היא IPv6 בלבד והריצות של גיטהאב לא תומכות בזה); משתנה `AGE_RECIPIENT` עם המפתח הציבורי; משתנה `BACKUP_ENABLED` עם `true`.
3. להריץ ידנית פעם אחת (Actions, server-backup, Run workflow) ולוודא שעלה קובץ `database-backup`.
4. **בדיקת שחזור פעם אחת:** להוריד את הקובץ, `age -d -i backup-key.txt -o dump.sql gudauri-db-*.sql.age`, ולטעון למסד נתונים מקומי ריק (`psql -f dump.sql`). עד שזה נוסה אין להסתמך על הגיבוי.

כישלון (הקובץ קטן מ-20KB, חסר סוד, מפתח שאינו ציבורי) פותח הודעה אחת בגיטהאב, כמו המשימה היומית. תוכנית Pro של סופבייס (גיבוי מובנה) נשארת החלופה אם האפליקציה מצליחה (החלטה 28).

