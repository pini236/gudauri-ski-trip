#!/usr/bin/env python3
"""Boards for the 13.12.2026 brief "services on the map" (docs/handoff/2026-12-13-services-layer-design/BRIEF.md).
Canvas page `svc`, boards SC00-SC9 in design/redesign/canvas2/project/. Design only, nothing is built.

Usage:
  python3 design/redesign/tools/sc_boards.py reliefs   # writes design/redesign/assets/sc/*.jpg (top view hillshade)
  python3 design/redesign/tools/sc_boards.py boards     # writes the boards; assets/sc/urls.json maps a relief to its canvas url
  GUDI_PREVIEW=1 ... boards                             # local file:// pictures instead of canvas urls (screenshots only)

Positions: OpenStreetMap only (design/redesign/assets/sc/osm-services.json, from the OSM API map call of 13.12.2026,
(c) OpenStreetMap contributors, ODbL). MTA's map is never used for a position (accuracy rule 2). Built on sf_boards.py."""
import os, sys, json, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sf_boards as S
from sf_boards import W, H, TOK, ICO, P, px, glassbtn, note, note_en, sheet, board, img, mapsvg, buildings_svg

ASSETS = os.path.join(S.ROOT, 'design/redesign/assets/sc')
PAGE, PAGE_NAME = 'svc', 'מקומות שימושיים ומצלמות חיות (13.12)'
S.WIN['scall'] = ([42.4668, 44.4862], .26); S.OY['scall'] = 300
S.WIN['gtop'] = ([42.4915, 44.4965], .29); S.OY['gtop'] = 330
S.WIN['cams'] = ([42.4840, 44.4975], .12); S.OY['cams'] = 330
S.WIN['camsfit'] = ([42.4850, 44.4975], .085); S.OY['camsfit'] = 270
# MTA's four live cameras (mta.ski/en/resorts/gudauri-kobi#webcams, 13.12.2026: all offline). MTA gives no position, so each
# mark sits NEAR a real place of ours and the words never claim more than "near": (name, anchor [lat, lon], he, en).
# Anchors: Soliko at the Soliko bottom station (its top is Vitamin's), Vitamin at Vitamin Cafe (OSM n4685037390, certainty A),
# Goodaura and Kudebi at their top stations. The ends are a placement choice, checked against the first live picture.
CAMS = [('Soliko', [42.470979, 44.487538], 'ליד הרכבל <bdi>Soliko</bdi>', 'Near the Soliko lift'),
        ('Vitamin Gudauri', [42.49028, 44.498764], 'ליד <bdi>Vitamin Cafe</bdi>', 'Near Vitamin Cafe'),
        ('Goodaura', [42.492531, 44.494212], 'ליד הרכבל <bdi>Goodaura</bdi>', 'Near the Goodaura lift'),
        ('MTA Kudebi', [42.497037, 44.507485], 'ליד הרכבל <bdi>Kudebi</bdi>', 'Near the Kudebi lift')]
LIVE = {'day': '#D7322B', 'night': '#FF5A4F'}
SV = json.load(open(os.path.join(ASSETS, 'osm-services.json')))['items']
STN = {s['id']: s for s in json.load(open(os.path.join(S.ROOT, 'site/data/places.json')))['stations']}
F = "Heebo,system-ui,sans-serif"
RED = {'day': '#C4261D', 'night': '#FF6B61'}
ONRED = {'day': '#FFFFFF', 'night': '#2A0603'}
OK = {'day': '#198549', 'night': '#46D08A'}


def reliefs():
    S.ASSETS = ASSETS; S.reliefs(['scall', 'gtop', 'cams', 'camsfit'])


# ---------------------------------------------------------------- kinds and chips
def g(d, w=2):
    return f'<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{d}</svg>'

def gtxt(t, size=11):
    return (f'<svg width="18" height="16" viewBox="0 0 24 20" aria-hidden="true"><text x="12" y="15" text-anchor="middle" '
            f'font-family="Heebo,system-ui,sans-serif" font-weight="800" font-size="{size}" fill="currentColor">{t}</text></svg>')

GL = {
    'wc': gtxt('WC', 11.5),
    'atm': g('<rect x="2.5" y="6" width="19" height="12" rx="2"/><circle cx="12" cy="12" r="2.6"/><path d="M6 9.5v5M18 9.5v5"/>'),
    'parking': gtxt('P', 17),
    'fuel': g('<path d="M5 21V5a2 2 0 012-2h6a2 2 0 012 2v16M4 21h12M7 9h6"/><path d="M15 11h2a2 2 0 012 2v4a1.5 1.5 0 003 0V9l-3-3"/>'),
    'rental': g('<path d="M5 20L16 3M9 21L20 4M3.5 18.5l3 2M7.5 19.5l3 2"/>'),
    'tickets': g('<path d="M3 8a2 2 0 002-2h14a2 2 0 002 2v2a2 2 0 000 4v2a2 2 0 00-2 2H5a2 2 0 00-2-2v-2a2 2 0 000-4z"/><path d="M14 6v12" stroke-dasharray="2 2.4"/>'),
    'kids': g('<circle cx="12" cy="5" r="2.4"/><path d="M12 8v7M7 11l5-2 5 2M9 21l3-6 3 6"/>'),
    'view': g('<circle cx="7" cy="15" r="4"/><circle cx="17" cy="15" r="4"/><path d="M11 15h2M5 11l2-6h3l1 6M19 11l-2-6h-3l-1 6"/>'),
    'rescue': g('<path d="M12 4v16M4 12h16"/>', 4),
    'pharmacy': g('<rect x="3" y="8.5" width="18" height="7" rx="3.5" transform="rotate(-40 12 12)"/><path d="M9.3 9.3l5.4 5.4" transform="rotate(5 12 12)"/>'),
    'police': g('<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/>'),
    'phone': g('<path d="M5 4h4l2 5-2.5 1.5a11 11 0 005 5L15 13l5 2v4a2 2 0 01-2 2A16 16 0 013 6a2 2 0 012-2z"/>', 2.2),
    'cam': g('<rect x="2.5" y="6.5" width="13" height="11" rx="2"/><path d="M15.5 10.5l6-3.5v10l-6-3.5"/>'),
    'ext': g('<path d="M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 01-1 1H5a1 1 0 01-1-1V7a1 1 0 011-1h5"/>', 2.2),
    'ppl': g('<circle cx="9" cy="8" r="3"/><circle cx="17" cy="9" r="2.4"/><path d="M3 20c0-3.5 2.7-6 6-6s6 2.5 6 6M15 14.5c3 0 6 2 6 5"/>'),
    'cal': g('<rect x="3" y="5" width="18" height="16" rx="2"/><path d="M3 10h18M8 3v4M16 3v4"/>'),
    'grid': g('<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>'),
    'layers': g('<path d="M12 3l9 5-9 5-9-5z"/><path d="M3 13l9 5 9-5"/>'),
}
HELP = {'rescue', 'pharmacy', 'police'}
NAME = {  # the kind as a title, when OSM gives no name (he, en)
    'wc': ('שירותים', 'Toilets'), 'atm': ('כספומט', 'ATM'), 'parking': ('חניה', 'Parking'), 'fuel': ('תחנת דלק', 'Fuel'),
    'rental': ('השכרת ציוד', 'Ski rental'), 'tickets': ('קופת כרטיסים', 'Ticket office'), 'kids': ('גן משחקים', 'Playground'),
    'view': ('תצפית', 'Viewpoint'), 'rescue': ('עמדת הצלה', 'Rescue post'), 'pharmacy': ('בית מרקחת', 'Pharmacy'), 'police': ('משטרה', 'Police'),
}
# chips: (id, he, en, kinds). "עזרה" sits right after "הכל" so it is visible without a scroll.
CHIPS = [('all', 'הכל', 'All', None), ('help', 'עזרה', 'Help', HELP), ('wc', 'שירותים', 'Toilets', {'wc'}), ('atm', 'כספומט', 'ATM', {'atm'}),
         ('parking', 'חניה', 'Parking', {'parking', 'fuel'}), ('rental', 'השכרה', 'Rental', {'rental'}), ('tickets', 'קופות', 'Tickets', {'tickets'}),
         ('kids', 'לילדים', 'Kids', {'kids'}), ('view', 'תצפיות', 'Views', {'view'})]
CK = {c[0]: c for c in CHIPS}

def count(cid):
    ks = CK[cid][3]; return len(SV) if ks is None else sum(1 for s in SV if s['kind'] in ks)

def near_line(s, L='he'):
    """where a place is, for a place with no name: the nearest station of ours (site/data/places.json)."""
    st = STN[s['near']]; m = s['nearM']
    end = next(((e['lift'], e['end']) for e in st['ends'] if e['lift']), None)
    if m > 600 or not end:
        return ('בכפר' if s['vil'] else 'על ההר') if L == 'he' else ('In the village' if s['vil'] else 'On the mountain')
    lift, e = end
    if L == 'he': return f'ליד התחנה {"העליונה" if e == "top" else "התחתונה"} של <bdi>{lift}</bdi>'
    return f'Near the {e} station of {lift}'

def dist(a, b):
    kx = 111320 * math.cos(math.radians(42.48)); return math.hypot((a[0] - b[0]) * 111320, (a[1] - b[1]) * kx)

def dtxt(m, L='he'):
    if m < 1000: return f'{int(round(m, -1))} {"מ׳" if L == "he" else "m"}'
    return f'{m / 1000:.1f} {"ק״מ" if L == "he" else "km"}'


# ---------------------------------------------------------------- parts
def spin(mode, kind, x, y, n=1, name=None, sel=False, L='he'):
    """a service pin: 30 round, ink with a white ring; help kinds red. n > 1: same-kind stack with a count."""
    t = TOK[mode]; r = 19 if sel else 15
    hl = kind in HELP
    bg = RED[mode] if hl else t['lift']; fg = ONRED[mode] if hl else t['case']
    ring = f'box-shadow:0 0 0 2px {t["case"]},0 0 0 9px {t["halo"]},0 3px 8px rgba(8,18,36,.3)' if sel else f'box-shadow:0 0 0 2px {t["case"]},0 2px 6px rgba(8,18,36,.3)'
    badge = (f'<span style="position:absolute;top:-7px;inset-inline-end:-9px;min-width:20px;height:20px;padding:0 5px;box-sizing:border-box;border-radius:10px;'
             f'background:{t["case"]};color:{t["ink"]};font:800 12px {F};display:flex;align-items:center;justify-content:center;box-shadow:0 0 0 1.5px {bg}">{n}</span>') if n > 1 else ''
    lab = (f'<span style="position:absolute;top:{2 * r + 3}px;left:50%;transform:translateX(-50%);white-space:nowrap;font:700 {14 if sel else 12.5}px {F};'
           f'color:{t["ink"]};text-shadow:0 0 3px {t["bg"]},0 0 3px {t["bg"]},0 0 6px {t["bg"]}"><bdi>{name}</bdi></span>') if name else ''
    return (f'<div style="position:absolute;left:{x - r}px;top:{y - r}px;width:{2 * r}px;height:{2 * r}px">'
            f'<span style="position:absolute;inset:0;border-radius:50%;background:{bg};color:{fg};display:flex;align-items:center;justify-content:center;{ring}">{GL[kind]}</span>{badge}{lab}</div>')

def qdot(mode, x, y):
    t = TOK[mode]
    return (f'<span style="position:absolute;left:{x - 5}px;top:{y - 5}px;width:10px;height:10px;border-radius:50%;background:{t["lift"]};opacity:.42;'
            f'box-shadow:0 0 0 1.5px {t["case"]}"></span>')

def me(mode, x, y):
    return (f'<span style="position:absolute;left:{x - 9}px;top:{y - 9}px;width:18px;height:18px;border-radius:50%;background:#2F7DF6;'
            f'box-shadow:0 0 0 3px #fff,0 0 0 12px rgba(47,125,246,.22)"></span>')

def schip(mode, cid, on=False, L='he', n=True):
    t = TOK[mode]; c = CK[cid]; lab = c[1] if L == 'he' else c[2]
    hl = cid == 'help'
    if on:
        st = f'background:{RED[mode] if hl else t["acc"]};color:{ONRED[mode] if hl else t["onacc"]};border:0'
    else:
        st = f'background:transparent;color:{RED[mode] if hl else t["ink"]};border:1.5px solid {RED[mode] if hl else t["line"]}'
    ic = f'<span style="display:flex">{GL["rescue"]}</span>' if hl else ''
    num = f' · {count(cid)}' if n and cid != 'help' else ''
    return (f'<button style="height:44px;padding:0 14px;border-radius:22px;{st};font:600 15px {F};white-space:nowrap;flex:none;'
            f'display:inline-flex;align-items:center;gap:6px">{ic}{lab}{num}</button>')

def chiprow(mode, on, L='he'):
    """one row of chips that scrolls sideways inside the sheet (the page itself never does); the last chip is cut at the edge."""
    t = TOK[mode]; fade = 'left' if L == 'he' else 'right'
    return (f'<div style="position:relative;margin:0 -20px;overflow:hidden"><div style="display:flex;gap:8px;padding:0 20px;width:max-content">'
            + ''.join(schip(mode, c[0], c[0] == on, L) for c in CHIPS) +
            f'</div><i style="position:absolute;top:0;bottom:0;{fade}:0;width:36px;background:linear-gradient(to {"right" if fade == "left" else "left"},{t["glass"].replace(".90", "1").replace(".88", "1")},transparent)"></i></div>')

def srow(mode, kind, title, sub, d, near=False, L='he'):
    t = TOK[mode]; hl = kind in HELP
    bg = RED[mode] if hl else t['lift']; fg = ONRED[mode] if hl else t['case']
    tag = (f'<span style="font:700 12px {F};color:{t["acc"]};letter-spacing:.02em">{"הכי קרוב אליך" if L == "he" else "Nearest to you"}</span>') if near else ''
    return (f'<div style="display:flex;align-items:center;gap:12px;min-height:60px;border-top:1px solid {t["line"]}">'
            f'<span style="width:36px;height:36px;border-radius:18px;background:{bg};color:{fg};display:flex;align-items:center;justify-content:center;flex:none">{GL[kind]}</span>'
            f'<div style="flex:1;min-width:0;display:flex;flex-direction:column">{tag}<span style="font-size:17px;font-weight:600"><bdi>{title}</bdi></span>'
            f'<span style="font-size:13.5px;color:{t["ink2"]}">{sub}</span></div><span style="font-size:14px;color:{t["ink2"]};direction:ltr;white-space:nowrap">{d}</span></div>')

def osm(mode, y, L='he'):
    """the one attribution line, bottom start corner of the map, above the sheet; services screen only."""
    t = TOK[mode]
    return (f'<span style="position:absolute;inset-inline-start:12px;top:{y}px;height:22px;padding:0 8px;border-radius:11px;background:{t["glass"]};'
            f'color:{t["ink2"]};font:500 11.5px {F};display:flex;align-items:center;direction:ltr">© OpenStreetMap</span>')

def head(mode, L='he'):
    return f'<span style="font-size:22px;font-weight:700">{"מקומות שימושיים" if L == "he" else "Useful places"}</span>'

def topbtns(mode, L='he'):
    return (glassbtn(mode, ICO['back'] if L == 'he' else ICO['backltr'], 16, 52, 'חזרה' if L == 'he' else 'Back')
            + glassbtn(mode, ICO['compass'], 16, 52, 'צפון למעלה' if L == 'he' else 'North up', 'end'))

def call112(mode, L='he'):
    """the emergency row: red outline, full width, 52 high; tel:112. Shown at the head of the help chip only."""
    t = TOK[mode]
    txt = ('חירום · 112', 'חיוג') if L == 'he' else ('Emergency · 112', 'Call')
    return (f'<a href="tel:112" style="display:flex;align-items:center;gap:12px;height:56px;padding:0 8px 0 14px;border-radius:16px;'
            f'border:2px solid {RED[mode]};color:{t["ink"]};text-decoration:none;box-sizing:border-box">'
            f'<span style="width:36px;height:36px;border-radius:18px;background:{RED[mode]};color:{ONRED[mode]};display:flex;align-items:center;justify-content:center">{GL["phone"]}</span>'
            f'<span style="flex:1;font:700 18px {F}"><bdi>{txt[0]}</bdi></span>'
            f'<span style="height:40px;padding:0 18px;border-radius:20px;background:{RED[mode]};color:{ONRED[mode]};font:700 16px {F};display:flex;align-items:center">{txt[1]}</span></a>')


# ---------------------------------------------------------------- pin layout on a window
def spot(mode, x, y, kinds, n):
    """"All" only: three or more places of any kind within 46 px of the seed become one glass pill: up to three kind glyphs
    (help first, then the most common) and "+n" for the rest. Tap: the camera fits them (like a cluster)."""
    t = TOK[mode]
    ic = ''.join(f'<span style="width:24px;height:24px;border-radius:12px;background:{RED[mode] if k in HELP else t["lift"]};color:{ONRED[mode] if k in HELP else t["case"]};'
                 f'display:flex;align-items:center;justify-content:center;transform:scale(.9)">{GL[k]}</span>' for k in kinds[:3])
    more = n - 3 if n > 3 else 0
    w = 10 + 26 * min(3, len(kinds)) + (30 if more else 0)
    return (f'<div dir="ltr" style="position:absolute;left:{x - w / 2}px;top:{y - 17}px;height:34px;padding:0 5px;box-sizing:border-box;border-radius:17px;background:{t["glass"]};'
            f'display:flex;align-items:center;gap:2px;box-shadow:0 0 0 2px {t["case"]},0 3px 10px rgba(8,18,36,.28)">{ic}'
            + (f'<span style="font:800 13px {F};color:{t["ink"]};padding:0 4px">+{more}</span>' if more else '') + '</div>')


def place_pins(win, mode, focus, centre, L='he', names=True, skip=(), floor=600, top=100):
    """focus = set of kinds in focus (None = all). Quiet dots for the rest.
    "All": glyphs only, no names; pins whose drawn boxes would touch merge (a stacked pin for one kind, a spot pill for mixed).
    A kind chip: same-kind places within 30 px of the seed -> one pin with a count (any zoom).
    A named single pin gets its name when its 78 x 30 box is free. floor: the sheet top minus 10 (nothing under the sheet)."""
    o = []; pts = []
    for s in SV:
        if s['osm'] in skip: continue
        x, y = px(win, P(s['ll']))
        if not (8 < x < W - 8 and top < y < floor): continue
        if focus is not None and s['kind'] not in focus: o.append(qdot(mode, x, y)); continue
        pts.append((x, y, s))
    pts.sort(key=lambda p: (p[2]['kind'] not in HELP, math.hypot(p[0] - centre[0], p[1] - centre[1]), p[2]['osm']))
    if focus is None:
        # "All": every place starts as its own group; any two groups whose drawn boxes touch (4 px margin) merge,
        # until none touch. One place = a pin (30 x 30); a group of one kind = a stacked pin; mixed = a spot pill.
        groups = [[p] for p in pts]
        def box(gp):
            cx = sum(p[0] for p in gp) / len(gp); cy = sum(p[1] for p in gp) / len(gp)
            ks = {p[2]['kind'] for p in gp}
            w = 30 if len(ks) == 1 else 10 + 26 * min(3, len(ks)) + (30 if len(gp) > 3 else 0)
            return cx - w / 2 - 4, cy - 19, cx + w / 2 + 4, cy + 19
        changed = True
        while changed:
            changed = False
            for i in range(len(groups)):
                for j in range(i + 1, len(groups)):
                    A, Bx = box(groups[i]), box(groups[j])
                    if A[0] < Bx[2] and Bx[0] < A[2] and A[1] < Bx[3] and Bx[1] < A[3]:
                        groups[i] += groups.pop(j); changed = True; break
                if changed: break
        placed = []
        for gp in groups:
            cx = sum(p[0] for p in gp) / len(gp); cy = sum(p[1] for p in gp) / len(gp)
            cnt = {}
            for p in gp: cnt[p[2]['kind']] = cnt.get(p[2]['kind'], 0) + 1
            if len(cnt) == 1: placed.append(spin(mode, gp[0][2]['kind'], cx, cy, len(gp), L=L))
            else: placed.append(spot(mode, cx, cy, sorted(cnt, key=lambda k: (k not in HELP, -cnt[k], k)), len(gp)))
        return ''.join(o) + ''.join(placed)
    left = list(pts); placed = []; boxes = []
    while left:
        x, y, s = left.pop(0)
        grp = [p for p in left if p[2]['kind'] == s['kind'] and math.hypot(p[0] - x, p[1] - y) < 30]
        for p in grp: left.remove(p)
        n = 1 + len(grp); nm = None
        if names and n == 1 and s['name'] and all(abs(x - a) >= 78 or abs(y - b) >= 30 for a, b in boxes):
            nm = s['name']; boxes.append((x, y))
        placed.append(spin(mode, s['kind'], x, y, n, nm, L=L))
    return ''.join(o) + ''.join(placed)


def relief(U, win, mode): return img(U[f'{win}-{mode}.jpg'])


# ---------------------------------------------------------------- the menu (the entry)
def menu_board(U, mode='day'):
    t = TOK[mode]
    def tile(icon, title, line, wide=False, hi=False, end=''):
        ring = f'box-shadow:0 0 0 3px {t["acc"]},0 6px 16px rgba(8,18,36,.12)' if hi else 'box-shadow:0 2px 8px rgba(8,18,36,.08)'
        return (f'<button style="{"grid-column:1 / span 2;" if wide else ""}min-height:{64 if wide else 92}px;border:0;border-radius:18px;background:{t["case"] if mode == "day" else "#16223A"};'
                f'color:{t["ink"]};text-align:start;padding:12px 14px;display:flex;{"flex-direction:row;align-items:center;gap:12px" if wide else "flex-direction:column;gap:6px"};{ring}">'
                f'<span style="width:32px;height:32px;border-radius:16px;background:{t["acc"]};color:{t["onacc"]};display:flex;align-items:center;justify-content:center;flex:none">{icon}</span>'
                f'<span style="flex:1;display:flex;flex-direction:column;gap:2px;min-width:0"><span style="font:700 16px {F}">{title}</span>'
                f'<span style="font:400 13px {F};color:{t["ink2"]}">{line}</span></span>{end}</button>')
    kinds = ''.join(f'<span style="width:26px;height:26px;border-radius:13px;background:{RED[mode] if k in HELP else t["lift"]};color:{ONRED[mode] if k in HELP else t["case"]};'
                    f'display:flex;align-items:center;justify-content:center;margin-inline-start:-6px;box-shadow:0 0 0 2px {t["case"]};transform:scale(.92)">{GL[k]}</span>'
                    for k in ('wc', 'atm', 'parking', 'rescue'))
    tiles = (tile(ICO['gondola'], 'כרטיס סקי', 'כרטיס יום · 120 ₾') + tile(GL['ppl'], 'הקבוצה שלי', 'נפגשים 13:00 · <bdi>Goodaura</bdi>')
             + tile(ICO['fork'], 'אוכל ושתייה', '26 מקומות, בכפר ועל ההר') + tile(GL['grid'], 'משחקים', '7 משחקים · גם בלי קליטה')
             + tile(GL['cal'], 'הימים שלי', '3 ימים · 41 ק״מ') + tile(ICO['chair'], 'רכבלים ומזג אוויר', '11 מתוך 14 פתוחים · <bdi>−7°</bdi>')
             + tile(GL['cam'], 'מצלמות חיות', '4 מצלמות · כרגע לא משדרות', hi=True)
             + tile(GL['wc'], 'מקומות שימושיים', 'הכי קרוב: שירותים · 140 מ׳', hi=True))
    trip = (f'<div style="height:84px;border-radius:20px;background:{t["case"] if mode == "day" else "#16223A"};display:flex;align-items:center;justify-content:space-between;padding:0 18px;'
            f'box-shadow:0 2px 8px rgba(8,18,36,.08)"><span style="display:flex;flex-direction:column;gap:2px"><span style="font:700 12.5px {F};color:{t["ink2"]}">הטיול שלי</span>'
            f'<span style="font:700 22px {F};direction:ltr">TLV → TBS</span></span><span style="font:900 30px {F};color:{t["acc"]}">28</span></div>')
    body = (f'{trip}<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px">{tiles}</div>'
            f'<div style="display:flex;justify-content:space-around;color:{t["ink2"]};font:600 14px {F};padding:4px 0 0">'
            f'<span>חשבון</span><span>הגדרות</span><span>עברית</span></div>')
    i = relief(U, 'south', mode) + mapsvg('south', mode) + f'<div style="position:absolute;inset:0;background:rgba(40,62,110,.22)"></div>'
    i += sheet(mode, 150, body)
    i += note('שני אריחים חדשים בשורה האחרונה: "מצלמות חיות" (פותח את המצלמות על ההר) ו"מקומות שימושיים" (השורה החיה: הכי קרוב אליך; בלי מיקום: "שירותים, כספומט, חניה ועזרה").', 196, 60, 180)
    return S.phone(mode, i)



# ---------------------------------------------------------------- live cameras (first-class, Pini 13.12.2026)
def cmark(mode, x, y, state='off', sel=False, name=None):
    """a camera mark on the home mountain: 32 glass disc, ink camera glyph, accent ring; a small state dot at the top end
    (off: grey; live: red with a soft pulse ring; unknown: none). Always beside its anchor (+16 px), never on it: "near"."""
    t = TOK[mode]; r = 20 if sel else 16
    dot = {'off': f'<i style="position:absolute;top:-2px;inset-inline-end:-2px;width:11px;height:11px;border-radius:6px;background:{t["ink2"]};box-shadow:0 0 0 2px {t["case"]}"></i>',
           'live': f'<i style="position:absolute;top:-3px;inset-inline-end:-3px;width:12px;height:12px;border-radius:6px;background:{LIVE[mode]};box-shadow:0 0 0 2px {t["case"]},0 0 0 7px rgba(215,50,43,.25)"></i>',
           None: ''}[state]
    ring = f'box-shadow:0 0 0 2px {t["acc"]},0 0 0 9px {t["halo"]},0 3px 8px rgba(8,18,36,.3)' if sel else f'box-shadow:0 0 0 2px {t["acc"]},0 3px 8px rgba(8,18,36,.28)'
    lab = (f'<span style="position:absolute;top:{2 * r + 4}px;left:50%;transform:translateX(-50%);white-space:nowrap;font:700 13px {F};color:{t["ink"]};'
           f'text-shadow:0 0 3px {t["bg"]},0 0 3px {t["bg"]},0 0 6px {t["bg"]}"><bdi>{name}</bdi></span>') if name else ''
    return (f'<div style="position:absolute;left:{x - r}px;top:{y - r}px;width:{2 * r}px;height:{2 * r}px">'
            f'<span style="position:absolute;inset:0;border-radius:50%;background:{t["glass"]};color:{t["ink"]};display:flex;align-items:center;justify-content:center;{ring}">{GL["cam"]}</span>{dot}{lab}</div>')

def cams_on_map(win, mode, states, sel=None):
    o = []
    for i, (nm, ll, he, en) in enumerate(CAMS):
        x, y = px(win, P(ll)); x += 16; y -= 14
        o.append(cmark(mode, x, y, states[i], sel == i, nm if sel == i else None))
    return ''.join(o)

def cstate(mode, state, L='he'):
    t = TOK[mode]
    txt = {'off': ('כרגע לא משדרת', 'Not live right now'), 'live': ('משדרת עכשיו', 'Live now'), None: ('באתר של MTA', "On MTA's site")}[state][0 if L == 'he' else 1]
    c = {'off': t['ink2'], 'live': LIVE[mode], None: t['ink2']}[state]
    dot = '' if state is None else f'<i style="width:9px;height:9px;border-radius:5px;background:{c}"></i>'
    return f'<span style="display:inline-flex;align-items:center;gap:6px;font:600 14px {F};color:{t["ink2"]};white-space:nowrap">{dot}{txt}</span>'

def camrow(mode, i, state):
    t = TOK[mode]; nm, ll, he, en = CAMS[i]
    return (f'<button style="display:flex;align-items:center;gap:12px;min-height:56px;width:100%;border:0;border-top:1px solid {t["line"]};background:none;padding:4px 0;text-align:start;color:{t["ink"]}">'
            f'<span style="width:36px;height:36px;border-radius:18px;background:{t["glass"]};box-shadow:0 0 0 1.5px {t["acc"]};color:{t["ink"]};display:flex;align-items:center;justify-content:center;flex:none">{GL["cam"]}</span>'
            f'<span style="flex:1;min-width:0;display:flex;flex-direction:column"><span style="font:600 17px {F}"><bdi>{nm}</bdi></span>'
            f'<span style="font:400 13.5px {F};color:{t["ink2"]}">{he}</span></span>{cstate(mode, state)}</button>')

def watch(mode, L='he'):
    t = TOK[mode]
    return (f'<a href="https://mta.ski/en/resorts/gudauri-kobi#webcams" style="height:48px;padding:0 20px;border-radius:24px;background:{t["acc"]};color:{t["onacc"]};'
            f'font:700 16px {F};display:inline-flex;align-items:center;gap:8px;text-decoration:none;align-self:flex-start">{"צפייה באתר MTA" if L == "he" else "Watch on MTA"}{GL["ext"]}</a>')

def home(U, win, mode, top='רכבלים נפתחים ב-<bdi>20.12</bdi>'):
    import wn_boards as Wn
    return (relief(U, win, mode) + mapsvg(win, mode) + S.toppill(mode, top)
            + glassbtn(mode, ICO['compass'], 16, 52, 'צפון למעלה', 'end') + Wn.bar(mode))

# ---------------------------------------------------------------- boards
def boards():
    preview = os.environ.get('GUDI_PREVIEW')
    U = {}
    for d in ('sf', 'sc'):
        f = os.path.join(S.ROOT, 'design/redesign/assets', d, 'urls.json')
        if os.path.exists(f) and not preview: U.update(json.load(open(f)))
        for fn in os.listdir(os.path.join(S.ROOT, 'design/redesign/assets', d)):
            if fn.endswith('.jpg') and fn not in U: U[fn] = 'file://' + os.path.join(S.ROOT, 'design/redesign/assets', d, fn)
    S.OUT = os.path.join(S.ROOT, 'design/redesign/canvas2/project')
    B = lambda fn, title, body, w=W, h=H, lang='he': S.board(fn, title, body, w, h, lang)
    built = []

    # SC1: the entry, one wide tile in the menu
    B('SC1.dc.html', 'הכניסה: שני אריחים בתפריט (SC1)', menu_board(U)); built.append(('SC1.dc.html', 'הכניסה · שני אריחים בתפריט (SC1)'))

    # SC2: opened, chip "All", the village framed; same-kind stacks, no clusters (not far)
    m = 'day'; win = 'scall'
    me_ll = (42.4686, 44.4893); mx, my = px(win, P(me_ll))
    i = relief(U, win, m) + buildings_svg(win, m) + mapsvg(win, m, quiet=True)
    i += place_pins(win, m, None, (W / 2, 360), floor=596) + me(m, mx, my)
    i += topbtns(m) + osm(m, 574)
    near = sorted(SV, key=lambda s: dist(s['ll'], me_ll))
    rows = ''.join(srow(m, s['kind'], s['name'] or NAME[s['kind']][0], near_line(s), dtxt(dist(s['ll'], me_ll))) for s in near[:2])
    i += sheet(m, 606, head(m) + chiprow(m, 'all') + rows)
    i += note('"הכל": כל סוג בסמל שלו, בלי שמות. סיכות שהיו נוגעות זו בזו מתאחדות: מאותו סוג, סיכה עם מספר; מסוגים שונים, גלולה עם הסמלים ו"+" לשאר. נגיעה מקרבת.', 200, 290, 176)
    B('SC2.dc.html', 'המסך: הכל, הכפר (SC2)', S.phone(m, i)); built.append(('SC2.dc.html', 'המסך · הכל, הכפר (SC2)'))

    # SC3: chip "Toilets", after a pan up the mountain: toilets in focus, the rest quiet dots, nearest first
    win = 'vilmid'; me_ll = (42.4866, 44.4981); mx, my = px(win, P(me_ll))
    i = relief(U, win, m) + mapsvg(win, m, quiet=True)
    i += place_pins(win, m, {'wc'}, (mx, my), floor=550) + me(m, mx, my)
    i += topbtns(m) + osm(m, 530)
    wcs = sorted([s for s in SV if s['kind'] == 'wc'], key=lambda s: dist(s['ll'], me_ll))
    rows = srow(m, 'wc', NAME['wc'][0], near_line(wcs[0]), dtxt(dist(wcs[0]['ll'], me_ll)), near=True)
    rows += srow(m, 'wc', NAME['wc'][0], near_line(wcs[1]), dtxt(dist(wcs[1]['ll'], me_ll)))
    i += sheet(m, 560, head(m) + chiprow(m, 'wc') + rows)
    i += note('"שירותים": השירותים בפוקוס, כל השאר נקודות שקטות (בלי שם, ונגיעה בהן עדיין פותחת כרטיס). המפה חופשית כמו במפת האוכל. בראש הרשימה: הכי קרוב אליך.', 20, 108, 186)
    B('SC3.dc.html', 'שירותים, על ההר (SC3)', S.phone(m, i)); built.append(('SC3.dc.html', 'שירותים · על ההר (SC3)'))

    # SC4: chip "Help", night: rescue posts, pharmacies, police; the 112 row first; no decoration
    m = 'night'
    i = relief(U, win, m) + mapsvg(win, m, quiet=True)
    i += place_pins(win, m, HELP, (mx, my), floor=490) + me(m, mx, my)
    i += topbtns(m) + osm(m, 470)
    hs = sorted([s for s in SV if s['kind'] in HELP], key=lambda s: dist(s['ll'], me_ll))
    rows = srow(m, hs[0]['kind'], hs[0]['name'] or NAME[hs[0]['kind']][0], near_line(hs[0]), dtxt(dist(hs[0]['ll'], me_ll)), near=True)
    rows += srow(m, hs[1]['kind'], hs[1]['name'] or NAME[hs[1]['kind']][0], near_line(hs[1]), dtxt(dist(hs[1]['ll'], me_ll)))
    i += sheet(m, 500, head(m) + chiprow(m, 'help') + call112(m) + rows)
    i += note('"עזרה": עמדות הצלה, בתי מרקחת ומשטרה, באדום, בלי קישוט. בראש: חירום 112, נגיעה אחת לחיוג. הצ׳יפ שני בשורה, אחרי "הכל", תמיד גלוי בלי גלילה.', 20, 108, 172)
    B('SC4.dc.html', 'עזרה, בלילה (SC4)', S.phone(m, i)); built.append(('SC4.dc.html', 'עזרה · בלילה (SC4)'))

    # SC5: a place with no name, chosen: ATM near the Goodaura bottom, night
    win = 'scall'; me_ll = (42.4690, 44.4885); mx, my = px(win, P(me_ll))
    atm = min([s for s in SV if s['kind'] == 'atm'], key=lambda s: dist(s['ll'], (42.4705, 44.4925)))
    ax, ay = px(win, P(atm['ll']))
    i = relief(U, win, m) + buildings_svg(win, m) + mapsvg(win, m, quiet=True)
    i += '<div style="position:absolute;inset:0;opacity:.4">' + place_pins(win, m, {'atm'}, (ax, ay), skip={atm['osm']}, floor=658) + '</div>'
    i += spin(m, 'atm', ax, ay, sel=True, name='כספומט') + me(m, mx, my)
    i += topbtns(m) + osm(m, 638)
    t = TOK[m]
    btn = lambda s, p=False: (f'<button style="height:48px;padding:0 20px;border-radius:24px;border:{0 if p else "1.5px solid " + t["line"]};'
                              f'background:{t["acc"] if p else "transparent"};color:{t["onacc"] if p else t["ink"]};font:700 16px {F}">{s}</button>')
    card = (f'<div style="display:flex;align-items:center;gap:10px"><div style="flex:1;display:flex;flex-direction:column;gap:2px">'
            f'<span style="font-size:24px;font-weight:700">כספומט</span><span style="font-size:15px;color:{t["ink2"]}">{near_line(atm)} · {dtxt(dist(atm["ll"], me_ll))}</span></div>'
            f'<button aria-label="סגירה" style="width:44px;height:44px;border-radius:22px;border:0;background:transparent;color:{t["ink2"]};display:flex;align-items:center;justify-content:center;padding:0">{ICO["close"]}</button></div>'
            f'<div style="display:flex;gap:10px">{btn("ניווט", True)}{btn("שיתוף")}</div>')
    i += sheet(m, 668, card)
    i += note('מקום בלי שם במפה הפתוחה: הכותרת היא הסוג, והשורה מתחת אומרת איפה, לפי התחנה הקרובה שלנו. הכרטיס כמו בכרטיס מקום אוכל.', 200, 420, 176)
    B('SC5.dc.html', 'מקום נבחר, בלי שם, בלילה (SC5)', S.phone(m, i)); built.append(('SC5.dc.html', 'מקום נבחר, בלי שם · בלילה (SC5)'))

    # SC6: the main mountain: at rest nothing; chosen from a list (the station sheet) one pin with a flag
    m = 'day'; win = 'gtop'
    a = relief(U, win, m) + mapsvg(win, m) + glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    a += note('ההר במנוחה: אין שירותים, אין כספומטים, אין חניות. כמו היום.', 196, 110, 170)
    wc = min([s for s in SV if s['kind'] == 'wc'], key=lambda s: dist(s['ll'], (42.4930, 44.4950)))
    x, y = px(win, P(wc['ll']))
    b = relief(U, win, m) + mapsvg(win, m, quiet=True) + spin(m, 'wc', x, y, sel=True)
    b += S.flag(m, x, y - 22, 'שירותים', 'gondola').replace(ICO['gondola'], GL['wc'])
    b += glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    t = TOK[m]
    b += sheet(m, 600, f'<div style="display:flex;flex-direction:column;gap:2px"><span style="font-size:24px;font-weight:700">שירותים</span>'
                       f'<span style="font-size:15px;color:{t["ink2"]}">{near_line(wc)} · 70 מ׳</span></div>'
                       f'<div style="display:flex;gap:10px"><button style="height:48px;padding:0 20px;border-radius:24px;border:0;background:{t["acc"]};color:{t["onacc"]};font:700 16px {F}">ניווט</button></div>')
    b += note('נבחר מרשימה (גיליון התחנה, "ליד התחנה"): סיכה אחת, עם דגל באותה משפחה של דגל הרכבל, והמצלמה באותה קריאה. סוגרים את הגיליון: הסיכה יורדת.', 20, 110, 186)
    B('SC6.dc.html', 'ההר הראשי: במנוחה, ואחרי בחירה (SC6)', S.strip(m, [S.phone(m, a), S.phone(m, b)], ['במנוחה', 'נבחר מרשימה']), w=2 * W + 48, h=H + 56)
    built.append(('SC6.dc.html', 'ההר הראשי · במנוחה ואחרי בחירה (SC6)'))

    # SC7: the live cameras row, three honest states, in the weather sheet (recommended place)
    phones = []
    for mode, state in (('day', 'unknown'), ('day', 'off'), ('night', 'some')):
        t = TOK[mode]
        line = {'unknown': '4 מצלמות', 'off': 'כרגע לא משדרות', 'some': '2 מתוך 4 משדרות'}[state]
        dot = {'unknown': '', 'off': f'<i style="width:9px;height:9px;border-radius:5px;background:{t["ink2"]};opacity:.6"></i>',
               'some': f'<i style="width:9px;height:9px;border-radius:5px;background:{OK[mode]}"></i>'}[state]
        cams = (f'<a style="display:flex;align-items:center;gap:12px;min-height:64px;border-top:1px solid {t["line"]};color:{t["ink"]};text-decoration:none">'
                f'<span style="width:36px;height:36px;border-radius:18px;background:{t["lift"]};color:{t["case"]};display:flex;align-items:center;justify-content:center;flex:none">{GL["cam"]}</span>'
                f'<span style="flex:1;display:flex;flex-direction:column"><span style="font-size:17px;font-weight:600">מצלמות חיות</span>'
                f'<span style="font-size:13.5px;color:{t["ink2"]};display:flex;align-items:center;gap:6px">{dot}{line}</span></span>'
                f'<span style="color:{t["ink2"]};display:flex">{GL["ext"]}</span></a>'
                f'<span style="font-size:12.5px;color:{t["ink2"]};text-decoration:underline;text-decoration-color:{t["line"]};min-height:44px;display:flex;align-items:center;gap:4px">'
                f'באתר של <bdi>MTA</bdi> {GL["ext"].replace("16", "12")}</span>')
        tabs = (f'<div style="display:flex;border-bottom:1px solid {t["line"]}"><span style="flex:1;text-align:center;padding:12px 0;color:{t["ink2"]}">רכבלים</span>'
                f'<span style="flex:1;text-align:center;padding:12px 0;font-weight:700;border-bottom:3px solid {t["acc"]}">מזג אוויר</span></div>')
        wx = (f'<div style="display:flex;align-items:center;gap:14px;padding:6px 0"><span style="font:300 52px {F};direction:ltr">−7°</span>'
              f'<span style="display:flex;flex-direction:column;font-size:15px;color:{t["ink2"]}"><span>שלג קל · רוח 18 קמ״ש</span><span>בראש ההר <bdi>−12°</bdi></span></span></div>')
        i = relief(U, 'south', mode) + mapsvg('south', mode, quiet=True)
        i += sheet(mode, 300, f'<span style="font-size:22px;font-weight:700">רכבלים ומזג אוויר</span>{tabs}{wx}{cams}')
        phones.append(S.phone(mode, i))
    body = S.strip('day', phones, ['בלי מצב מ-MTA', 'כולן כבויות', 'חלק משדרות · בלילה'])
    B('SC7.dc.html', 'מצלמות · גם בלשונית מזג האוויר (SC7)', body, w=3 * W + 96, h=H + 56)
    built.append(('SC7.dc.html', 'מצלמות · גם בלשונית מזג האוויר (SC7)'))

    # SC8: English, chip ATM, LTR
    m = 'day'; win = 'scall'; me_ll = (42.4712, 44.4927); mx, my = px(win, P(me_ll))
    i = relief(U, win, m) + buildings_svg(win, m) + mapsvg(win, m, quiet=True)
    i += place_pins(win, m, {'atm'}, (mx, my), L='en', floor=550) + me(m, mx, my)
    i += topbtns(m, 'en') + osm(m, 530, 'en')
    atms = sorted([s for s in SV if s['kind'] == 'atm'], key=lambda s: dist(s['ll'], me_ll))
    rows = srow(m, 'atm', 'ATM', near_line(atms[0], 'en'), dtxt(dist(atms[0]['ll'], me_ll), 'en'), near=True, L='en')
    rows += srow(m, 'atm', 'ATM', near_line(atms[1], 'en'), dtxt(dist(atms[1]['ll'], me_ll), 'en'), L='en')
    i += sheet(m, 560, head(m, 'en') + chiprow(m, 'atm', 'en') + rows)
    i += note_en('"ATM": the old village and the base, in focus; everything else quiet. The chip row scrolls inside the sheet; the page never scrolls sideways.', 18, 108, 190)
    B('SC8.dc.html', 'Useful places · ATM, English (SC8)', S.phone(m, i, rtl=False), lang='en'); built.append(('SC8.dc.html', 'Useful places · ATM, English (SC8)'))

    # SC9: the two alternatives, not recommended
    FD = S.food_items(); nv = sum(f['vil'] for f in FD)
    t = TOK[m]
    a = relief(U, 'village', m) + buildings_svg('village', m) + mapsvg('village', m, quiet=True) + topbtns(m)
    fc = lambda s, on=False: (f'<button style="height:44px;padding:0 14px;border-radius:22px;{"background:" + t["acc"] + ";color:" + t["onacc"] + ";border:0" if on else "background:transparent;color:" + t["ink"] + ";border:1.5px solid " + t["line"]};'
                              f'font:600 15px {F};white-space:nowrap;flex:none">{s}</button>')
    a += sheet(m, 560, f'<span style="font-size:22px;font-weight:700">אוכל ושתייה</span>'
                       f'<div style="display:flex;gap:8px;overflow:hidden;margin:0 -20px;padding:0 20px">{fc(f"הכל · {len(FD)}", True)}{fc(f"בכפר · {nv}")}{fc(f"על ההר · {len(FD) - nv}")}</div>'
                       f'<div style="display:flex;gap:8px;overflow:hidden;margin:0 -20px;padding:0 20px">{fc("אוכל")}{fc("שירותים")}{fc("כספומט")}{fc("חניה")}{fc("עזרה")}</div>')
    a += note('חלופה ב: הסוגים כשורה שנייה במסך האוכל. שני מסננים (איפה ומה) על מפה אחת, והאוכל מאבד את המסך הפשוט שלו. לא מומלץ.', 196, 110, 176)
    b = relief(U, 'scall', m) + mapsvg('scall', m) + glassbtn(m, ICO['back'], 16, 52, 'חזרה') + glassbtn(m, GL['layers'], 16, 108, 'שכבות', 'end')
    for s in SV:
        x, y = px('scall', P(s['ll']))
        if 8 < x < W - 8 and 100 < y < 600: b += spin(m, s['kind'], x, y)
    b += note('חלופה ג: כפתור שכבות על ההר הראשי שמדליק הכל. ההר מתמלא בסמלים, וזה בדיוק מה שפיני ביקש לא לעשות. נדחה.', 20, 600, 186)
    B('SC9.dc.html', 'חלופות שלא מומלצות (SC9)', S.strip(m, [S.phone(m, a), S.phone(m, b)], ['ב · צ׳יפים במסך האוכל', 'ג · שכבה על ההר']), w=2 * W + 48, h=H + 56)
    built.append(('SC9.dc.html', 'חלופות שלא מומלצות (SC9)'))

    # ---- 4 · live cameras, first-class (Pini 13.12.2026) ----
    import wn_boards as Wn
    OFF = ['off'] * 4; SOME = ['off', 'live', 'live', 'off']
    # SC10 (recommended A): four camera marks on the home mountain at rest, near their real places
    m = 'day'; win = 'cams'
    i = home(U, win, m) + cams_on_map(win, m, OFF)
    i += note('ההצעה: ארבעה סימני מצלמה קטנים על ההר, תמיד, ליד המקום שהם שייכים אליו (לא במקום מדויק, אין לנו כזה). הנקודה האפורה: כרגע לא משדרת, לפי MTA. נגיעה פותחת את המצלמה.', 196, 560, 180)
    B('SC10.dc.html', 'מצלמות על ההר במנוחה · מומלץ (SC10)', S.phone(m, i)); built.append(('SC10.dc.html', 'מצלמות על ההר במנוחה · מומלץ (SC10)'))

    # SC11 (alternative B): no marks at rest; one chip in the top area; the marks appear only after the tap
    t = TOK[m]
    chipc = (f'<button style="position:absolute;top:108px;left:50%;transform:translateX(-50%);height:44px;padding:0 16px;border-radius:22px;border:0;background:{t["glass"]};color:{t["ink"]};'
             f'display:flex;align-items:center;gap:8px;font:700 15px {F};box-shadow:0 0 0 2px {t["acc"]},0 3px 10px rgba(8,18,36,.16)">{GL["cam"]}מצלמות חיות · 4'
             f'<i style="width:9px;height:9px;border-radius:5px;background:{t["ink2"]}"></i></button>')
    i = home(U, win, m) + chipc
    i += note('חלופה: בלי סימנים על ההר, רק כפתור אחד מתחת לגלולה העליונה. פחות על ההר, אבל לא רואים איפה המצלמות עד שנוגעים.', 196, 420, 176)
    B('SC11.dc.html', 'חלופה · כפתור למעלה (SC11)', S.phone(m, i)); built.append(('SC11.dc.html', 'חלופה · כפתור למעלה (SC11)'))

    # SC12: the cameras sheet: from the tile (all four), one chosen offline (day), one chosen live (night)
    a = relief(U, 'camsfit', m) + mapsvg('camsfit', m, quiet=True) + cams_on_map('camsfit', m, OFF) + glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    a += sheet(m, 470, f'<span style="font:700 12.5px {F};color:{t["ink2"]}">4 מצלמות של <bdi>MTA</bdi></span><span style="font-size:24px;font-weight:700;margin-top:-8px">מצלמות חיות</span>'
                       + ''.join(camrow(m, k, OFF[k]) for k in range(4)))
    a += note('מהאריח בתפריט: ההר מראה את ארבעתן, והגיליון את הרשימה עם המצב של כל אחת. המצלמה מראה את ארבעתן מעל הגיליון.', 200, 300, 170)
    k = 2; nm, ll, he, en = CAMS[k]
    b = relief(U, win, m) + mapsvg(win, m, quiet=True) + cams_on_map(win, m, OFF, sel=k) + glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    b += sheet(m, 560, f'<div style="display:flex;align-items:center;gap:10px"><div style="flex:1;display:flex;flex-direction:column;gap:2px">'
                       f'<span style="font:700 12.5px {F};color:{t["ink2"]}">מצלמה חיה</span><span style="font-size:26px;font-weight:700;line-height:1.1"><bdi>{nm}</bdi></span>'
                       f'<span style="font-size:15px;color:{t["ink2"]}">{he}</span></div>{Wn.xb(m)}</div>{cstate(m, "off")}{watch(m)}')
    b += note('מצלמה אחת: השם כמו אצל MTA, "ליד" ולא יותר, והמצב האמיתי. הכפתור פותח את העמוד של MTA בדפדפן; אין שידור בתוך האפליקציה.', 20, 330, 170)
    mn = 'night'; tn = TOK[mn]
    c = relief(U, win, mn) + mapsvg(win, mn, quiet=True) + cams_on_map(win, mn, SOME, sel=k) + glassbtn(mn, ICO['back'], 16, 52, 'חזרה')
    c += sheet(mn, 560, f'<div style="display:flex;align-items:center;gap:10px"><div style="flex:1;display:flex;flex-direction:column;gap:2px">'
                        f'<span style="font:700 12.5px {F};color:{tn["ink2"]}">מצלמה חיה</span><span style="font-size:26px;font-weight:700;line-height:1.1"><bdi>{nm}</bdi></span>'
                        f'<span style="font-size:15px;color:{tn["ink2"]}">{he}</span></div>{Wn.xb(mn)}</div>{cstate(mn, "live")}{watch(mn)}')
    c += note('בעונה, כשהיא משדרת: נקודה אדומה על הסימן ובגיליון "משדרת עכשיו". המצב רק אם השרת קורא אותו מ-MTA; בלי זה, בלי נקודה.', 20, 330, 170)
    B('SC12.dc.html', 'גיליון המצלמות (SC12)', S.strip(m, [S.phone(m, a), S.phone(m, b), S.phone(mn, c)], ['מהאריח · כולן', 'אחת · לא משדרת', 'אחת · משדרת · בלילה']), w=3 * W + 96, h=H + 56)
    built.append(('SC12.dc.html', 'גיליון המצלמות (SC12)'))

    # SC13: "new this season", section "more" gains the cameras row (agrees with design/handoff/2026-12-13-whats-new)
    sec = Wn.LIST[2]
    Wn.LIST[2] = ('ועוד', 3, sec[2] + [('ic', '<rect x="2.5" y="6.5" width="13" height="11" rx="2"/><path d="M15.5 10.5l6-3.5v10l-6-3.5"/>', 'מצלמות חיות', '4 מצלמות של <bdi>MTA</bdi> על ההר')])
    lb = Wn.listbody(m).replace('font:300 38px Heebo,system-ui,sans-serif;box-shadow:0 0 0 2px', 'font:300 38px Heebo,system-ui,sans-serif;box-shadow:0 0 0 2px', 1)
    lb = lb.replace('">9</span>', '">10</span>', 1)
    import re
    head_, last = lb.rsplit('<button', 1)  # the cameras row: its status is the cameras' own, not open or closed
    last = re.sub(r'<span style="display:inline-flex;align-items:center;gap:6px;font:600 13.5px[^>]*><i[^>]*></i>[^<]*</span>',
                  f'<span style="display:inline-flex;align-items:center;gap:6px;font:600 13.5px {F};color:{t["ink2"]};white-space:nowrap"><i style="width:8px;height:8px;border-radius:4px;background:{t["ink2"]}"></i>לא משדרות</span>', last)
    lb = head_ + '<button' + last
    Wn.LIST[2] = sec
    i = relief(U, 'south', m) + mapsvg('south', m) + Wn.dim(.34) + S.sheet(m, 96, lb)
    i += note('ב"חדש העונה", בקטע "ועוד": שורת המצלמות. נגיעה פותחת את גיליון המצלמות על ההר. המספר בעיגול עולה ל-10.', 196, 20, 180)
    B('SC13.dc.html', 'חדש העונה · שורת המצלמות (SC13)', S.phone(m, i)); built.append(('SC13.dc.html', 'חדש העונה · שורת המצלמות (SC13)'))

    # SC00: summary, recommendation, questions
    li_ = lambda x: f'<li style="margin:0 0 8px">{x}</li>'
    boxs = lambda h2, inner, bg='#fff': f'<div style="flex:1;min-width:0;background:{bg};border-radius:18px;padding:22px 26px;box-sizing:border-box"><h2 style="margin:0 0 10px;font:800 22px {F}">{h2}</h2>{inner}</div>'
    n = {c[0]: count(c[0]) for c in CHIPS}
    what = '<ul style="margin:0;padding-inline-start:20px;font:400 16px/1.55 ' + F + '">' + ''.join(li_(x) for x in [
        '<b>מקום משלהם:</b> אריח חדש בתפריט, "מקומות שימושיים", שפותח מפה שזזה, באותה תבנית של מפת האוכל (SC1, SC2).',
        f'<b>צ׳יפים לפי סוג:</b> הכל, עזרה, שירותים, כספומט, חניה, השכרה, קופות, לילדים, תצפיות. צ׳יפ מראה את הסוג שלו בפוקוס, והשאר נקודות שקטות; בראש הרשימה הכי קרוב אליך (SC3, SC8).',
        '<b>"הכל" לא מתמלא:</b> סיכות שהיו נוגעות מתאחדות, מאותו סוג לסיכה עם מספר, מסוגים שונים לגלולה עם הסמלים (SC2).',
        '<b>עזרה באדום, בלי קישוט:</b> שני בשורה, תמיד גלוי; בראשו חירום 112, נגיעה לחיוג (SC4).',
        '<b>ההר הראשי במנוחה בלי אף אחד מהם.</b> נבחר מרשימה: סיכה אחת עם דגל, כמו רכבל נבחר (SC6).',
        '<b>מצלמות חיות, בולטות:</b> ארבעה סימנים קטנים על ההר במנוחה, ליד המקום שלהם; אריח בתפריט; שורה ב"חדש העונה" ובמזג האוויר; גיליון עם המצב האמיתי וכפתור לאתר של MTA (SC10 עד SC13, SC7).',
        '<b>OpenStreetMap</b>: שורה קטנה אחת, רק במסך המקומות.']) + '</ul>'
    qs = '<ol style="margin:0;padding-inline-start:22px;font:400 16px/1.55 ' + F + '">' + ''.join(li_(x) for x in [
        '<b>איפה זה גר:</b> אריח "מקומות שימושיים" בתפריט, או שורת צ׳יפים שנייה במסך האוכל (SC9)? <b>המלצה: האריח.</b> האוכל נשאר פשוט, וההר לא משתנה. השם לא "שירותים", כי בעברית זה בית שימוש.',
        '<b>עזרה:</b> צ׳יפ אדום שני בשורה, ובראשו "חירום · 112" לחיוג? <b>המלצה: כן.</b> במפה רק 3 עמדות הצלה שמופו; MTA מציין יותר, אבל המיקומים שלה מאיור מוגן, ולא נשתמש בהם.',
        '<b>מצלמות:</b> ארבעה סימנים קטנים על ההר תמיד (SC10), או רק כפתור אחד למעלה (SC11)? <b>המלצה: הסימנים.</b> הם רק ארבעה, ורואים מיד איפה כל אחת. בשתיהן גם אריח בתפריט ושורה ב"חדש העונה". נקודת "משדרת" רק אם השרת יקרא את המצב מ-MTA.']) + '</ol>'
    real = (f'<b>מה אמיתי בלוחות:</b> כל המיקומים מ-OpenStreetMap, משיכה של 13.12.2026: {len(SV)} מקומות אחרי איחוד כפולים '
            f'({n["wc"]} שירותים, {n["atm"]} כספומטים, {n["parking"]} חניה ודלק, {n["rental"]} השכרה, {n["help"]} עזרה, {n["kids"]} לילדים, {n["view"]} תצפיות, {n["tickets"]} קופות). '
            'מקום בלי שם נקרא לפי הסוג והתחנה הקרובה שלנו. מהמפה של MTA לא נלקח אף מיקום. המרחקים מנקודת "אני" לדוגמה. '
            'הלוחות במבט מלמעלה על התבליט של האתר; באפליקציה אותם כללים על הדגם החי, ועל התמונה כשאין דגם.')
    body = (f'<div dir="rtl" style="width:1500px;box-sizing:border-box;padding:48px 56px;background:#F6F7F9;color:#10161D;font-family:{F};display:flex;flex-direction:column;gap:26px">'
            f'<div><div style="font:700 15px {F};color:#6B3FD4">SC00 · 13.12.2026 · עיצוב בלבד, שום דבר לא נבנה</div>'
            f'<h1 style="margin:4px 0 0;font:800 40px/1.1 {F}">מקומות שימושיים במקום משלהם, ומצלמות חיות שרואים מיד</h1></div>'
            f'<div style="display:flex;gap:22px">{boxs("מה מוצע", what)}{boxs("שלוש שאלות לפיני", qs, "#EFE9FF")}</div>'
            f'<div style="background:#fff;border-radius:18px;padding:18px 26px;font:400 15px/1.6 {F}">{real}</div></div>')
    B('SC00.dc.html', 'סיכום ושאלות (SC00)', body, 1500, 820)
    built.insert(0, ('SC00.dc.html', 'סיכום ושאלות (SC00)'))
    return built


SIZE = {'SC00.dc.html': (1500, 820), 'SC12.dc.html': (3 * W + 96, H + 56), 'SC6.dc.html': (2 * W + 48, H + 56), 'SC7.dc.html': (3 * W + 96, H + 56), 'SC9.dc.html': (2 * W + 48, H + 56)}

def write_canvas(built, cj):
    """adds page svc and its boards to a copy of the LIVE canvas.json (read it from the artifact first)."""
    j = json.load(open(cj, encoding='utf8')); titles = dict(built)
    if not any(p['id'] == PAGE for p in j['pages']): j['pages'].append(dict(id=PAGE, name=PAGE_NAME))
    for pg in j['pages']:
        if pg['id'] == PAGE: pg['name'] = PAGE_NAME
    rows = [('svc_t0', None, ['SC00.dc.html']),
            ('svc_t1', '1 · הכניסה והמסך', ['SC1.dc.html', 'SC2.dc.html', 'SC3.dc.html', 'SC4.dc.html', 'SC5.dc.html', 'SC8.dc.html']),
            ('svc_t2', '2 · ההר הראשי במנוחה, ואחרי בחירה', ['SC6.dc.html']),
            ('svc_t3', '3 · חלופות למקומות', ['SC9.dc.html']),
            ('svc_t4', '4 · מצלמות חיות: רואים אותן מיד', ['SC10.dc.html', 'SC11.dc.html', 'SC13.dc.html', 'SC12.dc.html', 'SC7.dc.html'])]
    y = 0
    for nid, title, r in rows:
        if title:
            j['notes'][nid] = dict(x=0, y=y, text=title, kind='title1', maxW=3000, page=PAGE); y += 240
        x = 0; hmax = 0
        for fn in r:
            w, h = SIZE.get(fn, (W, H)); j['boards'][fn] = dict(x=x, y=y, w=w, h=h, title=titles[fn], page=PAGE)
            if fn not in j['order']: j['order'].append(fn)
            x += w + 80; hmax = max(hmax, h)
        y += hmax + 200
    j['notes']['tsvc'] = dict(kind='title1', maxW=2800, page=PAGE, x=0, y=-300, text='מקומות שימושיים ומצלמות חיות')
    j['launch'] = dict(view='canvas', page=PAGE)
    open(cj, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


if __name__ == '__main__':
    if sys.argv[1] == 'reliefs': reliefs()
    else:
        built = boards()
        write_canvas(built, sys.argv[2] if len(sys.argv) > 2 else os.path.join(S.OUT, 'canvas.json'))
        for x in built: print(x[0])
