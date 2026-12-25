"""The recording card (the sheet before "start") with the data line, boards DD70 to DD89 of the canvas page `days`. Design only.
DECISIONS section 23, architect follow-ups 22 and 23. Loaded by dd_boards.py.
Built from the shipped card: Android redesign/DayStart.kt, iPhone DayRec/DayStartSheets.swift, beside their CI shots
(assets/dd/real-and-start.jpg, android-qa redesign4, 22.12.2026; assets/dd/real-ios-start.jpg, ios.yml 49427872559 on main, 15.12.2026,
taken before "everything stays on the phone" was removed from the code)."""
CSS = """
.Q .scrim{position:absolute;inset:0;background:rgba(5,10,22,.4)}
.Q.id .scrim,.Q.in .scrim{background:rgba(0,0,0,.2)}
.Q .rs{position:absolute;left:10px;right:10px;bottom:34px;border-radius:28px;background:rgba(255,255,255,.98);border:1px solid var(--line);padding:18px 20px;display:flex;flex-direction:column;gap:12px;box-shadow:0 10px 26px rgba(10,25,45,.24);--v:#7C4FE0;--vi:#7C4FE0;--vb:rgba(124,79,224,.12);--sbg:#fff}
.Q.an .rs{background:rgba(15,24,40,.95);--vi:#B99CFF;--vb:rgba(124,79,224,.28);--sbg:#0F1828}
.Q.id .rs,.Q.in .rs{left:8px;right:8px;bottom:8px;border-radius:38px;border:0;background:#F7FAFD;padding:10px 18px 18px;--sbg:#F7FAFD}
.Q.in .rs{background:#0F1828;--sbg:#0F1828}
.Q .rs .gr{width:40px;height:4px;border-radius:2px;background:var(--line);align-self:center;flex:none}
.Q .rs h3{margin:0;font-size:calc(24px*var(--fs));line-height:1.25;font-weight:700}
.Q .rs .ln{display:flex;align-items:center;gap:12px;font-size:calc(14px*var(--fs))}
.Q .rs .ln i{width:34px;height:34px;border-radius:50%;background:var(--vb);color:var(--vi);display:flex;align-items:center;justify-content:center;flex:none}
.Q .rs .tls{display:flex;gap:10px}
.Q .rs .t{flex:1;min-width:0;border-radius:18px;border:1.5px solid var(--line);padding:12px;display:flex;flex-direction:column;gap:4px;color:var(--v)}
.Q .rs .t.on{border-color:var(--v);background:rgba(124,79,224,.08)}
.Q .rs .t b{color:var(--ink);font-size:calc(16px*var(--fs))}.Q .rs .t span{color:var(--mut);font-size:calc(12.5px*var(--fs))}
.Q .rs .ft{display:flex;flex-direction:column;flex:none}
.Q .rs .nt{font-size:calc(14px*var(--fs));margin:0;line-height:1.4}
.Q .rs .pl{align-self:flex-start;min-height:44px;display:flex;align-items:center;font-size:calc(14px*var(--fs));font-weight:700;color:var(--vi);text-decoration:underline;text-underline-offset:3px}
.Q .rs .pl.dn{background:var(--vb);border-radius:10px}
.Q.in .rs .pl{color:#B99CFF}
.Q .rs .go2{min-height:52px;border-radius:26px;background:var(--v);color:#fff;font-weight:700;font-size:calc(16px*var(--fs));display:flex;align-items:center;justify-content:center;gap:10px;width:100%}
.Q .rs .go2 i{width:12px;height:12px;border-radius:50%;background:#E5322D;border:2px solid #fff;box-sizing:border-box}
.Q .rs .lt{min-height:44px;color:var(--mut);font-size:calc(15px*var(--fs));text-align:center;width:100%;margin-top:6px}
.Q .rs .go2+.lt{margin-top:6px}
.Q .rs .go3{min-height:52px;border-radius:26px;border:1.5px solid var(--line);font-weight:700;font-size:calc(16px*var(--fs));text-align:center;width:100%;margin-top:10px;padding:6px 12px}
.Q .rs.up .ft{margin-top:-4px}
.Q .rs.xl{padding-bottom:12px}.Q .rs.xl .scr{flex:0 1 auto;min-height:0;overflow:hidden;display:flex;flex-direction:column;gap:12px}
.Q .rs.xl .scr>*{flex:none}
.Q .rs.xl .ft{border-top:1px solid var(--line);padding-top:10px;}
"""
KEY = 'app.rec_saved_note'
NOTE = dict(he='נתוני הגלישה לפי המיקום נשמרים אצלנו לצורך בקרה ושיפור השירות', en='Your ski data, based on your location, is saved with us for quality control and to improve the service',
            ru='Данные о катании на основе геопозиции сохраняются у нас для контроля качества и улучшения сервиса', ka='სრიალის მონაცემები, მდებარეობის მიხედვით, ჩვენთან ინახება ხარისხის კონტროლისა და სერვისის გაუმჯობესებისთვის')
OKK = 'app.rec_saved_ok'
OK = dict(he='אישור', en='I agree', ru='Принимаю', ka='ვეთანხმები')
PHK = 'app.rec_phone_only'
PH = dict(he='להקליט רק בטלפון', en='Record on this phone only', ru='Записать только на телефоне', ka='ჩაწერა მხოლოდ ტელეფონში')
PH2 = dict(he='להקליט בלי לשלוח נתונים', en='Record without sending data', ru='Записать без отправки данных', ka='ჩაწერა მონაცემების გაგზავნის გარეშე')
PRIV = dict(he='מדיניות הפרטיות', en='Privacy policy', ru='Политика конфиденциальности', ka='კონფიდენციალურობის პოლიტიკა')
import json, os
_s = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../i18n/strings.json'), encoding='utf8'))['strings']
X = lambda k, L: _s['app.' + k][L]
X_ = lambda k: _s[k]['he']
assert all(X('about_privacy', l) == PRIV[l] for l in PRIV)
POCK = '<rect x="8.200" y="2.500" width="7.600" height="10" rx="1.200"/><path d="M4 9h16v8c-4 5.200-12 5.200-16 0z"/>'
PIN = '<path d="M12 21.500C7.500 16.500 4 13 4 9.500a8 7.500 0 0 1 16 0c0 3.500-3.500 7-8 12z"/><circle cx="12" cy="9.500" r="2.200"/>'
PHONE = '<rect x="7" y="2.500" width="10" height="19" rx="2.400"/><path d="M10.500 5h3"/>'
IPIN = '<circle cx="12" cy="6.500" r="3.500"/><path d="M12 10v8M7.500 15.500c-6 2 0 5.500 4.500 5.500s10.500-3.500 4.500-5.500"/>'
CLK = '<circle cx="12" cy="12" r="9.500"/><path d="M12 6v6l4 2.200"/>'

def setup(g):
    svg, P, B, AW, AH, IW, IH = (g[k] for k in ('svg', 'P', 'B', 'AW', 'AH', 'IW', 'IH'))
    def sheet(p, first=True, press=False, h=0, old=False):
        L, a = p.L, p.pf == 'a'
        row = lambda ic, t, b=False: '<div class="ln"><i>%s</i><span%s>%s</span></div>' % (svg(ic, 18), ' style="font-weight: 700"' if b else '', t)
        arrow = '<path d="M4 4l15 13M4 21h16"/>' if a else '<path d="M6 6l12 12M18 8v10H8"/>'
        tile = lambda on, ic, t, s: '<button class="t%s"%s>%s<b>%s</b><span>%s</span></button>' % (' on' if on else '', ' aria-pressed="true"' if on else '', svg(ic, 22), t, s)
        top = '<h3>%s</h3>%s%s<div class="tls">%s%s</div>' % (X('rec_first_title', L), row(POCK if a else PHONE, X('rec_first_text', L)),
            row(PIN if a else IPIN, X('rec_perm_ok', L), True) if first else '', tile(True, CLK, X('rec_all', L), X('start_all_sub', L)), tile(False, arrow, X('rec_one', L), X('start_one_sub', L)))
        ft = '<div class="ft"><p class="nt">%s</p><button class="pl%s">%s</button><button class="go2"><i></i>%s</button>%s</div>' % (NOTE[L], ' dn' if press else '', PRIV[L], X('rec_first_go', L), '<button class="lt">%s</button>' % X('rec_first_later', L) if old else '<button class="go3">%s</button>' % PH[L])
        return '<div class="scrim"></div><div class="rs%s"%s><span class="gr"></span>%s%s</div>' % (' xl' if h else '', ' style="max-height: %dpx"' % h if h else '', '<div class="scr">%s</div>' % top if h else top, ft)
    def upd(p, rec=False):
        # after an update, for whoever allowed location before: nothing starts here, so no tiles and no start button
        L = p.L
        ft = '<div class="ft"><p class="nt">%s</p><button class="pl">%s</button><button class="go2">%s</button>%s</div>' % (NOTE[L], PRIV[L], OK[L], '<button class="go3">%s</button>' % PH[L] if rec else '<button class="lt">%s</button>' % X('rec_first_later', L))
        return '<div class="scrim"></div><div class="rs up"><span class="gr"></span><h3>%s</h3>%s</div>' % (X('rec_sign', L), ft)
    def phone(p, up=False, **k):
        w, h = (AW, AH) if p.pf == 'a' else (IW, IH)
        return p.wrap('<img class="hero" alt="" src="%s">' % B('hero-' + p.m) + (upd(p, up == 'rec') if up else sheet(p, **k)), w, h, hero=False)
    def col(t, s, inner, w): return '<div style="width: %dpx; flex: none"><h3>%s</h3><p class="cap" style="min-height: 72px; margin: 4px 0 12px">%s</p>%s</div>' % (w, t, s, inner)
    def scale(inner, w, h, k): return '<div style="width: %dpx; height: %dpx; overflow: hidden; border-radius: 20px" dir="ltr"><div style="transform: scale(%s); transform-origin: 0 0; width: %dpx">%s</div></div>' % (w * k, h * k, k, w, inner)
    im = lambda k, w: '<img alt="" src="%s" style="width: %dpx; display: block; border-radius: 20px">' % (B(k), w)
    def dd70():
        a, i = P('a', True), P('i'); w = 380
        c = [col('היום, אנדרואיד', 'צילום אמיתי מהאפליקציה.', im('real-and-start', w), w), col('חדש, אנדרואיד', 'השורה, הקישור, וכפתור להקלטה בלי אישור.', scale(phone(a), AW, AH, w / AW), w),
             col('היום, אייפון', 'צילום מ-15.12. השורה ״הכל נשאר בטלפון״ כבר ירדה מהקוד.', im('real-ios-start', w), w), col('חדש, אייפון', 'אותו שינוי באותו מקום. הטקסט מיושר לימין.', scale(phone(i), IW, IH, w / IW), w)]
        return '<div class="W" dir="rtl" style="width: 1760px; height: 1090px"><h2 style="margin-bottom: 14px">כרטיס ההתחלה: מה השתנה</h2><div style="display: flex; gap: 40px">%s</div></div>' % ''.join(c)
    def dd77():
        a = P('a'); w = 360; k = w / AW; ph_ = lambda **q: scale(phone(a, **q), AW, AH, k)
        c = [col('1. התקנה חדשה', 'בנגיעה הראשונה בכפתור ההקלטה. שני הכפתורים מתחילים להקליט, ורק ״מתחילים״ הוא גם אישור.', ph_(), w),
             col('2. עדכון, למי שכבר אישר מיקום', 'פעם אחת, בפתיחה הראשונה של הגרסה החדשה. לא מתחילה כאן הקלטה.', ph_(up=True), w),
             col('3. מי שלא אישר', 'הכרטיס עולה בתחילת כל הקלטה, עד שמאשרים. שני הכפתורים מתחילים להקליט.', ph_(up='rec'), w),
             col('4. אחרי האישור', 'הכרטיס לא חוזר. נגיעה בכפתור ההקלטה מתחילה מיד, כמו היום.', im('real-and-search', w), w)]
        q = '<div class="q" style="flex: 1"><h3>בלי אישור</h3><p class="cap">ההקלטה עובדת כרגיל ונשמרת רק בטלפון. שום דבר לא נשלח, והכרטיס לא עולה באמצע הקלטה.</p><p class="cap"><b>סגירת הכרטיס לפני הקלטה (החלקה או חזרה):</b> כמו ״להקליט רק בטלפון״. בכרטיס של העדכון (2) היא רק סוגרת.</p></div>'
        q += '<div class="q" style="flex: 1"><h3>אחרי אישור</h3><p class="cap">נשלחות רק הקלטות שהתחילו אחרי האישור. ימים קודמים נשארים בטלפון. הכרטיס יעלה שוב רק אם השורה או הנתונים שנשלחים ישתנו, או אחרי התקנה מחדש.</p></div>'
        return '<div class="W" dir="rtl" style="width: 1700px; height: 1250px"><h2 style="margin-bottom: 14px">מתי הכרטיס מופיע: אחרי שמאשרים הוא לא חוזר</h2><div style="display: flex; gap: 50px">%s</div><div style="display: flex; gap: 30px; margin-top: 26px">%s</div></div>' % (''.join(c), q)
    def dd78():
        k = .82; a = P('a'); w = int(AW * k)
        page = '<div style="width: %dpx; height: %dpx; background: #fff" dir="ltr"><div style="height: 40px"></div><div style="height: 74px; display: flex; align-items: center; padding: 0 16px"><span style="flex: 1; background: #EEF1F5; border-radius: 24px; padding: 12px 18px; font: 15px Roboto, sans-serif; color: #26313C; overflow: hidden; white-space: nowrap">gudauri-ski-trip.vercel.app/privacy</span></div><img alt="" src="%s" style="width: %dpx; display: block"></div>' % (AW, AH, B('priv-he'), AW)
        return '<div class="W" dir="rtl" style="width: 960px; height: 1010px"><h2 style="margin-bottom: 14px">הקישור למדיניות הפרטיות</h2><div style="display: flex; gap: 60px">%s%s</div></div>' % (
            col('נוגעים בקישור', 'ההקלטה לא מתחילה.', scale(phone(a, press=True), AW, AH, k), w), col('עמוד הפרטיות נפתח בדפדפן', 'בשפת האפליקציה, כמו מ״אודות״. חוזרים לאפליקציה והכרטיס עדיין פתוח.', scale(page, AW, AH, k), w))
    def dd79():
        nm = dict(he='עברית', en='English', ru='Русский', ka='ქართული')
        r = ''.join('<tr><td><b>%s</b></td><td dir="%s">%s</td><td dir="%s">%s</td><td>%s</td></tr>' % (nm[l], 'rtl' if l == 'he' else 'ltr', NOTE[l], 'rtl' if l == 'he' else 'ltr', PRIV[l], 'פיני אישר' if l == 'he' else 'תרגום שלנו, עוד לא נקרא בידי דובר') for l in NOTE)
        return '<div class="W" dir="rtl" style="width: 1400px; height: 480px"><h2 style="margin-bottom: 14px">הטקסטים בארבע שפות</h2><table><tr><th>שפה</th><th>השורה <span dir="ltr">(%s)</span>, חדש</th><th>הקישור <span dir="ltr">(app.about_privacy)</span>, קיים</th><th>מצב</th></tr>%s</table></div>' % (KEY, r)
    def dd84():
        nm = dict(he='עברית', en='English', ru='Русский', ka='ქართული'); T4 = [(OKK, 'חדש, כפתור האישור', OK), (PHK, 'חדש, הקלטה בלי אישור', PH)] + [('app.' + k, 'קיים, ' + d, {l: X(k, l) for l in nm}) for k, d in (('rec_sign', 'הכותרת'), ('rec_first_later', 'בכרטיס של הפתיחה'))]
        r = ''.join('<tr><td><span dir="ltr" style="font-family: monospace; font-size: 13px">%s</span><br><span class="k">%s</span></td>%s</tr>' % (k, d, ''.join('<td dir="%s">%s</td>' % ('rtl' if l == 'he' else 'ltr', v[l]) for l in nm)) for k, d, v in T4)
        return '<div class="W" dir="rtl" style="width: 1100px; height: 470px"><h2 style="margin-bottom: 14px">הכפתורים החדשים, בארבע שפות</h2><table><tr><th>מפתח</th>%s</tr>%s</table><p class="k" style="margin-top: 12px"><b>לאישור של פיני: שני הכפתורים החדשים.</b> השורה והקישור כמו ב־DD79. התרגומים עוד לא נקראו בידי דובר.</p></div>' % (''.join('<th>%s</th>' % nm[l] for l in nm), r)
    def dd86():
        a = P('a'); w = 360; k = w / AW; nm = dict(he='עברית', en='English', ru='Русский', ka='ქართული')
        r = ''.join('<tr><td><b>%s</b></td>%s</tr>' % (nm[l], ''.join('<td dir="%s">%s</td>' % ('rtl' if l == 'he' else 'ltr', v[l]) for v in (PH, PH2))) for l in nm)
        q = '<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 18px"><div class="q"><h3>למה צריך כפתור שני</h3><p class="cap">בכרטיס שאושר מי שלא רוצה לאשר לא יכול להקליט. לפי האדריכל אסור לחסום את ההקלטה עד שמאשרים.</p><p class="cap">הכפתור החדש מחליף את ״לא עכשיו״. גם סגירת הכרטיס מתחילה להקליט, רק בטלפון.</p></div><div class="q" style="border: 2px dashed #B45F06; background: #FFF8EC"><h3>לאישור של פיני: מה כתוב על הכפתור</h3><table><tr><th></th><th>א. מומלץ</th><th>ב.</th></tr>%s</table><p class="k">התרגומים עוד לא נקראו בידי דובר.</p></div></div>' % r
        return '<div class="W" dir="rtl" style="width: 1500px; height: 1060px"><h2 style="margin-bottom: 14px">הכרטיס הראשון: אפשר להקליט גם בלי לאשר</h2><div style="display: flex; gap: 50px">%s%s%s</div></div>' % (
            col('הכרטיס שאישרת', '״לא עכשיו״ סוגר בלי להקליט.', scale(phone(a, old=True), AW, AH, k), w), col('ההצעה', '״להקליט רק בטלפון״ מתחיל להקליט, ולא שולח כלום.', scale(phone(a), AW, AH, k), w), q)
    def dd85():
        chv = lambda: '<span style="color: var(--mut)">%s</span>' % svg('<path d="M15 6l-6 6 6 6"/>', 18)
        def box(cls):
            row = lambda x, s='', l=False: '<div style="display: flex; align-items: center; gap: 12px; min-height: 58px; padding: 10px 0; box-sizing: border-box%s"><span style="flex: 1; display: flex; flex-direction: column; gap: 3px"><span class="f16">%s</span>%s</span>%s</div>' % ('' if l else '; border-bottom: 1px solid var(--line)', x, '<span class="f13 mut">%s</span>' % s if s else '', chv())
            return '<div class="Q %s" dir="rtl" lang="he" style="width: 411px; padding: 16px 12px; box-sizing: border-box; border-radius: 16px"><div class="card" style="border-radius: 22px; padding: 4px 16px">%s%s%s</div></div>' % (cls, row(PRIV['he'], NOTE['he']), row(X_('about.support')), row(X('licenses_row', 'he'), X('licenses_sub', 'he'), True))
        return '<div class="W" dir="rtl" style="width: 1400px; height: 510px"><h2 style="margin-bottom: 14px">אותה שורה גם ב״אודות״ (מומלץ, לא חובה)</h2><div style="display: flex; gap: 30px; align-items: flex-start">%s%s%s</div></div>' % (
            col('היום', 'צילום אמיתי, אנדרואיד.', im('real-and-about', 411), 411), col('חדש · לילה', 'השורה המאושרת מתחת לשם הקישור. גם באייפון.', box('an'), 411), col('חדש · יום', 'נגיעה פותחת את עמוד הפרטיות, כמו היום.', box('ad'), 411))
    ph = lambda t, p, **k: (t, AW if p.pf == 'a' else IW, AH if p.pf == 'a' else IH, lambda: phone(p, **k))
    boards = {'DD70': ('כרטיס ההתחלה: מה השתנה (DD70)', 1760, 1090, dd70), 'DD77': ('מתי הכרטיס מופיע: פעם אחת (DD77)', 1700, 1250, dd77),
        'DD71': ph('אנדרואיד · יום (DD71)', P('a')), 'DD72': ph('אנדרואיד · לילה (DD72)', P('a', True)), 'DD73': ph('אייפון · יום (DD73)', P('i')), 'DD74': ph('אייפון · לילה (DD74)', P('i', True)),
        'DD75': ph('אנדרואיד · טקסט גדול 2.0 (DD75)', P('a', fs=2.0), h=AH - 34 - 34), 'DD76': ph('אייפון · טקסט גדול AX2 (DD76)', P('i', fs=1.7), h=IH - 8 - 62),
        'DD71E': ph('English (DD71E)', P('a', L='en')), 'DD71R': ph('Русский (DD71R)', P('i', L='ru')), 'DD71K': ph('ქართული (DD71K)', P('a', L='ka')),
        'DD80': ph('כרטיס העדכון · אנדרואיד (DD80)', P('a'), up=True), 'DD81': ph('כרטיס העדכון · אייפון, לילה (DD81)', P('i', True), up=True), 'DD82': ph('כרטיס העדכון · טקסט גדול 2.0 (DD82)', P('a', fs=2.0), up=True), 'DD83': ph('כרטיס העדכון · אייפון AX2 (DD83)', P('i', fs=1.7), up=True),
        'DD80E': ph('English (DD80E)', P('a', L='en'), up=True), 'DD80R': ph('Русский (DD80R)', P('i', L='ru'), up=True), 'DD80K': ph('ქართული (DD80K)', P('a', L='ka'), up=True),
        'DD78': ('הקישור למדיניות הפרטיות (DD78)', 960, 1010, dd78), 'DD79': ('הטקסטים של כרטיס ההתחלה (DD79)', 1400, 480, dd79), 'DD84': ('הכפתורים החדשים, בארבע שפות (DD84)', 1100, 470, dd84), 'DD86': ('הכרטיס הראשון: גם בלי אישור, לאישור (DD86)', 1500, 1060, dd86), 'DD87': ph('מי שלא אישר, בתחילת הקלטה · אנדרואיד (DD87)', P('a'), up='rec'), 'DD88': ph('אותו כרטיס · אייפון, לילה (DD88)', P('i', True), up='rec'), 'DD89': ph('אותו כרטיס · טקסט גדול 2.0 (DD89)', P('a', fs=2.0), up='rec'),
        'DD85': ('השורה גם ב״אודות״ (DD85)', 1400, 510, dd85)}
    rows = [('10 · כרטיס ההתחלה: השורה על הנתונים והקישור לפרטיות (25.12)', ['DD77', 'DD86', 'DD70']), ('10א · ההקלטה הראשונה', ['DD71', 'DD72', 'DD73', 'DD74', 'DD75', 'DD76', 'DD71E', 'DD71R', 'DD71K']),
        ('10ב · אחרי עדכון, למי שכבר אישר מיקום', ['DD80', 'DD81', 'DD82', 'DD83', 'DD80E', 'DD80R', 'DD80K', 'DD87', 'DD88', 'DD89']), ('', ['DD78', 'DD79', 'DD84', 'DD85'])]
    return boards, rows
