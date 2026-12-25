"""The mountain picture on the iPhone day screen, boards DD98 to DD105 of the canvas page `days`. Design only, not approved.
Loaded by dd_boards.py. The picture is the shipped `DayMapCard` (4:5, radius 16) with `FlewPin`; the button is Android's `app.day_minute`.
Pictures: dd_mtn_windows.py. No new text."""
CSS = """
.Q .mp{position:relative;border-radius:16px;overflow:hidden;width:100%;height:462px;direction:ltr;background:#E4EAF1;margin-bottom:12px}
.Q.in .mp{background:#0E1A2C}.Q .mp>img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}
.Q .mp .pl{position:absolute;right:12px;bottom:12px;min-height:44px;border-radius:22px;padding:0 18px;background:#7C4FE0;color:#fff;font-weight:700;display:flex;align-items:center;gap:8px}
.Q .mp .fl{position:absolute;transform:translate(-50%,-100%);display:flex;flex-direction:column;align-items:center;margin-top:5.5px}
.Q .mp .fl b{background:#0E2233;color:#fff;border-radius:14px;padding:3px 10px;font-size:12px;white-space:nowrap}
.Q .mp .fl i{width:1.5px;height:8px;background:#0E2233}.Q .mp .fl u{width:11px;height:11px;border-radius:50%;background:#fff;border:2.2px solid #E0246E;box-sizing:border-box}
.Q .mp .sp{position:absolute;left:50%;top:50%;margin:-14px;width:28px;height:28px;color:#6C7A8C}
.Q .kb{display:block;margin:-2px 0 10px}
"""
PINS = {'all': (223, 49, 69), 'first': (242, 226, 68)}
TOP = {'he': 'מהירות מרבית · %d קמ״ש', 'en': 'Top speed · %d km/h', 'ru': 'Макс. скорость · %d км/ч'}
KOBI = {'he': 'ועוד ירידה בצד של Kobi', 'en': 'One more run on the Kobi side', 'ru': 'Ещё один спуск на стороне Kobi'}
def setup(g):
    Day, T, B, IW, IH, chart, rows, n0, hole, bchev, tl, OFFC = (g[k] for k in ('Day', 'T', 'B', 'IW', 'IH', 'chart', 'rows', 'n0', 'hole', 'bchev', 'tl', 'OFFC'))
    def pic(p, k='all', pin=True, play=True, wait=False):
        d = 'rtl' if p.L == 'he' else 'ltr'; o = ''
        if wait: return '<div class="mp"><svg class="sp" viewBox="0 0 28 28" stroke="currentColor" stroke-width="2.6" stroke-linecap="round">%s</svg></div>' % ''.join('<path d="M14 3v6" transform="rotate(%d 14 14)" opacity="%.2f"/>' % (a * 45, 1 - a * .1) for a in range(8))
        if pin and k in PINS: x, y, v = PINS[k]; o += '<div class="fl" style="left: %dpx; top: %dpx"><b dir="%s">%s</b><i></i><u></u></div>' % (x, y, d, TOP[p.L] % v)
        if play: o += '<button class="pl f16" dir="%s"><svg width="12" height="12" viewBox="0 0 12 12" aria-hidden="true"><path d="M1 0l11 6-11 6z" fill="#fff"/></svg>%s</button>' % (d, T('minute', p.L))
        return '<div class="mp"><img alt="" src="%s">%s</div>' % (B('mtn-%s-%s' % (k, p.m)), o)
    kobi = lambda p: '<span class="kb f13 mut">%s</span>' % KOBI[p.L]
    def page(p, w, h, k='all', one=True, to=1700, kb=True):
        L = p.L; fn = p.fn([(12, T('desc', L)), ('31.3', T('kmski', L)), ('5545', T('down', L)), ('3.5' if one else '2.9', T('hours', L))])
        wh = p.where()
        if one: wh = wh.replace('flex: 20;', 'flex: 55;').replace('· 20<', '· 55<')
        b = pic(p, k) + (kobi(p) if kb else '') + fn + chart(w - 32, 176, p.night, L=L, one=one) + p.legend() + wh + rows(0, to, L, p.night)
        return p.pg(w, h, b)
    def big(p, w, h):
        s = page(p, w, h)
        # the shipped bar at the large sizes: the share is its sign, and the title is not scaled
        s = s.replace('<b class="f15">%s · 11.1.2027</b>' % T('ridge', p.L), '<b style="font-size: 15px">%s · 11.1.2027</b>' % T('ridge', p.L))
        return s.replace('font-weight: 700" class="f15">%s</button></div>' % T('share', p.L), 'font-weight: 700" aria-label="%s"><svg width="20" height="22" viewBox="0 0 20 22" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M10 14V2M6 5.500 10 1.500l4 4M6 9H3v11h14V9h-3"/></svg></button></div>' % T('share', p.L))
    def onlyhole(p):
        L = p.L; b = pic(p, 'bare', play=False) + p.fn([(1, 'ירידה'), (410, T('down', L)), ('0.7', T('hours', L))]) + hole('11:52', 9, 410, L)
        return p.pg(IW, IH, b).replace('11.1.2027', '13.1.2027').replace('<button style="height: 44px; border-radius: 22px', '<button style="visibility: hidden; height: 44px; border-radius: 22px')
    def states():
        p = Day('i')
        box = lambda x: '<div class="Q id" dir="rtl" lang="he" style="width: 370px; background: none; overflow: visible">%s</div>' % x
        c = [('נטען', 'התמונה שומרת על המקום שלה, והמספרים והגרף מוצגים מיד. שום דבר לא קופץ.', pic(p, wait=True)),
             ('הקלטה שנקטעה', 'רואים את מה שהוקלט, ואת הסרט של מה שהוקלט.', pic(p, 'first')),
             ('שתי הקלטות, אחת עוד בעיבוד', 'רק הקווים של מה שכבר עובד. ״היום בדקה״ מופיע כשהכול מוכן, כמו ב-DD65.', pic(p, 'first', play=False)),
             ('ירידה אחת מתוך כמה בלי קליטה', 'אין לה קו על ההר, כי לא ידוע איפה היא עברה. בציר הזמן היא מנוקדת, כמו ב-DD63.', pic(p, 'first') + hole('11:12', 9, 410, 'he')),
             ('הסרט לא זמין בטלפון', 'התמונה בלי הכפתור.', pic(p, 'all', play=False)),
             ('אין ירידות בכלל', 'מסך היום לא נפתח. נשאר המסך הקיים (DD22).', '<div dir="ltr" style="width: 214px; height: 462px; margin: 0 auto; border-radius: 12px; overflow: hidden"><div style="transform: scale(.529); transform-origin: 0 0; width: 402px; height: 462px" dir="rtl">%s</div></div>' % g['P']('i').end(IW, IH, False, when=g['WH']))]
        return '<div class="W" dir="rtl" style="width: 1310px; height: 1390px"><h2 style="margin-bottom: 14px">התמונה בכל המצבים</h2><div style="display: flex; flex-wrap: wrap; gap: 26px 40px">%s</div></div>' % ''.join(
            '<div style="width: 370px; flex: none"><h3>%s</h3><p class="cap" style="min-height: 48px; margin: 4px 0 10px">%s</p>%s</div>' % (a, b, box(x) if i < 5 else x) for i, (a, b, x) in enumerate(c))
    def rules():
        r = [('איפה', 'ראשונה במסך, מעל המספרים. כמו באנדרואיד: קודם רואים איפה גלשתם, ואחר כך כמה ומתי. במסך אחד נכנסים ההר, המספרים והגרף.'),
             ('לחיצה על התמונה', 'פותחת את הסרט, ״היום בדקה״. כל התמונה לחיצה, לא רק הכפתור.'),
             ('גרירה והגדלה', 'אין. גרירה על התמונה גוללת את העמוד.'),
             ('גלילה', 'התמונה נגללת למעלה עם העמוד. הגרף הקטן נצמד למעלה, כמו היום.'),
             ('ציר הזמן', 'לא מזיז את התמונה, והתמונה לא מזיזה אותו.'),
             ('שתי הקלטות ביום', 'תמונה אחת עם כל הירידות, בלי קו בין ההקלטות, וסימון אחד של המהירות המרבית של היום.'),
             ('צד Kobi', 'התמונה מראה את הצד של גודאורי. ירידות בצד השני נספרות בשורה מתחתיה.')]
        return '<div class="W" dir="rtl" style="width: 900px; height: 430px"><h2 style="margin-bottom: 14px">איך זה מתנהג</h2><table>%s</table></div>' % ''.join('<tr><td style="width: 170px"><b>%s</b></td><td>%s</td></tr>' % x for x in r)
    D = Day
    b = {'DD98': ('ההר בראש מסך היום · אייפון (DD98)', IW, 1300, lambda: page(D('i'), IW, 1300)),
         'DD99': ('לילה (DD99)', IW, IH, lambda: page(D('i', True), IW, IH)),
         'DD100': ('יום עם שתי הקלטות (DD100)', IW, IH, lambda: page(D('i'), IW, IH, one=False)),
         'DD101': ('יום שכל הירידות בו בלי קליטה (DD101)', IW, IH, lambda: onlyhole(D('i'))),
         'DD102': ('English (DD102)', IW, IH, lambda: page(D('i', L='en'), IW, IH)),
         'DD103': ('טקסט גדול 2.0 (DD103)', IW, 1300, lambda: big(D('i', fs=2.0), IW, 1300)),
         'DD104': ('התמונה בכל המצבים (DD104)', 1310, 1390, states), 'DD105': ('איך זה מתנהג (DD105)', 900, 430, rules)}
    return b, [('12 · אייפון: ההר במסך היום (מחכה לאישור)', ['DD98', 'DD99', 'DD100', 'DD101', 'DD102', 'DD103']), ('', ['DD104', 'DD105'])]
