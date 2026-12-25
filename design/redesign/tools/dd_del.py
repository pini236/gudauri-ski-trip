"""iPhone "delete everything" at the end of the days list, boards DD90 to DD97 of the canvas page `days`. Design only, not approved.
Loaded by dd_boards.py. The line is the shipped iPhone delete line (`DeleteOne` in DayRec/DayOfDate.swift: centred, red; armed white on
red, radius 16) in the place Android has it (redesign/DayList.kt). No new text: `app.days_delete_all`, `app.days_delete_all_sure`."""
CSS = """
.Q .dall{width:100%;min-height:48px;padding:12px 14px;border-radius:16px;color:var(--red);font-weight:700;text-align:center;line-height:1.35;margin-top:6px}
.Q .dall.arm{background:#D1342B;color:#fff}
"""
def setup(g):
    P, T, IW, IH, D = (g[k] for k in ('P', 'T', 'IW', 'IH', 'A2'))
    line = lambda L, arm=False: '<button class="dall f15%s">%s</button>' % (' arm' if arm else '', T('days_delete_all_sure' if arm else 'delall', L))
    def lst(p, h, arm=False, days=D, trip=True, other=4):
        s = p.lst(days, IW, h, other, trip=trip)
        assert s.endswith('</div></div>'); return s[:-12] + line(p.L, arm) + '</div></div>'
    def tail(p, end, w=370):
        return '<div class="Q %s%s" lang="%s" dir="%s" style="width: %dpx; background: %s; border-radius: 18px; padding: 16px; box-sizing: border-box; display: flex; flex-direction: column; gap: 12px; --fs: %s">%s%s%s</div>' % (
            p.pf, 'n' if p.night else 'd', p.L, 'rtl' if p.L == 'he' else 'ltr', w, '#0B1424' if p.night else '#EDF2F6', p.fs, p.entry(4), p.sample(), end)
    col = lambda t, s, x: '<div style="width: 370px; flex: none"><h3>%s</h3><p class="cap" style="min-height: 72px; margin: 4px 0 12px">%s</p>%s</div>' % (t, s, x)
    def dd94():
        p = P('i'); L = 'he'
        c = [('רגיל', 'השורה האחרונה ברשימה, מתחת ליום לדוגמה. אותו מקום כמו באנדרואיד (DD1).', tail(p, line(L))),
             ('אחרי לחיצה אחת', 'עוד לא נמחק כלום. לחיצה שנייה מוחקת. בלי לחיצה שנייה, השורה חוזרת למצב הרגיל אחרי 6 שניות.', tail(p, line(L, True))),
             ('בזמן הקלטה', 'אין שורה, כדי שלא תימחק הקלטה שעוד נמשכת. היא חוזרת כשההקלטה נעצרת.', tail(p, ''))]
        return '<div class="W" dir="rtl" style="width: 1310px; height: 540px"><h2 style="margin-bottom: 14px">סוף הרשימה, בשלושה מצבים</h2><div style="display: flex; gap: 40px">%s</div></div>' % ''.join(col(*x) for x in c)
    def dd95():
        c = [(n, '', tail(P('i', L=L), line(L)) + '<div style="height: 14px"></div>' + tail(P('i', L=L), line(L, True))) for n, L in (('English', 'en'), ('Русский', 'ru'), ('ქართული', 'ka'))]
        return '<div class="W" dir="ltr" style="width: 1310px; height: 760px"><div style="display: flex; gap: 40px">%s</div></div>' % ''.join('<div style="width: 370px; flex: none"><h3 style="margin-bottom: 12px">%s</h3>%s</div>' % (a, c_) for a, _, c_ in c)
    def dd97():
        r = [('נמחק', 'כל ההקלטות בטלפון, גם אלה שב״הקלטות אחרות״'), ('נמחק', 'הסיפור ששמור לכל הקלטה'), ('נמחק', 'השיאים וסיכום הטיול'), ('נמחק', 'סרטון השיתוף האחרון ששמור באפליקציה'),
             ('נמחק', 'סיכומי ההקלטות ששמורים אצלנו. בלי אינטרנט: מהטלפון מיד, ואצלנו כשהחיבור חוזר'),
             ('נשאר', 'היום לדוגמה'), ('נשאר', 'תמונות וסרטונים שכבר נשמרו בגלריה או נשלחו'), ('נשאר', 'החשבון, הקבוצות והטיסה')]
        t = ''.join('<tr><td style="width: 90px"><b style="color: %s">%s</b></td><td>%s</td></tr>' % ('#D1342B' if a == 'נמחק' else '#0E7A4B', a, b) for a, b in r)
        return '<div class="W" dir="rtl" style="width: 900px; height: 520px"><h2 style="margin-bottom: 14px">מה נמחק ומה נשאר</h2><table>%s</table><p class="k" style="margin-top: 14px">אחרי המחיקה אי אפשר לשחזר.</p></div>' % t
    b = {'DD90': ('הרשימה, עם ״מחיקת הכל״ בסוף · אייפון (DD90)', IW, 1200, lambda: lst(P('i'), 1200)),
         'DD91': ('אחרי לחיצה אחת (DD91)', IW, IH, lambda: lst(P('i'), IH, True, D[1:], False)),
         'DD92': ('אחרי המחיקה: רשימה ריקה (DD92)', IW, IH, lambda: P('i').empty(IW, IH)),
         'DD93': ('אחרי לחיצה אחת · לילה (DD93)', IW, IH, lambda: lst(P('i', True), IH, True, D[1:], False)),
         'DD96': ('טקסט גדול 2.0, רוסית (DD96)', IW, IH, lambda: lst(P('i', L='ru', fs=2.0), IH, True, [], False)),
         'DD94': ('סוף הרשימה, בשלושה מצבים (DD94)', 1310, 540, dd94), 'DD97': ('מה נמחק ומה נשאר (DD97)', 900, 520, dd97),
         'DD95': ('English · Русский · ქართული (DD95)', 1310, 760, dd95)}
    return b, [('11 · אייפון: ״מחיקת הכל״ בסוף הרשימה (מחכה לאישור)', ['DD90', 'DD91', 'DD92', 'DD93', 'DD96']), ('', ['DD94', 'DD97']), ('', ['DD95'])]
