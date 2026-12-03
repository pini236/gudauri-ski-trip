#!/usr/bin/env python3
"""iPhone feedback, 3.12.2026 (ledger docs/handoff/2026-12-03-ios-feedback/LEDGER.md, rows I-1 and I-13).
I-1: the shell's sheets and floating layers close only by a drag or a tap outside; users who cannot swipe (Switch
Control, Voice Control, AssistiveTouch) are stuck. A visible close button, the same on every one of them.
I-13: the pre-season sheet opened from the top pill is three plain rows at the top of a full-height sheet. It becomes
a sheet sized to its content: the wait ring from the pill, grown, and two tiles with big numbers.
One canvas page, boards IX00 (summary and the decision) and IX1 onward, iPhone frame 393 x 852.
Usage: python3 design/redesign/tools/ix_boards.py"""
import os, json
import ip_boards as IP
from ip_boards import mountain, top_layer, at, ann, W, H, TOP_DY
import tp_boards as TP
import mtn_boards as MB
from rn_boards import ic, li, PROJ
from v56_boards import wb

PAGE = 'ixfb'
PAGE_NAME = 'אייפון: יציאה מכל גיליון, וגיליון הפתיחה (3.12)'

XCSS = """
.H .ix{position:absolute;top:8px;inset-inline-end:8px;width:44px;height:44px;border:0;background:none;padding:0;display:flex;align-items:center;justify-content:center;z-index:8}
.H .ix i{width:30px;height:30px;border-radius:15px;background:rgba(118,118,128,.14);color:var(--ink2);display:flex;align-items:center;justify-content:center}
.H .night .ix i{background:rgba(160,170,190,.22)}
.H .ixs{position:absolute;left:8px;right:8px;bottom:8px;border-radius:28px 28px 47px 47px;padding:6px 16px 28px;box-sizing:border-box;display:flex;flex-direction:column;gap:14px;z-index:5}
.H .ixs .igrab{margin-bottom:0}
.H .ixh{display:flex;align-items:center;gap:14px;padding:4px 4px 0;padding-inline-end:40px}
.H .ixh .rg{flex:none;position:relative;width:84px;height:84px}
.H .ixh .rg svg{position:absolute;inset:0}
.H .ixh .rg b{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-size:32px;font-weight:300;font-variant-numeric:tabular-nums}
.H .ixh .tx{min-width:0;display:flex;flex-direction:column;gap:3px}
.H .ixh .tx b{font-size:19px;font-weight:700;line-height:1.2}
.H .ixh .tx span{font-size:13px;color:var(--ink2);line-height:1.35}
.H .ixt{display:grid;grid-template-columns:1fr 1fr;gap:10px}
.H .ixt button{position:relative;min-height:128px;border-radius:20px;border:1px solid var(--line);background:rgba(20,30,50,.035);padding:12px 14px 13px;box-sizing:border-box;display:flex;flex-direction:column;align-items:flex-start;gap:2px;text-align:start;font-family:inherit;color:var(--ink)}
.H .night .ixt button{background:rgba(255,255,255,.06)}
.H .ixt .xi{width:30px;height:30px;border-radius:15px;display:flex;align-items:center;justify-content:center;background:rgba(107,63,212,.12);color:var(--acc);margin-bottom:8px}
.H .night .ixt .xi{background:rgba(183,156,255,.18)}
.H .ixt .xc{position:absolute;top:14px;inset-inline-end:12px;color:var(--ink2);opacity:.7}
.H [dir=ltr] .ixt .xc svg,.H[dir=ltr] .ixt .xc svg{transform:scaleX(-1)}
.H .ixt .xn{font-size:34px;font-weight:300;line-height:1;font-variant-numeric:tabular-nums}
.H .ixt .xn small{font-size:20px;font-weight:400;margin-inline-start:3px}
.H .ixt .xl{font-size:13.5px;font-weight:700;line-height:1.3;margin-top:4px}
.H .ixt .xs{font-size:12.5px;color:var(--ink2);line-height:1.3}
.H .ixt .xa{font-size:20px;font-weight:700;color:var(--acc);line-height:1.2;margin-top:2px}
.H .ixold{position:absolute;left:0;right:0;bottom:0;top:62px;border-radius:28px 28px 0 0;padding:6px 16px 34px;box-sizing:border-box;z-index:5}
.H .ixold .r{display:flex;align-items:center;gap:10px;min-height:52px}
.H .ixold .r span{flex:1;min-width:0}
.H .ixold .r b{display:block;font-size:15px;font-weight:700}
.H .ixold .r small{display:block;font-size:13px;color:var(--ink2)}
"""
MB.CSS = MB.CSS + XCSS

P_X = '<path d="M7 7l10 10M17 7 7 17"/>'
P_PLANE = '<path d="M10.500 20.500 12 15.500l-5 1.500-1-1.500 6-4V6a1.300 1.300 0 0 1 2.600 0v5.500l6 4-1 1.500-5-1.500 1.500 5-1 .500-2.300-2.500-2.300 2.500z"/>'
P_PASS = '<rect x="5" y="3.500" width="14" height="17" rx="2.500"/><path d="M9.500 3.500h5M8.500 14.500 12 9l3.500 5.500z"/>'
P_PLUS = '<path d="M12 5v14M5 12h14"/>'
P_CHV = '<path d="M15 6l-6 6 6 6"/>'

T = {'he': dict(close='סגירה', up='הרכבלים עולים ב-<bdi>20.12</bdi>', src='יום ראשון · לפי MTA, יכולה להשתנות עם השלג',
                trip='הטיול שלי', tripn='24', tripl='ימים לטיסה', trips='<bdi>11</bdi> עד <bdi>13.1</bdi> · 3 ימי סקי',
                pass_='כרטיס סקי', price='305', passl='כרטיס 3 ימים · מבוגר', passs='בקופה בכפר', when='מתי טסים?', whens='התאריכים, בלי הרשמה',
                price1='120', passl1='כרטיס יום · מבוגר'),
     'en': dict(close='Close', up='Lifts start on <bdi>20.12</bdi>', src='Sunday · per MTA, may change with snow',
                trip='My trip', tripn='24', tripl='days to the flight', trips='<bdi>11</bdi> to <bdi>13.1</bdi> · 3 ski days',
                pass_='Ski pass', price='305', passl='3-day pass · adult', passs='At the village ticket office', when='When do you fly?',
                whens='Your dates, no sign-up', price1='120', passl1='Day pass · adult')}


def xbtn(L='he', style=''):
    return '<button class="ix" aria-label="%s"%s><i>%s</i></button>' % (T[L]['close'], (' style="%s"' % style) if style else '', ic(P_X, 15, 2.4))


def ring(n='23', frac=.62):
    r, c = 37, 2 * 3.14159 * 37
    return ('<span class="rg"><svg viewBox="0 0 84 84"><circle cx="42" cy="42" r="%d" fill="none" stroke="var(--line)" stroke-width="5"/>'
            '<circle cx="42" cy="42" r="%d" fill="none" stroke="var(--acc)" stroke-width="5" stroke-linecap="round" stroke-dasharray="%.1f %.1f" transform="rotate(-90 42 42)"/></svg>'
            '<b>%s</b></span>' % (r, r, c * frac, c, n))


def tile(icon, big, label, sub, ask=None):
    if ask:
        body = '<span class="xi">%s</span><span class="xa">%s</span><span class="xs">%s</span>' % (ic(P_PLUS, 18, 2.4), ask, sub)
    else:
        body = '<span class="xi">%s</span><span class="xn">%s</span><span class="xl">%s</span><span class="xs">%s</span>' % (ic(icon, 18, 1.9), big, label, sub)
    return '<button>%s<span class="xc">%s</span></button>' % (body, ic(P_CHV, 16, 2.2))


def season_sheet(L='he', trip=True):
    """I-13, the proposal: sized to its content, floating 8 from the edges like every iPhone sheet (IP1)"""
    t = T[L]
    hero = '<div class="ixh">%s<span class="tx"><b>%s</b><span>%s</span></span></div>' % (ring(), t['up'], t['src'])
    if trip:
        a = tile(P_PLANE, t['tripn'], t['tripl'], t['trips'])
        b = tile(P_PASS, '%s<small>₾</small>' % t['price'], t['passl'], t['passs'])
    else:
        a = tile(None, None, None, t['whens'], ask=t['when'])
        b = tile(P_PASS, '%s<small>₾</small>' % t['price1'], t['passl1'], t['passs'])
    return ('<div class="ixs glass"><span class="igrab"></span>%s%s<div class="ixt">%s%s</div></div>'
            % (xbtn(L), hero, a, b))


def pre_top_en():
    av = TP.avatar().replace('left: 12px', 'right: 12px').replace('אני: חשבון והגדרות', 'Me: account and settings').replace('>נ<', '>N<')
    p = TP.pill(TP.lifts_seg('to opening', 'Lifts start <bdi>20.12</bdi>', TP.ring(inner='<b>23</b>', col='var(--acc)', frac=.62), 'ac', '23 days to opening, 20.12'),
                TP.wx('snow', '−8°', 'Snow · 20 cm'))
    return at(av + p.replace('<div class="tp glass">', '<div class="tp glass" style="left: 12px; right: 64px">'), TOP_DY)


def pre_screen(L='he', trip=True, notes=False):
    o = mountain() + (top_layer(L, TP.s_pre) if L == 'he' else pre_top_en())
    o += '<div class="dimv" style="background: rgba(40,62,110,.18)"></div>' + season_sheet(L, trip)
    if notes:
        o += ann(28, 452, 'נפתח מהגלולה: הטבעת עוברת מהגלולה לגיליון') + ann(232, 520, 'סגירה, תמיד (I-1)')
    return o


def old_screen():
    """I-13, today on iPhone (Pini's screenshot, 3.12): a full-height sheet, three plain rows at its top"""
    rows = [('פתיחה מתוכננת 20.12', 'יום ראשון · לפי MTA · מתוכננת, יכולה להשתנות עם השלג', ''),
            ('הטיול שלי', '11 עד 13.1 · 3 ימי סקי', '24 ימים לטיסה'),
            ('כרטיס סקי', 'כרטיס 3 ימים · מבוגר', '305 ₾')]
    r = ''.join('<div class="r"><span><b>%s</b><small>%s</small></span><b style="font-size: 15px; font-weight: 500">%s</b></div>' % x for x in rows)
    o = mountain() + top_layer('he', TP.s_pre) + '<div class="dimv" style="background: rgba(10,16,28,.38)"></div>'
    o += '<div class="ixold" style="background: var(--bg)"><span class="igrab"></span><div style="height: 34px"></div>%s</div>' % r
    o += ann(24, 470, 'היום: גובה מלא, שלוש שורות למעלה, השאר ריק') + ann(24, 760, 'ואין דרך לצאת בלי גרירה')
    return o


def menu_x(L='he'):
    o = IP.menu_floating(L)
    return o.replace('<div class="grab" style="width: 36px"></div>', '<div class="grab" style="width: 36px"></div>' + xbtn(L, 'top: 4px'), 1)


def card_x(L='he'):
    o = IP.run_card(L)
    return o.replace('<div class="grab" style="width: 36px; opacity: .9"></div>',
                     '<div class="grab" style="width: 36px; opacity: .9"></div>' + xbtn(L, 'top: 0'), 1)


def phones():
    return {
        'IX1.dc.html': ('גיליון לפני העונה · היום באייפון', old_screen(), 'day', 'he'),
        'IX2.dc.html': ('גיליון לפני העונה · ההצעה, ביום', pre_screen(notes=True), 'day', 'he'),
        'IX3.dc.html': ('גיליון לפני העונה · ההצעה, בלילה', pre_screen(), 'night', 'he'),
        'IX4.dc.html': ('גיליון לפני העונה · בלי טיול', pre_screen(trip=False), 'day', 'he'),
        'IX5.dc.html': ('כפתור סגירה · בתפריט', menu_x(), 'day', 'he'),
        'IX6.dc.html': ('כפתור סגירה · בכרטיס המסלול', card_x(), 'night', 'he'),
    }


def table(rows):
    return ('<table style="border-collapse: collapse; width: 100%%; font-size: 14px; line-height: 1.45">%s</table>'
            % ''.join('<tr style="border-top: 1px solid #D9DEE4"><td style="padding: 6px 10px; vertical-align: top; width: 30%%"><b>%s</b></td><td style="padding: 6px 10px; vertical-align: top">%s</td></tr>' % r for r in rows))


HX = 1060


def ix00():
    x = li('<b>ההמלצה: כפתור סגירה תמיד</b>, באותו מקום ובאותו מראה בכל גיליון ושכבה: עיגול אפור 30 עם X, ביעד מגע 44, בפינה העליונה בצד הסוף של השורה (בעברית משמאל, באנגלית מימין), כמו בגיליונות של אפל עצמה.',
           '<b>למה תמיד ולא רק כשהנגישות דלוקה:</b> פיני עצמו לא מצא את היציאה, כלומר זו לא רק בעיה של נגישות. מראה אחד גם קל לבדוק; מראה שמשתנה לפי הגדרה נשבר בלי שמישהו רואה.',
           '<b>החלופה:</b> רק כש-Switch Control, Voice Control או AssistiveTouch דלוקים. נקי יותר למי שמושך, אבל משאיר את המצב של פיני כמו שהוא.',
           '<b>הגרירה והנגיעה מחוץ לגיליון נשארות.</b> ה-X מוסיף דרך, לא מחליף. הפעולה הנסתרת לקורא המסך (escape) נבנית בנפרד.',
           '<b>מה לא משתנה:</b> עמודים עם חץ חזרה (הם בסדר), "החזקה לסיום" בהקלטה (ה-X סוגר את הגיליון, לא עוצר את ההקלטה), וחלון "היום נקטע" (חייב תשובה).')
    where = table([
        ('גיליונות', 'התפריט, הטיול, הקבוצה וגיליונות המשנה שלה, לוח הרכבלים, רכבל, לפני העונה, תחנה, השיאים, לוח השנה של הטיול'),
        ('שכבות על ההר', 'המדף ("לאן יורדים?"), כרטיס המסלול (גם הנמוך), לוחות המפה'),
        ('בלי יציאה בכלל היום', 'כרטיס סוף ירידה: X; גיליון הסיום של ההקלטה: X סוגר בלי לעצור; גיליון ההרשאה: X כמו "לא עכשיו"'),
        ('קורא המסך', '"סגירה" (<span dir="ltr">common.close</span>, קיים). כשקורא המסך פעיל, ה-X הוא הפריט האחרון בגיליון')])
    s = li('<b>מה היה:</b> גיליון בגובה מלא, שלוש שורות בשליש העליון, והשאר ריק. באנדרואיד אותן שורות, בגיליון בגובה התוכן.',
           '<b>ההצעה:</b> גיליון בגובה התוכן, צף 8 מהקצוות כמו כל גיליון באייפון. למעלה טבעת ההמתנה של הגלולה, גדולה (84), עם מספר הימים בתוכה, ולידה התאריך והמקור. מתחת שני אריחים: הטיול (ימים לטיסה) וכרטיס הסקי (המחיר), כל אחד עם מספר גדול. נגיעה באריח פותחת את המסך שלו.',
           '<b>בלי טיול:</b> אריח הטיול הוא "מתי טסים?" בצבע ההדגשה, וכרטיס הסקי ליום אחד.',
           '<b>תנועה:</b> הטבעת עוברת מהגלולה לגיליון ומתרחבת (250 מ״ש); בהפחתת תנועה פשוט מופיעה.',
           '<b>אותו דבר באנדרואיד:</b> הגיליון שם כבר בגובה התוכן; מקבל את הטבעת והאריחים, לא את הצפה.')
    texts = table([
        ('כותרת', '<span dir="ltr">app.tp_lifts_up_on</span> (קיים): "הרכבלים עולים ב-{date}"'),
        ('מתחת', 'היום בשבוע · <span dir="ltr">app.season_source</span> (קיים)'),
        ('אריח הטיול', 'המספר, ו<b>חדש:</b> <span dir="ltr">app.season_tile_flight</span> "ימים לטיסה" (צורות רבים, בלי המספר) · <span dir="ltr">app.trip_ski_line</span> (קיים)'),
        ('אריח הכרטיס', 'המחיר · <span dir="ltr">app.skipass_hero</span> (קיים) · <b>חדש:</b> <span dir="ltr">app.season_tile_buy</span> "בקופה בכפר"'),
        ('בלי טיול', '<span dir="ltr">trip.when_fly</span> (קיים) · <b>חדש:</b> <span dir="ltr">app.season_tile_when_sub</span> "התאריכים, בלי הרשמה"')])
    inner = ('<p class="sec">בדיקת האייפון 1.2.0 · 3.12.2026 · ממתין לפיני</p><h1>יציאה מכל גיליון, וגיליון לפני העונה</h1>'
             '<div class="rowx" style="align-items: stretch"><div class="card" style="flex: 1"><h2>I-1 · כפתור סגירה</h2>%s<h3 style="margin-top: 12px">איפה</h3>%s</div>'
             '<div class="card" style="flex: 1"><h2>I-13 · גיליון לפני העונה</h2>%s<h3 style="margin-top: 12px">הטקסטים</h3>%s</div></div>'
             '<div class="card"><h2>לפיני: שתי שאלות</h2>%s<p class="cap">הלוחות: IX1 היום, IX2 עד IX4 ההצעה (יום, לילה, בלי טיול; באנגלית נבדק ומתהפך נכון), IX5 ו-IX6 כפתור הסגירה בתפריט ובכרטיס המסלול. '
             'ביושר: צויר בכלי העיצוב, לא נבדק באייפון. המקור: <span dir="ltr">docs/handoff/2026-12-03-ios-feedback/LEDGER.md</span>, שורות I-1 ו-I-13.</p></div>'
             % (x, where, s, texts, ''.join('<p class="q"><span class="qn">%d</span><span>%s</span></p>' % (i + 1, q) for i, q in enumerate([
                 '<b>כפתור סגירה בכל גיליון ושכבה, תמיד?</b> (כן; החלופה: רק כשאמצעי נגישות דלוק)',
                 '<b>גיליון לפני העונה בגובה התוכן, עם הטבעת ושני אריחים?</b> (כן)']))))
    wb('IX00-Exits.dc.html', 'יציאה מכל גיליון, וגיליון לפני העונה', 1280, HX, inner)


def main():
    for fn, (title, body, fx, lang) in phones().items():
        IP.phone(fn, title, body, night=fx == 'night', lang=lang, fixed=fx)
    ix00()
    p = os.path.join(PROJ, 'canvas.json'); j = json.load(open(p, encoding='utf8'))
    for fn in [f for f in j['boards'] if f.startswith('IX')]:
        j['boards'].pop(fn)
    j['order'] = [f for f in j['order'] if not f.startswith('IX')]
    j['boards']['IX00-Exits.dc.html'] = dict(x=0, y=0, w=1280, h=HX, title='יציאה מכל גיליון, וגיליון לפני העונה (IX00)', page=PAGE)
    j['order'].append('IX00-Exits.dc.html')
    y = HX + 160
    for i, (fn, (title, *_)) in enumerate(phones().items()):
        x = (i % 4) * (W + 80); yy = y + (i // 4) * (H + 140)
        j['boards'][fn] = dict(x=x, y=yy, w=W, h=H, title='%s (%s)' % (title, fn.split('.')[0]), page=PAGE)
        j['order'].append(fn)
    if not any(pg['id'] == PAGE for pg in j['pages']):
        j['pages'].insert(0, dict(id=PAGE, name=PAGE_NAME))
    j['launch'] = dict(view='canvas', page=PAGE)
    open(p, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')
    print('ok')


if __name__ == '__main__':
    main()
