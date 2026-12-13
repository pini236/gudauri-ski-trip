#!/usr/bin/env python3
"""Boards for the 13.12.2026 brief: a selected lift on the mountain (L-3), the run shelf follows its card (L-2),
one movable food map (L-1). Canvas page `sel`, boards SF00-SF13 in design/redesign/canvas2/project/.

Usage:
  python3 design/redesign/tools/sf_boards.py reliefs   # writes design/redesign/assets/sf/*.jpg (top view hillshade)
  python3 design/redesign/tools/sf_boards.py boards     # writes the .dc.html boards; needs assets/sf/urls.json
                                                         # (relief file name -> canvas asset url, after the upload)
Geometry: site/data only (runs, lifts, places, buildings). North up, top view on the site's own hillshade; in the app
the same rules apply to the live 3D model. Nothing here is built."""
import json, base64, math, io, os, sys
from PIL import Image, ImageOps, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
ASSETS = os.path.join(ROOT, 'design/redesign/assets/sf')
OUT = os.path.join(ROOT, 'design/redesign/canvas2/project')
D = json.load(open(os.path.join(ROOT, 'site/data/runs-and-lifts.json')))
T = json.load(open(os.path.join(ROOT, 'site/data/terrain.json')))
PL = json.load(open(os.path.join(ROOT, 'site/data/places.json')))
B = json.load(open(os.path.join(ROOT, 'site/data/buildings.json')))
lat0, lon0 = T['proj']['lat0'], T['proj']['lon0']
kx = 111320 * math.cos(math.radians(lat0)); ky = 111320
P = lambda g: ((g[1] - lon0) * kx, -(g[0] - lat0) * ky)
dm = T['dem']
W, H = 390, 844

# ---- windows: (name, centre [lat, lon], px per metre) ----
WIN = {
    'kudebi':  ([42.4936, 44.5017], .29),
    'truso':   ([42.5443, 44.4956], .15),
    'newg':    ([42.4775, 44.4955], .33),
    'kobi':    ([42.5235, 44.4940], .15),
    'tatra':   ([42.4830, 44.4880], .15),
    'south':   ([42.4935, 44.4960], .15),
    'foodall': ([42.4930, 44.4920], .047),
    'village': ([42.4698, 44.4898], .50),
    # round 2: the Kobi side seen from the north (turned 180 degrees), and the village chip after a pan up the mountain
    'kobin':   ([42.5235, 44.4940], .15),
    'vilmid':  ([42.4698, 44.4898], .11),
}
ROT = {'kobin'}
OY = {'kudebi': 330, 'truso': 330, 'newg': 330, 'kobi': 300, 'tatra': 300, 'south': 330, 'foodall': 300, 'village': 300, 'kobin': 330, 'vilmid': 470}

def px(win, m):
    (c, s) = WIN[win]; cx, cy = P(c); k = -1 if win in ROT else 1
    return (round(W / 2 + k * (m[0] - cx) * s, 1), round(OY[win] + k * (m[1] - cy) * s, 1))

def reliefs(only=None):
    os.makedirs(ASSETS, exist_ok=True)
    hs = T['hill']['src']; im = Image.open(io.BytesIO(base64.b64decode(hs.split(',')[1]))).convert('L')
    fx = lambda x: (x - dm['x0']) / (dm['x1'] - dm['x0']) * im.width
    fy = lambda y: (y - dm['y0']) / (dm['y1'] - dm['y0']) * im.height
    for name, (c, s) in WIN.items():
        if only and name not in only: continue
        cx, cy = P(c); mx0 = cx - W / 2 / s; my0 = cy - ((H - OY[name]) if name in ROT else OY[name]) / s
        cr = im.crop((fx(mx0), fy(my0), fx(mx0 + W / s), fy(my0 + H / s))).resize((W * 2, H * 2), Image.BICUBIC)
        if name in ROT: cr = cr.rotate(180)
        if s > .3: cr = cr.filter(ImageFilter.GaussianBlur(3))
        cr = ImageOps.autocontrast(cr, cutoff=1)
        ImageOps.colorize(cr, '#B9C8D8', '#FFFFFF', mid='#E6EDF4').save(os.path.join(ASSETS, f'{name}-day.jpg'), quality=80)
        ImageOps.colorize(cr, '#05080F', '#2A3B55', mid='#111B2C').save(os.path.join(ASSETS, f'{name}-night.jpg'), quality=80)
    print('wrote', len(WIN) * 2, 'reliefs to', ASSETS)

# ---- tokens (direction A, "the mountain") ----
TOK = {
    'day':   dict(bg='#EEF3F8', glass='rgba(255,255,255,.90)', ink='#0E2233', ink2='#4A5D70', acc='#6B3FD4', onacc='#FFFFFF',
                  line='#D5DDE6', case='#FFFFFF', liftq='rgba(14,34,51,.32)', lift='#0E2233', halo='rgba(107,63,212,.30)'),
    'night': dict(bg='#0B1220', glass='rgba(17,27,44,.88)', ink='#EAF1F8', ink2='#9FB0C4', acc='#B79CFF', onacc='#1A0B3D',
                  line='#24324A', case='#0B1220', liftq='rgba(234,241,248,.30)', lift='#EAF1F8', halo='rgba(183,156,255,.34)'),
}
RUNC = {'green': '#2E9E57', 'blue': '#2F6FD6', 'red': '#D7322B', 'black': '#151515'}
RUNC_N = {'green': '#46C277', 'blue': '#5B95F0', 'red': '#FF6259', 'black': '#E9EDF1'}

def runs_of(key=None):
    out = []
    for p in D['pistes']:
        if key and p['key'] != key: continue
        segs = [[P(g) for g in s['g']] for s in p['segs'] if not s.get('area')]
        out.append((p['key'], p.get('name') or p['key'], p['color'], segs))
    return out

def lift_of(name):
    l = [x for x in D['lifts'] if x['name'] == name][0]
    return [P(g) for g in l['g']]

def pth(win, pts): return 'M' + ' L'.join('%g %g' % px(win, p) for p in pts)

def mapsvg(win, mode, sel_lift=None, sel_run=None, quiet=False, ghost_run=None, runs=True, lifts=True):
    t = TOK[mode]; rc = RUNC if mode == 'day' else RUNC_N
    o = [f'<svg width="{W}" height="{H}" viewBox="0 0 {W} {H}" style="position:absolute;left:0;top:0" fill="none" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">']
    op = .30 if quiet else 1
    if runs:
        for key, _, col, segs in runs_of():
            if key in (sel_run, ghost_run): continue
            for s in segs:
                o.append(f'<path d="{pth(win, s)}" stroke="{rc[col]}" stroke-width="2.4" opacity="{op}"/>')
    if lifts:
        for l in D['lifts']:
            if not l['name'] or l['name'] == sel_lift: continue
            pts = [P(g) for g in l['g']]
            o.append(f'<path d="{pth(win, pts)}" stroke="{t["lift"]}" stroke-width="1.6" stroke-dasharray="1 4" opacity="{.55 * op:.2f}"/>')
            for e in (pts[0], pts[-1]):
                x, y = px(win, e); o.append(f'<circle cx="{x}" cy="{y}" r="2.6" fill="{t["lift"]}" opacity="{.6 * op:.2f}"/>')
    if ghost_run:  # the previous route that stays lit (today, L-2)
        for _, _, col, segs in runs_of(ghost_run):
            for s in segs:
                o.append(f'<path d="{pth(win, s)}" stroke="{t["case"]}" stroke-width="9"/><path d="{pth(win, s)}" stroke="{rc[col]}" stroke-width="5"/>')
    if sel_run:
        for _, _, col, segs in runs_of(sel_run):
            for s in segs:
                o.append(f'<path d="{pth(win, s)}" stroke="{t["case"]}" stroke-width="10"/><path d="{pth(win, s)}" stroke="{rc[col]}" stroke-width="5.5"/>')
    if sel_lift:
        pts = lift_of(sel_lift); d = pth(win, pts)
        o.append(f'<path d="{d}" stroke="{t["halo"]}" stroke-width="20"/><path d="{d}" stroke="{t["case"]}" stroke-width="9"/><path d="{d}" stroke="{t["lift"]}" stroke-width="4.5"/>')
        (x0, y0), (x1, y1) = px(win, pts[0]), px(win, pts[-1])
        o.append(f'<circle cx="{x0}" cy="{y0}" r="7" fill="{t["case"]}" stroke="{t["lift"]}" stroke-width="3"/>')
        o.append(f'<circle cx="{x1}" cy="{y1}" r="8" fill="{t["lift"]}" stroke="{t["case"]}" stroke-width="3"/>')
    o.append('</svg>')
    return ''.join(o)

def food_items():
    out = []
    for p in PL['places']:
        if p['kind'] not in ('food', 'cafe'): continue
        x, y = P(p['ll'])
        vil = 42.4600 < p['ll'][0] < 42.4735 and 44.4790 < p['ll'][1] < 44.4960
        out.append(dict(name=p['name'], m=(x, y), vil=vil, kind=p['kind']))
    return out

def buildings_svg(win, mode):
    t = TOK[mode]; o = [f'<svg width="{W}" height="{H}" viewBox="0 0 {W} {H}" style="position:absolute;left:0;top:0" aria-hidden="true">']
    road = '#FFFFFF' if mode == 'day' else '#2A3953'
    for r in B['roads']:
        w = max(2.5, r.get('w', 6) * WIN[win][1])
        o.append(f'<path d="{pth(win, r["p"])}" fill="none" stroke="{road}" stroke-width="{w:.1f}" stroke-linecap="round" stroke-linejoin="round" opacity=".95"/>')
    bf = '#D3DCE6' if mode == 'day' else '#1E2A40'
    for b in B['b']:
        o.append(f'<path d="{pth(win, b["p"])}Z" fill="{bf}" stroke="{t["ink2"]}" stroke-width=".6" opacity=".9"/>')
    o.append('</svg>'); return ''.join(o)

# ---- small parts ----
ICO = {
    'back': '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M9 6l6 6-6 6"/></svg>',
    'backltr': '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 6l-6 6 6 6"/></svg>',
    'close': '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><path d="M6 6l12 12M18 6L6 18"/></svg>',
    'compass': '<svg width="26" height="26" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3l3.5 9h-7z" fill="#D7322B"/><path d="M12 21l-3.5-9h7z" fill="currentColor" opacity=".55"/></svg>',
    'gondola': '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3 5l18-2M12 4v5"/><rect x="6" y="9" width="12" height="11" rx="3"/><path d="M6 14h12"/></svg>',
    'chair': '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3 5l18-2M12 4v8"/><path d="M7 12h10v4H7zM7 16v4M17 16v4"/></svg>',
    'fork': '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M7 3v8M4 3v5a3 3 0 006 0V3M7 11v10M17 3c-2 2-3 5-3 8h3v10"/></svg>',
    'arrowup': '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 19V5M6 11l6-6 6 6"/></svg>',
    'hand': '<svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8 13V5a1.5 1.5 0 013 0v6M11 11V4a1.5 1.5 0 013 0v7M14 11V5.5a1.5 1.5 0 013 0V14c0 4-2.5 7-6 7-2.5 0-4-1.5-5.5-4L4 13.5a1.5 1.5 0 012.5-1.6L8 14"/><path d="M3 3l18 18" stroke="#D7322B"/></svg>',
    'locate': '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3"/></svg>',
}

def phone(mode, inner, rtl=True, title=''):
    t = TOK[mode]
    return (f'<div dir="{"rtl" if rtl else "ltr"}" lang="{"he" if rtl else "en"}" style="position:relative;width:{W}px;height:{H}px;overflow:hidden;background:{t["bg"]};'
            f'font-family:\'Heebo\',system-ui,sans-serif;color:{t["ink"]}">{inner}</div>')

def img(url): return f'<img src="{url}" alt="" style="position:absolute;left:0;top:0;width:{W}px;height:{H}px;display:block"/>'

def glassbtn(mode, icon, x, y, label, side='start'):
    t = TOK[mode]; pos = f'inset-inline-{side}:{x}px'
    return (f'<button aria-label="{label}" style="position:absolute;{pos};top:{y}px;width:44px;height:44px;border-radius:22px;border:0;'
            f'background:{t["glass"]};color:{t["ink"]};display:flex;align-items:center;justify-content:center;box-shadow:0 3px 10px rgba(8,18,36,.18);padding:0">{icon}</button>')

def flag(mode, x, y, name, kind='gondola', anchor='below', sub=None, run=None):
    """the name pill on a chosen line: ink for a lift, the run's colour for a run; a 10 px stem to the anchor point."""
    t = TOK[mode]
    if run:
        bg = (RUNC if mode == 'day' else RUNC_N)[run]; fg = '#FFFFFF' if (mode == 'day' or run != 'black') else '#151515'
        ic = ''
    else:
        bg = t['lift']; fg = t['case']; ic = ICO[kind]
    subh = f'<span style="font-weight:400;font-size:12.5px;opacity:.85">{sub}</span>' if sub else ''
    top = y - 54 if anchor == 'below' else y + 14
    half = (len(name) * 9 + (24 if run else 46) + (len(sub) * 7 if sub else 0)) / 2
    cx = min(max(x, 16 + half), W - 16 - half)
    stem = x - cx  # the stem stays over the anchor when the pill slides along
    return (f'<div style="position:absolute;left:{cx}px;top:{top}px;transform:translateX(-50%);display:flex;flex-direction:column;align-items:center;gap:0">'
            + ('' if anchor == 'below' else f'<i style="display:block;width:2px;height:10px;background:{bg};transform:translateX({stem}px)"></i>')
            + f'<span style="display:inline-flex;align-items:center;gap:6px;height:32px;padding:0 12px;border-radius:16px;background:{bg};color:{fg};'
              f'font-weight:700;font-size:15px;white-space:nowrap;box-shadow:0 0 0 2px {t["case"]},0 4px 12px rgba(8,18,36,.25)">{ic}<span>{name}</span>{subh}</span>'
            + ('' if anchor != 'below' else f'<i style="display:block;width:2px;height:10px;background:{bg};transform:translateX({stem}px)"></i>') + '</div>')

def sheet(mode, top, body, radius=28):
    t = TOK[mode]
    return (f'<div style="position:absolute;left:0;right:0;top:{top}px;bottom:0;background:{t["glass"]};border-radius:{radius}px {radius}px 0 0;'
            f'box-shadow:0 -6px 24px rgba(8,18,36,.16);display:flex;flex-direction:column;padding:10px 20px 0;box-sizing:border-box;gap:10px">'
            f'<i style="display:block;align-self:center;width:40px;height:5px;border-radius:3px;background:{t["ink2"]};opacity:.45"></i>{body}</div>')

def note(text, x, y, w=170, mode='day', side='left'):
    """a design callout drawn on the phone (purple, outside the app's look)."""
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{w}px;padding:7px 10px;border-radius:10px;background:#6B3FD4;color:#fff;'
            f'font:600 12.5px/1.35 Heebo,system-ui,sans-serif;box-shadow:0 4px 12px rgba(40,10,90,.35);direction:rtl;text-align:right">{text}</div>')

def note_en(text, x, y, w=170):
    return (f'<div style="position:absolute;left:{x}px;top:{y}px;width:{w}px;padding:7px 10px;border-radius:10px;background:#6B3FD4;color:#fff;'
            f'font:600 12.5px/1.35 Heebo,system-ui,sans-serif;box-shadow:0 4px 12px rgba(40,10,90,.35);direction:ltr;text-align:left">{text}</div>')

def liftsheet(mode, name, kind_line, status, top=560, rtl=True):
    t = TOK[mode]; ok = '#198549' if mode == 'day' else '#46D08A'
    xb = f'<button aria-label="{"סגירה" if rtl else "Close"}" style="width:44px;height:44px;border-radius:22px;border:0;background:transparent;color:{t["ink2"]};display:flex;align-items:center;justify-content:center;padding:0">{ICO["close"]}</button>'
    body = (f'<div style="display:flex;align-items:center;gap:10px"><div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:2px">'
            f'<span style="font-size:26px;font-weight:700;line-height:1.1">{name}</span><span style="font-size:15px;color:{t["ink2"]}">{kind_line}</span></div>{xb}</div>'
            f'<div style="display:flex;gap:8px;align-items:center;font-size:15px"><i style="width:10px;height:10px;border-radius:5px;background:{ok}"></i><span>{status}</span></div>'
            f'<div style="height:1px;background:{t["line"]}"></div>')
    return sheet(mode, top, body)

def chip(mode, label, on=False):
    t = TOK[mode]
    st = (f'background:{t["acc"]};color:{t["onacc"]};border:0' if on else f'background:transparent;color:{t["ink"]};border:1.5px solid {t["line"]}')
    return f'<button style="height:44px;padding:0 14px;border-radius:22px;{st};font:600 15px Heebo,system-ui,sans-serif;white-space:nowrap;flex:none">{label}</button>'

def foodrow(mode, name, where, dist):
    t = TOK[mode]
    return (f'<div style="display:flex;align-items:center;gap:12px;min-height:56px;border-top:1px solid {t["line"]}">'
            f'<span style="width:36px;height:36px;border-radius:18px;background:{t["acc"]};color:{t["onacc"]};display:flex;align-items:center;justify-content:center;flex:none">{ICO["fork"]}</span>'
            f'<div style="flex:1;min-width:0;display:flex;flex-direction:column"><span style="font-size:17px;font-weight:600">{name}</span>'
            f'<span style="font-size:13.5px;color:{t["ink2"]}">{where}</span></div><span style="font-size:14px;color:{t["ink2"]};direction:ltr">{dist}</span></div>')

def pin(mode, x, y, name=None, sel=False, dim=False):
    t = TOK[mode]; r = 17 if sel else 13
    lab = (f'<span style="position:absolute;top:{2 * r + 4}px;left:50%;transform:translateX(-50%);white-space:nowrap;font:700 {14 if sel else 12.5}px Heebo,system-ui,sans-serif;'
           f'color:{t["ink"]};text-shadow:0 0 3px {t["bg"]},0 0 3px {t["bg"]},0 0 6px {t["bg"]}">{name}</span>') if name else ''
    ring = f'box-shadow:0 0 0 3px {t["case"]},0 0 0 9px {t["halo"]}' if sel else f'box-shadow:0 0 0 2px {t["case"]},0 2px 6px rgba(8,18,36,.3)'
    return (f'<div style="position:absolute;left:{x - r}px;top:{y - r}px;width:{2 * r}px;height:{2 * r}px;opacity:{.35 if dim else 1}">'
            f'<span style="position:absolute;inset:0;border-radius:50%;background:{t["acc"]};color:{t["onacc"]};display:flex;align-items:center;justify-content:center;{ring}">{ICO["fork"]}</span>{lab}</div>')

def group(items, r=30, name_gap=(78, 30)):
    """greedy: places closer than r px become one counted circle (3 and more) or plain dots (2); single places get a name
    when it does not collide with a name already placed. Off-screen places are skipped."""
    items = [((x, y), n) for (x, y), n in items if 8 < x < W - 8 and 96 < y < 616]
    left = list(items); out = []; names = []
    while left:
        (x, y), n = left.pop(0)
        near = [it for it in left if math.hypot(it[0][0] - x, it[0][1] - y) < r]
        for it in near: left.remove(it)
        g = [((x, y), n)] + near
        if len(g) >= 3:
            out.append(('c', sum(p[0] for p, _ in g) / len(g), sum(p[1] for p, _ in g) / len(g), len(g), None))
        else:
            for (gx, gy), gn in g:
                ok = len(g) == 1 and all(abs(gx - a) > name_gap[0] or abs(gy - b) > name_gap[1] for a, b in names)
                if ok: names.append((gx, gy))
                out.append(('p', gx, gy, 1, gn if ok else None))
    return out

def cluster(mode, x, y, n):
    t = TOK[mode]; r = 20
    return (f'<div style="position:absolute;left:{x - r}px;top:{y - r}px;width:{2 * r}px;height:{2 * r}px;border-radius:50%;background:{t["acc"]};color:{t["onacc"]};'
            f'display:flex;align-items:center;justify-content:center;font:700 16px Heebo,system-ui,sans-serif;box-shadow:0 0 0 3px {t["case"]},0 0 0 8px {t["halo"]}">{n}</div>')

def shelf(mode, cards, mid, top=574, rtl=True):
    """the run shelf: cards 236 wide, the middle one centred; cards = [(name, colour, line)]"""
    t = TOK[mode]; rc = RUNC if mode == 'day' else RUNC_N
    o = [f'<div style="position:absolute;left:0;right:0;top:{top}px;bottom:0;background:linear-gradient(transparent,{t["bg"]} 30%)"></div>']
    cw = 236; gap = 12; x0 = W / 2 - cw / 2
    for i, (n, c, line) in enumerate(cards):
        off = (i - mid) * (cw + gap) * (-1 if rtl else 1)
        sel = i == mid
        o.append(f'<div style="position:absolute;left:{x0 + off}px;top:{top + 40}px;width:{cw}px;height:170px;border-radius:22px;background:{t["glass"]};'
                 f'box-sizing:border-box;padding:16px 18px;display:flex;flex-direction:column;gap:8px;'
                 f'box-shadow:{"0 0 0 3px " + t["acc"] + "," if sel else ""}0 6px 18px rgba(8,18,36,.16)">'
                 f'<i style="display:block;width:44px;height:6px;border-radius:3px;background:{rc[c]}"></i>'
                 f'<span style="font-size:28px;font-weight:700;line-height:1.05">{n}</span><span style="font-size:14.5px;color:{t["ink2"]}">{line}</span></div>')
    return ''.join(o)

def toppill(mode, text, rtl=True):
    t = TOK[mode]
    return (f'<div style="position:absolute;top:52px;left:50%;transform:translateX(-50%);height:44px;padding:0 18px;border-radius:22px;background:{t["glass"]};'
            f'display:flex;align-items:center;gap:8px;font-size:15px;font-weight:600;white-space:nowrap;box-shadow:0 3px 10px rgba(8,18,36,.16)">{text}</div>')

def compass(mode, label=None, turn=180, x=12, y=510, tap=False, op=1):
    """the Kobi side compass (KB3): glass, left 12, top 510; the needle turned 180 (north is behind you); on arrival the
    label "צד Kobi" (map.kobi_side) beside it for 3.5 s (pill 118 wide), then it folds to the 44 circle."""
    t = TOK[mode]
    ic = ICO['compass'].replace('<svg ', f'<svg style="transform:rotate({turn}deg)" ')
    ring = f',0 0 0 10px {t["halo"]}' if tap else ''
    lab = (f'<span style="font:700 14px Heebo,system-ui,sans-serif;white-space:nowrap;padding-inline-end:6px">{label}</span>' if label else '')
    return (f'<button aria-label="צד Kobi. סיבוב חזרה למבט מדרום" dir="rtl" style="position:absolute;left:{x}px;top:{y}px;height:44px;min-width:44px;{"width:118px;" if label else "width:44px;"}'
            f'border-radius:22px;border:0;background:{t["glass"]};color:{t["ink"]};display:flex;flex-direction:row-reverse;align-items:center;justify-content:{"space-between" if label else "center"};'
            f'gap:4px;padding:0 {9 if label else 0}px;opacity:{op};box-shadow:0 3px 10px rgba(8,18,36,.18){ring}">{ic}{lab}</button>')

def qdot(mode, x, y):
    """a quiet place (outside the chosen chip): 10 px dot at 45 percent, white ring, no name, never clustered; still tappable (44 hit)."""
    t = TOK[mode]
    return (f'<span style="position:absolute;left:{x - 5}px;top:{y - 5}px;width:10px;height:10px;border-radius:50%;background:{t["acc"]};opacity:.45;'
            f'box-shadow:0 0 0 1.5px {t["case"]}"></span>')

def strip(mode, phones, caps):
    """several phones side by side on one board, each with a caption (time in the move)."""
    t = TOK[mode]
    o = ['<div dir="rtl" style="display:flex;flex-direction:row;gap:48px;font-family:Heebo,system-ui,sans-serif;background:#F6F7F9;padding:0">']
    for ph, cap in zip(phones, caps):
        o.append(f'<div style="display:flex;flex-direction:column;gap:12px"><span style="height:44px;display:flex;align-items:center;font:700 20px Heebo,system-ui,sans-serif;color:#10161D">{cap}</span>{ph}</div>')
    o.append('</div>'); return ''.join(o)

def layer(url, dx=0, op=1):
    return f'<img src="{url}" alt="" style="position:absolute;left:{dx}px;top:0;width:{W}px;height:{H}px;display:block;opacity:{op}"/>'

# ---- boards ----
FONTS = '<link href="https://fonts.googleapis.com/css2?family=Heebo:wght@300;400;500;600;700;900&amp;display=swap" rel="stylesheet">'

def board(fname, title, body, w=W, h=H, lang='he'):
    html = f'''<!doctype html>
<html lang="{lang}">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
{FONTS}
<style>
body{{margin:0}}
button{{font-family:inherit;cursor:pointer}}
</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{
return {{}};
}}
}}
</script>
</body>
</html>
'''
    open(os.path.join(OUT, fname), 'w').write(html)

def boards():
    U = json.load(open(os.path.join(ASSETS, 'urls.json')))
    for f in os.listdir(ASSETS):  # not uploaded yet: the local file (preview only)
        if f.endswith('.jpg') and f not in U: U[f] = 'file://' + os.path.join(ASSETS, f)
    R = lambda win, mode: img(U[f'{win}-{mode}.jpg'])
    dkm = lambda m: f'{m / 1000:.1f} ק״מ'.replace('.0 ', ' ')
    pts = lambda n: lift_of(n)

    # SF1: today, a lift picked from the list: the camera moves, nothing on the map says which lift
    m = 'day'; i = R('kudebi', m) + mapsvg('kudebi', m)
    i += glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    i += liftsheet(m, 'Kudebi', 'רכבל כיסאות · 4.7 דק׳', 'פתוח', top=560)
    i += note('היום: המצלמה זזה לרכבל, אבל אין קו מודגש ואין שם. איזה מהקווים?', 196, 380, 170)
    board('SF1.dc.html', 'רכבל נבחר היום', phone(m, i))

    # SF2: proposed, day: the chosen lift is the only full-strength line, with its name at the top station
    i = R('kudebi', m) + mapsvg('kudebi', m, sel_lift='Kudebi', quiet=True)
    a, b = px('kudebi', pts('Kudebi')[0]), px('kudebi', pts('Kudebi')[-1])
    i += flag(m, b[0], b[1] - 4, 'Kudebi', 'chair')
    i += glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    i += liftsheet(m, 'Kudebi', 'רכבל כיסאות · 4.7 דק׳', 'פתוח', top=560)
    i += note('שם הרכבל בתחנה העליונה, בדגל מעל הקו. תמיד בשטח הפנוי, מעל הגיליון ב-12 לפחות.', 20, 396, 168)
    board('SF2.dc.html', 'רכבל נבחר, ההצעה, ביום', phone(m, i))

    # SF3: night, a far lift beyond the ridge (Truso): live model, frame clamped, the label flips inward
    m = 'night'; i = R('truso', m) + mapsvg('truso', m, sel_lift='Truso', quiet=True)
    a, b = px('truso', pts('Truso')[0]), px('truso', pts('Truso')[-1])
    top_end = a if a[1] < b[1] else b
    i += flag(m, top_end[0], top_end[1] + 2, 'Truso', 'gondola', anchor='above')
    i += glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    i += liftsheet(m, 'Truso', 'גונדולה · 8.7 דק׳', 'פתוח', top=560)
    i += note('קצה הדגם או הפס העליון קרובים: הדגל מתהפך אל מתחת לתחנה, ונשאר בתוך המסך.', 196, 230, 170)
    board('SF3.dc.html', 'רכבל רחוק, בלילה', phone(m, i))

    # SF4: English, long name, LTR
    m = 'day'; i = R('newg', m) + mapsvg('newg', m, sel_lift='New Goodaura', quiet=True)
    a, b = px('newg', pts('New Goodaura')[0]), px('newg', pts('New Goodaura')[-1])
    i += flag(m, b[0] - 30, b[1] - 4, 'New Goodaura', 'chair')
    i += glassbtn(m, ICO['backltr'], 16, 52, 'Back')
    i += liftsheet(m, 'New Goodaura', 'Chairlift · 4.2 min', 'Open', top=560, rtl=False)
    i += note_en('Long name: one line, 15 px, the pill grows; never cut. Near the screen edge it slides along the line, 16 px from the edge.', 18, 380, 186)
    board('SF4.dc.html', 'Selected lift, English', phone(m, i, rtl=False), lang='en')

    # ---- round 2 (Pini 13.12.2026): the Kobi card crosses to the Kobi side of the mountain ----
    cards = [('Tatra 1', 'blue', '3.2 ק״מ · כחול'), ('Kobi', 'blue', '2.9 ק״מ · כחול'), ('Soliko 1', 'blue', '2.8 ק״מ · כחול')]
    def runflag(win, key, mode, frac=.45):
        rs = runs_of(key)[0]; kp = max(rs[3], key=len); q = px(win, kp[int(len(kp) * frac)])
        return flag(mode, q[0], q[1] - 4, key, run=rs[2])

    # SF5: today, run shelf: Kobi card centred, the map keeps Tatra 1 lit and stays on the front
    m = 'day'
    i = R('tatra', m) + mapsvg('tatra', m, ghost_run='Tatra 1')
    i += toppill(m, 'הארוכים')
    i += shelf(m, cards, 1)
    i += note('היום: הכרטיס של Kobi באמצע, אבל המפה נשארת בחזית, על Tatra 1. Kobi בצד השני של ההר, ולא רואים אותו בכלל.', 20, 300, 180)
    board('SF5.dc.html', 'מדף המסלולים היום', phone(m, i))

    # SF6: the card settles on Kobi -> the view crosses to the Kobi side (three moments of one move)
    t = TOK[m]
    a1 = R('south', m) + mapsvg('south', m) + toppill(m, 'הארוכים') + shelf(m, cards, 1)
    a1 += note('הכרטיס של Kobi נעצר באמצע. Kobi מאחורי הרכס, אז המעבר לצד מתחיל מיד, בלי לחכות לנגיעה.', 196, 330, 176)
    a2 = layer(U['south-day.jpg'], -18, .5) + f'<div style="position:absolute;inset:0;opacity:.5;transform:translateX(-18px)">{mapsvg("south", m)}</div>' + layer(U['kobin-day.jpg'], 40, .5)
    a2 += f'<div style="position:absolute;inset:0;opacity:.5;transform:translateX(40px)">{mapsvg("kobin", m, sel_run="Kobi", quiet=True)}</div>'
    a2 += toppill(m, 'הארוכים') + shelf(m, cards, 1) + compass(m, turn=90, op=.6)
    a2 += note('המעבר שאושר לצד Kobi (450 מ״ש): החזית זזה 36 שמאלה ודוהה, הצד נכנס מימין. המצפן מופיע ומחוגו מסתובב חצי סיבוב. הגלולה והמדף לא זזים.', 196, 300, 176)
    a3 = R('kobin', m) + mapsvg('kobin', m, sel_run='Kobi', quiet=True) + runflag('kobin', 'Kobi', m)
    a3 += toppill(m, 'הארוכים') + shelf(m, cards, 1) + compass(m, label='צד Kobi')
    a3 += note('בצד של Kobi: המסלול דלוק והשם עליו, המצלמה מראה את כולו. ליד המצפן "צד Kobi" ל-3.5 שניות, ואז הוא מתקפל לעיגול.', 206, 300, 172)
    board('SF6.dc.html', 'המדף עובר לצד Kobi', strip(m, [phone(m, a1), phone(m, a2), phone(m, a3)],
          ['0 מ״ש · הכרטיס נעצר', '220 מ״ש · עוברים לצד', '450 מ״ש · בצד של Kobi']), w=3 * W + 96, h=H + 56)

    # SF7: on the Kobi side, and the ways back
    i = R('kobin', m) + mapsvg('kobin', m, sel_run='Kobi', quiet=True) + runflag('kobin', 'Kobi', m)
    i += toppill(m, 'הארוכים') + shelf(m, cards, 1) + compass(m, tap=True)
    i += note('נגיעה במצפן: חזרה לחזית באותה תנועה, הפוכה. Kobi נשאר בכרטיס; בחזית הקו שלו מציץ דלוק מעל הרכס, עם התג "צד Kobi" שמחזיר.', 70, 400, 190)
    i += note('החלקה לכרטיס של מסלול מהחזית: החזרה לחזית קורה לבד כשהכרטיס נעצר. סגירת המדף: נשארים בצד, כמו היום.', 214, 250, 166)
    board('SF7.dc.html', 'בצד של Kobi, והדרך חזרה', phone(m, i))

    # SF8: night, swiped on to Soliko 1: the reverse move, the front again, the compass gone
    m = 'night'
    i = R('south', m) + mapsvg('south', m, sel_run='Soliko 1', quiet=True) + runflag('south', 'Soliko 1', m, .5)
    i += toppill(m, 'הארוכים') + shelf(m, cards, 2)
    i += note('החלקת ל-Soliko 1 ועצרת: הסיבוב חוזר לחזית, המצפן נעלם, Soliko 1 נדלק. בזמן גרירה עוברים מעל Kobi בלי לעבור צד: רק עצירה מסובבת את ההר.', 196, 120, 176)
    board('SF8.dc.html', 'חזרה לחזית, בלילה', phone(m, i))

    # food
    F = food_items(); nv = sum(f['vil'] for f in F); nm = len(F) - nv
    # SF9: today, village tab: a fixed picture, the places at the edges cut off
    m = 'day'; t = TOK[m]
    i = R('village', m) + buildings_svg('village', m)
    for f in F:
        if f['vil']:
            x, y = px('village', f['m'])
            i += pin(m, x, y)
    i += (f'<div style="position:absolute;left:0;right:0;top:0;height:640px;box-shadow:inset 0 0 0 4px #D7322B;pointer-events:none"></div>'
          f'<span style="position:absolute;top:112px;inset-inline-end:16px;width:44px;height:44px;border-radius:22px;background:{t["glass"]};color:{t["ink"]};display:flex;align-items:center;justify-content:center">{ICO["hand"]}</span>')
    i += glassbtn(m, ICO['back'], 16, 52, 'חזרה')
    tabs = (f'<div style="display:flex;gap:0;border-bottom:1px solid {t["line"]}">'
            f'<span style="flex:1;text-align:center;padding:12px 0;font-weight:700;border-bottom:3px solid {t["acc"]}">בכפר · {nv}</span>'
            f'<span style="flex:1;text-align:center;padding:12px 0;color:{t["ink2"]}">על ההר · {nm}</span></div>')
    i += sheet(m, 630, f'<span style="font-size:22px;font-weight:700">אוכל ושתייה</span>{tabs}{foodrow(m, "Drunk Cherry", "בכפר", "120 מ׳")}')
    i += note('היום: "בכפר" הוא תמונה קבועה. אין גרירה, ומקומות בקצוות נחתכים.', 20, 470, 180)
    board('SF9.dc.html', 'אוכל בכפר היום', phone(m, i))

    # SF10: proposed: one movable map, every place; chips frame and filter, clusters when zoomed out
    i = R('foodall', m) + mapsvg('foodall', m, quiet=True)
    vx = [px('foodall', f['m']) for f in F if f['vil']]
    cxv = sum(p[0] for p in vx) / len(vx); cyv = sum(p[1] for p in vx) / len(vx)
    i += cluster(m, cxv, cyv, nv)
    for f in F:
        if not f['vil']:
            x, y = px('foodall', f['m']); i += pin(m, x, y, name=f['name'] if f['name'] in ('Green and White', 'Khada Hut') else None)
    i += glassbtn(m, ICO['back'], 16, 52, 'חזרה') + glassbtn(m, ICO['compass'], 16, 52, 'צפון למעלה', 'end')
    i += glassbtn(m, ICO['locate'], 16, 570, 'איפה אני', 'end')
    chips = f'<div style="display:flex;gap:8px">{chip(m, f"הכל · {len(F)}", True)}{chip(m, f"בכפר · {nv}")}{chip(m, f"על ההר · {nm}")}</div>'
    i += sheet(m, 630, f'<span style="font-size:22px;font-weight:700">אוכל ושתייה</span>{chips}{foodrow(m, "Drunk Cherry", "בכפר", "120 מ׳")}')
    i += note('מפה אחת שזזה, עם כל המקומות. כשההר רחוק, מקומות צפופים מתאחדים לעיגול עם מספר; נגיעה בו מתקרבת.', 20, 470, 186)
    board('SF10.dc.html', 'מפת אוכל אחת, הכל', phone(m, i))

    # SF11: chip "in the village" (round 2): the camera starts framed on the village, the map stays free
    i = R('village', m) + buildings_svg('village', m) + mapsvg('village', m, quiet=True)
    for kind, x, y, n, name in group([(px('village', f['m']), f['name']) for f in F if f['vil']]):
        i += cluster(m, x, y, n) if kind == 'c' else pin(m, x, y, name=name)
    i += glassbtn(m, ICO['back'], 16, 52, 'חזרה') + glassbtn(m, ICO['compass'], 16, 52, 'צפון למעלה', 'end')
    chips = f'<div style="display:flex;gap:8px">{chip(m, f"הכל · {len(F)}")}{chip(m, f"בכפר · {nv}", True)}{chip(m, f"על ההר · {nm}")}</div>'
    i += sheet(m, 630, f'<span style="font-size:22px;font-weight:700">אוכל ושתייה</span>{chips}{foodrow(m, "Drunk Cherry", "בכפר", "120 מ׳")}')
    i += note('"בכפר": המצלמה מתחילה על הכפר, אבל המפה חופשית: גוררים, מקרבים, מסובבים, כמו ב"הכל". במקום התמונה, שכבת הכפר החיה.', 20, 440, 186)
    board('SF11.dc.html', 'מפת אוכל אחת, בכפר', phone(m, i))

    # SF11B: the same chip after a pan up the mountain: the village in focus, the rest quiet (recommended)
    i = R('vilmid', m) + mapsvg('vilmid', m, quiet=True)
    for f in F:
        if not f['vil']:
            x, y = px('vilmid', f['m'])
            if 8 < x < W - 8 and 96 < y < 616: i += qdot(m, x, y)
    for kind, x, y, n, name in group([(px('vilmid', f['m']), f['name']) for f in F if f['vil']]):
        i += cluster(m, x, y, n) if kind == 'c' else pin(m, x, y, name=name)
    i += glassbtn(m, ICO['back'], 16, 52, 'חזרה') + glassbtn(m, ICO['compass'], 16, 52, 'צפון למעלה', 'end')
    i += sheet(m, 630, f'<span style="font-size:22px;font-weight:700">אוכל ושתייה</span>{chips}{foodrow(m, "Drunk Cherry", "בכפר", "120 מ׳")}')
    i += note('גררת למעלה, הצ׳יפ עדיין "בכפר": מקומות הכפר בפוקוס (סיכות, שמות, עיגולים עם מספר). מקומות ההר נקודות קטנות ושקטות, בלי שם; נגיעה בנקודה עדיין פותחת את הכרטיס שלה.', 196, 150, 180)
    board('SF11B.dc.html', 'בכפר, אחרי גרירה: הכפר בפוקוס', phone(m, i))

    # SF11C: alternative: a soft veil outside the village
    vb = [px('vilmid', P(g)) for g in ([42.4600, 44.4790], [42.4735, 44.4960])]
    x0, x1 = sorted([vb[0][0], vb[1][0]]); y0, y1 = sorted([vb[0][1], vb[1][1]])
    i = R('vilmid', m) + mapsvg('vilmid', m, quiet=True)
    for f in F:
        x, y = px('vilmid', f['m'])
        if not f['vil'] and 8 < x < W - 8 and 96 < y < 616: i += pin(m, x, y)
    i += (f'<svg width="{W}" height="{H}" style="position:absolute;left:0;top:0" aria-hidden="true"><defs><mask id="vm"><rect width="{W}" height="{H}" fill="#fff"/>'
          f'<rect x="{x0 - 14}" y="{y0 - 14}" width="{x1 - x0 + 28}" height="{y1 - y0 + 28}" rx="40" fill="#000"/></mask><filter id="vb"><feGaussianBlur stdDeviation="10"/></filter></defs>'
          f'<rect width="{W}" height="{H}" fill="{TOK[m]["bg"]}" opacity=".78" mask="url(#vm)" filter="url(#vb)"/></svg>')
    for kind, x, y, n, name in group([(px('vilmid', f['m']), f['name']) for f in F if f['vil']]):
        i += cluster(m, x, y, n) if kind == 'c' else pin(m, x, y, name=name)
    i += glassbtn(m, ICO['back'], 16, 52, 'חזרה') + glassbtn(m, ICO['compass'], 16, 52, 'צפון למעלה', 'end')
    i += sheet(m, 630, f'<span style="font-size:22px;font-weight:700">אוכל ושתייה</span>{chips}{foodrow(m, "Drunk Cherry", "בכפר", "120 מ׳")}')
    i += note('חלופה: מסך רך מחוץ לכפר. פחות טוב: מכסה את ההר עצמו (הרכבלים, המסלולים), וגבול הכפר צריך צורה שאין בנתונים.', 196, 150, 180)
    board('SF11C.dc.html', 'חלופה: מסך מחוץ לכפר', phone(m, i))

    # SF12: night, a place chosen: pin grows with its name, the sheet becomes the card
    m = 'night'; t = TOK[m]
    i = R('village', m) + buildings_svg('village', m) + mapsvg('village', m, quiet=True)
    for f in F:
        if not f['vil']: continue
        x, y = px('village', f['m'])
        if f['name'] == 'Drunk Cherry': sx, sy = x, y; continue
        i += pin(m, x, y, dim=True)
    i += pin(m, sx, sy, name='Drunk Cherry', sel=True)
    i += glassbtn(m, ICO['back'], 16, 52, 'חזרה') + glassbtn(m, ICO['compass'], 16, 52, 'צפון למעלה', 'end')
    btn = lambda s, p=False: (f'<button style="height:48px;padding:0 20px;border-radius:24px;border:{0 if p else "1.5px solid " + t["line"]};'
                              f'background:{t["acc"] if p else "transparent"};color:{t["onacc"] if p else t["ink"]};font:700 16px Heebo,system-ui,sans-serif">{s}</button>')
    card = (f'<div style="display:flex;align-items:center;gap:10px"><div style="flex:1;display:flex;flex-direction:column;gap:2px">'
            f'<span style="font-size:24px;font-weight:700">Drunk Cherry</span><span style="font-size:15px;color:{t["ink2"]}">בר · בכפר · 120 מ׳</span></div>'
            f'<button aria-label="סגירה" style="width:44px;height:44px;border-radius:22px;border:0;background:transparent;color:{t["ink2"]};display:flex;align-items:center;justify-content:center;padding:0">{ICO["close"]}</button></div>'
            f'<div style="display:flex;gap:10px">{btn("ניווט", True)}{btn("שיתוף")}</div>')
    i += sheet(m, 668, card)
    i += note('מקום נבחר: כמו היום (FM). הסיכה גדלה עם השם, השאר מתעמעמים, הגיליון הופך לכרטיס.', 196, 140, 170)
    board('SF12.dc.html', 'מקום נבחר, בלילה', phone(m, i))

    # SF13: English, chip "Mountain" (round 2: the same focus rule; the village places are quiet dots)
    m = 'day'
    i = R('foodall', m) + mapsvg('foodall', m, quiet=True)
    for f in F:
        x, y = px('foodall', f['m'])
        if f['vil']: i += qdot(m, x, y)
    for f in F:
        if not f['vil']:
            x, y = px('foodall', f['m']); i += pin(m, x, y, name=f['name'] if f['name'] in ('Green and White', 'Khada Hut') else None)
    i += glassbtn(m, ICO['backltr'], 16, 52, 'Back') + glassbtn(m, ICO['compass'], 16, 52, 'North up', 'end')
    chips = f'<div style="display:flex;gap:8px">{chip(m, f"All · {len(F)}")}{chip(m, f"Village · {nv}")}{chip(m, f"Mountain · {nm}", True)}</div>'
    i += sheet(m, 630, f'<span style="font-size:22px;font-weight:700">Food and drink</span>{chips}{foodrow(m, "Green and White", "On the mountain", "2.4 km")}')
    i += note_en('"Mountain": the mountain places in focus, the village ones quiet dots; the map stays free. English chips fit at 390 with the short labels.', 18, 150, 190)
    board('SF13.dc.html', 'One food map, English', phone(m, i, rtl=False), lang='en')
    print('food: village', nv, 'mountain', nm)

if __name__ == '__main__':
    if sys.argv[1] == 'reliefs': reliefs(sys.argv[2:] or None)
    else: boards()
