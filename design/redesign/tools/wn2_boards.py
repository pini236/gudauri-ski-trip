#!/usr/bin/env python3
"""Round 2 of "new this season" (brief docs/handoff/2026-12-13-whats-new-design-2/BRIEF.md, designer D1).
Canvas page `new`, boards WN00-WN16 in design/redesign/canvas2/project/, replacing round 1 in place.
Every screen is built from the approved app kit (the painted mountain, top pill, run shelf, run card, menu tiles),
so a board and a real screen are the same product. Design only, nothing is built.

THE LINES OF THE NEW RUNS ON THESE BOARDS ARE MOCK (accuracy rule 1 is not lifted):
  Tatra 3        the mean of our own Tatra 1 and Tatra 2 (MTA: it shares both ends and runs between them)
  Kobi 3         OSM way 1453864134 (research/new-runs/kobi-track-osm.json), an unproven candidate
  New Goodaura 3 no course: a corridor along the New Goodaura chair, whose two stations are its ends (MTA catalogue)
  Kobi 2         no course and no corridor: a flag at the Kobi top station only
They are drawn in the "approximate route" look (beads on a soft band), never as a measured line.

Usage: python3 design/redesign/tools/wn2_boards.py [--preview <out dir> <dir with <asset id>.jpg>]"""
import os, sys, json, re, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rc_boards as RC
import sv_boards as SV
from sv_boards import SL, DK, UX, ic, PROJ, PB, G4, P, T0
from peak_boards import VH, pic, both, svg, tag, sign, HEX
from v56_boards import top
import gap3_boards as G3
import kb_boards as KB
VK = KB.VK
MB = G4.MB
PAGE = 'new'
PAGE_NAME = 'חדש העונה, סבב 2 (13.12)'
ROOT = P.ROOT
_pj = json.load(open(os.path.join(ROOT, 'site/data/terrain.json')))['proj']
_kx = 111320 * math.cos(math.radians(_pj['lat0']))
EN = lambda g: ((g[1] - _pj['lon0']) * _kx, (g[0] - _pj['lat0']) * 111320)
LAMP, ICE = '#FFD98A', '#8FD0FF'

WCSS = """
.H .wnf{position:absolute;transform:translate(-27%,-100%);pointer-events:none}
.H .wnf svg{display:block;overflow:visible}
.H .pl{stroke:var(--ink)}.H .pn{fill:var(--acc);transform-origin:5px 6px}.H .wnf .pn{stroke:var(--halo);stroke-width:1.3;paint-order:stroke}.H .fch .pl,.H .ntl .pl,.H .dsc h2 .pl{stroke:var(--acc)}
.H .sn{fill:#fff}.H .night .sn{fill:#C9D8EE}
@keyframes wnPl{0%{transform:translate(-27%,-100%) translateY(-22px);opacity:0}4%{transform:translate(-27%,-100%) translateY(3px);opacity:1}7%,93%{transform:translate(-27%,-100%);opacity:1}100%{transform:translate(-27%,-100%);opacity:0}}
@keyframes wnFu{0%,4%{transform:scaleX(.1)}9%{transform:scaleX(1.18) skewY(-6deg)}13%{transform:scaleX(.94) skewY(4deg)}18%,100%{transform:none}}
@keyframes wnIn{0%,3%{opacity:0;transform:translate(-50%,-50%) scale(.9)}9%,93%{opacity:1;transform:translate(-50%,-50%)}100%{opacity:0;transform:translate(-50%,-50%)}}
@keyframes wnUp{0%,58%{transform:translateY(130%)}66%,94%{transform:none;opacity:1}100%{transform:none;opacity:0}}
.H .wnf.an{animation:wnPl 9s cubic-bezier(.3,1.3,.5,1) var(--d,0s) infinite both}
.H .wnf.an .pn{animation:wnFu 9s ease-out var(--d,0s) infinite both}
.H .tag.an{animation:wnIn 9s ease-out var(--d,0s) infinite both}
.H .wnup{animation:wnUp 9s cubic-bezier(.2,.8,.2,1) infinite both}
@media (prefers-reduced-motion:reduce){.H .wnf.an,.H .wnf.an .pn,.H .tag.an,.H .wnup{animation:none}}
.H .tag .fg{display:inline-flex;margin-inline-end:1px}.H .tag small{font-weight:500;color:var(--ink2);font-size:11px;margin-inline-start:2px}
.H .sgn.nw{display:inline-flex;align-items:center;justify-content:center}
.H .fch{display:inline-flex;align-items:center;gap:4px;height:22px;padding:0 9px 0 7px;border-radius:11px;background:color-mix(in srgb,var(--acc) 14%,transparent);color:var(--acc);font-size:12.5px;font-weight:700;white-space:nowrap}
.H .prf .cap{position:absolute;left:50%;top:24px;transform:translateX(-50%);height:28px;padding:0 12px;border-radius:14px;background:var(--glass);border:1px solid var(--line);font-size:12.5px;font-weight:700;display:flex;align-items:center;gap:6px;white-space:nowrap;box-shadow:0 4px 12px rgba(10,25,45,.12)}
.H .flm.wait{background:none;border:1px solid var(--line);color:var(--ink2);font-weight:500;font-size:15px}
.H .flm.wait b{color:var(--ink);font-weight:700}
.H .src{font-size:12px;color:var(--ink2);display:inline-flex;align-items:center;gap:5px;min-height:44px;align-self:center}
.H .src u{text-decoration:underline;text-underline-offset:3px}
.H .dsc{position:absolute;left:12px;right:12px;bottom:14px;border-radius:28px;padding:16px 16px 14px;box-sizing:border-box;display:flex;flex-direction:column;gap:14px}
.H .dsc h2{margin:0;font-size:24px;font-weight:700;line-height:1.1;display:flex;align-items:center;gap:10px}
.H .dsc h2 span{font-weight:300;font-variant-numeric:tabular-nums;direction:ltr}
.H .dsc .it{display:grid;grid-template-columns:repeat(3,1fr);gap:8px}
.H .dsc .it div{height:58px;border-radius:18px;background:var(--tile,rgba(255,255,255,.5));border:1px solid var(--line);display:flex;flex-direction:column;justify-content:center;padding:0 11px;gap:2px;min-width:0}
.H .dsc .it b{font-size:14px;font-weight:700;white-space:nowrap;display:flex;align-items:center;gap:6px}
.H .dsc .it span{font-size:11.5px;color:var(--ink2);white-space:nowrap}
.H .dsc .go{display:flex;gap:8px}.H .dsc .go .flm{flex:1}.H .dsc .go .flm.sec2{flex:none;padding:0 20px;font-weight:500}
.H .ntl{display:grid;grid-template-columns:auto 1fr auto;border-radius:22px;border:1px solid color-mix(in srgb,var(--acc) 34%,transparent);background:color-mix(in srgb,var(--acc) 9%,var(--tile,transparent));min-height:72px;padding:0 14px;align-items:center;gap:12px;text-align:start}
.H .ntl .tt{font-size:16.5px;font-weight:700}.H .ntl .ts{font-size:12.5px;color:var(--ink2)}
.H .ntl .n{margin-inline-start:auto;font-size:34px;font-weight:300;line-height:1;color:var(--acc);font-variant-numeric:tabular-nums}
.H .kn{display:grid;grid-template-columns:1fr 1fr;gap:10px}
.H .kn div{height:92px;border-radius:22px;background:var(--tile,rgba(255,255,255,.5));border:1px solid var(--line);padding:0 14px;display:flex;flex-direction:column;justify-content:center;gap:3px;min-width:0}
.H .kn b{font-size:25px;font-weight:300;line-height:1.05;font-variant-numeric:tabular-nums}
.H .kn .tt{font-size:13.5px;font-weight:700;white-space:nowrap}.H .kn .ts{font-size:12px;color:var(--ink2);white-space:nowrap}
.H .shc{position:absolute;left:35px;top:118px;width:320px;height:400px;border-radius:26px;overflow:hidden;box-shadow:0 24px 60px rgba(4,12,30,.45);background:#0B1220}
.H .shc .cp{position:absolute;left:0;right:0;bottom:0;padding:54px 20px 18px;background:linear-gradient(180deg,transparent,rgba(6,12,26,.86) 46%);color:#fff;display:flex;flex-direction:column;gap:6px}
.H .shc .cp b{font-size:38px;font-weight:700;line-height:1;direction:ltr;text-align:end}
.H .shc .cp span{font-size:14px;opacity:.9}
.H .mk{position:absolute;display:flex;flex-direction:column;gap:10px}
.H .mk h3{margin:0;font-size:13px;font-weight:700;color:var(--ink2)}
.H .mk .rw{display:flex;align-items:center;gap:16px;flex-wrap:wrap}
.H .mk .bx{border-radius:22px;padding:14px 16px;display:flex;align-items:center;gap:12px}
"""
MB.CSS = MB.CSS + WCSS

# ---------------------------------------------------------------- geometry (mock lines, see the module docstring)
def resample(q, n=90):
    q = np.asarray(q, dtype=float); c = np.concatenate([[0], np.cumsum(np.hypot(np.diff(q[:, 0]), np.diff(q[:, 1])))])
    t = np.linspace(0, c[-1], n); return np.stack([np.interp(t, c, q[:, 0]), np.interp(t, c, q[:, 1])], 1)

_a, _b = resample(P.run_path(VH, 'Tatra 1')['q']), resample(P.run_path(VH, 'Tatra 2')['q'])
T3 = ((_a + _b) / 2).tolist()
_k = json.load(open(os.path.join(ROOT, 'research/new-runs/kobi-track-osm.json')))['g']
K3 = [EN(g) for g in _k]
NGL = P.flift('New Goodaura')['pts']; SPL = P.flift('Snow Park')['pts']; KBL = P.flift('Kobi')['pts']
NG3 = resample(NGL, 30).tolist()
elev = lambda p: float(P.elev(*p)) if hasattr(P, 'elev') else 0

def proj(V, pts):
    x, y, vis, z, q = P.project(V, pts, step=10); return x, y, vis

def chunks(V, pts):
    x, y, vis = proj(V, pts); return P.chunks(x, y, vis)

def along(V, pts, f):
    x, y, vis = proj(V, pts); i = int(f * (len(x) - 1)); return float(x[i]), float(y[i])

def beads(V, pts, mode, color='blue', lit=True, gap=9.5, w=4.4, band=True):
    """the approximate route: planted poles (beads) on a soft band. Never a continuous line."""
    c = P.PAL[mode][color]; case = P.PAL[mode]['case']; o = ''
    for ch in chunks(V, pts):
        d = P.pathd(ch)
        if band: o += f'<path d="{d}" stroke="{c}" stroke-width="{15 if lit else 10}" opacity="{.22 if lit else .13}" stroke-linecap="round" fill="none"/>'
        o += (f'<path d="{d}" stroke="{case}" stroke-width="{w + 2.6}" stroke-dasharray="0.1 {gap}" stroke-linecap="round" fill="none"/>'
              f'<path d="{d}" stroke="{c}" stroke-width="{w}" stroke-dasharray="0.1 {gap}" stroke-linecap="round" fill="none"/>')
    return o

def corridor(V, pts, mode, c=None, w=20, op=.24):
    """a corridor only (ends known, course unknown): a soft band and two open end rings"""
    c = c or P.PAL[mode]['blue']; case = P.PAL[mode]['case']; o = ''
    for ch in chunks(V, pts): o += f'<path d="{P.pathd(ch)}" stroke="{c}" stroke-width="{w}" opacity="{op}" stroke-linecap="round" fill="none"/>'
    for f in (0, 1):
        x, y = along(V, pts, f); o += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4.6" fill="{case}" stroke="{c}" stroke-width="2.6"/>'
    return o

def solid(V, pts, mode, color='blue', w=4.2):
    c = P.PAL[mode][color]; o = ''
    for ch in chunks(V, pts):
        d = P.pathd(ch); o += f'<path d="{d}" stroke="{c}" stroke-width="{w * 4}" opacity=".22" fill="none"/><path d="{d}" stroke="{P.PAL[mode]["case"]}" stroke-width="{w + 2.4}" fill="none"/><path d="{d}" stroke="{c}" stroke-width="{w}" fill="none"/>'
    return o

def runline(V, key, mode, extra=''):
    o = ''
    for ch in P.all_chunks(V, key): o += extra.replace('{d}', P.pathd(ch))
    return o

# ---------------------------------------------------------------- the mark: a flag planted on the mountain
P_FLAG = '<path d="M7 21V4"/><path d="M7.600 4.600 18.500 8.600 7.600 12.600z" fill="currentColor"/>'
P_GUN = '<circle cx="8.500" cy="9" r="4.300"/><path d="M8.500 13.300V21M5 21h7"/><path d="M15 6.300l3.500-1.800M15.800 9h4M15 11.700l3.500 1.800"/>'
P_TBAR = '<path d="M3 6.500 21 4"/><path d="M12 5.300V15M7.500 15h9"/><path d="M8 19.500h.01M16 19.500h.01"/>'
P_CARPET = '<path d="M3 18 21 10M3 18v2.500L21 12.500V10"/><path d="M5 12.500 19 6.300"/><circle cx="11" cy="11.500" r="1.500"/>'
P_CAM = '<rect x="3" y="7" width="13" height="10" rx="2.500"/><path d="m16 10.500 5-2.500v8l-5-2.500z"/>'
P_EXT = '<path d="M14 5h5v5M19 5l-8 8"/><path d="M11 6H7a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h9a2 2 0 0 0 2-2v-4"/>'
P_SHLD = '<path d="M12 3 5 6v5.500c0 4.300 2.900 7.700 7 9.500 4.100-1.800 7-5.200 7-9.500V6z"/><path d="m9 12 2.200 2.200L15 10.500"/>'

def flag(s=1.0, snow=True, color=None):
    """pole, pennant and the snow it stands in; s=1 is 16 x 22"""
    pn = f' style="fill:{color}"' if color else ''
    return (f'<svg width="{16 * s:.0f}" height="{22 * s:.0f}" viewBox="0 0 16 22" fill="none" aria-hidden="true">'
            + ('<ellipse class="sn" cx="5" cy="20.300" rx="4.600" ry="1.700"/>' if snow else '')
            + f'<path class="pl" d="M5 20V2.500" stroke-width="1.900" stroke-linecap="round"/><path class="pn"{pn} d="M5.900 2.600 15 6 5.900 9.600z" stroke-linejoin="round"/></svg>')

def mflag(x, y, s=1.25, an=None, top0=0):
    a = f' an" style="left: {x:.0f}px; top: {y + top0:.0f}px; --d: {an}s' if an is not None else f'" style="left: {x:.0f}px; top: {y + top0:.0f}px'
    return f'<span class="wnf{a}">{flag(s)}</span>'

def ntag(x, y, name, sub=None, an=None, top0=0, col=None):
    d = f'; --d: {an}s' if an is not None else ''
    dot = f'<i style="background: {col}"></i>' if col else f'<span class="fg">{flag(.62, snow=False)}</span>'
    return (f'<div class="tag{" an" if an is not None else ""}" style="left: {x:.0f}px; top: {y + top0:.0f}px{d}">{dot}{name}'
            + (f'<small dir="rtl">{sub}</small>' if sub else '') + '</div>')

def plate(color='blue', big=False):
    """the piste sign of a run with no number yet: the colour plate carries the flag"""
    return f'<span class="sgn nw{" big" if big else ""}" style="background: {HEX[color]}">{flag(.72 if big else .56, snow=False, color="#fff").replace("class=\"pl\"", "stroke=\"#fff\"").replace("class=\"pn\"", "")}</span>'

fchip = lambda t='חדש': f'<span class="fch">{flag(.56, snow=False)}{t}</span>'

# ---------------------------------------------------------------- the mountain under each stop
def veil(mode, k=1):
    return '<rect width="390" height="844" fill="%s"/>' % (f'rgba(40,62,110,{.24 * k:.2f})' if mode == 'day' else f'rgba(2,6,18,{.34 * k:.2f})')

def mount(fn, extra='', light=None):
    """a staged mountain (under the shelf or the card): fn(mode) is the lit layer"""
    def lay(mode, lt):
        return P.details(VH, mode, lt) + svg(VH, veil(mode)) + P.runs_svg(VH, mode, 'ghost', glow=False) + P.lifts_svg(VH, mode, lt, dim=True) + svg(VH, fn(mode))
    pc = pic('hero', top=T0) if not light else pic('hero', light, 'night', top=T0)
    return SL.stage(pc + both(lay, top=T0) + extra)

def rest_layer(mode):
    """what stays on the mountain all season: the new courses, quiet"""
    return beads(VH, T3, mode, lit=False, w=3.4, gap=8) + corridor(VH, NG3, mode, w=12, op=.2)

X3, Y3 = along(VH, T3, .25); XT, YT = along(VH, T3, .2); XN, YN = along(VH, NG3, 1); XS, YS = along(VH, resample(SPL, 20).tolist(), .5)
XK, YK = KB.kobi_xy() if hasattr(KB, 'kobi_xy') else (200, 120)

# ---------------------------------------------------------------- the shelf of what is new (the run shelf's own parts)
STOPS = [  # key, tick colour, kind
    ('t3', 'var(--blue)', 30), ('k3', 'var(--blue)', 30), ('tb', 'var(--ink)', 24), ('cp', 'var(--ink)', 18), ('ng', LAMP, 24), ('sn', ICE, 24),
    ('k2', 'color-mix(in srgb,var(--blue) 55%,transparent)', 14), ('g3', 'color-mix(in srgb,var(--blue) 55%,transparent)', 14), ('kn', 'var(--ink2)', 9)]
TXT = {
 'he': dict(lens='חדש העונה', n='6 חידושים', of='%d מתוך 6', also='גם במפה עכשיו', chips=['חדש העונה', 'גלישת לילה', 'שלג מלאכותי', 'לפי קושי', 'הארוכים'],
            km='ק״מ', m='מ׳', approx='תוואי משוער', drop='מ׳ ירידה',
            t3=('מסלול כחול חדש', '536 מ׳ ירידה · תוואי משוער'), k3=('מסלול כחול חדש · צד <bdi>Kobi</bdi>', '438 מ׳ ירידה · תוואי משוער'),
            tb=('2', 'מעליות גרירה', 'חדשות באזור הסנופארק', '1.4 ק״מ יחד · המיקום בפתיחת העונה'), cp=('200', 'מ׳', 'מסוע מקורה חדש', 'אזור הסנופארק'),
            ng=('2', 'מסלולים מוארים', 'גלישת לילה ב-<bdi>New Goodaura</bdi>', 'השעות יפורסמו בפתיחת העונה'), sn=('12.5', 'ק״מ', 'שלג מלאכותי · 7.5 ק״מ חדשים', '75 תותחים · 7 מסלולים')),
 'en': dict(lens='New this season', n='6 new', of='%d of 6', also='Now on the map', chips=['New this season', 'Night skiing', 'Snowmaking', 'By difficulty', 'Longest'],
            km='km', m='m', approx='approximate route', drop='m drop',
            t3=('New blue run', '536 m drop · approximate route'), k3=('New blue run · Kobi side', '438 m drop · approximate route'),
            tb=('2', 'T-bars', 'New in the Snowpark area', '1.4 km together · position at the opening'), cp=('200', 'm', 'New covered carpet', 'Snowpark area'),
            ng=('2', 'lit runs', 'Night skiing on New Goodaura', 'Hours come with the opening'), sn=('12.5', 'km', 'Snowmaking · 7.5 km new', '75 guns · 7 runs')),
}
ONL = {0: ('var(--acc)', 'var(--onacc)'), 1: (LAMP, '#3B2A00'), 2: ('#DDF0FF', '#0B4A7A')}
CHI = [P_FLAG, UX.P_MOON, P_GUN, SV.P_MTN, SV.P_RUL]

def chips(on=0, L='he'):
    o = ''
    for n, t in enumerate(TXT[L]['chips']):
        st = ' style="background: %s; color: %s"' % ONL[n] if n == on else ''
        o += '<span class="ch2%s"%s>%s%s</span>' % (' on' if n == on else '', st, ic(CHI[n], 16, 1.9), t)
    return '<div class="chipr" style="position: absolute; right: 12px; left: 12px; bottom: 202px; gap: 7px">%s</div>' % o

def strip(cur, items=None):
    items = items or STOPS; o = ''; x = 4
    for n, (k, c, h) in enumerate(items):
        if k in ('tb', 'ng', 'k2', 'kn'): x += 10
        o += f'<i class="{"c" if n == cur else ""}" style="left: {x}px; height: {h}px; background: {c}"></i>' + (f'<u style="left: {x - 1}px"></u>' if n == cur else '')
        x += 15
    return f'<div class="tk2">{o}</div>'

def label(a, b, p):
    return '<div class="l">%s%s<span class="p">%s</span></div>' % (a, (' <span>· %s</span>' % b) if b else '', p)

def minishape(pts, color='blue', w=40, h=110, bead=True):
    q = np.asarray(pts); e, n = q[:, 0], q[:, 1]; s = min((w - 10) / max(np.ptp(e), 1), (h - 12) / max(np.ptp(n), 1))
    xs = w / 2 + (e - e.mean()) * s; ys = h / 2 - (n - n.mean()) * s
    d = 'M' + ' '.join('%.1f %.1f' % p for p in zip(xs, ys))
    da = ' stroke-dasharray="0.1 7"' if bead else ''
    return f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}" fill="none" aria-hidden="true"><path d="{d}" stroke="{HEX[color]}" stroke-width="{4 if bead else 3}" stroke-linecap="round" stroke-linejoin="round"{da}/></svg>'

def vcard(left, on, shape, tint, head, num, unit, cap, foot, capc='var(--acc)'):
    return ('<div class="vcd glass" style="left: %dpx;%s"><span class="vshape" style="background: color-mix(in srgb, %s 12%%, transparent)">%s</span><span class="vmain">'
            '<span style="display: flex; align-items: center; gap: 8px">%s</span>'
            '<span><span class="vnum">%s%s</span><span class="vcap" style="display: block; margin-top: 3px; color: %s">%s</span></span>'
            '<span class="vfoot">%s</span></span></div>'
            % (left, '' if on else ' opacity: .7;', tint, shape, head, ('<small>%s</small>' % unit) if unit else '', num, capc, cap, foot))

nm = lambda s, f=True: '%s<b style="font-size: 17px; direction: ltr; white-space: nowrap">%s</b>' % (plate() if f else '', s)
big = lambda p, c='var(--ink)': '<span style="color: %s">%s</span>' % (c, ic(p, 30, 1.7))

def card(k, left, on, L='he'):
    T = TXT[L]
    if k == 't3': return vcard(left, on, minishape(T3), HEX['blue'], nm('Tatra 3'), '3.0', T['km'], *T['t3'])
    if k == 'k3': return vcard(left, on, minishape(K3), HEX['blue'], nm('Kobi 3'), '3.0', T['km'], *T['k3'])
    if k == 'tb': return vcard(left, on, big(P_TBAR), 'var(--ink)', flag(.8, snow=False) + '<b style="font-size: 17px; white-space: nowrap">%s</b>' % ('Snowpark' if L == 'en' else 'סנופארק'), T['tb'][0], T['tb'][1], T['tb'][2], T['tb'][3])
    if k == 'cp': return vcard(left, on, big(P_CARPET), 'var(--ink)', flag(.8, snow=False) + '<b style="font-size: 17px; white-space: nowrap">%s</b>' % ('Snowpark' if L == 'en' else 'סנופארק'), T['cp'][0], T['cp'][1], T['cp'][2], T['cp'][3])
    if k == 'ng': return vcard(left, on, big(UX.P_MOON, LAMP), '#16233F', flag(.8, snow=False) + '<b style="font-size: 17px; white-space: nowrap">%s</b>' % ('Night' if L == 'en' else 'לילה'), T['ng'][0], T['ng'][1], T['ng'][2], T['ng'][3])
    if k == 'sn': return vcard(left, on, big(P_GUN, '#2A8FD8'), '#2A8FD8', flag(.8, snow=False) + '<b style="font-size: 17px; white-space: nowrap">%s</b>' % ('Snow' if L == 'en' else 'שלג'), T['sn'][0], T['sn'][1], T['sn'][2], T['sn'][3])

def cards(i, L='he'):
    keys = [s[0] for s in STOPS]; pos = ((i - 1, 330), (i, 79), (i + 1, -172)) if L == 'he' else ((i - 1, -172), (i, 79), (i + 1, 330))
    return ''.join(card(keys[n], left, n == i, L) or '' for n, left in pos if 0 <= n < 6)

def shelf(i, L='he', on=0, lab=None, st=None, cds=None):
    T = TXT[L]
    b = '<div class="sp2 glass">%s%s</div>' % (lab or label(T['lens'], T['n'], T['of'] % (i + 1)), st or strip(i))
    return b + chips(on, L) + (cds if cds is not None else cards(i, L))

TOPPRE = lambda: KB.HN.season_top()

# ---------------------------------------------------------------- the run card of a new run
def nprofile(L='he', top_m='2,707', bot_m='2,171', color='var(--blue)'):
    rtl = L == 'he'; fx = (lambda x: 326 - x) if rtl else (lambda x: x)
    a, b = (fx(4), 10), (fx(322), 86)
    o = f'<path d="M{a[0]} {a[1]} L{b[0]} {b[1]} L{b[0]} 96 L{a[0]} 96Z" fill="{color}" opacity=".07"/>'
    o += f'<path d="M{a[0]} {a[1]} L{b[0]} {b[1]}" stroke="var(--paper,#fff)" stroke-width="8" stroke-dasharray="0.1 13" stroke-linecap="round"/><path d="M{a[0]} {a[1]} L{b[0]} {b[1]}" stroke="{color}" stroke-width="5" stroke-dasharray="0.1 13" stroke-linecap="round" opacity=".55"/>'
    for p in (a, b): o += f'<circle cx="{p[0]}" cy="{p[1]}" r="5.500" fill="var(--paper,#fff)" stroke="{color}" stroke-width="3"/>'
    for xk in (54, 108, 163, 217, 272): o += '<path d="M%.1f 96v-5" stroke="var(--ink2)" stroke-width="1.2" opacity=".6"/>' % fx(xk)
    h = '<svg width="318" height="94" viewBox="0 0 326 96" preserveAspectRatio="none" aria-hidden="true">%s</svg>' % o
    s, e = ('right', 'left') if rtl else ('left', 'right'); u = 'מ׳' if rtl else 'm'
    h += f'<span class="el" style="{s}: 16px; top: 2px">{top_m} {u}</span><span class="el" style="{e}: 16px; top: 62px">{bot_m} {u}</span>'
    h += '<span class="cap">%s</span>' % ('הפרופיל יתעדכן בפתיחת העונה' if rtl else 'The profile comes with the opening')
    return '<div class="prf">%s</div>' % h

RUNS = {'Tatra 3': dict(way='Goodaura ↓ Shino', drop='536', deg='10°', top='2,707', bot='2,171', new=True),
        'Kobi 3': dict(way='Kobi ↓ Kobi', drop='438', deg='8°', top='2,950', bot='2,512', new=True)}

def nhead(run, L='he'):
    R = RUNS[run]; d = 'כחול · קל' if L == 'he' else 'Blue · easy'
    return ('<div class="rhd">%s<span style="min-width: 0"><span style="display: flex; align-items: center; gap: 8px"><span class="nm">%s</span>%s</span>'
            '<span class="sb"><span class="dch"><i style="background: var(--blue)"></i>%s</span><bdi dir="ltr">%s</bdi></span></span>'
            '<button class="rnd" aria-label="%s" style="margin-inline-start: auto">%s</button></div>'
            % (plate(big=True), run, fchip('חדש' if L == 'he' else 'New'), d, R['way'], 'שיתוף' if L == 'he' else 'Share', ic(G3.P_SHARE, 20)))

def nstats(run, L='he'):
    R = RUNS[run]; T = (('ק״מ', 'אורך, לפי MTA'), ('מ׳', 'ירידה'), 'שיפוע ממוצע') if L == 'he' else (('km', 'long, per MTA'), ('m', 'drop'), 'average slope')
    return ('<div class="rst"><div><b>3.0<small>%s</small></b><span>%s</span></div><div><b>%s<small>%s</small></b><span>%s</span></div><div><b>%s</b><span>%s</span></div></div>'
            % (T[0][0], T[0][1], R['drop'], T[1][0], T[1][1], R['deg'], T[2]))

def nfilm(L='he'):
    return '<button class="flm wait" disabled>%s <b>%s</b> · %s</button>' % (ic(RC.P_PLAY, 17, 2, 'currentColor'), *(('טיסה מעל המסלול', 'בפתיחת העונה') if L == 'he' else ('Fly over the run', 'at the opening')))

def nmore(L='he'):
    t = ('התנאים במסלול', 'רוח 12 קמ״ש · סרטונים אחרי הפתיחה') if L == 'he' else ('Conditions on the run', 'wind 12 km/h · videos after the opening')
    return ('<button class="mor"><span class="vth" style="margin: 0 4px; background: none; border-color: var(--line); color: var(--ink); width: 58px"><bdi style="font-size: 15px; font-weight: 700">−7°</bdi></span>'
            '<span><b style="display: block">%s</b><span class="s">%s</span></span><span class="up">%s</span></button>' % (t[0], t[1], ic(DK.P_UP, 17, 2.4)))

MTA = lambda L='he': '<a class="src">%s <u>MTA</u> %s</a>' % ('לפי המפה של' if L == 'he' else 'Based on the map of', ic(P_EXT, 13, 2))

def rcard(run='Tatra 3', L='he', state='peek', prof=None):
    inner = '<div class="grab"></div>' + nhead(run, L) + (prof or nprofile(L, RUNS[run]['top'], RUNS[run]['bot'])) + nstats(run, L) + nfilm(L)
    if state == 'open':
        T = RC.TX[L]
        inner += ('<div class="h3x">%s</div><div class="cnd"><div><b>−9°</b><span><strong>%s</strong>%s</span></div><div><b>−5°</b><span><strong>%s</strong>%s</span></div></div>'
                  % (T['condh'], T['toph'], T['wind'] % 18, T['both_'], T['wind'] % 7))
        inner += ('<div class="h3x">%s</div><div class="vrow" style="min-height: 52px"><span class="s" style="font-size: 13.5px; color: var(--ink2)">%s</span></div>%s'
                  % (T['vidh'], 'המסלול חדש, עוד אין ממנו סרטונים' if L == 'he' else 'The run is new, no videos from it yet', MTA(L)))
        b = '<div class="rcd glass" style="top: 152px">%s</div>' % inner; tp = 164
    else:
        b = '<div class="rcd glass">%s%s</div>' % (inner, nmore(L)); tp = 844 - 44 - 392 + 12
    for side in ('left: -12px', 'right: -12px'): b += '<div class="rsl glass" style="%s; top: %dpx"></div>' % (side, tp)
    return b + '<div class="rdots" aria-hidden="true">%s</div>' % ''.join('<i class="%s"></i>' % ('on' if i == 3 else '') for i in range(7))

def t3mount(tagged=True, measured=False):
    fn = (lambda m: solid(VH, T3, m)) if measured else (lambda m: beads(VH, T3, m))
    tg = ntag(XT + 40, YT - 30, 'Tatra 3', None if measured else 'תוואי משוער', top0=T0) if tagged else ''
    return mount(fn, tg)

# ---------------------------------------------------------------- the screens
def s_rest():
    def lay(mode, lt): return svg(VH, rest_layer(mode))
    o = pic('hero', 'morning', 'night') + PB.base('hero', cabins=True) + both(lay)
    o += mflag(X3, Y3 - 2) + mflag(XN, YN - 2) + mflag(XS, YS - 2)
    return o

def wn_rest():
    return s_rest() + TOPPRE() + SV.dock2()

def wn_discover():
    def lay(mode, lt): return svg(VH, veil(mode, .7) + beads(VH, T3, mode) + corridor(VH, NG3, mode, c=LAMP if mode == 'night' else None))
    o = pic('hero', 'morning', 'night') + PB.base('hero', cabins=False) + both(lay)
    o += mflag(X3, Y3 - 2, 1.5, an=.2) + ntag(X3 - 8, Y3 + 30, 'Tatra 3', an=.5)
    o += mflag(XS, YS - 2, 1.5, an=1.0) + ntag(XS + 62, YS - 22, '<span dir="rtl">3 רכבלים בסנופארק</span>', an=1.3)
    o += mflag(XN, YN - 2, 1.5, an=1.8) + ntag(XN + 58, YN - 20, '<span dir="rtl">גלישת לילה</span>', an=2.1)
    o += mflag(XK + 8, YK + 6, 1.5, an=2.6) + ntag(XK - 46, YK + 14, 'Kobi 3', an=2.9)
    it = [(ic(P_FLAG, 15, 2), '2 מסלולים', 'Tatra 3, Kobi 3'), (ic(P_TBAR, 15, 2), '3 רכבלים', 'אזור הסנופארק'), (ic(UX.P_MOON, 15, 2), 'גלישת לילה', 'New Goodaura')]
    o += top(text='נפתחים ב-<bdi>20.12</bdi> · <span dir="ltr">−7°</span>', eg=False)
    o += ('<div class="dsc glass wnup"><h2>%s חדש העונה <span>26/27</span></h2><div class="it">%s</div>'
          '<div class="go"><button class="flm">%s סיור על ההר</button><button class="flm sec2">אחר כך</button></div></div>'
          % (flag(1.5, snow=False), ''.join('<div><b>%s%s</b><span dir="auto">%s</span></div>' % i for i in it), ic(RC.P_PLAY, 18, 2, 'currentColor')))
    return o

def wn_tour(i=0, L='he'):
    tg = ntag(XT + 40, YT - 30, 'Tatra 3', TXT[L]['approx'] if L == 'he' else None, top0=T0)
    return mount(lambda m: beads(VH, T3, m), tg) + (TOPPRE() if L == 'he' else top(text='Lifts open on 20.12 · <span dir="ltr">−7°</span>', eg=False)) + shelf(i, L)

def wn_lifts():
    def fn(m):
        c = 'var(--acc)'; return (f'<circle cx="{XS:.0f}" cy="{YS:.0f}" r="50" fill="{c}" opacity=".16"/><circle cx="{XS:.0f}" cy="{YS:.0f}" r="50" fill="none" stroke="{c}" stroke-width="1.6" stroke-dasharray="0.1 7" stroke-linecap="round"/>')
    ex = mflag(XS, YS - 2, 1.4, top0=T0) + ntag(XS, YS + 70, '<span dir="rtl">3 רכבלים חדשים · אזור הסנופארק</span>', top0=T0)
    return mount(fn, ex) + TOPPRE() + shelf(2)

def night_layer(m):
    lamp = ('<path d="{d}" stroke="%s" stroke-width="18" opacity=".22" fill="none"/><path d="{d}" stroke="#FFF1CF" stroke-width="3" fill="none"/>'
            '<path d="{d}" stroke="%s" stroke-width="7" stroke-dasharray="0.1 12" stroke-linecap="round" fill="none"/>' % (LAMP, LAMP))
    return runline(VH, 'Pirveli', m, lamp) + corridor(VH, NG3, m, c=LAMP, w=16, op=.5)

def wn_night():
    xp, yp = P.at(P.run_path(VH, 'Pirveli'), P.run_path(VH, 'Pirveli')['cum'][-1] * .5)[:2]
    Z = lambda x, y: (195 + (x - 165) * 1.75, 300 + (y - 630) * 1.75)
    lay = lambda mode, lt: P.details(VH, mode, lt) + svg(VH, veil(mode, .5)) + P.runs_svg(VH, mode, 'ghost', glow=False) + P.lifts_svg(VH, mode, lt, dim=True) + svg(VH, night_layer(mode))
    zm = '<div style="position: absolute; left: 0; top: 0; width: 390px; height: 844px; transform-origin: 165px 630px; transform: translate(30px, -330px) scale(1.75)">%s</div>' % (pic('hero') + both(lay))
    (a, b), (c, d) = Z(xp, yp), Z(XN, YN)
    ex = ntag(a + 52, b, 'Pirveli', col=LAMP) + ntag(c - 84, d - 4, 'New Goodaura 3') + mflag(c, d - 2, 1.4)
    lab = label('גלישת לילה', '2 מסלולים מוארים', '1 מתוך 2')
    st = strip(0, [('a', LAMP, 30), ('b', LAMP, 30)])
    c1 = vcard(79, True, big(UX.P_MOON, LAMP), '#FFD98A', plate() + '<b style="font-size: 15px; direction: ltr; white-space: nowrap">New Goodaura 3</b>', 'מואר', '', 'השעות יפורסמו בפתיחה', 'כחול · לצד הרכבל', '#B8860B')
    c2 = vcard(-172, False, PB.mini('Pirveli', 40, 110), HEX['green'], sign('Pirveli') + '<b style="font-size: 17px; direction: ltr">Pirveli</b>', 'מואר', '', 'השעות יפורסמו', 'ירוק', '#B8860B')
    return zm + ex + TOPPRE() + shelf(0, on=1, lab=lab, st=st, cds=c1 + c2)

SNOWK = ['Soliko 1', 'Kikilo 2', 'Goodaura 1', 'Goodaura 2', 'New Goodaura', 'Pirveli']

def snow_layer(m):
    pal = P.PAL[m]; o = ''
    for k in SNOWK:
        c = pal[P.find(k)['color']]
        o += runline(VH, k, m, '<path d="{d}" stroke="%s" stroke-width="13" opacity=".85" fill="none" style="filter: blur(3px)"/><path d="{d}" stroke="%s" stroke-width="5.2" fill="none"/><path d="{d}" stroke="%s" stroke-width="2.8" fill="none"/>'
                     % ('#D8F1FF' if m == 'day' else ICE, pal['case'], c))
    return o + corridor(VH, NG3, m, c=ICE, w=14, op=.5)

def wn_snow():
    ex = ''
    for k, dx in (('Soliko 1', -50), ('Kikilo 2', 52)):
        R = P.run_path(VH, k); x, y = P.at(R, R['cum'][-1] * .4)[:2]; ex += mflag(x, y - 2, top0=T0) + ntag(x + dx, y + 6, k, top0=T0)
    for k in SNOWK[2:]:
        R = P.run_path(VH, k); x, y = P.at(R, R['cum'][-1] * .3)[:2]
        ex += '<span style="position: absolute; left: %.0fpx; top: %.0fpx; transform: translate(-50%%, -50%%); width: 22px; height: 22px; border-radius: 50%%; background: var(--glass); border: 1px solid var(--line); display: flex; align-items: center; justify-content: center; color: #2A8FD8">%s</span>' % (x, y + T0, ic(P_GUN, 14, 2))
    f = PB.facts('Soliko 1')
    lab = label('שלג מלאכותי', '12.5 ק״מ, מהם 7.5 חדשים', '1 מתוך 7')
    st = strip(0, [('a', 'var(--blue)', 30), ('b', 'var(--blue)', 30), ('tb', 'var(--blue)', 22), ('c', 'var(--blue)', 22), ('d', 'var(--blue)', 22), ('e', 'var(--green)', 22), ('f', 'var(--blue)', 22)])
    c1 = vcard(79, True, PB.mini('Soliko 1', 40, 110), HEX[f['color']], sign('Soliko 1') + '<b style="font-size: 17px; direction: ltr">Soliko 1</b>', '%.1f' % (f['len'] / 1000), 'ק״מ', 'תותחי שלג חדשים העונה', '%d מ׳ ירידה · כחול' % f['drop'], '#2A8FD8')
    f2 = PB.facts('Kikilo 2')
    c2 = vcard(-172, False, PB.mini('Kikilo 2', 40, 110), HEX[f2['color']], sign('Kikilo 2') + '<b style="font-size: 17px; direction: ltr">Kikilo 2</b>', '%.1f' % (f2['len'] / 1000), 'ק״מ', 'תותחי שלג חדשים העונה', '', '#2A8FD8')
    return mount(snow_layer, ex) + TOPPRE() + shelf(0, on=2, lab=lab, st=st, cds=c1 + c2)

def wn_know():
    tl = lambda icon, big_, t, s: '<div><b dir="ltr" style="text-align: end">%s</b><span class="tt">%s</span><span class="ts">%s</span></div>' % (big_, t, s)
    tiles = (tl(UX.P_GOND, '20.12', 'פתיחת העונה', 'יום ראשון, לפי MTA') + tl(UX.P_PASS, '120 ₾', 'כרטיס יום, בלי שינוי', '6 ימים · 545 ₾')
             + tl(P_SHLD, '30,000 ₾', 'ביטוח בכניסה לגאורגיה', 'חובה, מציגים בגבול') + tl(UX.P_NAV, 'Fast Track', 'נתיב מהיר ב-4 רכבלים', 'למנויי Premium בלבד'))
    cam = ('<button class="ntl" style="border-color: var(--line); background: var(--tile,transparent)"><span style="display: flex">%s</span><span><span class="tt" style="display: block">מצלמות חיות</span>'
           '<span class="ts" style="display: block">4 מצלמות של MTA</span></span><span style="margin-inline-start: auto; color: var(--ink2)">%s</span></button>' % (ic(P_CAM, 22), ic(UX.P_CHV, 18, 2)))
    sheet = ('<div class="usheet glass" role="dialog"><div class="grab"></div><div style="display: flex; align-items: center; gap: 8px; min-height: 44px"><b style="font-size: 20px">לפני שנוסעים</b>'
             '<span style="margin-inline-start: auto">%s</span></div><div class="kn">%s</div>%s%s</div>' % (fchip('חדש העונה'), tiles, cam, MTA()))
    return s_rest() + svg(VH, veil('day')).join(['<div class="ov">', '</div>']) + TOPPRE() + sheet

def wn_kobi(night=False):
    mode = 'night' if night else 'day'
    xk, yk = along(VK, K3, .5); xt, yt = along(VK, K3, 0)
    o = KB.side(night=night, sel=False) + PB.lay(svg(VK, veil(mode) + beads(VK, K3, mode)))
    o += ntag(xk - 58, yk, 'Kobi 3', 'תוואי משוער') + mflag(xt + 14, yt - 4) + ntag(xt + 62, yt - 20, 'Kobi 2')
    return o + TOPPRE() + KB.col() + rcard('Kobi 3')

def wn_menu():
    s = UX.menu_screen('none', pre=True)
    t = ('<button class="ntl"><span style="display: flex">%s</span><span><span class="tt" style="display: block">חדש העונה</span>'
         '<span class="ts" style="display: block">2 מסלולים, 3 רכבלים, לילה ושלג</span></span><span class="n">6</span></button>' % flag(1.5, snow=False))
    assert '<div class="tg2">' in s
    s = re.sub(r'<img alt="" src="[^"]*" style="width: 28px[^>]*>', '', s)
    return s.replace('<div class="tg2">', t + '<div class="tg2">', 1)

def wn_confirm():
    A = lambda s: '<div class="lay2 svA">%s</div>' % s
    B = lambda s: '<div class="lay2 svB">%s</div>' % s
    o = A(t3mount()) + B(t3mount(measured=True)) + TOPPRE()
    return o + A(rcard('Tatra 3')) + B(rcard('Tatra 3', prof=RC.profile()).replace(nfilm(), RC.film()).replace('אורך, לפי MTA', 'אורך').replace('<b>10°</b><span>שיפוע ממוצע', '<b>19°</b><span>הקטע התלול'))

def wn_share():
    def lay(mode, lt): return svg(VH, beads(VH, T3, mode, w=5, gap=10))
    crop = '<div style="position: absolute; left: %dpx; top: %dpx; width: 390px; height: 844px; transform: scale(1.5); transform-origin: %dpx %dpx">%s</div>' % (150 - X3, 150 - Y3, X3, Y3, pic('hero', 'sunset', 'night') + both(lay) + mflag(X3, Y3 - 2, 1.3))
    cardh = ('<div class="shc">%s<div class="cp"><span style="display: flex; align-items: center; gap: 8px; justify-content: flex-end; direction: ltr">%s<b>Tatra 3</b></span>'
             '<span>מסלול כחול חדש בגודאורי · 3 ק״מ · עונת <bdi>26/27</bdi></span><span style="font-size: 12px; opacity: .7; display: flex; justify-content: space-between"><bdi>Gudi</bdi><span>תוואי משוער</span></span></div></div>'
             % (crop, plate(big=True)))
    btn = ('<div style="position: absolute; left: 35px; right: 35px; top: 546px; display: flex; gap: 8px"><button class="flm" style="flex: 1">%s שיתוף</button><button class="flm sec2 glass" style="padding: 0 20px">סגירה</button></div>' % ic(G3.P_SHARE, 19, 2))
    return t3mount(tagged=False) + '<div class="ov" style="inset: 0; position: absolute; background: var(--veil)"></div>' + cardh + btn

def wn_mark():
    def cell(x, y, w, title, inner): return '<div class="mk" style="left: %dpx; top: %dpx; width: %dpx"><h3>%s</h3><div class="rw">%s</div></div>' % (x, y, w, title, inner)
    def mini(fn, w=250, h=150):
        return '<div style="position: relative; width: %dpx; height: %dpx; border-radius: 22px; overflow: hidden; flex: none"><div style="position: absolute; left: %dpx; top: %dpx; width: 390px; height: 844px">%s</div></div>' % (w, h, w / 2 - X3, h / 2 - Y3, pic('hero') + both(lambda m, l: svg(VH, fn(m))))
    o = '<div style="position: absolute; inset: 0; background: var(--bg)"></div>'
    o += cell(40, 36, 520, 'הסימן: דגל שננעץ בהר', ''.join('<span class="bx glass">%s</span>' % flag(s) for s in (4.4, 2.6, 1.5, 1)) + '<span class="bx glass"><span class="wnf an" style="position: static; display: block">%s</span></span>' % flag(3.2))
    o += cell(40, 196, 520, 'על שלט, על תג, בשורה', '<span class="bx glass">%s<b style="font-size: 20px" dir="ltr">Tatra 3</b></span><span class="bx glass">%s</span>'
              '<span class="tag" style="position: static; transform: none"><span class="fg">%s</span>Tatra 3<small dir="rtl">תוואי משוער</small></span><span class="bx glass" style="gap: 8px">%s<b>חדש העונה</b></span>'
              % (plate(big=True), fchip(), flag(.62, snow=False), '<span style="color: var(--acc); display: flex">%s</span>' % ic(P_FLAG, 20, 2)))
    o += cell(40, 316, 1100, 'שלוש רמות של ידיעה על קו', '<div style="display: flex; flex-direction: column; gap: 6px">%s<span style="font-size: 13px">מסלול מדוד</span></div><div style="display: flex; flex-direction: column; gap: 6px">%s<span style="font-size: 13px">תוואי משוער</span></div><div style="display: flex; flex-direction: column; gap: 6px">%s<span style="font-size: 13px">ידועים רק הקצוות</span></div>'
              % (mini(lambda m: solid(VH, T3, m)), mini(lambda m: beads(VH, T3, m)), mini(lambda m: corridor(VH, T3, m, w=22))))
    o += cell(600, 36, 540, 'בשכבות: לילה ושלג מלאכותי', ''.join('<span class="ch2 on" style="background: %s; color: %s">%s%s</span>' % (ONL[n][0], ONL[n][1], ic(CHI[n], 16, 1.9), TXT['he']['chips'][n]) for n in (0, 1, 2)))
    o += cell(600, 136, 540, 'באנגלית', '<span class="bx glass">%s<b style="font-size: 20px" dir="ltr">Kobi 3</b>%s</span><span class="tag" style="position: static; transform: none"><span class="fg">%s</span>Kobi 3<small>approximate route</small></span>' % (plate(big=True), fchip('New'), flag(.62, snow=False)))
    return o


def phones():
    return {
        'WN1.dc.html': ('הסימן: דגל, ושלוש רמות של קו (WN1)', wn_mark(), None, 'he', 1180, 560),
        'WN2.dc.html': ('הגילוי: פעם אחת אחרי העדכון (WN2)', wn_discover(), None),
        'WN3.dc.html': ('הסיור: Tatra 3 במדף (WN3)', wn_tour(0), None),
        'WN4.dc.html': ('הסיור: 3 רכבלים בסנופארק (WN4)', wn_lifts(), None),
        'WN5.dc.html': ('גלישת לילה: שכבה שבוחרים (WN5)', wn_night(), 'night'),
        'WN6.dc.html': ('שלג מלאכותי: שכבה שבוחרים (WN6)', wn_snow(), None),
        'WN7.dc.html': ('לפני שנוסעים, ומקום למצלמות (WN7)', wn_know(), None),
        'WN8.dc.html': ('Tatra 3: כרטיס מסלול מלא (WN8)', t3mount() + TOPPRE() + rcard('Tatra 3'), None),
        'WN9.dc.html': ('Tatra 3: הכרטיס פתוח (WN9)', t3mount(tagged=False) + TOPPRE() + rcard('Tatra 3', state='open'), None),
        'WN10.dc.html': ('Tatra 3 בלילה (WN10)', t3mount() + TOPPRE() + rcard('Tatra 3'), 'night'),
        'WN11.dc.html': ('צד Kobi: Kobi 3 ו-Kobi 2 (WN11)', wn_kobi(), None),
        'WN12.dc.html': ('ההר במנוחה: הכל מסומן, בלי עומס (WN12)', wn_rest(), None),
        'WN13.dc.html': ('הכניסה מהתפריט (WN13)', wn_menu(), None),
        'WN14.dc.html': ('הקו נמדד: מה משתנה (WN14)', wn_confirm(), None),
        'WN15.dc.html': ('שיתוף של מסלול חדש (WN15)', wn_share(), None),
        'WN16.dc.html': ('English: the tour and the run card (WN16)', t3mount() + top(text='Lifts open on 20.12 · <span dir="ltr">−7°</span>', eg=False) + rcard('Tatra 3', 'en'), None, 'en'),
        'WN17.dc.html': ('English: the shelf (WN17)', wn_tour(0, 'en'), None, 'en'),
    }


def wn00():
    li = lambda s: '<li style="margin: 0 0 7px">%s</li>' % s
    col = lambda t, items: '<div style="flex: 1; min-width: 0"><h2 style="font-size: 19px; margin: 0 0 10px">%s</h2><ul style="margin: 0; padding-inline-start: 20px; font-size: 14.5px; line-height: 1.5">%s</ul></div>' % (t, ''.join(li(i) for i in items))
    body = ('<div dir="rtl" style="padding: 36px 44px; font-family: Heebo, system-ui, sans-serif; color: #10161D; background: #F6F7F9; height: 100%%; box-sizing: border-box">'
            '<h1 style="font-size: 30px; margin: 0 0 6px">חדש העונה, סבב 2: הכל מחדש, מתוך המסכים של האפליקציה</h1>'
            '<p style="font-size: 15.5px; margin: 0 0 22px; max-width: 980px">כל לוח כאן בנוי מהרכיבים המאושרים: ההר המצויר, הפס העליון, מדף המסלולים, כרטיס המסלול ואריחי התפריט. שום רכיב חדש חוץ מהדגל.</p>'
            '<div style="display: flex; gap: 36px">%s%s%s</div></div>'
            % (col('מה יש בעמוד', [
                '<b>WN1</b> הסימן: דגל שננעץ בהר. על שלט המסלול, על תג, בשורה, ובשכבות. שלוש רמות של קו: מדוד, תוואי משוער (חרוזים על רצועה), קצוות בלבד.',
                '<b>WN2</b> הגילוי: פעם אחת אחרי העדכון הדגלים ננעצים בהר אחד אחד, וכרטיס אחד עולה. "סיור על ההר" או "אחר כך".',
                '<b>WN3, WN4</b> הסיור: המדף של המסלולים, עם תחנה לכל חידוש. ההר עף לכל תחנה.',
                '<b>WN5</b> גלישת לילה ו-<b>WN6</b> שלג מלאכותי: שכבות שבוחרים במדף, וגם תחנות בסיור.',
                '<b>WN7</b> לפני שנוסעים: פתיחה, מחירים, ביטוח, Fast Track, ושורה למצלמות החיות (העיצוב שלהן בעמוד svc).',
                '<b>WN8 עד WN10</b> Tatra 3 ככרטיס מסלול מלא, ביום, פתוח ובלילה. <b>WN11</b> צד Kobi.',
                '<b>WN12</b> ההר במנוחה. <b>WN13</b> התפריט. <b>WN14</b> כשהקו נמדד. <b>WN15</b> שיתוף. <b>WN16, WN17</b> אנגלית.']),
               col('ההמלצה', [
                'הסימן הוא <b>דגל</b>, לא מדבקה: הוא מסמן מקום על ההר, ובכל מקום אחר הוא אותו דגל קטן.',
                'סופרים רק מה ש-MTA הכריזה עליו: <b>6 חידושים</b> (Tatra 3, Kobi 3, שתי מעליות הגרירה, המסוע, גלישת לילה, שלג מלאכותי). Kobi 2 ו-New Goodaura 3 הם "גם במפה עכשיו", בלי דגל בספירה.',
                'מסלול חדש הוא מסלול לכל דבר: שם, צבע, אורך לפי MTA, ירידה ושיפוע ממוצע (חשבון מהקצוות), תנאים ושיתוף. הפרופיל והטיסה מעל המסלול מחכים לפתיחת העונה.',
                'כשמגיע קו מדוד החרוזים מתחברים לקו, הפרופיל מתמלא והמילים "תוואי משוער" נעלמות (WN14).']),
               col('שאלות לפיני, והערות', [
                '<b>1.</b> לאשר את הדגל כסימן של "חדש".',
                '<b>2.</b> לאשר את נוסח הביטוח (WN7): "ביטוח בכניסה לגאורגיה, חובה, מציגים בגבול, 30,000 ₾".',
                '<b>3.</b> הקווים של Tatra 3 ו-Kobi 3 כאן הם <b>הדמיה בלבד</b>: Tatra 3 הוא הממוצע של Tatra 1 ו-Tatra 2 שלנו, Kobi 3 הוא שביל מ-OSM שלא הוכח. כדי שייכנסו לאפליקציה צריך החלטה שלך לשחרר להם את כלל הדיוק 1, ואז בדיקה של הארכיטקט (שדה חדש לתוואי משוער).',
                'ל-New Goodaura 3 יש רק רצועה לאורך הרכבל (שתי התחנות הן הקצוות שלו), ול-Kobi 2 רק דגל בתחנה העליונה: אין להם מקור לתוואי.',
                'שעות גלישת הלילה לא פורסמו: הכרטיס אומר "השעות יפורסמו".'])))
    PB.wide('WN00.dc.html', 'חדש העונה, סבב 2: סיכום (WN00)', body, 1500, 640)




def write_canvas(cj, sizes):
    j = json.load(open(cj, encoding='utf8'))
    for p in j['pages']:
        if p['id'] == PAGE: p['name'] = PAGE_NAME
    old = [f for f, b in j['boards'].items() if b.get('page') == PAGE]
    for f in old:
        del j['boards'][f]
        if f not in sizes and os.path.exists(os.path.join(PROJ, f)): os.remove(os.path.join(PROJ, f))
    j['order'] = [f for f in j['order'] if f not in old]
    rows = [['WN00'], ['WN1'], ['WN2', 'WN3', 'WN4', 'WN5', 'WN6', 'WN7'], ['WN8', 'WN9', 'WN10', 'WN11', 'WN14', 'WN15'], ['WN12', 'WN13', 'WN16', 'WN17']]
    y = 0
    for r in rows:
        x = 0; hmax = 0
        for c in r:
            fn = c + '.dc.html'; title, w, h = sizes[fn]; j['boards'][fn] = dict(x=x, y=y, w=w, h=h, title=title, page=PAGE); j['order'].append(fn); x += w + 80; hmax = max(hmax, h)
        y += hmax + 180
    j['notes']['t' + PAGE] = dict(kind='title1', maxW=2800, page=PAGE, x=0, y=-300, text='חדש העונה, סבב 2: דגל על ההר, סיור במדף, ומסלולים חדשים ככרטיס מלא')
    j['launch'] = dict(view='canvas', page=PAGE)
    open(cj, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


def preview(out, assets, files):
    os.makedirs(out, exist_ok=True)
    for fn in files:
        s = open(os.path.join(PROJ, fn), encoding='utf8').read()
        s = s.replace('<script src="./support.js"></script>', '').replace('<x-dc>', '').replace('</x-dc>', '').replace('<helmet>', '').replace('</helmet>', '')
        fixed = re.search(r'default":(true|false)', s); s = re.sub(r'<script type="text/x-dc".*?</script>', '', s, flags=re.S)
        s = re.sub(r'/_blob/([0-9a-f]{32})', lambda m: 'file://' + os.path.join(assets, m.group(1) + '.jpg'), s)
        modes = ('night',) if fixed and fixed.group(1) == 'true' else ('day', 'night')
        for mode in modes: open(os.path.join(out, fn.replace('.dc.html', '-%s.html' % mode)), 'w', encoding='utf8').write(s.replace('{{mode}}', mode))


def main():
    args = sys.argv[1:]; pv = None
    if '--preview' in args: i = args.index('--preview'); pv = (args[i + 1], args[i + 2])
    cj = os.path.join(PROJ, 'canvas.json'); sizes = {}
    for fn, v in phones().items():
        title, body, fx = v[:3]; lang = v[3] if len(v) > 3 else 'he'; w, h = (v[4], v[5]) if len(v) > 5 else (390, 844)
        MB.phone(fn, title, body, night=fx == 'night', lang=lang, w=w, h=h)
        if fx:
            p = os.path.join(PROJ, fn); s = open(p, encoding='utf8').read(); open(p, 'w', encoding='utf8').write(s.replace('<div class="{{mode}}">', '<div class="%s">' % fx))
        sizes[fn] = (title, w, h)
    wn00(); sizes['WN00.dc.html'] = ('חדש העונה, סבב 2: סיכום (WN00)', 1500, 640)
    write_canvas(cj, sizes)
    import subprocess
    subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'canvas2_assets.py')] + [os.path.join(PROJ, f) for f in sizes], check=not pv)
    if pv: preview(pv[0], pv[1], [f for f in sizes if f != 'WN00.dc.html'])
    import glob
    for f in glob.glob(os.path.join(PROJ, 'H0*.dc.html')): os.remove(f)   # written by an import side effect of the kit
    print('ok', len(sizes), 'boards')


if __name__ == '__main__':
    main()
