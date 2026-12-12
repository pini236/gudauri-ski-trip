#!/usr/bin/env python3
"""The iPhone adaptation (30.11.2026, big task 1, decision 91): boards only where the iPhone is a different platform.
The approved Android look is not redrawn; these boards say how it behaves on iOS: sheets and detents, the edge back
swipe, haptics and the long-press name, the Live Activity and the Dynamic Island, Dynamic Type, system controls, links,
safe areas, and the run profile in right-to-left. One canvas page "iPhone: התאמות", boards IP00 (summary and questions)
and IP1 onward. iPhone frame 393 x 852 (iPhone 15/16 Pro): Dynamic Island 126 x 37 at 11, safe area 59 top and 34
bottom, display corner radius 55. No fake status bar (CONVENTIONS), except the lock screen clock on the lock boards.
Design only. Handoff: design/handoff/2026-11-30-ios-adaptation/ (one part-*.md per topic).
Usage: python3 design/redesign/tools/ip_boards.py [canvas.json path] [--preview <dir> <assets dir>]"""
import os, sys, json, re
import rn_boards as RN
from rn_boards import SV, DK, UX, ic, li, PROJ, PB, G4, SL
import tp_boards as TP
import rc_boards as RC
import b10_boards as B10
import gap3_boards as G3
import mtn_boards as MB
from v56_boards import wb
from peak_boards import pic, base, sign

PAGE = 'iphone'
PAGE_NAME = 'iPhone: התאמות (30.11)'
W, H = 393, 852
K = H / 844                      # the 390 x 844 Android scene, scaled to cover the iPhone screen
TOP_DY, BOT_DY = 12, -12         # the overlays: below the Dynamic Island, above the home indicator

ICSS = """
.H .di{position:absolute;top:11px;left:50%;width:126px;height:37px;margin-left:-63px;border-radius:19px;background:#000;z-index:60}
.H .hi{position:absolute;bottom:8px;left:50%;width:134px;height:5px;margin-left:-67px;border-radius:3px;background:var(--ink);opacity:.82;z-index:60}
.H .hi.w{background:#fff;opacity:.9}
.H .lay{position:absolute;left:0;width:393px;height:852px}
.H .isheet{position:absolute;left:8px;right:8px;bottom:8px;border-radius:28px 28px 47px 47px;padding:6px 16px 26px;box-sizing:border-box;display:flex;flex-direction:column;gap:10px;z-index:5}
.H .isheet>*{flex-shrink:0}
.H .isheet.full{left:0;right:0;bottom:0;border-radius:28px 28px 0 0;padding-bottom:34px}
.H .igrab{width:36px;height:5px;border-radius:2.5px;background:var(--ink2);opacity:.42;margin:0 auto 2px}
.H .ann{position:absolute;z-index:70;height:22px;padding:0 8px;border-radius:11px;background:#6B3FD4;color:#fff;font-size:11.5px;font-weight:700;display:inline-flex;align-items:center;white-space:nowrap;box-shadow:0 2px 8px rgba(40,20,100,.3);direction:rtl}
.H .ann.en{direction:ltr}
.H .gd{position:absolute;left:0;right:0;height:0;border-top:1.5px dashed rgba(107,63,212,.9);z-index:65}
.H .gdv{position:absolute;top:0;bottom:0;width:0;border-left:1.5px dashed rgba(107,63,212,.9);z-index:65}
.H .zone{position:absolute;z-index:64;background:rgba(107,63,212,.16);border:1.5px dashed rgba(107,63,212,.75);box-sizing:border-box}
.H .trace{position:absolute;z-index:66;overflow:visible}
.H .dimv{position:absolute;inset:0;background:rgba(8,16,30,.34);z-index:4}
.H .night .dimv{background:rgba(0,0,0,.5)}
/* system pieces (drawn in the system's own look, not ours) */
.H .sys{font-family:-apple-system,'SF Pro Text','Heebo',system-ui,sans-serif}
.H .alert{position:absolute;left:50%;top:50%;width:270px;margin-left:-135px;transform:translateY(-50%);border-radius:14px;background:rgba(242,242,247,.9);-webkit-backdrop-filter:blur(30px);backdrop-filter:blur(30px);color:#000;text-align:center;z-index:30;overflow:hidden}
.H .night .alert{background:rgba(44,44,46,.92);color:#fff}
.H .alert .at{padding:19px 16px 15px;display:flex;flex-direction:column;gap:4px}
.H .alert b{font-size:17px;font-weight:600;line-height:1.3}
.H .alert span{font-size:13px;line-height:1.35}
.H .alert .ab{display:block;height:44px;line-height:44px;border-top:.5px solid rgba(60,60,67,.36);font-size:17px;color:#007AFF;width:100%}
.H .night .alert .ab{color:#0A84FF;border-top-color:rgba(84,84,88,.6)}
.H .alert .ab.b{font-weight:600}
.H .kb{position:absolute;left:0;right:0;bottom:0;height:291px;background:#D1D3D9;z-index:20;padding:8px 3px 0;box-sizing:border-box;direction:ltr}
.H .night .kb{background:#2B2B2D}
.H .kb .kr{display:flex;justify-content:center;gap:6px;margin-bottom:11px}
.H .kb .kk{width:33px;height:42px;border-radius:5px;background:#fff;box-shadow:0 1px 0 rgba(0,0,0,.3);display:flex;align-items:center;justify-content:center;font-size:22px;color:#000}
.H .night .kb .kk{background:#6B6B6B;color:#fff;box-shadow:0 1px 0 rgba(0,0,0,.6)}
.H .kb .kk.kg{background:#ABB0BA;font-size:15px}
.H .night .kb .kk.kg{background:#464646}
.H .kb .kk.kw{width:46px}.H .kb .kk.ksp{width:182px;font-size:16px}.H .kb .kk.kret{width:88px;font-size:16px;background:#007AFF;color:#fff}
.H .wheel{position:relative;height:216px;display:flex;justify-content:center;gap:6px;direction:ltr;font-variant-numeric:tabular-nums}
.H .wheel .col{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:0;width:80px}
.H .wheel .col span{height:34px;line-height:34px;font-size:21px;color:var(--ink2);opacity:.55}
.H .wheel .col span.n1{opacity:.8}
.H .wheel .col b{height:36px;line-height:36px;font-size:22px;font-weight:400}
.H .wheel .band{position:absolute;left:10px;right:10px;top:90px;height:36px;border-radius:9px;background:var(--line);z-index:-1}
.H .cal{display:flex;flex-direction:column;gap:6px}
.H .cal .mh{display:flex;align-items:center;gap:6px;font-size:17px;font-weight:600;height:44px}
.H .cal .g{display:grid;grid-template-columns:repeat(7,1fr);row-gap:4px;text-align:center;font-variant-numeric:tabular-nums}
.H .cal .g i{font-style:normal;font-size:13px;font-weight:600;color:var(--ink2);height:22px}
.H .cal .g span{height:42px;line-height:42px;font-size:20px}
.H .cal .g span.on{width:42px;margin:0 auto;border-radius:50%;background:var(--acc);color:var(--onacc);font-weight:600}
.H .cal .g span.td{color:var(--acc);font-weight:600}
.H .cal .g span.dim{color:var(--ink2);opacity:.45}
/* the lock screen and the Live Activity */
.H .lock{position:absolute;inset:0;background:#0B1220}
.H .lock .wall{position:absolute;left:0;top:0;width:393px;height:852px;filter:blur(3px) brightness(.62) saturate(1.1);transform:scale(1.04)}
.H .lkdt{position:absolute;top:76px;left:0;right:0;text-align:center;color:#fff;font-size:19px;font-weight:600;opacity:.92}
.H .lkclk{position:absolute;top:96px;left:0;right:0;text-align:center;color:#fff;font-size:94px;font-weight:600;letter-spacing:-.02em;line-height:1;font-family:-apple-system,'SF Pro Display','Heebo',sans-serif;direction:ltr}
.H .lkqb{position:absolute;bottom:42px;width:50px;height:50px;border-radius:50%;background:rgba(40,40,40,.55);-webkit-backdrop-filter:blur(14px);backdrop-filter:blur(14px);display:flex;align-items:center;justify-content:center;color:#fff}
.H .la{position:absolute;left:14px;right:14px;border-radius:24px;padding:14px 16px;box-sizing:border-box;background:rgba(14,22,38,.94);color:#fff;display:flex;flex-direction:column;gap:10px;z-index:3}
.H .la.light{background:rgba(246,248,251,.96);color:#0E2233}
.H .la .lah{display:flex;align-items:center;gap:7px;font-size:13px;font-weight:600;opacity:.82}
.H .la .hd .ap{width:20px;height:20px;border-radius:5px;background:#6B3FD4;display:flex;align-items:center;justify-content:center;flex:none}
.H .la .lard{width:8px;height:8px;border-radius:50%;background:#FF453A;flex:none}
.H .la .latmr{margin-inline-start:auto;font-variant-numeric:tabular-nums;font-size:15px;font-weight:700;opacity:1;direction:ltr}
.H .la .larw{display:flex;align-items:center;gap:10px}
.H .la .lanm{font-size:22px;font-weight:700;direction:ltr;unicode-bidi:isolate;line-height:1.1}
.H .la .lapr{height:20px;padding:0 8px;border-radius:10px;background:rgba(255,255,255,.16);font-size:12px;font-weight:700;display:inline-flex;align-items:center}
.H .la.light .lapr{background:rgba(14,34,51,.1)}
.H .la .last{font-size:14px;opacity:.86;font-variant-numeric:tabular-nums}
.H .la .lafin{margin-inline-start:auto;height:36px;padding:0 16px;border-radius:18px;background:#FF453A;color:#fff;font-size:15px;font-weight:700;display:inline-flex;align-items:center;flex:none}
.H .la .latag{font-size:12.5px;font-weight:700;color:#B79CFF}
.H .la.light .latag{color:#6B3FD4}
.H .dib{position:absolute;background:#000;color:#fff;display:flex;align-items:center;box-sizing:border-box;font-family:-apple-system,'SF Pro Text','Heebo',sans-serif}
.H .dib .t{font-variant-numeric:tabular-nums;font-weight:600;direction:ltr}
.H .sgn{display:inline-flex;align-items:center;justify-content:center;min-width:26px;height:20px;padding:0 5px;border-radius:5px;color:#fff;font-size:12.5px;font-weight:800;box-sizing:border-box;direction:ltr;flex:none}
.H .sgn.big{min-width:34px;height:26px;font-size:15px;border-radius:6px}
/* the share sheet of the system */
.H .ash{position:absolute;left:0;right:0;bottom:0;border-radius:28px 28px 0 0;background:rgba(242,242,247,.97);color:#000;padding:8px 16px 34px;box-sizing:border-box;display:flex;flex-direction:column;gap:14px;z-index:30}
.H .night .ash{background:rgba(28,28,30,.98);color:#fff}
.H .ash .ap2{display:flex;gap:14px;overflow:hidden}
.H .ash .ap2 span{display:flex;flex-direction:column;align-items:center;gap:6px;font-size:11px;width:68px;flex:none}
.H .ash .ap2 i{width:60px;height:60px;border-radius:14px;display:block}
.H .ash .rows{border-radius:12px;background:#fff;overflow:hidden}
.H .night .ash .rows{background:#2C2C2E}
.H .ash .rows span{display:flex;align-items:center;height:48px;padding:0 16px;font-size:16px;border-top:.5px solid rgba(60,60,67,.2)}
.H .ash .rows span:first-child{border-top:0}
.H .ash .rows span em{margin-inline-start:auto;font-style:normal;opacity:.7;display:flex}
.H .stk{position:absolute;left:0;right:0;bottom:0;border-radius:28px 28px 0 0;background:var(--bg);padding:8px 20px 34px;box-sizing:border-box;z-index:30;display:flex;flex-direction:column;gap:14px}
.H .apb{height:50px;border-radius:12px;background:#000;color:#fff;font-size:17px;font-weight:600;display:flex;align-items:center;justify-content:center;gap:8px;font-family:-apple-system,'SF Pro Text','Heebo',sans-serif}
.H .night .apb{background:#fff;color:#000}
.H .gob{height:50px;border-radius:12px;border:1px solid var(--line);background:var(--paper);color:var(--ink);font-size:17px;font-weight:600;display:flex;align-items:center;justify-content:center;gap:10px}
/* Dynamic Type: the drawing of the largest size the app allows (AX2, about 200 percent) */
.H .ax .tp{height:auto;min-height:52px;padding:8px 6px;border-radius:30px}
.H .ax .tp .t b{font-size:30px;white-space:normal;line-height:1.1}
.H .ax .tp .t b small{font-size:24px}
.H .ax .tp .t span{font-size:24px;white-space:normal;line-height:1.15}
"""
G4.MB.CSS = G4.MB.CSS + ICSS

APPLE = '<svg width="17" height="20" viewBox="0 0 17 20" fill="currentColor" aria-hidden="true"><path d="M14.100 10.600c0-2.400 2-3.600 2.100-3.700-1.100-1.700-2.900-1.900-3.500-1.900-1.500-.2-2.900.9-3.700.9-.8 0-1.900-.9-3.200-.8-1.600 0-3.100 1-4 2.400-1.700 3-.4 7.400 1.200 9.800.8 1.200 1.800 2.500 3 2.400 1.200 0 1.700-.8 3.100-.8 1.500 0 1.900.8 3.200.8 1.300 0 2.100-1.200 2.900-2.400.9-1.400 1.300-2.700 1.300-2.800 0 0-2.400-1-2.400-3.900zM11.700 3.400c.7-.8 1.100-1.900 1-3-.9 0-2.100.6-2.700 1.400-.6.700-1.200 1.800-1 2.900 1 .1 2.100-.5 2.700-1.300z"/></svg>'
P_LOCK = '<rect x="5" y="10.500" width="14" height="10" rx="2.500"/><path d="M8 10.500V7.500a4 4 0 0 1 8 0v3"/>'
P_FLASH = '<path d="M9 3h6l-1 6h3l-6 12 1-8H9z"/>'
P_CAM = '<rect x="3" y="7" width="18" height="13" rx="3"/><circle cx="12" cy="13.500" r="3.500"/><path d="M8.500 7 10 4.500h4L15.500 7"/>'
P_PAUSE = '<rect x="6.500" y="5" width="3.500" height="14" rx="1"/><rect x="14" y="5" width="3.500" height="14" rx="1"/>'
P_SET = '<circle cx="12" cy="12" r="3"/><path d="M12 2.500v3M12 18.500v3M2.500 12h3M18.500 12h3M5.300 5.300l2.100 2.100M16.600 16.600l2.100 2.100M5.300 18.700l2.100-2.100M16.600 7.400l2.100-2.100"/>'
P_OK = '<path d="m5 12.500 4.500 4.500L19 7.500"/>'
P_LOC = '<path d="M12 21s-6.500-5.600-6.500-11A6.500 6.500 0 0 1 18.500 10c0 5.400-6.500 11-6.500 11z"/><circle cx="12" cy="10" r="2.300"/>'
P_BELL = '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.500 2h-15z"/><path d="M10 20.500a2 2 0 0 0 4 0"/>'
P_IMG = '<rect x="3" y="5" width="18" height="14" rx="2.500"/><circle cx="9" cy="10" r="1.800"/><path d="m4 18 5-5 4 4 3-3 4 4"/>'
P_UP2 = '<path d="M12 19V5M6 11l6-6 6 6"/>'


# ------------------------------------------------------------------ the iPhone frame
def mtn(inner):
    """an Android scene (390 x 844) scaled to cover the iPhone screen"""
    return '<div class="lay" style="top: 0; width: 390px; height: 844px; transform-origin: 0 0; transform: scale(%.4f)">%s</div>' % (K, inner)


def at(inner, dy):
    """overlays drawn for 390 x 844, moved for the iPhone's safe areas (top below the island, bottom above the indicator)"""
    return '<div class="lay" style="top: %dpx">%s</div>' % (dy, inner)


def ann(x, y, text, en=False):
    return '<span class="ann%s" style="left: %dpx; top: %dpx">%s</span>' % (' en' if en else '', x, y, text)


def phone(fn, title, body, night=False, lang='he', fixed=None, chrome=True, hi_white=False):
    extra = ('<div class="di" aria-hidden="true"></div><div class="hi%s" aria-hidden="true"></div>' % (' w' if hi_white else '')) if chrome else ''
    MB.phone(fn, title, body + extra, night=night, lang=lang, w=W, h=H)
    p = os.path.join(MB.OUT, fn)
    s = open(p, encoding='utf8').read()
    s = s.replace('<div class="H" style="width: %dpx; height: %dpx; position: relative; overflow: hidden">' % (W, H),
                  '<div class="H" style="width: %dpx; height: %dpx; position: relative; overflow: hidden; border-radius: 55px">' % (W, H), 1)
    if fixed:
        s = s.replace('<div class="{{mode}}">', '<div class="%s">' % fixed)
    open(p, 'w', encoding='utf8').write(s)


def ios_top(o):
    """pages drawn for Android put the back button and the title at 52; on the iPhone they sit at 64, below the island"""
    return o.replace('<button class="bk glass" aria-label="חזרה">', '<button class="bk glass" aria-label="חזרה" style="top: 64px">').replace('<span class="hd">', '<span class="hd" style="top: 64px">')


def mountain(light=('morning', 'night'), cabins=True):
    return mtn(pic('hero', *light) + base('hero', cabins=cabins))


# the top of the mountain screen: "אני" at the end side, the top pill (TP, approved) beside it
def top_layer(L='he', state=None):
    if L == 'en':
        av = TP.avatar().replace('left: 12px', 'right: 12px').replace('אני: חשבון והגדרות', 'Me: account and settings').replace('>נ<', '>N<')
        p = TP.pill(TP.lifts_seg('11 <small>of 14</small>', 'lifts open', TP.ring(11), label='11 of 14 lifts open'), TP.wx('sun', '−7°', 'Sunny'))
        p = p.replace('<div class="tp glass">', '<div class="tp glass" style="left: 12px; right: 64px">')
        return at(av + p, TOP_DY)
    return at(TP.avatar() + (state or TP.s_open)(), TOP_DY)


def column(L='he'):
    c = SL.column(layers=False)
    return c.replace('class="mc"', 'class="mc" style="left: auto; right: 12px"') if L == 'en' else c


def bottom_layer(L='he', rec=None, col=True):
    bar = RN.bar2('A', L=L, rec=rec)
    if L == 'en':
        bar = bar.replace('aria-label="הקלטת גלישה"', 'aria-label="Record skiing"')
    return at((column(L) if col else '') + bar, BOT_DY)


def root(L='he', state=None, rec=None, light=('morning', 'night')):
    return mountain(light) + top_layer(L, state) + bottom_layer(L, rec)


# ------------------------------------------------------------------ 1. sheets
def run_card(L='he', fly=False):
    """RK, approved: the floating card with the neighbours peeking. On iPhone 18 from the sides; its bottom corners follow
    the screen's corner (55 - 18 = 37), the dots sit above the home indicator."""
    inner = '<div class="grab" style="width: 36px; opacity: .9"></div>' + RC.head(L) + RC.profile(L) + RC.stats(L) + RC.film(L) + RC.more(L)
    o = mtn(RC.mount()) + top_layer(L)
    o += '<div class="rcd glass" style="bottom: 48px; border-radius: 28px 28px 37px 37px">%s</div>' % inner
    tp = 852 - 48 - 392 + 12
    for side in ('left: -12px', 'right: -12px'):
        o += '<div class="rsl glass" style="%s; top: %dpx"></div>' % (side, tp)
    o += '<div class="rdots" aria-hidden="true" style="bottom: 24px">%s</div>' % ''.join('<i class="%s"></i>' % ('on' if i == 2 else '') for i in range(7))
    return o


def run_card_open(L='he'):
    """pulled up: the card meets the screen's edges like an iOS sheet at its full height (corners 28 on top, none below)"""
    inner = '<div class="grab" style="width: 36px; opacity: .9"></div>' + RC.head(L) + RC.profile(L) + RC.stats(L) + RC.film(L) + RC.opened(L)
    o = mtn(RC.mount()) + top_layer(L)
    o += '<div class="rcd glass" style="left: 0; right: 0; bottom: 0; top: 124px; border-radius: 28px 28px 0 0; padding-bottom: 34px">%s</div>' % inner
    return o


def menu_floating(L='he'):
    m = UX.menu('trip', L).replace('<div class="usheet glass"', '<div class="usheet glass" style="left: 8px; right: 8px; bottom: 8px; border-radius: 28px 28px 47px 47px; padding-bottom: 26px"')
    m = m.replace('<div class="grab"></div>', '<div class="grab" style="width: 36px"></div>', 1)
    return mountain() + top_layer(L) + '<div class="dimv" style="background: rgba(40,62,110,.22)"></div>' + m


def sheets_table():
    rows = [
        ('כרטיס המסלול', 'שלנו, צף 18 מהצדדים', 'נמוך (הכרטיס) · פתוח (ראש ב-124, עד הקצוות)', 'גרירה למטה', 'ההר זז מעל הכרטיס'),
        ('המדף (מסלולים)', 'שלנו, יוצא מהכפתור', 'גובה אחד, לפי התוכן', 'גרירה למטה, הכפתור', 'ההר עולה 120 ונשאר מלא'),
        ('התפריט', 'שלנו, צף 8', 'גובה אחד, לפי התוכן', 'גרירה למטה, נגיעה מעליו', 'מעומעם; נגיעה סוגרת'),
        ('תחנה ורכבלים', 'שלנו, צף 8', 'גובה אחד; הרשימה נגללת בפנים', 'גרירה למטה', 'ההר זז מעליו'),
        ('הקבוצה', 'שלנו, צף 8', 'הראש ב-254 בכל לשונית; נגלל בפנים', 'גרירה מהראש', 'מעומעם'),
        ('אוכל ושתייה', 'שלנו', 'לפי FM (ממתין לך)', 'גרירה למטה', 'לפי FM'),
        ('יום הגלישה (בעמידה, ליד רכבל)', 'שלנו, צף 8', 'גובה אחד', 'כמו באנדרואיד', 'ההר חי מאחור'),
        ('"היום נקטע" (X01)', 'שלנו, בלי ידית', 'גובה אחד', '<b>לא נסגר</b>: רק שתי התשובות', 'מעומעם, נגיעה לא עושה כלום'),
        ('"לפני ההקלטה" (X02)', 'שלנו', 'גובה אחד', 'גרירה, נגיעה מעליו', 'מעומעם'),
        ('שדה בטיול: תאריך, שעה', '<b>של המערכת</b>', 'לפי התוכן', 'גרירה למטה, ביטול', 'דף הטיול מאחור'),
        ('תפריט של חבר בקבוצה', '<b>תפריט המערכת</b> (Menu)', 'צף ליד השורה', 'נגיעה בחוץ', 'כמו היום באייפון'),
        ('שיתוף', '<b>גיליון השיתוף של המערכת</b>', 'חצי ומלא', 'גרירה למטה', 'כמו היום'),
        ('הגדרות, חשבון, אודות, שפה, התחברות', '<b>דף</b> (נדחף מימין בעברית)', 'מסך מלא', 'חזרה, או החלקה מהקצה', '-'),
        ('הסיפור', 'מסך מלא מעל הכל', 'מסך מלא', 'החלקה למטה, X', '-'),
    ]
    t = ''.join('<tr>%s</tr>' % ''.join('<td>%s</td>' % c for c in r) for r in rows)
    return ('<table style="border-collapse: collapse; width: 100%%"><tr><th>מה</th><th>באייפון</th><th>גבהים</th><th>סוגרים</th><th>ההר מאחור</th></tr>%s</table>' % t)


# ------------------------------------------------------------------ 2. back and gestures
def days_page_peel(L='he'):
    """a page pushed over the mountain (here "הימים שלי") follows the finger back from the right edge in Hebrew"""
    o = mountain(('morning', 'night')) + top_layer(L) + bottom_layer(L)
    o += '<div class="dimv" style="background: rgba(8,16,30,.16)"></div>'
    pg = ('<div style="position: absolute; top: 0; bottom: 0; left: -150px; width: 393px; background: var(--bg); z-index: 6; box-shadow: 10px 0 30px rgba(10,25,45,.28); overflow: hidden">'
          '<button class="bk glass" aria-label="חזרה" style="top: 64px">%s</button><span class="hd" style="top: 64px">הימים שלי</span>'
          '<div style="position: absolute; top: 124px; left: 16px; right: 16px; display: flex; flex-direction: column; gap: 10px">%s</div></div>'
          % (ic(UX.P_BACK, 20, 2), ''.join('<div style="height: 108px; border-radius: 22px; background: var(--tile); border: 1px solid var(--line); padding: 14px 16px; box-sizing: border-box; display: flex; flex-direction: column; justify-content: space-between">'
                                           '<b style="font-size: 17px">%s</b><span style="font-size: 13px; color: var(--ink2)">%s</span></div>' % d for d in
                                           [('יום א׳ · 11.1', '7 ירידות · 16.0 ק״מ · 2,601 מ׳'), ('יום ב׳ · 12.1', '6 ירידות · 14.2 ק״מ'), ('יום ג׳ · 13.1', '9 ירידות · 19.8 ק״מ'), ('יום ד׳ · 14.1', '5 ירידות · 11.4 ק״מ')])))
    o += pg
    o += ('<svg class="trace" width="393" height="852" style="left: 0; top: 0" aria-hidden="true"><path d="M386 470 C330 472 290 474 252 476" stroke="#6B3FD4" stroke-width="3" stroke-dasharray="6 6" fill="none" stroke-linecap="round"/>'
          '<circle cx="252" cy="476" r="16" fill="rgba(107,63,212,.25)" stroke="#6B3FD4" stroke-width="2"/></svg>')
    o += '<div class="zone" style="right: 0; top: 0; bottom: 0; width: 20px"></div>'
    o += ann(214, 432, 'החלקה מהקצה הימני: חזרה להר')
    return o


def axis_lock(L='he'):
    """the run card, a sideways swipe: the axis is decided once (30.11); the card does not move up or down"""
    o = run_card(L)
    o += ('<svg class="trace" width="393" height="852" style="left: 0; top: 0" aria-hidden="true">'
          '<path d="M300 610 C260 606 210 618 150 626" stroke="#6B3FD4" stroke-width="3" stroke-dasharray="6 6" fill="none" stroke-linecap="round"/>'
          '<path d="M150 626 l12 -9 M150 626 l12 9" stroke="#6B3FD4" stroke-width="3" fill="none" stroke-linecap="round"/>'
          '<circle cx="300" cy="610" r="14" fill="rgba(107,63,212,.25)" stroke="#6B3FD4" stroke-width="2"/></svg>')
    o += ann(112, 578, 'הצידה: מסלול למסלול · הכרטיס לא זז למעלה')
    return o


def x01(L='he'):
    T = {'he': ('היום נקטע', 'הטלפון סגר את האפליקציה באמצע הקלטה. להמשיך באותו יום?', 'להמשיך', 'לסגור את היום'),
         'en': ('The day was cut short', 'The phone closed the app in the middle of a recording. Go on with the same day?', 'Go on', 'Close the day')}[L]
    o = mountain(('morning', 'night')) + top_layer(L) + bottom_layer(L)
    o += '<div class="dimv"></div>'
    o += ('<div class="isheet glass" role="dialog" aria-modal="true" aria-label="%s" style="padding-top: 22px; gap: 12px">'
          '<span style="width: 52px; height: 52px; border-radius: 50%%; background: var(--line); display: flex; align-items: center; justify-content: center; margin: 0 auto">%s</span>'
          '<p class="ttl" style="text-align: center; font-size: 22px">%s</p><p class="sub" style="text-align: center; font-size: 15px; line-height: 1.45; padding: 0 8px">%s</p>'
          '<button class="pri" style="height: 52px; flex: none">%s</button><button class="sec" style="height: 52px; flex: none; background: none">%s</button></div>'
          % (T[0], ic(P_PAUSE, 24, 0, 'currentColor'), T[0], T[1], T[2], T[3]))
    o += '<div class="zone" style="right: 0; top: 0; bottom: 0; width: 20px"></div>' if L == 'he' else '<div class="zone" style="left: 0; top: 0; bottom: 0; width: 20px"></div>'
    o += ann(60, 400, 'בלי ידית · החלקה למטה, נגיעה בחוץ והקצה: כלום') if L == 'he' else ann(30, 400, 'No grabber · swipe down, tap outside, the edge: nothing', en=True)
    return o


def gestures_table():
    rows = [
        ('החלקה מהקצה (חזרה)', 'רק בדפים: הגדרות, חשבון, אודות, שפה, הימים שלי, השיאים, יום, כרטיס הסקי, הטיול, משחקים. בעברית מהקצה הימני.',
         'הכפתור העגול שלנו נשאר; ההחלקה של המערכת פועלת גם כשסרגל הניווט מוסתר. על ההר, בגיליונות ובסיפור: אין.'),
        ('רמזים בפעם הראשונה', 'נגיעה בכל מקום: הרמז הבא. גרירה וצביטה: כלום.', 'באנדרואיד "חזרה" סוגר את הרצף; באייפון אין חזרה על ההר, ולכן רק X סוגר. ההר הוא המסך הראשון, אין ממנו החלקה אחורה.'),
        ('גרירה בגיליון', 'ציר אחד לכל מחווה, נקבע פעם אחת אחרי 10 נק׳ (כלל 30.11).', 'אנכי: הגיליון או הגלילה שבתוכו. אופקי: מסלול למסלול, 60 נק׳. אחרי שנקבע, סטייה לא משנה.'),
        ('כרטיס המסלול הצידה', 'כמו באנדרואיד: לכיוון ההתחלה, המסלול הבא; השכן מציץ; רטט בחירה.', 'לא מתחיל מ-20 הנק׳ של הקצה, כדי לא להתנגש בהחלקת המערכת.'),
        ('לחיצה ארוכה על כפתור סמל', 'השם בגלולה (0.5 ש׳), הפעולה לא רצה.', 'לא contextMenu ולא תפריט: אותה גלולה כמו באנדרואיד.'),
        ('החזקה לסיום ההקלטה', 'טבעת מתמלאת בשנייה אחת, בסוף: רטט הצלחה.', 'עם VoiceOver: פעולה "סיום" ישירה, עם אישור (החזקה כפולה לא נוחה).'),
        ('הסיפור', 'נגיעה בחצי: קדימה או אחורה. החזקה: עצירה. החלקה למטה: סגירה.', 'מסך מלא; אין החלקה מהקצה.'),
        ('רצועת הרכס (DT2)', 'גלילה הצידה בתוך הדף.', 'מתחילה 16 מהקצה, כך שהחלקה מהקצה היא תמיד חזרה.'),
        ('"היום נקטע" (X01)', 'נסגר רק בשתי התשובות.', 'interactiveDismissDisabled, בלי ידית; נגיעה בחוץ לא עושה כלום.'),
    ]
    t = ''.join('<tr><td><b>%s</b></td><td>%s</td><td>%s</td></tr>' % r for r in rows)
    return '<table style="border-collapse: collapse; width: 100%%"><tr><th style="width: 18%%">מחווה</th><th style="width: 38%%">מה קורה</th><th>מה שונה באייפון</th></tr>%s</table>' % t


# ------------------------------------------------------------------ 3. haptics and names
def haptics_table():
    rows = [
        ('נגיעה בכפתור, באריח, בשורה, בסיכה', 'tick 0.2 עד 0.4 (כ-130 מקומות)', '<b>כלום.</b> באייפון נגיעה רגילה לא רוטטת.'),
        ('בחירה משתנה: צ׳יפ במדף, מסלול ברצועה, החלקה בין מסלולים, מתג תמונה וחי, כל היום או ירידה אחת', 'tick 0.3 עד 0.5', '<code>UISelectionFeedbackGenerator</code>'),
        ('בחירת מסלול על ההר', 'tick 0.5', '<code>UIImpactFeedbackGenerator(.light)</code>'),
        ('לחיצה ארוכה: השם של הכפתור', 'LongPress', '<code>.impact(.medium)</code>, כמו לחיצה ארוכה של המערכת'),
        ('המדף נפתח מהכפתור (עבר 35 אחוז)', 'tick', '<code>.impact(.soft, 0.6)</code>'),
        ('סוף ההחזקה לסיום ההקלטה', 'tick 0.8', '<code>UINotificationFeedbackGenerator(.success)</code>'),
        ('כרטיס "הירידה נגמרה"', 'tick 0.5', '<code>.impact(.medium)</code>'),
        ('נשמר בתמונות', 'click 0.5', '<code>.notification(.success)</code>'),
        ('השמירה נכשלה, קוד הזמנה שגוי', '(אין)', '<code>.notification(.error)</code>'),
        ('הכרטיס נקרע: 12 חורים', 'tick 0.5 לכל חור', '<code>.impact(.rigid, 0.6)</code> לכל חור'),
        ('הכרטיס נקרע: הקריעה · הנחיתה', 'click 1 · click 0.5', '<code>.impact(.heavy)</code> · <code>.impact(.soft)</code>'),
        ('טיסה מעל המסלול: כל 100 מ׳ · בקטע תלול', 'tick 0.4 · click 0.6', '<code>.impact(.light, 0.5)</code> · <code>.impact(.medium, 0.7)</code>'),
        ('המשחקים', 'כמו היום', 'כמו היום (<code>Fx.swift</code>), מחוץ לעבודה הזו'),
    ]
    t = ''.join('<tr><td>%s</td><td>%s</td><td>%s</td></tr>' % r for r in rows)
    return '<table style="border-collapse: collapse; width: 100%%"><tr><th style="width: 40%%">הרגע</th><th style="width: 22%%">אנדרואיד</th><th>אייפון</th></tr>%s</table>' % t


def name_pill(L='he', key='where'):
    """B10, approved spec: the name in a pill on a long press; on iPhone a long-press gesture, not a context menu"""
    o = root(L)
    x, y, w, h = B10.COL[key]
    y += BOT_DY
    if L == 'en':
        x = W - x - w
    cy = y + h / 2
    name = {'he': {'where': 'איפה אני', 'switch': 'תמונה'}, 'en': {'where': 'Where am I', 'switch': 'Picture'}}[L][key]
    o += B10.press(x, y, w, h)
    o += B10.tip(name, cy, start=x + w + 10) if L == 'he' else B10.tip(name, cy, end=W - x + 10)
    return o


def name_pill_rec(L='en'):
    o = root(L)
    # the record button sits at the end of the bar: 64 high, bottom 24 on the iPhone
    cx, cy = (W - 10 - 8 - 26) if L == 'en' else (10 + 8 + 26), 852 - 24 - 32
    o += B10.press(cx - 26, cy - 26, 52, 52)
    txt = 'Record skiing' if L == 'en' else 'הקלטת גלישה'
    side = 'right: 12px' if L == 'en' else 'left: 12px'
    o += '<div class="bname" role="tooltip" style="%s; top: %dpx">%s</div>' % (side, cy - 26 - 10 - 16, txt)
    return o


# ------------------------------------------------------------------ 4. Live Activity and Dynamic Island
BLUE = '#1F6FD0'
LT = {'he': dict(rec='מקליט · 51:50', run='Tatra 2', prob='כנראה', stats='ירידה 4 · מרבית היום 68.3 קמ״ש', fin='סיום',
                 lift='על הרכבל Shino · עוד כ-5 דק׳', last='הירידה שהרגע עשית', dstats='67.7 קמ״ש · 3:39 דק׳ · 535 מ׳ למטה',
                 saved='ירידה אחת · נשמרה', date='יום ב׳, 11 בינואר', open_='פתיחה'),
      'en': dict(rec='Recording · 51:50', run='Tatra 2', prob='probably', stats='Descent 4 · top today 68.3 km/h', fin='Finish',
                 lift='On the Shino lift · about 5 min more', last='The descent you just did', dstats='67.7 km/h · 3:39 min · 535 m down',
                 saved='One descent · saved', date='Monday, 11 January', open_='Open')}


def spark(w=96, h=30, col='#B79CFF'):
    """the descent's own little line (the run, turned so it reads top to bottom)"""
    return ('<svg width="%d" height="%d" viewBox="0 0 96 30" aria-hidden="true" style="flex: none"><path d="M4 4 C18 6 22 10 30 13 S46 17 52 20 S70 25 92 26" fill="none" stroke="%s" stroke-width="3" stroke-linecap="round"/>'
            '<circle cx="4" cy="4" r="3" fill="%s"/></svg>' % (w, h, col, col))


def la_card(state='down', L='he', top=None, bottom=None, light=False):
    T = LT[L]
    pos = ('top: %dpx' % top) if top is not None else ('bottom: %dpx' % bottom)
    hd_icon = '<span class="ap">%s</span>' % ic(UX.P_TRK, 13, 2.4)
    if state == 'down':
        hd = '<div class="lah">%s<span class="lard"></span><span>Gudi · %s</span></div>' % (hd_icon, T['rec'])
        body = ('<div class="larw"><span class="sgn big" style="background: %s">7A</span><span class="lanm">%s</span><span class="lapr">%s</span></div>'
                '<div class="larw"><span class="last">%s</span><button class="lafin">%s</button></div>' % (BLUE, T['run'], T['prob'], T['stats'], T['fin']))
    elif state == 'lift':
        hd = '<div class="lah">%s<span class="lard"></span><span>Gudi · %s</span></div>' % (hd_icon, T['lift'])
        body = ('<span class="latag">%s</span><div class="larw"><span class="sgn big" style="background: %s">7A</span><span class="lanm">%s</span>%s</div>'
                '<div class="larw"><span class="last">%s</span><button class="lafin">%s</button></div>' % (T['last'], BLUE, T['run'], spark(), T['dstats'], T['fin']))
    else:
        hd = '<div class="lah">%s<span>Gudi · %s</span><span style="margin-inline-start: auto; display: flex; color: #46D08A">%s</span></div>' % (hd_icon, T['saved'], ic(P_OK, 18, 2.6))
        body = ('<div class="larw"><span class="sgn big" style="background: %s">7A</span><span class="lanm">%s</span>%s</div>'
                '<div class="larw"><span class="last">%s</span></div>' % (BLUE, T['run'], spark(col='#46D08A'), T['dstats']))
    return '<div class="la%s" style="%s">%s%s</div>' % (' light' if light else '', pos, hd, body)


def lock(state='down', L='he'):
    T = LT[L]
    o = '<div class="lock"><img class="wall" alt="" src="%s"></div>' % pic('hero', 'night', None).split('src="')[1].split('"')[0]
    o += '<div class="lkdt sys">%s</div><div class="lkclk">10:21</div>' % T['date']
    o += la_card(state, L, bottom=118)
    o += '<span class="lkqb" style="left: 46px">%s</span><span class="lkqb" style="right: 46px">%s</span>' % (ic(P_FLASH, 22, 1.8), ic(P_CAM, 22, 1.8))
    return o


def island_states():
    """a wide board: compact, minimal and expanded, in Hebrew and in English, plus the end of "one descent"""
    def compact(x, y, L, state='down'):
        lead = '<span class="rd" style="width: 8px; height: 8px; border-radius: 50%%; background: #FF453A; display: block"></span><span class="sgn" style="background: %s">7A</span>' % BLUE
        if state == 'lift':
            lead = '<span class="rd" style="width: 8px; height: 8px; border-radius: 50%; background: #FF453A; display: block"></span>' + ic(UX.P_GOND, 16, 2)
        trail = '<span class="t" style="font-size: 15px">51:50</span>'
        a, b = (trail, lead) if L == 'he' else (lead, trail)
        return ('<div class="dib" style="left: %dpx; top: %dpx; width: 250px; height: 37px; border-radius: 19px; padding: 0 14px; justify-content: space-between">'
                '<span style="display: flex; align-items: center; gap: 6px">%s</span><span style="display: flex; align-items: center; gap: 6px">%s</span></div>' % (x, y, a, b))

    def minimal(x, y):
        return ('<div class="dib" style="left: %dpx; top: %dpx; width: 126px; height: 37px; border-radius: 19px"></div>'
                '<div class="dib" style="left: %dpx; top: %dpx; width: 37px; height: 37px; border-radius: 50%%; justify-content: center">'
                '<span style="width: 22px; height: 22px; border-radius: 50%%; border: 2.5px solid #FF453A; display: flex; align-items: center; justify-content: center; box-sizing: border-box"><span style="width: 8px; height: 8px; border-radius: 2px; background: #FF453A"></span></span></div>' % (x, y, x + 134, y))

    def expanded(x, y, L, state='down'):
        T = LT[L]
        if state == 'down':
            inner = ('<div style="display: flex; align-items: center; gap: 10px; width: 100%%"><span class="sgn big" style="background: %s">7A</span><b style="font-size: 20px; direction: ltr">%s</b>'
                     '<span style="font-size: 12px; font-weight: 700; padding: 2px 8px; border-radius: 10px; background: rgba(255,255,255,.16)">%s</span>'
                     '<span class="t" style="margin-inline-start: auto; font-size: 17px; display: flex; align-items: center; gap: 6px"><span style="width: 8px; height: 8px; border-radius: 50%%; background: #FF453A"></span>51:50</span></div>'
                     '<div style="display: flex; align-items: center; width: 100%%; gap: 8px"><span style="font-size: 14px; opacity: .85">%s</span>'
                     '<span style="margin-inline-start: auto; height: 36px; padding: 0 16px; border-radius: 18px; background: #FF453A; font-weight: 700; display: flex; align-items: center">%s</span></div>'
                     % (BLUE, T['run'], T['prob'], T['stats'], T['fin']))
        elif state == 'lift':
            inner = ('<span style="font-size: 12.5px; font-weight: 700; color: #B79CFF; width: 100%%">%s</span>'
                     '<div style="display: flex; align-items: center; gap: 10px; width: 100%%"><span class="sgn big" style="background: %s">7A</span><b style="font-size: 20px; direction: ltr">%s</b>%s</div>'
                     '<div style="display: flex; align-items: center; width: 100%%; gap: 8px"><span style="font-size: 14px; opacity: .85">%s</span>'
                     '<span style="margin-inline-start: auto; height: 36px; padding: 0 16px; border-radius: 18px; background: #FF453A; font-weight: 700; display: flex; align-items: center">%s</span></div>'
                     % (T['last'], BLUE, T['run'], spark(80, 26), T['dstats'], T['fin']))
        else:
            inner = ('<span style="font-size: 13px; font-weight: 700; color: #46D08A; width: 100%%; display: flex; align-items: center; gap: 6px">%s %s</span>'
                     '<div style="display: flex; align-items: center; gap: 10px; width: 100%%"><span class="sgn big" style="background: %s">7A</span><b style="font-size: 20px; direction: ltr">%s</b>%s</div>'
                     '<span style="font-size: 14px; opacity: .85; width: 100%%">%s</span>' % (ic(P_OK, 16, 2.6), T['saved'], BLUE, T['run'], spark(80, 26, '#46D08A'), T['dstats']))
        return ('<div class="dib" dir="%s" style="left: %dpx; top: %dpx; width: 371px; min-height: 150px; border-radius: 44px; padding: 18px 22px; flex-direction: column; align-items: flex-start; gap: 10px">%s</div>'
                % ('rtl' if L == 'he' else 'ltr', x, y, inner))

    lab = lambda x, y, t: '<span style="position: absolute; left: %dpx; top: %dpx; font-size: 14px; font-weight: 700; color: var(--ink2); direction: rtl">%s</span>' % (x, y, t)
    o = '<div style="position: absolute; inset: 0; background: var(--bg)"></div>'
    o += lab(40, 40, 'סגור (compact) · בירידה, בעברית ובאנגלית') + compact(40, 70, 'he') + compact(320, 70, 'en')
    o += lab(620, 40, 'סגור · על הרכבל') + compact(620, 70, 'he', 'lift')
    o += lab(40, 140, 'מינימלי: כשפעילות אחרת תופסת את האי') + minimal(40, 170)
    o += lab(40, 250, 'פתוח (expanded) · בירידה') + expanded(40, 280, 'he') + expanded(440, 280, 'en')
    o += lab(40, 470, 'פתוח · על הרכבל: הירידה שהרגע עשית') + expanded(40, 500, 'he', 'lift')
    o += lab(440, 470, 'ירידה אחת: נגמרה ונשמרה (נשאר רבע שעה)') + expanded(440, 500, 'he', 'end')
    o += lab(40, 700, 'בלי מהירות חיה בשום מקום מחוץ לאפליקציה. "סיום" עוצר בלי לפתוח את האפליקציה (App Intent). נגיעה בכל השאר פותחת את המסך החי.')
    return o


def in_app_rec(L='he'):
    """inside the app the system never shows our own activity in the island; the time stays in the record button"""
    from v56b_boards import rc
    o = root(L, rec=rc('rec', '51:50'))
    o += ann(70, 128, 'באפליקציה האי ריק: השעון רק בכפתור ההקלטה')
    return o


# ------------------------------------------------------------------ 5. Dynamic Type (AX2, the largest the app draws)
def ax_root():
    """the mountain at the largest size: the pill takes two lines, "מסלולים" keeps only its picture and count, "תפריט" its icon"""
    o = mountain()
    pill = ('<div class="tp glass" style="top: 0; left: 64px; right: 12px">%s<i class="sep"></i>%s</div>'
            % (TP.lifts_seg('11 <small>מתוך 14</small>', 'רכבלים פתוחים', TP.ring(11)), TP.wx('sun', '−7°', 'שמש')))
    o += at('<div class="ax">%s%s</div>' % (TP.avatar(), pill.replace('top: 0', 'top: 48px')), TOP_DY)
    bar = ('<div class="rnbar glass" style="height: 76px; border-radius: 38px"><button class="mn" aria-label="תפריט" style="width: 60px; height: 60px; border-radius: 30px; padding: 0; justify-content: center">%s</button>'
           '%s%s</div>' % (ic(UX.P_GRID, 24, 2), RN.btn('A', narrow=True).replace('class="rnb rnA"', 'class="rnb rnA" style="height: 60px; border-radius: 30px"').replace('<span class="rnw">מסלולים</span>', '<span class="rnw" style="font-size: 30px">28</span>'),
                                        DK.rc().replace('class="rq"', 'class="rq" style="transform: scale(1.3)"')))
    o += at(column() + bar.replace('class="rnbar glass" style="', 'class="rnbar glass" style="bottom: 12px; '), BOT_DY)
    o += ann(150, 152, 'הגלולה: שתי שורות') + ann(150, 700, 'הסרגל: סמל ומספר, השם לקורא המסך')
    return o


def ax_card(L='he'):
    """the run card at AX2: name wraps, the three numbers stay 130 percent, the labels grow, the card scrolls inside"""
    o = mtn(RC.mount()) + top_layer(L)
    st = ('<div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px 12px">'
          '<div><b style="font-size: 34px; font-weight: 300">2.7<small style="font-size: 24px"> ק״מ</small></b><span style="display: block; font-size: 24px; color: var(--ink2)">אורך</span></div>'
          '<div><b style="font-size: 34px; font-weight: 300">536<small style="font-size: 24px"> מ׳</small></b><span style="display: block; font-size: 24px; color: var(--ink2)">ירידה</span></div>'
          '<div><b style="font-size: 34px; font-weight: 300">20°</b><span style="display: block; font-size: 24px; color: var(--ink2)">הקטע התלול</span></div></div>')
    inner = ('<div class="grab" style="width: 36px"></div>'
             '<div style="display: flex; align-items: flex-start; gap: 10px">%s<span style="min-width: 0"><span style="display: block; font-size: 40px; font-weight: 700; line-height: 1.1; direction: ltr">Tatra 2</span>'
             '<span style="display: block; font-size: 26px; color: var(--ink2); line-height: 1.3">כחול · קל</span></span>'
             '<button class="rnd" aria-label="שיתוף" style="margin-inline-start: auto; width: 56px; height: 56px">%s</button></div>%s'
             '<button class="flm" style="height: auto; min-height: 64px; font-size: 30px; padding: 8px 18px; line-height: 1.2">%s טיסה מעל המסלול</button>'
             % (sign('Tatra 2', big=True), ic(G3.P_SHARE, 24), st, ic(RC.P_PLAY, 26, 2, 'currentColor')))
    o += '<div class="rcd glass" style="bottom: 48px; top: 230px; border-radius: 28px 28px 37px 37px; gap: 16px">%s</div>' % inner
    o += '<div style="position: absolute; right: 22px; top: 300px; width: 4px; height: 120px; border-radius: 2px; background: var(--ink2); opacity: .5; z-index: 6"></div>'
    o += ann(28, 196, 'המספרים: עד 130 אחוז · השאר גדל · הכרטיס נגלל, הפרופיל מתחת')
    return o


def ax_menu(L='en'):
    tiles = [(UX.P_PASS, 'Ski pass', '4 days · 390 ₾'), (UX.P_PPL, 'My group', 'Meet 13:00 · Goodaura'), (UX.P_FOOD, 'Food and drink', '25 places'),
             (UX.P_GAME, 'Games', '5 games · work offline')]
    t = ''.join('<button class="tl" style="height: auto; min-height: 120px; gap: 10px; justify-content: flex-start"><span class="ti" style="width: 44px; height: 44px">%s</span>'
                '<span><span class="tt" style="display: block; font-size: 32px">%s</span><span class="ts" style="display: block; font-size: 24px; white-space: normal">%s</span></span></button>' % (ic(i, 24), a, b) for i, a, b in tiles)
    m = ('<div class="usheet glass" style="left: 8px; right: 8px; bottom: 8px; top: 120px; border-radius: 28px 28px 47px 47px; padding-bottom: 26px; overflow: hidden">'
         '<div class="grab" style="width: 36px"></div><div style="display: flex; flex-direction: column; gap: 10px">%s</div></div>' % t)
    o = mountain() + top_layer(L) + '<div class="dimv" style="background: rgba(40,62,110,.22)"></div>' + m
    o += ann(24, 92, 'Tiles: one column · the sheet scrolls, the grabber stays', en=True)
    return o


def ax_pass():
    o = mtn(pic('hero', 'morning', 'night') + '<div style="position: absolute; inset: 0; background: var(--veil)"></div>')
    o += at('<button class="bk glass" aria-label="חזרה">%s</button><span class="hd" style="font-size: 34px">כרטיס סקי</span>' % ic(UX.P_BACK, 20, 2), TOP_DY)
    o += ('<div class="skp" style="top: 128px; height: 300px; left: 66px; width: 260px"><span class="slot"></span><span class="sk1" style="font-size: 24px">גודאורי</span>'
          '<span class="sprice" style="font-size: 99px">390<small style="font-size: 39px">₾</small></span><span class="swho" style="font-size: 30px">4 ימים · מבוגר</span><div class="bot" style="height: 40px"></div></div>')
    chips = ''.join('<button class="dc %s" style="height: 84px; flex: 1 1 30%%"><b style="font-size: 30px">%d</b><span style="font-size: 22px">%d ₾</span></button>' % ('on' if d == 4 else '', d, p)
                    for d, p in ((1, 120), (2, 215), (3, 305), (4, 390), (5, 470), (6, 545)))
    o += ('<div class="isheet glass" style="gap: 14px; top: 470px"><div class="grab" style="width: 36px"></div>'
          '<div class="seg" style="height: 66px; flex: none"><button class="on" style="height: 60px; font-size: 26px">מבוגר</button><button style="height: 60px; font-size: 26px">ילד</button></div>'
          '<div class="dchips" style="flex-wrap: wrap">%s</div></div>' % chips)
    o += ann(24, 440, 'המחיר: עד 130 אחוז · הימים: שתי שורות של שלושה · הגיליון נגלל')
    return o


# ------------------------------------------------------------------ 6. system controls
def trip_back(L='he'):
    return mtn(ios_top(UX.trip(act='date' if L == 'he' else 'dep')))


def date_sheet():
    days = ''.join('<i>%s</i>' % d for d in 'אבגדהוש')
    cells = '<span class="dim"></span>' * 5 + ''.join('<span class="%s">%d</span>' % ('on' if d == 10 else '', d) for d in range(1, 32))
    o = trip_back('he')
    o += '<div class="dimv" style="background: rgba(8,16,30,.22)"></div>'
    o += ('<div class="isheet full" style="background: var(--bg); gap: 8px; padding: 8px 18px 34px"><div class="igrab"></div>'
          '<div style="display: flex; align-items: center; min-height: 44px"><button style="color: var(--acc); font-size: 17px">ביטול</button>'
          '<b style="margin: 0 auto; font-size: 17px">תאריך ההלוך</b><button style="color: var(--acc); font-size: 17px; font-weight: 600">שמירה</button></div>'
          '<div class="cal"><div class="mh">ינואר 2027 %s<span style="margin-inline-start: auto; display: flex; gap: 22px; color: var(--acc)">%s%s</span></div>'
          '<div class="g">%s%s</div></div></div>' % (ic(UX.P_CHV, 15, 2.4), ic(UX.P_BACK, 22, 2.4), ic(UX.P_CHV, 22, 2.4), days, cells))
    o += ann(20, 300, 'לוח השנה של המערכת · גיליון מערכת')
    return o


def time_sheet():
    col = lambda vals, sel: '<div class="col">%s</div>' % ''.join(('<b>%s</b>' % v) if i == sel else '<span class="%s">%s</span>' % ('n1' if abs(i - sel) == 1 else '', v) for i, v in enumerate(vals))
    o = trip_back('he')
    o += '<div class="dimv" style="background: rgba(8,16,30,.22)"></div>'
    o += ('<div class="isheet full" style="background: var(--bg); gap: 6px; padding: 8px 18px 34px"><div class="igrab"></div>'
          '<div style="display: flex; align-items: center; min-height: 44px"><button style="color: var(--acc); font-size: 17px">ביטול</button>'
          '<b style="margin: 0 auto; font-size: 17px">שעת ההמראה · שעון תל אביב</b><button style="color: var(--acc); font-size: 17px; font-weight: 600">שמירה</button></div>'
          '<div class="wheel"><span class="band"></span>%s%s</div></div>'
          % (col(['14', '15', '16', '17', '18'], 2), col(['20', '25', '30', '35', '40'], 2)))
    o += ann(20, 420, 'הגלגל של המערכת, קפיצות של 5 דקות, 24 שעות')
    return o


def code_keyboard():
    o = mtn(ios_top(UX.gate(code=True)))
    o = o.replace('<div class="usheet glass"', '<div class="usheet glass" style="bottom: 291px; left: 8px; right: 8px; border-radius: 28px"')
    o = '<div class="lay" style="top: 0">%s</div>' % o
    row = lambda keys: '<div class="kr">%s</div>' % ''.join('<span class="kk">%s</span>' % k for k in keys)
    kb = ('<div class="kb sys">%s%s<div class="kr"><span class="kk kg kw">⇧</span>%s<span class="kk kg kw">⌫</span></div>'
          '<div class="kr"><span class="kk kg kw">123</span><span class="kk ksp">space</span><span class="kk kret">join</span></div></div>'
          % (row('QWERTYUIOP'), row('ASDFGHJKL'), ''.join('<span class="kk">%s</span>' % k for k in 'ZXCVBNM')))
    o += kb
    o += ann(40, 532, 'מקלדת אנגלית, אותיות גדולות, בלי תיקון')
    return o


def pre_ask(kind='loc'):
    """our pre-ask (approved look, the 29.11 sheet), then the system alert on top of it"""
    if kind == 'loc':
        title, rows, go = 'איפה אני על ההר', ['המיקום נשאר בטלפון.', 'פועל רק כשהמפה פתוחה והכפתור דלוק, כדי לחסוך בסוללה.', 'עובד גם בלי קליטה בהר.'], 'להמשיך'
        at_t, at_s, btns = 'לאפשר ל-Gudi להשתמש במיקום שלך?', 'כדי להראות איפה אתם על ההר.', ['רק פעם אחת', 'כשהאפליקציה בשימוש', 'לא לאפשר']
        icon = P_LOC
    else:
        title, rows, go = 'תזכורת לפני מפגש', ['רבע שעה לפני, גם כשהטלפון נעול.', 'רק למפגשים של הקבוצה שלך.'], 'להדליק תזכורות'
        at_t, at_s, btns = '"Gudi" רוצה לשלוח לך התראות', 'התראות יכולות לכלול צלילים ותגים.', ['לא לאפשר', 'לאפשר']
        icon = P_BELL
    o = mountain() + top_layer() + bottom_layer()
    o += '<div class="dimv"></div>'
    o += ('<div class="isheet glass" style="gap: 12px; padding-top: 14px"><div class="grab" style="width: 36px"></div>'
          '<span style="width: 48px; height: 48px; border-radius: 50%%; background: var(--tint, rgba(107,63,212,.12)); color: var(--acc); display: flex; align-items: center; justify-content: center">%s</span>'
          '<p class="ttl">%s</p>%s<button class="pri" style="flex: none">%s</button><button class="sec" style="flex: none; background: none">לא עכשיו</button></div>'
          % (ic(icon, 24, 2), title, ''.join('<p class="sub" style="font-size: 15px">%s</p>' % r for r in rows), go))
    o += '<div class="dimv" style="z-index: 25; background: rgba(0,0,0,.25)"></div>'
    btn_html = ''.join('<button class="ab%s">%s</button>' % (' b' if i == len(btns) - 2 and kind == 'loc' or (kind != 'loc' and i == 1) else '', b) for i, b in enumerate(btns))
    o += '<div class="alert sys" role="alertdialog"><div class="at"><b>%s</b><span>%s</span></div>%s</div>' % (at_t, at_s, btn_html)
    o += ann(20, 200, 'קודם הגיליון שלנו, ורק אחרי "%s" ההתראה של המערכת' % go)
    return o


def denied():
    """the permission was refused: one row with the reason and "להגדרות", which opens the app's page in Settings"""
    o = mountain() + top_layer() + bottom_layer()
    o += ('<div class="far glass" role="status" style="top: 194px"><span class="dir" style="background: rgba(209,52,43,.12); color: var(--red)">%s</span>'
          '<span style="flex: 1; min-width: 0"><b>אין הרשאה למיקום</b><span>אפשר לאשר בהגדרות הטלפון, ואז לנסות שוב</span></span>'
          '<button class="cta" style="flex: none; height: 36px; border-radius: 18px; padding: 0 14px">להגדרות</button></div>' % ic(P_LOC, 22, 2))
    o += ann(60, 290, '"להגדרות": הדף של Gudi בהגדרות (openSettingsURLString)')
    return o


def sign_in(L='he'):
    T = {'he': ('כניסה', 'כדי שהקבוצה תכיר אותך בכל טלפון.', 'המשך עם Apple', 'המשך עם Google', 'לא עכשיו, להמשיך כאורח'),
         'en': ('Sign in', 'So your group knows you on any phone.', 'Continue with Apple', 'Continue with Google', 'Not now, continue as a guest')}[L]
    o = mountain() + '<div class="dimv"></div>'
    o += ('<div class="isheet glass" style="gap: 12px; padding-top: 14px"><div class="grab" style="width: 36px"></div>'
          '<p class="ttl" style="font-size: 22px">%s</p><p class="sub" style="font-size: 15px">%s</p>'
          '<button class="apb">%s %s</button>'
          '<button class="gob"><span style="font-weight: 800; color: #4285F4; font-size: 19px">G</span> %s</button>'
          '<button class="sec" style="flex: none; background: none; height: 48px">%s</button></div>' % (T[0], T[1], APPLE, T[2], T[3], T[4]))
    o += ann(40, 470, 'Apple ראשון, בכפתור של המערכת · Google מתחת') if L == 'he' else ann(40, 470, 'Apple first, the system button · Google below', en=True)
    return o


# ------------------------------------------------------------------ 7. links
def pass_buttons():
    o = mtn(ios_top(UX.skipass()))
    o = '<div class="lay" style="top: 0">%s</div>' % o
    o += '<div class="dimv" style="z-index: 25; background: rgba(0,0,0,.3)"></div>'
    o += ('<div class="stk sys" style="height: 330px"><div class="igrab"></div>'
          '<div style="display: flex; align-items: center; gap: 14px"><span style="width: 80px; height: 80px; border-radius: 18px; background: linear-gradient(135deg,#1E88E5,#0D47A1); color: #fff; font-weight: 800; font-size: 15px; display: flex; align-items: center; justify-content: center; direction: ltr">SKI<br>PASS</span>'
          '<span style="display: flex; flex-direction: column; gap: 2px"><b style="font-size: 20px; direction: ltr">SKIPASS</b><span style="font-size: 14px; opacity: .6; direction: ltr">Lemondo</span>'
          '<span style="margin-top: 8px; height: 30px; padding: 0 18px; border-radius: 15px; background: #007AFF; color: #fff; font-weight: 700; font-size: 15px; display: inline-flex; align-items: center; width: max-content">פתיחה</span></span>'
          '<span style="margin-inline-start: auto; align-self: flex-start; width: 30px; height: 30px; border-radius: 50%%; background: rgba(120,120,128,.2); display: flex; align-items: center; justify-content: center">%s</span></div>'
          '<div style="display: flex; gap: 10px">%s</div></div>' % (ic(UX.P_X, 14, 2.6), ''.join('<span style="flex: 1; height: 150px; border-radius: 14px; background: linear-gradient(180deg,#E3ECF8,#B9CCE6)"></span>' for _ in range(3))))
    o += ann(20, 500, 'SKIPASS: חלון ה-App Store בתוך האפליקציה · "פתיחה" אם מותקנת, "קבלה" אם לא')
    return o


def maps_choice():
    """the navigation button opens Apple Maps at once, walking; drawn: the pass row and where it goes"""
    o = mtn(ios_top(UX.skipass()))
    o = '<div class="lay" style="top: 0">%s</div>' % o
    o = o.replace('<button class="e l">איפה הקופה? ', '<button class="e l" style="display: none">')
    btns = ('<span style="display: flex; gap: 8px; margin-inline-start: auto">'
            '<button aria-label="ניווט לקופה" style="width: 40px; height: 40px; border-radius: 50%; background: rgba(107,63,212,.13); color: var(--acc); display: flex; align-items: center; justify-content: center; box-shadow: 0 0 0 3px rgba(107,63,212,.45)">' + ic(UX.P_NAV, 19, 2) + '</button>'
            '<button aria-label="אפליקציית SKIPASS" style="width: 40px; height: 40px; border-radius: 50%; background: rgba(107,63,212,.13); color: var(--acc); display: flex; align-items: center; justify-content: center">' + ic(UX.P_PASS, 19, 2) + '</button></span>')
    o = o.replace('<span>קונים בקופה שבכפר</span>', '<span>קונים בקופה שבכפר</span>' + btns, 1)
    o += ann(16, 236, 'החץ בשורת הקופה: Apple Maps נפתח ישר, בהליכה')
    return o


def share_saved(L='he'):
    """the share page (DV, approved): the saved state, then the system share sheet; on iPhone the word is "תמונות", not "גלריה" """
    o = mountain(('sunset', 'night')) + '<div class="dimv" style="background: rgba(8,16,30,.4)"></div>'
    o += ('<div style="position: absolute; left: 60px; top: 90px; width: 273px; height: 420px; border-radius: 24px; overflow: hidden; box-shadow: 0 18px 40px rgba(0,0,0,.4); z-index: 5">'
          '<img alt="" src="%s" style="position: absolute; left: -60px; top: -120px; width: 400px"><div style="position: absolute; left: 0; right: 0; bottom: 0; padding: 16px; color: #fff; background: linear-gradient(transparent,rgba(0,0,0,.6))">'
          '<b style="font-size: 30px; font-weight: 300">2,601 מ׳</b><span style="display: block; font-size: 13px">ירידה היום · גודאורי</span></div></div>' % pic('hero', 'sunset', None).split('src="')[1].split('"')[0])
    o += ('<div class="isheet glass" style="gap: 10px; padding-top: 12px; bottom: 8px; z-index: 6"><div class="grab" style="width: 36px"></div><div style="display: flex; gap: 8px">'
          '<button class="pri" style="flex: 1; background: var(--good); display: flex; align-items: center; justify-content: center; gap: 8px">%s נשמר בתמונות</button>'
          '<button class="sec" style="flex: 1">שיתוף</button></div></div>' % ic(P_OK, 20, 2.6))
    o += ann(20, 540, 'נשמר: "נשמר בתמונות" 4 ש׳; נגיעה פותחת את התמונה · רק הוספה לתמונות, בלי קריאה')
    return o


def share_sheet():
    o = mountain(('sunset', 'night')) + '<div class="dimv" style="background: rgba(8,16,30,.5)"></div>'
    apps = [('WhatsApp', '#25D366'), ('הודעות', '#34C759'), ('Telegram', '#2AABEE'), ('Instagram', '#E1306C'), ('דואר', '#1E88E5')]
    o += ('<div class="ash sys"><div class="igrab" style="background: #8E8E93"></div>'
          '<div style="display: flex; align-items: center; gap: 12px"><span style="width: 52px; height: 52px; border-radius: 10px; background: #345; flex: none"></span>'
          '<span><b style="font-size: 15px; display: block">היום שלי בגודאורי</b><span style="font-size: 13px; opacity: .6">תמונה · JPEG</span></span></div>'
          '<div class="ap2">%s</div><div class="rows"><span>העתקה</span><span>שמירת התמונה<em>%s</em></span><span>הוספה לאלבום</span></div></div>'
          % (''.join('<span><i style="background: %s"></i>%s</span>' % (c, n) for n, c in apps), ic(P_IMG, 20, 1.8)))
    o += ann(20, 300, 'גיליון השיתוף של המערכת, כמו היום באייפון')
    return o


# ------------------------------------------------------------------ 8. safe areas
def safe(L='he'):
    o = root(L)
    o += '<div class="zone" style="left: 0; right: 0; top: 0; height: 59px"></div><div class="zone" style="left: 0; right: 0; bottom: 0; height: 34px"></div>'
    if L == 'he':
        o += ann(258, 120, 'אזור בטוח למעלה: 59') + ann(150, 740, 'למטה: 34 · הסרגל 24 מהקצה')
        o += ann(20, 120, '"אני" ב-64, לא ליד האי')
    else:
        o += ann(16, 120, 'Safe top: 59', en=True) + ann(16, 740, 'Bottom: 34 · the bar 24 from the edge', en=True)
    return o


def far(L='en'):
    o = mountain(('morning', 'night'))
    if L == 'en':
        o += top_layer('en')
        card = ('<div class="far glass" role="status"><span class="dir"><span style="display: flex; transform: rotate(-52deg)">%s</span></span>'
                '<span><b>Gudauri · 1,430 km from here</b><span>Your location shows once you are on the mountain</span></span></div>' % ic(UX.P_NAV, 22, 2))
        o += at(card, TOP_DY) + bottom_layer('en')
    else:
        o += top_layer() + at(UX.far_card(), TOP_DY) + bottom_layer()
    return o


# ------------------------------------------------------------------ 9. the run profile in right-to-left
def profile_card(mirror=True):
    """mirror=True: the top at the start side (right in Hebrew), as Android and the approved RK; False: left to right, as the site and the old iPhone"""
    keep = RC.profile
    def prof(L='he', at=None):
        h = keep('he' if mirror else 'en', at)
        if not mirror:
            h = h.replace('>2,707 m<', '>2,707 מ׳<').replace('>2,171 m<', '>2,171 מ׳<')
        return h
    o = mtn(RC.mount()) + top_layer()
    inner = '<div class="grab" style="width: 36px"></div>' + RC.head() + prof() + RC.stats() + RC.film() + RC.more()
    o += '<div class="rcd glass" style="bottom: 48px; border-radius: 28px 28px 37px 37px">%s</div>' % inner
    o += '<div class="rdots" aria-hidden="true" style="bottom: 24px">%s</div>' % ''.join('<i class="%s"></i>' % ('on' if i == 2 else '') for i in range(7))
    lab = 'הראש מימין, כמו באנדרואיד (מומלץ)' if mirror else 'הראש משמאל, כמו באתר'
    o += ann(28, 384, lab)
    return o


# ------------------------------------------------------------------ the boards
TST = ('<style>.HW table{font-size:14.5px;line-height:1.45}.HW td,.HW th{padding:9px 12px;border-bottom:1px solid #D9DEE4;text-align:start;vertical-align:top}'
       '.HW th{font-size:13px;color:#56616D;font-weight:700}.HW code{font-size:13px;background:#EEE8FB;color:#3D2A9E;border-radius:5px;padding:1px 5px;direction:ltr;unicode-bidi:isolate}</style>')


def phones():
    """file: (title, body, fixed mode or None, lang)"""
    return {
        'IP1.dc.html': ('1 · גיליונות: כרטיס המסלול צף, הפינות התחתונות לפי פינות המסך', run_card(), None, 'he'),
        'IP2.dc.html': ('1 · גיליונות: הכרטיס פתוח עד הקצוות, כמו גיליון של אייפון', run_card_open(), 'night', 'he'),
        'IP3.dc.html': ('1 · גיליונות: התפריט צף 8 מהקצוות', menu_floating(), 'night', 'he'),
        'IP4.dc.html': ('1 · Sheets: the menu in English', menu_floating('en'), None, 'en'),
        'IP7.dc.html': ('2 · חזרה: דף נדחף, החלקה מהקצה הימני', days_page_peel(), None, 'he'),
        'IP8.dc.html': ('2 · מחוות: הצידה בכרטיס, ציר אחד לכל מחווה', axis_lock(), 'night', 'he'),
        'IP9.dc.html': ('2 · "היום נקטע" לא נסגר בלי תשובה', x01(), 'night', 'he'),
        'IP10.dc.html': ('2 · X01 in English', x01('en'), None, 'en'),
        'IP12.dc.html': ('3 · שם בלחיצה ארוכה, בלי תפריט הקשר', name_pill(), None, 'he'),
        'IP13.dc.html': ('3 · The name on a long press, English', name_pill_rec('en'), 'night', 'en'),
        'IP14.dc.html': ('4 · מסך הנעילה: בירידה', lock('down'), 'night', 'he'),
        'IP15.dc.html': ('4 · מסך הנעילה: על הרכבל, הירידה שהרגע עשית', lock('lift'), 'night', 'he'),
        'IP16.dc.html': ('4 · Lock screen: one descent, saved', lock('end', 'en'), 'night', 'en'),
        'IP18.dc.html': ('4 · באפליקציה: האי ריק, השעון בכפתור ההקלטה', in_app_rec(), None, 'he'),
        'IP19.dc.html': ('5 · טקסט גדול: ההר (AX2)', ax_root(), None, 'he'),
        'IP20.dc.html': ('5 · טקסט גדול: כרטיס המסלול', ax_card(), 'night', 'he'),
        'IP21.dc.html': ('5 · Large text: the menu', ax_menu(), None, 'en'),
        'IP22.dc.html': ('5 · טקסט גדול: כרטיס הסקי', ax_pass(), None, 'he'),
        'IP23.dc.html': ('6 · הטיול: תאריך בלוח של המערכת', date_sheet(), None, 'he'),
        'IP24.dc.html': ('6 · הטיול: שעה בגלגל של המערכת', time_sheet(), 'night', 'he'),
        'IP25.dc.html': ('6 · קוד הזמנה: שש תיבות והמקלדת', code_keyboard(), None, 'he'),
        'IP26.dc.html': ('6 · מיקום: הגיליון שלנו, ואז המערכת', pre_ask('loc'), None, 'he'),
        'IP27.dc.html': ('6 · התראות: הגיליון שלנו, ואז המערכת', pre_ask('notif'), 'night', 'he'),
        'IP28.dc.html': ('6 · אין הרשאה: "להגדרות"', denied(), None, 'he'),
        'IP29.dc.html': ('6 · Sign in: Apple first', sign_in('en'), 'night', 'en'),
        'IP30.dc.html': ('7 · ניווט לקופה: Apple Maps', maps_choice(), None, 'he'),
        'IP31.dc.html': ('7 · SKIPASS: חלון ה-App Store', pass_buttons(), None, 'he'),
        'IP32.dc.html': ('7 · שיתוף: נשמר בתמונות', share_saved(), 'night', 'he'),
        'IP33.dc.html': ('7 · שיתוף: הגיליון של המערכת', share_sheet(), None, 'he'),
        'IP34.dc.html': ('8 · אזורים בטוחים: האי, "אני", הפס והסרגל', safe(), None, 'he'),
        'IP35.dc.html': ('8 · Safe areas, English', safe('en'), 'night', 'en'),
        'IP36.dc.html': ('8 · Far from the mountain, under the island', far('en'), None, 'en'),
        'IP37.dc.html': ('9 · הפרופיל: הראש מימין (מומלץ)', profile_card(True), None, 'he'),
        'IP38.dc.html': ('9 · הפרופיל: הראש משמאל, כמו באתר', profile_card(False), None, 'he'),
    }


QS = [
    '<b>גיליונות:</b> מה שעל ההר (כרטיס המסלול, המדף, התפריט, התחנה, הקבוצה, יום הגלישה) נשאר שלנו, צף מהקצוות ונצמד אליהם בגובה מלא; שדות התאריך והשעה, התפריט של חבר והשיתוף של המערכת? (כן)',
    '<b>רטט:</b> באייפון נגיעה רגילה בכפתור לא רוטטת; רוטטים רק בבחירה, בסוף ההחזקה, בשמירה, בשגיאה ובלחיצה ארוכה? (כן)',
    '<b>מסך הנעילה:</b> בלי מהירות חיה; שלט המסלול, השעון, המרבית של היום ו"סיום"; על הרכבל "הירידה שהרגע עשית"; בסוף ירידה אחת כרטיס "נשמרה" שנשאר רבע שעה? (כן)',
    '<b>ניווט לקופה:</b> באייפון Apple Maps נפתח ישר (בהליכה), במקום Google Maps של אנדרואיד? (כן)',
    '<b>SKIPASS:</b> חלון ה-App Store בתוך האפליקציה ("פתיחה" אם מותקנת), במקום לבדוק אם היא מותקנת? (כן)',
    '<b>פרופיל המסלול בעברית:</b> הראש מימין, כמו באנדרואיד וכפי שאושר בכרטיס (RK), גם באייפון? (כן)',
]



TOPICS = [  # (board file, kicker, headline, rule, phones, panels)
    ('IP1-Sheets.dc.html', '1 · גיליונות', 'על ההר: הגיליונות שלנו. טפסים ודפים: של המערכת.',
     'מה שעל ההר נשאר כמו באנדרואיד (אושר), עם שלושה פרטים של אייפון: ידית 36 על 5; צף מהקצוות כשהוא נמוך, והפינות התחתונות מקבילות לפינות המסך (55 פחות המרווח: 47 לתפריט, 37 לכרטיס); בגובה מלא נצמד לקצוות. החלקה למטה, תנופה וקפיץ כמו במערכת.',
     ['IP1.dc.html', 'IP2.dc.html', 'IP3.dc.html', 'IP4.dc.html'], ['sheets']),
    ('IP2-Gestures.dc.html', '2 · חזרה ומחוות', 'באייפון אין כפתור חזרה של המערכת. יש החלקה מהקצה, רק בדפים.',
     'בעברית מהקצה הימני. על ההר, בגיליונות ובסיפור אין החלקה כזו; הרמזים נסגרים ב-X; בכרטיס המסלול ציר אחד לכל מחווה (כלל 30.11); "היום נקטע" לא נסגר בלי תשובה.',
     ['IP7.dc.html', 'IP8.dc.html', 'IP9.dc.html', 'IP10.dc.html'], ['gestures']),
    ('IP3-Haptics.dc.html', '3 · רטט ושמות', 'באייפון רוטטים פחות: רק כשמשהו נבחר, נגמר, נשמר או נכשל.',
     'נגיעה רגילה בכפתור לא רוטטת, כמו בכל אפליקציה של אפל. הכל עובר דרך המתג "רטט" בהגדרות. השם של כפתור סמל: לחיצה ארוכה, אותה גלולה כמו באנדרואיד (ב10), לא תפריט הקשר.',
     ['IP12.dc.html', 'IP13.dc.html'], ['haptics']),
    ('IP4-LiveActivity.dc.html', '4 · מסך הנעילה ו-Dynamic Island', 'בכיס: שלט המסלול, השעון ו"סיום". בלי מהירות חיה.',
     'מספר שמתעדכן כל כמה שניות נראה תקוע, ולכן אין מהירות חיה מחוץ לאפליקציה (L05). על הרכבל הכרטיס מתחלף לבד ל"הירידה שהרגע עשית". "סיום" עוצר בלי לפתוח את האפליקציה. בסוף ירידה אחת: כרטיס "נשמרה" לרבע שעה. בתוך האפליקציה המערכת לא מציגה את הפעילות שלנו באי.',
     ['IP14.dc.html', 'IP15.dc.html', 'IP16.dc.html', 'IP18.dc.html'], ['island']),
    ('IP5-DynamicType.dc.html', '5 · טקסט גדול', 'עד AX2, כ-200 אחוז, כמו באנדרואיד. מספרים ענקיים עד 130 אחוז.',
     'מעל AX2 האפליקציה נשארת בפריסה של AX2. כשאין מקום הפריסה משתנה והטקסט לא נחתך: הגלולה בשתי שורות, בסרגל רק סמל ומספר (השם לקורא המסך), האריחים בטור אחד, ימי הכרטיס בשתי שורות, והגיליונות נגללים. מצויר כאן ב-AX2.',
     ['IP19.dc.html', 'IP20.dc.html', 'IP21.dc.html', 'IP22.dc.html'], []),
    ('IP6-SystemControls.dc.html', '6 · פקדי המערכת', 'לוח שנה, גלגל, מקלדת והתראות: של המערכת. מה שמסביב: שלנו.',
     'בטיול: לוח השנה והגלגל של המערכת בגיליון מערכת. קוד הזמנה: שדה נסתר אחד, שש תיבות מצוירות, מקלדת אנגלית באותיות גדולות. הרשאות: קודם הגיליון שלנו (כמו מיקום ב-29.11), ורק אחריו ההתראה של המערכת; כשסורבו, "להגדרות" פותח את הדף של Gudi. בכניסה Apple ראשון.',
     ['IP23.dc.html', 'IP24.dc.html', 'IP25.dc.html', 'IP26.dc.html', 'IP27.dc.html', 'IP28.dc.html', 'IP29.dc.html'], []),
    ('IP7-Links.dc.html', '7 · קישורים', 'Apple Maps לקופה, חלון App Store ל-SKIPASS, ושמירה לתמונות.',
     'הניווט נפתח ב-Apple Maps בהליכה, תמיד מותקן, בלי בדיקה. SKIPASS: חלון ה-App Store בתוך האפליקציה מראה "פתיחה" אם היא מותקנת ו"קבלה" אם לא, בלי לשאול את המערכת מה מותקן. באייפון כותבים "נשמר בתמונות", לא "גלריה", והאפליקציה רק מוסיפה תמונה.',
     ['IP30.dc.html', 'IP31.dc.html', 'IP32.dc.html', 'IP33.dc.html'], []),
    ('IP8-SafeAreas.dc.html', '8 · אזורים בטוחים', 'הכל זז 12 מהאי ו-12 מהפס של הבית. לרוחב: לא.',
     'הפס העליון ו"אני" ב-60 ו-64 (במקום 48 ו-52), מתחת לאי ולשעון. הסרגל 24 מהקצה התחתון, מעל הפס של הבית; העמודה זזה איתו. כרטיס "רחוק מההר" מתחת לפס העליון. האפליקציה רק לאורך, כמו היום.',
     ['IP34.dc.html', 'IP35.dc.html', 'IP36.dc.html'], []),
    ('IP9-Profile.dc.html', '9 · פרופיל המסלול בעברית', 'הראש בצד ההתחלה, כמו באנדרואיד וכמו שאושר בכרטיס.',
     'אנדרואיד הופך את הפרופיל בעברית (הראש מימין), והאתר והאייפון של היום משאירים משמאל לימין. ההמלצה: כמו באנדרואיד, כי כך אושר כרטיס המסלול (RK) והתיאור "Goodaura ↓ Shino" נקרא באותו כיוון. האתר לא חלק מהעבודה הזו.',
     ['IP37.dc.html', 'IP38.dc.html'], []),
]

PCSS = """
.H .ph{position:absolute;width:393px;height:852px;border-radius:55px;overflow:hidden;background:var(--bg);box-shadow:0 0 0 1px rgba(14,34,51,.14),0 20px 50px rgba(10,25,45,.18)}
.H .phc{position:absolute;width:393px;font-size:16px;font-weight:700;line-height:1.3;color:var(--ink)}
.H .bh{position:absolute;left:60px;right:60px;top:44px;display:flex;flex-direction:column;gap:8px}
.H .bh .kk2{font-size:14px;font-weight:700;color:var(--acc)}
.H .bh h1{font-size:38px;font-weight:900;line-height:1.15}
.H .bh p{font-size:17px;line-height:1.5;color:var(--ink2);max-width:1560px}
.H .pnl{position:absolute;border-radius:18px;background:#fff;color:#10161D;padding:22px 26px;box-sizing:border-box;border:1px solid #D9DEE4}
.H .pnl h2{font-size:22px;font-weight:700;margin-bottom:10px}
.H .pnl table{border-collapse:collapse;width:100%;font-size:14.5px;line-height:1.45}
.H .pnl td,.H .pnl th{padding:8px 12px;border-bottom:1px solid #D9DEE4;text-align:start;vertical-align:top}
.H .pnl th{font-size:13px;color:#56616D;font-weight:700}
.H .pnl code{font-size:13px;background:#EEE8FB;color:#3D2A9E;border-radius:5px;padding:1px 5px;direction:ltr;unicode-bidi:isolate}
.H .isl{position:absolute;width:900px;height:760px;border-radius:18px;overflow:hidden;border:1px solid var(--line)}
"""
G4.MB.CSS = G4.MB.CSS + PCSS

PANELS = {'sheets': ('איזה גיליון הוא מה', sheets_table, 1500), 'gestures': ('מפת המחוות', gestures_table, 1500), 'haptics': ('רטט: אנדרואיד מול אייפון', haptics_table, 1400)}
X0, GAP, TOPY = 60, 64, 230


def topic_board(fn, kick, h1, rule, files, panels):
    T = phones()
    o = '<div class="bh"><span class="kk2">%s · iPhone</span><h1>%s</h1><p>%s</p></div>' % (kick, h1, rule)
    n = len(files)
    for i, f in enumerate(files):
        x = X0 + (n - 1 - i) * (W + GAP)          # right to left: the first phone at the right
        title, body, fx, lang = T[f]
        title = re.sub(r'^\d+ · ', '', title)
        o += '<p class="phc" style="left: %dpx; top: %dpx; text-align: %s" dir="%s">%s</p>' % (x, TOPY - 40, 'start', 'rtl' if lang == 'he' else 'ltr', title)
        o += '<div class="ph" dir="%s" lang="%s" style="left: %dpx; top: %dpx">%s<div class="di" aria-hidden="true"></div><div class="hi%s" aria-hidden="true"></div></div>' % (
            'rtl' if lang == 'he' else 'ltr', lang, x, TOPY, body, ' w' if f in ('IP14.dc.html', 'IP15.dc.html', 'IP16.dc.html') else '')
    w = X0 + n * W + (n - 1) * GAP + X0
    h = TOPY + H + 70
    for p in panels:
        if p == 'island':
            o += '<p class="phc" style="right: %dpx; top: %dpx; width: 900px">Dynamic Island: כל המצבים</p><div class="isl" style="right: %dpx; top: %dpx">%s</div>' % (X0, h, X0, h + 40, island_states())
            w = max(w, X0 + 900 + X0); h += 40 + 760 + 70
        else:
            t, fnc, pw = PANELS[p]
            ph = {'sheets': 640, 'gestures': 640, 'haptics': 700}[p]
            o += '<div class="pnl" dir="rtl" style="right: %dpx; top: %dpx; width: %dpx; height: %dpx"><h2>%s</h2>%s</div>' % (X0, h, pw, ph, t, fnc())
            w = max(w, X0 + pw + X0); h += ph + 70
    MB.phone(fn, kick, o, night=False, lang='he', w=w, h=h)
    return w, h


def ip00():
    topics = li(*['<b>%s (%s):</b> %s' % (k, f.split('-')[0], h) for f, k, h, _, _, _ in TOPICS])
    asks = ''.join('<p class="q"><span class="qn">%d</span><span>%s</span></p>' % (i + 1, t) for i, t in enumerate(QS))
    inner = ('<p class="sec">iPhone · משימה גדולה 1 · 30.11.2026 · ממתין לפיני</p>'
             '<h1>אותו עיצוב שאושר, ורק מה שבאייפון עובד אחרת</h1>'
             '<p class="lead">לא ציירתי מחדש שום מסך: הלוחות לוקחים את המסכים שאושרו לאנדרואיד ומראים איפה האייפון שונה: האי, הקצוות, הגיליונות, הרטט, מסך הנעילה והפקדים של המערכת. '
             'טלפון 393 על 852 (iPhone 15 ו-16 Pro). בכל לוח מתג יום ולילה. הסימונים הסגולים הם הערות עיצוב, לא חלק מהמסך.</p>'
             '<div class="rowx" style="align-items: stretch"><div class="card" style="flex: 1.35"><h2>תשעת הנושאים</h2>%s</div>'
             '<div class="card" style="flex: 1"><h2>לפיני: שש שאלות</h2>%s</div></div>'
             '<p class="cap"><b>לא כאן:</b> מסך הפתיחה, הגופנים, כניסת השפה (תאשר בנפרד), מסך האוכל והמפגש (FM, ממתין), המשחקים, ומבנה הבמה (אצל הארכיטקט). '
             '<b>לארכיטקט:</b> כפתור "סיום" במסך הנעילה (App Intent), חלון ה-App Store (StoreKit), שמירה לתמונות בלי קריאה, והבמה כשגיליון פתוח. '
             '<b>טקסטים חדשים לתוכן:</b> "נשמר בתמונות", "ירידה {n}", "מרבית היום {v} קמ״ש", "עוד כ-{n} דק׳" (מסך הנעילה). השאר קיים. '
             '<b>ביושר:</b> צויר בכלי העיצוב, לא נבדק באייפון. החלקים של המערכת (התראה, מקלדת, לוח שנה, שיתוף, מסך הנעילה) מצוירים בקירוב, והמערכת תצייר אותם בעצמה. '
             'המסירה: <span dir="ltr">design/handoff/2026-11-30-ios-adaptation/</span>.</p>' % (topics, asks))
    wb('IP00-iPhone.dc.html', 'iPhone: התאמות', 1280, 900, inner)


FILES = ['IP00-iPhone.dc.html'] + [t[0] for t in TOPICS]


def write_canvas(cj, sizes):
    j = json.load(open(cj, encoding='utf8'))
    for fn in list(j['boards']):
        if fn.startswith('IP'):
            j['boards'].pop(fn)
    j['order'] = [f for f in j['order'] if not f.startswith('IP')]
    for k in [k for k in j['notes'] if k.startswith('tip')]:
        j['notes'].pop(k)
    j['boards']['IP00-iPhone.dc.html'] = dict(x=0, y=0, w=1280, h=900, title='iPhone: מה ולמה, ושש שאלות (IP00)', page=PAGE)
    j['order'].append('IP00-iPhone.dc.html')
    y = 900 + 160
    for fn, kick, *_ in TOPICS:
        w, h = sizes[fn]
        j['boards'][fn] = dict(x=0, y=y, w=w, h=h, title='%s (%s)' % (kick, fn.split('-')[0]), page=PAGE)
        j['order'].append(fn)
        y += h + 160
    if not any(pg['id'] == PAGE for pg in j['pages']):
        j['pages'].insert(0, dict(id=PAGE, name=PAGE_NAME))
    j['notes']['t' + PAGE] = dict(kind='title1', maxW=2800, page=PAGE, x=0, y=-300, text='iPhone: אותו עיצוב, ורק מה שבאייפון עובד אחרת')
    j['launch'] = dict(view='canvas', page=PAGE)
    open(cj, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


def preview(out, assets):
    os.makedirs(out, exist_ok=True)
    loc = {os.path.splitext(f)[0]: os.path.join(assets, f) for f in os.listdir(assets)}
    for fn in FILES:
        s = open(os.path.join(PROJ, fn), encoding='utf8').read()
        s = s.replace('<script src="./support.js"></script>', '').replace('<x-dc>', '').replace('</x-dc>', '').replace('<helmet>', '').replace('</helmet>', '')
        s = re.sub(r'<script type="text/x-dc".*?</script>', '', s, flags=re.S)
        s = re.sub(r'/_blob/([0-9a-f]{32})', lambda m: 'file://' + loc.get(m.group(1), '/missing/' + m.group(1)), s)
        for mode in ('day', 'night'):
            open(os.path.join(out, fn.replace('.dc.html', '-%s.html' % mode)), 'w', encoding='utf8').write(s.replace('{{mode}}', mode))


def main():
    args = sys.argv[1:]
    pv = None
    if '--preview' in args:
        i = args.index('--preview'); pv = (args[i + 1], args[i + 2]); del args[i:i + 3]
    cj = args[0] if args else os.path.join(PROJ, 'canvas.json')
    sizes = {t[0]: topic_board(*t) for t in TOPICS}
    ip00()
    write_canvas(cj, sizes)
    if pv:
        preview(*pv)
    print('ok', cj, len(FILES), sizes)


if __name__ == '__main__':
    main()
