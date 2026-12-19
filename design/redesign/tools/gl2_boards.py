#!/usr/bin/env python3
"""Group live location, the consent card, round 2 (17.12.2026; design only, nothing is built).
Brief: docs/handoff/2026-12-17-group-location-card-2/BRIEF.md (Pini on Android 0.1.1480: the card is not explained
enough, four groups gave four cards in a row). Architect verdict 17.12.2026 in docs/ARCHITECTURE.md (decision table,
"one consent card for several groups"). Canvas page `grp`, new boards GL20 to GL36 above the round 1 boards.
Handoff: design/handoff/2026-12-15-group-location/README.md, section "Round 2".

Built from the shipped card (redesign/LivePeople.kt LiveShareCard, PSheet, AccButton, SecondaryButton (LiveSheets.kt),
PBox, Av, Small, Title; SheetInk tokens) and Pini's screenshot of it (pini-android-card-17-12.jpg in the brief folder).
The rows reuse PBox and the member circles Av; nothing new is invented in the chrome. People, groups and dates are MOCK.

Usage:
  python3 design/redesign/tools/gl2_boards.py boards <live canvas.json>     # writes GL20..GL36 and the grp page
  python3 design/redesign/tools/gl2_boards.py preview <dir> <live canvas.json>
"""
import os, sys, json, re, io, contextlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
with contextlib.redirect_stdout(io.StringIO()):
    import gl_boards as G
S, MB, PB, ROOT, OUT = G.S, G.MB, G.PB, G.ROOT, G.OUT
PAGE = G.PAGE
PAGE_NAME = 'מיקום חי בקבוצה · כרטיס ההסכמה, סבב 2 (17.12)'
g, av, mtn, B = G.g, G.av, G.mtn, G.B
IMG2 = {'pini': '', 'cmp2': ''}          # asset ids filled after upload (see ASSETS below)
ASSETS = os.path.join(ROOT, 'design/redesign/assets/gl2')

# extra icons (ui/Icons.kt shapes, 24 box, stroke)
G.I['check'] = '<path d="M4 12.500l5 5L20 6.500"/>'
G.I['eye'] = '<path d="M2 12s3.600-7 10-7 10 7 10 7-3.600 7-10 7S2 12 2 12z"/><path d="%s"/>' % G.circ(12, 12, 3)

# ------------------------------------------------------------------ mock people and groups (MOCK)
COL = G.COL
PPL = {  # key: he, en, letter he, colour
    'noa': ('נועה', 'Noa', 'נ', COL[0]), 'itai': ('איתי', 'Itai', 'א', COL[5]), 'dana': ('דנה', 'Dana', 'ד', COL[6]),
    'omer': ('עומר', 'Omer', 'ע', COL[3]), 'tamar': ('תמר', 'Tamar', 'ת', COL[1]), 'yoav': ('יואב', 'Yoav', 'י', COL[4]),
    'mika': ('מיכל', 'Michal', 'מ', COL[2]), 'ran': ('רן', 'Ran', 'ר', COL[3]), 'shir': ('שירה', 'Shira', 'ש', COL[0]),
    'eli': ('אלי', 'Eli', 'א', COL[1]), 'gal': ('גל', 'Gal', 'ג', COL[4]), 'hila': ('הילה', 'Hila', 'ה', COL[5]),
    'ben': ('בן', 'Ben', 'ב', COL[6]), 'lior': ('ליאור', 'Lior', 'ל', COL[2]),
}
ME = ('שגיא', 'Sagi', 'ש', COL[2])
GROUPS = {  # key: he, en, ru, ka, members (not me), total members incl. me
    'g27': ('גודאורי 2027', 'Gudauri 2027', 'Гудаури 2027', 'გუდაური 2027', ['noa', 'itai', 'dana', 'omer', 'tamar'], 6),
    'fam': ('סקי עם המשפחה', 'Family ski', 'Лыжи с семьёй', 'ოჯახური სათხილამურო', ['mika', 'yoav', 'shir'], 4),
    'work': ('החבר׳ה מהעבודה', 'Work crew', 'Коллеги', 'სამსახურის მეგობრები', ['ran', 'eli', 'gal', 'hila', 'ben', 'lior', 'noa', 'omer'], 9),
    'kobi': ('מדריכים 2027', 'Instructors 2027', 'Инструкторы 2027', 'ინსტრუქტორები 2027', ['itai', 'tamar'], 3),
    'big': ('גודאורי 2027', 'Gudauri 2027', 'Гудаури 2027', 'გუდაური 2027',
            ['noa', 'itai', 'dana', 'omer', 'tamar', 'yoav', 'mika', 'ran', 'shir', 'eli', 'gal', 'hila', 'ben', 'lior'] + ['noa'] * 8, 23),
    'solo': ('הדירה ברחוב 5', 'The flat', 'Квартира', 'ბინა', [], 1),
}

# ------------------------------------------------------------------ the text (he, en, ru, ka); keys app.loc_*
TX = {
    'title': ('לשתף מיקום עם הקבוצה?', 'Share your location with the group?', 'Показывать группе вашу геопозицию?', 'გავუზიაროთ მდებარეობა ჯგუფს?'),
    'title_n': ('לשתף מיקום עם הקבוצות?', 'Share your location with your groups?', 'Показывать вашу геопозицию группам?', 'გავუზიაროთ მდებარეობა თქვენს ჯგუფებს?'),
    'see': ('חברי הקבוצה שמשתפים גם הם יראו אותך במפה, עם השם שלך.', 'Group members who share too will see you on the map, with your name.',
            'Участники группы, которые тоже делятся, увидят вас на карте с именем.', 'ჯგუფის წევრები, ვინც ასევე აზიარებს, რუკაზე დაგინახავენ სახელით.'),
    'see_n': ('חברי הקבוצות שמשתפים גם הם יראו אותך במפה, עם השם שלך.', 'Members of these groups who share too will see you on the map, with your name.',
              'Участники групп, которые тоже делятся, увидят вас на карте с именем.', 'ჯგუფების წევრები, ვინც ასევე აზიარებს, რუკაზე დაგინახავენ სახელით.'),
    'open': ('רק כשהאפליקציה פתוחה, ורק בגודאורי.', 'Only while the app is open, and only in Gudauri.', 'Только пока приложение открыто и только в Гудаури.', 'მხოლოდ როცა აპი ღიაა და მხოლოდ გუდაურში.'),
    'end': ('עד {date}, יום אחרי הטיול. אחר כך זה נסגר לבד.', 'Until {date}, the day after the trip. Then it turns off by itself.',
            'До {date}, дня после поездки. Потом выключится само.', '{date}-მდე, მოგზაურობის მეორე დღემდე. შემდეგ თავად გამოირთვება.'),
    'end_each': ('עד יום אחרי הטיול של כל קבוצה. אחר כך זה נסגר לבד.', 'Until the day after each group\'s trip. Then it turns off by itself.',
                 'До дня после поездки каждой группы. Потом выключится само.', 'თითოეული ჯგუფის მოგზაურობის მეორე დღემდე. შემდეგ თავად გამოირთვება.'),
    'stop': ('אפשר לעצור את שיתוף המיקום בכל רגע, בלחיצה על הפס במפה.', 'You can pause location sharing any time: tap the bar on the map.',
             'Показ геопозиции можно остановить в любой момент: нажмите на полоску на карте.', 'მდებარეობის გაზიარება ნებისმიერ დროს შეჩერდება: შეეხეთ ზოლს რუკაზე.'),
    'groups': ('הקבוצות שלך', 'Your groups', 'Ваши группы', 'თქვენი ჯგუფები'),
    'alone': ('עוד אין חברים בקבוצה', 'No one else in the group yet', 'В группе пока никого нет', 'ჯგუფში ჯერ სხვა არავინაა'),
    'join': ('לשתף מיקום', 'Share location', 'Показывать геопозицию', 'მდებარეობის გაზიარება'),
    'join_n': ('לשתף מיקום עם {n} קבוצות', 'Share location with {n} groups', 'Показывать геопозицию {n} группам', 'მდებარეობის გაზიარება {n} ჯგუფთან'),
    'join_1': ('לשתף מיקום עם קבוצה אחת', 'Share location with 1 group', 'Показывать геопозицию 1 группе', 'მდებარეობის გაზიარება 1 ჯგუფთან'),
    'not_now': ('לא עכשיו', 'Not now', 'Не сейчас', 'ახლა არა'),
    'more': ('{name} ועוד {n}', '{name} and {n} more', '{name} и ещё {n}', '{name} და კიდევ {n}'),
    'saved': ('משותף', 'Shared', 'Видна', 'ზიარდება'),
    'failed': ('לא נשמר', 'Not saved', 'Не сохранено', 'ვერ შეინახა'),
    'retry': ('לנסות שוב', 'Try again', 'Повторить', 'ხელახლა ცდა'),
    'done': ('סגירה', 'Close', 'Закрыть', 'დახურვა'),
    'also_1': ('המיקום שלך כבר משותף עם קבוצה אחת אחרת', 'Your location is already shared with 1 other group', 'Ваша геопозиция уже видна ещё 1 группе', 'თქვენი მდებარეობა უკვე ზიარდება კიდევ 1 ჯგუფთან'),
    'also_n': ('המיקום שלך כבר משותף עם {n} קבוצות אחרות', 'Your location is already shared with {n} other groups', 'Ваша геопозиция уже видна ещё {n} группам', 'თქვენი მდებარეობა უკვე ზიარდება კიდევ {n} ჯგუფთან'),
    'sheet_title': ('שיתוף מיקום', 'Location sharing', 'Показ геопозиции', 'მდებარეობის გაზიარება'),
    'sheet_sub': ('המיקום שלך משותף עם {n} מתוך {m} קבוצות', 'Your location is shared with {n} of {m} groups', 'Ваша геопозиция видна {n} из {m} групп', 'თქვენი მდებარეობა ზიარდება {n} ჯგუფთან {m}-დან'),
    'not_shared': ('לא משותף', 'Not shared', 'Не видна', 'არ ზიარდება'),
    'paused': ('שיתוף המיקום נעצר', 'Location sharing paused', 'Показ геопозиции на паузе', 'მდებარეობის გაზიარება შეჩერებულია'),
    'until': ('עד {date}', 'Until {date}', 'До {date}', '{date}-მდე'),
    'pause_all': ('עצירה בכל הקבוצות', 'Pause in all groups', 'Пауза во всех группах', 'პაუზა ყველა ჯგუფში'),
    'change': ('שינוי', 'Change', 'Изменить', 'შეცვლა'),
}
LI = {'he': 0, 'en': 1, 'ru': 2, 'ka': 3}
DATE = {'he': '16 בינו׳', 'en': '16 Jan', 'ru': '16 янв.', 'ka': '16 იან.'}
def t(k, L='he', **kw):
    s = TX[k][LI[L]]
    for a, b in kw.items(): s = s.replace('{%s}' % a, str(b))
    return s
def pname(k, L): return PPL[k][0] if L == 'he' else PPL[k][1]
def gname(k, L): return GROUPS[k][LI[L]]

CSS = """
/* round 2 of the card: the explanation lines, the mini picture, the group rows (PBox), the two equal buttons */
.H .yexp{display:flex;flex-direction:column;gap:9px;flex:none;margin-top:12px}
.H .yexp div{display:flex;align-items:flex-start;gap:10px;font-size:14.5px;line-height:1.4;color:var(--ink)}
.H .yexp i{width:22px;height:20px;display:flex;align-items:center;justify-content:center;color:var(--ink2);flex:none;font-style:normal;margin-top:1px}
.H .ypic{position:relative;height:84px;border-radius:18px;overflow:hidden;flex:none;margin-top:12px;border:1px solid var(--line)}
.H .ypic svg{position:absolute;inset:0}
.H .ypic .zav{position:absolute;left:50%;top:22px;transform:translate(-50%,0);width:32px;height:32px;font-size:14px;border:2px solid #fff;box-shadow:0 1px 4px rgba(8,18,36,.35)}
.H .ypic .ynm{position:absolute;left:50%;top:57px;transform:translate(-50%,0);font-size:12px;font-weight:700;color:#0E2233;background:rgba(255,255,255,.82);border-radius:8px;padding:0 6px;line-height:17px}
.H .night .ypic .ynm{color:#EAF1F8;background:rgba(6,11,22,.72)}
.H .yhd{font-size:12.5px;font-weight:700;color:var(--ink2);margin:14px 2px 6px;flex:none}
.H .ybox{border:1px solid var(--line);border-radius:22px;padding:0 14px;flex:none;background:var(--surf)}
.H .yrow{display:flex;align-items:center;gap:10px;min-height:64px;border-bottom:1px solid var(--line);box-sizing:border-box;padding:8px 0}
.H .yrow:last-child{border-bottom:0}
.H .yrow .yc{flex:1;min-width:0;display:flex;flex-direction:column;gap:5px}
.H .yrow .yc b{font-size:15.5px;font-weight:700;line-height:1.25;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .yrow .yl{display:flex;align-items:center;gap:8px;min-width:0}
.H .yrow .yl span{font-size:12.5px;color:var(--ink2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .yfa{display:flex;flex:none}.H .yfa .zav{width:24px;height:24px;font-size:10.5px;border:2px solid var(--surf)}.H .yfa .zav+.zav{margin-inline-start:-7px}
.H .yfa .ycnt{background:var(--line);color:var(--ink);font-size:10px}
.H .yrow.yout .yc b,.H .yrow.yout .yfa{opacity:.42}
.H .ypl{height:36px;min-width:44px;border-radius:18px;border:1px solid var(--line);padding:0 13px;font-size:13.5px;font-weight:500;color:var(--ink);display:flex;align-items:center;flex:none;white-space:nowrap}
.H .ypl.yacc{color:var(--acc);font-weight:700}
.H .ychk{width:26px;height:26px;border-radius:50%;border:2px solid var(--ink2);box-sizing:border-box;flex:none;display:flex;align-items:center;justify-content:center}
.H .ychk.zon{background:var(--acc);border-color:var(--acc);color:var(--onacc)}
.H .yok{color:var(--good);display:flex;align-items:center;gap:4px;font-size:12.5px;font-weight:700}
.H .ybad{color:var(--red);display:flex;align-items:center;gap:4px;font-size:12.5px;font-weight:700}
.H .ybtns{display:flex;flex-direction:column;gap:10px;margin-top:16px;flex:none}
.H .ybtns .zsec{height:52px;border-radius:26px;font-weight:500}
.H .zacc.yoff{opacity:.45}
.H .yalso{display:flex;align-items:center;gap:8px;min-height:36px;border-radius:12px;background:var(--line);padding:6px 12px;font-size:13px;margin-top:10px;flex:none;color:var(--ink)}
.H .ysw{display:flex;align-items:center;gap:10px;min-height:64px;border-bottom:1px solid var(--line);padding:8px 0;box-sizing:border-box}
.H .ysw:last-child{border-bottom:0}
.H .ysw .yc{flex:1;min-width:0;display:flex;flex-direction:column;gap:2px}
.H .ysw .yc b{font-size:15.5px;font-weight:500}.H .ysw .yc span{font-size:12.5px;color:var(--ink2)}
.H .yfade{position:absolute;left:0;right:0;bottom:0;height:46px;background:linear-gradient(to bottom,transparent,var(--surf));pointer-events:none}
.H .ybar{position:absolute;inset-inline-end:4px;width:4px;border-radius:2px;background:var(--ink2);opacity:.45}
/* the Material switch of SwitchRow */
.H .ytg{width:52px;height:32px;border-radius:16px;background:var(--line);position:relative;flex:none}
.H .ytg::after{content:'';position:absolute;top:4px;inset-inline-start:4px;width:24px;height:24px;border-radius:50%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.3)}
.H .ytg.zon{background:var(--acc)}.H .ytg.zon::after{inset-inline-start:24px}
/* large text (font scale 1.5) */
.H .yax .ztt{font-size:31px}.H .yax .yexp div{font-size:21.5px}.H .yax .yrow .yc b{font-size:23px}.H .yax .yrow .yl span{font-size:18.5px}
.H .yax .zacc{font-size:24px;height:70px;border-radius:35px}.H .yax .ybtns .zsec{font-size:22.5px;height:70px;border-radius:35px}.H .yax .yhd{font-size:18.5px}
.H .yax .ypl{font-size:20px;height:48px;border-radius:24px}
.H .yax .yrow .yl{flex-wrap:wrap}.H .yax .yrow .yl span{white-space:normal}
"""
MB.CSS = MB.CSS + CSS


# ------------------------------------------------------------------ parts
def pav(k, L='he', size=None):
    st = ('width: %dpx; height: %dpx; font-size: %.0fpx; ' % (size, size, size * .42)) if size else ''
    letter = PPL[k][2] if L == 'he' else PPL[k][1][0]
    return '<span class="zav" style="%sbackground: %s" aria-hidden="true">%s</span>' % (st, PPL[k][3], letter)


def faces(gk, L='he', cap=5):
    m = GROUPS[gk][4]
    f = ''.join(pav(k, L) for k in m[:cap])
    if len(m) > cap: f += '<span class="zav ycnt" aria-hidden="true">+%d</span>' % (len(m) - cap)
    return '<span class="yfa">%s</span>' % f


def names_line(gk, L='he', show=None):
    """as many first names as fit (he 3, the others 2 at this width), then 'and N more'"""
    show = show or (3 if L == 'he' else 2)
    m = GROUPS[gk][4]
    if not m: return t('alone', L)
    sep = ', ' if L != 'ka' else ', '
    nn = [pname(k, L) for k in m[:show]]
    if len(m) <= show: return sep.join(nn[:-1]) + ((' ו' + nn[-1]) if L == 'he' else (' and ' + nn[-1]) if L == 'en' else (' и ' + nn[-1]) if L == 'ru' else (' და ' + nn[-1])) if len(nn) > 1 else nn[0]
    return t('more', L, name=sep.join(nn), n=len(m) - show)


def grow(gk, L='he', end='', out=False, sub=None):
    """a group row (PBox row): the name, the members small (circles and first names; the group page already shows them),
    and an end control. Round 3 (Pini chose A): the whole row is the check; an unchecked row goes faint, nothing else"""
    line = sub if sub is not None else '%s<span>%s</span>' % (faces(gk, L), names_line(gk, L))
    return ('<div class="yrow %s"><span class="yc"><b>%s</b><span class="yl">%s</span></span>%s</div>'
            % ('yout' if out else '', gname(gk, L), line, end))


def chk(on=True):
    """the round check at the row's end (24 dp mark in a 44 dp touch target; the whole row toggles it)"""
    return ('<span class="ychk %s" role="checkbox" aria-checked="%s">%s</span>'
            % ('zon' if on else '', 'true' if on else 'false', g('check', 15, 3) if on else ''))


def checked_rows(gks, L='he', off=()):
    return ''.join(grow(k, L, end=chk(k not in off), out=k in off) for k in gks)


def pic(L='he'):
    """what the others see: my circle and first name on a small drawn piece of mountain (no 3D pass, no image); no other
    person and no real place (architect 17.12: no preview of positions on the card)"""
    day = ('<svg width="354" height="84" viewBox="0 0 354 84" class="d" aria-hidden="true"><defs><linearGradient id="ys" x1="0" y1="0" x2="0" y2="1">'
           '<stop offset="0" stop-color="#E9EFF6"/><stop offset="1" stop-color="#D3DEEA"/></linearGradient></defs><rect width="354" height="84" fill="url(#ys)"/>'
           '<path d="M0 30 L60 12 L118 34 L176 6 L240 30 L300 14 L354 28 L354 84 L0 84Z" fill="#F7FAFD" opacity=".85"/>'
           '<path d="M58 84 C70 60 96 52 104 30" stroke="#1F6FD0" stroke-width="3" fill="none" opacity=".55"/>'
           '<path d="M262 84 C250 62 270 44 252 22" stroke="#D1342B" stroke-width="3" fill="none" opacity=".5"/>'
           '<path d="M300 84 L322 18" stroke="#40556A" stroke-width="1.4" opacity=".6"/><rect x="319" y="15" width="7" height="6" fill="#fff" stroke="#40556A" stroke-width="1.2"/></svg>')
    night = ('<svg width="354" height="84" viewBox="0 0 354 84" class="n" aria-hidden="true"><defs><linearGradient id="yn" x1="0" y1="0" x2="0" y2="1">'
             '<stop offset="0" stop-color="#1B2536"/><stop offset="1" stop-color="#111A2A"/></linearGradient></defs><rect width="354" height="84" fill="url(#yn)"/>'
             '<path d="M0 30 L60 12 L118 34 L176 6 L240 30 L300 14 L354 28 L354 84 L0 84Z" fill="#2A3549" opacity=".9"/>'
             '<path d="M58 84 C70 60 96 52 104 30" stroke="#62AEFF" stroke-width="3" fill="none" opacity=".5"/>'
             '<path d="M262 84 C250 62 270 44 252 22" stroke="#FF7468" stroke-width="3" fill="none" opacity=".45"/>'
             '<path d="M300 84 L322 18" stroke="#A9B9CC" stroke-width="1.4" opacity=".5"/></svg>')
    me = '<span class="zav" style="background: %s">%s</span><span class="ynm">%s</span>' % (ME[3], ME[2] if L == 'he' else 'S', ME[0] if L == 'he' else ME[1])
    return '<div class="ypic">%s%s%s</div>' % (day, night, me)


def explain(L='he', many=False, each=False):
    rows = [('eye', t('see_n' if many else 'see', L)), ('phone', t('open', L)),
            ('clock', t('end_each', L) if each else t('end', L, date=DATE[L])), ('pause', t('stop', L))]
    return '<div class="yexp">%s</div>' % ''.join('<div><i>%s</i><span>%s</span></div>' % (g(i, 19, 2), s) for i, s in rows)


def buttons(L='he', yes=None, yes_off=False, no=None):
    return ('<div class="ybtns"><button class="zacc %s">%s</button><button class="zsec">%s</button></div>'
            % ('yoff' if yes_off else '', yes or t('join', L), no or t('not_now', L)))


def card(L='he', gks=('g27',), body_rows=None, yes=None, yes_off=False, no=None, picture=True, also=None, each=False, head=True):
    many = len(gks) > 1
    title = '<span class="ztt">%s</span>' % t('title_n' if many else 'title', L)
    al = ('<div class="yalso">%s<span>%s</span></div>' % (g('check', 16, 2.4), also)) if also else ''
    rows = body_rows if body_rows is not None else ''.join(grow(k, L) for k in gks)
    hd = '<div class="yhd">%s</div>' % t('groups', L) if (many and head) else '<div style="height: 14px; flex: none"></div>'
    return title + al + (pic(L) if picture else '') + explain(L, many, each) + hd + '<div class="ybox">%s</div>' % rows + buttons(L, yes, yes_off, no)


def over(h, body, cls=''):
    """the card as the app shows it: a PSheet (even dim) over the mountain"""
    return mtn() + '<div class="zdim"></div>' + '<div class="zsh %s" style="height: %dpx"><span class="zgb"></span>%s</div>' % (cls, h, body)


# ================================================================== boards
def gl21(L='he'):
    """one group: one card, the members small, the four plain lines, two buttons of the same size"""
    return over(530, card(L, ('g27',)))


ALL4 = ('g27', 'fam', 'work', 'kobi')


def gl22(L='he', cls='', picture=True, h=750):
    """A as Pini chose it (round 3): four groups on ONE card, every group checked when the card opens, the button names
    the count. Architect 17.12 (pre-checked rows): go with conditions, because the press is the consent: the button names
    the action and the count, the card asks nothing else, rows read "included, tap to leave out", "not now" records nothing"""
    return over(h, card(L, ALL4, checked_rows(ALL4, L), yes=t('join_n', L, n=4), picture=picture), cls)


def gl23(L='he'):
    """A, one group unchecked: one tap on its row; the row goes faint, the button counts 3"""
    return over(750, card(L, ALL4, checked_rows(ALL4, L, off=('work',)), yes=t('join_n', L, n=3)))


def gl24(L='he'):
    """A, every group unchecked: the button is dead and reads "share location"; "not now" stays live"""
    return over(750, card(L, ALL4, checked_rows(ALL4, L, off=ALL4), yes=t('join', L), yes_off=True))


def gl25(L='he'):
    """after the press: each group is its own call; one failed. The card stays open only for this, says which, and tries
    that one again; the others stay shared (architect condition 4)"""
    ok = '<span class="yok">%s%s</span>' % (g('check', 15, 2.6), t('saved', L))
    bad = '<span class="ybad">%s%s</span>' % (g('warn', 15, 2.2), t('failed', L))
    rows = ''.join(grow(k, L, end=(bad if k == 'fam' else ok)) for k in ALL4)
    return over(750, card(L, ALL4, rows, yes=t('retry', L), no=t('done', L)))


def gl26(L='he'):
    """a group joined later: a card for that group only, never a re-ask for groups already decided"""
    GROUPS['new'] = ('שישי בגודאורי', 'Friday in Gudauri', 'Пятница в Гудаури', 'პარასკევი გუდაურში', ['ben', 'hila', 'gal'], 4)
    return over(590, card(L, ('new',), also=t('also_n', L, n=3)))


def gl27(L='he'):
    """change the choice later: one sheet, a switch per group (from the group mode, the group page and settings).
    Off = pause in that group; on for a paused group = resume; on for a group never agreed = that group's own card"""
    st = {'g27': ('on', t('until', L, date=DATE[L])), 'fam': ('on', t('until', L, date=DATE[L])), 'work': ('', t('not_shared', L)),
          'kobi': ('', t('paused', L))}
    rows = ''.join('<div class="ysw" role="switch" aria-checked="%s">%s<span class="yc"><b>%s</b><span>%s</span></span><span class="ytg %s"></span></div>'
                   % ('true' if st[k][0] else 'false', faces(k, L, 3), gname(k, L), st[k][1], 'zon' if st[k][0] else '') for k in ALL4)
    head = ('<span class="ztt">%s</span><span class="zsmall" style="margin-top: 2px">%s</span>' % (t('sheet_title', L), t('sheet_sub', L, n=2, m=4)))
    body = head + '<div class="ybox" style="margin-top: 14px">%s</div>' % rows + '<div class="ybtns"><button class="zsec">%s %s</button></div>' % (g('pause', 16, 2.4), t('pause_all', L))
    return mtn() + G.chip_sharing(L, state='two') + '<div class="zdim"></div>' + '<div class="zsh" style="height: 500px"><span class="zgb"></span>%s</div>' % body


def gl28(L='he', kind='map'):
    """the group page when I share and am in two groups or more (round 3): the box says the location is shared, the way to
    the members on the map (C, a small map, recommended), pause, and one line "your location is shared with 2 of 4 groups ·
    change" that opens the sheet of GL27"""
    return G.gl12(L, kind, groups=2)


def gl29(L='he'):
    """edges on one card: a big group (the members row stops at five circles and a count) and a group with only me"""
    rows = grow('big', L, end=chk()) + grow('solo', L, end=chk(), sub='%s<span>%s</span>' % (
        '<span class="yfa"><span class="zav" style="background: %s">%s</span></span>' % (ME[3], ME[2]), t('alone', L)))
    return over(610, card(L, ('big', 'solo'), rows, yes=t('join_n', L, n=2)))


def gl33(L='he'):
    """large text (font scale 1.5): no picture, the sheet goes full height and scrolls; the buttons come after the last
    group, so every group passes before the press (architect condition 1), never a sticky button over a hidden list"""
    c = card(L, ALL4, checked_rows(ALL4, L), yes=t('join_n', L, n=4), picture=False)
    return (mtn() + '<div class="zdim"></div><div class="zsh yax" style="height: 800px"><span class="zgb"></span>%s<span class="yfade"></span>'
            '<span class="ybar" style="top: 40px; height: 160px"></span></div>' % c)


def lang_board(L):
    """the picture shows only when the whole card fits without scrolling; Russian and Georgian need the room, so it drops"""
    return lambda: gl22(L, picture=L == 'en', h=790 if L == 'en' else 770)


BOARDS = [  # code, title, fn, fixed mode, lang
    ('GL21', 'קבוצה אחת · הכרטיס (GL21)', gl21, None, 'he'),
    ('GL22', 'ארבע קבוצות · A כמו שפיני בחר: הכל מסומן (GL22)', gl22, None, 'he'),
    ('GL23', 'A · סימון אחד הוסר, הכפתור סופר 3 (GL23)', gl23, None, 'he'),
    ('GL24', 'A · שום קבוצה לא מסומנת, הכפתור כבוי (GL24)', gl24, None, 'he'),
    ('GL25', 'אחרי הלחיצה · קבוצה אחת לא נשמרה (GL25)', gl25, None, 'he'),
    ('GL26', 'קבוצה חדשה אחר כך · כרטיס רק לה (GL26)', gl26, None, 'he'),
    ('GL27', 'שינוי אחר כך · גיליון ״שיתוף מיקום״ (GL27)', gl27, None, 'he'),
    ('GL28', 'גיליון הקבוצה · C מפה קטנה, מומלץ (GL28)', gl28, None, 'he'),
    ('GL29', 'קצוות · קבוצה של 23, קבוצה רק שלי (GL29)', gl29, None, 'he'),
    ('GL30', 'English · four groups (GL30)', lang_board('en'), None, 'en'),
    ('GL31', 'Русский · четыре группы (GL31)', lang_board('ru'), None, 'ru'),
    ('GL32', 'ქართული · ოთხი ჯგუფი (GL32)', lang_board('ka'), None, 'ka'),
    ('GL33', 'טקסט גדול · הכרטיס נגלל, הכפתורים בסוף (GL33)', gl33, None, 'he'),
]


# ------------------------------------------------------------------ wide boards
WSTY = 'box-sizing: border-box; padding: 44px 56px; background: #F6F7F9'
def tagc(txt, c='new'): return '<span class="tg %s">%s</span>' % (c, txt)


def gl20():
    q = lambda n, tt, r: ('<div style="border: 1px solid rgba(14,34,51,.14); border-radius: 16px; padding: 14px 18px; background: #fff; display: flex; flex-direction: column; gap: 6px">'
                          '<b style="font-size: 17px">%d. %s</b><span style="font-size: 15px; color: #0F5C31"><b>ההמלצה:</b> %s</span></div>' % (n, tt, r))
    li = lambda b, tt: '<li style="margin-bottom: 9px"><b>%s</b> %s</li>' % (b, tt)
    return ('<div class="H HW" dir="rtl" style="width: 1500px; height: 960px; %s">' % WSTY
            + '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL20 · סבב 2 של כרטיס ההסכמה (17.12) · הלוחות כבר בנוסח של סבב 3, והשאלות הפתוחות עברו ל-GL37</p><h1 style="margin: 6px 0 10px">כרטיס אחד לכל הקבוצות, והוא מסביר את עצמו</h1>'
            '<p class="lead" style="max-width: 1380px">פיני פתח את האפליקציה וקיבל ארבעה כרטיסים ברצף, אחד לכל קבוצה, ולא הבין מהם מה יקרה. '
            'עכשיו: כרטיס אחד, כל הקבוצות בו בשמן, עם החברים בקטן, ארבע שורות פשוטות שאומרות מה רואים, מתי, עד מתי ואיך עוצרים, וכפתור שאומר עם כמה קבוצות משתפים. '
            'ההסכמה נשארת לכל קבוצה בנפרד בשרת (קריאה אחת לכל קבוצה), אז אין שינוי בשרת.</p>'
            '<div style="display: grid; grid-template-columns: 1.05fr 1fr; gap: 30px; margin-top: 24px">'
            '<div><h2 style="margin-bottom: 12px">מה השתנה</h2><ul style="font-size: 15.5px; line-height: 1.55; padding-inline-start: 20px; margin: 0">'
            + li('כרטיס אחד (GL21, GL22):', 'קבוצה אחת: כרטיס אחד. כמה קבוצות: אותו כרטיס, כל הקבוצות ברשימה גלויה (בלי ״עוד״ ובלי גלילה נסתרת), והכפתור ״לשתף מיקום עם 4 קבוצות״.')
            + li('החברים בקטן:', 'בכל שורה עד חמישה עיגולים של חברים ומספר, והשמות הפרטיים. בלי מי משתף עכשיו ובלי מיקום של אף אחד (לפי הארכיטקט).')
            + li('טקסט שמסביר:', 'במקום שלושה סמלים, ארבע שורות: מי יראה אותך, מתי, עד מתי, ואיך עוצרים. מעליהן תמונה קטנה: העיגול שלך עם השם, כמו שהאחרים יראו.')
            + li('״לא עכשיו״ כפתור באותו גודל:', 'הארכיטקט ביקש משקל שווה ל״כן״ ול״לא עכשיו״. היום ״לא עכשיו״ הוא קישור קטן.')
            + li('אחר כך (GL26 עד GL28):', 'קבוצה חדשה מקבלת כרטיס רק לה. שינוי בחירה: גיליון ״שיתוף מיקום״ עם מתג לכל קבוצה, מהפס במפה, מעמוד הקבוצה ומההגדרות.')
            + li('תקלה (GL25):', 'אם קבוצה אחת לא נשמרה, הכרטיס נשאר פתוח, אומר איזו, ו״לנסות שוב״ שולח רק אותה. השאר כבר משותפות.')
            + '</ul><h2 style="margin: 16px 0 8px">באג שראינו בצילום של פיני</h2><p style="font-size: 15px; line-height: 1.55">בתמונה הקטנה בכרטיס הופיע ״?״ במקום העיגול של פיני (האפליקציה לא מצאה אותו ברשימת החברים, אז ציירה עיגול בלי שם). בכרטיס החדש העיגול והשם באים מהחשבון, לא מרשימת החברים.</p></div>'
            '<div><h2 style="margin-bottom: 12px">שאלות לפיני</h2><div style="display: flex; flex-direction: column; gap: 12px">'
            + q(1, 'כמה קבוצות: כפתור אחד לכולן עם ״להוציא״ ליד כל קבוצה (B), או סימון ליד כל קבוצה (A)?',
                '<b style="color: #3D2A9E">פיני ענה (17.12): A, וכל הקבוצות מסומנות מראש.</b> מצויר בסבב 3 (GL22 עד GL24); B הוסר.')
            + q(2, 'שינוי אחר כך: גיליון אחד ״שיתוף מיקום״ עם מתג לכל קבוצה (GL27), או רק ״עצירה״ בעמוד של כל קבוצה כמו היום?',
                'הגיליון. עם ארבע קבוצות צריך מקום אחד לראות ולשנות. לחיצה על הפס עדיין עוצרת הכל בבת אחת.')
            + q(3, 'בשורה של קבוצה: עיגולים ושמות פרטיים (״נועה, איתי, דנה ועוד 2״), או רק עיגולים ומספר?',
                'עיגולים ושמות. עיגול עם אות לא אומר מי זה; השם אומר.')
            + '</div><p style="font-size: 14px; line-height: 1.55; color: #3C4753; margin-top: 16px"><b>הנוסח:</b> ארבע השורות שומרות על המשמעות של ששת המשפטים במדיניות (רק חברים שמשתפים גם הם, רק כשהאפליקציה פתוחה ובגודאורי, עד יום אחרי הטיול, עצירה בלחיצה). '
            'הן חדשות, אז פיני קורא ומאשר. רוסית וגאורגית לבדיקת תוכן.</p>'
            '<p style="font-size: 14px; line-height: 1.55; color: #3C4753; margin-top: 8px"><b>אמיתי ודוגמה:</b> החלקים של הכרטיס מהקוד של אנדרואיד ומהצילום של פיני (GL36). הקבוצות, האנשים והתאריכים: דוגמה.</p></div></div></div>')


EDGES = [
    ('קבוצה אחת בלבד', 'GL21. בלי כותרת ״הקבוצות שלך״, בלי סימון, הכפתור ״לשתף מיקום״.'),
    ('הכל מסומן מראש', 'GL22 (פיני, סבב 3; הארכיטקט: מותר בתנאים). כל קבוצה כתובה בשמה לפני הלחיצה, והכפתור אומר את הפעולה ואת המספר ומתעדכן. ביטול סימון: נגיעה אחת בשורה (GL23). שום סימון: הכפתור כבוי (GL24). כלום לא נשלח לפני הלחיצה.'),
    ('קבוצה רק שלי', 'GL29. השורה אומרת ״עוד אין חברים בקבוצה״. היא נכללת: מי שיצטרף ויסכים בכרטיס שלו יראה אותי.'),
    ('קבוצה של 20 ויותר', 'GL29. חמישה עיגולים ו״+18״; שלושה שמות ו״ועוד 20״. השורה לא גדלה.'),
    ('הרבה קבוצות', 'עד 4: עם התמונה. 5 ומעלה: בלי התמונה, הגיליון לגובה המסך. אם עדיין לא נכנס, הגיליון נגלל והכפתורים אחרי הקבוצה האחרונה (GL33). אף פעם לא כפתור צף מעל רשימה חבויה.'),
    ('אף קבוצה לא מסומנת', 'GL24. הכפתור כבוי (חצי שקוף) ועליו ״לשתף מיקום״. ״לא עכשיו״ תמיד פעיל.'),
    ('״לא עכשיו״', 'אף קבוצה לא משותפת, ושום דבר לא נרשם בשרת (הארכיטקט, 17.12). הכרטיס לא קופץ שוב באותו טיול; אפשר להדליק מעמוד הקבוצה או מגיליון ״שיתוף מיקום״.'),
    ('קבוצה שאמרתי לה ״לא עכשיו״', 'לא מופיעה שוב בכרטיס כשמצטרפים לקבוצה אחרת (הארכיטקט, תנאי 3). הכרטיס של הקבוצה החדשה הוא רק לה.'),
    ('תאריכים שונים', 'אם לכל הקבוצות אותו יום סיום: ״עד 16 בינו׳, יום אחרי הטיול״. אחרת: ״עד יום אחרי הטיול של כל קבוצה״, והתאריך של כל קבוצה בגיליון ״שיתוף מיקום״.'),
    ('אורח (בלי חשבון)', 'חבר שהצטרף בקוד מקבל את אותו כרטיס (השם שלו מהקבוצה). אורח בלי קבוצה: אין כרטיס.'),
    ('אין הרשאת מיקום', 'הכרטיס לא משתנה. אחרי ״לשתף״ מופיעה בקשת ההרשאה של המערכת. סירוב: הפס ״אין הרשאת מיקום״ עם ״הגדרות״ (GL13); ההסכמה בשרת נשארת.'),
    ('מחוץ לגודאורי היום', 'הכרטיס מופיע כרגיל (פיני ראה אותו מישראל). הפס אומר ״מחוץ לגודאורי · המיקום לא נשלח״ ושום נקודה לא נשלחת.'),
    ('נשלח רק עם הפס', 'כמו בסבב 1: אחרי ״לשתף״ לא נשלח כלום עד שהמפה עם הפס על המסך והאפליקציה פתוחה.'),
    ('טיול הבא', 'ההסכמה נגמרת יום אחרי הטיול. בטיול הבא: כרטיס חדש, כלום לא עובר.'),
]


def gl34():
    rows = ''.join('<div style="border-bottom: 1px solid rgba(14,34,51,.14); padding: 9px 0; display: flex; gap: 18px"><b style="width: 230px; flex: none; font-size: 15.5px">%s</b><span style="font-size: 15px; line-height: 1.5">%s</span></div>' % e for e in EDGES)
    return ('<div class="H HW" dir="rtl" style="width: 1300px; height: 980px; %s"><p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL34 · קצוות וכללים</p>'
            '<h2 style="margin: 6px 0 14px">מה קורה בכל מקרה, בלי להוסיף טקסט לכרטיס</h2>%s</div>' % (WSTY, rows))


def gl36():
    return ('<div class="H HW" dir="rtl" style="width: 1500px; height: 1000px; %s"><p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL36 · מול האפליקציה של היום</p>'
            '<h2 style="margin: 6px 0 6px">מימין הצילום של פיני (אנדרואיד 0.1.1480, 17.12), ואחריו הכרטיס החדש לקבוצה אחת ולארבע</h2>'
            '<p class="cap" style="margin-bottom: 16px">אותו גיליון, אותה כותרת, אותו כפתור סגול ואותו גופן. מה שהשתנה: שורות שמסבירות במקום שלושה סמלים, החברים בקטן, ״לא עכשיו״ בגודל של ״לשתף״, וכל הקבוצות בכרטיס אחד. '
            'שורת הבדיקה של הטסטר בצילום טושטשה. <b>סבב 3:</b> בצילום הזה הכרטיס של סבב 2 (B, ״להוציא״); היום זה A עם הכל מסומן (GL22), בנוסח החדש.</p><img alt="" src="/_blob/%s" style="width: 1220px; display: block; border-radius: 12px; margin: 0 auto"></div>' % (WSTY, IMG2['cmp2']))


WIDE = [('GL20', 'סבב 2 · מה השתנה ושאלות לפיני (GL20)', gl20, 1500, 960), ('GL36', 'מול האפליקציה של היום (GL36)', gl36, 1500, 1000),
        ('GL34', 'קצוות וכללים (GL34)', gl34, 1300, 980)]
MINE = [w[0] + '.dc.html' for w in WIDE] + [b[0] + '.dc.html' for b in BOARDS]
FONTS = '<link href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;500;700&family=Noto+Sans+Georgian:wght@400;500;700&display=swap" rel="stylesheet">'


def write_boards():
    for code, tt, fn, fx, lang in BOARDS:
        PB.phone(code + '.dc.html', tt, fn(), night=fx == 'night', fixed=fx, lang='en' if lang in ('en', 'ru', 'ka') else lang)
        if lang in ('ru', 'ka'):
            p = os.path.join(OUT, code + '.dc.html'); s = open(p, encoding='utf8').read()
            fam = 'Roboto' if lang == 'ru' else 'Noto Sans Georgian'
            s = s.replace('<html lang="en">', '<html lang="%s">' % lang, 1)
            s = s.replace('</helmet>', FONTS + '<style>.H .scr{font-family:\'Heebo\',\'%s\',sans-serif}</style>\n</helmet>' % fam, 1)
            open(p, 'w', encoding='utf8').write(s)
    for code, tt, fn, w, h in WIDE: G.wide_html(code + '.dc.html', tt, fn(), w, h)


def write_canvas(src):
    """the page layout lives in gl3_boards.py since round 3 (one layout for rounds 1 to 3)"""
    import gl3_boards
    gl3_boards.write_canvas(src)


def load_assets():
    p = os.path.join(ASSETS, 'ids.json')
    if os.path.exists(p): IMG2.update(json.load(open(p)))


def boards(src):
    load_assets()
    write_boards(); write_canvas(src)
    import subprocess
    tracked = set(subprocess.run(['git', 'ls-files', OUT], capture_output=True, text=True, cwd=ROOT).stdout.split())
    known = set(json.load(open(os.path.join(OUT, 'canvas.json'), encoding='utf8'))['boards'])
    for f in os.listdir(OUT):
        rel = os.path.relpath(os.path.join(OUT, f), ROOT)
        if f.endswith('.dc.html') and f not in known and rel not in tracked: os.remove(os.path.join(OUT, f))
    print('wrote', len(MINE), 'boards to', OUT)


def preview(out):
    os.makedirs(out, exist_ok=True)
    loc = {G.IMG[k]: os.path.join(G.A, v) for k, v in G.LOCAL.items() if k in G.IMG}
    if IMG2['cmp2']: loc[IMG2['cmp2']] = os.path.join(ASSETS, 'compare2.jpg')
    for fn in MINE:
        s = open(os.path.join(OUT, fn), encoding='utf8').read()
        s = s.replace('<script src="./support.js"></script>', '').replace('<x-dc>', '').replace('</x-dc>', '').replace('<helmet>', '').replace('</helmet>', '')
        s = re.sub(r'<script type="text/x-dc".*?</script>', '', s, flags=re.S)
        s = re.sub(r'/_blob/([0-9a-f]{32})', lambda m: 'file://' + loc.get(m.group(1), '/missing/' + m.group(1)), s)
        for mode in ('day', 'night'):
            open(os.path.join(out, fn.replace('.dc.html', '-%s.html' % mode)), 'w', encoding='utf8').write(s.replace('{{mode}}', mode))


if __name__ == '__main__':
    a = sys.argv[1:] or ['boards']
    if a[0] == 'boards': boards(a[1])
    elif a[0] == 'preview': boards(a[2]); preview(a[1])
