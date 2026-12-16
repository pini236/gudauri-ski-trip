#!/usr/bin/env python3
"""Push notification to a group admin on a join request (design only, nothing is built).
Brief: docs/handoff/2026-12-16-join-request-push/BRIEF.md. Canvas page `push`, boards PU00 to PU10 in
design/redesign/canvas2/project/. Handoff: design/handoff/2026-12-16-join-request-push/README.md.

Built only from the shipped app, read in its code:
  * the reminders' ask sheet (Android redesign/LivePeople.kt `asking` ModalBottomSheet: bell in a 52 accent circle, title 21
    bold, Small text, a context row on `line`, AccButton, the after line, TextLink "not now"; iPhone Meet/NotifAsk.swift
    NotifAskSheet, the same parts centred) is the ask for an admin, word for word in its layout;
  * U03 (the struck bell row, "notifications are off on your phone", the settings link) is the blocked state;
  * the requests box of the Members tab (LivePeople.kt Members, R06; iPhone Group/Sheet/GroupPanes.swift) is where a tap lands;
  * the group sheet head, the tab picker and the member rows come from gl_boards (checked against real-group-members.jpg);
  * the menu's group tile (redesign/LiveMenu.kt MTile, `groupLine`) on the real night menu screenshot (sc3/menu-night.jpg).
The lock screens are the phone's own (drawn plain, no wallpaper); only the notification's words are ours.
People, names and counts are MOCK (the QA seed names).

Usage:
  python3 design/redesign/tools/pu_boards.py boards <live canvas.json>      # writes the boards and the push page of canvas.json
  python3 design/redesign/tools/pu_boards.py preview <dir> <live canvas.json>   # plus plain pages for a local screenshot
"""
import os, sys, json, re, io, contextlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
with contextlib.redirect_stdout(io.StringIO()):
    import gl_boards as G           # brings sc3's parts and the group sheet parts (CSS added to MB.CSS on import)
S, MB, PB, ROOT, OUT = G.S, G.MB, G.PB, G.ROOT, G.OUT
av, g, I, B, PEO, prow_person = G.av, G.g, G.I, G.B, G.PEO, G.prow_person
PAGE, PAGE_NAME = 'push', 'התראה למנהל על בקשה להצטרף (16.12)'
A = os.path.join(ROOT, 'design/redesign/assets')
G.IMG.update({'icon': '78b5ec3c70ea0c7365a561d12fd02d18', 'mono': '5eddb22d84a40040b2e3dc74a791ab11'})
G.LOCAL.update({'icon': 'pu/app-icon.png', 'mono': 'pu/app-mono.png'})
I['bell'] = '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.500 2h-15z"/><path d="M10 20.500a2 2 0 0 0 4 0"/>'
I['belloff'] = I['bell'] + '<path d="M3 3l18 18"/>'
PEO['yoni'] = ('יוני ברק', 'Yoni Barak', 'י', G.COL[2], None, None)
PEO['maya'] = ('מאיה רז', 'Maya Raz', 'מ', G.COL[4], None, None)

CSS = """
/* the ask sheet: the reminders' sheet (LivePeople.kt asking), start-aligned on Android */
.H .pqb52{width:52px;height:52px;border-radius:50%;background:var(--tint);color:var(--acc);display:flex;align-items:center;justify-content:center;flex:none}
.H .pqctx{border-radius:16px;background:var(--line);padding:10px 14px;display:flex;align-items:center;gap:12px;flex:none}
.H .pqctx .pqi{width:30px;height:30px;border-radius:8px;flex:none;background-size:cover}
.H .pqctx .zc{flex:1;min-width:0;display:flex;flex-direction:column}.H .pqctx .zc b{font-size:14px;font-weight:700}.H .pqctx .zc span{font-size:13px;color:var(--ink2)}
.H .pqcol{display:flex;flex-direction:column;gap:12px}
/* the requests box (Members, R06): a 22 box, the small title, rows of Av 36 and two lines, approve and decline */
.H .pqrq{border:1px solid var(--line);border-radius:22px;padding:10px 16px 12px;display:flex;flex-direction:column;gap:8px;flex:none;margin-top:12px;position:relative}
.H .pqrq.pqhi{box-shadow:0 0 0 3px var(--acc)}
.H .pqrq .zbt{font-size:12.5px;font-weight:700;color:var(--ink2)}
.H .pqrr{display:flex;align-items:center;gap:12px}
.H .pqrr .zav{width:36px;height:36px;font-size:15px}
.H .pqrr .zc{flex:1;min-width:0;display:flex;flex-direction:column}.H .pqrr .zc b{font-size:15.5px;font-weight:500;line-height:1.3}.H .pqrr .zc span{font-size:12.5px;color:var(--ink2)}
.H .pqbt{display:flex;gap:8px}.H .pqbt button{flex:1;height:46px;border-radius:23px;font-size:15px;font-weight:700}
.H .pqbt .pqa{background:var(--acc);color:var(--onacc)}.H .pqbt .pqo{border:1px solid var(--line);color:var(--ink)}
/* the quiet row: a SwitchRow-like line with the bell, the words and a TextLink (U03's layout) */
.H .pqrow{display:flex;align-items:center;gap:10px;min-height:54px;flex:none;border-top:1px solid var(--line);margin-top:2px}
.H .pqrow .zc{flex:1;min-width:0;display:flex;flex-direction:column}.H .pqrow .zc b{font-size:15px;font-weight:500}.H .pqrow .zc span{font-size:12.5px;color:var(--ink2)}
.H .pqrow .pql{color:var(--acc);font-size:14.5px;font-weight:700;min-height:44px;padding:0 4px;display:flex;align-items:center}
/* a count on a tab and on the tile's icon */
.H .pqn{display:inline-flex;align-items:center;justify-content:center;min-width:20px;height:20px;border-radius:10px;background:var(--acc);color:var(--onacc);font-size:12px;font-weight:700;padding:0 6px;box-sizing:border-box;margin-inline-start:6px;vertical-align:1px}
.H .ztabs button.zon .pqn{background:var(--onacc);color:var(--acc)}
/* large text */
.H .zax .pqcol .ztt{font-size:30px}.H .zax .pqcol .zsmall{font-size:18.5px}.H .zax .pqctx .zc b{font-size:19px}.H .zax .pqctx .zc span{font-size:18px}
"""
MB.CSS = MB.CSS + CSS
T2 = lambda L: (lambda h, e: h if L == 'he' else e)


def sheet_bg():
    return ('<div style="position: absolute; left: 0; top: 0; width: 390px; height: 844px"><img class="d" alt="" src="%s" style="width: 390px">'
            '<img class="n" alt="" src="%s" style="width: 390px"></div>' % (B('grp-d'), B('grp-n')))


def group_head(L='he'):
    T = T2(L)
    return ('<div class="zgh"><span class="zc"><b>%s</b><span>%s</span></span><button class="zinv">%s %s</button></div>'
            % (T('גודאורי 2027', 'Gudauri 2027'), T('6 חברים · 10 ינו׳ עד 15 ינו׳', '6 members · 10 Jan to 15 Jan'), g('plus', 18), T('הזמנה', 'Invite')))


def tabs(L='he', n=0):
    T = T2(L)
    badge = '<span class="pqn" aria-hidden="true">%d</span>' % n if n else ''
    lab = T('חברים', 'Members')
    a11y = (' aria-label="%s"' % T('חברים, %d בקשות מחכות' % n, 'Members, %d requests waiting' % n)) if n else ''
    return ('<div class="ztabs" role="tablist"><button>%s</button><button>%s</button><button>%s</button><button class="zon" role="tab" aria-selected="true"%s>%s%s</button></div>'
            % (T('מפגשים', 'Meetups'), T('טיסות', 'Flights'), T('שיאים', 'Scores'), a11y, lab, badge))


def req_row(k, L='he'):
    T = T2(L)
    return ('<div class="pqrr">%s<span class="zc"><b>%s</b><span>%s</span></span></div><div class="pqbt"><button class="pqa">%s</button><button class="pqo">%s</button></div>'
            % (av(k, L=L), T('<bdi>%s</bdi> מבקש/ת להצטרף' % PEO[k][0], '<bdi>%s</bdi> asks to join' % PEO[k][1]),
               T('אחרי אישור נכנסים לקבוצה.', 'Once approved, they are in the group.'), T('אישור', 'Approve'), T('דחייה', 'Decline')))


def quiet_row(state, L='he'):
    """after "not now": the bell and "turn on"; blocked in the phone's settings: U03's struck bell and the settings link"""
    T = T2(L)
    if state == 'off':
        return ('<div class="pqrow"><span style="display: flex; color: var(--ink2)">%s</span><span class="zc"><b>%s</b><span>%s</span></span><button class="pql">%s</button></div>'
                % (g('bell', 20), T('התראה על בקשה חדשה', 'Alert on a new request'), T('כבויה · הבקשות יחכו כאן', 'Off · requests wait here'), T('להדליק', 'Turn on')))
    return ('<div class="pqrow"><span style="display: flex; color: var(--ink2)">%s</span><span class="zc"><b>%s</b><span>%s</span></span><button class="pql">%s</button></div>'
            % (g('belloff', 20), T('ההתראות כבויות בטלפון', 'Notifications are off on your phone'), T('בקשה חדשה תחכה כאן', 'A new request will wait here'), T('להגדרות', 'Settings')))


def requests_box(ks, L='he', row=None, hi=False):
    T = T2(L)
    body = ''.join(req_row(k, L) for k in ks)
    return ('<div class="pqrq %s"><span class="zbt">%s</span>%s%s</div>'
            % ('pqhi' if hi else '', T('בקשות · רק מנהלים רואים', 'Requests · only admins see these'), body, quiet_row(row, L) if row else ''))


def group_sheet(L='he', ks=('yoni',), row=None, hi=False, n=None, extra_top=''):
    rows = (prow_person('noa', 'GD 101 · הלוך 10 ינו׳' if L == 'he' else 'GD 101 · out 10 Jan', '<span class="zrole">%s</span>' % ('מנהל' if L == 'he' else 'Admin'), L)
            + prow_person('itai', 'GD 101 · הלוך 10 ינו׳' if L == 'he' else 'GD 101 · out 10 Jan', '', L))
    box = requests_box(ks, L, row, hi) if ks else (('<div class="pqrq"><span class="zbt">%s</span>%s</div>' % (
        'בקשות · רק מנהלים רואים' if L == 'he' else 'Requests · only admins see these', quiet_row(row, L))) if row else '')
    return sheet_bg() + ('<div class="zsh" style="height: 643px; top: 201px"><span class="zgb"></span>%s%s%s%s<div style="margin-top: 6px">%s</div></div>'
                         % (group_head(L), tabs(L, len(ks) if n is None else n), extra_top, box, rows))


def ask_sheet(L='he', ax=False):
    """the ask, once, after an admin's first decision on a request: the reminders' sheet with our words; its context row
    shows the alert as it will look (no name, no group)"""
    T = T2(L)
    ctx = ('<div class="pqctx"><span class="pqi" style="background-image: url(%s)" aria-hidden="true"></span><span class="zc"><b>%s</b><span>%s</span></span></div>'
           % (B('icon'), T('בקשה חדשה בקבוצה שלך', 'A new request in your group'), T('מישהו מחכה לאישור שלך.', 'Someone is waiting for your OK.')))
    return ('<div class="pqcol %s" style="margin-top: 14px">' % ('zax' if ax else '')
            + '<span class="pqb52">%s</span>' % g('bell', 26)
            + '<span class="ztt" style="margin-top: 0">%s</span>' % T('לדעת כשמישהו מבקש להצטרף?', 'Know when someone asks to join?')
            + '<p class="zsmall" style="margin: 0">%s</p>' % T('הטלפון יודיע לך, גם כשהאפליקציה סגורה. בלי שמות על המסך הנעול.', 'Your phone tells you, even when the app is closed. No names on the lock screen.')
            + ctx
            + '<button class="zacc">%s</button>' % T('להדליק התראות', 'Turn on alerts')
            + '<p class="zsmall" style="margin: 0; text-align: center">%s</p>' % T('אחרי ״להדליק התראות״ הטלפון ישאל אם לאשר התראות.', 'After “Turn on alerts” your phone will ask whether to allow notifications.')
            + '<button class="zlink" style="color: var(--ink2)">%s</button></div>' % T('לא עכשיו', 'Not now'))


# ================================================================== phone boards
def pu1():
    """the moment: the admin has just approved Yoni; one request is left; the sheet rises once"""
    return group_sheet('he', ks=('maya',)) + '<div class="zdim"></div>' + '<div class="zsh" style="height: 450px"><span class="zgb"></span>%s</div>' % ask_sheet('he')


def pu2(): return group_sheet('he', ks=('maya',), row='off')
def pu3(): return group_sheet('he', ks=(), row='blocked', n=0)
def pu5(L='he'): return group_sheet(L, ks=('yoni', 'maya'), hi=True)


def pu6():
    """the real night menu; only the group tile changes: its line and a count on its icon (the meetup pill stays)"""
    line = ('<span style="position: absolute; left: 24px; width: 156px; top: 391px; height: 24px; background: #202737; display: flex; align-items: center; '
            'justify-content: flex-start; gap: 6px; font-size: 12.5px; color: #A9B9CC; white-space: nowrap" dir="rtl">2 בקשות מחכות</span>')
    badge = ('<span class="pqn" style="position: absolute; left: 150px; top: 318px; margin: 0; border: 2px solid #202737; height: 22px; min-width: 22px; '
             'background: #B79CFF; color: #0F1828" aria-hidden="true">2</span>')
    return '<img class="zrb" alt="" src="%s">' % B('menu-n') + line + badge


def pu8():
    return group_sheet('he', ks=('maya',)) + '<div class="zdim"></div>' + '<div class="zsh" style="height: 800px"><span class="zgb"></span>%s</div>' % ask_sheet('he', ax=True)


# ------------------------------------------------------------------ the dot (round 2, Pini 16.12): one count, from the dock to the box
def menu_dot(n, night=False):
    """the count on the dock's menu button (LiveDock: the menu pill at the end, 92x44 around (329, 778) on the real shot),
    at the top end corner of its grid icon; accent, ringed in the dock's colour, never red (red is recording and help)"""
    bg, fg, ring = ('#B79CFF', '#0F1828', '#0F1828') if night else ('#6B3FD4', '#FFFFFF', '#F7FAFD')
    return ('<span class="pqn" style="position: absolute; left: 358px; top: 754px; margin: 0; height: 22px; min-width: 22px; border: 2px solid %s; '
            'background: %s; color: %s; z-index: 5" aria-hidden="true">%s</span>' % (ring, bg, fg, n if n < 10 else '9+'))


def pu11():
    """day, one request, push allowed: the mountain at rest is unchanged except the count on the menu button"""
    return G.mtn() + menu_dot(1)


def pu12():
    """night, three requests, push blocked in the phone: the same count (it never depends on push)"""
    return G.mtn() + menu_dot(3, night=True)


def pu13():
    """the menu that the dot opens: the group tile's count and line (night, three)"""
    return pu6().replace('>2 בקשות מחכות<', '>3 בקשות מחכות<').replace('aria-hidden="true">2<', 'aria-hidden="true">3<')


def pu14():
    """cleared: the last request decided here, or by another admin (a one-time status line); no box, no count anywhere"""
    line = ('<div class="zstl" role="status"><span class="zc">הבקשה כבר טופלה</span></div>')
    return group_sheet('he', ks=(), n=0, extra_top=line)


# ================================================================== wide boards
def lock(kind, L, n=1, title=None):
    """a plain lock screen (the phone's own; no wallpaper) with one alert; only the words are ours"""
    T = T2(L) if L in ('he', 'en') else None
    W = {'he': ('בקשה חדשה בקבוצה שלך', 'מישהו מחכה לאישור שלך.', '2 בקשות מחכות לאישור שלך.', 'עכשיו', 'rtl'),
         'en': ('A new request in your group', 'Someone is waiting for your OK.', '2 requests are waiting for your OK.', 'now', 'ltr'),
         'ru': ('Новый запрос в вашей группе', 'Кто-то ждёт вашего подтверждения.', 'Запросов ждут вашего подтверждения: 2.', 'сейчас', 'ltr'),
         'ka': ('ახალი მოთხოვნა თქვენს ჯგუფში', 'ვიღაც თქვენს დადასტურებას ელოდება.', '2 მოთხოვნა თქვენს დადასტურებას ელოდება.', 'ახლა', 'ltr')}[L]
    body = W[2] if n > 1 else W[1]
    bg = '#1C232E' if kind == 'android' else '#20262F'
    if kind == 'android':
        card = ('<div dir="%s" style="margin: 0 14px; background: #2B3340; border-radius: 22px; padding: 14px 16px; color: #E8EEF6; display: flex; flex-direction: column; gap: 4px">'
                '<div style="display: flex; align-items: center; gap: 8px; font-size: 12.5px; color: #AEB9C8"><span style="width: 20px; height: 20px; border-radius: 50%%; background: #B79CFF url(%s) center/14px no-repeat"></span>Gudi · %s</div>'
                '<b style="font-size: 15px">%s</b><span style="font-size: 14px; color: #C9D3E0">%s</span></div>' % (W[4], B('mono'), W[3], W[0], body))
        clock = '<div style="font-size: 68px; font-weight: 300; color: #E8EEF6; text-align: center; margin: 40px 0 6px; letter-spacing: -1px">09:41</div><div style="text-align: center; color: #AEB9C8; font-size: 14px; margin-bottom: 26px">Android</div>'
    else:
        card = ('<div dir="%s" style="margin: 0 12px; background: rgba(255,255,255,.16); border-radius: 22px; padding: 12px 14px; color: #fff; display: flex; gap: 10px; align-items: flex-start">'
                '<span style="width: 38px; height: 38px; border-radius: 9px; flex: none; background: url(%s) center/cover"></span>'
                '<span style="flex: 1; display: flex; flex-direction: column; gap: 2px"><span style="display: flex; justify-content: space-between; font-size: 13px; opacity: .75"><b>Gudi</b><span>%s</span></span>'
                '<b style="font-size: 15px">%s</b><span style="font-size: 14px; opacity: .9">%s</span></span></div>' % (W[4], B('icon'), W[3], W[0], body))
        clock = '<div style="text-align: center; color: #fff; font-size: 15px; margin-top: 46px">iPhone</div><div style="font-size: 76px; font-weight: 600; color: #fff; text-align: center; margin: 0 0 30px">9:41</div>'
    return ('<div style="width: 300px; height: 620px; border-radius: 40px; background: %s; overflow: hidden; flex: none; border: 6px solid #0B0F15; box-sizing: border-box">%s%s</div>'
            % (bg, clock, card))


def pu4():
    cap = lambda t: '<p style="font-size: 14px; font-weight: 700; color: #3C4753; margin: 10px 0 0; text-align: center; width: 300px">%s</p>' % t
    cell = lambda k, L, n, t: '<div style="display: flex; flex-direction: column; align-items: center">%s%s</div>' % (lock(k, L, n), cap(t))
    return ('<div class="H HW" dir="rtl" style="width: 1500px; height: 900px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">PU4 · ההתראה עצמה</p><h2 style="margin: 6px 0 6px">על המסך הנעול: בלי שם, בלי שם הקבוצה</h2>'
            '<p class="cap" style="margin-bottom: 18px">כותרת ושורה אחת. כמה בקשות בתוך 10 דקות הופכות להתראה אחת עם מספר (אותו מפתח איחוד). המסך הנעול של הטלפון מצויר פשוט; רק המילים שלנו.</p>'
            '<div style="display: flex; gap: 40px; justify-content: center">'
            + cell('android', 'he', 1, 'אנדרואיד · בקשה אחת') + cell('iphone', 'he', 2, 'אייפון · שתי בקשות, התראה אחת')
            + cell('iphone', 'ru', 1, 'iPhone · Русский') + cell('android', 'ka', 1, 'Android · ქართული')
            + '</div></div>')


def pu00():
    q = lambda n, t, r: ('<div style="border: 1px solid rgba(14,34,51,.14); border-radius: 16px; padding: 14px 18px; background: #fff; display: flex; flex-direction: column; gap: 6px">'
                         '<b style="font-size: 17px">%d. %s</b><span style="font-size: 15px; color: #0F5C31"><b>ההמלצה:</b> %s</span></div>' % (n, t, r))
    li = lambda b, t: '<li style="margin-bottom: 8px"><b>%s</b> %s</li>' % (b, t)
    return ('<div class="H HW" dir="rtl" style="width: 1500px; height: 900px; box-sizing: border-box; padding: 44px 56px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">PU00 · התראה למנהל על בקשה להצטרף</p><h1 style="margin: 6px 0 10px">בקשה לא מחכה יותר בשקט</h1>'
            '<p class="lead" style="max-width: 1360px">היום מנהל רואה בקשה רק אם פתח את הקבוצה, ועוד בלשונית ״חברים״. בקבוצה ״גודאורי 2027״ מחכות 6 בקשות מאתמול. '
            'שני דברים: התראה בטלפון (רק למנהל, רק אחרי שאישר), וסימון באפליקציה שעובד גם בלי התראות. הכל בנוי מחלקים שכבר קיימים: גיליון ״להזכיר לך רבע שעה לפני?״, שורת ״ההתראות כבויות בטלפון״ ותיבת הבקשות.</p>'
            '<div style="display: grid; grid-template-columns: 1fr 1fr; gap: 28px; margin-top: 26px">'
            '<div><h2 style="margin-bottom: 12px">איך זה עובד</h2><ul style="font-size: 15.5px; line-height: 1.55; padding-inline-start: 20px; margin: 0">'
            + li('השאלה (PU1):', 'פעם אחת, רק למנהל, מיד אחרי שאישר או דחה בקשה ראשונה. אף פעם לא בפתיחה הראשונה ואף פעם לא למי שאינו מנהל. אם ההתראות כבר מותרות (בגלל התזכורות), לא שואלים בכלל.')
            + li('״לא עכשיו״ (PU2):', 'שורה שקטה בתיבת הבקשות, ״התראה על בקשה חדשה · להדליק״. לא שואלים שוב לבד.')
            + li('חסום בטלפון (PU3):', 'הפעמון המחוק והקישור להגדרות, כמו בתזכורות.')
            + li('ההתראה (PU4):', 'בלי שם ובלי שם הקבוצה: ״בקשה חדשה בקבוצה שלך · מישהו מחכה לאישור שלך״. כמה בקשות ב-10 דקות: התראה אחת.')
            + li('לחיצה (PU5, PU7):', 'הקבוצה נפתחת על ״חברים״, תיבת הבקשות למעלה עם מסגרת לרגע. מספר על הלשונית.')
            + li('בלי התראות בכלל (PU6):', 'אריח הקבוצה בתפריט אומר ״2 בקשות מחכות״ עם מספר. עוזר גם למי שאמר לא.')
            + '</ul><h2 style="margin: 18px 0 10px">אמיתי ודוגמה</h2><p style="font-size: 15px; line-height: 1.55"><b>אמיתי:</b> גיליון הקבוצה והתפריט (צילומי מסך, אנדרואיד 15.12), הגיליון של התזכורות, שורת ההתראות הכבויות ותיבת הבקשות (מהקוד). <b>דוגמה:</b> השמות והמספרים. המסך הנעול מצויר פשוט.</p></div>'
            '<div><h2 style="margin-bottom: 12px">שאלות לפיני</h2><div style="display: flex; flex-direction: column; gap: 12px">'
            + q(1, 'מתי לשאול את המנהל?', 'מיד אחרי שאישר או דחה בקשה ראשונה: הוא בדיוק ראה למה זה טוב. החלופה, כשמדליקים ״מנהל מאשר כל מצטרף״ בהזמנה, מוקדמת יותר אבל לפני שיש בקשה.')
            + q(2, 'קבוצה עם בקשות מחכות נפתחת ישר על ״חברים״?', 'כן, למנהל בלבד. היום היא נפתחת על ״מפגשים״ או ״טיסות״, ושם התיבה לא נראית.')
            + q(3, 'מספר על אייקון האפליקציה במסך הבית?', 'לא. המספר רק בתוך האפליקציה (אריח הקבוצה והלשונית). מספר על האייקון נשאר גם אחרי שמנהל אחר טיפל, ומבלבל.')
            + '</div><p style="font-size: 14px; line-height: 1.55; color: #3C4753; margin-top: 16px">מדידה (לפי התדריך): אירוע אחד <bdi>notif_permission</bdi> עם granted, denied, already או skipped, בלי מזהים ובלי שום דבר על הבקשה.</p></div></div></div>')


EDGES = [('כבר מותר בטלפון', 'ההתראות כבר מותרות (תזכורות המפגשים): לא שואלים. הטוקן נרשם בשקט והשורה השקטה לא מופיעה. נמדד <bdi>already</bdi>.'),
         ('מנהל אחר כבר טיפל', 'לחיצה על התראה אחרי שמנהל אחר אישר או דחה: ״חברים״ נפתח, ובמקום התיבה שורת מצב אחת: ״הבקשה כבר טופלה״.'),
         ('כבר לא מנהל', 'לחיצה פותחת את הקבוצה כרגיל, בלי תיבה. השרת לא שולח יותר.'),
         ('שתי קבוצות', 'ההתראה בלי שם הקבוצה; הלחיצה פותחת את הקבוצה הנכונה. באריח: סך הבקשות בכל הקבוצות שאני מנהל בהן.'),
         ('יצא מהחשבון או מחק אותו', 'הטוקן נמחק בשרת; אין יותר התראות.'),
         ('אייפון, המסך הנעול', 'אם ״הצגת תצוגה מקדימה״ כבויה בטלפון, המערכת מראה רק ״התראה״. גם אז אין מה להסתיר: אין שם.'),
         ('אנדרואיד, ערוץ', 'ערוץ משלו, ״בקשות בקבוצה״, כדי שאפשר לכבות אותו בלי לכבות את תזכורות המפגשים.'),
         ('בלי מפתחות (לפני שפיני מוסיף)', 'השרת לא שולח; האריח והמספר על הלשונית עובדים בכל מקרה.')]
A11Y = [('אריח הקבוצה', '״הקבוצה שלי, 2 בקשות מחכות לאישור״. המספר על האייקון מוסתר מקורא המסך (נאמר במילים).'),
        ('הלשונית', '״חברים, 2 בקשות מחכות״, לשונית נבחרת.'),
        ('הגיליון', 'הכותרת ראשונה, אחריה השורה, ההתראה לדוגמה כתמונה אחת (״כך תיראה ההתראה: בקשה חדשה בקבוצה שלך״), ״להדליק התראות״ כפתור ראשי, ״לא עכשיו״ שני.'),
        ('השורה השקטה', 'כפתור אחד: ״התראה על בקשה חדשה, כבויה. להדליק״. חסום: ״ההתראות כבויות בטלפון. פתיחת ההגדרות״.'),
        ('המסגרת על התיבה', '1.2 שניות ונעלמת; ״הפחתת תנועה״: בלי מסגרת, רק המיקוד עובר לתיבה. אין הבהוב.'),
        ('טקסט גדול (PU8)', 'הגיליון נגלל; ההתראה לדוגמה נשארת; האריחים בתפריט בטור אחד כבר היום.'),
        ('מימין לשמאל', 'השמות בתוך bdi; המספר בצד ההתחלה של התווית.')]


def pu9():
    rows = lambda xs: ''.join('<div style="border-bottom: 1px solid rgba(14,34,51,.14); padding: 9px 0; display: flex; gap: 16px"><b style="width: 200px; flex: none; font-size: 15px">%s</b><span style="font-size: 14.5px; line-height: 1.5">%s</span></div>' % x for x in xs)
    return ('<div class="H HW" dir="rtl" style="width: 1700px; height: 860px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">PU9 · קצוות ונגישות</p><h2 style="margin: 6px 0 16px">מה קורה כש...</h2>'
            '<div style="display: grid; grid-template-columns: 1fr 1fr; gap: 40px"><div>%s</div><div><h3 style="margin: 0 0 6px; font-size: 17px">TalkBack ו-VoiceOver</h3>%s</div></div></div>' % (rows(EDGES), rows(A11Y)))


STR = [  # key, he, en, ru, ka
    ('app.push_ask_title', 'לדעת כשמישהו מבקש להצטרף?', 'Know when someone asks to join?', 'Сообщать, когда кто-то просит вступить?', 'გაცნობოთ, როცა ვინმე გაწევრიანებას ითხოვს?'),
    ('app.push_ask_text', 'הטלפון יודיע לך, גם כשהאפליקציה סגורה. בלי שמות על המסך הנעול.', 'Your phone tells you, even when the app is closed. No names on the lock screen.', 'Телефон сообщит, даже когда приложение закрыто. Без имён на экране блокировки.', 'ტელეფონი შეგატყობინებთ, აპი დახურული რომ იყოს, მაშინაც. დაბლოკილ ეკრანზე სახელების გარეშე.'),
    ('app.push_ask_go', 'להדליק התראות', 'Turn on alerts', 'Включить уведомления', 'შეტყობინებების ჩართვა'),
    ('app.push_ask_after', 'אחרי ״להדליק התראות״ הטלפון ישאל אם לאשר התראות.', 'After “Turn on alerts” your phone will ask whether to allow notifications.', 'После «Включить уведомления» телефон спросит, разрешить ли их.', '„შეტყობინებების ჩართვის“ შემდეგ ტელეფონი გკითხავთ, დაუშვას თუ არა ისინი.'),
    ('app.push_ask_preview_a11y', 'כך תיראה ההתראה: {text}', 'This is how the alert looks: {text}', 'Так будет выглядеть уведомление: {text}', 'შეტყობინება ასე გამოჩნდება: {text}'),
    ('app.push_title', 'בקשה חדשה בקבוצה שלך', 'A new request in your group', 'Новый запрос в вашей группе', 'ახალი მოთხოვნა თქვენს ჯგუფში'),
    ('app.push_body', 'מישהו מחכה לאישור שלך.', 'Someone is waiting for your OK.', 'Кто-то ждёт вашего подтверждения.', 'ვიღაც თქვენს დადასტურებას ელოდება.'),
    ('app.push_body_n (plural)', '{n} בקשות מחכות לאישור שלך.', '{n} requests are waiting for your OK.', 'Запросов ждут вашего подтверждения: {n}.', '{n} მოთხოვნა თქვენს დადასტურებას ელოდება.'),
    ('app.push_channel', 'בקשות בקבוצה', 'Group requests', 'Запросы в группе', 'ჯგუფის მოთხოვნები'),
    ('app.push_channel_sub', 'כשמישהו מבקש להצטרף לקבוצה שאתה מנהל', 'When someone asks to join a group you run', 'Когда кто-то просит вступить в вашу группу', 'როცა ვინმე ითხოვს თქვენს ჯგუფში გაწევრიანებას'),
    ('app.push_row', 'התראה על בקשה חדשה', 'Alert on a new request', 'Уведомление о новом запросе', 'შეტყობინება ახალ მოთხოვნაზე'),
    ('app.push_row_off', 'כבויה · הבקשות יחכו כאן', 'Off · requests wait here', 'Выключено · запросы ждут здесь', 'გამორთულია · მოთხოვნები აქ დაელოდება'),
    ('app.push_row_on', 'להדליק', 'Turn on', 'Включить', 'ჩართვა'),
    ('app.push_blocked_sub', 'בקשה חדשה תחכה כאן', 'A new request will wait here', 'Новый запрос будет ждать здесь', 'ახალი მოთხოვნა აქ დაელოდება'),
    ('app.push_row_a11y', 'התראה על בקשה חדשה, כבויה. להדליק', 'Alert on a new request, off. Turn on', 'Уведомление о новом запросе выключено. Включить', 'შეტყობინება ახალ მოთხოვნაზე გამორთულია. ჩართვა'),
    ('app.push_handled', 'הבקשה כבר טופלה', 'This request was already handled', 'Этот запрос уже обработан', 'ეს მოთხოვნა უკვე განხილულია'),
    ('app.push_tile_n (plural)', '{n} בקשות מחכות', '{n} requests waiting', 'Ждут запросы: {n}', '{n} მოთხოვნა ელოდება'),
    ('app.push_tile_a11y (plural)', 'הקבוצה שלי, {n} בקשות מחכות לאישור', 'My group, {n} requests waiting for approval', 'Моя группа, запросов ждут подтверждения: {n}', 'ჩემი ჯგუფი, {n} მოთხოვნა დადასტურებას ელოდება'),
    ('app.push_dot_a11y (plural)', 'תפריט, {n} בקשות מחכות לך', 'Menu, {n} requests waiting for you', 'Меню, ждут запросы: {n}', 'მენიუ, {n} მოთხოვნა გელოდებათ'),
    ('app.push_dot_more', '9+', '9+', '9+', '9+'),
    ('app.push_tab_a11y (plural)', 'חברים, {n} בקשות מחכות', 'Members, {n} requests waiting', 'Участники, ждут запросы: {n}', 'წევრები, {n} მოთხოვნა ელოდება'),
]


def pu10():
    rows = ''.join('<tr><td style="direction: ltr; text-align: left; font-family: monospace; font-size: 12.5px">%s</td><td>%s</td><td style="direction: ltr; text-align: left">%s</td><td style="direction: ltr; text-align: left">%s</td><td style="direction: ltr; text-align: left">%s</td></tr>' % r for r in STR)
    return ('<div class="H HW" dir="rtl" style="width: 2000px; height: 1340px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">PU10 · מחרוזות</p><h2 style="margin: 6px 0 6px">כל הטקסט החדש, בארבע שפות (רוסית וגאורגית לבדיקת תוכן)</h2>'
            '<p class="cap" style="margin-bottom: 14px">מפתחות app.push_* מוצעים; לא נכנסו ל-i18n/strings.json. טקסט ההתראה עצמו נבנה בשרת בשפת המנהל, מאותם מפתחות. ריבוי דרך plurals בכל פלטפורמה. ״לא עכשיו״ ו״להגדרות״ קיימים (loc.ask_later, loc.denied_action_phone).</p>'
            '<style>.pus{border-collapse: collapse; width: 100%%; font-size: 14px; background: #fff} .pus td,.pus th{border: 1px solid rgba(14,34,51,.14); padding: 6px 10px; vertical-align: top; text-align: start} .pus th{background: #E9EEF4}</style>'
            '<table class="pus"><thead><tr><th>מפתח</th><th>עברית</th><th>English</th><th>Русский</th><th>ქართული</th></tr></thead><tbody>%s</tbody></table></div>' % rows)


DOT = [('איפה', 'מספר, לא נקודה ריקה: אותו מספר שעל אריח הקבוצה ועל ״חברים״, כך שהשביל אחד. על כפתור ״תפריט״ בסרגל התחתון, בפינה העליונה של סמל הרשת. 22 נקודות, בצבע ההדגשה (לא אדום: אדום הוא הקלטה ועזרה), עם טבעת בצבע הסרגל. 10 ומעלה: 9+.'),
       ('השביל', 'כפתור התפריט (PU11, PU12) → אריח הקבוצה עם המספר והשורה ״3 בקשות מחכות״ (PU13) → הקבוצה נפתחת על ״חברים״ עם המספר על הלשונית והתיבה למעלה (PU5). שתי לחיצות מהמסך הראשי.'),
       ('לא תלוי בהתראות', 'אותו מספר כשההתראות מותרות, כבויות או חסומות (PU11 מותרות, PU12 חסומות). המספר נקרא מהבקשות הממתינות בקבוצות שאני מנהל בהן, לפי חוקי השורות הקיימים; אין שדה חדש בשרת.'),
       ('מה מנקה אותה', 'כשאין יותר בקשה ממתינה: אישרתי או דחיתי את האחרונה (נעלם מיד), מנהל אחר טיפל (נעלם ברענון הבא של הקבוצה, ואם הייתי בתיבה, שורת מצב אחת ״הבקשה כבר טופלה״, PU14), המבקש ביטל, או שאני כבר לא מנהל. פתיחת התפריט לבד לא מנקה: זה לא ״נקרא״, זה ״מחכה לך״.'),
       ('לא מתנגש', 'נבדק מול צילומי המסך האמיתיים (sc3, 15.12): הסרגל התחתון רחוק מהפס העליון ומפס ״משותף עם…״ של המיקום החי (ראש המסך) וממתגי התמונה והמיקום (בצד ההתחלה). באריח: המספר על עיגול הסמל, ״+ מפגש״ בצד השני. ״הקבוצה על ההר״: לשורה של האריח למנהל עם בקשות יש קדימות על ״3 על ההר עכשיו״; מפגש עכשיו עדיין ראשון.'),
       ('קורא מסך', 'כפתור התפריט: ״תפריט, בקשה אחת מחכה לך״ / ״תפריט, 3 בקשות מחכות לך״. המספר עצמו מוסתר (נאמר במילים). כשהוא מופיע בזמן שהמסך פתוח: הכרזה שקטה אחת.'),
       ('תנועה', 'מופיע בהתרחבות של 150 מילישניות, בלי דופק ובלי הבהוב; ״הפחתת תנועה״: מופיע בלי תנועה.')]


def pu15():
    rows = ''.join('<div style="border-bottom: 1px solid rgba(14,34,51,.14); padding: 9px 0; display: flex; gap: 16px"><b style="width: 170px; flex: none; font-size: 15px">%s</b><span style="font-size: 14.5px; line-height: 1.5">%s</span></div>' % x for x in DOT)
    return ('<div class="H HW" dir="rtl" style="width: 1700px; height: 900px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">PU15 · הנקודה</p><h2 style="margin: 6px 0 6px">״משהו מחכה לך״, גלוי מהמסך הראשי</h2>'
            '<p class="cap" style="margin-bottom: 12px">ההמלצה: מספר (לא נקודה ריקה), כי אותו מספר ממשיך לאריח וללשונית ולא צריך לנחש כמה.</p>%s</div>' % rows)


BOARDS = [  # code, title, fn, fixed mode, lang
    ('PU1', 'השאלה · פעם אחת, אחרי ההחלטה הראשונה של המנהל (PU1)', pu1, None, 'he'),
    ('PU2', 'אחרי ״לא עכשיו״ · שורה שקטה בתיבת הבקשות (PU2)', pu2, None, 'he'),
    ('PU3', 'חסום בטלפון · הפעמון המחוק וההגדרות (PU3)', pu3, None, 'he'),
    ('PU5', 'לחיצה על ההתראה · ״חברים״, התיבה למעלה (PU5)', pu5, None, 'he'),
    ('PU6', 'התפריט · אריח הקבוצה סופר בקשות, גם בלי התראות (PU6)', pu6, 'night', 'he'),
    ('PU7', 'English · the tap lands on Members (PU7)', lambda: pu5('en'), None, 'en'),
    ('PU8', 'טקסט גדול · השאלה (PU8)', pu8, None, 'he'),
    ('PU11', 'הנקודה · ביום, בקשה אחת, התראות מותרות (PU11)', pu11, 'day', 'he'),
    ('PU12', 'הנקודה · בלילה, 3 בקשות, התראות חסומות: אותה נקודה (PU12)', pu12, 'night', 'he'),
    ('PU13', 'הנקודה מובילה · אריח הקבוצה (PU13)', pu13, 'night', 'he'),
    ('PU14', 'הנקודה נעלמת · הבקשה האחרונה טופלה (PU14)', pu14, None, 'he'),
]
WIDE = [('PU00', 'סיכום, המלצות ושאלות (PU00)', pu00, 1500, 900), ('PU4', 'ההתראה על המסך הנעול, ארבע שפות (PU4)', pu4, 1500, 900),
        ('PU9', 'קצוות ונגישות (PU9)', pu9, 1700, 860), ('PU10', 'מחרוזות בארבע שפות (PU10)', pu10, 2000, 1340),
        ('PU15', 'הנקודה: איפה, מה מנקה אותה, התנגשויות וקורא מסך (PU15)', lambda: pu15(), 1700, 900)]
MINE = [w[0] + '.dc.html' for w in WIDE] + [b[0] + '.dc.html' for b in BOARDS]


def write_canvas(src):
    j = json.load(open(src, encoding='utf8'))
    for fn in list(j['boards']):
        if j['boards'][fn].get('page') == PAGE: j['boards'].pop(fn)
    j['order'] = [f for f in j['order'] if f in j['boards']]
    j['notes'] = {k: v for k, v in j.get('notes', {}).items() if v.get('page') != PAGE}
    if not any(p['id'] == PAGE for p in j['pages']): j['pages'].append({'id': PAGE, 'name': PAGE_NAME})
    T = {b[0]: b[1] for b in BOARDS}; W = {w[0]: w for w in WIDE}
    place = [('PU00', 0, 0, 1500, 900, W['PU00'][1]), ('PU4', 1580, 0, 1500, 900, W['PU4'][1])]
    rows = [('1 · השאלה, רק למנהל', ['PU1', 'PU2', 'PU3', 'PU8']), ('2 · לחיצה, והסימון באפליקציה', ['PU5', 'PU7', 'PU6'])]
    y = 900 + 420
    for i, (name, codes) in enumerate(rows):
        j['notes']['push_t%d' % (i + 1)] = dict(kind='title1', maxW=1800, page=PAGE, x=0, y=y - 300, text=name)
        for k, c in enumerate(codes): place.append((c, 470 * k, y, 390, 844, T[c]))
        y += 844 + 520
    j['notes']['push_t4'] = dict(kind='title1', maxW=2200, page=PAGE, x=0, y=y - 300, text='3 · הנקודה: מהמסך הראשי עד התיבה')
    for k, c in enumerate(['PU11', 'PU12', 'PU13', 'PU14']): place.append((c, 470 * k, y, 390, 844, T.get(c, '')))
    place.append(('PU15', 1880, y, 1700, 900, W['PU15'][1]))
    y += 900 + 520
    j['notes']['push_t3'] = dict(kind='title1', maxW=2200, page=PAGE, x=0, y=y - 300, text='4 · קצוות, נגישות, מחרוזות')
    place.append(('PU9', 0, y, 1700, 860, W['PU9'][1])); place.append(('PU10', 1780, y, 2000, 1340, W['PU10'][1]))
    j['notes']['tpush'] = dict(kind='title1', maxW=3200, page=PAGE, x=0, y=-300, text='התראה למנהל על בקשה להצטרף: רק למנהל, בלי שמות, וסימון באפליקציה')
    for c, x, y_, w, h, t in place:
        j['boards'][c + '.dc.html'] = dict(x=x, y=y_, w=w, h=h, title=t, page=PAGE); j['order'].append(c + '.dc.html')
    open(os.path.join(OUT, 'canvas.json'), 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


def boards(src):
    G.BOARDS, G.WIDE = BOARDS, WIDE      # gl_boards' writers read these
    for code, t, fn, fx, lang in BOARDS:
        PB.phone(code + '.dc.html', t, fn(), night=fx == 'night', fixed=fx, lang=lang)
    for code, t, fn, w, h in WIDE: G.wide_html(code + '.dc.html', t, fn(), w, h)
    write_canvas(src)
    import subprocess
    tracked = set(subprocess.run(['git', 'ls-files', OUT], capture_output=True, text=True, cwd=ROOT).stdout.split())
    known = set(json.load(open(os.path.join(OUT, 'canvas.json'), encoding='utf8'))['boards'])
    for f in os.listdir(OUT):
        rel = os.path.relpath(os.path.join(OUT, f), ROOT)
        if f.endswith('.dc.html') and f not in known and rel not in tracked: os.remove(os.path.join(OUT, f))
    print('wrote', len(MINE), 'boards to', OUT)


def preview(out):
    G.MINE = MINE
    G.preview(out)


if __name__ == '__main__':
    a = sys.argv[1:] or ['boards']
    if a[0] == 'boards': boards(a[1])
    elif a[0] == 'preview': boards(a[2]); preview(a[1])
