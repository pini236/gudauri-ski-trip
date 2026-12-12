#!/usr/bin/env python3
"""Two items from Pini (27.11.2026), one canvas page "מסך האוכל והמפגש":
P.27: the food screen. The mountain behind the 396 high sheet is stuck (a scrim, no pan or zoom), so most of the places are
off screen. Three ways to free it: A a low sheet that rests as a peek and is dragged up (recommended), B a strip of cards
over a full-screen mountain, C a smaller fixed sheet. The tab always uses the live model (the picture cannot move).
P.28: "create a meetup" is hard to find. A a "+ מפגש" button on the group tile of the menu (recommended), B a strip for
the next meetup under the trip tile, C leave it and teach it with a one-time hint.
Boards FM00 (summary), FM1-FM10 (P.27), FM11-FM17 (P.28). Design only. Handoff: design/handoff/2026-11-30-redesign-food-map/.
Usage: python3 design/redesign/tools/fm_boards.py [canvas.json path] [--preview <dir> <assets dir>]"""
import os, sys, json
import ux_boards as UX
from ux_boards import ic, wb, li, PROJ, PB, G4, tile, avs, thumbs, trip_tile, LARI
import hn_boards as HN
import dk_boards as DK
import gap3_boards as G3
from gap3_boards import av
from peak_boards import pic, base

PAGE = 'foodmeet'
PAGE_NAME = 'מסך האוכל והמפגש (30.11)'
P_COMP = '<circle cx="12" cy="12" r="9"/><path d="M12 5.500 14.300 12h-4.600z" fill="currentColor" stroke="none"/><path d="M12 18.500 9.700 12h4.600z"/>'
P_ME = '<path d="M12 2.500v3M12 18.500v3M2.500 12h3M18.500 12h3"/><circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="2.200" fill="currentColor"/>'
P_LIST = '<path d="M8 6.500h12M8 12h12M8 17.500h12"/><circle cx="4.200" cy="6.500" r="1.100" fill="currentColor"/><circle cx="4.200" cy="12" r="1.100" fill="currentColor"/><circle cx="4.200" cy="17.500" r="1.100" fill="currentColor"/>'
P_SHARE = '<path d="M12 15V3.500M7.500 8 12 3.500 16.500 8"/><path d="M5 12.500V19a1.500 1.500 0 0 0 1.500 1.500h11A1.500 1.500 0 0 0 19 19v-6.500"/>'

FCSS = """
.H .rnd{position:absolute;width:48px;height:48px;border-radius:50%;display:flex;align-items:center;justify-content:center;padding:0;z-index:2}
.H .rnd.on{background:var(--acc);color:var(--onacc);border-color:transparent}
.H .you{position:absolute;width:18px;height:18px;border-radius:50%;background:#2F7BFF;border:3px solid #fff;box-sizing:border-box;transform:translate(-50%,-50%);box-shadow:0 0 0 10px rgba(47,123,255,.22),0 2px 6px rgba(0,0,0,.35);z-index:2}
.H .pn{position:absolute;height:24px;border-radius:12px;padding:0 9px;font-size:12px;font-weight:700;display:flex;align-items:center;white-space:nowrap;background:var(--glass);color:var(--ink);border:1px solid var(--line);transform:translate(16px,-50%);z-index:2;direction:ltr}
.H .pn.lf{transform:translate(calc(-100% - 16px),-50%)}
.H .fade{position:absolute;left:0;right:0;bottom:0;height:34px;background:linear-gradient(to bottom,transparent,var(--bg));pointer-events:none}
.H .fcards{position:absolute;left:0;right:0;bottom:22px;display:flex;gap:10px;padding:0 16px;overflow:hidden;z-index:2}
.H .fcard{flex:none;width:282px;border-radius:22px;padding:12px 14px;box-sizing:border-box;display:flex;flex-direction:column;gap:10px}
.H .fcard.on{box-shadow:0 0 0 2px var(--acc),0 10px 30px rgba(10,25,45,.25)}
.H .fbar{position:absolute;left:12px;right:12px;bottom:170px;display:flex;align-items:center;gap:8px;z-index:2}
.H .fchip{height:44px;border-radius:22px;padding:0 14px;font-size:14px;font-weight:500;display:inline-flex;align-items:center;gap:6px;white-space:nowrap}
.H .fchip.on{background:var(--ink);color:var(--bg);font-weight:700;border-color:transparent}
.H .mplus{height:36px;border-radius:18px;padding:0 12px 0 10px;background:var(--acc);color:var(--onacc);font-size:13.5px;font-weight:700;display:inline-flex;align-items:center;gap:4px;white-space:nowrap}
.H .tl .te.pl2{top:10px;inset-inline-end:10px}
.H .mstrip{display:flex;align-items:center;gap:12px;border-radius:22px;background:var(--tile);border:1px solid var(--line);padding:10px 12px 10px 14px;min-height:64px;box-sizing:border-box;text-align:start}
.H .mstrip .ti{width:36px;height:36px;border-radius:50%;background:var(--tint);color:var(--acc);display:flex;align-items:center;justify-content:center;flex:none}
.H .mstrip .tm{font-size:22px;font-weight:800;font-variant-numeric:tabular-nums;line-height:1}
"""
G4.MB.CSS = G4.MB.CSS + FCSS

M = UX.PLACES_M            # the nine places on the mountain (site/data/places.json)
V = UX.PLACES_V
EN_KIND = {'food': 'Food', 'cafe': 'Café'}


# ---------------------------------------------------------------- the camera
def cam(cx, cy, s, sy, bottom):
    """the mountain under a camera: hero point (cx, cy) shown at (195, sy), scale s; clamped so the picture covers 0..bottom"""
    tx = min(0, max(390 - 390 * s, 195 - cx * s))
    ty = min(0, max(bottom - 844 * s, sy - cy * s))
    return tx, ty, s


def mtn(c, light=('morning', 'night')):
    tx, ty, s = c
    return ('<div style="position: absolute; left: 0; top: 0; width: 390px; height: 844px; transform-origin: 0 0; transform: translate(%.0fpx,%.0fpx) scale(%g)">%s</div>'
            % (tx, ty, s, pic('hero', *light) + base('hero', cabins=True)))


def scr(c, x, y):
    tx, ty, s = c
    return x * s + tx, y * s + ty


def ico(r, n):
    return ic(UX.P_FOOD if r['kind'] == 'food' else UX.P_CAFE, n, 2)


def pins(c, rows, bottom, sel=None, names=False, spread=True):
    pos = UX.spread(rows) if spread and c[2] == 1 else [(r['x'], r['y']) for r in rows]
    o = ''
    for i, r in enumerate(rows):
        x, y = scr(c, *pos[i])
        if not (10 < x < 380 and 60 < y < bottom - 14):
            continue
        s = r is sel
        o += '<span class="pm %s %s" style="left: %.0fpx; top: %.0fpx">%s</span>' % (r['kind'], 'sel' if s else '', x, y, ico(r, 22 if s else 14))
        if names or s:
            o += '<span class="pn%s" style="left: %.0fpx; top: %.0fpx">%s</span>' % (' lf' if x > 195 else '', x, y, r['name'])
    return o


def you(c, x=212, y=422):
    sx, sy = scr(c, x, y)
    return '<span class="you" style="left: %.0fpx; top: %.0fpx"></span>' % (sx, sy)


# ---------------------------------------------------------------- texts
def where(r, L):
    if L == 'en':
        if r['end'] == 'slope':
            return 'On the run, by the %s lift' % r['lift']
        return 'By the %s station of %s' % ('top' if r['end'] == 'top' else 'bottom', r['lift'])
    return UX.where(r)


def row(r, L='he', sel=False):
    k = EN_KIND[r['kind']] if L == 'en' else UX.HEK[r['kind']]
    w = where(r, L) if L == 'en' else UX.where(r)
    return ('<button class="pl %s"><span class="pi %s">%s</span><span class="c"><b>%s</b><span>%s · %s</span></span><span class="e">%s</span></button>'
            % ('sel' if sel else '', r['kind'], ico(r, 19), r['name'], k, w, ic(UX.P_CHV if L == 'he' else UX.P_BACK, 16, 2)))


def seg(L='he', vill=False):
    a, b = ('In the village', 'On the mountain') if L == 'en' else ('בכפר', 'על ההר')
    return '<div class="seg"><button class="%s">%s · %d</button><button class="%s">%s · %d</button></div>' % (
        'on' if vill else '', a, len(V), '' if vill else 'on', b, len(M))


def top_ctl(L='he', me=False):
    """the top of the screen: back at the start, the compass at the end; no top pill on this screen"""
    b = 'Back' if L == 'en' else 'חזרה'
    return ('<button class="bk glass" aria-label="%s">%s</button>' % (b, ic(UX.P_BACK, 20, 2))
            + '<button class="rnd glass" aria-label="%s" style="top: 50px; inset-inline-end: 12px">%s</button>' % ('North up' if L == 'en' else 'צפון למעלה', ic(P_COMP, 22, 1.8)))


def me_btn(bottom, L='he', on=False):
    """where-am-I rides on the sheet's top edge, at the end side, and moves with it"""
    return '<button class="rnd glass %s" aria-label="%s" style="bottom: %dpx; inset-inline-end: 12px">%s</button>' % (
        'on' if on else '', 'Where am I' if L == 'en' else 'איפה אני', bottom + 12, ic(P_ME, 22, 2))


def sheet(h, inner):
    return '<div class="usheet glass" style="height: %dpx; padding: 10px 16px 0; gap: 10px; overflow: hidden; z-index: 3"><div class="grab"></div>%s</div>' % (h, inner)


def head(L='he'):
    return '<span class="ttl">%s</span>' % ('Food and drink' if L == 'en' else 'אוכל ושתייה') + seg(L)


def card(r, L='he', more=None):
    k = EN_KIND[r['kind']] if L == 'en' else UX.HEK[r['kind']]
    o = ('<div style="display: flex; align-items: center; gap: 12px; min-height: 56px"><span class="pl" style="min-height: 0"><span class="pi %s" style="width: 44px; height: 44px">%s</span></span>'
         '<span style="display: flex; flex-direction: column; gap: 1px; min-width: 0"><b style="font-size: 21px; font-weight: 700; direction: ltr; unicode-bidi: isolate; text-align: start; width: max-content">%s</b>'
         '<span class="sub">%s · %s</span></span>'
         '<button class="xb" aria-label="%s" style="margin-inline-start: auto; width: 44px; height: 44px; display: flex; align-items: center; justify-content: center">%s</button></div>'
         '<div style="display: flex; gap: 8px"><button class="pri" style="display: flex; align-items: center; justify-content: center; gap: 8px">%s %s</button>'
         '<button class="sec" style="flex: none; display: flex; align-items: center; gap: 6px">%s %s</button></div>'
         % (r['kind'], ico(r, 23), r['name'], k, where(r, L), 'Close' if L == 'en' else 'סגירה', ic(UX.P_X, 20, 2),
            ic(UX.P_NAV, 19, 2), 'Navigate' if L == 'en' else 'ניווט', ic(P_SHARE, 18, 2), 'Share' if L == 'en' else 'שיתוף'))
    return o


# ---------------------------------------------------------------- P.27, option A: the peek
PEEK = 214
FIT = cam(195, 470, 1, 380, 844 - PEEK)          # all nine pins above the peek


def a_open(L='he', light=('morning', 'night')):
    b = 844 - PEEK
    o = mtn(FIT, light) + pins(FIT, M, b) + top_ctl(L) + me_btn(PEEK, L)
    return o + sheet(PEEK, head(L) + '<div style="position: relative">%s%s<span class="fade"></span></div>' % (row(M[1], L), row(M[2], L)))


def a_near(L='he'):
    """where-am-I pressed: the camera frames you and the nearest places, the list is sorted by distance; names on the pins"""
    c = cam(230, 450, 1.7, 330, 844 - PEEK)
    near = sorted(M, key=lambda r: (r['x'] - 212) ** 2 + (r['y'] - 422) ** 2)
    o = mtn(c) + pins(c, M, 844 - PEEK, names=True, spread=False) + you(c) + top_ctl(L) + me_btn(PEEK, L, on=True)
    return o + sheet(PEEK, head(L) + '<div style="position: relative">%s%s<span class="fade"></span></div>' % (row(near[0], L), row(near[1], L)))


def a_sel(L='he', i=0):
    r = M[i]
    h = 176
    c = cam(r['x'], r['y'], 1.5, (844 - h) / 2 + 20, 844 - h)
    o = mtn(c) + pins(c, M, 844 - h, sel=r, spread=False) + top_ctl(L) + me_btn(h, L)
    return o + sheet(h, card(r, L))


def a_half(L='he'):
    """dragged up to the list: the camera does not move; pins under the sheet are hidden; the mountain above still moves"""
    h = 452
    c = cam(250, 300, 1, 200, 844 - h)
    o = mtn(c) + pins(c, M, 844 - h) + top_ctl(L) + me_btn(h, L)
    return o + sheet(h, head(L) + '<div style="display: flex; flex-direction: column">%s</div>' % ''.join(row(x, L) for x in M[:5]))


# ---------------------------------------------------------------- option B: cards over a full-screen mountain
def b_cards(i=1, L='he'):
    r = M[i]
    c = cam(r['x'], r['y'], 1.35, 360, 844)
    o = mtn(c) + pins(c, M, 640, sel=r, spread=False) + top_ctl(L) + '<button class="rnd glass" aria-label="איפה אני" style="top: 108px; inset-inline-end: 12px">%s</button>' % ic(P_ME, 22, 2)
    o += ('<div class="fbar"><button class="fchip glass">בכפר · %d</button><button class="fchip on">על ההר · %d</button>'
          '<button class="fchip glass" style="margin-inline-start: auto">%s רשימה</button></div>' % (len(V), len(M), ic(P_LIST, 18, 2)))
    cards = ''
    for j in (i, i + 1, i + 2):
        x = M[j]
        cards += ('<div class="fcard glass %s"><div style="display: flex; align-items: center; gap: 10px"><span class="pl" style="min-height: 0"><span class="pi %s">%s</span></span>'
                  '<span style="display: flex; flex-direction: column; min-width: 0"><b style="font-size: 17px; direction: ltr; unicode-bidi: isolate; text-align: start">%s</b>'
                  '<span class="sub" style="font-size: 12.5px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis">%s · %s</span></span></div>'
                  '<div style="display: flex; gap: 8px"><button class="pri" style="height: 44px; font-size: 15px; display: flex; align-items: center; justify-content: center; gap: 6px">%s ניווט</button>'
                  '<button class="sec" style="height: 44px; flex: none" aria-label="שיתוף">%s</button></div></div>'
                  % ('on' if j == i else '', x['kind'], ico(x, 19), x['name'], UX.HEK[x['kind']], UX.where(x), ic(UX.P_NAV, 17, 2), ic(P_SHARE, 18, 2)))
    return o + '<div class="fcards">%s</div>' % cards


# ---------------------------------------------------------------- option C: a smaller fixed sheet
def c_fixed():
    h = 300
    c = cam(230, 420, 1, 290, 844 - h)
    o = mtn(c) + pins(c, M, 844 - h) + top_ctl() + me_btn(h)
    return o + '<div class="usheet glass" style="height: %dpx; padding: 16px 16px 0; gap: 10px; overflow: hidden; z-index: 3">%s<div style="position: relative">%s%s<span class="fade"></span></div></div>' % (
        h, head(), row(M[1]), row(M[2]))


# ---------------------------------------------------------------- P.28: the meetup in the menu
def menu_t(variant='A', state='meet', L='he'):
    """the menu sheet with the meetup entry. state: meet (a meetup is set), none (a group, no meetup), guest (no group)"""
    he = L == 'he'
    plus = '<span class="mplus" role="button" aria-label="%s">%s %s</span>' % ('New meetup' if not he else 'מפגש חדש', ic(UX.P_PLUS, 15, 2.4), 'Meetup' if not he else 'מפגש')
    if state == 'meet':
        gl = 'נפגשים 13:00 · <bdi>Goodaura</bdi>' if he else 'Meet 13:00 · Goodaura'
    elif state == 'none':
        gl = '6 חברים · אין מפגש קרוב' if he else '6 friends · no meetup yet'
    else:
        gl = 'הזמנת חברים לטיול' if he else 'Invite your friends'
    gt = 'הקבוצה שלי' if he else 'My group'
    if variant == 'A' and state != 'guest':
        g = ('<button class="tl"><span class="ti">%s</span><span class="te pl2">%s</span><span><span class="tt" style="display: block">%s</span><span class="ts" style="display: block">%s</span></span></button>'
             % (ic(UX.P_PPL, 20), plus, gt, gl))
    else:
        g = tile(UX.P_PPL, gt, gl, avs(['נועה', 'איתי', 'דנה', 'יואב']) if state == 'meet' else '')
    n = len(V) + len(M)
    if he:
        tiles = [tile(UX.P_PASS, 'כרטיס סקי', '4 ימים · 390 ' + LARI), g,
                 tile(UX.P_FOOD, 'אוכל ושתייה', '%d מקומות, בכפר ועל ההר' % n), tile(UX.P_GAME, 'משחקים', '5 משחקים · גם בלי קליטה', thumbs(['merge', 'descent', 'snowball'])),
                 tile(UX.P_TRK, 'הימים שלי', '3 ימים · 41 ק״מ'), tile(UX.P_GOND, 'רכבלים ומזג אוויר', '11 מתוך 14 פתוחים · <bdi>−7°</bdi>')]
        foot = ('חשבון', 'הגדרות', 'עברית')
    else:
        tiles = [tile(UX.P_PASS, 'Ski pass', '4 days · 390 ' + LARI), g,
                 tile(UX.P_FOOD, 'Food and drink', '%d places' % n), tile(UX.P_GAME, 'Games', '5 games · work offline', thumbs(['merge', 'descent', 'snowball'])),
                 tile(UX.P_TRK, 'My ski days', '3 days · 41 km'), tile(UX.P_GOND, 'Lifts and weather', '11 of 14 open · <bdi>−7°</bdi>')]
        foot = ('Account', 'Settings', 'English')
    strip = ''
    if variant == 'B' and state != 'guest':
        if state == 'meet':
            strip = ('<button class="mstrip"><span class="ti">%s</span><span style="display: flex; flex-direction: column; gap: 3px; min-width: 0">'
                     '<span style="font-size: 12.5px; font-weight: 700; color: var(--ink2)">המפגש הבא · בעוד 42 דק׳</span>'
                     '<span style="display: flex; align-items: baseline; gap: 8px"><span class="tm">13:00</span><b style="font-size: 15px; direction: ltr">Goodaura</b></span></span>'
                     '<span style="margin-inline-start: auto">%s</span></button>' % (ic(UX.P_PIN, 20), plus))
        else:
            strip = ('<button class="mstrip"><span class="ti">%s</span><span style="display: flex; flex-direction: column; gap: 2px"><b style="font-size: 16px">מפגש</b>'
                     '<span style="font-size: 12.5px; color: var(--ink2)">תחנה, שעה, ושולחים לקבוצה</span></span><span style="margin-inline-start: auto">%s</span></button>' % (ic(UX.P_PIN, 20), plus))
    f = ('<div class="foot"><button>%s%s</button><button>%s%s</button><button>%s%s</button></div>'
         % ((av('נ', 's').replace('margin-inline-start:-8px', '') if state != 'guest' and he else ic(G3.P_USER, 18)), foot[0], ic(G3.P_GEAR, 18), foot[1], ic(G3.P_GLOBE, 18), foot[2]))
    return ('<div class="usheet glass" role="dialog" aria-label="%s"><div class="grab"></div>%s%s<div class="tg2">%s</div>%s</div>'
            % ('Menu' if not he else 'תפריט', trip_tile('trip', L), strip, ''.join(tiles), f))


def menu_scr(variant='A', state='meet', L='he'):
    return UX.mountain() + UX.veil(0, 844, 'rgba(40,62,110,.22)') + menu_t(variant, state, L)


def c_hint():
    """C: the menu stays; the first time the group sheet opens, one hint on "מפגש חדש" (the hints' bubble and ring)"""
    o = UX.group()
    o += HN.ring(12, 772, 366, 60, 30)
    o += HN.bubble('כאן קובעים מפגש: תחנה ושעה, וכל הקבוצה מקבלת.', 'down', 190, 'right', right=16, bottom=844 - 758)
    return o


def phones():
    return {
        'FM1.dc.html': ('P.27 · א (מומלץ): נפתח על כל המקומות, הגיליון נמוך', a_open(), None),
        'FM2.dc.html': ('P.27 · א: "איפה אני", המקומות הקרובים עם שמות', a_near(), 'night'),
        'FM3.dc.html': ('P.27 · א: בחירת מקום, המצלמה ממרכזת אותו', a_sel('he', 2), None),
        'FM4.dc.html': ('P.27 · א: גוררים למעלה לרשימה', a_half(), 'night'),
        'FM5.dc.html': ('P.27 · ב: כרטיסים מעל ההר', b_cards(1), None),
        'FM6.dc.html': ('P.27 · ב: בלילה, כרטיס אחר', b_cards(3), 'night'),
        'FM7.dc.html': ('P.27 · ג: גיליון קבוע וקטן', c_fixed(), None),
        'FM8.dc.html': ('P.27 · ג: בלילה', c_fixed(), 'night'),
        'FM9.dc.html': ('P.27 · A in English, opening', a_open('en'), None),
        'FM10.dc.html': ('P.27 · A in English, a place chosen, night', a_sel('en', 1), 'night'),
        'FM11.dc.html': ('P.28 · א (מומלץ): "+ מפגש" באריח הקבוצה', menu_scr('A', 'meet'), None),
        'FM12.dc.html': ('P.28 · א: אין מפגש קרוב, בלילה', menu_scr('A', 'none'), 'night'),
        'FM13.dc.html': ('P.28 · א: אורח, בלי קבוצה', menu_scr('A', 'guest'), None),
        'FM14.dc.html': ('P.28 · ב: פס "המפגש הבא" מתחת לטיול', menu_scr('B', 'meet'), None),
        'FM15.dc.html': ('P.28 · ב: אין מפגש קרוב, בלילה', menu_scr('B', 'none'), 'night'),
        'FM16.dc.html': ('P.28 · ג: בלי שינוי, רמז פעם אחת', c_hint(), None),
        'FM17.dc.html': ('P.28 · A in English', menu_scr('A', 'meet', 'en'), 'night'),
    }


HB = 1000


def fm00():
    p27 = li('<b>היום:</b> גיליון בגובה 396 (כמעט חצי מסך) מעל הר שאי אפשר להזיז; רק מקומות שנופלים ברצועה שמעל הגיליון מקבלים סיכה.',
             '<b>א (מומלץ): הגיליון נח נמוך (214), גוררים אותו למעלה לרשימה.</b> בפתיחה המצלמה ממסגרת את כל המקומות מעל הגיליון; אחר כך ההר חופשי: הזזה, צביטה, סיבוב. הסיכות זזות עם ההר. (FM1, FM4)',
             '<b>בוחרים שורה או סיכה:</b> המצלמה גולשת אל המקום ומעמידה אותו באמצע החלק הפנוי; הגיליון הופך לכרטיס המקום עם ניווט ושיתוף. X חוזר לרשימה. (FM3)',
             '<b>"איפה אני":</b> כפתור עגול על הקצה העליון של הגיליון, זז איתו. ממסגר אותך ואת הקרובים, מוסיף שמות לסיכות וממיין את הרשימה לפי מרחק. (FM2)',
             '<b>ב: כרטיסים על הר במסך מלא</b> (כמו המדף). מחליקים כרטיס, ההר עף אליו. יפה, אבל 9 כרטיסים בשורה ו-16 בכפר קשים לסריקה; רשימה רק בכפתור. (FM5, FM6)',
             '<b>ג: גיליון קבוע של 300.</b> הכי פשוט, אבל לא פותר: נשאר מעט הר ומעט רשימה. (FM7, FM8)')
    q3 = li('<b>תמונה או חי:</b> בלשונית "על ההר" תמיד החי, לפי כלל "חי לרגע" (Z05): התמונה לא זזה, ומקומות מעבר לרכס (<bdi>Truso</bdi>, <bdi>Kobi</bdi>) לא נמצאים בה. סוגרים את המסך, וחוזרים לתמונה אם היא הייתה הבחירה.',
            '<b>הפקדים:</b> חזרה בפינה העליונה בצד ההתחלה; מצפן בצד הסוף (נגיעה מחזירה צפון למעלה); "איפה אני" על הגיליון. מתג תמונה/חי, תגית <bdi>Kobi</bdi> והפס העליון לא מופיעים במסך הזה, כך שהחזרה לא יושבת על כלום.',
            '<b>"בכפר":</b> נשאר תמונת הכפר שאושרה (FD). באפליקציה הלשונית מראה 0 ו"על ההר" 25, בעוד שבנתונים 16 בכפר ו-9 על ההר: לבדוק בבנייה.')
    p28 = li('<b>היום:</b> קובעים מפגש משלושה מקומות (גיליון התחנה "נפגשים כאן", לשונית המפגשים בגיליון הקבוצה, סיכת "מפגש" בכפר), ואף אחד מהם לא בתפריט.',
             '<b>א (מומלץ): כפתור "+ מפגש" באריח "הקבוצה שלי".</b> שורת האריח כבר מראה את המפגש הבא; הכפתור פותח ישר את קביעת המפגש (תחנה, שעה, שיתוף; <bdi>LiveMeet</bdi>, בלי תכונות חדשות). שאר האריח פותח את הקבוצה כמו היום. בלי אריח שביעי. (FM11, FM12)',
             '<b>אורח (בלי קבוצה):</b> אין כפתור; מפגש הוא של קבוצה. האריח נשאר "הזמנת חברים לטיול" ופותח את שער הקבוצה. (FM13)',
             '<b>ב: פס "המפגש הבא" מתחת לטיול:</b> בולט מאוד, אבל מוסיף 74 לגובה התפריט ומכפיל את המידע שכבר באריח. (FM14, FM15)',
             '<b>ג: בלי שינוי, ורמז אחד בפעם הראשונה שגיליון הקבוצה נפתח.</b> הכי זול, אבל מי שלא נכנס לקבוצה לא יראה. (FM16)')
    asks = ''.join('<p class="q"><span class="qn">%d</span><span>%s</span></p>' % (i + 1, t) for i, t in enumerate([
        '<b>P.27:</b> גיליון נמוך שגוררים למעלה, וההר חופשי מעליו (א)? (כן)',
        '<b>P.27:</b> בלשונית "על ההר" תמיד החי, גם למי שבחר תמונה, וחוזרים לתמונה ביציאה? (כן)',
        '<b>P.27:</b> במסך הזה בלי מתג תמונה/חי ובלי הפס העליון; חזרה, מצפן ו"איפה אני" בלבד? (כן)',
        '<b>P.28:</b> כפתור "+ מפגש" באריח הקבוצה (א)? (כן)']))
    inner = ('<p class="sec">P.27 ו-P.28 · 30.11.2026 · ממתין לפיני</p>'
             '<h1>ההר זז מאחורי האוכל, והמפגש במרחק נגיעה מהתפריט</h1>'
             '<div class="rowx" style="align-items: stretch"><div class="card" style="flex: 1.2"><h2>P.27 · מסך האוכל: להזיז את ההר</h2>%s</div>'
             '<div class="card" style="flex: 1"><h2>P.27 · תמונה או חי, הפקדים והכפר</h2>%s</div></div>'
             '<div class="rowx" style="align-items: stretch; margin-top: 16px"><div class="card" style="flex: 1.2"><h2>P.28 · לקבוע מפגש</h2>%s</div>'
             '<div class="card" style="flex: 1"><h2>לפיני</h2>%s</div></div>'
             '<p class="cap">טקסטים חדשים לתוכן אחרי האישור: "מפגש" (הכפתור), "מפגש חדש" (קורא מסך), "אין מפגש קרוב", "צפון למעלה" (קורא מסך). השאר קיים. '
             'ההר בלוחות מצויר על התמונה במקום החי, באותה מצלמה. המצלמה של ההר כשגיליון פתוח היא ממשק <span dir="ltr">Stage</span> משותף: לארכיטקט לפני קוד. '
             'נבדק בכלי העיצוב, לא בטלפון. המסירה: <span dir="ltr">design/handoff/2026-11-30-redesign-food-map/</span>.</p>' % (p27, q3, p28, asks))
    wb('FM00-FoodMeet.dc.html', 'מסך האוכל והמפגש', 1280, HB, inner)


FILES = ['FM00-FoodMeet.dc.html'] + ['FM%d.dc.html' % i for i in range(1, 18)]


def write_canvas(cj):
    j = json.load(open(cj, encoding='utf8'))
    for fn in FILES: j['boards'].pop(fn, None)
    j['order'] = [f for f in j['order'] if f not in FILES]
    T = phones()
    place = [('FM00-FoodMeet.dc.html', 0, 0, 1280, HB, 'P.27 ו-P.28: מה ולמה')]
    for k, fn in enumerate(FILES[1:11]):
        place.append((fn, 470 * k, HB + 160, 390, 844, T[fn][0]))
    for k, fn in enumerate(FILES[11:]):
        place.append((fn, 470 * k, HB + 160 + 844 + 200, 390, 844, T[fn][0]))
    for fn, x, y, w, h, t in place:
        code = fn.split('.dc.html')[0].split('-')[0]
        j['boards'][fn] = dict(x=x, y=y, w=w, h=h, title='%s (%s)' % (t, code), page=PAGE)
        j['order'].append(fn)
    if not any(pg['id'] == PAGE for pg in j['pages']):
        j['pages'].insert(0, dict(id=PAGE, name=PAGE_NAME))
    j['notes']['t' + PAGE] = dict(kind='title1', maxW=2800, page=PAGE, x=0, y=-300, text='מסך האוכל: להזיז את ההר · ולקבוע מפגש מהתפריט')
    j['launch'] = dict(view='canvas', page=PAGE)
    open(cj, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


def main():
    args = sys.argv[1:]
    pv = None
    if '--preview' in args:
        i = args.index('--preview'); pv = (args[i + 1], args[i + 2]); del args[i:i + 3]
    cj = args[0] if args else os.path.join(PROJ, 'canvas.json')
    T = phones()
    for fn, v in T.items():
        PB.phone(fn, v[0], v[1], night=v[2] == 'night', lang='en' if 'English' in v[0] else 'he', fixed=v[2])
    fm00()
    write_canvas(cj)
    if pv:
        keep = DK.FILES; DK.FILES = FILES; DK.preview(*pv); DK.FILES = keep
    print('ok', cj)


if __name__ == '__main__':
    main()
