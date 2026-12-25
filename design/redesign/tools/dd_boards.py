#!/usr/bin/env python3
"""The days list by date (A1 and A2), canvas page `days`, boards DD00 to DD41. Design only, nothing is built.
Brief: docs/handoff/2026-12-24-days-by-date/BRIEF.md. Handoff: design/handoff/2026-12-24-days-by-date/README.md.

Built only from the app on `main`, read in its code and set beside its CI screenshots (assets/dd/real-*.jpg, board DD40):
  Android  redesign/DayList.kt (trip card, DayCard, sample, delete all), EmptyEnd.kt; android-qa run 51166222211 (22.12.2026)
  iPhone   DayRec/MyDaysV2.swift, DayEndViews.swift, Palette.swift; ios.yml run 49427872559 (main, 15.12.2026)
NOT from ios.yml runs of claude/sleepy-cannon-irmhng: that is an unapproved look (teal and amber), not the app.
The day screens: redesign/DayMountain.kt, DayRidge.kt, DayTimelineUi.kt (android-qa redesign2, same run) and DayRec/DayRidge.swift.
The merged day is the shipped sample day (assets/dd/day.json, from day4.py) cut into two recordings, 09:30-11:04 and 11:39-12:58,
so every number can be set beside the same day recorded once. The windows are our painted mountain with the sample day's descents (dd_windows.py). Dates, hours and numbers are MOCK.

Usage:
  python3 design/redesign/tools/dd_boards.py boards <live canvas.json>
  python3 design/redesign/tools/dd_boards.py preview <dir>        # plain pages with local pictures, for a screenshot
"""
import os, sys, json, re
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, '../../..'))
OUT = os.path.join(ROOT, 'design/redesign/canvas2/project'); AS = os.path.join(ROOT, 'design/redesign/assets')
PAGE, PAGE_NAME = 'days', 'ימי הגלישה לפי תאריך (24.12)'
BLOB = {  # canvas asset ids
    'real-and-about': 'c4ecf253cbbabe7d314fc97fca5b8783',
    'real-and-search': 'd202676b3ef6ae770496db272d79ab59',
    'real-and-start': 'ff6428a1fe0dcc3e70d89894c3d65e14', 'real-ios-start': '3a58b63c7a1c116cc8ffb11457bab570', 'priv-he': 'c95283c15c6da4e0b93ba0de14c6c1f9',
    'win-a-day': 'b8ba8c7965d4661f278c701ee8cf6da9', 'win-a-night': 'a08e32eee9723e9ab1c7afffe9f53cf3',
    'win-all-day': '160fc5750f635b1605aa1048f5244a8d', 'win-all-night': '9139491c58a8c8b65d2eb3dd579f6aa3',
    'win-allL-day': 'fb643ffc08cda79bea9662aaca81e59b', 'win-allL-night': '8c1a7316266f96f240c5e0d353a5becf',
    'win-b-day': '802f2d448aa62b55865f69e438e3b17d', 'win-b-night': '230a760fe50ed4cc7f3bdd39e5e4ed26',
    'win-c-day': 'a413baab6a8655f75e5ac79a457d13c0', 'win-c-night': '7c430ffa1d308717b6a2bfdd08f69220',
    'win-none-day': '1b6c908e7316813c69af217baa250bb2', 'win-none-night': '7755fc492bf0d00660cde8d3b3fd2d88',
    'win-r1-day': 'a06d3860706c376d0ddb3f44d788f02b', 'win-r1-night': '836d3d636802ec01e815cbf1cf10e239',
    'win-s-day': 'bf24feeb6109e2fde8ec9bc1a906347f', 'win-s-night': 'e58d55fc1b01467f81b5058d9042e653',
    'end-day': '96a685b05309609d3f73d475ed590751', 'end-night': '3b19bedaed5eafaabacbe44b8d85e659',
    'real-and-days': 'e37430e4768a65e2bd844e2c12ac1127', 'real-and-big': 'b042f499c8508f78c097fd3b10c11930',
    'real-and-end': 'f6654a56480f66dbf0c62e265e10b64b', 'real-ios-days': 'ebf8a6f4f8dae607558ea283ac87ab73',
    'real-ios-end': '8eb307b6b2c4901e4c803bd48c0b46d7',
    'd-day': '14271c305631c8ef7bbbe07a5197573c', 'd-film': '8366ef4961d508f7e827457db319bb90', 'd-story': '6406c4e033af0a6a1dc232a228872666',
    'd-share': 'aa890e97bddd6fc85efd771eb8a76029', 'real-and-ridge': '066525f275859fbb2c2c585256be529d', 'real-and-story': 'c12f570564db5d16d8259b0714f50fd2',
    'real-ios-ridge': '581ec76ed702afc5446f0972e5971c9d', 'real-and-day': '85e6d789d6eb92e9bb24a36650681821',
    'hero-day': '0893ba44e895e4c0eefaa0f25d19ced2', 'hero-night': '4c0a6e35514181d4ed5c72077718de5c'}
BLOB.update({'mtn-all-day': '4e3ae727dc16b1360a7d81792377a2ab', 'mtn-all-night': '1e690f42351da2ce21b8d36f322c9866', 'mtn-first-day': '007625b8aa432d1a99aff23ef9c5d098', 'mtn-bare-day': 'bd3f88e694adf708828ffab09a788786'})
LOCAL = {'hero-day': 'pk-hero-noon.jpg', 'hero-night': 'pk-hero-night.jpg'}
B = lambda k: '/_blob/' + BLOB[k]

# ------------------------------------------------------------------ the strings (one table: boards, DD41 and the handoff)
def rup(n, one, few, many): n10, n100 = n % 10, n % 100; return one if n10 == 1 and n100 != 11 else few if 2 <= n10 <= 4 and not 12 <= n100 <= 14 else many
LANG = ('he', 'en', 'ru', 'ka')
NEW = [  # key, status, he, en, ru, ka
    ('app.day_records', 'changed, both phones', 'השיאים', 'Records', 'Рекорды', 'რეკორდები'),
    ('app.md_recs', 'new, plural', 'one: הקלטה אחת · two, other: {n} הקלטות', 'one: 1 recording · other: {n} recordings', 'one: {n} запись · few: {n} записи · many: {n} записей · other: {n} записи', '{n} ჩანაწერი'),
    ('app.day_recs', 'new', 'ההקלטות של היום', 'Recordings of the day', 'Записи за день', 'დღის ჩანაწერები'),
    ('app.md_rec_none', 'new', 'בלי ירידות', 'No descents', 'Без спусков', 'დაშვებების გარეშე'),
    ('app.md_other', 'new', 'הקלטות אחרות', 'Other recordings', 'Другие записи', 'სხვა ჩანაწერები'),
    ('app.md_other_sub', 'new', 'בלי ירידות או מחוץ לגודאורי', 'No descents or outside Gudauri', 'Без спусков или вне Гудаури', 'დაშვებების გარეშე ან გუდაურის გარეთ'),
    ('app.md_loc_none', 'new', 'לא התקבל מיקום', 'No location received', 'Геопозиция не получена', 'მდებარეობა არ მიღებულა'),
    ('app.md_dur_h', 'new (an hour or more)', '{h}:{mm} שע׳', '{h}:{mm} h', '{h}:{mm} ч', '{h}:{mm} სთ'),
    ('app.md_saved_other', 'new (replaces app.md_nosave)', 'נשמרה ב״הקלטות אחרות״', 'Saved in Other recordings', 'Сохранена в «Других записях»', 'შენახულია „სხვა ჩანაწერებში“'),
    ('app.md_rec_delete', 'new', 'מחיקת ההקלטה', 'Delete recording', 'Удалить запись', 'ჩანაწერის წაშლა'),
    ('app.days_delete_sure', 'changed', 'למחוק את ההקלטה? לחצו שוב לאישור.', 'Delete this recording? Tap again to confirm.', 'Удалить запись? Нажмите ещё раз для подтверждения.', 'წაიშალოს ჩანაწერი? დასადასტურებლად კვლავ დააჭირეთ.'),
    ('app.days_delete_all_sure', 'changed', 'למחוק את כל ההקלטות, גם את האחרות, ואת ההיסטוריה? לחצו שוב לאישור.', 'Delete all recordings, including Other recordings, and history? Tap again to confirm.', 'Удалить все записи, включая другие, и историю? Нажмите ещё раз для подтверждения.', 'წაიშალოს ყველა ჩანაწერი, სხვებიც, და ისტორია? დასადასტურებლად კვლავ დააჭირეთ.'),
]
NV = {r[0][4:]: dict(zip(LANG, r[2:])) for r in NEW}
OLD = dict(  # shipped strings used on the boards (i18n/strings.json, unchanged)
    day_unrec=('{t} בלי הקלטה', '{t} not recorded', '{t} без записи', '{t} ჩანაწერის გარეშე'),  # dropped 25.12.2026, on the dropped board DD53B only
    title=('ימי הגלישה שלי', 'My ski days', 'Мои дни катания', 'ჩემი სათხილამურო დღეები'), title_i=('הימים שלי', 'My days', 'Мои дни', 'ჩემი დღეები'),
    trip=('גודאורי · ינואר 2027', 'Gudauri · January 2027', 'Гудаури · январь 2027', 'გუდაური · იანვარი 2027'),
    trip_i=('הטיול שלי על ההר', 'My trip on the mountain', 'Моя поездка на горе', 'ჩემი მოგზაურობა მთაზე'),
    days=('ימים', 'days', 'дня', 'დღე'), desc=('ירידות', 'runs', 'спуск', 'დაშვება'), desc_i=('ירידות', 'descents', 'спусков', 'დაშვებები'),
    down=('מ׳ למטה', 'm down', 'м вниз', 'მ დაღმართი'), kmski=('ק״מ גלישה', 'Skiing km', 'Км катания', 'სრიალის კმ'), kmski_i=('ק״מ גלישה', 'km skied', 'км катания', 'კმ სრიალი'),
    km=('ק״מ', 'km', 'км', 'კმ'), kmh=('קמ״ש, מרבית', 'km/h, top', 'км/ч, максимум', 'კმ/სთ, მაქსიმუმი'), ukmh=('קמ״ש', 'km/h', 'км/ч', 'კმ/სთ'),
    records=('השיאים', 'Records', 'Рекорды', 'რეკორდები'), md_more_recs=('עוד {n} הקלטות', '{n} more recordings', 'Ещё записей: {n}', 'კიდევ {n} ჩანაწერი'), md_saved=('ההקלטה נשמרה', 'Recording saved', 'Запись сохранена', 'ჩანაწერი შენახულია'),  # the last two: dropped boards only
    best=('שיא מהירות', 'Top speed', 'Рекорд скорости', 'სიჩქარის რეკორდი'),
    cut=('נקטע ב-{t}', 'Cut off at {t}', 'Прервано в {t}', 'შეწყდა {t}-ზე'), empty=('בהקלטה הזו אין ירידות.', 'There are no descents in this recording.', 'В этой записи нет спусков.', 'ამ ჩანაწერში დაშვებები არ არის.'),
    snote=('יום לדוגמה, לא נספר בשיאים', 'Sample day, not counted in records', 'Пример дня, в рекорды не входит', 'დღის ნიმუში, რეკორდებში არ ითვლება'),
    sample=('דוגמה', 'Example', 'Пример', 'მაგალითი'), sday=('יום על ההר', 'A day on the mountain', 'День на горе', 'დღე მთაზე'),
    sline=('12 ירידות · 69 קמ״ש · 5,540 מ׳ ירידה', '12 descents · 69 km/h · 5,540 m down', '12 спусков · 69 км/ч · 5 540 м вниз', '12 დაშვება · 69 კმ/სთ · 5,540 მ დაშვება'),
    delall=('מחיקת הכל', 'Delete everything', 'Удалить всё', 'ყველაფრის წაშლა'), dele=('מחיקה', 'Delete', 'Удалить', 'წაშლა'), delq=('למחוק?', 'Delete?', 'Удалить?', 'წაიშალოს?'),
    nodays=('עוד אין ימי גלישה', 'No ski days yet', 'Дней катания пока нет', 'სათხილამურო დღეები ჯერ არ არის'), rec=('להקליט יום גלישה', 'Record a ski day', 'Записать день катания', 'სათხილამურო დღის ჩაწერა'),
    etitle=('הקלטה בלי ירידות', 'Recording with no descents', 'Запись без спусков', 'ჩანაწერი დაშვებების გარეშე'), today=('היום · {t}', 'Today · {t}', 'Сегодня · {t}', 'დღეს · {t}'),
    f_rec=('הוקלט', 'Recorded', 'Записано', 'ჩაწერილია'), f_loc=('מיקום', 'Location', 'Место', 'მდებარეობა'), f_where=('איפה', 'Where', 'Где', 'სად'),
    found=('נמצא', 'Found', 'Найдено', 'ნაპოვნია'), nfound=('לא נמצא', 'Not found', 'Не найдено', 'ვერ მოიძებნა'),
    inn=('בגודאורי', 'In Gudauri', 'В Гудаури', 'გუდაურში'), out=('מחוץ לגודאורי', 'Outside Gudauri', 'Вне Гудаури', 'გუდაურის გარეთ'),
    ridge=('הרכס של היום', 'The ridge of the day', 'Хребет дня', 'დღის ქედი'), storyt=('הסיפור של היום', 'The story of the day', 'История дня', 'დღის ამბავი'), daytitle=('היום שלי', 'My day', 'Мой день', 'ჩემი დღე'),
    minute=('היום בדקה', 'The day in a minute', 'День за минуту', 'დღე ერთ წუთში'), story=('הסיפור', 'The story', 'История', 'ამბავი'), share=('שיתוף', 'Share', 'Поделиться', 'გაზიარება'),
    hours=('שעות על ההר', 'Hours on the mountain', 'Часов на горе', 'საათი მთაზე'), where=('לאן הלך היום', 'Where the day went', 'Куда ушёл день', 'სად წავიდა დღე'),
    w1=('גלישה', 'Skiing', 'Катание', 'სრიალი'), w2=('ברכבלים', 'On lifts', 'На подъёмниках', 'საბაგიროებზე'), w3=('בתורים', 'In queues', 'В очередях', 'რიგებში'), w4=('הפסקות והליכה', 'Breaks and walking', 'Перерывы и ходьба', 'შესვენებები და სიარული'),
    slow=('לאט', 'Slow', 'Медленно', 'ნელა'), fast=('מהר', 'Fast', 'Быстро', 'სწრაფად'), lift=('רכבל', 'Lift', 'Подъёмник', 'საბაგირო'),
    lifth=('רכבל {lift}, מלמטה עד למעלה', '{lift} lift, bottom to top', 'Подъёмник {lift}, снизу доверху', 'საბაგირო {lift}, ქვემოდან ზემოთ'), liftm=('{min} דק׳ · {m} מ׳ למעלה', '{min} min · {m} m up', '{min} мин · {m} м вверх', '{min} წთ · {m} მ ზემოთ'),
    runm=('{km} ק״מ · {m} מ׳ למטה · מרבית {kmh} קמ״ש', '{km} km · {m} m down · top {kmh} km/h', '{km} км · {m} м вниз · максимум {kmh} км/ч', '{km} კმ · {m} მ დაღმართი · მაქსიმუმი {kmh} კმ/სთ'),
    stop1=('עצירה אחת', '1 stop', '1 остановка', '1 გაჩერება'), queue=('תור {min} דק׳', 'Queue {min} min', 'Очередь {min} мин', 'რიგი {min} წთ'), gaplen=('{min} דק׳ בלי קליטה', '{min} min with no signal', '{min} мин без сигнала', '{min} წთ სიგნალის გარეშე'),
    loading=('מעבד את היום…', '', '', ''), morning=('בוקר', 'Morning', 'Утро', 'დილა'), noon=('צהריים', 'Midday', 'Полдень', 'შუადღე'), ndesc=('{n} ירידות', '{n} descents', 'спусков: {n}', 'დაშვებები: {n}'),
    tomt=('חזרה להר', 'Back to the mountain', 'Назад к горе', 'მთაზე დაბრუნება'), back=('חזרה', 'Back', 'Назад', 'უკან'), mins=('{n} דק׳', '{n} min', '{n} мин', '{n} წთ'))
def T(k, L, **kw):
    s = NV[k][L] if k in NV else OLD[k][LANG.index(L)]
    for a, b in kw.items(): s = s.replace('{%s}' % a, str(b))
    return s
def nrec(n, L): return {'he': 'הקלטה אחת' if n == 1 else '%d הקלטות' % n, 'en': '1 recording' if n == 1 else '%d recordings' % n, 'ru': '%d %s' % (n, rup(n, 'запись', 'записи', 'записей')), 'ka': '%d ჩანაწერი' % n}[L]
def wdesc(n, L): return ndesc(n, L).replace(str(n), '').strip()
def ndesc(n, L, ios=False): return {'he': 'ירידה אחת' if n == 1 else '%d ירידות' % n, 'en': ('1 run' if n == 1 else '%d runs' % n), 'ru': '%d %s' % (n, rup(n, 'спуск', 'спуска', 'спусков')), 'ka': '%d დაშვება' % n}[L]
WD = {'he': ['יום ב׳', 'יום ג׳', 'יום ד׳', 'יום ה׳', 'יום ו׳', 'שבת', 'יום א׳'], 'en': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], 'ru': ['пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс'], 'ka': ['ორშ', 'სამ', 'ოთხ', 'ხუთ', 'პარ', 'შაბ', 'კვი']}
def dt(d, L):
    import datetime
    y, m, x = d; return '%s · %d.%d' % (WD[L][datetime.date(y, m, x).weekday()], x, m)
def hrs(a, b, nxt=''): return '<bdi dir="ltr">%s–%s%s</bdi>' % (a, b, ' (%s)' % nxt if nxt else '')
def n0(v, L='he'): return '{:,}'.format(v).replace(',', ' ' if L == 'ru' else ',')

# ------------------------------------------------------------------ mock data
# a recording: from, to, descents, drop m, km, top km/h, cut, next day
R = lambda a, b, n=0, m=0, km=0, v=0, cut=False, nxt='': dict(a=a, b=b, n=n, m=m, km=km, v=v, cut=cut, nxt=nxt)
D14 = dict(d=(2027, 1, 14), win='a', recs=[R('09:12', '11:20', 4, 1640, 8.2, 61), R('11:48', '13:05', 2, 910, 4.6, 55, cut=True), R('14:02', '15:40', 3, 1100, 6.1, 64)])
BC = dict(D14, best=True)
D11 = dict(d=(2027, 1, 11), win='all', best=True, recs=[R('09:30', '11:04', 6, 3165, 17.2, 68), R('11:39', '12:58', 6, 2380, 14.1, 69)])
D13 = dict(d=(2027, 1, 13), win='b', recs=[R('09:30', '12:05', 4, 1530, 8.1, 51)])
C13 = dict(d=(2027, 1, 13), win='b', recs=[R('09:30', '12:05', 4, 1530, 8.1, 51, cut=True)])
D12a = dict(d=(2027, 1, 12), win='c', recs=[R('08:41', '08:53'), R('10:00', '16:10', 8, 3240, 19.3, 57)])
D12b = dict(d=(2027, 1, 12), win='c', recs=[R('10:00', '16:10', 8, 3240, 19.3, 57)])
D10 = dict(d=(2027, 1, 10), win='none', recs=[R('21:10', '21:34')])
SIX = dict(d=(2027, 1, 13), win='all', recs=[R('09:05', '09:58', 2, 760, 4.1, 48), R('10:10', '11:02', 2, 820, 4.4, 52), R('11:20', '12:15', 1, 540, 2.9, 50), R('13:01', '13:50', 2, 910, 4.8, 58), R('14:05', '14:55', 2, 880, 4.7, 55), R('15:10', '16:20', 3, 1290, 6.9, 63)])
MID = dict(d=(2027, 1, 12), win='s', recs=[R('16:20', '00:35', 3, 1661, 9.0, 68, nxt='13.1')])
GAP = dict(d=(2027, 1, 11), win='r1', recs=[R('09:30', '11:10', 4, 1480, 7.9, 56), R('11:40', '12:20', 1, 410, None, None)])
OTHERS = [((2027, 1, 12), '08:41', '08:53', 12, 'in', 0), ((2027, 1, 10), '21:10', '21:34', 24, 'out', 0), ((2026, 12, 23), '16:02', '16:09', 7, 'none', 0), ((2026, 12, 20), '10:15', '13:20', 185, 'out', 6)]

CSS = """
.Q *{box-sizing:border-box}
.Q{--fs:1;--g:Heebo,'Noto Sans Georgian',Roboto,sans-serif;font-family:var(--g);position:relative;overflow:hidden;color:var(--ink);line-height:1.32;-webkit-font-smoothing:antialiased}
.Q.ad{--bg:#F2F5F9;--veil:rgba(242,245,249,.8);--ink:#0E2233;--mut:#40556A;--line:rgba(14,34,51,.14);--card:rgba(255,255,255,.96);--acc:#6B3FD4;--onacc:#fff;--accbg:rgba(107,63,212,.14);--red:#D1342B;--cut:#B45F06;--cutbg:rgba(180,95,6,.14);--r:20px;--st0:#CFC2F4;--pri:#6B3FD4;--onpri:#fff;--sheet:rgba(255,255,255,.96)}
.Q.an{--bg:#0A1322;--veil:rgba(10,19,34,.8);--ink:#EAF1F8;--mut:#A9B9CC;--line:rgba(234,241,248,.18);--card:rgba(15,24,40,.92);--acc:#B79CFF;--onacc:#0F1828;--accbg:rgba(183,156,255,.14);--red:#FF7468;--cut:#FFB454;--cutbg:rgba(255,180,84,.14);--r:20px;--pri:#B79CFF;--onpri:#0F1828;--sheet:rgba(15,24,40,.94)}
.Q.id{--bg:#EEF2F5;--ink:#13233A;--mut:#4B5A6F;--line:#CBD5DF;--card:rgba(255,255,255,.85);--acc:#1F5FC4;--onacc:#fff;--accbg:rgba(31,95,196,.12);--red:#D1342B;--cut:#D1342B;--r:20px;--pri:#13233A;--onpri:#EEF2F5}
.Q.in{--bg:#0D1522;--ink:#EAF0F7;--mut:#A3B3C8;--line:#2A3B55;--card:rgba(22,34,58,.85);--acc:#F4B942;--onacc:#0D1522;--accbg:rgba(244,185,66,.14);--red:#FF6A5F;--cut:#FF6A5F;--r:20px;--pri:#EAF0F7;--onpri:#0D1522}
.Q{background:var(--bg)}
.Q button{font:inherit;color:inherit;background:none;border:0;padding:0;text-align:start;cursor:pointer}
.Q .f11{font-size:calc(11.5px*var(--fs))}.Q .f12{font-size:calc(12.5px*var(--fs))}.Q .f13{font-size:calc(13.5px*var(--fs))}.Q .f15{font-size:calc(15px*var(--fs))}.Q .f16{font-size:calc(16px*var(--fs))}.Q .f22{font-size:calc(22px*var(--fs))}.Q .f24{font-size:calc(24px*var(--fs))}
.Q b{font-weight:700}.Q .mut{color:var(--mut)}
.Q .hero{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:50% 20%}
.Q .veil{position:absolute;inset:0;background:var(--veil)}
.Q .col{position:relative;display:flex;flex-direction:column;gap:10px;padding:96px 14px 32px}
.Q.id .col,.Q.in .col{gap:12px;padding:108px 16px 32px}
.Q .pill{position:absolute;top:32px;left:8px;right:8px;min-height:48px;border-radius:24px;background:var(--card);border:1px solid var(--line);box-shadow:0 6px 16px rgba(10,25,45,.16);display:flex;align-items:center;z-index:3;font-weight:700}
.Q .pill .bk{width:48px;height:48px;display:flex;align-items:center;justify-content:center;font-size:20px;flex:none;font-weight:400}
.Q .nav{position:absolute;top:54px;left:0;right:0;height:46px;display:flex;align-items:center;justify-content:center;z-index:3;font-family:Karantina,var(--g);font-weight:700;font-size:26px}
.Q .nav .bk{position:absolute;inset-inline-start:8px;top:1px;width:44px;height:44px;display:flex;align-items:center;justify-content:center;color:var(--acc)}
.Q .card{background:var(--card);border-radius:var(--r);flex:none}
.Q.ad .card,.Q.an .card{border:1px solid var(--line)}
.Q .trip{padding:16px;border-radius:22px;display:flex;flex-direction:column;gap:14px}
.Q.id .trip,.Q.in .trip{padding:14px;border-radius:18px;gap:10px}
.Q .st{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px}
.Q.big .st{grid-template-columns:1fr 1fr;row-gap:12px}
.Q .st b{display:block;font-weight:300;font-size:calc(26px*var(--fs));line-height:1.2}
.Q .bars{display:flex;align-items:flex-end;gap:4px;height:56px}
.Q .bars i{flex:1;border-radius:4px 4px 0 0;background:var(--acc);opacity:.38}.Q .bars i.on{opacity:1}
.Q .recs{min-height:52px;border:1px solid var(--line);border-radius:16px;display:flex;align-items:center;gap:8px;padding:6px 14px;width:100%;flex-wrap:wrap}
.Q.id .recs,.Q.in .recs{border:0;background:var(--card)}
.Q .rc{border-radius:12px;background:var(--accbg);color:var(--acc);font-weight:700;padding:3px 8px;font-size:calc(12px*var(--fs))}
.Q .go{margin-inline-start:auto;font-size:20px;color:var(--mut);flex:none;line-height:1}
.Q .top{display:flex;gap:12px;align-items:center;padding:10px;width:100%}
.Q .win{width:104px;height:104px;border-radius:14px;flex:none;display:block;object-fit:cover}
.Q .inf{flex:1;min-width:0;display:flex;flex-direction:column;gap:5px}
.Q.stack .top{flex-direction:column;align-items:stretch}.Q.stack .win{width:100%;height:160px}
.Q .nums{display:flex;gap:2px 10px;align-items:baseline;flex-wrap:wrap}
.Q .mini{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px}.Q .mini b{display:block;font-weight:300;font-size:calc(20px*var(--fs));line-height:1.25}
.Q .hd{display:flex;justify-content:space-between;align-items:baseline;gap:4px 8px;flex-wrap:wrap}
.Q .strip{height:6px;border-radius:3px;overflow:hidden;display:flex;direction:ltr}.Q .strip i{flex:1}
.Q .tags{display:flex;gap:4px 8px;flex-wrap:wrap;align-self:flex-start}.Q .tag{align-self:flex-start;border-radius:10px;padding:2px 8px;font-weight:700;font-size:calc(11.5px*var(--fs));background:var(--accbg);color:var(--acc)}
.Q .tag.cut{background:var(--cutbg);color:var(--cut)}
.Q .tx{font-weight:700;font-size:calc(11.5px*var(--fs));color:var(--acc)}.Q .tx.cut{color:var(--cut)}
.Q .rw{position:relative;display:flex;align-items:center;gap:4px 12px;width:100%;min-height:52px;padding:8px 14px;border-top:1px solid var(--line)}
.Q .rw .t{flex:none;font-weight:700;min-width:calc(82px*var(--fs))}
.Q .rw .x{flex:1;min-width:0;display:flex;flex-direction:column;gap:3px;color:var(--mut)}
.Q.big .rw .bd{flex-direction:column;align-items:flex-start;gap:2px}
.Q .rw .bd{flex:1;min-width:0;display:flex;align-items:center;gap:12px}
.Q .rw.more{justify-content:center;color:var(--acc);font-weight:700}
.Q .ot{display:flex;align-items:center;gap:12px;width:100%;padding:12px 14px;min-height:64px}
.Q .ic{width:40px;height:40px;border-radius:50%;background:var(--accbg);color:var(--acc);display:flex;align-items:center;justify-content:center;flex:none}
.Q .ic.q{background:var(--line);color:var(--mut)}
.Q .ot .x{flex:1;min-width:0;display:flex;flex-direction:column;gap:2px}
.Q .cnt{min-width:28px;height:28px;border-radius:14px;padding:0 8px;background:var(--accbg);color:var(--acc);font-weight:700;display:flex;align-items:center;justify-content:center;flex:none}
.Q .smp{opacity:.72}.Q.id .smp,.Q.in .smp{opacity:.8}
.Q .smp .win{width:72px;height:72px}.Q.stack .smp .top{flex-direction:row;align-items:center}
.Q .da{color:var(--red);font-weight:700;min-height:52px;padding:14px 4px;text-align:start}
.Q .esh{position:absolute;left:0;right:0;bottom:0;border-radius:28px 28px 0 0;background:var(--sheet);padding:10px 20px 40px;display:flex;flex-direction:column;align-items:center;gap:16px;box-shadow:0 -4px 20px rgba(10,25,45,.16);text-align:center}
.Q .grab{width:40px;height:4px;border-radius:2px;background:var(--line)}
.Q .fx{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));border:1px solid var(--line);border-radius:18px;width:100%}
.Q .fx div{padding:12px 6px;display:flex;flex-direction:column;gap:2px;align-items:center}.Q .fx div+div{border-inline-start:1px solid var(--line)}
.Q.id .fx,.Q.in .fx{border:0}.Q.id .fx div,.Q.in .fx div{border:0}
.Q .smc{width:100%;border-radius:18px;padding:12px 14px;background:rgba(107,63,212,.09);border:1px solid rgba(107,63,212,.22);display:flex;flex-direction:column;gap:6px;text-align:start}
.Q.an .smc{background:rgba(183,156,255,.12);border-color:rgba(183,156,255,.28)}.Q.id .smc,.Q.in .smc{background:var(--card);border:0;border-radius:16px}
.Q .bt{display:flex;gap:10px;width:100%}.Q .bt button{flex:1;min-height:52px;border-radius:26px;font-weight:700;text-align:center;padding:6px 12px}
.Q.id .bt button,.Q.in .bt button{border-radius:14px}
.Q .bt .p{background:var(--pri);color:var(--onpri)}.Q .bt .s{border:1.5px solid var(--line);color:var(--red)}.Q .bt .arm{background:var(--red);border-color:var(--red);color:#fff}.Q.an .bt .arm,.Q.in .bt .arm{color:#1B0705}
.Q .sv{display:flex;align-items:center;gap:8px;justify-content:center;color:var(--mut)}
.Q .cir{width:44px;height:44px;border-radius:50%;background:var(--card);border:1px solid var(--line);display:flex;align-items:center;justify-content:center}
.Q .tl{display:flex;gap:12px;position:relative}.Q .tl .tm{width:calc(44px*var(--fs));flex:none;padding-top:6px;color:var(--mut);font-size:calc(13px*var(--fs))}
.Q .tl .sp{width:32px;flex:none;position:relative}.Q .tl .sp i{position:absolute;left:15px;top:0;bottom:0;border-left:2px solid var(--spine)}.Q .tl .sp i.dt{border-left:2px dashed var(--mut)}.Q .tl .sp i.no{border:0}
.Q .tl .nd{position:absolute;top:0;left:1px;width:30px;height:30px;border-radius:50%;display:flex;align-items:center;justify-content:center;color:#fff;background:var(--node)}
.Q .tl .bx{flex:1;min-width:0;padding-bottom:16px;display:flex;flex-direction:column;gap:3px;align-items:flex-start}
.Q .tl .cd{width:100%;background:var(--card);border-radius:16px;padding:12px;display:flex;flex-direction:column;gap:4px;align-items:flex-start}
.Q .sg{width:11px;height:11px;border-radius:2px;flex:none;display:inline-block}
.Q .ch{border-radius:10px;padding:3px 8px;font-size:calc(12px*var(--fs));background:var(--line)}
.Q .ch.am{background:rgba(226,177,60,.24)}
.Q .fn{display:flex;gap:8px 20px;flex-wrap:wrap;padding-bottom:12px}.Q .fn b{display:block;font-weight:300;font-size:calc(26px*var(--fs));line-height:1.25}
.Q .wb{height:14px;border-radius:7px;overflow:hidden;display:flex}.Q .lg{display:flex;gap:4px 14px;flex-wrap:wrap}.Q .lg span{display:flex;gap:6px;align-items:center;font-size:calc(12px*var(--fs));color:var(--mut)}
.Q .rr{display:flex;align-items:center;gap:12px;min-height:56px;padding:6px 14px;border-top:1px solid var(--line)}.Q .rr:first-child{border:0}
.Q .rr .dl{margin-inline-start:auto;min-height:44px;min-width:64px;padding:0 10px;color:var(--red);font-weight:700;text-align:center;flex:none;border-radius:22px}.Q .rr .dl.arm{background:var(--red);color:#fff}
.Q .pan{position:absolute;left:8px;right:8px;bottom:32px;border-radius:24px;background:var(--glass);border:1px solid var(--line);box-shadow:0 8px 22px rgba(10,25,45,.18);padding:12px 16px 14px}
.Q.ad,.Q.id{--spine:rgba(124,79,224,.55);--node:#7C4FE0;--glass:#FDFDFE}.Q.an,.Q.in{--spine:rgba(183,156,255,.55);--node:#8A6BE6;--glass:#0F1828}
.W{font-family:Heebo,'Noto Sans Georgian',Roboto,sans-serif;background:#F6F7F9;color:#10161D;padding:44px 52px;box-sizing:border-box;line-height:1.5;overflow:hidden}
.W h1,.W h2,.W h3,.W p{margin:0}.W h1{font-size:38px;line-height:1.15}.W h2{font-size:23px;line-height:1.25}.W h3{font-size:17px}
.W .k{font-size:14px;color:#3C4753}.W .Q{line-height:1.32}.W .cap{font-size:15.5px;color:#26313C}
.W table{border-collapse:collapse;width:100%;background:#fff;font-size:15px}.W td,.W th{border:1px solid rgba(14,34,51,.16);padding:7px 10px;text-align:start;vertical-align:top}.W th{background:#E9EEF4}
.W .q{background:#fff;border:1px solid rgba(14,34,51,.16);border-radius:16px;padding:16px 18px;display:flex;flex-direction:column;gap:6px}
"""
FONT = '<link href="https://fonts.googleapis.com/css2?family=Heebo:wght@300;400;500;700;900&family=Karantina:wght@700&family=Noto+Sans+Georgian:wght@300;400;700&family=Roboto:wght@300;400;500;700&display=swap" rel="stylesheet">'
DAYR, NIGHTR = ['#CFC2F4', '#A98BEE', '#7C4FE0', '#B02FC4', '#E0246E'], ['#5B46A8', '#8A6BE6', '#B99CFF', '#F3A6F0', '#FFF2FA']
def svg(p, s=20, w=2): return '<svg width="%d" height="%d" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">%s</svg>' % (s, s, w, p)
PIN = '<path d="M12 21s-6.500-6.400-6.500-11.200a6.500 6.500 0 0 1 13 0C18.500 14.600 12 21 12 21z"/><circle cx="12" cy="9.800" r="2.400"/>'
PINOUT = '<path d="M12 21s-6.500-6.400-6.500-11.200a6.500 6.500 0 0 1 13 0C18.500 14.600 12 21 12 21z" stroke-dasharray="3 3.200"/><circle cx="12" cy="9.800" r="1"/>'
NOPIN = '<path d="M8 4.600a6.500 6.500 0 0 1 10.500 5.200c0 1.800-.9 3.800-2.100 5.600M14.300 18.400C13 20 12 21 12 21s-6.500-6.400-6.500-11.200c0-.8.1-1.500.4-2.200"/><path d="M3.500 3.500l17 17"/>'
FILES = '<rect x="4" y="8" width="16" height="12" rx="3"/><path d="M7 5h10"/>'
SAVED = '<path d="M5 12.500l4.500 4.500L19 7.500"/>'
XI = '<path d="M6 6l12 12M18 6L6 18"/>'
def chev(L, s=16): return svg('<path d="M15 6l-6 6 6 6"/>' if L == 'he' else '<path d="M9 6l6 6-6 6"/>', s)
def bchev(L, s=20): return svg('<path d="M9 6l6 6-6 6"/>' if L == 'he' else '<path d="M15 6l-6 6 6 6"/>', s, 2.2)
def strip(seed, night, n=40):
    r = NIGHTR if night else DAYR; x = seed * 7 + 3; o = ''
    for i in range(n):
        x = (x * 73 + 41) % 997; o += '<i style="background: %s"></i>' % r[(4, 3, 4, 2, 3, 1, 4, 2, 3, 4)[x % 10]]
    return '<div class="strip" aria-hidden="true">%s</div>' % o


class P:
    """one phone: platform a or i, night, language, text scale"""
    def __init__(s, pf='a', night=False, L='he', fs=1.0): s.pf, s.night, s.L, s.fs = pf, night, L, fs
    m = property(lambda s: 'night' if s.night else 'day')
    def go(s): return '<span class="go">%s</span>' % chev(s.L)
    def wrap(s, body, w, h, hero=True):
        cls = s.pf + ('n' if s.night else 'd') + (' big' if s.fs >= 1.3 else '') + (' stack' if s.fs >= 1.6 else '')
        bg = '<img class="hero" alt="" src="%s"><div class="veil"></div>' % B('hero-' + s.m) if s.pf == 'a' and hero else ''
        return '<div class="Q %s" lang="%s" dir="%s" style="width: %dpx; height: %dpx; --fs: %s">%s%s</div>' % (cls, s.L, 'rtl' if s.L == 'he' else 'ltr', w, h, s.fs, bg, body)
    def head(s, title):
        if s.pf == 'a': return '<div class="pill f15"><button class="bk" aria-label="%s">%s</button><span>%s</span></div>' % (T('back', s.L), bchev(s.L), title)
        return '<div class="nav"><button class="bk" aria-label="%s">%s</button><span>%s</span></div>' % (T('back', s.L), bchev(s.L, 24), title)
    def trip(s, days):
        L, i = s.L, s.pf == 'i'; rs = [r for d in days for r in d['recs'] if r['n']]
        dd = [d for d in days if any(r['n'] for r in d['recs'])]; tot = [sum(r['m'] for r in d['recs']) for d in dd]
        n, m, km = sum(r['n'] for r in rs), sum(tot), sum(r['km'] or 0 for r in rs)
        c = [(len(dd), T('days', L)), (n, wdesc(n, L)), (str(m) if i else n0(m, L), T('down', L)), ('%.1f' % km if i else '%.0f' % km, T('kmski_i' if i else 'kmski', L))]
        st = ''.join('<div><b>%s</b><span class="f11 mut">%s</span></div>' % x for x in c)
        bars = ''.join('<i%s style="height: %d%%"></i>' % (' class="on"' if k == len(tot) - 1 else '', max(6, 100 * t // max(tot))) for k, t in enumerate(reversed(tot)))
        chips = '' if i else '<span class="rc">69 %s</span><span class="rc">%s %s</span>' % (T('ukmh', L), n0(5545, L), T('down', L))
        rec = '<button class="recs %s"><b class="f15">%s</b>%s%s</button>' % ('card' if i else '', T('records', L), chips, s.go())
        t = '<div class="card trip"><b class="%s" role="heading" aria-level="2">%s</b><div class="st">%s</div><div class="bars" aria-hidden="true"%s>%s</div>%s</div>' % (
            'f16' if i else 'f22', T('trip_i' if i else 'trip', L), st, ' dir="ltr"' if i else '', bars, '' if i else rec)
        return t + (rec if i else '')
    def row(s, r, armed=False, key=0):
        L = s.L
        x = '<span class="f13">%s</span>' % ('%s · %s %s' % (ndesc(r['n'], L), n0(r['m'], L) if s.pf == 'a' else r['m'], T('down', L)) if r['n'] else T('md_rec_none', L))
        if r['cut']: x += '<span class="%s cut">%s</span>' % ('tag' if s.pf == 'a' else 'tx', T('cut', L, t=r['b']))
        return '<button class="rw"><span class="bd"><span class="t f13">%s</span><span class="x">%s</span></span>%s</button>' % (hrs(r['a'], r['b'], r['nxt']), x, s.go())
    def date(s, d, rows=False, open_=True, limit=3, pending=False):
        """a date card: today's card with the date's sums, the whole card opens the day. rows: the fallback without a merged day screen"""
        L, i, rs = s.L, s.pf == 'i', d['recs']; ok = [r for r in rs if r['n']]; many = len(rs) > 1
        n, m, km = sum(r['n'] for r in ok), sum(r['m'] for r in ok), sum(r['km'] or 0 for r in ok); v = max([r['v'] or 0 for r in ok] or [0])
        hh = hrs(rs[0]['a'], rs[-1]['b'], rs[-1]['nxt']); sub = '<span class="f12 mut">%s%s</span>' % (hh, ' · ' + nrec(len(rs), L) if many else '')
        best = d.get('best'); cuts = [x for x in rs if x['cut']]; cut = cuts and (many or not best) and not (rows and many)
        cl = 'tx' if i else 'tag'
        tag = ('<span class="%s">%s</span>' % (cl, T('best', L)) if best else '') + ('<span class="%s cut">%s</span>' % (cl, T('cut', L, t=cuts[0]['b'])) if cut else '')
        if tag: tag = '<span class="tags">%s</span>' % tag
        if pending: nums = ''
        elif not ok: nums = '<span class="f13 mut">%s</span>' % T('empty', L)
        elif i: nums = '<div class="mini">%s</div>' % ''.join('<div><b>%s</b><span class="f11 mut">%s</span></div>' % x for x in ((n, wdesc(n, L)), (m, T('down', L)), (v, T('kmh', L)))) + strip(m, s.night)
        else: nums = '<div class="nums"><b class="f13">%s</b><span class="f12 mut">%s %s</span><span class="f12 mut">%.1f %s</span></div>' % (ndesc(n, L), n0(m, L), T('down', L), km, T('km', L)) + strip(m, s.night)
        title = '<b class="f16">%s</b>' % dt(d['d'], L)
        inf = '<div class="hd">%s%s</div>%s%s' % (title, tag, sub, nums) if i else title + sub + nums + tag
        end = '' if many and rows else '<span class="go">%s</span>' % chev(L)
        top = '<img class="win" alt="" src="%s"><div class="inf">%s</div>%s' % (B('win-%s-%s' % (d['win'], s.m)), inf, end)
        if not many or not rows: return '<button class="card" style="width: 100%%"><span class="top">%s</span></button>' % top
        show = rs if open_ or len(rs) <= limit + 1 else rs[:limit]
        rr = ''.join(s.row(r) for r in show)
        if len(show) < len(rs): rr += '<button class="rw more f13">%s %s</button>' % (T('md_more_recs', L, n=len(rs) - len(show)), svg('<path d="M6 9l6 6 6-6"/>', 16))
        return '<div class="card"><div class="top">%s</div>%s</div>' % (top, rr)
    def entry(s, n=4):
        L = s.L
        return '<button class="card ot"><span class="ic">%s</span><span class="x"><b class="f16">%s</b><span class="f12 mut">%s</span></span><span class="cnt f13">%d</span>%s</button>' % (svg(FILES), T('md_other', L), T('md_other_sub', L), n, s.go())
    def sample(s):
        L = s.L; w = '<img class="win" alt="" src="%s">' % B('win-all-' + s.m)
        if s.pf == 'a': return '<div class="smp" style="display: flex; flex-direction: column; gap: 6px"><span class="f13 mut" style="padding: 0 4px">%s</span><button class="card" style="width: 100%%"><span class="top">%s<b class="f16" style="flex: 1; color: var(--acc)">%s</b>%s</span></button></div>' % (T('snote', L), w, T('sample', L), s.go())
        return '<button class="card smp" style="width: 100%%"><span class="top">%s<span class="inf"><span class="hd"><b class="f16">%s</b><span class="tx">%s</span></span><span class="f13 mut">%s</span></span></span></button>' % (w, T('sday', L), T('sample', L), T('snote', L))
    def lst(s, days, w, h, other=0, tail=True, trip=True, delall=None, **kw):
        o = s.head(T('title' if s.pf == 'a' else 'title_i', s.L)) + '<div class="col">'
        if trip: o += s.trip(trip if isinstance(trip, list) else days)
        o += ''.join(s.date(d, **kw) for d in days)
        if other: o += s.entry(other)
        if tail:
            o += s.sample()
            if s.pf == 'a': o += '<button class="da f15">%s</button>' % T(delall or 'delall', s.L)
        return s.wrap(o + '</div>', w, h)
    def others(s, w, h, items=OTHERS):
        L = s.L; o = s.head(T('md_other', L)) + '<div class="col">'
        for d, a, b, mn, where, n in items:
            dur = T('mins', L, n=mn) if mn < 60 else T('md_dur_h', L, h=mn // 60, mm='%02d' % (mn % 60))
            wt = {'in': '%s · %s' % (T('inn', L), T('md_rec_none', L)[:1].lower() + T('md_rec_none', L)[1:]), 'out': T('out', L) + (' · ' + ndesc(n, L) if n else ''), 'none': T('md_loc_none', L)}[where]
            ic = {'in': PIN, 'out': PINOUT, 'none': NOPIN}[where]
            o += '<button class="card ot"><span class="ic%s">%s</span><span class="x"><b class="f16">%s</b><span class="f13">%s</span><span class="f12 mut">%s · %s</span></span>%s</button>' % ('' if where == 'in' else ' q', svg(ic), dt(d, L), wt, hrs(a, b), dur, s.go())
        return s.wrap(o + '</div>', w, h)
    def empty(s, w, h, other=0):
        L = s.L; big = '<img alt="" src="%s" style="width: 100%%; height: 300px; object-fit: cover; border-radius: 22px; display: block">' % B('win-allL-' + s.m)
        o = s.head(T('title' if s.pf == 'a' else 'title_i', L))
        lab = '<span style="position: absolute; top: 12px; inset-inline-start: 12px; background: rgba(8,14,28,.62); color: #fff; border-radius: 12px; padding: 4px 10px; font-weight: 700; font-size: 12px">%s</span>' % T('sample', L)
        if s.pf == 'a':
            o += '<div class="col" style="gap: 12px"><b class="f22" style="padding: 0 4px">%s</b><button style="position: relative">%s%s</button><span class="f13 mut" style="padding: 0 4px">%s</span>%s</div>' % (T('nodays', L), big, lab, T('snote', L), s.entry(other) if other else '')
            o += '<button style="position: absolute; left: 16px; right: 16px; bottom: 28px; height: 56px; border-radius: 28px; background: var(--acc); color: var(--onacc); font-weight: 700; text-align: center" class="f16">%s</button>' % T('rec', L)
        else:
            o += '<div class="col" style="padding-top: 124px; gap: 14px"><button style="position: relative">%s%s</button><b style="font-size: 20px; text-align: center">%s</b><div class="bt"><button class="p f16">%s</button></div><div style="height: 8px"></div>%s%s</div>' % (big, lab, T('nodays', L), T('rec', L), s.entry(other) if other else '', s.sample())
        return s.wrap(o, w, h)
    def facts(s, rec, where):
        L = s.L; loc = T('found' if where else 'nfound', L); wh = {None: '—', 'in': T('inn', L), 'out': T('out', L)}[where]
        return '<div class="fx">%s</div>' % ''.join('<div><b class="f16"%s>%s</b><span class="f12 mut">%s</span></div>' % x for x in (('', rec, T('f_rec', L)), ('' if where else ' style="color: var(--cut)"', loc, T('f_loc', L)), ('', wh, T('f_where', L))))
    def end(s, w, h, after=True, armed=False, rec='12:04', where='in', when=None, a1=False):
        """a recording with no descents: after Stop (the sample, back to the mountain) and when it is opened later from the list"""
        L = s.L; i = s.pf == 'i'
        line = '<span class="f15 mut">%s</span>' % (T('today', L, t='08:53') if after else when)
        if after: line += '<span class="sv f13">%s<span>%s</span></span>' % (svg(SAVED, 16, 2.4), T('md_saved' if a1 else 'md_saved_other', L))
        smp = '<button class="smc"><span style="display: flex; gap: 8px; align-items: baseline;%s"><b class="f15">%s</b><span class="f12" style="color: var(--acc); font-weight: 700">%s</span></span><span class="f13 mut">%s</span></button>' % (' justify-content: space-between' if i else '', T('sday', L), T('sample', L), T('sline', L)) if after else ''
        dele = '<button class="s%s f16">%s</button>' % (' arm' if armed else '', T('delq' if armed else 'dele', L))
        bt = '<div class="bt"><button class="p f16">%s</button>%s</div>' % (T('tomt' if after else 'back', L), dele)
        core = '<b class="f24" role="heading" aria-level="1">%s</b><div style="display: flex; flex-direction: column; gap: 6px; align-items: center">%s</div>%s%s%s' % (T('etitle', L), line, s.facts(rec, where), smp, bt)
        if i:
            top = '' if after else s.head('')
            mark = '<span style="color: var(--mut); display: flex">%s</span>' % svg({'in': PIN, 'out': PINOUT, None: NOPIN}[where], 44, 1.4)
            return s.wrap(top + '<div style="position: relative; padding: %dpx 20px 24px; display: flex; flex-direction: column; align-items: center; gap: 18px; text-align: center">%s%s</div>' % (92 if after else 124, mark, core), w, h)
        pic = '<img alt="" src="%s" style="position: absolute; left: 0; top: 0; width: 100%%; height: %dpx; object-fit: cover; object-position: 50%% 0">' % (B('end-' + s.m), h)
        x = '<div style="position: absolute; top: 34px; left: 12px; right: 12px; display: flex"><button class="cir" aria-label="%s">%s</button></div>' % (T('tomt' if after else 'back', L), svg(XI, 20, 2.2) if after else bchev(L))
        return s.wrap(pic + x + '<div class="esh"><span class="grab"></span>%s</div>' % core, w, h, hero=False)
    def pageend(s, w, h, armed=False):
        """the end of an ordinary recording's page (the ridge and its timeline): the user's delete is its last line"""
        L = s.L; acc = '#7C4FE0'
        def tl(t, icon, title, sub, lift):
            c = '#4B5A6F' if lift else acc
            return ('<div style="display: flex; gap: 12px"><span class="f13 mut" style="width: 44px; flex: none; padding-top: 5px">%s</span><span style="width: 32px; height: 32px; border-radius: 50%%; background: %s; color: #fff; display: flex; align-items: center; justify-content: center; flex: none">%s</span>'
                    '<div style="flex: 1; min-width: 0; %s"><b class="f15" style="display: block">%s</b><span class="f13 mut">%s</span></div></div>') % (t, c, svg(icon, 18), '' if lift else 'background: var(--card); border-radius: 16px; padding: 10px 14px', title, sub)
        down, up = '<path d="M12 5v14M6 13l6 6 6-6"/>', '<path d="M4 6l16-2M12 5v5M7 10h10v8H7z"/>'
        body = tl('13:02', up, 'רכבל Kudebi, מלמטה עד למעלה', '5 דק׳ · 350 מ׳ למעלה', 1) + tl('13:12', down, '<bdi>Kudebi 1</bdi>', '1.4 ק״מ · 344 מ׳ למטה · מרבית 58 קמ״ש', 0) + tl('13:31', up, 'רכבל Goodaura, מלמטה עד למעלה', '6 דק׳ · 540 מ׳ למעלה', 1) + tl('13:42', down, '<bdi>Goodaura 2</bdi>', '2.6 ק״מ · 531 מ׳ למטה · מרבית 61 קמ״ש', 0) + tl('14:40', up, 'רכבל Goodaura, מלמטה עד למעלה', '6 דק׳ · 544 מ׳ למעלה', 1) + tl('14:50', down, '<bdi>Goodaura 1</bdi>', '2.9 ק״מ · 546 מ׳ למטה · מרבית 68 קמ״ש', 0) + tl('15:02', up, 'רכבל Soliko, מלמטה עד למעלה', '7 דק׳ · 520 מ׳ למעלה', 1) + tl('15:12', down, '<bdi>Soliko 2</bdi>', '1.9 ק״מ · 410 מ׳ למטה · מרבית 69 קמ״ש', 0)
        d = '<button class="da f15" style="align-self: stretch; text-align: center%s">%s</button>' % ('', T('days_delete_sure' if armed else 'md_rec_delete', L))
        hd = '<div style="position: absolute; top: 54px; left: 0; right: 0; padding: 0 16px; display: flex; align-items: center; justify-content: space-between; z-index: 3"><button class="cir" style="border: 0; background: var(--card)" aria-label="חזרה">%s</button><b class="f15">הרכס של היום · 14.1.2027</b><button style="height: 44px; border-radius: 22px; background: var(--card); padding: 0 16px; font-weight: 700" class="f15">שיתוף</button></div>' % bchev(L)
        return s.wrap(hd + '<div style="position: absolute; left: 16px; right: 16px; bottom: 34px; display: flex; flex-direction: column; gap: 18px">%s%s</div>' % (body, d), w, h)


a, an, i, inn = P('a'), P('a', True), P('i'), P('i', True)
AW, AH, IW, IH = 411, 914, 402, 874
A1 = [D14, D13, D12a, D11]; A2 = [D14, D13, D12b, D11]
WH = '%s · %s' % (dt((2027, 1, 12), 'he'), hrs('08:41', '08:53'))


# ------------------------------------------------------------------ the merged day
DAY = json.load(open(os.path.join(AS, 'dd/day.json'), encoding='utf8')); RECS = [(0, 5662), (7774, 12498)]
SIGN = {'Goodaura': '#1B6FDB', 'Tatra': '#1B6FDB', 'Kobi': '#1B6FDB', 'Firni': '#1B6FDB', 'Snow Park': '#178A4A', 'Sadzele 1': '#14171B', 'Sadzele 3': '#D8362C', 'Bombora': '#178A4A', 'Kudebi': '#D8362C', 'Soliko': '#1B6FDB'}
def sign(n):
    k = next((v for q, v in SIGN.items() if n.startswith(q)), '#8A96A3'); return '<i class="sg" style="background: %s"></i>' % k
def hhmm(t, base=9 * 3600 + 1800): t += base; return '%02d:%02d' % (t // 3600 % 24, t // 60 % 60)
def chart(w, h, night=False, big=True, L='he', win=None, one=False):
    """the ridge of the day: recorded time only, a narrow seam where nothing was recorded"""
    RECS = [(0, 5662), (5662, 12498)] if one else globals()['RECS']  # one: the same day as one recording, no seam
    top, bot, sw = (34, h - 18, 40) if big else (6, h - 6, 14); sw = 0 if one else sw; tot = sum(b - a for a, b in RECS); k = (w - sw) / tot
    X = lambda t: t * k if t <= RECS[0][1] else RECS[0][1] * k + sw + (t - RECS[1][0]) * k
    zz = [z for t, z, b in DAY['track']]; lo, hi = min(zz), max(zz); Y = lambda z: bot - (z - lo) / (hi - lo) * (bot - top)
    ramp = NIGHTR if night else DAYR; mut = '#A9B9CC' if night else '#40556A'; ln = 'rgba(234,241,248,.18)' if night else 'rgba(14,34,51,.14)'; o = ''
    if big:
        for g in (2200, 2600, 3000): o += '<path d="M0 %.1fH%d" stroke="%s"/><text x="2" y="%.1f" font-size="11" fill="%s">%s</text>' % (Y(g), w, ln, Y(g) - 4, mut, n0(g))
    for a, b in RECS:
        q = [(X(t), Y(z), bb) for t, z, bb in DAY['track'] if a <= t <= b]
        o += '<path d="M%.1f %.1fL%sL%.1f %.1fz" fill="%s" fill-opacity=".3"/>' % (q[0][0], bot, 'L'.join('%.1f %.1f' % p[:2] for p in q), q[-1][0], bot, ramp[0])
        o += '<path d="M%s" fill="none" stroke="%s" stroke-width="1.2" stroke-dasharray="1.5 3"/>' % ('L'.join('%.1f %.1f' % p[:2] for p in q), '#C9D5E2' if night else '#22303F')
        for u, v in zip(q, q[1:]):
            if u[2] >= 0: o += '<path d="M%.1f %.1fL%.1f %.1f" stroke="%s" stroke-width="%s" stroke-linecap="round"/>' % (u[0], u[1], v[0], v[1], ramp[u[2]], 2.8 if big else 2)
    s0 = RECS[0][1] * k
    if one: o = '<rect x="%.1f" y="26" width="%.1f" height="%d" fill="#F2C13D" fill-opacity=".18"/><text x="%.1f" y="42" font-size="11" fill="%s" text-anchor="middle">35 %s</text>' % (X(5662), X(7774) - X(5662), bot - 26, X(6718), mut, {'he': 'דק׳', 'en': 'min', 'ru': 'мин', 'ka': 'წთ'}[L]) + o
    else: o += ''.join('<path d="M%.1f %dV%d" stroke="%s" stroke-dasharray="3 3"/>' % (x, 0 if not big else 26, bot, mut) for x in (s0 + 1, s0 + sw - 1))
    if big:
        for hh in (10, 11, 12): x = X((hh * 60 - 570) * 60); o += '<path d="M%.1f %dv3" stroke="%s"/><text x="%.1f" y="%d" font-size="11" fill="%s" text-anchor="middle">%d:00</text>' % (x, bot, ln, x, h - 3, mut, hh)
        x = X(10081); tx = min(x, w - 52)
        z = next(z for t, z, b in DAY['track'] if t >= 10081)
        o += '<path d="M%.1f %.1fV22" stroke="#0E2233" stroke-width="1.2"/><rect x="%.1f" y="1" width="100" height="22" rx="11" fill="#0E2233"/><text x="%.1f" y="16" font-size="11" font-weight="700" fill="#fff" text-anchor="middle" direction="%s">12:18 · 69 %s</text><circle cx="%.1f" cy="%.1f" r="3.5" fill="#fff" stroke="%s" stroke-width="1.6"/>' % (x, Y(z), tx - 50, tx, 'rtl' if L == 'he' else 'ltr', T('ukmh', L), x, Y(z), ramp[4])
    if win: o += '<rect x="%.1f" y="1" width="%.1f" height="%d" rx="6" fill="%s" fill-opacity=".14" stroke="%s" stroke-width="1.5"/>' % (X(win[0]), X(win[1]) - X(win[0]), h - 2, ramp[2], ramp[2])
    return '<svg width="%d" height="%d" viewBox="0 0 %d %d" style="display: block; direction: ltr" role="img" aria-label="%s">%s</svg>' % (w, h, w, h, T('ridge', L), o)
NLIFT, NDOWN, NOFF = '<path d="M4 6l16-2M12 5v5M7 10h10v8H7z"/>', '<path d="M12 5v14M6 13l6 6 6-6"/>', '<circle cx="12" cy="12" r="5"/><path d="M5 19L19 5"/>'
def tl(tm, node, color, body, line='', box=True): return '<div class="tl"><span class="tm">%s</span><span class="sp"><i class="%s"></i><span class="nd" style="%s">%s</span></span><div class="bx">%s</div></div>' % (tm, line, color, svg(node, 17), body)
def lrow(tm, name, mn, rise, L, q=0): return tl(tm, NLIFT, 'background: #5A6B7C', '<b class="f15">%s</b><span class="f13 mut">%s</span>%s' % (T('lifth', L, lift=name), T('liftm', L, min=mn, m=rise), '<span class="ch am">%s</span>' % T('queue', L, min=q) if q else ''), 'dt')
def bar(st, night, mx=None):
    return '<span style="width: 100%%; height: 10px; border-radius: 5px; overflow: hidden; display: flex; direction: ltr; margin-top: 4px" aria-hidden="true">%s</span>' % ''.join('<i style="flex: 1; background: %s"></i>' % (NIGHTR if night else DAYR)[b] for b in st) + ('' if mx is None else '<span style="position: absolute; top: 3px; left: calc(%.1f%% - 6px); width: 8px; height: 8px; border-radius: 50%%; background: #fff; border: 2px solid #0E2233; box-sizing: content-box" aria-hidden="true"></span>' % mx)
def drow(tm, d, L, night=False, gap=0):
    seen = []; [seen.append(x) for x in d['runs'] if x not in seen]
    nm = ''.join('<span style="display: flex; gap: 6px; align-items: center">%s%s<b class="f16"><bdi>%s</bdi></b></span>' % ('<span class="mut">%s</span>' % chev(L, 12) if k else '', sign(x), x) for k, x in enumerate(seen))
    ch = ('<span class="ch">%s</span>' % T('stop1', L) if d['stops'] == 1 else '') + ('<span class="ch">%s</span>' % T('gaplen', L, min=gap) if gap else '')
    return tl(tm, NDOWN, '', '<button class="cd">%s%s<span class="f13 mut">%s</span>%s</button>' % (nm, '<span style="position: relative; width: 100%; direction: ltr">' + bar(d['strip'], night, 100 * (d['mx'] - d['a']) / (d['b'] - d['a'])) + '</span>', T('runm', L, km=d['km'], m=n0(d['m'], L), kmh=d['v']), '<span style="display: flex; gap: 6px; flex-wrap: wrap">%s</span>' % ch if ch else ''))
def hole(tm, mn, m, L):
    """a descent inside a GPS hole: its minutes, its metres and nothing that was not measured. Not a button"""
    return tl(tm, NDOWN, 'background: var(--bg); border: 2px dashed var(--node); color: var(--node)', '<div class="cd"><b class="f16">%s</b><span style="width: 100%%; height: 10px; display: flex; align-items: center" aria-hidden="true"><span style="flex: 1; border-top: 2px dashed var(--node)"></span></span><span class="f13 mut">%s %s</span></div>' % (T('gaplen', L, min=mn), n0(m, L), T('down', L)))
def seam(tm, a, b, t, L, cut=False):
    return tl(tm, NOFF, 'background: var(--bg); border: 2px solid var(--mut); color: var(--mut)', '<b class="f15">%s</b><span class="f13 mut">%s</span>%s' % (T('day_unrec', L, t=t), hrs(a, b), '<span class="tag cut">%s</span>' % T('cut', L, t=a) if cut else ''), 'no')
def head(k, n, L): return '<div style="display: flex; gap: 8px; align-items: baseline; padding: 14px 0 8px" class="mut"><b class="f13">%s</b><span class="f12">%s</span></div>' % (T(k, L) if k in OLD else k, (ndesc(1, L) if n == 1 else T('ndesc', L, n=n)) if n else '')
OFFC = 'background: var(--bg); border: 2px solid var(--mut); color: var(--mut)'
def cutrow(t, L): return tl(t, NOFF, OFFC, '<span class="tag cut" style="align-self: flex-start">%s</span>' % T('cut', L, t=t), 'no')
def why(a, b, key, L):
    """a recording between two shown ones that has nothing to show: its reason, in the words of Other recordings, and its hours"""
    return tl(a, NOFF, OFFC, '<b class="f15">%s</b><span class="f13 mut">%s</span>' % (T(key, L), hrs(a, b)) if key else '<b class="f15">%s</b>' % hrs(a, b), 'no')
def ends(o):
    """the last row of a recording: no line leads from it to the next recording"""
    i = o.rfind('<i class="', 0, o.rfind('<span class="nd"')); j = o.index('</i>', i); return o[:i] + '<i class="no">' + o[j:] + '<div style="height: 12px"></div>'
def rows(a, b, L, night=False, cut=False, heads=True, old=False):
    """the timeline between two moments of the sample day"""
    ev = [(d['a'], 'd', d) for d in DAY['desc']] + [(o['a'], 'l', o) for o in DAY['other'] if o['type'] == 'lift'] + [(5662, 's', None)]; o = ''; noon = False
    qs = [(q['b'], (q['b'] - q['a']) // 60) for q in DAY['other'] if q['kind'] == 'queue']
    if heads and a == 0: o += head('morning', 8, L)
    for t, k, x in sorted(ev, key=lambda e: e[0]):
        if t >= 9000 and not noon and t >= a: noon = True; o += head('noon', 4, L) if heads and t <= b else ''
        if not a <= t <= b: continue
        if k == 'd': o += drow(hhmm(t), x, L, night)
        elif k == 'l': q = next((m for e, m in qs if 0 <= t - e < 5), 0); o += lrow(hhmm(t - q * 60 if q > 1 else t), x['name'], (x['b'] - x['a']) // 60, x['rise'], L, q if q > 1 else 0)
        elif old: o += seam('11:04', '11:04', '11:39', T('mins', L, n=35), L, cut)
        else: o = ends(o) + (cutrow('11:04', L) if cut else '')
    return o
class Day(P):
    def fn(s, v): return '<div class="fn">%s</div>' % ''.join('<div><b>%s</b><span class="f12 mut">%s</span></div>' % x for x in v)
    def rtitle(s, d='11.1.2027', share=True, title='ridge'):
        L = s.L; t = '%s · %s' % (T(title, L), d); sh = '<button class="f13" style="min-height: 44px; padding: 0 12px; margin-inline-start: auto; font-weight: 700">%s</button>' % T('share', L) if share else ''
        if s.pf == 'a': return '<div class="pill f15" style="background: var(--glass)"><button class="bk" aria-label="%s">%s</button><span style="flex: 1">%s</span>%s</div>' % (T('back', L), bchev(L), t, sh)
        return '<div style="position: absolute; top: 0; left: 0; right: 0; height: 110px; background: var(--bg); z-index: 3"></div><div style="position: absolute; top: 54px; left: 0; right: 0; padding: 0 16px; display: flex; align-items: center; justify-content: space-between; z-index: 4"><button class="cir" style="border: 0; background: var(--glass)" aria-label="%s">%s</button><b class="f15">%s</b><button style="height: 44px; border-radius: 22px; background: var(--glass); padding: 0 16px; font-weight: 700" class="f15">%s</button></div>' % (T('back', L), bchev(L), t, T('share', L))
    def where(s):
        L = s.L; r = DAYR if not s.night else NIGHTR; v = (45, 95, 13, 20); c = ('linear-gradient(to %s, %s)' % ('left' if L == 'he' else 'right', ', '.join(reversed(r))), '#5A6B7C', '#E2B13C', 'var(--line)')
        return '<b class="f15" style="display: block; padding: 4px 0 8px">%s</b><div class="wb">%s</div><div class="lg" style="padding: 8px 0">%s</div>' % (T('where', L), ''.join('<i style="flex: %d; background: %s"></i>' % x for x in zip(v, c)), ''.join('<span><i class="sg" style="background: %s"></i>%s · %d</span>' % (cc if k else r[2], T(n, L), x) for k, (n, x, cc) in enumerate(zip(('w1', 'w2', 'w3', 'w4'), v, c))))
    def legend(s):
        L = s.L; return '<div class="lg" style="padding: 4px 0 12px"><span>%s<i style="width: 110px; height: 5px; border-radius: 3px; background: linear-gradient(to %s, %s)"></i>%s</span><span>%s<i style="width: 24px; border-top: 2px dotted var(--mut)"></i></span></div>' % (T('slow', L), 'left' if L == 'he' else 'right', ', '.join(NIGHTR if s.night else DAYR), T('fast', L), T('lift', L))
    def pg(s, w, h, body, top=None): pt = (96 if s.pf == 'a' else 118) if top is None else top; return s.wrap(s.rtitle() + '<div style="position: relative; padding: %dpx 16px 40px">%s</div>' % (pt, body), w, h, hero=False)
    def ridge(s, w, h, cut=False):
        L = s.L; dn = '5545' if s.pf == 'i' else n0(5545, L)
        return s.pg(w, h, s.fn([(12, T('desc', L)), ('31.3', T('kmski', L)), (dn, T('down', L)), ('2.9', T('hours', L))]) + chart(w - 32, 176, s.night, L=L) + s.legend() + s.where() + rows(0, 1700, L, s.night))
    def mid(s, w, h, cut=False, old=False):
        st = '<div style="position: absolute; top: %dpx; left: 16px; right: 16px; border-radius: 14px; background: var(--glass); border: 1px solid var(--line); box-shadow: 0 6px 16px rgba(10,25,45,.12); padding: 4px 10px; z-index: 2">%s</div>' % (88 if s.pf == 'a' else 114, chart(w - 54, 46, s.night, big=False, win=(4638, 8700)))
        return s.wrap(s.rtitle() + st + '<div style="position: relative; padding: %dpx 16px 40px">%s</div>' % (160 if s.pf == 'a' else 188, rows(4600, 9300, s.L, s.night, cut, old=old)), w, h, hero=False)
    def recs(s, arm=-1, rs=None):
        L = s.L; o = ''
        for k, x in enumerate(rs or D11['recs']): o += '<div class="rr"><span class="x" style="display: flex; flex-direction: column; gap: 2px"><b class="f15">%s</b><span class="f13 mut">%s · %s %s</span></span><button class="dl f15%s">%s</button></div>' % (hrs(x['a'], x['b'], x['nxt']), ndesc(x['n'], L), n0(x['m'], L), T('down', L), ' arm' if k == arm else '', T('delq' if k == arm else 'dele', L))
        return '<b class="f15" style="display: block; padding: 18px 0 8px">%s</b><div class="card" style="border-radius: 16px; overflow: hidden">%s</div>' % (T('day_recs', L), o)
    def end_(s, w, h, arm=-1, whole=False):
        b = rows(9270, 12499, s.L, s.night, heads=False)
        if whole: b += '<button class="da f15" style="width: 100%; text-align: center">למחוק את 11.1 ואת 2 ההקלטות שלו? לחצו שוב לאישור.</button>'
        else: b += s.recs(arm)
        return s.wrap(s.rtitle() + '<div style="position: absolute; left: 16px; right: 16px; bottom: 34px">%s</div>' % b, w, h, hero=False)
    def top_(s, d='11.1.2027', h='09:30–12:58'):
        L = s.L; return '<button class="pill f13" style="background: var(--glass); min-height: 44px; font-weight: 400; left: 12px; right: 12px; width: 387px"><span class="bk">%s</span><span style="flex: 1; text-align: center; padding-inline-end: 48px">%s · %s · <bdi dir="ltr">%s</bdi></span></button>' % (bchev(L, 18), T('daytitle', L), d, h)
    def mtn(s):
        L = s.L; pic = '<img alt="" src="%s" style="position: absolute; left: 0; top: 0; width: 411px; height: 914px; object-fit: cover">' % B('d-day')
        nums = ''.join('<div><b style="font-weight: 300; font-size: 30px; display: block; line-height: 1.2">%s</b><span class="f12 mut">%s</span></div>' % x for x in ((12, T('desc', L)), (n0(5545), T('down', L)), ('31.3', T('kmski', L))))
        sc = '<span class="f11 mut" style="margin-inline-start: auto; display: flex; gap: 6px; align-items: center; padding-bottom: 6px">%s<i style="width: 44px; height: 5px; border-radius: 3px; background: linear-gradient(to left, %s)"></i>%s</span>' % (T('slow', L), ', '.join(DAYR), T('fast', L))
        ot = 'height: 52px; border-radius: 26px; border: 1.5px solid var(--ink); padding: 0 16px; font-weight: 700'
        c = '<div class="pan" style="display: flex; flex-direction: column; gap: 10px"><span class="grab" style="align-self: center"></span><b class="f24">יום של פעם ראשונה</b><div style="display: flex; gap: 20px; align-items: flex-end">%s%s</div><div style="display: flex; gap: 8px"><button class="f16" style="flex: 1; height: 52px; border-radius: 26px; background: #7C4FE0; color: #fff; font-weight: 700; display: flex; align-items: center; justify-content: center; gap: 8px"><svg width="12" height="12" viewBox="0 0 12 12" aria-hidden="true"><path d="M1 0l11 6-11 6z" fill="#fff"/></svg>%s</button><button class="f16" style="%s">%s</button><button class="f16" style="%s">%s</button></div></div>' % (nums, sc, T('minute', L), ot, T('story', L), ot, T('share', L))
        return s.wrap(pic + s.top_() + c, AW, AH, hero=False)
    def film(s):
        L = s.L; pic = '<img alt="" src="%s" style="position: absolute; left: 0; top: 0; width: 411px; height: 914px; object-fit: cover">' % B('d-film')
        n = '<div style="display: flex; gap: 18px; align-items: flex-end; padding-bottom: 8px"><span style="font-weight: 300; font-size: 30px; line-height: 1.1">12:58</span>%s</div>' % ''.join('<div><b class="f16" style="display: block">%s</b><span class="f12 mut">%s</span></div>' % x for x in ((12, T('desc', L)), (n0(5545), T('down', L))))
        return s.wrap(pic + s.top_() + '<div class="pan">%s<div style="border-radius: 12px; overflow: hidden; background: #F6F3FD">%s</div></div>' % (n, chart(361, 72, big=False)), AW, AH, hero=False)
    def story(s): return s.wrap(s.rtitle(share=False, title='storyt') + '<img alt="" src="%s" style="position: absolute; left: 0; top: 88px; width: 411px">' % B('d-story'), AW, AH, hero=False)
    def share(s): return s.wrap('<img alt="" src="%s" style="position: absolute; left: 0; top: 0; width: 411px; height: 914px; object-fit: cover"><div class="pill f15" style="background: #fff"><button class="bk" aria-label="חזרה">%s</button><span>תמונה לשיתוף</span></div>' % (B('d-share'), bchev('he')), AW, AH, hero=False)
    def midnight(s, w, h):
        L = s.L; d = DAY['desc']
        b = head('noon', 2, L) + lrow('16:32', 'Goodaura', 6, 544, L) + drow('16:41', d[0], L) + lrow('17:04', 'Goodaura', 6, 543, L) + drow('17:12', d[1], L) + head(dt((2027, 1, 13), L), 1, L) + lrow('00:12', 'Goodaura', 6, 542, L) + drow('00:21', d[4], L)
        return s.wrap(s.rtitle('12.1.2027') + '<div style="position: relative; padding: %dpx 16px 40px">%s</div>' % (90, b), w, h, hero=False)
    def onlyhole(s):
        L = s.L; pic = '<img alt="" src="%s" style="position: absolute; left: 0; top: 0; width: 100%%; height: 914px; object-fit: cover; object-position: 50%% 0">' % B('end-day')
        nums = ''.join('<div><b style="font-weight: 300; font-size: 30px; display: block; line-height: 1.2">%s</b><span class="f12 mut">%s</span></div>' % x for x in ((1, 'ירידה'), (410, T('down', L))))
        return s.wrap(pic + s.top_('13.1.2027', '11:40–12:20') + '<div class="pan" style="display: flex; flex-direction: column; gap: 10px"><span class="grab" style="align-self: center"></span><b class="f24">%s</b><div style="display: flex; gap: 20px">%s</div></div>' % (T('daytitle', L), nums), AW, AH, hero=False)
    def pending(s, w, h):
        """one recording of the date is not analysed yet: the day shows the other one, its numbers are of what is known"""
        L = s.L; b = s.fn([(6, T('desc', L)), ('17.2', T('kmski', L)), (n0(3165, L), T('down', L)), ('1.6', T('hours', L))]) + ends(rows(4600, 5500, L))
        b += tl('11:39', '<path d="M12 4a8 8 0 1 0 8 8"/>', 'background: var(--bg); border: 2px solid var(--mut); color: var(--mut)', '<b class="f15">%s</b><span class="f13 mut">%s</span>' % (T('loading', L), hrs('11:39', '12:58')), 'no')
        rr = s.recs(rs=D11['recs'][:1]).rsplit('</div>', 1)[0] + '<div class="rr"><b class="f15">%s</b><button class="dl f15">%s</button></div></div>' % (hrs('11:39', '12:58'), T('dele', L))
        return s.wrap(s.rtitle(share=False) + '<div style="position: relative; padding: 96px 16px 40px">%s</div>' % (b + rr), w, h, hero=False)
    def outside(s, w, h):
        """a recording outside Gudauri with descents, opened from the other recordings: no mountain of ours to draw it on"""
        L = s.L; f = '<div class="fx">%s</div>' % ''.join('<div><b class="f16">%s</b><span class="f12 mut">%s</span></div>' % x for x in (('3:05', T('f_rec', L)), (6, T('desc', L)), (n0(1840), T('down', L))))
        core = '<b class="f24">%s</b><span class="f15 mut">%s · %s</span>%s<div class="bt"><button class="p f16">%s</button><button class="s f16">%s</button></div>' % (T('out', L), dt((2026, 12, 20), L), hrs('10:15', '13:20'), f, T('back', L), T('dele', L))
        pic = '<img alt="" src="%s" style="position: absolute; left: 0; top: 0; width: 100%%; height: %dpx; object-fit: cover; object-position: 50%% 0">' % (B('end-' + s.m), h)
        return s.wrap(pic + '<div style="position: absolute; top: 34px; left: 12px; right: 12px; display: flex"><button class="cir" aria-label="%s">%s</button></div><div class="esh"><span class="grab"></span>%s</div>' % (T('back', L), bchev(L), core), w, h, hero=False)
da, dan, di = Day('a'), Day('a', True), Day('i')
def dd59():
    im = lambda k, w: '<img alt="" src="%s" style="width: %dpx; display: block; border-radius: 14px">' % (B(k), w)
    x = [('היום, אנדרואיד', im('real-and-day', 380)), ('הרכס וציר הזמן', im('real-and-ridge', 380)), ('הסיפור', im('real-and-story', 380)), ('אייפון', im('real-ios-ridge', 380))]
    return '<div class="W" dir="rtl" style="width: 1760px; height: 1030px"><h2 style="margin-bottom: 16px">תאריך עם הקלטה אחת: מסך היום נשאר כמו שהוא (צילומי מסך אמיתיים)</h2><div style="display: flex; gap: 44px; align-items: flex-start">%s</div></div>' % ''.join('<div><p class="cap" style="margin-bottom: 8px"><b>%s</b></p>%s</div>' % q for q in x)
def dd63():
    def box(L, body, w=383): return '<div class="Q ad" dir="%s" lang="%s" style="width: %dpx; background: #F2F5F9; border-radius: 16px; box-sizing: border-box; padding: 14px 12px 0">%s</div>' % ('rtl' if L == 'he' else 'ltr', L, w, body)
    d = DAY['desc']
    c1 = frame(box('he', lrow('09:30', 'Goodaura', 6, 544, 'he') + drow('09:40', d[0], 'he') + lrow('10:20', 'Goodaura', 6, 543, 'he') + hole('10:28', 6, 410, 'he')), 'ירידה בלי קליטה, ליד ירידה רגילה', 383)
    c2 = frame(box('he', drow('11:39', d[6], 'he', gap=4)), 'רק חלק מהירידה בלי קליטה: ירידה אחת, עם תגית', 383) + frame(box('he', '<b class="f16">חלק מחוץ למסלולים</b><br><span class="f13 mut">0.0 ק״מ · 410 מ׳ למטה · מרבית 0 קמ״ש</span><div style="height: 12px"></div>'), 'בלי השינוי היה כתוב כאן (לא נכון):', 383)
    c3 = frame(box('en', hole('10:28', 6, 410, 'en')), 'English', 383) + frame(box('ru', hole('10:28', 6, 410, 'ru')), 'Русский', 383) + frame(box('ka', hole('10:28', 6, 410, 'ka')), 'ქართული', 383)
    col = lambda x: '<div style="display: flex; flex-direction: column; gap: 22px">%s</div>' % x
    return '<div class="W" dir="rtl" style="width: 1340px; height: 700px"><h2 style="margin-bottom: 14px">ירידה בלי קליטת GPS: רק מה שנמדד</h2><div style="display: flex; gap: 40px; align-items: flex-start">%s</div></div>' % (col(c1) + col(c2) + col(c3))

def dd66():
    """the card and the notification after a one-descent recording whose descent was in a GPS hole"""
    L = 'he'; k = .8
    big = '<div style="display: flex; gap: 8px; align-items: flex-end"><b style="font-weight: 300; font-size: %dpx; line-height: 1">410</b><span class="f13" style="padding-bottom: 8px">%s</span></div>'
    again = '<button class="f16" style="height: 52px; border-radius: 26px; background: #7C4FE0; color: #fff; font-weight: 700; width: 100%; display: flex; align-items: center; justify-content: center; gap: 8px"><i style="width: 12px; height: 12px; border-radius: 6px; background: #fff"></i>עוד ירידה</button>'
    pic = '<img alt="" src="%s" style="position: absolute; left: 0; top: 0; width: 100%%; height: 914px; object-fit: cover; object-position: 50%% 0">' % B('end-day')
    pill = '<div style="position: absolute; top: 32px; left: 12px; right: 12px; height: 44px; border-radius: 22px; background: #fff; box-shadow: 0 2px 6px rgba(14,34,51,.18); display: flex; align-items: center; gap: 9px; padding-inline-start: 14px; box-sizing: border-box"><b style="color: #1C7C4A" class="f16">✓</b><span class="f15" style="flex: 1">ירידה אחת · נשמרה</span><span style="width: 44px; display: flex; justify-content: center">%s</span></div>' % svg(XI, 18, 2)
    ph = da.wrap(pic + pill + '<div class="pan" style="display: flex; flex-direction: column; gap: 14px; background: #fff"><span class="grab" style="align-self: center"></span><b class="f16">%s</b>%s%s</div>' % (T('gaplen', L, min=6), big % (64, T('down', L)), again), AW, AH, hero=False)
    ph = '<div style="width: %dpx; height: %dpx; overflow: hidden; border-radius: 14px" dir="ltr"><div style="transform: scale(%s); transform-origin: 0 0; width: %dpx">%s</div></div>' % (AW * k, AH * k, k, AW, ph)
    ip = '<div class="Q id" dir="rtl" lang="he" style="width: 370px; background: #F2F5F9; border-radius: 26px; box-sizing: border-box; padding: 18px 16px; display: flex; flex-direction: column; gap: 12px"><b class="f13" style="color: #1C7C4A">ירידה אחת · נשמרה</b><b class="f24">%s</b>%s%s</div>' % (T('gaplen', L, min=6), big % (56, T('down', L)), again)
    tt = dict(he='הירידה נמדדה', en='Descent measured', ru='Спуск измерен', ka='დაშვება გაიზომა')
    def nt(l, line): return '<div class="Q ad" dir="%s" lang="%s" style="width: 383px; background: #fff; border-radius: 22px; box-sizing: border-box; padding: 14px 16px; box-shadow: 0 1px 4px rgba(14,34,51,.18)"><span class="f12 mut">Gudi</span><br><b class="f15">%s</b><br><span class="f13">%s</span></div>' % ('rtl' if l == 'he' else 'ltr', l, tt[l], line)
    col = lambda x, w: '<div style="display: flex; flex-direction: column; gap: 14px; width: %dpx; flex: none">%s</div>' % (w, x)
    c = lambda x: '<p class="cap"><b>%s</b></p>' % x
    nn = c('ההתראה, אנדרואיד') + ''.join(nt(l, '%s · %s %s' % (T('gaplen', l, min=6), n0(410, l), T('down', l))) for l in LANG) + c('בלי השינוי היה כתוב כאן (לא נכון):') + nt('he', 'מחוץ למסלולים · — קמ״ש · 6:00')
    return '<div class="W" dir="rtl" style="width: 1400px; height: 900px"><h2 style="margin-bottom: 14px">ירידה אחת, כולה בלי קליטה: מה כתוב בסוף</h2><div style="display: flex; gap: 60px; align-items: flex-start">%s</div></div>' % (
        col(c('הכרטיס, אנדרואיד') + ph, 330) + col(c('הכרטיס, אייפון') + ip + '<p class="cap">בלי ״הסרט״ ובלי ״שיתוף״: אין קו להראות.</p>', 370) + col(nn, 383))
def dd67():
    """between two shown recordings: a row only when a recording there has nothing to show, and it says why"""
    def box(L, body): return '<div class="Q ad" dir="%s" lang="%s" style="width: 383px; background: #F2F5F9; border-radius: 16px; box-sizing: border-box; padding: 14px 12px 6px">%s</div>' % ('rtl' if L == 'he' else 'ltr', L, body)
    d = DAY['desc']; up, dn = (lambda L: ends(lrow('10:58', 'Goodaura', 6, 544, L))), (lambda L: drow('12:04', d[6], L))
    non, loc = (lambda L: why('11:20', '11:45', 'md_rec_none', L)), (lambda L: why('11:20', '11:45', 'md_loc_none', L))
    c1 = frame(box('he', up('he') + non('he') + dn('he')), 'באמצע הייתה הקלטה בלי ירידות', 383) + frame(box('he', loc('he')), 'באמצע הייתה הקלטה בלי מיקום', 383) + frame(box('he', why('11:20', '11:45', '', 'he')), 'החישוב של ההקלטה נכשל: רק השעות, כמו שאושר', 383)
    c2 = frame(box('he', up('he') + dn('he')), 'לא הייתה הקלטה באמצע: אין שורה', 383) + frame(box('he', ends(lrow('10:58', 'Goodaura', 6, 544, 'he')) + cutrow('11:04', 'he') + dn('he')), 'ההקלטה הראשונה נקטעה: התגית נשארת', 383)
    c3 = ''.join(frame(box(l, non(l) + loc(l)), n, 383) for l, n in (('en', 'English'), ('ru', 'Русский'), ('ka', 'ქართული')))
    col = lambda x: '<div style="display: flex; flex-direction: column; gap: 22px">%s</div>' % x
    return '<div class="W" dir="rtl" style="width: 1340px; height: 800px"><h2 style="margin-bottom: 14px">בין שתי הקלטות: שורה רק כשיש סיבה</h2><div style="display: flex; gap: 40px; align-items: flex-start">%s</div></div>' % (col(c1) + col(c2) + col(c3))
def dd68():
    """a recording outside Gudauri between two Gudauri recordings: not on the day; with descents it leaves no trace there, without them its reason row"""
    def box(body, w=383): return '<div class="Q ad" dir="rtl" lang="he" style="width: %dpx; background: #F2F5F9; border-radius: 16px; box-sizing: border-box; padding: 14px 12px 6px">%s</div>' % (w, body)
    d = DAY['desc']; up, dn = ends(lrow('10:58', 'Goodaura', 6, 544, 'he')), drow('12:04', d[6], 'he'); ch = chart(359, 150)
    def ot(x):
        i = a.others(AW, AH, items=[x]); i = i[i.index('<button class="card ot">'):]; return box('<div style="margin-bottom: 8px">%s</div>' % i[:i.index('</button>') + 9].replace('class="ic q"', 'class="ic" style="background: var(--line); color: var(--mut)"'))
    def case(h, body, x): return '<div style="width: 383px; flex: none; display: flex; flex-direction: column; gap: 12px"><h3 style="min-height: 52px">%s</h3>%s%s<p class="cap"><b>ובמסך ״הקלטות אחרות״</b></p>%s</div>' % (h, box(ch), box(body), ot(x))
    D = (2027, 1, 11)
    return '<div class="W" dir="rtl" style="width: 960px; height: 840px"><h2 style="margin-bottom: 14px">הקלטה מחוץ לגודאורי, בין שתי הקלטות בגודאורי</h2><div style="display: flex; gap: 60px">%s%s</div></div>' % (
        case('היו בה ירידות: לא מופיעה ביום', up + dn, (D, '11:10', '11:32', 22, 'out', 2)), case('בלי ירידות: שורה עם הסיבה והשעות', up + why('11:10', '11:32', 'md_rec_none', 'he') + dn, (D, '11:10', '11:32', 22, 'out', 0)))
def frame(inner, label, w):
    return '<div style="display: flex; flex-direction: column; gap: 8px; width: %dpx; flex: none"><p class="cap" style="min-height: 46px"><b>%s</b></p>%s</div>' % (w, label, inner)
def cardbox(p, inner, h=0): return '<div class="Q %sd" dir="rtl" lang="he" style="width: 383px; background: none; overflow: visible; display: flex; flex-direction: column; gap: 10px">%s</div>' % (p.pf, inner)
def dd00():
    qs = [('מחיקה: הקלטה אחת בכל פעם (DD60)', 'ככה הקלטה טובה לא נמחקת יחד עם אחת מיותרת. מחיקה של כל היום בבת אחת (DD61) לא נבחרה.'),
          ('השורה בתחתית הרשימה: ״הקלטות אחרות״', 'להקלטות בלי ירידות, מחוץ לגודאורי או בלי מיקום.'),
          ('ירידה בלי קליטת GPS: רק הדקות והמטרים (DD63, DD66)', 'בלי שם מסלול, מרחק או מהירות, כי הם לא נמדדו.'),
          ('אותן מילים בשני הטלפונים', '״9 ירידות״ ולא רק 9 (DD1), ו״השיאים״ (DD2).')]
    q = ''.join('<div class="q"><h3>%d. %s</h3><p class="cap">%s</p></div>' % (k + 1, x, y) for k, (x, y) in enumerate(qs))
    rows_ = [('כרטיס ברשימה', 'הקלטה אחת. שתי הקלטות באותו יום הן שני כרטיסים', 'תאריך אחד, עם הסכום של כל ההקלטות'),
            ('לחיצה על הכרטיס', 'פותחת הקלטה אחת', 'פותחת את כל היום: סרט, ציר זמן, סיפור ושיתוף אחד'),
            ('תאריך עם הקלטה אחת', '', 'כמו היום (DD59), ועוד שורת מחיקה בסוף העמוד (DD23)'),
            ('״ימים״ בכרטיס הטיול ובתפריט', 'סופר הקלטות', 'סופר תאריכים שיש בהם ירידה'),
            ('זמן בין שתי הקלטות', '', 'לא נספר, ואין עליו שורה. שורה מופיעה רק כשהייתה שם הקלטה שאין בה מה להציג, עם הסיבה (DD67)'),
            ('בלי ירידות, או מחוץ לגודאורי', 'אנדרואיד מציג, אייפון מסתיר', 'בשורה ״הקלטות אחרות״ בתחתית הרשימה')]
    t = '<table><tr><th style="width: 25%%"></th><th style="width: 34%%">היום</th><th>החדש</th></tr>%s</table>' % ''.join('<tr><td><b>%s</b></td><td>%s</td><td>%s</td></tr>' % r for r in rows_)
    one = lambda r, w: dict(d=(2027, 1, 11), win=w, recs=[r])
    ex = ''.join(frame(cardbox(a, x), y, 383) for x, y in ((a.date(one(D11['recs'][1], 'c')) + a.date(one(D11['recs'][0], 'b')), 'היום: 11.1 מופיע פעמיים'), (a.date(D11), 'החדש: 11.1 פעם אחת. לחיצה פותחת את כל היום (DD50)'), (a.entry(4), 'בתחתית הרשימה: כל השאר (DD12)')))
    return ('<div class="W" dir="rtl" style="width: 1760px; height: 970px; display: flex; flex-direction: column; gap: 30px"><div style="display: flex; gap: 48px"><div style="flex: 1.15; min-width: 0; display: flex; flex-direction: column; gap: 16px"><h1>יום הוא תאריך, וכל ההקלטות שלו בפנים</h1>%s'
            '<p class="cap">האפליקציה לא מוחקת כלום לבד, ואף הקלטה לא משתנה. ״הקלטות אחרות״ מסתירה מהרשימה באנדרואיד הקלטות שמופיעות בה היום; הן נשארות בטלפון.</p>'
            '<p class="k">הכל בנוי מהאפליקציה של היום (DD40 ו־DD59 הם צילומי מסך אמיתיים). יום הדוגמה 11.1 הוא היום לדוגמה שבאפליקציה, חתוך לשתי הקלטות.</p></div>'
            '<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 14px"><h2>מה הוחלט (24.12)</h2>%s</div></div><div style="display: flex; gap: 60px; align-items: flex-start; border-top: 1px solid rgba(14,34,51,.16); padding-top: 18px">%s</div></div>') % (t, q, ex)
def dd6():
    c = lambda d, lab, **kw: frame(cardbox(a, a.date(d, **kw)), lab, 383)
    sw = '<div style="position: relative; border-radius: 20px; overflow: hidden; background: #fff"><div style="position: absolute; inset: 0; background: rgba(209,52,43,.14)"></div><span style="position: absolute; inset-inline-start: 0; top: 0; bottom: 0; width: 112px; display: flex; align-items: center; justify-content: center; color: #D1342B; font-weight: 700; font-size: 13px">מחיקה</span><div style="position: relative; inset-inline-start: 112px">%s</div></div>' % a.date(D13)
    cols = [[c(D12b, 'הקלטה אחת: הכרטיס של היום, בלי שינוי'), c(C13, 'הקלטה אחת שנקטעה')], [c(D11, 'שתי הקלטות, ויש שיא'), c(BC, 'שלוש הקלטות, שיא, ואחת שנקטעה: שתי התגיות')], [c(SIX, 'שש הקלטות'), c(MID, 'עברה חצות: שייכת ליום שבו התחילה')], [frame(cardbox(a, sw), 'אנדרואיד: ההחלקה למחיקה נשארת רק בתאריך עם הקלטה אחת', 383), c(D10, 'הקלטה שעוד מחשבים: תאריך ושעות, כמו היום', pending=True)]]
    return '<div class="W" dir="rtl" style="width: 1760px; height: 560px"><h2 style="margin-bottom: 18px">הכרטיס של תאריך, בכל המצבים</h2><div style="display: flex; gap: 36px; align-items: flex-start">%s</div></div>' % ''.join('<div style="display: flex; flex-direction: column; gap: 22px">%s</div>' % ''.join(x) for x in cols)
def dd9():
    def c(d, lab, h, **kw): return frame(cardbox(a, a.date(d, rows=True, **kw), h), lab, 383)
    sw = '<div style="position: relative; border-radius: 20px; overflow: hidden; background: #fff">%s<div style="position: relative; border-top: 1px solid var(--line); background: rgba(209,52,43,.14); height: 52px"><span style="position: absolute; inset-inline-start: 0; top: 0; width: 112px; height: 52px; display: flex; align-items: center; padding: 0 12px; color: #D1342B; font-weight: 700; font-size: 13px">מחיקה</span><div style="position: absolute; top: -1px; inset-inline-start: 112px; width: 383px; background: #fff">%s</div></div></div>' % (
        a.date(dict(D12a), rows=True).split('<button class="rw">')[0].replace('<div class="card">', '<div>') + a.row(R('10:00', '16:10', 8, 3240)) + '</div>', a.row(R('08:41', '08:53')))
    c1 = [c(D12b, 'הקלטה אחת: הכרטיס של היום, בלי שינוי', 130), c(D12a, 'שתי הקלטות, אחת בלי ירידות', 240), c(MID, 'עברה חצות: שייכת ליום שבו התחילה', 130)]
    c2 = [c(BC, 'שלוש הקלטות, שיא, ואחת שנקטעה: השיא על היום, ״נקטע״ על ההקלטה', 330), c(GAP, 'ירידה בלי קליטת GPS נשארת ביום', 240)]
    c2 += [c(D10, 'תאריך בלי ירידות', 130)]
    c3 = [c(SIX, 'שש הקלטות: שלוש ראשונות ו״עוד 3״', 340, open_=False), frame(cardbox(a, sw, 260), 'אנדרואיד: ההחלקה למחיקה היא על שורת ההקלטה, לא על כל היום', 383)]
    c4 = [c(SIX, 'שש הקלטות אחרי לחיצה', 450), c(D10, 'הקלטה שעוד מחשבים: תאריך ושעות בלבד, כמו היום', 130, pending=True)]
    col = lambda x: '<div style="display: flex; flex-direction: column; gap: 22px">%s</div>' % ''.join(x)
    return '<div class="W" dir="rtl" style="width: 1760px; height: 990px"><h2 style="margin-bottom: 18px">גיבוי: ההקלטות בשורות בתוך הכרטיס</h2><div style="display: flex; gap: 36px; align-items: flex-start">%s</div></div>' % ''.join(map(col, (c1, c2, c3, c4)))
def dd40():
    im = lambda k, w: '<img alt="" src="%s" style="width: %dpx; display: block; border-radius: 14px">' % (B(k), w)
    def sc(inner, w, h, k=.76): return '<div style="width: %dpx; height: %dpx; overflow: hidden; border-radius: 14px" dir="ltr"><div style="transform: scale(%s); transform-origin: 0 0; width: %dpx" dir="ltr">%s</div></div>' % (w * k, h * k, k, w, inner)
    L = [('אמיתי: אנדרואיד', im('real-and-days', 312)), ('חדש: אנדרואיד', sc(a.lst(A2, AW, AH, 4), AW, AH)), ('אמיתי: אותו תאריך פעמיים', im('real-and-big', 312)), ('אמיתי: אייפון', im('real-ios-days', 305)), ('חדש: אייפון', sc(i.lst(A2, IW, IH, 4), IW, IH))]
    return '<div class="W" dir="rtl" style="width: 1760px; height: 860px"><h2 style="margin-bottom: 16px">מול האפליקציה האמיתית</h2><div style="display: flex; gap: 18px; align-items: flex-start">%s</div></div>' % ''.join('<div><p class="cap" style="margin-bottom: 8px"><b>%s</b></p>%s</div>' % x for x in L)
def dd41():
    r = ''.join('<tr><td dir="ltr" style="font-family: monospace; font-size: 13px">%s</td><td dir="ltr">%s</td><td>%s</td><td dir="ltr">%s</td><td dir="ltr">%s</td><td dir="ltr">%s</td></tr>' % x for x in NEW)
    return '<div class="W" dir="rtl" style="width: 1760px; height: 1000px"><h2 style="margin-bottom: 14px">כל הטקסטים החדשים, בארבע שפות</h2><table><tr><th>מפתח</th><th>מצב</th><th>עברית</th><th>English</th><th>Русский</th><th>ქართული</th></tr>%s</table><p class="k" style="margin-top: 12px">רוסית וגאורגית עוד לא נקראו בידי דובר.</p></div>' % r

ru, ka, en = P('a', L='ru'), P('a', L='ka'), P('a', True, 'en')
BOARDS = {  # code: (title, w, h, fn)
    'DD00': ('יום הוא תאריך: סיכום ומה שהוחלט (DD00)', 1760, 970, dd00),
    'DD1': ('הרשימה · אנדרואיד (DD1)', AW, 1236, lambda: a.lst(A2, AW, 1236, 4)),
    'DD2': ('הרשימה · אייפון (DD2)', IW, 1140, lambda: i.lst(A2, IW, 1140, 4)),
    'DD3': ('הרשימה · לילה, אנגלית (DD3)', AW, AH, lambda: en.lst(A2, AW, AH)),
    'DD4': ('הרשימה · אייפון, לילה (DD4)', IW, IH, lambda: inn.lst(A2, IW, IH)),
    'DD6': ('הכרטיס של תאריך, בכל המצבים (DD6)', 1760, 560, dd6),
    'DD50': ('היום, שתי הקלטות · אנדרואיד (DD50)', AW, AH, da.mtn),
    'DD51': ('היום בדקה: סרט אחד, בלי הזמן שלא הוקלט (DD51)', AW, AH, da.film),
    'DD52': ('הרכס של היום, שתי הקלטות (DD52)', AW, AH, lambda: da.ridge(AW, AH)),
    'DD53': ('ציר הזמן, המעבר בין ההקלטות (DD53)', AW, AH, lambda: da.mid(AW, AH)),
    'DD54': ('אותו מעבר, כשההקלטה נקטעה · לילה (DD54)', AW, AH, lambda: dan.mid(AW, AH, True)),
    'DD55': ('סיפור אחד לכל היום (DD55)', AW, AH, da.story),
    'DD56': ('תמונה אחת לכל היום (DD56)', AW, AH, da.share),
    'DD57': ('הרכס של היום · אייפון (DD57)', IW, IH, lambda: di.ridge(IW, IH)),
    'DD58': ('ציר הזמן · אייפון (DD58)', IW, IH, lambda: di.mid(IW, IH)),
    'DD59': ('תאריך עם הקלטה אחת: כלום לא משתנה (DD59)', 1760, 1030, dd59),
    'DD60': ('מחיקה: הקלטה אחת, בסוף היום (DD60)', AW, AH, lambda: da.end_(AW, AH)),
    'DD60B': ('אחרי לחיצה אחת על ״מחיקה״ · אייפון (DD60B)', IW, IH, lambda: di.end_(IW, IH, 0)),
    'DD61': ('לא נבחר · מחיקה של כל היום (DD61)', AW, AH, lambda: da.end_(AW, AH, whole=True)),
    'DD65': ('אחת ההקלטות עוד בעיבוד (DD65)', AW, AH, lambda: da.pending(AW, AH)),
    'DD23': ('יום עם הקלטה אחת: מחיקה בסוף העמוד (DD23)', IW, IH, lambda: i.pageend(IW, IH)),
    'DD24': ('אחרי לחיצה אחת (DD24)', IW, IH, lambda: i.pageend(IW, IH, True)),
    'DD62': ('הקלטה שעברה חצות (DD62)', AW, 930, lambda: da.midnight(AW, 930)),
    'DD63': ('ירידה בלי קליטת GPS (DD63)', 1340, 700, dd63),
    'DD64': ('יום שכל הירידות בו בלי קליטה (DD64)', AW, AH, da.onlyhole),
    'DD66': ('ירידה אחת בלי קליטה: הכרטיס בסוף וההתראה (DD66)', 1400, 900, dd66),
    'DD67': ('בין שתי הקלטות: שורה רק כשיש סיבה (DD67)', 1340, 800, dd67),
    'DD68': ('הקלטה מחוץ לגודאורי באמצע היום (DD68)', 960, 840, dd68),
    'DD12': ('הקלטות אחרות · אנדרואיד (DD12)', AW, AH, lambda: a.others(AW, AH)),
    'DD13': ('הקלטות אחרות · אייפון (DD13)', IW, IH, lambda: i.others(IW, IH)),
    'DD14': ('הקלטות אחרות · לילה (DD14)', AW, AH, lambda: an.others(AW, AH)),
    'DD20': ('פתיחת הקלטה בלי ירידות · אנדרואיד (DD20)', AW, AH, lambda: a.end(AW, AH, False, when=WH)),
    'DD21': ('אחרי לחיצה על ״מחיקה״ (DD21)', AW, AH, lambda: a.end(AW, AH, False, True, when=WH)),
    'DD22': ('פתיחת הקלטה בלי ירידות · אייפון (DD22)', IW, IH, lambda: i.end(IW, IH, False, when=WH)),
    'DD29': ('פתיחת הקלטה מחוץ לגודאורי, עם ירידות (DD29)', AW, AH, lambda: da.outside(AW, AH)),
    'DD15': ('אין ימי גלישה, יש הקלטות אחרות · אנדרואיד (DD15)', AW, AH, lambda: a.empty(AW, AH, 2)),
    'DD16': ('אין ימי גלישה, יש הקלטות אחרות · אייפון (DD16)', IW, IH, lambda: i.empty(IW, IH, 2)),
    'DD25': ('אחרי ״עצירה״, בלי ירידות · אנדרואיד (DD25)', AW, AH, lambda: a.end(AW, AH)),
    'DD26': ('אחרי ״עצירה״, בלי ירידות · אייפון (DD26)', IW, IH, lambda: i.end(IW, IH)),
    'DD27': ('אחרי ״עצירה״, בלי מיקום · לילה (DD27)', AW, AH, lambda: an.end(AW, AH, rec='7:12', where=None)),
    'DD30': ('Русский (DD30)', AW, AH, lambda: ru.lst(A2, AW, AH, 4)),
    'DD31': ('ქართული (DD31)', AW, AH, lambda: ka.lst(A2, AW, AH, 4)),
    'DD32': ('ქართული · other recordings (DD32)', AW, AH, lambda: ka.others(AW, AH)),
    'DD33': ('Русский · other recordings, iPhone (DD33)', IW, IH, lambda: P('i', True, 'ru').others(IW, IH)),
    'DD34': ('Русский · the day (DD34)', AW, AH, lambda: Day('a', L='ru').mid(AW, AH, True)),
    'DD34B': ('ქართული · the end of the day (DD34B)', AW, AH, lambda: Day('a', L='ka').end_(AW, AH)),
    'DD35': ('טקסט גדול 1.3 (DD35)', AW, 1010, lambda: P('a', fs=1.3).lst([D14, D11], AW, 1010, trip=A2, other=4, tail=False)),
    'DD36': ('טקסט גדול 2.0 (DD36)', AW, 914, lambda: P('a', fs=2.0).lst([D11], AW, 914, 4, trip=False, tail=False)),
    'DD37': ('טקסט גדול 2.0 · הקלטות אחרות (DD37)', IW, IH, lambda: P('i', fs=2.0).others(IW, IH)),
    'DD38': ('טקסט גדול 1.6 · סוף היום (DD38)', AW, 1240, lambda: Day('a', fs=1.6).end_(AW, 1240)),
    'DD7': ('ירד, לא לבנות · הרשימה בלי מסך יום מאוחד, אנדרואיד (DD7)', AW, 1530, lambda: a.lst(A1, AW, 1530, rows=True)),
    'DD8': ('ירד, לא לבנות · אייפון (DD8)', IW, 1430, lambda: i.lst(A1, IW, 1430, rows=True)),
    'DD28': ('ירד, לא לבנות · אחרי ״עצירה״, בלי ״הקלטות אחרות״ (DD28)', AW, AH, lambda: a.end(AW, AH, a1=True)),
    'DD53B': ('ירד, לא לבנות · השורה ״35 דק׳ בלי הקלטה״ (DD53B)', AW, AH, lambda: da.mid(AW, AH, old=True)),
    'DD9': ('ירד, לא לבנות · הכרטיס עם שורות, בכל המצבים (DD9)', 1760, 990, dd9),
    'DD40': ('הרשימה מול האפליקציה האמיתית (DD40)', 1760, 860, dd40),
    'DD41': ('הטקסטים בארבע שפות (DD41)', 1760, 1000, dd41),
}
ROWS = [('1 · הרשימה: כרטיס לכל תאריך', ['DD1', 'DD2', 'DD3', 'DD4']), ('', ['DD6']),
        ('2 · מסך היום: כל ההקלטות של התאריך יחד', ['DD50', 'DD51', 'DD52', 'DD53', 'DD54', 'DD55', 'DD56', 'DD57', 'DD58']), ('', ['DD59']),
        ('3 · מחיקה', ['DD60', 'DD60B', 'DD61', 'DD23', 'DD24']),
        ('4 · מקרים מיוחדים: חצות, בלי קליטת GPS, ועיבוד שלא הסתיים', ['DD62', 'DD63', 'DD64', 'DD65']), ('', ['DD66', 'DD67', 'DD68']),
        ('5 · הקלטות אחרות: בלי ירידות, מחוץ לגודאורי, בלי מיקום', ['DD12', 'DD13', 'DD14', 'DD20', 'DD21', 'DD22', 'DD29', 'DD15', 'DD16']),
        ('6 · אחרי ״עצירה״, כשאין ירידות', ['DD25', 'DD26', 'DD27']),
        ('7 · שפות וטקסט גדול', ['DD30', 'DD31', 'DD32', 'DD33', 'DD34', 'DD34B', 'DD35', 'DD36', 'DD37', 'DD38']),
        ('8 · ירד, לא לבנות: גיבוי בלי מסך יום, והשורה על זמן בלי הקלטה', ['DD7', 'DD8', 'DD28', 'DD53B']), ('', ['DD9']),
        ('9 · מול האמיתי, וכל הטקסטים', ['DD40', 'DD41'])]

import dd_start  # DD70 to DD89, the recording card
_b, _r = dd_start.setup(globals()); BOARDS.update(_b); ROWS += _r
import dd_del  # DD90 to DD97, iPhone "delete everything"
_e, _r = dd_del.setup(globals()); BOARDS.update(_e); ROWS += _r
import dd_mtn  # DD98 to DD105, the mountain picture on the iPhone day screen
_m, _r = dd_mtn.setup(globals()); BOARDS.update(_m); ROWS += _r

def page(code):
    t, w, h, fn = BOARDS[code]
    return ('<!doctype html>\n<html lang="he">\n<head>\n<meta charset="utf-8">\n<title>%s</title>\n<script src="./support.js"></script>\n</head>\n<body>\n<x-dc>\n<helmet>\n%s\n<style>\nbody{margin:0}\n%s</style>\n</helmet>\n%s\n</x-dc>\n'
            '<script type="text/x-dc" data-dc-script data-props=\'{"$preview":{"width":%d,"height":%d}}\'>\nclass Component extends DCLogic {\nrenderVals() { return {}; }\n}\n</script>\n</body>\n</html>\n') % (t, FONT, CSS + (dd_start.CSS if code in _b else dd_del.CSS if code in _e else dd_mtn.CSS if code in _m else ''), fn(), w, h)
def boards(src):
    j = json.load(open(src, encoding='utf8'))
    for k in [k for k, b in j['boards'].items() if b.get('page') == PAGE]: j['boards'].pop(k); j['order'].remove(k)
    j['notes'] = {k: v for k, v in j.get('notes', {}).items() if v.get('page') != PAGE}
    j['pages'] = [p for p in j['pages'] if p['id'] != PAGE] + [{'id': PAGE, 'name': PAGE_NAME}]
    def put(c, x, y): t, w, h, _ = BOARDS[c]; j['boards'][c + '.dc.html'] = dict(x=x, y=y, w=w, h=h, title=t, page=PAGE); j['order'].append(c + '.dc.html')
    put('DD00', 0, 0); y = 970
    for k, (name, codes) in enumerate(ROWS):
        y += 420 if name else 140; x = 0
        if name: j['notes']['days_t%d' % k] = dict(kind='title1', maxW=3000, page=PAGE, x=0, y=y - 280, text=name)
        for c in codes: put(c, x, y); x += BOARDS[c][1] + 80
        y += max(BOARDS[c][2] for c in codes)
    for f in os.listdir(OUT):
        if re.match(r'DD\w+\.dc\.html$', f) and f[:-8] not in BOARDS: os.remove(os.path.join(OUT, f)); print('gone', f)
    for c in BOARDS: open(os.path.join(OUT, c + '.dc.html'), 'w', encoding='utf8').write(page(c))
    assert all(c + '.dc.html' in j['boards'] for c in BOARDS)
    open(os.path.join(OUT, 'canvas.json'), 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n'); print('wrote', len(BOARDS))
def preview(out):
    os.makedirs(out, exist_ok=True); inv = {v: os.path.join(AS, LOCAL.get(k, 'dd/%s.jpg' % k)) for k, v in BLOB.items()}
    for c in BOARDS:
        s = re.sub(r'</?(x-dc|helmet)>|<script.*?</script>', '', page(c), flags=re.S)
        open(os.path.join(out, c + '.html'), 'w', encoding='utf8').write(re.sub(r'/_blob/([0-9a-f]{32})', lambda m: 'file://' + inv[m.group(1)], s))
if __name__ == '__main__':
    if sys.argv[1] == 'boards': boards(sys.argv[2])
    else: preview(sys.argv[2])
