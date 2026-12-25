# החוזה של השרת

**המסמך הזה הוא מקור האמת לכל מי שמדבר עם השרת:** אפליקציית האנדרואיד, האייפון, האתר, וכל סשן עתידי. כאן כתוב מה אפשר לבקש, מה חוזר, ואילו שגיאות יש. איך השרת בנוי, הבדיקות והפריסה: `server/README.md`. ההחלטות: `docs/USERS.md` והחלטות 27, 28 ו-40 ב-`docs/STATUS.md`.

עדכון אחרון: 22.12.2026 (ski-day recordings upload, section "Ski-day recordings upload"; 16.12.2026: push to group admins, section "Push to group admins"; 15.12.2026: live location, section "Live location"; earlier: 4.10.2026, ממצאי הארכיטקט, `docs/ARCHITECTURE.md` סעיף 9: R-13, R-14, R-15, R-20; קודם: ד1 עד ד5).

## כללי שינוי (חובה)

1. **לא שוברים אפליקציה ישנה.** מוסיפים פעולות, שדות ועמודות. לא משנים שם, לא מוחקים ולא משנים משמעות. אפליקציה שכבר בטלפונים של אנשים ממשיכה לדבר עם השרת החדש.
2. **שדה חדש בתשובה:** כל אפליקציה מתעלמת משדות שהיא לא מכירה.
3. **שינוי בחוזה נעשה במקום אחד, ובכל השכבות באותו שינוי:**
   - מסד הנתונים: מיגרציה חדשה ב-`server/supabase/migrations/`.
   - קוד השרת: `server/supabase/functions/api/actions.ts`.
   - הבדיקות: `server/supabase/tests/` ו-`server/tests/`.
   - המסמך הזה.
   - והלקוחות: באנדרואיד `app/android/app/src/main/java/io/github/pini236/skiapp/server/`, ובאתר `site/js/account.js`.
4. **פעולה חדשה בקוד השרת** מקבלת שורה במטריצת ההרשאות ב-`server/tests/api.test.ts` (זר, חבר, מנהל), אחרת הבדיקה נכשלת. קוד השרת רץ כבעלים של מסד הנתונים, ולכן ההרשאות לכל שורה לא חלות עליו: כל פעולה בודקת בעצמה מי רשאי (R-2).
5. **קוד שגיאה חדש** נכנס לטבלת השגיאות כאן, עם סימון אם חובה להציג לו הודעה משלו, וכל לקוח מתרגם אותו לשפה שלו (ד5). קוד שלקוח לא מכיר מוצג כשגיאה כללית.

## כתובת ומפתח

| מה | ערך |
|---|---|
| כתובת | `https://vanuhuzuhnljvcoihvys.supabase.co` |
| מפתח ציבורי | `sb_publishable_BpJiIkRbIob7U6xa_Xt_9A_AJqtoupz` |
| אזור | `eu-central-1` (פרנקפורט) |

המפתח ציבורי מעצם הגדרתו, ומותר בקוד ובריפו. ההגנה היא ההרשאות לכל שורה ובדיקות השרת, לא הסתרת המפתח. אסור להכניס לאפליקציה או לאתר את מפתח השירות (`service_role` או `sb_secret_...`).

**כל בקשה** נושאת את הכותרות האלה:

```
apikey: <המפתח הציבורי>
Authorization: Bearer <אסימון החיבור>     (אחרי כניסה)
Content-Type: application/json
x-region: eu-central-1
```

הכותרת האחרונה מריצה את קוד השרת בפרנקפורט, ליד מסד הנתונים: בערך חצי שנייה לפעולה, במקום 1.6 שניות מארה"ב.

## שלוש דלתות

| דלת | נתיב | בשביל מה |
|---|---|---|
| זהות | `/auth/v1/...` | כניסה כאורח, עם גוגל או עם אפל; חידוש החיבור |
| טבלאות | `/rest/v1/<טבלה>` | **קריאה** של כל מה שמותר לראות, וכתיבה ישירה רק לטיולים, למפגשים ולשם ולשפה בפרופיל |
| קוד השרת | `/functions/v1/api/<פעולה>` | **כל כתיבה אחרת**: קבוצות, הזמנות, הצטרפות, ניהול, שיאים, מחיקת חשבון |
| זמן אמת | `wss://.../realtime/v1/websocket` | הודעה שמשהו השתנה בטבלה |

## זהות

אורח לא נוגע בשרת בכלל. **רק כשמצטרפים לקבוצה** נוצרת זהות אנונימית. כל מה ששייך לאדם קשור למזהה המשתמש שלו, ונשאר כשהאורח נרשם.

### כניסה כאורח

```
POST /auth/v1/signup
{"data": {}}
```

התשובה (כמו בכל כניסה וחידוש):

```json
{"access_token": "...", "refresh_token": "...", "expires_in": 3600, "expires_at": 1790000000,
 "user": {"id": "<uuid>", "is_anonymous": true}}
```

האסימון תקף שעה. **שומרים את שני האסימונים בטלפון בלבד**, באחסון הפרטי של האפליקציה (באנדרואיד הגיבוי כבוי).

### חידוש החיבור

```
POST /auth/v1/token?grant_type=refresh_token
{"refresh_token": "..."}
```

מחדשים כשנשארה פחות מדקה, ופעם אחת כשהשרת עונה 401. אסימון חידוש משמש פעם אחת: התשובה מביאה חדש, ושומרים אותו מיד. **אם החידוש נכשל (400):** החיבור נגמר. **לא יוצרים בשקט אורח חדש במקומו,** כי זה מוציא את האדם מכל הקבוצות שלו. במקום זה מציעים "אני כבר בקבוצה" (`Q6`) או כניסה מחדש.

### כניסה עם גוגל או אפל

האפליקציה מקבלת אסימון זהות (ID token) מחלון הכניסה של המערכת, ושולחת אותו:

```
POST /auth/v1/token?grant_type=id_token
{"provider": "google", "id_token": "...", "nonce": "..."}
```

- **אורח שנכנס:** אותה בקשה עם `"link_identity": true` ועם האסימון של האורח בכותרת. גוגל מתחבר לאותה זהות, וכל הנתונים (קבוצות, טיולים, שיאים) נשארים.
- **אם לחשבון הגוגל כבר יש זהות** (נכנס בעבר במכשיר אחר), השרת מסרב לחבר. אז ממזגים:
  1. כאורח: `create_merge_ticket`, ושומרים את הכרטיס.
  2. נכנסים לחשבון הקיים (אותה בקשה, בלי `link_identity` ובלי כותרת).
  3. כחשבון: `merge_guest` עם הכרטיס. הנתונים של האורח עוברים, והאורח נמחק.
- באנדרואיד: גוגל בלבד. באייפון ובאתר: גוגל ואפל (החלטה 27). ההגדרות בגוגל ובסופבייס: `server/README.md`, "כניסה עם גוגל".
- האתר והאייפון משתמשים בספרייה הרשמית של סופבייס, שעושה את כל זה (`signInAnonymously`, `signInWithIdToken`, `linkIdentity`).

## קוד השרת

```
POST /functions/v1/api/<פעולה>
גוף: אובייקט JSON (גם {} כשאין שדות)
```

- תשובה מוצלחת: 200, ואובייקט JSON (או רשימה, ב-`group_leaderboard`).
- שגיאה: קוד מצב, וגוף `{"error": "<קוד>"}`.
- כל פעולה רצה כיחידה אחת במסד הנתונים: הכל קורה, או כלום.
- **פעולות ההצטרפות לא מחזירות שגיאה כשהקוד לא טוב,** אלא 200 עם `{"status": "..."}`, כדי שמסך ההצטרפות יציג את הסיבה.
- מזהים הם `uuid` בטקסט. תאריכים `YYYY-MM-DD`. זמנים `HH:MM`. רגעים בפורמט ISO עם אזור זמן (`2027-01-11T09:30:00+00:00`).

### חשבון

| פעולה | שדות | תשובה | מי |
|---|---|---|---|
| `my_account` | | `{id, display_name, lang, is_anonymous}` | כל מחובר |
| `delete_my_account` | | `{deleted: true}` | כל מחובר. **הנתונים נמחקים מיד; הזהות עצמה (כניסה עם גוגל, אפל או כאורח) נמחקת אחריהם, ואם זה נכשל המשימה היומית משלימה תוך יום** (R-15). יוצא מכל הקבוצות (אם לא נשאר בקבוצה מנהל, החבר הרשום הוותיק מתמנה; אם כל מי שנשאר הוא אורח, הקבוצה נשארת בלי מנהל עד ש-`claim_admin` של חבר רשום; קבוצה ריקה נמחקת), מוחק טיולים, שיאים והזהות. מפגשים שיצר נשארים בלי שמו. אחר כך האפליקציה מוחקת את החיבור והעותק המקומי |
| `create_merge_ticket` | | `{ticket}` | אורח בלבד (`not_a_guest`). תקף 15 דקות, פעם אחת |
| `merge_guest` | `ticket` | `{merged: true}` | חשבון רשום (`must_register`). `invalid_ticket` אם פג או שגוי |

### הצטרפות

הקוד הוא שש אותיות (בלי I ו-O, רווחים ומקפים לא משנים), **או** האסימון מהקישור (32 עד 64 תווים). כל ניסיון נספר: 5 ניסיונות שגויים ב-15 דקות או 20 ביום לאדם, ו-60 בשעה מאותה כתובת רשת (רק לקודים של שש אותיות; **כבוי עד שפיני מאשר את השורה על כך במדיניות הפרטיות**, המתג `COUNT_BY_ADDRESS` ב-`index.ts`; נוסה בשרת החי ב-5.10.2026 ונכשל בבדיקת כותרות מזויפות, ולכן עדיין כבוי). מעבר לזה: `rate_limited`. **אין תקרה לכל האנשים יחד** (מ-4.10.2026, R-13): היא אפשרה לכל אחד לסגור את ההצטרפות בקוד לכולם. הכתובת לא נשמרת: נשמר רק גיבוב עם מפתח של השרת, שמשתנה כל יום, ונמחק אחרי יומיים עם הניסיונות. **במקומה "מצב הגנה":** מעל 1,000 ניסיונות שגויים בשעה בכל המערכת, קוד נכון של שש אותיות עדיין עובד, אבל `invite_preview` מחזיר `requires_approval: true` (ובלי רשימת החברים), ו-`join_group` מחזיר `pending`, כלומר בקשה למנהל. קישור עם אסימון לא מושפע. כך אף אחד לא נחסם, ומי שניחש קוד לא נכנס בלי מנהל. שני הלקוחות כבר מטפלים ב-`pending`.

**תוקף הזמנה:** עד שבוטלה, עד מכסת השימושים, ועד המועד שנקבע. בלי מועד: יום אחרי סוף הטיול של הקבוצה, ואם אין תאריך סוף, 90 יום מהיצירה. **אפליקציה ואתר מציגים לשיתוף רק הזמנה שעדיין עובדת:** לא בוטלה, `uses` קטן מ-`max_uses`, ולפני התוקף לפי הכלל הזה (לקריאת סוף הטיול: `select=*,groups(ends_on)` מטבלת ההזמנות). הזמנה שנוצלה עד הסוף נראית אחרת כמו קוד תקין, ומי שמקבל אותה מקבל "קוד לא תקין".

**בהזמנה שדורשת אישור, `uses` ו-`max_uses` לא נספרים:** הבקשה לא סופרת שימוש, וגם האישור לא (הבקשה לא שומרת מאיזו הזמנה באה). השער בהזמנה כזאת הוא המנהל, שמאשר כל אחד בנפרד. לכן כדאי לא להציע מכסת שימושים יחד עם "באישור מנהל".

| פעולה | שדות | תשובה |
|---|---|---|
| `invite_preview` | `code` | `{status:"ok", group_id, name, starts_on, ends_on, requires_approval, already_member, members:[{user_id, display_name}]}` (**בהזמנה שדורשת אישור, `members` ריק למי שאינו חבר בקבוצה**: מי שהמנהל עוד לא אישר לא רואה מי בקבוצה, ולכן גם אין "אני כבר בקבוצה" בהזמנה כזאת; חבר בקבוצה רואה את הרשימה), או `{status}` עם `invalid_code` / `rate_limited` |
| `join_group` | `code`, `display_name` | `{status, group_id?}`: `joined`, `pending` (ממתין למנהל), `already_member`, `invalid_code` (גם כשהשימוש האחרון בהזמנה נלקח באותו רגע על ידי מישהו אחר, R-20), `rate_limited`, `group_full` |
| `request_reclaim` | `code`, `member_id` | "אני כבר בקבוצה": בקשה להיות שוב החבר הזה, באישור מנהל. `{status}`: `pending`, `already_member`, `no_such_member`, `sign_in_instead` (החבר רשום, שייכנס עם החשבון), `invalid_code`, `rate_limited` |
| `cancel_join_request` | `request_id` | `{}` |

שלוש הראשונות פתוחות גם לאורח. הן היחידות שיוצרות זהות אנונימית כשאין.

### הקבוצה שלי

| פעולה | שדות | תשובה | שגיאות |
|---|---|---|---|
| `create_group` | `name` (1 עד 60), `display_name` (1 עד 40), `starts_on?`, `ends_on?`, `trip_id?` | `{group_id}`. אני מנהל, והזמנה ראשונה כבר קיימת. `trip_id` הוא הטיול שלי שיוצג בקבוצה (ד1) | `must_register`, `too_many_groups`, `invalid_name`, `trip_not_yours` (`trip_id` של מישהו אחר או שלא קיים) |
| `set_my_membership` | `group_id`, `display_name?`, `trip_id?` (או `null`) | `{}`. **רק שדה שנשלח משתנה** (R-14): `trip_id` שלא נשלח משאיר את הטיול המוצג, ו-`null` מסתיר אותו. השם כאן לקבוצה הזו בלבד; שינוי השם בחשבון (`profiles`) דורס אותו בכל הקבוצות | `not_member`, `trip_not_yours` |
| `same_flight` | `group_id`, `trip_id`, `my_trip_id?` | `{trip_id}`: הטיסה של החבר הופכת לשלי ומוצגת בקבוצה. **לאדם יש טיול אחד** (החלטה 27): נדרס הטיול ששלחתי ב-`my_trip_id` (הטיול שהטלפון שומר), ואם לא שלחתי, הטיול שהקבוצה הזו כבר מציגה לי. רק בלי שניהם נוצר טיול חדש. קבוצות אחרות שמציגות את אותו טיול רואות את השינוי | `not_member`, `trip_not_in_group`, `trip_not_yours` (`my_trip_id` של מישהו אחר) |
| `leave_group` | `group_id` | `{}`. אם לא נשאר אף אחד, הקבוצה נמחקת. אם לא נשאר מנהל, החבר הרשום הוותיק מתמנה | |
| `claim_admin` | `group_id` | `{}`. רק כשלקבוצה אין מנהל | `must_register`, `not_member`, `group_has_admin` |
| `submit_score` | `game` (`a-z0-9-`, עד 32), `score` (מספר שלם, 0 ומעלה; מה הוא בכל משחק: "השיאים" למטה) | `{best}`. נשמר רק שיא גבוה יותר, ולכן שליחה כפולה לא מזיקה | `invalid_input` |
| `group_leaderboard` | `group_id`, `game` | **רשימה** `[{user_id, display_name, best, achieved_at}]`, מהגבוה לנמוך | `not_member` |

### הטיול של האדם בקבוצות (ד1, ד2)

- **לאדם שורת טיול אחת** (`trips`, החלטה 27). הלקוח שומר את המזהה שלה, ושולח אותו בכל מקום שמבקש `trip_id` או `my_trip_id`.
- **הטיול מוצג רק בקבוצה שבה האדם בחר להציג אותו:** "הצג את הטיול שלי" (`set_my_membership` עם `trip_id`), "אני על אותה טיסה" (`same_flight`), או יצירת קבוצה עם `trip_id`. **לא מציגים אותו אוטומטית בכל הקבוצות,** גם לא כשמצטרפים לקבוצה חדשה.
- **עריכת הטיול** בטלפון או באתר מעדכנת את אותה שורה (`PATCH /rest/v1/trips?id=eq.<id>`), ולכן הוא מתעדכן בכל קבוצה שבה הוא מוצג.
- **מחיקת "הטיול שלך"** מוחקת גם את השורה בשרת (`DELETE /rest/v1/trips?id=eq.<id>`), בשני הלקוחות, ולא רק את העותק המקומי (פרטיות). הקבוצות מפסיקות להציג אותו מעצמן.
- טיול שמנהל מילא לחבר (`set_member_trip`) שייך לחבר (`owner_id`), עם `entered_by` של המנהל. הוא לא "הטיול שלך" של המנהל.

### השיאים (ד3)

`score` ב-`submit_score` הוא **הניקוד שהמשחק מציג** (אותו `score` של אירוע `game_end` במדידה, `docs/GROWTH.md`). השרת שומר את הגבוה, ולכן הלקוח שולח את השיא שלו, לא כל משחק.

| `game` | המשחק | מה נשלח |
|---|---|---|
| `descent` | הירידה של החבר׳ה | הנקודות בסוף הירידה (לא מספר הסלטות) |
| `school` | בית הספר לסקי | **סכום הכוכבים הטובים בכל שיעור** (הכי טוב בשיעור 1, ועוד הכי טוב בשיעור 2, וכן הלאה). זה המספר היחיד שנשלח מחושב ולא מוצג כמו שהוא |
| `fresh` | שלג טרי | אחוז השלג שנגעת בו (0 עד 100) |
| `merge` | איחוד כדורי שלג | הניקוד |
| `snowball` | קרב כדורי שלג | מספר הפגיעות |

משחק חדש: מזהה חדש כאן, ובאותו שינוי ב-`docs/GROWTH.md` ובשני הלקוחות.

### מנהלים

| פעולה | שדות | תשובה | שגיאות |
|---|---|---|---|
| `update_group` | `group_id`, `name?` (1 עד 60), `starts_on?`, `ends_on?` | `{}`. **רק שדה שנשלח משתנה** (R-14): תאריך שלא נשלח נשאר, ותאריך שנשלח כ-`null` נמחק. עד 4.10.2026 שדה חסר מחק את התאריך | `not_admin`, `invalid_name` |
| `delete_group` | `group_id` | `{}` | `not_admin` |
| `create_invite` | `group_id`, `requires_approval?`, `max_uses?`, `expires_at?` | `{id, code, token, requires_approval, max_uses, expires_at}`. מבטלת את ההזמנות הקודמות | `not_admin` |
| `revoke_invite` | `invite_id` | `{}` | `not_admin` |
| `decide_join_request` | `request_id`, `approve` | `{}` | `not_admin`, `request_closed`, `member_gone`, `sign_in_instead`, `already_member`, `group_full` |
| `remove_member` | `group_id`, `user_id` | `{}` | `not_admin`, `use_leave_group` (להסיר את עצמך) |
| `set_member_role` | `group_id`, `user_id`, `role` (`admin` או `member`) | `{}` | `not_admin`, `not_member`, `admin_must_register`, `last_admin` |
| `set_member_trip` | `group_id`, `user_id`, `trip` (שדות הטיול, כמו בטבלה) | `{trip_id}`. מנהל ממלא טיסה לחבר | `not_admin`, `not_member`, `member_owns_trip` (החבר מנהל את הטיסה שלו בעצמו) |

### אחר

| פעולה | מה |
|---|---|
| `keepalive` | בלי חיבור. המשימה היומית ב-GitHub. מונעת השהיה של התוכנית החינמית, ופעם ביום מנקה ומשלימה מחיקות של זהויות שלא הסתיימו. מחזירה `{ok, beats, removed_guests, finished_deletions, stale, guarded_last_day}`; `stale: true` כשהקריאה הקודמת הייתה לפני יותר מ-36 שעות (יום שהתפספס), ו-`guarded_last_day` הוא כמה פעמים מצב ההגנה הופעל ביממה האחרונה. בכל אחד מהם המשימה ב-GitHub נכשלת ופותחת התרעה, וריצה תקינה סוגרת אותה (R-12). אפליקציות לא קוראות לה |

## הטבלאות

הקריאה ישירה, דרך `/rest/v1/<טבלה>?select=...&<עמודה>=eq.<ערך>` (התחביר של PostgREST). **ההרשאות לכל שורה מסננות:** מה שלא מותר לראות פשוט לא חוזר, בלי שגיאה. אין צורך לסנן בעצמך כדי להגן על נתונים, רק כדי לבקש פחות.

| טבלה | מי רואה | כתיבה ישירה | עמודות עיקריות |
|---|---|---|---|
| `profiles` | רק את שלי | עדכון של `display_name` ו-`lang` (`he`, `en`, `ru`, `ka`). **שינוי של `display_name` מגיע לבד לכל הקבוצות שלי** (החלטה 50; טריגר במסד הנתונים, `20261003130000_profile_name_to_groups.sql`): הלקוח מעדכן רק את הפרופיל, בלי לולאה על הקבוצות. שם שנבחר לקבוצה אחת (`set_my_membership`) נשאר עד שינוי השם הבא בחשבון | `id, display_name, lang`. **`lang` היום לא נקרא בשום מקום;** הוא שמור לשפה של הודעות שהשרת ישלח בעתיד (התראות). לא מוחקים אותו, כי האפליקציה כבר כותבת אותו (כלל 1) |
| `trips` | שלי, וטיול שחבר בחר להציג בקבוצה שלי | הכנסה, עדכון ומחיקה של שלי, בעמודות הטיסה בלבד. עד 20 לאדם | `id, owner_id, destination, out_date, out_flight, out_from, out_to, out_departs, out_arrives, ret_*, ski_from, ski_to, entered_by` |
| `groups` | חברי הקבוצה | אין (דרך קוד השרת) | `id, name, starts_on, ends_on, created_by` |
| `group_members` | חברי הקבוצה | אין | `group_id, user_id, role, display_name, trip_id, joined_at` |
| `invites` | **כל חברי הקבוצה** (כל חבר רשאי לשתף) | אין | `id, group_id, code, token, requires_approval, max_uses, uses, expires_at, revoked_at` |
| `join_requests` | המבקש, ומנהלי הקבוצה | אין | `id, group_id, user_id, display_name, kind (approval/reclaim), reclaim_user_id, status (pending/approved/rejected/cancelled)` |
| `meetups` | חברי הקבוצה | כל חבר מוסיף, משנה ומוחק. עד 300 לקבוצה. השמירה האחרונה גוברת | `id, group_id, station, meet_at, note, created_by, updated_by` |
| `scores` | שלי, ושל מי שאני איתו בקבוצה | אין (`submit_score`) | `user_id, game, best, achieved_at` |
| `live_positions` | Mine always; another member's only while both of us have an active share in one group, neither blocked the other, and the point is under 10 minutes old (section "Live location") | Upsert of my own row only, in `lat_e4, lon_e4, acc_m`; no delete | `user_id, lat_e4, lon_e4, acc_m, updated_at` |
| `live_shares` | Mine, and the shares in my groups (not of someone I blocked or who blocked me) | None (the `live_share_*` actions) | `user_id, group_id, consented_at, consent_until, paused` |
| `live_blocks` | Only the blocks I made | None (`live_block`, `live_unblock`) | `blocker, blocked, created_at` |
| `push_tokens`, `push_sent` | No one (server only; section "Push to group admins") | None (`register_push_token`, `unregister_push_token`) | |

**כללי הערכים בטיול:** קוד שדה תעופה הוא שלוש אותיות גדולות בלבד (`TLV`). מקום שהוקלד בלי קוד לא עולה לשרת ונשאר בטלפון. מספר טיסה עד 12 תווים, יעד עד 60. ההלוך לפני החזור, ותחילת ימי הסקי לפני סופם.

**מפגש חדש עם מזהה מהלקוח:** אפשר לשלוח גם `id` (uuid שהטלפון בחר) בהוספה ישירה, עם הכותרת `Prefer: return=representation,resolution=ignore-duplicates`. שליחה חוזרת של אותו מפגש (התשובה הראשונה לא חזרה) לא יוצרת שני מפגשים: התשובה ריקה, וקוראים את השורה לפי ה-`id`. בלי `id` השרת בוחר מזהה, כמו קודם. (מיגרציה `20261002140000_meetup_client_id.sql`)

**כללי הערכים במפגש:** `station` הוא מזהה תחנה מהנתונים של האתר (`^[A-Za-z0-9_.:-]{1,64}$`), `note` עד 140 תווים.

**כתיבה ישירה מחזירה את השורה** כשמבקשים (`Prefer: return=representation`). עדכון של שורה שלא קיימת או לא שלי מחזיר רשימה ריקה, בלי שגיאה.

## Live location (group members see each other on the mountain)

Added 15.12.2026 (docs/ARCHITECTURE.md M-14, changed by M-15; migration `20261215120000_live_share.sql`). Additive: old apps ignore it. Shared fixture: `tools/fixtures/live-share.json` (rules in `tools/liveshare/rules.js`, words in `tools/fixtures/README.md`, "Live location"); the server proves its visibility and write cases on the real database (`server/tests/live.test.ts`), and each app proves `points` and `states` on its own code. **An app never decides who sees whom: it draws what the server returned.**

**The rules (enforced by the database, not the app):**
- **Consent per person per group:** one explicit yes on the group's card (`live_share_consent`). Never on by default, never by an admin for someone else. Declining = no call; the person stays in the group. An anonymous member may take part; no session = nothing.
- **Reciprocal:** I see a member's point only when, in one group, both of us have an active share (consented, not paused, `consent_until` in the future), neither blocked the other, and the point is under 10 minutes old. Otherwise the row is simply not returned (no error).
- **The consent ends** the day after the group's trip (`groups.ends_on + 1`, 00:00 UTC), or 30 days after the yes when the group has no end date; never more than 60 days. Then the card again.
- **Leaving, removal, group deletion, account deletion** delete the share (and, if it was the last active one, the point) in the same transaction.
- **The point:** one row per person, no history: degrees times 10,000 (rounded on the phone, about 11 m), accuracy in metres rounded up to 10 (10 to 200; worse than 200: send nothing). Only while I have an active share, only inside the Gudauri box (`lat_e4` 424310 to 425890, `lon_e4` 443878 to 445922; terrain bounds plus 1 km), at most one write every 5 s. The time is the server's.
- **Gone:** a point is not returned 10 minutes after its last write, and a job deletes it within a minute. Pausing or withdrawing my last active share deletes my point at once. A share is deleted when its consent ends.
- **No coordinates or group ids with positions** go to PostHog, Sentry or any log (m-7). The actions carry no coordinates.

**Actions** (`POST /functions/v1/api/<action>`):

| Action | Fields | Answer | Errors |
|---|---|---|---|
| `live_share_consent` | `group_id` | `{consent_until}`. Yes on the card; a second yes renews it and resumes | `not_member`, `trip_ended` |
| `live_share_pause` | `group_id?`, `paused` (boolean) | `{groups}`: how many shares changed. No `group_id` = every group (the pill). Pausing the last active share deletes my point. The pill's resume skips shares whose consent ended | `not_member`, `not_sharing` (no share in that group), `consent_ended` (resuming one group whose consent ended), `invalid_input` |
| `live_share_withdraw` | `group_id` | `{}`. Take back the yes (settings). Harmless when there is none | |
| `live_block` | `user_id` | `{}`. Hides both of us from each other in every group, at once. Only someone I share a group with | `not_member`, `invalid_input` (myself) |
| `live_unblock` | `user_id` | `{}`. Only my own block | |

**Writing my point** (direct, REST): upsert of my own row, no `user_id` (it is mine by default):

```
POST /rest/v1/live_positions?on_conflict=user_id
Prefer: resolution=merge-duplicates,return=minimal
{"lat_e4": 424578, "lon_e4": 444800, "acc_m": 20}
```

Errors come as `{"code": "P0001", "message": "<code>"}`: `not_sharing` (stop sending), `outside_area` (one line, stop until back inside), `rate_limited` (skip this one), `invalid_input`. Cadence (apps): every 15 s when moved more than 20 m, else every 60 s; only while the map with the sharing pill is in the foreground.

**Reading the points** (every 15 s while the map with sharing is visible, once on open and on return to the foreground; one call for all groups):

```
GET /rest/v1/live_positions?select=user_id,lat_e4,lon_e4,acc_m,updated_at
```

The answer has my own row and every point I may see now. Names and groups come from `group_members` (already read): a point is drawn for a member of a group where both of us have an active share (`live_shares`). By age (`now - updated_at`, server time): up to 60 s live, then "last seen N min ago" (fixture `states`). **Who in my group said yes or paused** (the group list, and the one-time "X joined" line from `group_members.joined_at`):

```
GET /rest/v1/live_shares?group_id=eq.<id>&select=user_id,consented_at,consent_until,paused
```

My blocks: `GET /rest/v1/live_blocks?select=blocked`. Realtime: `live_shares` and `live_blocks` changes only wake a read (section "זמן אמת"); positions are never on Realtime.

**Live location errors** are in the errors table below (moved in with the apps' messages, 16.12.2026): `not_sharing`, `consent_ended`, `trip_ended`, `outside_area` (own message), `rate_limited` and `not_yours` (general).

## Push to group admins (a new join request)

Added 16.12.2026 (docs/ARCHITECTURE.md M-16; migration `20261216230000_push_tokens.sql`). Additive: old apps ignore it, and an app that never registers a token gets no push. **Branch only until Pini's word; nothing applied to the live project.**

**What it does:** when someone asks to join a group that needs approval (`join_group` answers `pending`) or asks to be a member again (`request_reclaim` answers `pending`), the server sends one notification to every admin of that group who registered a device, except the person who asked. Nothing else ever sends a push: not approve, reject or cancel, and never to someone who is not an admin.

**What the notification carries (and nothing more):**
- **A text key, not a text.** The visible words come from the app's own strings, in the phone's language:
  - iPhone (APNs): `{"aps": {"alert": {"loc-key": "push_join_request"}, "sound": "default"}, "group_id": "<uuid>"}`.
  - Android (FCM v1): a data-only message `{"type": "join_request", "group_id": "<uuid>"}`; the app builds the notification from its own string, with the notification `tag` set to the group id.
- **The only data is the group id**, for the deep link to the group's requests tab.
- **Never:** a person's name, the group's name, the requester's id, a count of requests, or the invite code.

**Limits:**
- **One push per group per 10 minutes.** A second request within 10 minutes sends nothing; a later one replaces the earlier notification on the phone (`apns-collapse-id` = group id on iPhone, `tag` = group id on Android). Waiting requests are always visible in the app itself (the group's requests tab).
- **At most 10 devices per person** (`push_tokens_per_user` in `private.limits()`); registering an eleventh drops the oldest.
- **Sending never changes the answer of the join.** It runs after the commit, with a 5 s timeout per provider; every error is logged without the token.
- **Without the provider keys** (the function secrets, `server/README.md`) the server sends nothing and logs it once per start.

**Actions** (`POST /functions/v1/api/<action>`):

| Action | Fields | Answer | Errors |
|---|---|---|---|
| `register_push_token` | `token`, `platform` (`android` or `ios`), `env` (`prod`, or `sandbox` only for development builds of the iPhone app) | `{}`. Call on every app start while the notification permission is granted (it keeps the token fresh). A token already registered to someone else moves to me (a shared phone, a sign-out and another sign-in) | `invalid_input` |
| `unregister_push_token` | `token` | `{}`. Call on sign-out and when the person turns notifications off. Only my own token; harmless when it is not there | `invalid_input` |

**Token values:** iPhone: the APNs device token as hex (64 to 200 hex characters). Android: the FCM registration token (20 to 4096 characters of letters, digits and `_ : - .`). Anything else is `invalid_input`.

**Who may call:** anyone signed in (a guest too: merging the guest into an account moves the tokens). The app asks for the permission only for an admin, at a moment of value (the canvas decides); the server does not check the role here, because recipients are always read from the group's admins at send time.

**The token is deleted** (no client can read it; the table has no grants to apps):
- with the account (cascade), and on `unregister_push_token`;
- when Apple answers 410, or 400 `BadDeviceToken`, or Google answers `UNREGISTERED` or `NOT_FOUND`;
- by the daily `keepalive` when it was not registered again for 60 days.

**Measurement:** the app sends `notif_permission {state}` (`docs/GROWTH.md`); the server measures nothing about a request or a push.

## Ski-day day summaries (replaces the file upload)

23.12.2026, docs/handoff/2026-12-23-dayrec-light/BRIEF.md and docs/ARCHITECTURE.md follow-up 6; migration `20261223120000_dayrec_light.sql`. One small row per recorded day, no files, no coordinates, no clock times. It replaces the file upload of 22.12.2026, which was never switched on. Live since 23.12.2026; the switch is off in the migrations and set on the live project. **Checkpoints (`running` and the cap on sends, 24.12.2026, migration `20261224210000_dayrec_checkpoints.sql`) are branch only until Pini's word: no app sends them before they are live.**

**The one hard rule for the apps:** the upload never touches the recording. No edit to the recorder, its service, the engine or the analysis, and no new measurement in them; a separate worker reads finished day files and never runs while a recording is active. The one exception is a checkpoint (below), which only reads.

**What is sent:** one `dayrec_day_put` per finished recording (made from the first version that has this feature; older days are never sent). The phone picks `rec_id` once per recording and keeps it for every retry and re-analysis, so there is one row per recording.

**Checkpoints (24.12.2026, docs/ARCHITECTURE.md follow-up 8):** while a recording runs, the app may send the same summary of the day so far, with `health.end` `running`, under the `rec_id` that the final summary will use. The rules for a client:
- Every 15 minutes, never more often, and only when the summary changed since the last one that was taken. At stop, the usual final summary with its real `end`.
- Built from a read-only copy of the day file, outside the recorder and its thread: no lock and no write in the recorder's folder, a half-written last line dropped.
- A failed checkpoint is dropped and waits for the next tick: no retry, no burst. It does not change the try count or the waiting time of the final summary.
- **`bad_shape` on a checkpoint stops the checkpoints of that recording only:** its final summary is still sent, once, by its own rule below. `off`: no more checkpoints until `dayrec_config` says `summary: true` again. `rate_limited`: no more checkpoints that day (UTC); the final summary is still sent, by its own rule below.
- Once the final summary was sent, or the recording was deleted, no checkpoint of it is sent.
- A row that stays `running` is a recording whose end never arrived (the phone died, or the app was removed). A checkpoint that arrives after the final summary is answered `{}` and changes nothing, but it is counted in the 150 a day.

**The accepted card (`disclosure`, 25.12.2026, docs/ARCHITECTURE.md follow-up 27; branch only until Pini's word):** every `dayrec_day_put`, a checkpoint and a final summary alike, carries `disclosure`: the version of the recording card the person accepted, a whole number of 1 or more, at the top level beside `summary` (never inside it). Without it, or with anything else, the answer is `bad_shape` and nothing is written or counted. The server does not store it. No accepted card on the phone: the app sends nothing at all and the work waits. **Old test builds send no `disclosure` (Android preview `0.1.1553`, iPhone build 105): once this is live the server refuses them, by design; they never go to a store.** Until then the live server ignores the field, so a new build may already send it.

**Who:** anyone with a session. Someone who never signed in or joined gets an anonymous identity from the worker: created only when a finished day or a due checkpoint is waiting and `dayrec_config` answers `summary: true`, once per install, reused by every later feature (architect follow-up 13: by the upload worker only, never by the recorder, and never at record start or app open; offline or `rate_limited`: skip that checkpoint and try at the next tick, no retry loop).

| Action | Fields | Answer | Errors |
|---|---|---|---|
| `GET dayrec_config` (no session) | | `{"upload": false, "summary": true or false}` and nothing else; `Cache-Control: public, max-age=300, s-maxage=300`. **`upload` is `false` for good** (the builds of 22.12 read it and so send nothing). New builds read `summary`: `false`, a missing field, an error or an unknown answer means no identity and no send; while `false`, ask again at most once a day | none |
| `dayrec_day_put` | `rec_id` (uuid), `day` (`YYYY-MM-DD`, the date the recording began, on the mountain), `platform` (`android` or `ios`), `app_version` (1 to 32 characters), `summary` (below), `disclosure` (whole number, 1 or more; see "The accepted card") | `{}`. Insert or replace by `rec_id` | `off`, `bad_shape`, `rate_limited`, `not_yours`, `invalid_input` |
| `dayrec_day_delete` | `rec_id` | `{}`. Removes the row. Harmless when there is nothing (also for another person's `rec_id`: nothing happens) | `invalid_input` |
| `dayrec_delete` | `rec_id` | The same as `dayrec_day_delete` (kept for old builds) | `invalid_input` |
| `dayrec_delete_all` | | `{}`. Every row of mine ("delete all" in the app, an anonymous identity too) | |
| `dayrec_upload_begin`, `dayrec_upload_done` | anything | Always `off` (409); they touch nothing | `off` |

**The summary (allow-list v1).** The one definition is `server/supabase/functions/api/dayrec_allow.mjs`; the cases are in `tools/fixtures/dayrec-day.json`. **Anything not listed here is refused with `bad_shape`:** another key at any level, a wrong type, a number out of range, and a summary over 16 KB. Whole numbers start at 0; the top is 86,400 for seconds, 10,000 for counts and 200,000 for metres (`points`, one a second, goes to 86,400). The app clamps or leaves out a value over the top.

| Key | Required | Value |
|---|---|---|
| `v` | yes | `1` |
| `health` | yes | object, the keys below |
| `health.end` | yes | how the recording ended: `user`, `idle`, `outside`, `crash_recovery`, `full`, `auto`, `unknown`; or `running`, a checkpoint: it has not ended (24.12.2026) |
| `health.rec_s`, `health.points` | no | recorded seconds, sample count (both up to 86,400) |
| `health.coverage` | no | 0 to 1, at most 2 decimals |
| `health.gaps` | no | `{n, total_s, max_s}`, all three |
| `health.baro` | no | true or false |
| `health.analysis` | yes | `ok`, `no_points`, `failed`, `unknown` |
| `health.mode` | no | `day`, `run` |
| `totals` | yes | object; every key in it is optional: `descents`, `lifts`, `ski_dist_m`, `drop_m`, `ski_s`, `lift_s`, `lift_rise_m`, `falls` (numbers), `max_kmh` (number up to 200, or null), `stops` `{rest, queue, long}`, `offpiste` `{n, drop_m, dist_m}` |
| `seq` | yes | array of at most 200 items, in the order of the day; may be empty |
| `seq[].k` | yes | `lift`, `run`, `rest`, `queue`, `long`, `walk`, `ascent`, `drive` |
| `seq[].n` | yes | array of at most 8 keys, empty when unmatched or off-piste. For `lift`: the lift's `id` from `runs-and-lifts.json`, as a string (`"158744059"`). For everything else: piste `key`s as they are there (`"Soliko 1"`, `"New Goodaura"`, `"u473280432"`). A lift key is 1 to 12 digits; a piste key is letters, digits, spaces, hyphens and dots, at most 40 characters, starting with a letter or digit. Never another text; nothing is altered on the server |
| `seq[].s` | yes | seconds, never a clock time |
| `seq_more` | no | true when the day had more than 200 items and `seq` was shortened |
| `seq[].cut` | no | `true` only (leave it out otherwise): the item was interrupted by a recording gap, or reaches the end of a recording that did not end by the user (so also the item still going on in a `running` summary) |

**Never in the summary:** coordinates, any timestamp or clock time, device model, OS version, user text, the moments text, names of people. An over-long `seq` or `n` must be shortened by the app (keep the last 200 items and set `seq_more`; keep 8 keys). **No time of the send is stored either:** the row and the count of recordings keep dates only.

**Errors** (`{"error": "<code>"}`). They belong to a background worker: none is shown to the person, so they are not in the errors table below.

| Code | HTTP | Meaning | The app |
|---|---|---|---|
| `off` | 409 | The switch is off (also after the season's deletion date) | Sends nothing; tries again at the next app open |
| `bad_shape` | 400 | The summary is not exactly the shape above, or is over 16 KB; or `disclosure` is missing or not a whole number of 1 or more. Nothing is kept | Marks the recording as never to be sent |
| `rate_limited` | 400 | More than 6 new recordings in a day (UTC) or 60 in the season (or 500 a day from everyone together); or, for any summary, new or replaced, past the day's cap on sends from one person (UTC): 150 for a checkpoint, 180 for a final summary. The event reason is `rate` | Tries again another day |
| `not_yours` | 403 | This `rec_id` belongs to someone else | Picks a new `rec_id` |

**Re-sending** a `rec_id` replaces the row and does not count against the limits on recordings again. It does count in the cap on sends: past 150 in a day a checkpoint is refused (`dayrec_puts_per_day` in `private.limits()`), and a final summary only past 30 more (`dayrec_puts_final_extra`), so an end does not wait for the next day. Six recordings of six hours, 25 sends each, fit in the 150. Every summary answered `{}` counts, a late checkpoint too; a refused one does not; a delete gives no room back; a guest's count does not move in a merge.

**Deletion:** deleting a recording in the app calls `dayrec_day_delete` (best effort, retried); "delete all" calls `dayrec_delete_all`. Account deletion removes every row. Merging a guest into an account moves them. Everything is deleted on 31.5.2027.

**Who reads:** only the server side (service role). No client, admin page or key.

**Measurement:** the app sends `dayrec_upload` (`docs/GROWTH.md`); the server sends nothing and logs no user id, summary content or location for these actions.

## שגיאות

**שימו לב:** בשורות הטבלה כל מה שבין סימני קוד נקרא כקוד שגיאה (בדיקה באנדרואיד, `ErrorsTest`). שמות של פעולות כותבים בהן בלי סימני קוד.

**הודעה משלה (ד5):** "כן" = חובה שכל לקוח יציג לקוד הזה הודעה משלו, בשפה של האדם, שאומרת מה קרה ומה אפשר לעשות. "כללית" = תקלה של הלקוח או של השרת, שמספיקה לה ההודעה הכללית ("משהו השתבש, נסו שוב").

| קוד | מצב | פירוש | הודעה משלה |
|---|---|---|---|
| `invalid_input` | 400 | ערך חסר או לא תקין | כללית |
| `invalid_name` | 400 | שם ריק, ארוך מדי או עם תווי בקרה: שם של אדם (עד 40), או שם של קבוצה (עד 60) ביצירה ובעריכה של קבוצה (מ-3.10.2026; לפני כן קוד הקלט הכללי) | כן |
| `invalid_json` | 400 | הגוף לא JSON | כללית |
| `invalid_ticket` | 400 | כרטיס המיזוג פג או שגוי | כן |
| `not_signed_in` | 401 | אין חיבור, או שפג | כן |
| `must_register` | 403 | הפעולה דורשת חשבון גוגל או אפל | כן |
| `not_member` | 403 או 404 | לא חבר בקבוצה (או שהחבר המבוקש לא בה) | כן |
| `not_admin` | 403 | לא מנהל | כן |
| `not_found` | 404 | אין כזה | כן |
| `trip_not_in_group` | 404 | הטיול לא מוצג בקבוצה | כן |
| `unknown_action` | 404 | אין פעולה בשם הזה (לקוח חדש מול שרת ישן) | כן ("צריך לעדכן") |
| `use_post` | 405 | רק בקשות POST | כללית |
| `already_member` | 409 | כבר בקבוצה | כן |
| `group_full` | 409 | הקבוצה מלאה | כן |
| `group_has_admin` | 409 | לקבוצה כבר יש מנהל | כן |
| `last_admin` | 409 | אי אפשר להוריד את המנהל האחרון | כן |
| `admin_must_register` | 409 | מנהל חייב חשבון רשום | כן |
| `member_gone` | 409 | החבר שביקשו להיות כבר לא בקבוצה | כן |
| `member_owns_trip` | 409 | החבר מנהל את הטיסה שלו בעצמו | כן |
| `not_a_guest` | 409 | הפעולה רק לאורח | כללית |
| `request_closed` | 409 | הבקשה כבר טופלה | כן |
| `sign_in_instead` | 409 | החבר רשום: שייכנס עם החשבון | כן |
| `too_many_groups` | 409 | הגעת למכסת הקבוצות | כן |
| `use_leave_group` | 409 | להסיר את עצמך: "עזיבת הקבוצה" | כן |
| `conflict` | 409 | התנגשות (למשל השורה כבר לא קיימת) | כן ("נסו שוב") |
| `too_many_trips` | 409, או 400 בכתיבה ישירה | מכסת הטיולים | כן |
| `too_many_meetups` | 409, או 400 בכתיבה ישירה | מכסת המפגשים בקבוצה | כן |
| `trip_not_yours` | 409, או 400 בכתיבה ישירה | הטיול לא שלך | כן |
| `cannot_move_meetup` | 400 בכתיבה ישירה | אי אפשר להעביר מפגש לקבוצה אחרת | כללית |
| `server_error` | 500 | תקלה בשרת | כן ("נסו שוב מאוחר יותר") |
| `not_sharing` | 409, or 400 on a direct write | Live location: no active share (declined, paused, consent ended); on a position write, stop sending | yes |
| `consent_ended` | 409 | Live location: resuming a share whose consent ended; show the group's card again | yes |
| `trip_ended` | 409 | Live location: a yes for a group whose trip already ended | yes |
| `outside_area` | 400 on a direct write | Live location: the point is outside the Gudauri box; one line, send nothing more until back inside | yes |
| `rate_limited` | 400 on a direct write | Live location: a second position within 5 s; skip, send the next one later (the same code is also an invite status) | general |
| `not_yours` | 400 on a direct write | Live location: writing a row that is not mine | general |

**גם התשובות של פעולות ההצטרפות** (`status` שאינו `ok`, `joined` או `pending`: `invalid_code`, `rate_limited`, `group_full`, `already_member`, `no_such_member`, `sign_in_instead`) **חובה שיקבלו הודעה משלהן** בשני הלקוחות.

**בכתיבה ישירה לטבלאות** השגיאות מגיעות בצורה אחרת (`{"code": "...", "message": "..."}`). הלקוח באנדרואיד ממיר אותן לאותם קודים: הודעה של מגבלה (`P0001`) הופכת לקוד שבהודעה, ערך לא תקין ל-`invalid_input`, וסירוב של ההרשאות ל-`not_allowed`.

**קודים של הלקוח בלבד** (לא מהשרת): `not_allowed` (סירוב של ההרשאות בכתיבה ישירה; הודעה משלה), `no_session` (אין חיבור בטלפון, או שנגמר ולא חודש; הודעה משלה), `bad_response` (תשובה מוצלחת שאינה JSON, למשל דף של רשת ציבורית; כללית, ובתור הכתיבות נשמרת לניסיון חוזר, R-6), `http_<מצב>` (תשובה בלי קוד, למשל 502; כללית).

## זמן אמת

חיבור אחד לאפליקציה, ובתוכו ערוץ לכל דבר שמסך מציג.

```
wss://vanuhuzuhnljvcoihvys.supabase.co/realtime/v1/websocket?apikey=<המפתח הציבורי>&vsn=1.0.0
```

- **הצטרפות לערוץ** (פרוטוקול Phoenix):

  ```json
  {"topic": "realtime:group:<id>", "event": "phx_join", "ref": "1", "join_ref": "1",
   "payload": {"access_token": "<אסימון החיבור>",
     "config": {"postgres_changes": [{"event": "*", "schema": "public", "table": "meetups", "filter": "group_id=eq.<id>"}],
                "broadcast": {"self": false}, "presence": {"key": ""}, "private": false}}}
  ```

- **שינוי:** `{"event": "postgres_changes", "payload": {"data": {"table": "meetups", "type": "INSERT", ...}}}`.
- **פעימה** כל 25 שניות: `{"topic": "phoenix", "event": "heartbeat", "payload": {}, "ref": "n"}`.
- **אסימון שחודש:** `{"topic": "realtime:<ערוץ>", "event": "access_token", "payload": {"access_token": "..."}}`, אחרת השרת מפסיק לשלוח כשהישן פג.
- **אישור שהערוץ מחובר לטבלאות:** הודעה עם `"event": "system"` ו-`"Subscribed to PostgreSQL"`. שינויים שקרו לפניה לא יגיעו.

**הכלל: הודעה אומרת רק "משהו השתנה בטבלה הזו".** האפליקציה קוראת שוב את מה שהיא מציגה, דרך ההרשאות. לא סומכים על תוכן ההודעה. ככה גם אין דליפה: מחיקות לא עוברות דרך ההרשאות בסופבייס (רק המפתח של השורה), ואי אפשר לסנן אותן, ולכן מאזינים להן בלי סינון ומשתמשים רק בשם הטבלה.

**מה כל מסך מאזין לו:**

| ערוץ | טבלאות |
|---|---|
| קבוצה (`group:<id>`) | `groups` (`id=eq.<id>`), `group_members`, `meetups`, `invites`, `join_requests` (כולן `group_id=eq.<id>`); מחיקות ב-`group_members` וב-`meetups` בלי סינון; `trips` ו-`scores` בלי סינון (ההרשאות מסננות) |
| הקבוצות שלי (`me:<user>`) | `group_members` (`user_id=eq.<user>`), מחיקות ב-`group_members`, `join_requests` (`user_id=eq.<user>`), `groups` |
| Group, live location (`group:<id>`, added) | `live_shares` (`group_id=eq.<id>`) and its deletes without a filter; `live_blocks` without a filter (the rules show only mine). **Never `live_positions`:** points are polled (section "Live location") |

**אחרי ניתוק** (אין קליטה) מתחברים שוב עם המתנה שגדלה עד דקה, ו**קוראים הכל מחדש**, כי שינויים שקרו בזמן הניתוק לא יגיעו.

## עותק מקומי ועבודה בלי קליטה

(החלטה 28.) כל אפליקציה שומרת את מה שהיא מציגה, ומציגה אותו מיד, גם בלי קליטה, עם סימון של מתי נקרא לאחרונה.

**מה נשמר:** הקבוצות שלי והבקשות שלי; לכל קבוצה שנפתחה: הקבוצה, החברים, הטיסות שמוצגות בה, המפגשים, טבלאות השיאים, ההזמנה, ולמנהל גם הבקשות. **הכל באחסון הפרטי של האפליקציה בלבד,** ונמחק ביציאה מהחשבון או במחיקתו.

**כתיבה בלי קליטה:** מוצגת מיד, ונכנסת לתור שנשמר בטלפון. התור נשלח לפי הסדר כשהקליטה חוזרת: בפתיחת האפליקציה, כשהטלפון מקבל רשת, אחרי חיבור מחדש של זמן האמת, **ובניסיון חוזר לבד** אחרי המתנה שגדלה מ-5 שניות עד 5 דקות, כשהתור נתקע (אין קליטה, תקלה בשרת, או תשובה שאינה JSON; R-7).

| כתיבה | בלי קליטה | התנגשות |
|---|---|---|
| שיא (`submit_score`) | נכנס לתור | אין: נשמר רק הגבוה |
| מפגש: הוספה, שינוי, מחיקה | נכנס לתור. למפגש חדש מזהה זמני (`local:<uuid>`); ה-uuid הוא גם המזהה שנשלח לשרת, כך ששליחה חוזרת לא יוצרת כפילות | השמירה האחרונה גוברת |
| השם שלי והטיסה שלי בקבוצה (`set_my_membership`) | נכנס לתור, והחדש מחליף את הישן בתור | השמירה האחרונה גוברת |
| כל השאר (הצטרפות, יצירת קבוצה, ניהול, מחיקת חשבון) | **דורש קליטה.** המסך אומר שאין חיבור | |

**כתיבה שהשרת סירב לה** יוצאת מהתור, והקבוצה נקראת שוב, כדי שהמסך יראה את האמת.

## המגבלות

**המקור היחיד הוא הפונקציה `private.limits()` במסד הנתונים** (מיגרציה `20261003120000_limits_and_indexes.sql`, בשרת החי מ-3.10.2026). גם החוקים במסד הנתונים וגם קוד השרת קוראים ממנה. שינוי מספר: מיגרציה חדשה שמחליפה את הפונקציה, ועדכון הטבלה כאן.

| מה | כמה |
|---|---|
| טיולים לאדם | 20 |
| קבוצות שאדם יוצר | 20 |
| חברים בקבוצה | 100 |
| מפגשים בקבוצה | 300 |
| ניסיונות קוד שגויים | 5 ב-15 דקות ו-20 ביום לאדם, 60 בשעה לכתובת רשת |
| אורח שלא בשום קבוצה | נמחק אחרי 30 יום (לא אם יש לו טיול, שיא או הקלטה) |
| יומן הפעולות | 180 יום |
| Push devices per person | 10 (oldest dropped) |
| Push to a group | one per 10 minutes |
| Push token not registered again | deleted after 60 days |
| Ski-day recording (all files) | 4096 KB |
| New ski-day recordings per person | 6 in 24 hours, 60 in the season |
| New ski-day recordings, everyone | 500 in 24 hours |
| Ski-day uploads stop at | 90% of 1 GB file storage |
| Ski-day recordings kept until | 31.5.2027 |

## מדידה (ד4)

שני הלקוחות שולחים את אירועי החשבון והקבוצה לפי החוזה ב-`docs/GROWTH.md`, ובאותם רגעים:

- `sign_in` עם `method: guest` **כשנוצרת זהות אורח** (ההצטרפות הראשונה, `POST /auth/v1/signup`), ולא בכל פתיחה. `google` ו-`apple` כשהכניסה הצליחה.
- `group_join` **רק כשהאדם באמת הצטרף:** `status` הוא `joined`, או בקשה שמנהל אישר. לא על `already_member`, ולא על `pending`.
- `group_create`, `group_leave` ו-`account_delete` אחרי שהפעולה הצליחה.

## מימוש באנדרואיד

התיקייה:

```
app/android/app/src/main/java/io/github/pini236/skiapp/server/
```

בלי ספריית סופבייס: בקשות רגילות, ו-OkHttp לחיבור של זמן האמת. כל הקריאות חוסמות, ולכן קוראים להן מחוץ לחוט הראשי, חוץ מהמחלקה של העותק המקומי, שעובדת ברקע בעצמה.

| קובץ | מה |
|---|---|
| `Server.kt` | הבקשות, הכותרות, החידוש פעם אחת אחרי 401, והמרת השגיאות. אחד לאפליקציה: `Server.of(context)` |
| `Auth.kt` | החיבור: אורח, גוגל עם חיבור לאותה זהות, חידוש, שכחה |
| `Groups.kt` | פעולה לכל פעולה של השרת, וקריאות הטבלאות. `TripRow` ממיר את "הטיול שלך" לשורה ובחזרה |
| `Account.kt` | החשבון, השם והשפה, מיזוג, מחיקה |
| `Realtime.kt` | זמן האמת |
| `Sync.kt` | **מה שהמסכים קוראים ממנו:** העותק המקומי, זמן האמת והתור. אחד לאפליקציה: `Sync.of(context)` |
| `TripSync.kt` | "הטיול שלך" בשרת, אחרי כל שמירה בטלפון |

**איך מסך משתמש בזה:**

```kotlin
val sync = Sync.of(context)
val store = sync.group(groupId)
store.open()                                   // כשהמסך מוצג: קורא ומאזין
val snap by store.state.collectAsState()       // הקבוצה, מהטלפון ומהשרת
store.addMeetup(station, at)                   // מוצג מיד, נשלח כשיש קליטה
store.close()                                  // כשהמסך נסגר
sync.flush()                                   // בפתיחת האפליקציה
sync.forget()                                  // אחרי מחיקת חשבון או יציאה
```

פעולות שדורשות קליטה (הצטרפות, ניהול): דרך `sync.groups`, ואחריהן `store.refresh()`.

הבדיקות: `app/android/app/src/test/java/io/github/pini236/skiapp/server/`. הבדיקה מול השרת האמיתי רצה רק כשמבקשים אותה:

```
SERVER_LIVE=1 ./gradlew :app:testPreviewDebugUnitTest --tests '*LiveServerTest'
```

## מזג אוויר: `/api/weather` (החלטה 58, מ-6)

**מאושר בסקירת הארכיטקט עם שישה תיקונים (5.10.2026, `docs/ARCHITECTURE.md`). הקוד והבדיקות בריפו (`weather.ts`, `tests/weather.test.ts`, מיגרציה `20261005120000`); לא נפרס לשרת החי.** שני פרטים: `run` (ריצת התחזית) הוא `null`, כי Open-Meteo לא מוסר אותו; והפעולות `GET weather` ו-`GET status` ציבוריות בלי חיבור, ו-`POST fetch_weather` ו-`POST fetch_status` דורשות את הכותרת `x-fetch-secret` (בלעדיה `401`). **`fetch_status` (13.11.2026, S-20):** מביא את שני דפי MTA (`gudauri`, `kobi`), שומר רק רכבלים שהדף מסמן כסגורים (מצב 1 או 2) כ-`{open:false}`, בשמות שלנו; ערך אחר או מבנה לא מוכר נשמט, ואף פעם לא נשמר `open:true` עד שנראה דף פעיל. בלי נתון קריא: `502` והשורה הקודמת נשארת (או `404` בקריאה הציבורית אם אין). `updated` הוא זמן ההבאה, ו-`pistes` ריק. הלקוחות קוראים `GET https://gudauri-ski-trip.vercel.app/api/weather` (בלי חיבור ובלי כותרות מיוחדות). האתר מפנה אותה לפונקציה בסופבייס (`rewrites` ב-`site/vercel.json`, כמו `/api/status`), עם `Cache-Control: public, s-maxage=600`. **הקריאה הציבורית רק קוראת את השורה השמורה.** ההבאה מ-Open-Meteo (`ecmwf_ifs025`) פעם בשעה היא פעולה נפרדת שרק המשימה המתוזמנת מפעילה, עם סוד בכותרת; הלקוחות לא מחשבים סיכון ולא פונים ל-Open-Meteo.  **כשל בהבאה לא דורס את השורה הקודמת, ואף פעם לא נשמרת תשובה חלקית.** **לפני ההבאה הראשונה, או כשאין שורה: `404` בלי מטמון (לא `200` עם שדות ריקים);** לקוח שומר רק תשובות `200`. שגיאה היא תמיד בלי מטמון.

```
{
  "schema": 1,
  "updated": "2027-01-12T07:05:00Z",     // מתי השרת הביא (UTC)
  "model": "ecmwf_ifs025", "run": "2027-01-12T00:00:00Z",
  "points": [ { "id": "village" | "goodaura" | "sadzele", "lat", "lon", "elevation",
      "snow24": 5,                       // ס״מ שלג שירד ב-24 השעות שלפני updated
      "hourly": { "time": [...], "temp": [...], "wind": [...], "gust": [...], "dir": [...], "snow": [...], "vis": [...], "code": [...] },
      "daily":  { "date": [...], "tmin": [...], "tmax": [...], "snow": [...], "wind": [...], "gust": [...], "dir": [...] } } ],
  "ridge": { "hourly": { "time": [...], "wind700": [...], "risk": { "Sadzele": [...], "Kudebi": [...] } },
             "daily":  { "date": [...], "risk": { "Sadzele": [...], "Kudebi": [...] } } }
}
```

- **שלוש נקודות, קבועות בשרת:** `village` (2,170 מ׳, התחנה התחתונה של Goodaura), `goodaura` (2,710 מ׳, התחנה העליונה) ו-`sadzele` (3,240 מ׳, התחנה העליונה של Sadzele). הקואורדינטות מקצות הרכבלים ב-`site/data/runs-and-lifts.json`, והגובה מפורש לכל נקודה (`elevation` בבקשה).
- **`hourly`:** מערכים מקבילים, 72 שעות מהשעה העגולה של `updated`. `time` בשעון גודאורי (`Asia/Tbilisi`, UTC+4, בלי שעון קיץ) בלי אזור (`2027-01-12T11:00`). `temp` מעלות, `wind` ו-`gust` קמ״ש, `dir` מעלות מאיפה הרוח **נושבת**, `snow` ס״מ בשעה, `vis` מטרים, `code` קוד מזג אוויר של WMO. **`daily`:** 15 ימים, `date` כ-`YYYY-MM-DD`.
- **`null`** מותר בכל ערך במערכים ומוצג כ"אין נתון".
- **`snow24`:** שלג שירד ב-24 השעות **שלפני** `updated` (בבקשה `past_days=1`), לא התחזית. ערך חסר הוא `null`, ולא 0.
- **`ridge`:** רוח בשכבת `700hPa` (`wind700`, קמ״ש) ו-`risk` לכל אחד משני הרכבלים, באותם שמות כמו מפתחות `lifts` ב-`/api/status` (`Sadzele`, `Kudebi`): `low`, `medium` או `high`, לכל שעה ולכל יום. רכבל שאינו מופיע: בלי שורת סיכון.
- **הסיכון הוא הערכה, והספים בשרת בלבד** (טבלה, לא קוד: כיול בעונה בלי פריסה ובלי גרסה חדשה של אפליקציה; כל שינוי בספים נרשם ביומן הפעולות). **חישוב:** לכל שעה ולכל רכבל, הגבוה מבין `wind700` והמשבים בנקודה `sadzele`; הערך היומי הוא הגבוה בשעות הרכבלים (09:00 עד 17:00), לא ב-24 שעות. התחלה: עד 40 קמ״ש `low`, 40 עד 60 `medium`, מעל 60 `high`. נתון חי של `/api/status` גובר על ההערכה; ניסוח בלקוחות: "הערכה לפי התחזית, לא דיווח של אתר הסקי".
- **כללים לכל לקוח:** עדכנית עד 12 שעות מ-`updated`; בין 12 ל-48 שעות עם "תחזית ישנה"; מעל 48 שעות או בלי תשובה: "אין מידע", לא מנחשים. שעות שעברו לא מוצגות. הלקוח שומר את התשובה האחרונה לשימוש בלי קליטה ומציג "עודכן לפני X". האינטרפולציה לפי גובה (ראש מסלול ותחתיתו) נשארת בלקוח, לפי ערכי הבדיקה המשותפים ב-`tools/fixtures/weather-m6.json` (עיגול: חצי כלפי מעלה).
- **קרדיט חובה** (`CC BY 4.0`): "Weather data by Open-Meteo.com" עם קישור, בכל לקוח.
- **תאימות (כללי שינוי למעלה):** רק מוסיפים שדות; לקוח מתעלם משדה שאינו מכיר; שינוי שובר רק כ-`schema: 2` בכתובת חדשה. בשרת עדיין אין נתון: עד הפריסה הלקוחות עובדים מול התשובה לדוגמה.
- **תפעול:** `updated` ישן משלוש שעות מדליק התרעה: `.github/workflows/weather-freshness.yml` (כל שעתיים; `docs/OPERATIONS.md`). `POST fetch_weather` שנכשל עונה `502 {"error":"fetch_failed","reason":"..."}` (`reason` נוסף ב-25.11.2026, רק תוספת); ההבאה מנסה שוב על 429 ו-5xx (עד שלוש פעמים), ואם הוגדר הסוד `OPEN_METEO_API_KEY` פונה ל-`customer-api.open-meteo.com`. 24 קריאות ביום ל-Open-Meteo, מול 10,000 בחינם.

### `/api/status` (מ-2): התשתית, בלי המנתח

אותה כתובת ואותו פורמט שהלקוחות כבר קוראים; הקריאה רק קוראת שורה שמורה, וההבאה מ-MTA היא פעולה נפרדת עם סוד בכותרת; **"אין נתון" הוא `404` בלי מטמון, לא `200` עם `updated` ריק**; מצב הרכבלים במטמון של דקה (`s-maxage=60`), שגיאה תמיד בלי מטמון; נבדק בתצוגה מקדימה שהמטמון של Vercel עובד דרך ההפניה (`{updated, lifts: {<שם>: {open, reason}}, pistes: {<מפתח>: {open}}}`, `site/js/app.js` `LSTAT`). פעולה בשרת קוראת את הדף של MTA ושומרת את התוצאה; משימה בסופבייס (`pg_cron` עם `pg_net`) מפעילה אותה כל 10 דקות בשעות הרכבלים; האתר מפנה את `/api/status` אליה. **המנתח פעיל מ-12.12.2026** (`api` v14, משימה כל 10 דקות בדצמבר עד אפריל); `404` רק לפני ההבאה הראשונה (הלקוחות כבר מציגים "אין מידע עדכני").

**(12.12.2026) מקור ההבאה:** הדף `https://mta.ski/en/resorts/gudauri-kobi` (עמוד אחד לגודאורי ולקובי). השדה `reason` ברכבל הוא אופציונלי ומקבל רק `weather`, `technical`, `safety` או `maintenance`; הלקוחות עוד לא קוראים אותו. נכנסים רק `OPEN` ו-`CLOSED`; כל ערך אחר נשמט.

## באתר

הקובץ:

```
site/js/account.js
```

- **חשבונות וקבוצות באתר פעילים** (סבב 12, שלב 13.9): כניסה עם גוגל, אורח שמצטרף בהזמנה, יצירת קבוצה, מפגשים ושיאים.
- הספרייה הרשמית של סופבייס (`@supabase/supabase-js`) נטענת רק כשיש חיבור, או כשמישהו נכנס או פותח הזמנה. אורח שרק מסתכל לא נוגע בשרת.
- הכותרת `x-region: eu-central-1` נשלחת בכל קריאה לקוד השרת.
- אותם כללים כמו באנדרואיד: אורח רק כשמצטרפים, לא להחליף בשקט חיבור שנגמר, הודעת זמן אמת רק מעוררת קריאה מחדש, ועותק מקומי בדפדפן.

## באייפון

- **בלי ספרייה** (סקירת הארכיטקט, 21.10.2026): בקשות `URLSession` רגילות, וזמן אמת דרך `URLSessionWebSocketTask`. החיבור נשמר ב-Keychain, וחידוש האסימון רץ פעם אחת בכל רגע (`app/ios/Packages/GudiCore/Sources/GudiDomain/Server/`).
- הכותרת `x-region: eu-central-1` בקריאות לקוד השרת (`functions.invoke` עם `region`).
- אותם כללים, ועותק מקומי ותור לפי הטבלה למעלה.
