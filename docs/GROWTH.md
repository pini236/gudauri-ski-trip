# צמיחה: משתמשים, מדידה, המלצות ופרסום

**נקודת הפתיחה לסשן נפרד שמוקדש לזה.** נכתב ב-1.10.2026 לפי הבקשה של פיני. בא **אחרי** האפליקציה המקורית (`docs/APP-NATIVE.md`). המחקר הקיים על נותני שירות ומודעות, עם מקורות: `research/providers.md` (לא חוזרים עליו כאן). המעקב ב-`docs/STATUS.md` (שלב 14).

## המטרה של פיני (1.10.2026)

- לשתף את האתר והאפליקציה **בכל הקבוצות של הגולשים בגודאורי: ישראלים, מקומיים ותיירים**, ושכולם ישתמשו.
- **לדעת כמה נכנסו, כמה השתמשו, ובמה השתמשו.** לאסוף נתוני שימוש כמה שאפשר.
- **מקום להמלצות** על נותני שירות.
- **מקום לפרסומות:** פיני מפרסם בעצמו, או שאחרים פותחים בקשה לפרסום, או שזה מפנה אליו בהודעה.

## אתרי הסקי הבאים (החלטה 61, 6.10.2026)

החזון של פיני: האפליקציה פתוחה לכל אתר סקי שיש לו נתונים מספיקים. **הכיוון:** אחרי גודאורי (גרסה 1.0 והעונה הראשונה קודמות), אתר אחד בכל פעם, לפי שני צירים: נתונים שעוברים את כללי הדיוק ברישיון שמותר באפליקציה, וקהל, **ובמיוחד ישראלים** (רוסית וגאורגית הן רק השפות של גודאורי, לא קהל יעד). ההמלצה, ממתינה לפיני: Mayrhofen, אחר כך Grandvalira, ואז בולגריה (Bansko) אחרי בדיקת הקילומטרים החסרים במפה הפתוחה. הבידול מול האפליקציות הכלליות לא תלוי באתר: תלת-ממד, פרטי מסלול, עברית, וקבוצה עם טיסות ומפגשים. **הדירוג, המקורות והשאלות:** `research/resorts.md`. לא חוזרים עליהם כאן.

## מה צריך להשתנות כדי שזה יעבוד

**עודכן ב-4.10.2026** לפי המצב באתר החי ובריפו.

| נושא | היום | מה צריך |
|---|---|---|
| חשיפה במנועי חיפוש | **בוצע (25.10.2026, החלטה 73):** האתר פתוח לגוגל, עם `robots.txt` (בלי `?resort=`), `sitemap.xml`, `canonical`, כותרת ותיאור גנריים בארבע השפות ושם `Gudi` | `hreflang` לכל שפה; תמונת שיתוף חדשה; Google Search Console (פיני) |
| שפות | **בוצע:** ארבע שפות באתר, במשחקים ובאפליקציה (החלטות 32, 39); אנגלית כברירת מחדל לכל מי שאין לו עברית (החלטות 47, 48); דף הפרטיות בארבע השפות (החלטה 46). דף החנות ברוסית ובגאורגית מוכן (`i18n/store-listing.md`) | לבדוק שדף החנות בכל שפה מתאר רק מה שבאמת יש באפליקציה (שאלה פתוחה ב-`docs/STATUS.md`) |
| תוכן אישי של החבר׳ה | **בוצע:** הכרטיס והשמות ירדו מדף הבית ומהאתר (החלטה 42); כל אחד רואה את "הטיול שלך", וחברים רואים זה את זה דרך הקבוצה | |
| כתובת | כתובת של Vercel (החלטה 4); דומיין רק אם האפליקציה תצליח (החלטה 28) | **החלטה של פיני לפני ההפצה:** קישור שכבר הופץ קשה להחליף |
| תמונת שיתוף | `site/og.jpg` בעברית, עם "ינואר 2027", והתיאורים לשיתוף בעברית בקובץ הדף | תמונה כללית לכל שפה, בלי תאריכים של טיול מסוים (דרך הקנבס) |
| הורדת האפליקציה מהאתר | **בוצע (24.10.2026, סבב 26, החלטה 72):** השלט "אפליקציה לאנדרואיד" מוביל לגוגל פליי, עם `app_download` (`store: play`); במחשב גם קוד QR. ההתקנה נספרת באפליקציה לפי ה-`referrer`: `utm_source=site` עם `utm_medium=home_board` (השלט) או `home_qr` (הסריקה, או התג הרשמי בכרטיס שבמחשב) | **סבב 37 (6.11.2026):** שלט ל-App Store, קוד QR שני ו-`/app` שמוביל לחנות של כל טלפון, עם `app_download` ו-`store: appstore`; קמפיין אפל (`ct=home_qr` בקוד) לא ייספר באפליקציה עד שיש אסימון ספק `pt` |
| קישור לאפליקציה לשיתוף | **בוצע (25.10.2026, סבב 28, החלטה 75):** `https://gudauri-ski-trip.vercel.app/app`, כי קישור לגוגל פליי מופיע בוואטסאפ בלי תמונה. ההתקנה נספרת עם `utm_medium=app_link`, ו-`utm_source` מהכתובת: `/app?s=whatsapp` (ברירת מחדל `share`). בלי מדידה בדף עצמו | כשיש App Store: אותו קישור לאייפון |
| מזהה מבקר ופרסומות | מזהה אקראי בזיכרון הדפדפן (החלטה 37). מדיניות הפרטיות אומרת "אין פרסומות" | לפני היציאה לציבור: בדיקה מול GDPR (החלטה 37). לפני מודעה ראשונה: עדכון המדיניות, באישור פיני |

## מדידת שימוש

**מה רוצים לדעת:** כמה ביקורים ומבקרים ייחודיים, מאיזו קבוצה או מקור הגיעו, מאיזו מדינה ובאיזו שפה, אתר או אפליקציה, ובמה השתמשו.

### רשימת האירועים (סופית, 1.10.2026)

**הרשימה הזו היא החוזה.** אותם שמות ואותם מאפיינים באתר, באנדרואיד ובאייפון. אירוע חדש או מאפיין חדש נכנסים קודם לכאן, ורק אז לקוד. שמות באנגלית, באותיות קטנות עם קו תחתון, בצורה `<נושא>_<פעולה>`. היא מחליפה את הטבלה המוצעת שהייתה כאן (`page_view` נקרא עכשיו `screen_view`, כי באפליקציה אין דפים).

**מה אסור לשלוח, באף אירוע ובאף מאפיין** (החלטה 32 ו-`docs/PRIVACY.md`):
- שמות, מיילים, טלפונים, שמות החבר׳ה, מספרי טיסה, תאריכי טיסה אישיים, קודים של קבוצות וקישורי הזמנה.
- טקסט חופשי שהמשתמש הקליד (חיפוש, שם עסק בטופס פרסום, הערות).
- מיקום (גם לא מעוגל), כתובת IP, מזהה פרסום (`AD_ID`), מזהה מכשיר של היצרן.
- מזהה של חשבון (`identify`): לא מקשרים אירועים לחשבון, גם אחרי ההתחברות (שלב 13.5).
- **כתובת הדף** (הכלים שולחים אותה לבד: `$current_url`, `$pathname`, `$referrer` ב-PostHog, `request.url` והניווט ב-Sentry): נשלחת מנוקה, כי בה קוד ההזמנה, אסימון הקישור ומזהה הקבוצה. נשארים הדף (`/j`, `/join`), החלק הראשון של ה-`#` ופרמטרי `utm_*` בלבד. באתר: `cleanUrl` ב-`site/js/telemetry.js`, עם בדיקה (`tests/telemetry.spec.ts`). באפליקציה אין כתובות באירועים.

**מאפיינים שנשלחים עם כל אירוע** (נרשמים פעם אחת, `register`):

| מאפיין | ערכים | הערה |
|---|---|---|
| `platform` | `web`, `android`, `ios` | |
| `app_version` | למשל `0.1.4`; באתר: הקומיט הקצר | |
| `build` | `debug`, `test`, `store`, `web` | את `debug` ו-`test` מסננים בלוח, כדי שהבדיקות לא ייספרו. **באנדרואיד ובאייפון נשלח בכל אירוע**, ולא כמאפיין קבוע: ספריית PostHog שומרת את השם `build` לעצמה, ובלי הודעה זורקת אותו מהמאפיינים הקבועים |
| `lang` | `he`, `en`, `ru`, `ka` | שפת הממשק בפועל |
| `lang_source` | `auto`, `manual` | לפי המכשיר או בחירה בהגדרות |
| `theme` | `auto`, `day`, `night` | הבחירה בכפתור יום ולילה |
| `device_class` | `phone`, `tablet`, `desktop` | לפי רוחב המסך, לא לפי דגם |
| `$device_model`, `$os_version` | for example `iPhone18,2` and `27.1` | (28.12.2026, architect follow-up 31) PostHog's own keys: on Android its library sends them; the iPhone app sends them itself, on every event |
| `resort` | `gudauri`, `soelden` | איזה אתר סקי מוצג (החלטה 68, באתר מ-6.10.2026; תוספת בלבד). באפליקציות: כשיהיו בהן כמה אתרים |
| `is_internal` | `true` רק במכשיר שסומן ידנית כפנימי (פיני, בודקים); אחרת לא נשלח | **החלטה חדשה (22.11.2026).** באפליקציה: מתג נסתר בהגדרות (מגע ארוך על מספר הגרסה), נשמר בטלפון. באתר: `?internal=1` נשמר בדפדפן, ו-`?internal=0` מבטל. הלוח "משתמשים אמיתיים" מוציא אותו |
| `install_channel` | אנדרואיד: `store`, `sideload`, `preview`, `emulator`, ו-`unknown` כשאין התאמה; אייפון: `appstore`, `testflight`, `simulator`; אתר: `web` | **החלטה חדשה (22.11.2026).** איך הותקנה האפליקציה, לפי החנות שהתקינה (`installingPackageName` באנדרואיד, סוג הקבלה באייפון). בלי מזהה ובלי מידע על האדם. גוגל פליי לא מבדילה בין בדיקה סגורה לייצור, ולכן בודקים שנשארו בערוץ הבדיקה מסמנים `is_internal` |

**מקור ההגעה:** באתר, PostHog שומר לבד את פרמטרי ה-`utm` של הביקור הראשון (`$initial_utm_source` וחבריו). באנדרואיד, מקור ההתקנה מגוגל פליי (`Install Referrer`) נשלח פעם אחת כ-`app_open` עם `source`. באייפון אין מקבילה בלי מזהה פרסום, ולכן רק מה שהחנות עצמה מראה.

**מדדי פתיחה והתקנה (בקשת פיני, 6.10.2026):** באנדרואיד כל `app_open` נושא גם `first_open` (boolean): `true` רק בפתיחה המדווחת הראשונה של התקנה טרייה מזוהה; `false` בחזרה מהרקע ובפתיחות הבאות. אירועי גרסאות ישנות ללא המאפיין אינם התקנה חדשה. בעת שדרוג לא מסווגים משתמש קיים כחדש; התקנה שעודכנה לפני הפתיחה הראשונה אינה נכללת במדד הזה. זהו מספר התקנות שנפתחו ונמדדו, לא הורדות החנות ולא מספר אנשים. הורדה/התקנה שלא נפתחה נמדדת ב־Play Console בלבד; לחיצה על `app_download` היא לחיצה בלבד. ההגדרות, המסננים ושאילתות הלוח ב־[ANALYTICS.md](ANALYTICS.md). אין תוספת מזהה, `identify` או איסוף נתונים אישיים.

**האירועים:**

| אירוע | מתי | מאפיינים |
|---|---|---|
| `app_open` | פתיחה (באתר: טעינה ראשונה של הדף; באנדרואיד, מ־7.10.2026: פתיחה קרה פעם אחת לתהליך, וגם חזרה מהרקע עם `cold: false`; יצירה מחדש של מסך בגלל סיבוב או שינוי שפה אינה פתיחה נוספת) | `source`: `direct`, `link`, `share_link` (קישור עם `utm_medium=share`, שהאפליקציה או האתר שיתפו), `store` (הפתיחה הראשונה של התקנה מגוגל פליי, עם `utm_source`, `utm_medium`, `utm_campaign` מהקישור לחנות, אם יש), `notification`; `cold`: true/false (באפליקציה); `first_open`: true/false (באנדרואיד, לפי הגדרת ההתקנה הטרייה למעלה) |
| `screen_view` | כל מעבר מסך | `screen`: `home`, `map`, `meet`, `games`, `about`, `privacy`, `support` (דף התמיכה, באתר מ-31.10.2026), `game`, `trip` (טופס "הטיול שלך", באפליקציה מ-2.10.2026 ובאתר מ-2.10.2026), `signin`, `account`, `join`, `group` (כניסה, חשבון, הזמנה וקבוצה; באתר ובאנדרואיד מ-2.10.2026); `game` כשהמסך הוא משחק |
| `lang_set` | בחירת שפה בהגדרות | `lang`, `previous` |
| `theme_set` | לחיצה על כפתור יום ולילה | `mode`: `auto`, `day`, `night` |
| `resort_set` | בחירת אתר סקי אחר בבורר (סבב 23, החלטה 68; באתר) | `resort`, `from` |
| `ticket_swap` | החלפה בין כרטיס הלוך לחזור | `to`: `out`, `ret` |
| `ticket_tear` | תלישת הספח | `leg`: `out`, `ret` |
| `map_view` | מעבר בין תלת-ממד למבט על | `view`: `3d`, `2d` |
| `map_fallback` | התלת-ממד לא עלה והאתר עבר למבט על | `reason`: `no_webgl`, `lib_failed` |
| `map_filter` | שינוי סינון | `filter`: `green`, `blue`, `red`, `black`, `lifts`, `unnamed`; `on`: true/false |
| `run_open` | פתיחת מסלול | `run` (מפתח המסלול, למשל `Tatra 2`); `color`; `via`: `map`, `list`, `swipe`, `link`, `meet` (בלי חיפוש, החלטה 50) |
| `run_profile_scrub` | גרירה על פרופיל הגובה (פעם אחת לכל פתיחת מסלול) | `run` |
| `run_fly_start` | התחלת טיסה במורד המסלול | `run` |
| `run_fly_end` | סוף הטיסה או עצירה | `run`; `completed`: true/false; `seconds` |
| `run_share` | שיתוף מסלול | `run`; `method`: `whatsapp`, `native`, `copy` |
| `lift_open` | פתיחת רכבל | `lift` (השם כמו בנתונים) |
| `video_play` | ניגון סרטון בפרטי מסלול | `run`; `video` (מזהה הסרטון ביוטיוב, ציבורי) |
| `status_view` | הצגת מצב הרכבלים (פעם אחת לכל כניסה למפה) | `state`: `none`, `stale`, `fresh`; `open`, `total` (מספרים, רק ב-`fresh`) |
| `status_only_open` | "רק מה שפתוח בשבילי" | `on`: true/false |
| `location_toggle` | "איפה אני" נדלק (עם התוצאה הראשונה) או נכבה (סבב 19, מ-7) | `on`: true/false; `result` (כשנדלק): `granted`, `approximate`, `denied`, `unavailable`, `outside`. **בלי** שם מסלול, קואורדינטות או כל פרט על המקום |
| `dayrec_start` | יום גלישה מתחיל בנגיעה (החלטה 76, מ-8; אנדרואיד ואייפון בלבד) | **בלי מאפיינים** ובלי מיקום. iPhone (28.12.2026, architect follow-up 31): `location_auth` (`always`, `when_in_use`, `denied`, `restricted`, `not_determined`), `location_precise` (true or false) and `low_power` (true or false), as they are at that moment: settings of the phone, never a place |
| `dayrec_stop` | יום גלישה נגמר | `minutes` (מספר); `reason`: `user`, `idle`, `outside`, `crash_recovery`, `full` (היומן הגיע ל-10 מגה-בייט), `auto` (מדידת ירידה אחת שנעצרה לבד; כשהמסך הזה יבוא). `runs` ו-`lifts` יתווספו עם המנתח. **בלי** מיקום, שם מסלול ומהירות. iPhone: `location_auth`, `location_precise`, `low_power` as in `dayrec_start`, and `perm_lost` (28.12.2026, follow-up 32; true or false): the location permission or its precision went down at any time in this recording, also when it came back |
| `dayrec_cut` | (28.12.2026, architect follow-up 29; iPhone only for now) the app opened and found a recording that never got its stop; once for each cut | `gap_min` (whole minutes from the last reading on the phone to this launch, at most 1440); `last_state`: `foreground`, `background`, `unknown` (nothing was kept, for example a day from an older version); `crashed` (Sentry says the last run crashed; false also when the reports are off); `terminated` (iOS told the app that it is closing: a weak hint only, true or false, and no proof of the user swiping the app away nor of the system closing it); `updated` (another app version than the one that recorded); `perm_lost` as in `dayrec_stop`. `location_auth`, `location_precise`, `low_power` as in `dayrec_start`, as they are at this launch and not when the recording was cut. A restart of the phone is not told: what comes from its start time may not leave the phone (Apple, follow-up 30). **Never** a position, a run or lift name, a time of day or an id of the recording |
| `dayrec_resume` | (28.12.2026, the same; iPhone only for now) a cut recording goes on. No second `dayrec_start`; its `dayrec_stop` counts `minutes` from the first start | `auto`: `true` by itself at the launch, `false` by the button; `gap_min` as above; `location_auth`, `location_precise`, `low_power` as in `dayrec_start` |
| `dayrec_perm` | (28.12.2026, architect follow-up 31; iPhone only for now) the location permission or its precision changed while recording; once for each change | `location_auth`, `location_precise`: the new ones. **Reading a start with no stop:** with a `dayrec_cut` the app was closed; with neither, but later events of the same id, the message was lost; with no later event it cannot be told from an app never opened again |
| `dayrec_upload` | (22.12.2026; changed 23.12.2026 to the day summary, apps only) the outcome of sending one finished recording's summary. `ok` and `failed`: each time; `no_conn`: at most once a day per recording; `off`: at most once a day per phone (so the kill switch is visible) | `result`: `ok`, `failed`, `off`, `no_conn`; `phase` (24.12.2026, only with checkpoints): `running` for a checkpoint sent during the recording, left out for the final summary, so older builds read the same. For `running` only `ok` (the first of a recording) and `failed` (once per recording and `reason`), without `attempts`; never `off` or `no_conn`; `attempts` (number, tries for this recording so far); `ms` (number, `ok` and `failed` only); `reason` (`failed` only, a code from this list: `network`, `timeout`, `server`, `not_signed_in`, `rate`, `bad_shape`, `not_yours`, `file` (the phone's own file could not be read), `unknown`). No `kb` (dropped 23.12). **Never** `rec_id` or anything else that links an event to a server row, location, speed, run or lift names, time of day, user ids or summary content. A failure also goes to Sentry as one grouped error per `reason`, with no summary content and no `rec_id`. A client emits it only after this row exists |
| `weather_view` | שכבת מזג האוויר, תנאי המסלול או לוח "היום" מוצגים (סבב 19, מ-6) | `where`: `map`, `run`, `home`; `state`: `fresh`, `stale`, `none` |
| `meet_pick` | בחירת נקודה | `kind`: `station`, `preset`; `station` (שם התחנה) או `preset`: `morning`, `noon`, `end` |
| `meet_clear` | ביטול הבחירה | `via`: `button`, `map`, `pin`, `card` |
| `meet_undo` | "החזרה" אחרי ביטול | |
| `meet_share` | שיתוף נקודת מפגש | `method`: `whatsapp`, `image`, `copy` |
| `meet_link_open` | פתיחה מקישור של נקודת מפגש | |
| `game_start` | התחלת משחק | `game`: `descent`, `school`, `fresh`, `merge`, `snowball`; `level` (מסלול, שיעור או יריב, אם יש) (3.12.2026, Yaniv): `game` also `yaniv`; for `yaniv` add `mode`: `bots`, `real_cards`; `seats` (number); never names, cards or sums (8.12.2026, אליאס): `game` also `explain`; for `explain` add `mode`: `pass`, `forehead`; `teams` (number); never team names, words, packs' words or scores of a team |
| `game_end` | סוף משחק, יציאה או הפסד | `game`; `level`; `score`; `seconds`; `completed`: true/false; `best`: true/false (שיא חדש). **`score` הוא הניקוד שהמשחק מציג** (בירידה: הנקודות, לא מספר הסלטות; בבית הספר לסקי: הכוכבים בשיעור). טבלת השיאים בקבוצה נבנית ממנו: בבית הספר לסקי סכום הכוכבים הטובים בכל שיעור, ובשאר המשחקים הניקוד הגבוה (2.10.2026) (3.12.2026, Yaniv): for `yaniv` also `mode`, `seats`, `rounds` (number played) and `result`: `won`, `lost` for `bots`; `finished`, `left` for `real_cards`; never names, cards or sums (8.12.2026, אליאס): for `explain` also `mode` (`pass`, `forehead`), `teams`, `rounds` (number played) and `result`: `finished`, `left`; never team names, words or a team's score |
| `game_round` | (3.12.2026, new, Yaniv only) a Yaniv round ended | `game`: `yaniv`; `mode`; `seats`; `round` (number); `called`: `yaniv`, `assaf`. Never names, cards or sums. A client emits it only after this row exists |
| `loc_share_start` | (15.12.2026, new, apps only, group live location, M-15) a person said yes on the group's location card | `groups_count` (number, 1 or more). Never coordinates, group ids, group or person names, or distances. Sent once per yes, not at every app start. |
| `loc_share_stop` | (15.12.2026, new, apps only, group live location, M-15) sharing stopped by the person or by the rules | `reason`: `paused`, `withdrawn`, `trip_ended`, `left_group`. Never coordinates or ids. A pause that is resumed still counts as a stop with `paused`. |
| `notif_permission` | (16.12.2026, new, apps only, push to a group admin, M-16) the outcome of the notification permission ask, once per ask | `state`: `granted`, `denied`, `already` (permission was already given, no ask shown), `skipped` (the admin closed our card before the system ask). Never user ids, group ids, group or person names, tokens, counts or location. Sent only where the ask is shown (an admin); a client emits it only after this row exists |
| `settings_change` | שינוי בהגדרות | `setting`: `sound`, `haptics`, `analytics`; `on`: true/false |
| `best_reset` | איפוס השיאים | |
| `app_download` | לחיצה על הורדה או על קישור לחנות | `store`: `play`, `appstore`, `apk`; `placement`: `home`, `about`, `banner`; **(6.12.2026, promo launch, `/app` only)** `link_source` (the lowercase `s` value, `[a-z0-9_-]`, max 40, default `share`), `trigger`: `redirect` (a phone sent on to its store) or `badge` (a click on a store badge) |
| `app_link_view` | **(6.12.2026, new, `/app` only)** a visible view of the short link `/app?s=<group>` | `link_source` (as above); `platform_guess`: `android`, `ios`, `desktop`; `lang`. Sent by one `navigator.sendBeacon` from `site/js/app-link.js`, with no PostHog library and no stored id (a fresh random id per view, `$process_person_profile: false`), so the redirect never waits. Not sent when the analytics switch is off, in an `is_internal` browser, when the page is hidden, or for crawlers. The field is `link_source`, never `source` (`app_open.source` is an enum). A link names a group, never a person; the same value is the Play `utm_source` (with `utm_campaign=launch-2026`) and the Apple `ct` |
| `provider_view` | הצגת נותן שירות (פעם אחת לכל מסך) | `provider` (מזהה מהקובץ); `category`; `placement` |
| `provider_click` | לחיצה על נותן שירות | `provider`; `category`; `placement`; `channel`: `site`, `whatsapp`, `instagram`, `phone` |
| `ad_view` | מודעה נראתה לפחות שנייה, חצי ממנה במסך | `ad` (מזהה מהקובץ); `placement` |
| `ad_click` | לחיצה על מודעה | `ad`; `placement` |
| `ad_request` | שליחת בקשה לפרסום | `category` (מהרשימה, לא טקסט חופשי) |

**אחרי שלב 13.5 (חשבונות וקבוצה)** נוספים, בלי מזהים (באנדרואיד מ-2.10.2026, `group/MeasuredGroupApi.kt`, אחרי שהפעולה הצליחה; `group_join` רק כשנכנסים, לא כשהבקשה מחכה למנהל): `sign_in` (`method`: `google`, `apple`, `guest`), `sign_out`, `account_delete`, `group_create`, `group_join` (`via`: `code`, `link`), `group_leave`, `meetup_create` (`reminder`: true/false). לא נשלח מזהה קבוצה ולא מספר החברים המדויק.

**מתוכנן: הסיפור של היום** (אנליסט הנתונים, 31.10.2026, לפי `docs/AI-PRODUCT.md`, הזדמנות 1, והקובץ `docs/handoff/2026-10-30-dayrec-moments-copy/README.md`). **עוד לא בקוד ועוד לא בלוח.** לפני המימוש: בדיקת פרטיות אצל התפקיד המשפטי, וסקירת הארכיטקט. הם נכנסים לקוד רק אחרי שפיני מאשר את מסכי הסיפור.

| אירוע | מתי | מאפיינים |
|---|---|---|
| `story_view` | הסיפור של היום מוצג (מסך סוף היום, או פתיחה מהכרטיס על הרכבל) | `moments`: מספר הרגעים בסיפור (0 עד 3); `surface`: `end_of_day`, `lift_card` |
| `story_share` | הסיפור יצא בשיתוף | `method`: `whatsapp`, `image`, `native`, `copy`, `video` (סרטון של דקה, נבנה בטלפון; עיצוב מחדש, סבב 4, L11, גרסת הבדיקה), `save` (שמירה בטלפון במקום שיתוף, תמונה או סרטון); `top`: **סוג** הרגע הראשון בכרטיס, מתוך הרשימה הסגורה `fastest`, `longest_descent`, `first_color`, `new_runs`, `record`, `all_color`, `queue`, `queue_pattern`, `vs_day`, `flow`, `favorite`, `time_split`, `steepest`, `drop_compare`, `tomorrow`, `trip`, ובכל מקרה אחר `other` |

**הגבולות של `top`:** רק שם סוג הרגע. **אף פעם** לא שם מסלול או רכבל, צבע, מהירות, מרחק, גובה, שעה או מיקום, גם לא כחלק מהערך: למשל `first_color` ולא `first_color.red`, ו-`record` ולא סוג השיא. נפילה ואוף-פיסט (`fall`, `offpiste`) לא נשלחים בשמם אלא כ-`other`, כי הם נשארים אצל הגולש (`docs/AI-PRODUCT.md`, שאלה 5). **המדד:** שיתופים מתוך הצפיות, לפי `top`, כדי ללמוד איזו תובנה אנשים משתפים (יעד ראשון 15 עד 20 אחוז, שם).

**שגיאות וקריסות** הולכות ל-Sentry, לא ל-PostHog (אלא אם בשלד יוחלט על כלי אחד, `docs/APP-NATIVE.md`).

**"משתמשים אמיתיים" (22.11.2026):** לוח חדש, https://eu.posthog.com/project/291066/dashboard/1140113 , מוצמד. כל גרף קורא מהתצוגה `real_events` (PostHog, SQL) שהיא ההגדרה היחידה של משתמש אמיתי: חנות או אתר, בלי אמולטור, בוטים (באתר בלבד, כי PostHog מסמן כל אירוע של האייפון כבוט), גרסאות בדיקה, `is_internal`, ובודקים שהיו לפני ההשקה בחנות (אנדרואיד לפני 23.10.2026, אייפון לפני 6.11.2026). **אין זיהוי של אדם בשם:** המדידה נשארת אנונימית (החלטה 32). **הלוח הישן** מציג את כל התנועה.

**הלוח ב-PostHog (2.10.2026):** "גודאורי: המסך של המדידה", https://eu.posthog.com/project/291066/dashboard/990610 , מוצמד בפרויקט. 22 גרפים לפי הטבלה למעלה, בשבעה חלקים: כמה משתמשים ובמה (כולל חוזרים), מאיפה הגיעו ומי הם (מקור, `utm_source`, מדינה, שפה, מכשיר), המפה והמסלולים, משחקים (מי משחק, כמה זמן, אחוז שמסיימים), כרטיס, מפגש, רכבלים, גרסאות והגדרות, והשלבים הבאים (חשבונות וקבוצות, נותני שירות ומודעות), שמתמלאים לבד כשהאירועים שלהם מתחילים להגיע. כל גרף מסנן אמולטור ואת `build` של `debug` ו-`test`. **רובוטי הבדיקה של גוגל פליי** (הדוח שלפני השחרור, בטלפונים של Firebase Test Lab) לא שולחים לכאן כלום מ-5.10.2026: האפליקציה מזהה אותם לפי ההגדרה `firebase.test.lab`, והקריסות שלהם מגיעות ל-Sentry בסביבה `test-lab`. **ריצת האמולטור ב-GitHub** (בנייה של פיתוח, או כל בנייה על חומרה של אמולטור) שולחת ל-Sentry בסביבה `qa` (פיני אישר, 6.10.2026, אחרי `GUDI-ANDROID-4`), כדי שתקלות שלה לא יתערבבו עם גרסת הבדיקה בטלפונים; בדיקת ההגעה בסוף הריצה ממשיכה לעבוד. עד 0.1.68 הם נספרו כשימוש. **אירוע או מאפיין חדש בטבלה:** להוסיף לו גרף בלוח באותה עבודה. **(5.10.2026, סבב 19)** נוספו "מזג אוויר: איפה מסתכלים, והאם יש תחזית" (`weather_view` לפי `where` ו-`state`) ו"איפה אני: הדלקות והתוצאה" (`location_toggle` עם `on` לפי `result`, בלי שום מיקום), 24 גרפים בסך הכל.

**הגדרות הכלי** (בשלוש הפלטפורמות):
- שרת באירופה (`eu.i.posthog.com`), ובהגדרות הפרויקט "Discard client IP data".
- ב־PostHog: בלי `autocapture`, בלי הקלטת מסך, בלי מפות חום. רק האירועים שבטבלה.
- **הקלטות באנדרואיד בלבד (7.10.2026):** פיילוט Sentry כבוי כברירת מחדל ומצריך הסכמה נפרדת וגם מדידה פעילה. מוקלטים רק רשימת המשחקים ומסכי המשחקים, עם מיסוך אוטומטי של רכיבי ממשק; תוכן המשחק עשוי להופיע בהקלטה. מפה, מיקום, בית, טיול, חשבון וקבוצות אינם מוקלטים. כיבוי ההקלטה או המדידה עוצר הקלטה ומשלוח מקטעים נוספים. באתר ובאייפון אין מימוש הקלטה. הכללים המלאים ב־[PRIVACY.md](PRIVACY.md), והכיסוי הנוכחי ב־[PARITY.md](PARITY.md); ההקלטה עדיין מחייבת אימות בטלפון אמיתי.
- `person_profiles: 'identified_only'` ובלי `identify`, כך שאין פרופיל אישי לאף אחד.
- מתג כיבוי בהגדרות (`opt_out_capturing`), שנשמר במכשיר. כשהוא כבוי לא נשלח כלום, גם לא `settings_change` על הכיבוי עצמו.
- **מזהה מבקר באתר (החלטה 37):** מזהה אקראי בזיכרון הדפדפן (`persistence: 'localStorage'`), בלי עוגיות, כדי לספור מבקרים חוזרים. זה מה שרוב כלי המדידה עושים. **הסתייגות:** באירופה (GDPR וחוק העוגיות) גם שמירה בזיכרון הדפדפן נחשבת כמו עוגייה, ועלולה לדרוש הסכמה. לבדוק לפני היציאה לציבור. אם צריך, למבקרים מאירופה עוברים למצב בלי שמירה (`persistence: 'memory'`, או מצב "בלי עוגיות" של PostHog, לאמת שקיים), ואז כל ביקור נספר כחדש.
- **אתר או אפליקציה:** כל אירוע נושא `platform` (`web`, `android`, `ios`), ולכן בלוח רואים בנפרד כמה השתמשו באתר וכמה באפליקציה. קישור מהאפליקציה לאתר (למשל שיתוף, מדיניות הפרטיות) נושא `utm_source=app`, וכך יודעים שביקור באתר הגיע מהאפליקציה. **אי אפשר לדעת שאותו אדם הוא גם משתמש באתר וגם באפליקציה,** כי אין קישור בין המזהים (בכוונה, בלי `identify`).

**איך יודעים מאיזו קבוצה הגיעו:** קישור שונה לכל ערוץ, עם `utm_source` ו-`utm_medium` לפי הטבלה בסעיף "הפצה" למטה, וקוד QR לשלטים או למדבקות בהר (`utm_medium=qr`). הכלי סופר לפי המקור.

**אפשרויות לכלי:**

| כלי | מה נותן | הערות |
|---|---|---|
| **PostHog** (ענן אירופי) | אירועים, משפכים, שימור משתמשים, מקורות. שכבה חינמית נדיבה (לאמת). יש גם ספרייה לאנדרואיד | **ההמלצה.** אפשר להפעיל בלי עוגיות. אותו כלי לאתר ולאפליקציה |
| Vercel Web Analytics | ביקורים ומקורות, בלי עוגיות, הפעלה בלחיצה | פשוט מאוד, אבל אירועים מותאמים רק בתוכנית בתשלום (לאמת). טוב כהשלמה |
| Plausible או Umami | ביקורים ואירועים, פרטיות גבוהה | Plausible בתשלום. Umami בחינם אם מארחים לבד |
| Google Analytics 4 | הכל, בחינם | עוגיות, ולכן חובת הסכמה למשתמשים מאירופה. כבד ופחות פרטי |
| טבלה משלנו ב-Supabase | שליטה מלאה | עבודה רבה, וחסרים לוחות מוכנים |

**Sentry projects (I11b, 2.12.2026):** `gudi-web`, `gudi-android`, and `gudi-ios` (iPhone; created by Pini 2.12.2026 with IP storage prevention; the DSN is in `app/ios/project.yml`, an empty value would mean off). iPhone contract: `sendDefaultPii` off, no screenshot, view hierarchy, replay, tracing or profiling, no user; every event and breadcrumb scrubbed of coordinates and invite codes (`CrashScrub`); the settings switch closes the SDK. **28.12.2026 (architect follow-up 29, R34):** watchdog tracking stated in the code (it was already on by default) and MetricKit reports of hangs, CPU and disk writes on, with no raw payload and no metric reports. **Events with no signal (iPhone, 28.12.2026):** kept in a file until the server took them (500 events, 256 KB, 7 days, not in the backup, each with its own `uuid` and time; off deletes the file); on a phone set to Europe only in memory, because an event carries the id.

**מעקב שגיאות:** Sentry (שכבה חינמית, לאמת) באתר ובאפליקציה, לפני ההפצה, כדי לדעת על תקלות אצל משתמשים לפני שהם מתלוננים. בלי פרטים מזהים.

**לוגים (פיני שאל, 1.10.2026):** בלי כלי לוגים נפרד כרגע. האתר סטטי ואין לו שרת, ולכן אין מה לתעד מעבר למה ש-Sentry (שגיאות, עם "פירורי לחם" של מה שקרה לפני כל שגיאה) ו-PostHog (שימוש) כבר נותנים. כשיהיה צד שרת, משתמשים בלוגים המובנים: של Vercel לפונקציה של מצב הרכבלים, ושל Supabase לחשבונות ולמסד הנתונים. **חובה אחת:** הפונקציה של מצב הרכבלים רושמת כל קריאה לדף של MTA (הצליח או נכשל, וכמה רכבלים נמצאו), ומתריעה כשהיא נכשלת כמה פעמים ברצף, כי שם התקלה הצפויה. כלי לוגים מרכזי (למשל Axiom או Better Stack) רק אם יהיו כמה שרתים או שהלוגים המובנים לא יספיקו. בלי פרטים אישיים בלוגים.

**פרטיות (חובה לפני שמתחילים):** דף מדיניות פרטיות שמסביר מה נאסף ולמה, בלי איסוף פרטים מזהים בלי צורך, ובדיקה של חוק הגנת הפרטיות בישראל (כולל תיקון 13) ושל GDPR למשתמשים מאירופה. אם יש עוגיות או מזהה קבוע: הסכמה מראש. **לאמת את הדרישות מול מקור רשמי.**

## המלצות על נותני שירות

- **קטגוריות:** בתי ספר ומדריכים, השכרת ציוד, הסעות משדה התעופה, הליסקי, פרגלייד, אופנועי שלג, מסעדות ובקתות.
- **נתונים:** שם, קטגוריה, שפות, אזור (Gudauri, New Gudauri), דרך יצירת קשר, קישור, ומי ממליץ ולמה. בהתחלה קובץ `site/data/providers.json`, ובהמשך טבלה עם ניהול.
- **אמינות:** ממליצים רק על מי שאומת. ליד כל המלצה: מקור ("החבר׳ה היו שם", "נבדק באתר שלהם"). ביקורות של משתמשים רק אחרי שיש התחברות (שלב 9).
- **איפה מוצג:** עמוד "שירותים" חדש עם שלט בדף הבית, וקישורים רלוונטיים בהקשר (בית ספר ליד מסלול ירוק, השכרה בדף הבית לפני הטיסה).

### איך מגייסים נותני שירות (1.10.2026)

**התוכנית של פיני:** לפרסם בקבוצות הוואטסאפ של ישראלים שטסים לגודאורי, ולבקש מחבר שמכיר את גודאורי לפרסם אצל המקומיים.

**תוספות מוצעות (Claude):**
1. **בקבוצות של הישראלים, לבקש המלצות ולא רק מפרסמים:** "על איזה בית ספר, השכרה או הסעה אתם ממליצים?". התשובות הן בדיוק הקריטריון להמלצה שחסר: "ישראלים היו שם וממליצים".
2. **הפלטפורמות שבהן המקומיים כבר מפרסמים** (נמצאו בסעיף "הפצה"):
   - ערוץ הטלגרם Гудаури INFO (`t.me/gudauri_info`): ערוץ מודעות של דירות, הסעות ומדריכים. מי שמפרסם שם הוא בדיוק הקהל.
   - Гудаури чат (`t.me/gydayri_chat`): יש לו ערוץ פרסום בתשלום. אפשר לראות שם מי מפרסם.
   - הספרייה של gudauri.com: רשימת עסקים ומדריכים לפי קטגוריה.
   - דפי האינסטגרם והפייסבוק של בתי הספר וההשכרות (רובם עונים בוואטסאפ).
3. **פנייה ישירה:** ב-`research/providers.md` יש כבר רשימת מועמדים עם קישור לכל אחד. פיני (או החבר) שולח הודעה קצרה לאלה שנראים מתאימים, עם הצעה להופיע בחינם בהתחלה. Claude יכול להכין את ההודעה ברוסית, באנגלית ובגאורגית.
4. **החבר המקומי:** הודעה מוכנה ברוסית ובגאורגית, וקישור עם מקור משלו (`utm_source=friend-locals`), כדי לדעת מה הגיע דרכו.

**כלל:** מי שמגיע מפרסום כזה נכנס קודם לרשימת המועמדים, ורק אחרי אישור של פיני לרשימת ההמלצות (סעיף "המלצות על נותני שירות").

## פרסום

**מקומות מוצעים:** שלט "מומלץ" בעמוד השירותים, כרטיס בדף הבית, ופס בתחתית פרטי המסלול. **לא בתוך המשחקים ולא באמצע המפה.** תמיד עם סימון "מודעה".

**איך מגיעות מודעות:**
1. **פיני מפרסם בעצמו:** קובץ נתונים `site/data/ads.json` (טקסט, תמונה, קישור, תאריכי התחלה וסיום, מיקום). מחליפים בעריכה ובדחיפה, בלי מסד נתונים.
2. **בקשה לפרסום:** עמוד "פרסמו אצלנו" עם טופס (שם העסק, קטגוריה, מה רוצים, דרך חזרה). אפשרויות לאן הטופס נשלח:
   - טבלה ב-Supabase והודעה לפיני במייל (מתאים לשלב 9 שגם ככה דורש Supabase);
   - שירות טפסים חיצוני (למשל Formspree), בלי שרת;
   - **הכי פשוט:** כפתור וואטסאפ עם הודעה מוכנה אל פיני. דורש לפרסם מספר טלפון באתר: **החלטה של פיני**, ולא נשמר בריפו בלי אישור.
3. **אישור:** כל מודעה נבדקת ומאושרת ידנית על ידי פיני לפני שעולה.
4. **תשלום:** בהתחלה ידני (העברה), מחוץ לאתר. סליקה באתר רק אם יהיה ביקוש.

**לבדוק קודם (פיני, 1.10.2026): כלי פרסום ייעודי.** אם יש כלי שגם מקבל בקשות ממפרסמים וגם מציג ומנהל את המודעות בתוך האתר והאפליקציה (עם ספירת חשיפות ולחיצות), הוא עדיף על טופס במאנדיי. לבדוק בשלב הפרסום: שרתי מודעות שמנהלים מודעות ישירות (למשל Google Ad Manager, Kevel, Broadstreet), ופלטפורמות למכירת מקום פרסום ישירות למפרסמים. לבדוק מחיר, תמיכה באפליקציה מקורית, ועברית. אם אין כלי מתאים: טופס של מאנדיי ולוח מפרסמים, וקובץ המודעות בריפו.

**משפטי ותפעולי:** סימון "מודעה" ו"קישור שותף", מדיניות פרטיות ודף יצירת קשר, ומס ורישום עסק. **לבדוק עם רואה חשבון** (כבר רשום ב-`research/providers.md`, סעיף 8).

## מה מחכה להפצה (החלטה 38)

**פיני (1.10.2026):** הפרסום בקבוצות וגיוס נותני השירות יקרו רק אחרי שהמערכת עובדת טוב מקצה לקצה. עד אז לא פונים לאף אחד. כל מה שמוכן נשמר כאן ובמסמכים שהוא מפנה אליהם:

| מה | מצב | איפה |
|---|---|---|
| רשימת הקבוצות והערוצים לכל קהל, עם קישור עם מקור לכל ערוץ | מוכן | "הפצה" למטה |
| רשימת נותני שירות עם מצב אימות | מוכן, לא המלצות | `research/providers.md` |
| תוכנית הגיוס של פיני (וואטסאפ של ישראלים, חבר אצל המקומיים) והתוספות | מוכן | "איך מגייסים נותני שירות" למעלה |
| רשימת האירועים למדידה | סופית, ובאפליקציה כבר מיושרת | "מדידת שימוש" למעלה |

**הצעות שעוד לא נדונו (Claude, 1.10.2026), לחזור אליהן כשמגיעים להפצה:**
1. **הודעות מוכנות לשליחה:** בעברית לקבוצות של ישראלים (הצגת האתר והאפליקציה, ובקשת המלצות על בתי ספר, השכרות והסעות), וברוסית ובגאורגית לחבר המקומי (הזמנה לנותני שירות להופיע בחינם). קישור עם מקור לכל הודעה. הרוסית והגאורגית: כדאי שהחבר המקומי יעבור על ההודעה לפני שהוא שולח אותה (לא בדיקת דוברים, החלטה 39: זו הודעה שיוצאת בשם פיני לאנשים אמיתיים).
2. **כלל להמלצה:** ממליצים רק על נותן שירות שלפחות שני ישראלים שהיו שם ממליצים עליו, או שאחד מהחבר׳ה השתמש בו.
3. **הליסקי ומצנחי רחיפה:** לא להמליץ בשלב הזה; להציג כמידע בלבד עם אזהרה (תאונה ב-2022, פיקוח מועט, `research/providers.md`).
4. **מדיניות הפרטיות:** לעדכן לפני ההפצה (המזהה באתר, החלטה 37) ולפני מודעה ראשונה (פיני: "נעדכן").

## הפצה

**נאסף ב-1.10.2026, בקריאה בלבד.** לא הצטרפנו לשום קבוצה, לא פרסמנו ולא פנינו לאף אחד. "נפתח" = הדף נפתח ונראה שהקבוצה קיימת; "תוצאת חיפוש" = נראה רק בתקציר של חיפוש. המספרים הם מה שהדף הציג באותו יום. פייסבוק, רדיט, TripAdvisor ו"למטייל" חסמו קריאה מכאן, ולכן **את הקבוצות שם פיני צריך לבדוק ידנית** (גודל, חוקים, האם פעילות).

### ישראלים

| ערוץ | פלטפורמה | גודל | מצב | הערה |
|---|---|---|---|---|
| SNOW.ORG.IL, סקי וסנובורד (`t.me/snoworgil`) | טלגרם | 1,804 | נפתח | הקהילה הישראלית הפעילה ביותר שנמצאה. יש להם גם קבוצת פייסבוק (`facebook.com/groups/3220865941497019`) וערוץ וואטסאפ (שידור בלבד). שיתוף פעולה איתם עדיף על פוסט בודד |
| snow.org.il, מאגר המלצות ופורום "שותפים ושאלות" | אתר | | נפתח | כמעט לא פעיל (השאלה האחרונה לפני כשנה). דורש הרשמה |
| "סקי כשר גודאורי, טיפים ומידע" | וואטסאפ | לא מוצג | נפתח (דף ההזמנה) | קבוצה של חברת נסיעות (קשת טורס). המקור: kosher-hotel.co.il |
| פורום סקי וסנובורד, "למטייל" | פורום | | תוצאת חיפוש | |
| פורום נסיעות סקי, "טייל" (tayal.co.il) | פורום | | תוצאת חיפוש | |
| פורום חופשות סקי, GoEurope | פורום | | תוצאת חיפוש | |
| ski&match, SnowLand, Elite skiing, "משומשסקי" | פייסבוק | | מכתבה ב-ynet מ-2018 | הקבוצות עצמן לא נבדקו |
| חברות הנסיעות (מונה טורס, אופיר טורס, sharonski, קשת טורס) | קבוצות ללקוחות | | תוצאת חיפוש | ערוץ דרך החברה, בהסכמה |
| איגוד מדריכי הסקי (ski4u.co.il), ski-il.school | אתרים | | תוצאת חיפוש | ל-ski-il.school יש דף על גודאורי |

**לא נמצאה** קבוצת פייסבוק ישראלית גדולה שמוקדשת רק לגודאורי או לגאורגיה. ייתכן שקיימת: פיני יחפש "גודאורי" ו"סקי בגאורגיה" בפייסבוק. **אזהרה:** קישור הוואטסאפ שבאתר snow.org.il מוביל לקבוצה בשם אחר, שלא נראית קשורה.

### מקומיים ודוברי רוסית

| ערוץ | פלטפורמה | שפה | גודל | מצב | הערה |
|---|---|---|---|---|---|
| GUDAURI NEWS (`t.me/gudauri_news`) | טלגרם, ערוץ | רוסית | 4,540 | נפתח | הגדול שנמצא. מפרסם בעצמו קישורים מסחריים. השיא סביב פתיחת העונה וסוף דצמבר |
| GUDAURI CHAT (`t.me/gudauri_news_chat`) | טלגרם, צ'אט | רוסית | 95 | נפתח | הצ'אט של הערוץ שלמעלה |
| Гудаури Чат TravelAsk | טלגרם, צ'אט | רוסית | 1,429 | נפתח | |
| Гудаури INFO (`t.me/gudauri_info`) | טלגרם, ערוץ | רוסית | 1,701 | נפתח | של gudauri.info ו-gudauri.ru. ערוץ מודעות (דירות, הסעות, מדריכים) |
| Гудаури чат, Грузия (`t.me/gydayri_chat`) | טלגרם, צ'אט | רוסית | 610 | נפתח | פרסום בתשלום, בערוץ נפרד |
| Гудаури чат (`@gudauri_forum`) | טלגרם | רוסית | 774 עד 1,167 (לפי החיפוש) | תוצאת חיפוש | הכתובת מובילה היום לערוץ אחר. לא להשתמש בלי בדיקה |
| M.T.A Gudauri (הדף הרשמי) | פייסבוק | גאורגית, אנגלית | כ-54 אלף (לפי החיפוש) | תוצאת חיפוש | דף, לא קבוצה. אנחנו "לא רשמיים": לא לתייג ולא לרמוז על קשר |
| SkiGeorgia (מגזין) | פייסבוק | גאורגית | מעל 30 אלף (לפי החיפוש) | תוצאת חיפוש | אפשר לפנות כמגזין, אחרי אישור של פיני |
| Kobi-Gudauri ski lifts, Georgian Ski Federation, Ski Club Georgia | פייסבוק | גאורגית | | תוצאת חיפוש | |

**לא נמצאו:** קבוצת VK לגודאורי, קבוצת פייסבוק גאורגית פתוחה של גולשים, וחשבון אינסטגרם של קהילת הפרירייד (רק בתי ספר ומדריכים).

### תיירים

| ערוץ | פלטפורמה | מצב | הערה |
|---|---|---|---|
| snowHeads, כמה שרשורים על גודאורי (מ-2016 עד היום) | פורום, אנגלית | נפתח | תשובה עניינית בשרשור קיים, עם גילוי ("עשיתי את זה") |
| פורום גודאורי ב-TripAdvisor | פורום, אנגלית | תוצאת חיפוש (נחסם) | ידוע שאסור לקדם שם. לא אומת מכאן |
| r/skiing, r/Sakartvelo, r/tbilisi, r/Georgia, r/backcountry | רדיט | לא נבדק (נחסם) | ברוב הקבוצות יש מגבלה על קידום עצמי. לקרוא את החוקים של כל אחת לפני |
| Expats in Tbilisi, InterNations Tbilisi, Digital Nomads Tbilisi | פייסבוק | תוצאת חיפוש | |

### ערוצים שאינם קבוצות

- **אתרי מידע ומפות:** skiresort (עבר ל-skiresort.com), piste-maps.co.uk, j2ski, snow-forecast. לשאול אם הם מקשרים לאפליקציות.
- **השכרות, בתי ספר ואכסניות בגודאורי:** מדבקה או גלויה עם קוד QR ליד הקופה, בהסכמה. מתחבר לרשימת נותני השירות (`research/providers.md`).
- **החנויות עצמן:** דף חנות טוב בארבע שפות (`i18n/store-listing.md`) הוא ערוץ הפצה, כי תיירים מחפשים "Gudauri" בחנות.

### קישור לכל ערוץ

כל ערוץ מקבל קישור משלו, כדי שהמדידה תדע מאיפה הגיעו (ראו "מדידת שימוש"):

| ערוץ | `utm_source` | `utm_medium` |
|---|---|---|
| טלגרם, ערוץ או צ'אט | `tg-<שם קצר>`, למשל `tg-gudauri-news` | `chat` |
| וואטסאפ | `wa-<שם קצר>` | `chat` |
| קבוצת פייסבוק | `fb-<שם קצר>` | `group` |
| פורום או רדיט | `forum-<שם>` או `reddit-<קבוצה>` | `forum` |
| קוד QR במקום פיזי | `qr-<מקום>` | `qr` |
| שיתוף מתוך האתר או האפליקציה | `share` | `share` (נוסף לבד בקישורי שיתוף) |

`utm_campaign` לפי הגל: `preseason-2026` (סוף נובמבר ותחילת דצמבר), `opening-2026` (כשהרכבלים נפתחים). שמות קצרים, בלי פרטים של אנשים.

### כללים ותזמון

1. **לשאול קודם את מנהל הקבוצה,** בכל ערוץ. קישור בלי אישור יימחק כספאם, ויפגע בשם. להציג ככלי חינמי ולא רשמי, בלי פרסומות (כל עוד אין).
2. **הצ'אטים ברוסית בטלגרם הם הקהל הגדול והפעיל ביותר.** לכן הרוסית חשובה לפני ההפצה. היא כבר באתר ובאפליקציה; בדיקת דובר לא נדרשת (החלטה 39), ומה שדובר היה בודק קודם מופיע ב-`i18n/REVIEW.md`.
3. **בישראל:** שיתוף פעולה עם snow.org.il וחברות הנסיעות כנראה יעיל יותר מפוסטים בודדים.
4. **רדיט ו-TripAdvisor:** רק תשובה עניינית בשרשור קיים, עם גילוי מלא.
5. **תזמון:** גל ראשון בסוף נובמבר ותחילת דצמבר; גל שני כשהרכבלים נפתחים, כי אז מצב הרכבלים הוא סיבה טבעית לפוסט. תלוי בהחלטה 29: עד אז האפליקציה בחנויות.
6. **מי מפרסם:** פיני בלבד, מהחשבונות שלו. Claude מכין טיוטות של ההודעות בכל שפה ואת הקישורים, ולא מפרסם.

## שאלות לסגור עם פיני

| # | שאלה | ההמלצה |
|---|---|---|
| 1 | כלי המדידה | **הוחלט (החלטה 32):** PostHog בשלוש הפלטפורמות ו-Sentry לקריסות, מהשלד. Vercel Analytics כהשלמה לאתר: עדיין אפשרי |
| 2 | שפות ראשונות | **הוחלט (החלטה 32):** אנגלית, רוסית וגאורגית, **כולן לפני תחילת העונה**, עם דפי חנות. פירוט ב-`docs/APP-NATIVE.md` |
| 3 | הכרטיס והשמות של החבר׳ה | **הוחלט (החלטה 27):** יורדים מדף הבית הציבורי לפני היציאה לציבור או כשהקבוצות מוכנות, וחוזרים דרך הקבוצה (`docs/USERS.md`) |
| 4 | בקשה לפרסום | טופס לטבלה ב-Supabase עם הודעה במייל; וואטסאפ רק אם פיני מוכן לפרסם מספר |
| 5 | מי מאשר המלצות | פיני, ידנית |
| 6 | דומיין | **פיני (1.10.2026, החלטה 28):** רק אם האפליקציה תצליח; בהתחלה בלי. ההמלצה הקודמת נשארת לשיקול לפני הפצה רחבה: קישור שהופץ קשה להחליף |
| 7 | אתר ציבורי מלא, או רק המפה ציבורית | (שאלה פתוחה מהחלטה 12) |

## סדר עבודה מוצע (לסשן הייעודי)

**תזמון: הוחלט (החלטה 29):** הכל לפני תחילת העונה, ולא מחכים לסוף האפליקציה. ההצעה המקורית, לשם ההקשר: **(הצעה של Claude, 1.10.2026):** העונה נפתחת בסביבות דצמבר, והטיסה ב-10.1.2027. אם הצמיחה תחכה לסיום האפליקציה, ההפצה תפספס את תחילת העונה. לכן להתחיל בנובמבר, במקביל לאפליקציה, את מה שלא תלוי בה: פרטיות ומדידה, יציאה לציבור ושפות באתר. האפליקציה מצטרפת להפצה כשהיא מוכנה. ממתין להחלטה של פיני.

1. פרטיות ומדידה: דף פרטיות, כלי מדידה, האירועים בטבלה, קישורים עם מקור.
2. יציאה לציבור: הסרת `noindex`, דומיין, תמונת שיתוף כללית, הסתרת התוכן האישי. **נעשה (25.10.2026, החלטות 73 ו-75):** `noindex` ירד, תמונת שיתוף וכותרת גנריות, אתרי הסקי בבדיקה מוסתרים, `robots.txt` ו-`sitemap.xml` ו-Search Console; הדומיין נשאר Vercel (פיני, 1.11.2026).
3. שפות: אנגלית ורוסית.
4. עמוד שירותים והמלצות.
5. מודעות: קובץ המודעות, ואז טופס הבקשה.
6. הפצה לקבוצות, ומעקב בלוח של כלי המדידה.

כל שינוי מראה עובר קודם בקנבס (החלטה 18).
