#!/usr/bin/env python3
"""Boards for the 13.12.2026 brief "what is new this season" (docs/handoff/2026-12-13-whats-new-design/BRIEF.md).
Canvas page `new`, boards WN00-WN14 in design/redesign/canvas2/project/. Design only, nothing is built.

Usage:
  python3 design/redesign/tools/wn_boards.py reliefs   # writes design/redesign/assets/wn/*.jpg (top view hillshade)
  python3 design/redesign/tools/wn_boards.py boards     # writes the boards; assets/wn/urls.json maps a relief to its canvas url

THE HONESTY RULE: no line is drawn for a new run. Tatra 3 shows only its two ends (the ends of our own Tatra 1 and 2,
which MTA says it shares); Kobi 2, Kobi 3, New Goodaura 3 and the new lifts show one pin at a real lift station of ours.
The "real line arrives" board is demonstrated on Tatra 2 (a real line), and says so."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sf_boards as S
from sf_boards import W, H, TOK, RUNC, RUNC_N, ICO, P, px, D

ASSETS = os.path.join(S.ROOT, 'design/redesign/assets/wn')
PAGE = 'new'
PAGE_NAME = 'חדש העונה (13.12)'
LIFT = {l['name']: l for l in D['lifts'] if l['name']}
_sp = LIFT['Snow Park']['g']
S.WIN['snowp'] = ([(_sp[0][0] + _sp[-1][0]) / 2, (_sp[0][1] + _sp[-1][1]) / 2], .30); S.OY['snowp'] = 320
S.WIN['low'] = ([42.4800, 44.4935], .14); S.OY['low'] = 300
OK = {'day': '#198549', 'night': '#46D08A'}; NO = {'day': '#C4261D', 'night': '#FF7468'}
ACC2 = {'day': '#5730BE', 'night': '#A485F6'}
F = "Heebo,system-ui,sans-serif"


def reliefs():
    S.ASSETS = ASSETS; S.reliefs(['tatra', 'snowp', 'low'])


# ---------------------------------------------------------------- the mark
def cord(mode, glint=None):
    """fresh corduroy: the groomer's stripes in the accent. glint = position (0..100) of the one-time light band."""
    t = TOK[mode]; g = f'repeating-linear-gradient(115deg,{t["acc"]} 0 3px,{ACC2[mode]} 3px 6px)'
    if glint is not None:
        g = f'linear-gradient(115deg,transparent {glint - 16}%,rgba(255,255,255,.78) {glint}%,transparent {glint + 16}%),' + g
    return g


SZ = {'s': (22, 12.5, 8), 'm': (28, 14.5, 11), 'l': (64, 34, 24)}


def badge(mode, word='חדש', size='s', state=None, st=None, glint=None):
    """the "new" mark. state: None (new), 'open', 'closed' (a live status joined to it), 'retired' (quiet outline)."""
    t = TOK[mode]; h, fs, pad = SZ[size]
    if state == 'retired':
        return (f'<span style="display:inline-flex;align-items:center;height:{h}px;padding:0 {pad}px;border-radius:{h / 2}px;box-sizing:border-box;'
                f'border:1.5px solid {t["ink2"]};color:{t["ink2"]};font:600 {fs}px {F};white-space:nowrap;flex:none">{word}</span>')
    a = (f'<span style="display:inline-flex;align-items:center;height:{h}px;padding:0 {pad}px;background:{cord(mode, glint)};color:{t["onacc"]};'
         f'font:800 {fs}px {F};letter-spacing:.2px;white-space:nowrap">{word}</span>')
    b = ''
    if state in ('open', 'closed'):
        c = (OK if state == 'open' else NO)[mode]
        b = (f'<span style="display:inline-flex;align-items:center;gap:{max(4, pad - 5)}px;height:{h}px;padding:0 {pad}px 0 {pad - 2}px;background:{t["case"]};color:{t["ink"]};'
             f'font:700 {fs}px {F};white-space:nowrap"><i style="width:{max(7, fs * .55):.0f}px;height:{max(7, fs * .55):.0f}px;border-radius:50%;background:{c}"></i>{st}</span>')
    return (f'<span style="display:inline-flex;height:{h}px;border-radius:{h / 2}px;overflow:hidden;flex:none;'
            f'box-shadow:0 0 0 1.5px {t["acc"]}{",0 3px 10px rgba(60,20,140,.28)" if size != "s" else ""}">{a}{b}</span>')


def coming(mode, text='הקו בדרך', fs=13):
    """the "line coming" hint: two ends, nothing between them."""
    t = TOK[mode]
    g = (f'<svg width="22" height="12" viewBox="0 0 22 12" aria-hidden="true"><circle cx="4" cy="6" r="3" fill="{t["ink2"]}"/>'
         f'<circle cx="18" cy="6" r="2.6" fill="none" stroke="{t["ink2"]}" stroke-width="1.8"/></svg>')
    return f'<span style="display:inline-flex;align-items:center;gap:6px;color:{t["ink2"]};font:600 {fs}px {F};white-space:nowrap">{g}{text}</span>'


def nflag(mode, x, y, name=None, run=None, word='חדש', anchor='below', n=None, kind=None, sel=False):
    """the new mark on the mountain: the flag family of the chosen lift (SF2), with the corduroy segment first."""
    t = TOK[mode]; rc = RUNC if mode == 'day' else RUNC_N
    w0 = word + (f' · {n}' if n else '')
    seg = (f'<span style="display:inline-flex;align-items:center;height:30px;padding:0 10px;background:{cord(mode)};color:{t["onacc"]};font:800 13.5px {F};white-space:nowrap">{w0}</span>')
    nm = ''
    if name:
        bg = rc[run] if run else t['lift']; fg = '#FFFFFF' if run and not (mode == 'night' and run == 'black') else t['case']
        nm = (f'<span style="display:inline-flex;align-items:center;gap:5px;height:30px;padding:0 11px 0 9px;background:{bg};color:{fg};font:700 14.5px {F};white-space:nowrap">'
              f'{ICO[kind] if kind else ""}<span dir="ltr">{name}</span></span>')
    half = (len(w0) * 8 + 20 + ((len(name) * 8.6 + 22 + (20 if kind else 0)) if name else 0)) / 2
    cx = min(max(x, 14 + half), W - 14 - half); stem = x - cx
    ring = f'0 0 0 2px {t["case"]},0 4px 12px rgba(8,18,36,.28)' + (f',0 0 0 9px {t["halo"]}' if sel else '')
    pill = f'<span style="display:inline-flex;height:30px;border-radius:15px;overflow:hidden;box-shadow:{ring}">{seg}{nm}</span>'
    st = f'<i style="display:block;width:2px;height:10px;background:{t["acc"]};transform:translateX({stem}px)"></i>'
    top = y - 48 if anchor == 'below' else y + 10
    return (f'<div style="position:absolute;left:{cx}px;top:{top}px;transform:translateX(-50%);display:flex;flex-direction:column;align-items:center">'
            + (pill + st if anchor == 'below' else st + pill) + '</div>')


def svg(inner):
    return f'<svg width="{W}" height="{H}" viewBox="0 0 {W} {H}" style="position:absolute;left:0;top:0" fill="none" aria-hidden="true">{inner}</svg>'


def ends(mode, top, bot, col, halo=True, beacon=False, bh=190):
    """a run with no line yet: its two real ends and nothing between them. halo: a soft round glow at each end (not a route).
    beacon: a column of light standing on the top end (screen up; on the live model: world up)."""
    t = TOK[mode]; c = (RUNC if mode == 'day' else RUNC_N)[col]; o = ['<defs><filter id="hb" x="-80%" y="-80%" width="260%" height="260%"><feGaussianBlur stdDeviation="9"/></filter>'
         f'<linearGradient id="bc" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="{t["acc"]}" stop-opacity=".62"/><stop offset=".7" stop-color="{t["acc"]}" stop-opacity=".16"/>'
         f'<stop offset="1" stop-color="{t["acc"]}" stop-opacity="0"/></linearGradient></defs>']
    if halo:
        for (x, y) in (top, bot): o.append(f'<circle cx="{x}" cy="{y}" r="25" fill="{t["acc"]}" opacity=".42" filter="url(#hb)"/>')
    if beacon:
        x, y = top
        o.append(f'<path d="M{x - 7} {y} L{x - 20} {y - bh} L{x + 20} {y - bh} L{x + 7} {y} Z" fill="url(#bc)"/><path d="M{x} {y} V{y - bh + 30}" stroke="#fff" stroke-opacity=".7" stroke-width="1.6" stroke-linecap="round"/>')
    o.append(f'<circle cx="{bot[0]}" cy="{bot[1]}" r="7" fill="{t["case"]}" stroke="{c}" stroke-width="3.4"/>')
    o.append(f'<circle cx="{top[0]}" cy="{top[1]}" r="8.5" fill="{c}" stroke="{t["case"]}" stroke-width="3"/>')
    return svg(''.join(o))


def lit(win, mode, keys, w=5, lamps=False, op=1):
    """real lines of ours, lit (casing and colour); lamps: small warm dots along the line (night run)."""
    t = TOK[mode]; rc = RUNC if mode == 'day' else RUNC_N; o = []
    for k in keys:
        for _, _, col, segs in S.runs_of(k):
            for s in segs:
                d = S.pth(win, s)
                o.append(f'<path d="{d}" stroke="{t["case"]}" stroke-width="{w + 4.5}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}"/>'
                         f'<path d="{d}" stroke="{rc[col]}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}"/>')
                if lamps:
                    for q in s[::3]:
                        x, y = px(win, q); o.append(f'<circle cx="{x}" cy="{y}" r="6" fill="#FFD27A" opacity=".28"/><circle cx="{x}" cy="{y}" r="2.2" fill="#FFE2A8"/>')
    return svg(''.join(o))


# ---------------------------------------------------------------- screen parts
def ico(path, s=20, w=2):
    return f'<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{path}</svg>'


P_MOON = '<path d="M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.500z"/>'
P_SNOW = '<path d="M12 3v18M4.200 7.500l15.600 9M19.800 7.500l-15.600 9M9.500 4.500 12 7l2.500-2.500M9.500 19.500 12 17l2.500 2.500"/>'
P_DRAG = '<path d="M3 6l18-2M12 5v7M8 12h8M12 12v8"/>'
P_CARPET = '<path d="M3 17 21 9M3 17v3M21 9v3M3 20l18-8"/><circle cx="12" cy="9" r="1.600"/>'
P_CHV = '<path d="M15 6l-6 6 6 6"/>'
P_SHARE = '<path d="M12 15V4M8 8l4-4 4 4M5 13v5a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-5"/>'
P_GRID = '<rect x="4" y="4" width="6.500" height="6.500" rx="1.500"/><rect x="13.500" y="4" width="6.500" height="6.500" rx="1.500"/><rect x="4" y="13.500" width="6.500" height="6.500" rx="1.500"/><rect x="13.500" y="13.500" width="6.500" height="6.500" rx="1.500"/>'


def status(mode, s, L='he'):
    t = TOK[mode]
    if s is None: return ''
    txt = {'he': ('פתוח', 'סגור'), 'en': ('Open', 'Closed')}[L][0 if s == 'open' else 1]
    return (f'<span style="display:inline-flex;align-items:center;gap:6px;font:600 13.5px {F};color:{t["ink2"]};white-space:nowrap">'
            f'<i style="width:8px;height:8px;border-radius:4px;background:{(OK if s == "open" else NO)[mode]}"></i>{txt}</span>')


def row(mode, lead, name, sub, st=None, extra='', L='he', first=False):
    t = TOK[mode]
    return (f'<button style="display:flex;align-items:center;gap:12px;min-height:52px;width:100%;border:0;border-top:{0 if first else 1}px solid {t["line"]};background:none;padding:6px 0;text-align:start;color:{t["ink"]}">'
            f'{lead}<span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><span style="font:700 17px {F};display:flex;align-items:center;gap:8px"><bdi>{name}</bdi>{extra}</span>'
            f'<span style="font:400 13.5px {F};color:{t["ink2"]}">{sub}</span></span>{status(mode, st, L)}</button>')


def runlead(mode, col):
    c = (RUNC if mode == 'day' else RUNC_N)[col]
    return f'<i style="flex:none;display:block;width:8px;height:38px;border-radius:4px;background:{c}"></i>'


def iclead(mode, path):
    t = TOK[mode]
    return (f'<span style="flex:none;width:38px;height:38px;border-radius:19px;display:flex;align-items:center;justify-content:center;'
            f'background:{t["halo"]};color:{t["ink"]}">{ico(path)}</span>')


def sec(mode, text, n):
    t = TOK[mode]
    return f'<div style="font:700 13px {F};color:{t["ink2"]};padding:12px 0 2px;letter-spacing:.2px">{text} · {n}</div>'


def btn(mode, s, primary=False, icon=''):
    t = TOK[mode]
    return (f'<button style="height:48px;padding:0 20px;border-radius:24px;border:{0 if primary else "1.5px solid " + t["line"]};display:inline-flex;align-items:center;gap:8px;'
            f'background:{t["acc"] if primary else "transparent"};color:{t["onacc"] if primary else t["ink"]};font:700 16px {F}">{icon}{s}</button>')


def xb(mode, L='he'):
    t = TOK[mode]
    return (f'<button aria-label="{"סגירה" if L == "he" else "Close"}" style="flex:none;width:44px;height:44px;border-radius:22px;border:0;background:transparent;color:{t["ink2"]};'
            f'display:flex;align-items:center;justify-content:center;padding:0">{ICO["close"]}</button>')


def bar(mode, L='he'):
    """the bottom bar of the home mountain (menu and runs buttons), simplified."""
    t = TOK[mode]; mn, rn = ('תפריט', 'מסלולים') if L == 'he' else ('Menu', 'Runs')
    b = lambda s, i='': (f'<button style="height:52px;flex:1;border-radius:26px;border:1px solid {t["line"]};background:{t["glass"]};color:{t["ink"]};'
                         f'font:700 16px {F};display:flex;align-items:center;justify-content:center;gap:8px;box-shadow:0 3px 10px rgba(8,18,36,.14)">{i}{s}</button>')
    return f'<div style="position:absolute;left:16px;right:16px;bottom:28px;display:flex;gap:10px">{b(mn, ico(P_GRID, 19))}{b(rn)}</div>'


LIST = [  # (section, [rows]); every fact has a source in WHATS-NEW-ON-THE-MAP.md and REPORT.md
    ('מסלולים', 4, [('run', 'blue', 'Tatra 3', 'כחול · 3 ק״מ'), ('run', 'blue', 'Kobi 3', 'כחול · 3 ק״מ · צד Kobi'),
                 ('run', 'blue', 'Kobi 2', 'כחול · 2.3 ק״מ · צד Kobi'), ('run', 'blue', 'New Goodaura 3', 'כחול · מואר בלילה')]),
    ('רכבלים', 3, [('ic', P_DRAG, '2 מעליות גרירה', '1.4 ק״מ יחד · אזור הסנופארק'), ('ic', P_CARPET, 'מסוע מקורה', '200 מ׳ · אזור הסנופארק')]),
    ('ועוד', 2, [('ic', P_MOON, 'גלישת לילה ב-New Goodaura', 'New Goodaura 3 ו-Pirveli'), ('ic', P_SNOW, 'שלג מלאכותי', '12.5 ק״מ · 7 מסלולים')]),
]
LIST_EN = [
    ('Runs', 4, [('run', 'blue', 'Tatra 3', 'Blue · 3 km'), ('run', 'blue', 'Kobi 3', 'Blue · 3 km · Kobi side'),
              ('run', 'blue', 'Kobi 2', 'Blue · 2.3 km · Kobi side'), ('run', 'blue', 'New Goodaura 3', 'Blue · lit at night')]),
    ('Lifts', 3, [('ic', P_DRAG, '2 drag lifts', '1.4 km together · Snowpark area'), ('ic', P_CARPET, 'Covered magic carpet', '200 m · Snowpark area')]),
    ('More', 2, [('ic', P_MOON, 'Night skiing on New Goodaura', 'New Goodaura 3 and Pirveli'), ('ic', P_SNOW, 'Snowmaking', '12.5 km · 7 runs')]),
]


def listbody(mode, L='he', st='closed', upto=99, hero=None, opened=(), foot=True):
    t = TOK[mode]; data = LIST if L == 'he' else LIST_EN
    title, subt = ('חדש העונה', 'גודאורי · 2026/27 · נפתחת ב-<bdi>20.12</bdi>') if L == 'he' else ('New this season', 'Gudauri · 2026/27 · opens <bdi>20.12</bdi>')
    if st == 'open': subt = 'גודאורי · 2026/27' if L == 'he' else 'Gudauri · 2026/27'
    num = (f'<span style="flex:none;display:inline-flex;align-items:center;justify-content:center;width:64px;height:64px;border-radius:32px;background:{cord(mode, hero)};'
           f'color:{t["onacc"]};font:300 38px {F};box-shadow:0 0 0 2px {t["acc"]},0 6px 18px rgba(60,20,140,.3)">9</span>')
    o = [f'<div style="display:flex;align-items:center;gap:14px">{num}<span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:2px">'
         f'<span style="font:800 28px/1.1 {F}">{title}</span><span style="font:400 14px {F};color:{t["ink2"]}">{subt}</span></span>{xb(mode, L)}</div>']
    o.append('<div style="display:flex;flex-direction:column;overflow:hidden">'); k = 0
    for name, cnt, rows in data:
        if k >= upto: break
        o.append(sec(mode, name, cnt))
        for i, r in enumerate(rows):
            if k >= upto: break
            lead = runlead(mode, r[1]) if r[0] == 'run' else iclead(mode, r[1])
            s = None if st is None else ('open' if r[2] in opened else ('closed' if (st == 'closed' or r[0] == 'run' or 'גרירה' in r[2] or 'drag' in r[2] or 'מסוע' in r[2] or 'carpet' in r[2]) else None))
            if r[0] != 'run' and (r[1] in (P_MOON, P_SNOW)): s = None
            o.append(row(mode, lead, r[2], r[3], s, L=L, first=i == 0)); k += 1
    o.append('</div>')
    if foot and upto >= 99: o.append(f'<div style="display:flex;justify-content:center;padding:4px 0 10px">{mta(mode, L)}</div>')
    return ''.join(o)


def mtn(win, mode, quiet=True, runs=True):
    return S.img(U[f'{win}-{mode}.jpg']) + S.mapsvg(win, mode, quiet=quiet, runs=runs)


def dim(op=.28):
    return f'<div style="position:absolute;inset:0;background:rgba(20,26,60,{op})"></div>'


def card(mode, title, sub, facts, st='closed', L='he', line='coming', top=520, src=None, b=True, kind=None, attr=True):
    """the detail card of one new thing."""
    t = TOK[mode]; he = L == 'he'
    stt = None if st is None else (('פתוח', 'סגור') if he else ('Open', 'Closed'))[0 if st == 'open' else 1]
    head = (f'<div style="display:flex;align-items:flex-start;gap:10px"><span style="flex:1;min-width:0;display:flex;flex-direction:column;gap:6px">'
            f'<span style="display:flex;align-items:center;gap:10px;flex-wrap:wrap"><span dir="auto" style="font:800 28px/1.1 {F}">{title}</span>'
            f'{badge(mode, "חדש" if he else "New", "m", st, stt)}</span><span style="font:400 15px {F};color:{t["ink2"]}">{sub}</span></span>{xb(mode, L)}</div>')
    fr = ''.join(f'<div style="display:flex;gap:10px;min-height:30px;align-items:center;font:400 15px {F}"><span style="width:{64 if he else 56}px;flex:none;color:{t["ink2"]}">{a}</span><span dir="auto" style="font-weight:600">{v}</span></div>' for a, v in facts)
    ln = {'coming': coming(mode, 'הקו בדרך' if he else 'Line coming'), 'real': f'<span style="font:600 13px {F};color:{t["acc"]}">{"הקו על המפה" if he else "Line on the map"}</span>', None: ''}[line]
    foot = (f'<div style="display:flex;align-items:center;justify-content:space-between;gap:10px">{ln}'
            f'<span style="font:400 12.5px {F};color:{t["ink2"]}">{mta(mode, L) if attr else ""}</span></div>')
    bt = f'<div style="display:flex;gap:10px;padding-top:2px">{btn(mode, "שיתוף" if he else "Share", True, ico(P_SHARE, 18, 2.2))}</div>' if b else ''
    return S.sheet(mode, top, head + f'<div style="height:1px;background:{t["line"]}"></div><div>{fr}</div>' + foot + bt)


P_EXT = '<path d="M14 5h5v5M19 5l-8 8M11 6H6a1 1 0 0 0-1 1v11a1 1 0 0 0 1 1h11a1 1 0 0 0 1-1v-5"/>'
MTA_URL = 'https://mta.ski/en/resorts/gudauri-kobi/maps'


def mta(mode, L='he'):
    """the one small attribution line: in the item card and at the foot of the list, never on the map."""
    t = TOK[mode]
    return (f'<a href="{MTA_URL}" style="display:inline-flex;align-items:center;gap:5px;min-height:44px;font:500 12.5px {F};color:{t["ink2"]};text-decoration:underline;'
            f'text-decoration-color:{t["line"]};text-underline-offset:3px;white-space:nowrap">{"מבוסס על המפה של MTA" if L == "he" else "Based on MTA's map"}{ico(P_EXT, 13, 2)}</a>')


def zone(mode, x, y, r=44):
    """a soft area where only a zone is known (no edge, no route)."""
    return svg(f'<defs><filter id="zb" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="14"/></filter></defs><circle cx="{x}" cy="{y}" r="{r}" fill="{TOK[mode]["acc"]}" opacity=".34" filter="url(#zb)"/>')


def dot(mode, x, y, path):
    """a small flag on a real run of ours: night lit or snowmaking."""
    t = TOK[mode]
    return (f'<span style="position:absolute;left:{x - 11}px;top:{y - 11}px;width:22px;height:22px;border-radius:11px;background:{t["glass"]};color:{t["ink"]};display:flex;align-items:center;justify-content:center;'
            f'box-shadow:0 0 0 1.5px {t["acc"]},0 2px 6px rgba(8,18,36,.25)">{ico(path, 13, 2.2)}</span>')


def note(text, x, y, w=170): return S.note(text, x, y, w)


# ---------------------------------------------------------------- boards
def boards():
    global U
    U = json.load(open(os.path.join(S.ASSETS, 'urls.json')))
    if os.path.exists(os.path.join(ASSETS, 'urls.json')): U.update(json.load(open(os.path.join(ASSETS, 'urls.json'))))
    for d in (S.ASSETS, ASSETS):
        for f in os.listdir(d):
            if f.endswith('.jpg') and f not in U: U[f] = 'file://' + os.path.join(d, f)
    sizes = {}

    def B(fn, title, body, w=W, h=H, lang='he'):
        S.board(fn, title, body, w, h, lang); sizes[fn] = (title, w, h)

    def strip(mode, phones, caps):
        return S.strip(mode, phones, caps), len(phones) * W + (len(phones) - 1) * 48, H + 56

    t1 = S.runs_of('Tatra 1')[0][3][0]
    TT, TB = px('tatra', t1[0]), px('tatra', t1[-1])            # Tatra 3 shares both ends with our Tatra 1 and 2 (MTA)
    kg = [P(g) for g in LIFT['Kobi']['g']]; ka, kb = px('kobin', kg[0]), px('kobin', kg[-1]); KTOP = ka if LIFT['Kobi']['g'][0][0] < LIFT['Kobi']['g'][-1][0] else kb   # the Kobi gondola's upper station (far from the Kobi base, low on the turned view)
    ng = [P(g) for g in LIFT['New Goodaura']['g']]; na, nb = px('low', ng[0]), px('low', ng[-1]); NGTOP = na if na[1] < nb[1] else nb
    sg = [P(g) for g in LIFT['Snow Park']['g']]; sa, sb = px('snowp', sg[0]), px('snowp', sg[-1]); SPB = sa if sa[1] > sb[1] else sb
    facts_t3 = [('התחלה', 'ראש <bdi>Goodaura</bdi>'), ('סיום', 'תחתית <bdi>Shino</bdi>'), ('אורך', '3 ק״מ')]

    # ---- WN1: the mark (sheet)
    def cell(mode, inner, cap, w=None):
        t = TOK[mode]
        return (f'<div style="display:flex;flex-direction:column;gap:10px;align-items:flex-start{";width:" + str(w) + "px" if w else ""}"><div style="display:flex;align-items:center;gap:14px;flex-wrap:wrap;'
                f'padding:22px 24px;border-radius:20px;background:{t["bg"]};color:{t["ink"]};min-height:64px;box-sizing:border-box{";width:100%" if w else ""}">{inner}</div>'
                f'<span style="font:500 14px/1.4 {F};color:#4A5560">{cap}</span></div>')
    hero = (f'<div style="display:flex;gap:28px;align-items:flex-end;flex-wrap:wrap">{cell("day", badge("day", size="l"), "ביום")}{cell("night", badge("night", size="l"), "בלילה")}'
            f'{cell("day", badge("day", size="l", glint=22) + badge("day", size="l", glint=55) + badge("day", size="l", glint=88), "הכניסה: פס אור אחד חוצה את הקורדרוי, 600 מ״ש, פעם אחת. אחר כך הסימן עומד.")}</div>')
    states = ''.join(cell(m, x, c) for m, x, c in [
        ('day', badge('day', size='m'), 'חדש'), ('day', badge('day', size='m', state='open', st='פתוח'), 'חדש ופתוח (רק לפי העדכון החי)'),
        ('day', badge('day', size='m', state='closed', st='סגור'), 'חדש וסגור'), ('night', badge('night', size='m', state='open', st='פתוח'), 'בלילה'),
        ('day', coming('day'), 'הקו בדרך: שני קצוות, שום דבר ביניהם'), ('day', badge('day', 'פורק', 'm', 'retired'), 'רכבל שפורק: שקט, בלי צבע')])
    langs = ''.join(cell('day', badge('day', w_, 'm') + badge('day', w_, 's'), c) for w_, c in [('חדש', 'עברית'), ('New', 'English'), ('Новое', 'Русский'), ('ახალი', 'ქართული')])
    tk = TOK['day']
    use = (cell('day', f'<div style="width:236px;border-radius:22px;background:{tk["glass"]};padding:16px 18px;box-sizing:border-box;display:flex;flex-direction:column;gap:8px;box-shadow:0 6px 18px rgba(8,18,36,.16)">'
                       f'<span style="display:flex;justify-content:space-between;align-items:center"><i style="display:block;width:44px;height:6px;border-radius:3px;background:{RUNC["blue"]}"></i>{badge("day")}</span>'
                       f'<span style="font:700 28px/1.05 {F}">Tatra 3</span><span style="font:400 14.5px {F};color:{tk["ink2"]}">3 ק״מ · כחול</span></div>', 'כרטיס במדף: בפינה, מול פס הצבע')
           + cell('day', f'<div style="width:300px">{row("day", runlead("day", "blue"), "Tatra 3", "כחול · 3 ק״מ", "closed", badge("day"), first=True)}</div>', 'שורה ברשימה: אחרי השם')
           + cell('day', f'<div style="width:270px;display:flex;flex-direction:column;gap:4px"><span style="display:flex;align-items:center;gap:10px"><span style="font:700 26px {F}">Snow Park</span>{badge("day", size="m", state="closed", st="סגור")}</span>'
                         f'<span style="font:400 15px {F};color:{tk["ink2"]}">מעלית גרירה</span></div>', 'גיליון רכבל: ליד השם, עם המצב')
           + cell('day', f'<div style="position:relative;width:200px;height:70px">{nflag("day", 100, 62, "Kobi 3", "blue").replace("left:", "left:", 1)}</div>', 'על ההר: דגל, כמו שם של רכבל נבחר'))
    rules = ('<b>הסימן הוא קורדרוי:</b> הפסים שהמפלסת משאירה על מסלול שאף אחד עוד לא ירד בו. סגול האלפנגלו שלנו, לא צבע של מסלול. '
             '<b>תנועה:</b> פס אור אחד בכניסה, בפעם הראשונה שרואים את הדבר החדש. בלי לולאה. בהפחתת תנועה: בלי פס. '
             '<b>קורא מסך:</b> "חדש העונה" לפני השם. <b>ניגודיות:</b> לבן על הסגול 6.6:1, כהה על הסגול הבהיר 8:1.')
    body = (f'<div dir="rtl" style="width:1500px;box-sizing:border-box;padding:48px 56px;background:#F6F7F9;color:#10161D;font-family:{F};display:flex;flex-direction:column;gap:30px">'
            f'<div><div style="font:700 15px {F};color:#6B3FD4">WN1 · הסימן</div><h1 style="margin:6px 0 0;font:800 44px/1.1 {F}">חדש: קורדרוי טרי</h1></div>{hero}'
            f'<div style="display:flex;gap:18px;flex-wrap:wrap">{states}</div><div style="display:flex;gap:18px;flex-wrap:wrap">{langs}</div>'
            f'<div style="display:flex;gap:18px;flex-wrap:wrap;align-items:flex-end">{use}</div><p style="margin:0;font:400 17px/1.6 {F};max-width:1180px">{rules}</p></div>')
    B('WN1.dc.html', 'הסימן "חדש" (WN1)', body, 1500, 900)

    # ---- WN2: entry points (three phones)
    m = 'day'; t = TOK[m]
    tile = lambda ti, s: (f'<button style="height:86px;border-radius:20px;border:1px solid {t["line"]};background:rgba(20,30,50,.035);padding:12px 14px;display:flex;flex-direction:column;justify-content:flex-end;gap:2px;text-align:start;color:{t["ink"]}">'
                          f'<span style="font:700 16px {F}">{ti}</span><span style="font:400 12.5px {F};color:{t["ink2"]}">{s}</span></button>')
    newtile = (f'<button style="position:relative;height:72px;border-radius:20px;border:0;background:{t["case"]};box-shadow:0 0 0 2px {t["acc"]};padding:0 14px;display:flex;align-items:center;gap:12px;text-align:start;color:{t["ink"]};overflow:hidden">'
               f'<i style="position:absolute;inset-inline-start:0;top:0;bottom:0;width:10px;background:{cord(m)}"></i><span style="width:6px"></span>'
               f'<span style="flex:1;display:flex;flex-direction:column;gap:1px"><span style="font:800 18px {F}">חדש העונה</span><span style="font:400 13px {F};color:{t["ink2"]}">4 מסלולים · 3 רכבלים · גלישת לילה</span></span>'
               f'<span style="display:inline-flex;align-items:center;justify-content:center;min-width:30px;height:30px;border-radius:15px;background:{cord(m)};color:{t["onacc"]};font:800 15px {F}">9</span></button>')
    menu = (f'<div style="display:flex;flex-direction:column;gap:10px">{newtile}<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px">'
            + tile('כרטיס סקי', '4 ימים · 390 ₾') + tile('הקבוצה שלי', '6 חברים') + tile('אוכל ושתייה', '25 מקומות') + tile('משחקים', '7 משחקים')
            + tile('ימי גלישה', 'עוד לא הוקלט יום') + tile('רכבלים ומזג אוויר', 'נפתחים ב-<bdi>20.12</bdi>') + '</div></div>')
    a = mtn('south', m, quiet=False) + dim(.22) + S.sheet(m, 392, menu) + note('בתפריט: אריח רחב מעל האריחים, עם המספר. אחרי הכניסה הראשונה המספר נעלם והמסגרת הסגולה הופכת לקו רגיל.', 20, 240, 200)
    home = (f'<button style="position:absolute;left:16px;right:16px;bottom:96px;height:68px;border-radius:22px;border:0;background:{t["glass"]};box-shadow:0 0 0 2px {t["acc"]},0 8px 22px rgba(60,20,140,.25);'
            f'display:flex;align-items:center;gap:12px;padding:0 6px 0 16px;text-align:start;color:{t["ink"]}">{badge(m, size="m", glint=60)}'
            f'<span style="flex:1;display:flex;flex-direction:column"><span style="font:800 17px {F}">חדש העונה בגודאורי</span><span style="font:400 13px {F};color:{t["ink2"]}">אספנו הכל: 4 מסלולים, 3 רכבלים, גלישת לילה</span></span>{xb(m)}</button>')
    b = mtn('south', m, quiet=False) + S.toppill(m, 'הרכבלים עולים ב-<bdi>20.12</bdi>') + nflag(m, *px('south', t1[0]), n=None) + home + bar(m)
    b += note('פעם אחת, על ההר: כרטיס מעל הכפתורים. נגיעה פותחת את הרשימה, X סוגר, ואחרי זה הוא לא חוזר. הסימנים הקטנים נשארים על ההר.', 190, 420, 180)
    ps = (f'<div style="display:flex;align-items:center;gap:14px"><span style="flex:none;width:76px;height:76px;border-radius:38px;border:5px solid {t["acc"]};box-sizing:border-box;display:flex;align-items:center;justify-content:center;font:300 30px {F}">7</span>'
          f'<span style="display:flex;flex-direction:column;gap:3px"><b style="font:700 19px {F}">הרכבלים עולים ב-<bdi>20.12</bdi></b><span style="font:400 13px {F};color:{t["ink2"]}">יום ראשון · לפי MTA, יכולה להשתנות עם השלג</span></span></div>'
          f'<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px">{tile("24 ימים לטיסה", "11 עד 13.1 · 3 ימי סקי")}{tile("305 ₾", "כרטיס 3 ימים · מבוגר")}</div>{newtile}')
    c = mtn('south', m, quiet=False) + S.toppill(m, 'הרכבלים עולים ב-<bdi>20.12</bdi>') + dim(.2) + S.sheet(m, 508, ps) + note('בגיליון שלפני העונה: אותו אריח, מתחת לשני האריחים שאושרו (IX2).', 20, 380, 190)
    body, w, h = strip(m, [S.phone(m, b), S.phone(m, a), S.phone(m, c)], ['על ההר · פעם אחת', 'בתפריט · עם מספר', 'בגיליון שלפני העונה'])
    B('WN2.dc.html', 'שלוש כניסות (WN2)', body, w, h)

    # ---- WN3: the list, the first time (three moments)
    f1 = mtn('south', m) + dim(.34) + S.sheet(m, 118, listbody(m, upto=0, hero=20)) + note('פעם ראשונה: ההר מתכהה, הגיליון עולה, ופס האור חוצה את העיגול עם המספר.', 196, 330, 176)
    f2 = mtn('south', m) + dim(.34) + S.sheet(m, 118, listbody(m, upto=5, hero=70)) + note('השורות נכנסות אחת אחרי השנייה, 40 מ״ש בין שורה לשורה, 220 מ״ש כל אחת.', 196, 660, 176)
    f3 = mtn('south', m) + dim(.34) + S.sheet(m, 118, listbody(m))
    body, w, h = strip(m, [S.phone(m, f1), S.phone(m, f2), S.phone(m, f3)], ['0 מ״ש · נפתח', '350 מ״ש · השורות נכנסות', '700 מ״ש · עומד'])
    B('WN3.dc.html', 'הרשימה, בפעם הראשונה (WN3)', body, w, h)

    # ---- WN4: the list later, night, English
    m = 'night'
    i = mtn('south', m) + dim(.3) + S.sheet(m, 118, listbody(m, L='en')) + S.note_en('Later visits: the sheet opens as every sheet does. No glint, no cascade.', 190, 70, 180)
    B('WN4.dc.html', 'New this season · later, night, English (WN4)', S.phone(m, i, rtl=False), lang='en')

    # ---- WN5: the list after the opening: live status per row
    m = 'day'
    i = mtn('south', m) + dim(.34) + S.sheet(m, 118, listbody(m, st='open', opened=('Tatra 3',)))
    i += note('אחרי 20.12: המצב בכל שורה מהעדכון החי בלבד. Tatra 3 פתוח רק כש-MTA אומרת פתוח.', 196, 96, 180)
    B('WN5.dc.html', 'הרשימה אחרי הפתיחה (WN5)', S.phone(m, i))

    # ---- WN6: no line yet, three options (Tatra 3)
    sib = svg('').replace('</svg>', '') + '</svg>'
    base = lambda: mtn('tatra', m) + S.glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    cd = card(m, 'Tatra 3', 'מסלול כחול', facts_t3, top=590, b=False)
    o1 = base() + ends(m, TT, TB, 'blue') + nflag(m, TT[0], TT[1], 'Tatra 3', 'blue', anchor='above') + cd
    o1 += note('א · קצוות: ההתחלה והסיום, עם הילה רכה. בין שתי הנקודות אין כלום.', 20, 330, 170)
    o2 = base() + ends(m, TT, TB, 'blue', beacon=True) + nflag(m, TT[0], TT[1], 'Tatra 3', 'blue', anchor='above') + cd
    o2 += note('ב · משואה (מומלץ): עמוד אור עומד על נקודת ההתחלה. רואים אותו מכל ההר, והוא לא יכול להיקרא כמסלול.', 20, 330, 176)
    o3 = base() + lit('tatra', m, ['Tatra 1', 'Tatra 2'], w=3.2, op=.75) + ends(m, TT, TB, 'blue') + nflag(m, TT[0], TT[1], 'Tatra 3', 'blue', anchor='above') + cd
    o3 += note('ג · אחים: Tatra 1 ו-2 (קווים אמיתיים) דולקים חלש, כי הם יוצאים ומגיעים לאותן נקודות. לא מומלץ: קל לחשוב שאחד מהם הוא Tatra 3.', 20, 320, 180)
    body, w, h = strip(m, [S.phone(m, o1), S.phone(m, o2), S.phone(m, o3)], ['א · קצוות', 'ב · משואה · מומלץ', 'ג · אחים'])
    B('WN6.dc.html', 'מסלול חדש בלי קו: שלוש אפשרויות (WN6)', body, w, h)

    # ---- WN7: the detail card (recommended look), day
    i = base() + ends(m, TT, TB, 'blue', beacon=True) + nflag(m, TT[0], TT[1], 'Tatra 3', 'blue', anchor='above') + card(m, 'Tatra 3', 'מסלול כחול', facts_t3, top=500)
    i += note('נבחר מהרשימה: המצלמה טסה אל שתי הנקודות, המשואה עולה פעם אחת (500 מ״ש) ועומדת. שאר הקווים שקטים.', 20, 290, 176)
    B('WN7.dc.html', 'Tatra 3 · הכרטיס (WN7)', S.phone(m, i))

    # ---- WN8: Kobi 2 and 3: the Kobi side, one counted pin at the gondola's upper station
    i = mtn('kobin', m) + S.glassbtn(m, ICO['back'], 16, 52, 'חזרה') + nflag(m, KTOP[0], KTOP[1], n=2, sel=True, anchor='above' if KTOP[1] < 150 else 'below') + S.compass(m, label='צד Kobi', y=452)
    two = (row(m, runlead(m, 'blue'), 'Kobi 3', 'כחול · 3 ק״מ', 'closed', coming(m), first=True) + row(m, runlead(m, 'blue'), 'Kobi 2', 'כחול · 2.3 ק״מ', 'closed', coming(m)))
    i += S.sheet(m, 560, f'<div style="display:flex;align-items:center;gap:10px"><span style="flex:1;font:800 24px {F}">חדש בצד Kobi</span>{xb(m)}</div>{two}'
                         f'<span style="font:400 12.5px {F};color:{TOK[m]["ink2"]}">מבוסס על המפה של MTA</span>')
    i += note('Kobi 2 ו-3: הקצוות עוד לא ידועים, אז סיכה אחת עם מספר, בתחנה העליונה של הגונדולה. המעבר לצד Kobi והמצפן: כמו במדף (SF6, SF7).', 20, 250, 190)
    B('WN8.dc.html', 'Kobi 2 ו-3 · צד Kobi (WN8)', S.phone(m, i))

    # ---- WN9: the new lifts, night
    m = 'night'
    i = mtn('snowp', m) + S.glassbtn(m, ICO['back'], 16, 52, 'חזרה') + nflag(m, SPB[0], SPB[1], n=3, sel=True)
    lf = (row(m, iclead(m, P_DRAG), '2 מעליות גרירה', '1.4 ק״מ יחד', 'closed', first=True) + row(m, iclead(m, P_CARPET), 'מסוע מקורה', '200 מ׳', 'closed'))
    i += S.sheet(m, 548, f'<div style="display:flex;align-items:center;gap:10px"><span style="flex:1;display:flex;align-items:center;gap:10px"><span style="font:800 24px {F}">אזור הסנופארק</span>{badge(m, size="m")}</span>{xb(m)}</div>{lf}'
                         f'<span style="font:400 12.5px {F};color:{TOK[m]["ink2"]}">המיקום המדויק עוד לא פורסם · מבוסס על המפה של MTA</span>')
    i += note('רכבלים חדשים: סיכה אחת באזור, בתחנה התחתונה של Snow Park. בלי קו, עד שיש מדידה. הכיסאות הישנים נשארים על המפה עד שפיני מאשר שפורקו.', 20, 250, 196)
    B('WN9.dc.html', 'רכבלים חדשים · בלילה (WN9)', S.phone(m, i))

    # ---- WN10: night skiing and snowmaking
    n1 = mtn('low', m) + lit('low', m, ['Pirveli'], lamps=True) + S.glassbtn(m, ICO['back'], 16, 52, 'חזרה') + nflag(m, NGTOP[0], NGTOP[1], 'New Goodaura 3', 'blue')
    n1 += card(m, 'גלישת לילה', 'עוברת ל-<bdi>New Goodaura</bdi>', [('מוארים', '<bdi>New Goodaura 3</bdi>, <bdi>Pirveli</bdi>'), ('שעות', 'עוד לא פורסמו')], st=None, line=None, top=560, b=False)
    n1 += note('Pirveli (קו אמיתי) נדלק עם פנסים. New Goodaura 3 בלי קו: דגל בתחנה העליונה של הכיסאות.', 20, 300, 176)
    m = 'day'
    snow = ['Goodaura 1', 'Goodaura 2', 'Kikilo 2', 'New Goodaura', 'Pirveli', 'Soliko 1']
    n2 = mtn('low', m) + lit('low', m, snow, w=3.6) + S.glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    n2 += card(m, 'שלג מלאכותי', '12.5 ק״מ, מהם 7.5 חדשים', [('מסלולים', '7, לפי הסימון של MTA'), ('חדש', '<bdi>Soliko</bdi> ו-<bdi>Kikilo</bdi>')], st=None, line=None, top=560, b=False, src='לפי MTA · <bdi>9.12.2026</bdi>')
    n2 += note('שישה מסלולים שיש לנו קו שלהם נדלקים יחד. השביעי, New Goodaura 3, בסיכה. על כרטיס של מסלול: סמל פתית קטן ליד השם.', 20, 300, 180)
    body, w, h = strip(m, [S.phone('night', n1), S.phone(m, n2)], ['גלישת לילה', 'שלג מלאכותי'])
    B('WN10.dc.html', 'לילה ושלג מלאכותי (WN10)', body, w, h)

    # ---- WN11: the real line arrives (shown on Tatra 2, a real line of ours)
    t2 = S.runs_of('Tatra 2')[0][3][0]; A2, B2 = px('tatra', t2[0]), px('tatra', t2[-1])
    def part(frac):
        k = max(2, int(len(t2) * frac)); return svg(f'<path d="{S.pth("tatra", t2[:k])}" stroke="{TOK[m]["case"]}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>'
                                                   f'<path d="{S.pth("tatra", t2[:k])}" stroke="{RUNC["blue"]}" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"/>')
    demo = lambda s: f'<div style="position:absolute;left:0;right:0;top:0;height:34px;background:#6B3FD4;color:#fff;font:700 13px/34px {F};text-align:center">{s}</div>'
    cdc = card(m, 'Tatra 2', 'מסלול כחול', [('אורך', '3 ק״מ')], top=600, b=False)
    r1 = base() + ends(m, A2, B2, 'blue', beacon=True) + nflag(m, A2[0], A2[1], 'Tatra 2', 'blue', anchor='above') + cdc + demo('הדגמה על Tatra 2 · ל-Tatra 3 אין קו עדיין')
    r1 += note('לפני: משואה ושני קצוות. "הקו בדרך".', 20, 420, 160)
    r2 = base() + ends(m, A2, B2, 'blue', halo=False) + part(.55) + nflag(m, A2[0], A2[1], 'Tatra 2', 'blue', anchor='above') + cdc + demo('הדגמה על Tatra 2 · ל-Tatra 3 אין קו עדיין')
    r2 += note('המשואה מתקפלת אל הנקודה (200 מ״ש), והקו מצייר את עצמו מלמעלה למטה (900 מ״ש). פעם אחת, בפעם הראשונה שרואים את המסלול אחרי העדכון.', 20, 400, 180)
    pr = S.runs_of('Tatra 2')[0]; q = px('tatra', t2[int(len(t2) * .45)])
    r3 = base() + S.mapsvg('tatra', m, sel_run='Tatra 2', quiet=True).replace('<svg ', '<svg data-x ') + S.flag(m, q[0], q[1] - 4, 'Tatra 2', run='blue')
    r3 += card(m, 'Tatra 2', 'מסלול כחול', [('אורך', '2.7 ק״מ, מהקו')], top=600, b=False, line='real') + demo('הדגמה על Tatra 2 · ל-Tatra 3 אין קו עדיין')
    r3 += note('אחרי: מסלול רגיל, עם שם על הקו. בכרטיס "הקו על המפה", והאורך מהקו עצמו. הסימן "חדש" נשאר עד סוף העונה.', 20, 400, 180)
    body, w, h = strip(m, [S.phone(m, r1), S.phone(m, r2), S.phone(m, r3)], ['לפני · הקו בדרך', 'הקו מצטייר · 900 מ״ש', 'אחרי · הקו על המפה'])
    B('WN11.dc.html', 'הקו האמיתי מגיע (WN11)', body, w, h)

    # ---- WN12: in the run shelf, after the opening, night: new and open
    m = 'night'; t = TOK[m]
    i = mtn('tatra', m) + ends(m, px('tatra', t1[0]), px('tatra', t1[-1]), 'blue', beacon=True) + nflag(m, TT[0], TT[1], 'Tatra 3', 'blue', anchor='above') + S.toppill(m, 'הארוכים')
    i += S.shelf(m, [('Tatra 1', 'blue', '3.2 ק״מ · כחול'), ('Tatra 3', 'blue', '3 ק״מ · כחול'), ('Kobi', 'blue', '2.9 ק״מ · כחול')], 1)
    i += f'<div style="position:absolute;left:{W / 2 - 100}px;top:{574 + 40 + 124}px;width:200px;display:flex;justify-content:space-between;align-items:center">{badge(m, state="open", st="פתוח")}{coming(m, fs=12.5)}</div>'
    i += note('במדף המסלולים: המסלול החדש הוא כרטיס רגיל, עם הסימן. כשהכרטיס נעצר באמצע, המצלמה טסה אל הקצוות והמשואה עולה, במקום קו ושם על הקו.', 196, 250, 180)
    B('WN12.dc.html', 'במדף · חדש ופתוח, בלילה (WN12)', S.phone(m, i))

    # ---- WN13: the share card (image only)
    t = TOK['night']
    li = lambda a, b_: (f'<div style="display:flex;align-items:baseline;gap:14px"><span style="font:300 54px/1 {F};min-width:92px;text-align:start"><bdi>{a}</bdi></span><span style="font:600 22px/1.25 {F}">{b_}</span></div>')
    sc = (f'<div dir="rtl" style="position:relative;width:540px;height:675px;overflow:hidden;background:{t["bg"]};color:{t["ink"]};font-family:{F}">'
          f'<img src="{U["south-night.jpg"]}" alt="" style="position:absolute;left:-60px;top:-120px;width:660px;height:1428px;opacity:.9"/>'
          f'<div style="position:absolute;inset:0;background:linear-gradient(rgba(11,18,32,.25),rgba(11,18,32,.82) 62%)"></div>'
          f'<div style="position:absolute;inset:0;padding:40px 40px 34px;box-sizing:border-box;display:flex;flex-direction:column;gap:22px">'
          f'<div style="display:flex;align-items:center;gap:14px">{badge("night", "חדש העונה", "l")}</div>'
          f'<div style="font:800 58px/1.02 {F}">גודאורי<br><span dir="ltr" style="font-weight:300">2026/27</span></div>'
          f'<div style="display:flex;flex-direction:column;gap:14px;margin-top:auto">{li("4", "מסלולים כחולים חדשים")}{li("3", "רכבלים חדשים באזור הסנופארק")}{li("12.5", "ק״מ של שלג מלאכותי")}{li("20.12", "פתיחת העונה")}</div>'
          f'<div style="display:flex;align-items:center;justify-content:space-between;border-top:1px solid rgba(234,241,248,.25);padding-top:16px">'
          f'<span style="font:700 20px {F}">Gudi · הכל על ההר, באפליקציה</span><span dir="ltr" style="font:400 14px {F};color:{t["ink2"]}">gudauri-ski-trip.vercel.app/app</span></div></div></div>')
    B('WN13.dc.html', 'כרטיס לשיתוף (WN13)', sc, 540, 675)

    # ---- WN14: retired lift (not shown until Pini says)
    m = 'day'; t = TOK[m]
    S.WIN['khada'] = ([(LIFT['Khada']['g'][0][0] + LIFT['Khada']['g'][-1][0]) / 2, (LIFT['Khada']['g'][0][1] + LIFT['Khada']['g'][-1][1]) / 2], .30); S.OY['khada'] = 320
    kp = [P(g) for g in LIFT['Khada']['g']]; kd = S.pth('snowp', kp); (x0, y0), (x1, y1) = px('snowp', kp[0]), px('snowp', kp[-1])
    i = mtn('snowp', m) + svg(f'<path d="{kd}" stroke="{t["case"]}" stroke-width="7" stroke-linecap="round"/><path d="{kd}" stroke="{t["ink2"]}" stroke-width="2.4" stroke-dasharray="2 7" stroke-linecap="round"/>'
                               f'<circle cx="{x0}" cy="{y0}" r="6" fill="{t["case"]}" stroke="{t["ink2"]}" stroke-width="2"/><circle cx="{x1}" cy="{y1}" r="6" fill="{t["case"]}" stroke="{t["ink2"]}" stroke-width="2"/>')
    i += S.glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    i += S.sheet(m, 612, f'<div style="display:flex;align-items:flex-start;gap:10px"><span style="flex:1;display:flex;flex-direction:column;gap:6px"><span style="display:flex;align-items:center;gap:10px"><span style="font:700 26px {F};color:{t["ink2"]}">Khada</span>'
                         f'{badge(m, "פורק", "m", "retired")}</span><span style="font:400 15px {F};color:{t["ink2"]}">רכבל כיסאות · <bdi>1986</bdi> עד <bdi>2026</bdi></span></span>{xb(m)}</div>'
                         f'<span style="font:400 12.5px {F};color:{t["ink2"]}">לפי MTA · <bdi>18.9.2026</bdi></span>')
    i += note('רכבל שפורק: קו אפור מנוקד, תחנות ריקות, בלי צבע ובלי תנועה. לא מוצג עד שפיני מאשר שהרכבל באמת ירד (היום Khada ו-Snow Park נשארים כמו שהם).', 20, 380, 200)
    B('WN14.dc.html', 'רכבל שפורק · רק אחרי אישור (WN14)', S.phone(m, i))

    # ---- WN15 (Pini's addendum): everything new is marked on the map, at rest
    m = 'day'
    so = lambda g: px('south', P(g))
    T3a, T3b = px('south', t1[0]), px('south', t1[-1])
    ngl = LIFT['New Goodaura']['g']; NG_S = so(ngl[0] if ngl[0][0] > ngl[-1][0] else ngl[-1])
    spl = LIFT['Snow Park']['g']; SP_S = so(spl[0] if spl[0][0] < spl[-1][0] else spl[-1])
    kol = LIFT['Kobi']['g']; KO_S = so(kol[0] if kol[0][0] < kol[-1][0] else kol[-1])
    i = mtn('south', m, quiet=False) + zone(m, *SP_S) + ends(m, T3a, T3b, 'blue')
    for k in ['Goodaura 1', 'Goodaura 2', 'Kikilo 2', 'New Goodaura', 'Soliko 1']:
        sg_ = S.runs_of(k)[0][3][0]; i += dot(m, *px('south', sg_[len(sg_) // 2]), P_SNOW)
    pv = S.runs_of('Pirveli')[0][3][0]; i += dot(m, *px('south', pv[len(pv) // 2]), P_MOON)
    i += nflag(m, T3a[0], T3a[1], 'Tatra 3', 'blue', anchor='above') + nflag(m, SP_S[0], SP_S[1] - 4, 'אזור הסנופארק', n=3)
    i += nflag(m, NG_S[0], NG_S[1], 'New Goodaura 3', 'blue', anchor='above') + nflag(m, KO_S[0], max(KO_S[1], 152), 'צד Kobi', n=2)
    i += S.toppill(m, 'הרכבלים עולים ב-<bdi>20.12</bdi>') + bar(m)
    i += note('הכל מסומן על ההר, גם בלי לפתוח את הרשימה: Tatra 3 בשני הקצוות, New Goodaura 3 בתחנה שלו, אזור רך לסנופארק, ו-Kobi 2 ו-3 בדגל שמעביר לצד Kobi. פתית וירח קטנים על מסלולים עם שלג מלאכותי ותאורת לילה (מקרוב).', 14, 610, 250)
    kk = mtn('kobin', m, quiet=False) + nflag(m, KTOP[0], KTOP[1], n=2, anchor='above' if KTOP[1] < 150 else 'below') + S.compass(m, label='צד Kobi') + bar(m)
    kk += note('בצד Kobi: סיכה אחת עם מספר, בתחנה העליונה של הגונדולה. נגיעה פותחת את שני המסלולים (WN8).', 20, 560, 200)
    body, w, h = strip(m, [S.phone(m, i), S.phone(m, kk)], ['על ההר · הכל מסומן', 'צד Kobi'])
    B('WN15.dc.html', 'הכל מסומן על ההר (WN15)', body, w, h)

    # ---- WN16 (Pini's addendum): the MTA line, with and without, and what the link opens
    cw = base() + ends(m, TT, TB, 'blue', beacon=True) + nflag(m, TT[0], TT[1], 'Tatra 3', 'blue', anchor='above')
    c1 = cw + card(m, 'Tatra 3', 'מסלול כחול', facts_t3, top=500) + note('עם השורה: קטנה, בצבע המשני, בתחתית הכרטיס. לא על המפה ולא על הסיכות.', 20, 300, 170)
    c2 = cw + card(m, 'Tatra 3', 'מסלול כחול', facts_t3, top=500, attr=False) + note('בלי השורה, להשוואה.', 20, 300, 150)
    c3 = mtn('south', m) + dim(.34) + S.sheet(m, 118, listbody(m)) + note('ברשימה: פעם אחת, בתחתית.', 196, 60, 170)
    tq = TOK[m]
    ls = (f'<div style="display:flex;align-items:center;gap:10px"><span style="flex:1;display:flex;flex-direction:column;gap:2px"><span style="font:800 22px {F}">המפה הרשמית של MTA</span>'
          f'<span dir="ltr" style="font:400 14px {F};color:{tq["ink2"]};text-align:right">mta.ski</span></span>{xb(m)}</div>'
          f'<span style="font:400 15px/1.45 {F}">השמות, הצבעים, וההתחלה והסיום של המסלולים החדשים לקוחים ממנה.</span>'
          f'<div style="display:flex;gap:10px">{btn(m, "פתיחה בדפדפן", True, ico(P_EXT, 18, 2.2))}</div>')
    c4 = cw + card(m, 'Tatra 3', 'מסלול כחול', facts_t3, top=500) + dim(.3) + S.sheet(m, 610, ls) + note('נגיעה בשורה: גיליון שקט, לא אזהרה. כפתור אחד פותח את הדפדפן.', 20, 470, 180)
    body, w, h = strip(m, [S.phone(m, c1), S.phone(m, c2), S.phone(m, c3), S.phone(m, c4)], ['הכרטיס · עם השורה', 'הכרטיס · בלי', 'הרשימה · בתחתית', 'נגיעה בשורה'])
    B('WN16.dc.html', 'מבוסס על המפה של MTA: עם ובלי (WN16)', body, w, h)

    # ---- WN00: summary, options, questions
    li_ = lambda s: f'<li style="margin:0 0 8px">{s}</li>'
    boxs = lambda h2, inner, bg='#fff': f'<div style="flex:1;min-width:0;background:{bg};border-radius:18px;padding:22px 26px;box-sizing:border-box"><h2 style="margin:0 0 10px;font:800 22px {F}">{h2}</h2>{inner}</div>'
    what = '<ul style="margin:0;padding-inline-start:20px;font:400 16px/1.55 ' + F + '">' + ''.join(li_(s) for s in [
        '<b>הסימן "חדש"</b> הוא קורדרוי טרי בסגול שלנו, עם פס אור אחד בכניסה (WN1).',
        '<b>"חדש העונה"</b>: רשימה אחת של 9 דברים (4 מסלולים, 3 רכבלים, לילה ושלג מלאכותי). נכנסים מההר, מהתפריט ומהגיליון שלפני העונה (WN2 עד WN5).',
        '<b>שום קו לא מצויר בלי מקור.</b> מסלול חדש מוצג בקצוות שלו ובמשואה; כשאין קצוות, בסיכה ליד הרכבל הנכון (WN6 עד WN9).',
        '<b>כשמגיע קו אמיתי</b> הוא מצייר את עצמו פעם אחת, והכרטיס אומר "הקו על המפה" (WN11).',
        '<b>פתוח או סגור</b> רק לפי העדכון החי. לפני 20.12 הכל סגור, והסימן עומד לבד (WN5, WN12).',
        '<b>כרטיס לשיתוף</b> לקבוצות ווטסאפ, תמונה בלבד (WN13). <b>רכבלים שפורקו</b> מעוצבים, ולא מוצגים עד אישור (WN14).']) + '</ul>'
    qs = '<ol style="margin:0;padding-inline-start:22px;font:400 16px/1.55 ' + F + '">' + ''.join(li_(s) for s in [
        '<b>מסלול חדש בלי קו:</b> קצוות (א), משואה (ב) או אחים (ג)? <b>המלצה: ב.</b> סימן קטן על ההר תמיד, והמשואה כשבוחרים את המסלול.',
        '<b>איפה החדשים מופיעים:</b> רק ברשימה "חדש העונה", או גם במדף המסלולים וברשימת הרכבלים, עם כרטיס חד-פעמי על ההר? <b>המלצה: בכל מקום, והכרטיס פעם אחת.</b>',
        '<b>כרטיס השיתוף:</b> הנוסח והמספרים שב-WN13 מאושרים? <b>המלצה: כן,</b> בלי שמות מסלולים, כדי שלא יתיישן כשמשהו משתנה.']) + '</ol>'
    body = (f'<div dir="rtl" style="width:1500px;box-sizing:border-box;padding:48px 56px;background:#F6F7F9;color:#10161D;font-family:{F};display:flex;flex-direction:column;gap:26px">'
            f'<div style="display:flex;align-items:center;gap:20px">{badge("day", "חדש העונה", "l", glint=62)}<div><div style="font:700 15px {F};color:#6B3FD4">WN00 · 13.12.2026 · עיצוב בלבד, שום דבר לא נבנה</div>'
            f'<h1 style="margin:4px 0 0;font:800 42px/1.1 {F}">כל מה שחדש בגודאורי, עם סימן משלו</h1></div></div>'
            f'<div style="display:flex;gap:22px">{boxs("מה מוצע", what)}{boxs("שלוש שאלות לפיני", qs, "#EFE9FF")}</div>'
            f'<div style="background:#fff;border-radius:18px;padding:18px 26px;font:400 15px/1.6 {F}"><b>מה אמיתי בלוחות:</b> השמות, הצבעים, האורכים וההתחלה והסיום מ-MTA (18.9 ו-9.12.2026 ורשימת המסלולים שלה). '
            f'הקצוות של Tatra 3 הם הקצוות של Tatra 1 ו-2 שלנו. סיכות יושבות על תחנות רכבל אמיתיות שלנו. "פתוח" בלוחות WN5 ו-WN12 הוא דוגמה למצב שאחרי הפתיחה. '
            f'הלוחות במבט מלמעלה על התבליט של האתר; באפליקציה אותם כללים על הדגם החי ועל התמונה.</div></div>')
    B('WN00.dc.html', 'חדש העונה: סיכום ושאלות (WN00)', body, 1500, 690)
    return sizes


def write_canvas(sizes):
    cj = os.path.join(S.OUT, 'canvas.json'); j = json.load(open(cj, encoding='utf8'))
    if not any(p['id'] == PAGE for p in j['pages']): j['pages'].append(dict(id=PAGE, name=PAGE_NAME))
    rows = [['WN00.dc.html'], ['WN1.dc.html'], ['WN2.dc.html', 'WN3.dc.html'], ['WN4.dc.html', 'WN5.dc.html', 'WN7.dc.html', 'WN8.dc.html', 'WN9.dc.html', 'WN12.dc.html', 'WN14.dc.html', 'WN13.dc.html'],
            ['WN6.dc.html', 'WN11.dc.html'], ['WN10.dc.html'], ['WN15.dc.html', 'WN16.dc.html']]
    y = 0
    for r in rows:
        x = 0
        for fn in r:
            title, w, h = sizes[fn]; j['boards'][fn] = dict(x=x, y=y, w=w, h=h, title=title, page=PAGE)
            if fn not in j['order']: j['order'].append(fn)
            x += w + 80
        y += max(sizes[fn][2] for fn in r) + 200
    j['notes']['t' + PAGE] = dict(kind='title1', maxW=2800, page=PAGE, x=0, y=-300, text='חדש העונה: הסימן, הרשימה, וההר בלי קו מומצא')
    j['launch'] = dict(view='canvas', page=PAGE)
    open(cj, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


if __name__ == '__main__':
    if sys.argv[1] == 'reliefs': reliefs()
    else: write_canvas(boards())
