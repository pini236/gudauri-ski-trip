#!/usr/bin/env python3
"""Round 5 of "new this season" (designer D4, 14.12.2026): the tour plays itself. Canvas page `new`.

Pini (C-5): "the experience of going through the new things was not exciting enough". The tour keeps the shipped shelf
(head, strip, 232 x 172 cards) and the round 4 looks (hollow line, hollow cable, star on the line), and adds:
  1. Each stop draws its new thing onto the mountain after the camera settles: a run's hollow line top to bottom, a lift's
     cable bottom to top with its towers and stations, the star pops onto the line, the card's number counts up.
  2. The tour plays itself (the selected strip tick fills as the stop's time); a touch pauses it, a swipe goes manual.
  3. Mountain order, not data order: carpet, T-bars, Tatra 3, New Goodaura 3, night, snow, then one turn to Kobi
     (Kobi 3, Kobi 2), then the end (the whole front with every new line, and "before you go").
  4. Night turns the mountain to its night palette and lights the two lit runs one by one; snowmaking runs spray frost.
  5. Card texts rewritten so nothing is cut or repeated (C-2 to C-4): a word never sits in the number slot.
Boards replaced in place: WN00, WN3 (cover), WN4 (lifts), WN5 (night), WN6 (snow), WN11 (Kobi), WN17 (English);
new: WN21 (one stop, frame by frame), WN22 (the end), WN23 (every card, he), WN24 (every card, en), WN25 (the route).
Everything else on the page (approved in rounds 3 and 4) is regenerated unchanged by wn3_boards.py's builders.
The boards animate (CSS only, 6 s loop) and hold still under prefers-reduced-motion.

Usage: python3 design/redesign/tools/wn5_boards.py [--preview <out dir> <dir with <asset id>.jpg>]"""
import os, sys, json, math, io, contextlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
with contextlib.redirect_stdout(io.StringIO()):
    import wn3_boards as B
from wn3_boards import (P, W, VH, VK, PB, MB, pic, both, svg, HEX, LAMP, ICE, T0, si, flag, mflag, qtag, top, mount_at,
                        along, anchor, T3, K3, K2, NG3, TBT, CPT, TBS20, I_MOON, I_GUN, I_PLAY, I_GOND, I_SHLD, I_TICKET,
                        I_MTNS, I_CHEV, I_EXT, STAR)

B.PAGE_NAME = 'חדש העונה, סבב 5: הסיור מצייר את ההר (14.12)'
ICEB = '#2A8FD8'
LOOP = 6.0   # seconds, one stop on the board

# ------------------------------------------------------------------ motion (CSS only; the spec is in the handoff)
CSS5 = """
.H .d5 path{stroke-dasharray:1 1}
.H .d5 .dw{animation:d5Draw 6s cubic-bezier(.22,.61,.36,1) var(--dl,0s) infinite both}
@keyframes d5Draw{0%,14%{stroke-dashoffset:1}29%,100%{stroke-dashoffset:0}}
.H .d5 .fi{animation:d5Fade 6s ease-out var(--dl,0s) infinite both}
@keyframes d5Fade{0%,26%{opacity:0}31%,100%{opacity:1}}
.H .qnm.pop{animation:d5Pop 6s cubic-bezier(.34,1.56,.64,1) var(--dl,0s) infinite both}
@keyframes d5Pop{0%,28%{transform:translate(-50%,-50%) scale(0);opacity:0}31%{opacity:1}34%,100%{transform:translate(-50%,-50%) scale(1);opacity:1}}
.H .frost{stroke-dasharray:.06 .44;animation:d5Frost 2.8s linear infinite;filter:blur(1.6px)}
@keyframes d5Frost{from{stroke-dashoffset:.5}to{stroke-dashoffset:0}}
.H .lampon{animation:d5Lamp 6s ease-out var(--dl,0s) infinite both}
@keyframes d5Lamp{0%,16%{opacity:0}24%,100%{opacity:1}}
.H .nv{animation:d5Night 6s ease-in-out infinite both}
@keyframes d5Night{0%,4%{opacity:0}14%,100%{opacity:1}}
.H .cnt{position:relative;display:inline-block}
.H .qcard .zbg .cnt{font-size:inherit;font-weight:inherit;color:inherit}
.H .cnt i{font-style:normal;position:absolute;inset-inline-start:0;top:0;opacity:0}
.H .cnt i.l{position:relative}
.H .tk5{position:relative;overflow:hidden}
.H .tk5 u{position:absolute;left:0;right:0;bottom:0;height:100%;background:var(--c);transform-origin:50% 100%;animation:d5Tick 6s linear infinite both}
@keyframes d5Tick{0%,31%{transform:scaleY(0)}100%{transform:scaleY(1)}}
.H .qstrip.s5{justify-content:center;gap:6px}.H .qstrip.s5 i{flex:none;width:12px}
.H .pl5{width:36px;height:36px;border-radius:18px;background:var(--ink);color:var(--onink);display:flex;align-items:center;justify-content:center;flex:none}
.H .qhead.t5{top:486px}
.H .qcard .zbg.rows{flex-direction:column;align-items:stretch;gap:2px;margin-top:4px}
.H .qcard .zbg.rows div{display:flex;align-items:baseline;gap:4px}
.H .qcard .zbg.rows b{font-size:26px}.H .qcard .zbg.rows em.hb{font-family:inherit;direction:inherit;color:#1F7FC4}.H .qcard .zbg.rows em{font-style:normal;margin-inline-start:auto;font-size:13px;font-weight:700;color:var(--ink);direction:ltr}
.H .qcard .zfx{margin-top:10px;display:flex;flex-direction:column;gap:6px}
.H .qcard .zfx span{display:flex;align-items:center;gap:6px;font-size:16px;font-weight:700}
.H .qcard .zft{white-space:normal}
.H .qcard .zpn{width:52px;flex:none;border-radius:16px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;position:relative;overflow:hidden}
.H .qcard .zpn.go{background:var(--acc);color:var(--onacc);font-size:13px;font-weight:700}
.H .qcard .zpn.go b{width:36px;height:36px;border-radius:18px;background:var(--onacc);color:var(--acc);display:flex;align-items:center;justify-content:center}
.H .qcard .zpn.nt{background:#0F1828;color:#FFD27A}
.H .qcard .zpn.sn{background:color-mix(in srgb,#2A8FD8 14%,transparent);color:#2A8FD8}
.H .qcard .zpn.bf{background:color-mix(in srgb,var(--acc) 12%,transparent);color:var(--acc)}
.H .sb5{position:absolute;display:flex;flex-direction:column;gap:10px}
.H .sb5 .ph{position:relative;width:234px;height:506px;border-radius:30px;overflow:hidden;box-shadow:0 0 0 1px var(--line),0 6px 20px rgba(0,0,0,.12)}
.H .sb5 .ph>div{position:absolute;left:0;top:0;width:390px;height:844px;transform:scale(.6);transform-origin:0 0}
.H .sb5 h3{margin:0;font-size:15px;font-weight:700}.H .sb5 p{margin:0;font-size:13px;line-height:1.45;color:var(--ink2);max-width:234px}
.H .tl5{position:absolute;height:34px;border-radius:17px;background:color-mix(in srgb,var(--ink) 6%,transparent);overflow:hidden}
.H .tl5 i{position:absolute;top:0;bottom:0;display:flex;align-items:center;justify-content:center;font-style:normal;font-size:12px;font-weight:700;white-space:nowrap;border-inline-start:1px solid var(--line)}
.H .rt5{position:absolute;width:30px;height:30px;border-radius:15px;background:var(--ink);color:var(--onink);font-size:14px;font-weight:700;display:flex;align-items:center;justify-content:center;transform:translate(-50%,-50%);box-shadow:0 0 0 2px var(--case)}
.H .rt5.k{background:var(--acc);color:var(--onacc)}
.H .bg5{position:absolute;inset:0;background:#F2F5F9}.H .night .bg5{background:#0B1322}
@media (prefers-reduced-motion:reduce){.H .d5 .dw,.H .d5 .fi,.H .qnm.pop,.H .frost,.H .lampon,.H .nv,.H .tk5 u{animation:none;stroke-dashoffset:0;opacity:1;transform:none}.H .qnm.pop{transform:translate(-50%,-50%)}}
"""
MB.CSS = MB.CSS + CSS5 + """
.H .qhead.t6{top:516px;padding:10px 12px 10px 16px;gap:10px}
.H .qhead.t6 .zr1{gap:10px;min-height:36px}.H .qhead.t6 .zr1 b{flex:none;font-size:16px}
.H .qhead.t6 .zsd{height:24px;border-radius:12px;padding:0 9px;display:flex;align-items:center;gap:4px;font-size:12.5px;font-weight:700;color:var(--ink2);background:color-mix(in srgb,var(--ink) 7%,transparent)}
.H .qhead.t6 .zps{margin-inline-start:auto;font-size:14px;font-weight:600;color:var(--ink2);font-variant-numeric:tabular-nums}
.H .sg6{display:flex;gap:3px;height:4px}
.H .qcard .st6{position:absolute;top:7px;inset-inline-start:7px;width:22px;height:22px;border-radius:11px;background:var(--paper);box-shadow:0 0 0 1px var(--line);display:flex;align-items:center;justify-content:center}
.H .sg6 i{flex:1;border-radius:2px;position:relative;overflow:hidden}
.H .sg6 u{position:absolute;inset:0;background:var(--c);transform-origin:100% 50%;animation:d6Bar 6s linear infinite both}
.H .scr[dir=ltr] .sg6 u{transform-origin:0 50%}
@keyframes d6Bar{0%,31%{transform:scaleX(0)}100%{transform:scaleX(1)}}
.H .cmp6{position:absolute;top:458px;inset-inline-end:12px;display:flex;align-items:center;gap:8px}
.H .cmp6 .zc{width:48px;height:48px;border-radius:24px;display:flex;align-items:center;justify-content:center}
.H .cmp6 .zk{height:36px;border-radius:18px;display:flex;align-items:center;gap:6px;padding:0 12px;font-size:14px;font-weight:700;color:var(--ink)}
.H .rise{stroke-dasharray:1 1;animation:d6Rise 6s cubic-bezier(.22,.61,.36,1) var(--dl,0s) infinite both}
@keyframes d6Rise{0%,12%{stroke-dashoffset:-1}40%,100%{stroke-dashoffset:0}}
.H .gun6{animation:d6Gun 6s cubic-bezier(.34,1.56,.64,1) infinite both;transform-origin:22px 104px}
@keyframes d6Gun{0%,8%{transform:scale(0)}16%,100%{transform:scale(1)}}
.H .spr6 circle{animation:d6Spray 1.4s ease-out var(--dl,0s) infinite both}
@keyframes d6Spray{0%{transform:translate(0,0);opacity:0}15%{opacity:1}100%{transform:translate(var(--tx),var(--ty));opacity:0}}
@media (prefers-reduced-motion:reduce){.H .sg6 u,.H .rise,.H .gun6,.H .spr6 circle{animation:none;transform:none;stroke-dashoffset:0;opacity:1}}
"""


def dl(s): return f'--dl: {s:.2f}s'

def hollow5(V, pts, mode, chosen=True, frac=None, delay=0.0, color='blue', op=1.0):
    """the approximate run (round 4 widths) drawn in: pathLength 1, the dash revealed top to bottom"""
    a, b, c = B.HW['chosen' if chosen else 'rest']
    pal = P.PAL[mode]; col = pal[color]; cs = pal['case']; o = ''
    cls = '' if frac is not None else ' class="dw"'
    st = f' style="stroke-dashoffset: {1 - frac:.3f}"' if frac is not None else f' style="{dl(delay)}"'
    for ch in W.chunks(V, pts):
        d = P.pathd(ch)
        o += (f'<path pathLength="1" d="{d}" stroke="{cs}" stroke-width="{a}" opacity="{.92 * op:.2f}" stroke-linecap="round" fill="none"{cls}{st}/>'
              f'<path pathLength="1" d="{d}" stroke="{col}" stroke-width="{b}" opacity="{op}" stroke-linecap="round" fill="none"{cls}{st}/>'
              f'<path pathLength="1" d="{d}" stroke="{cs}" stroke-width="{c}" opacity="{op}" stroke-linecap="round" fill="none"{cls}{st}/>')
    return f'<g class="d5">{o}</g>'

def alift5(V, pts, mode, frac=None, delay=0.0, carpet=None):
    """the approximate lift drawn in: the cable from the bottom station up, then towers and stations fade in"""
    carpet = (pts is CPT) if carpet is None else carpet
    c = P.PAL[mode]; x, y, vis, z, q = P.project(V, pts, lift=11, step=10); o = ''
    cls = '' if frac is not None else ' class="dw"'
    st = f' style="stroke-dashoffset: {1 - frac:.3f}"' if frac is not None else f' style="{dl(delay)}"'
    for ch in P.chunks(x, y, vis):
        d = P.pathd(ch)
        o += (f'<path pathLength="1" d="{d}" stroke="{c["wire"]}" stroke-width="3.4" stroke-linecap="round"{cls}{st}/>'
              f'<path pathLength="1" d="{d}" stroke="{c["case"]}" stroke-width="1.3" stroke-linecap="round"{cls}{st}/>')
    fo = '' if frac is None or frac >= 1 else ' opacity="0"'
    fc = ' class="fi"' if frac is None else ''
    fs = f' style="{dl(delay)}"' if frac is None else ''
    xg, yg, visg, _, _ = P.project(V, pts, step=10); n = len(x); t = ''
    if not carpet:
        for k in range(1, 6):
            i = int(round(k / 6 * (n - 1)))
            if vis[i]: t += f'<path d="M{xg[i]:.1f} {yg[i]:.1f}L{x[i]:.1f} {y[i]:.1f}M{x[i] - 1.6:.1f} {y[i]:.1f}h3.2" stroke="{c["wire"]}" stroke-width="1.15" stroke-linecap="round"/>'
    for i in (0, len(xg) - 1):
        t += f'<rect x="{xg[i] - 3.4:.1f}" y="{yg[i] - 4.2:.1f}" width="6.8" height="5" rx="1.4" fill="{c["st"]}" stroke="{c["wire"]}" stroke-width="1.2"/>'
    return f'<g class="d5">{o}<g{fc}{fs}{fo}>{t}</g></g>'

def pop(x, y, cap=True, L='he', delay=0.0, still=None):
    """the star landing on the line (round 4 mark), popping at the end of the draw; still True: shown, False: not yet"""
    if still is False: return ''
    s = mflag(x, y, cap=cap, L=L)
    if still: return s
    return s.replace('<span class="qnm', '<span class="qnm pop', 1).replace('style="left', f'style="{dl(delay)}; left', 1)

def count(final, steps, delay=0.0):
    """the card number counting up in the draw's time (15 % to 29 % of the loop): stacked values, one shown at a time"""
    vals = list(steps) + [final]; n = len(vals); o = ''; css = ''
    import zlib
    uid = 'c%x' % (zlib.crc32(repr((final, tuple(steps), delay)).encode()) % 0xffffff)
    for i, v in enumerate(vals):
        a = 14 + i * (15 / n); b = 14 + (i + 1) * (15 / n)
        if i == n - 1:
            kf = f'0%,{a:.1f}%{{opacity:0}}{a + .1:.1f}%,100%{{opacity:1}}'
        elif i == 0:
            kf = f'0%,{b:.1f}%{{opacity:1}}{b + .1:.1f}%,100%{{opacity:0}}'
        else:
            kf = f'0%,{a:.1f}%{{opacity:0}}{a + .1:.1f}%,{b:.1f}%{{opacity:1}}{b + .1:.1f}%,100%{{opacity:0}}'
        css += f'@keyframes {uid}{i}{{{kf}}}.H .{uid}{i}{{animation:{uid}{i} 6s linear {delay:.2f}s infinite both}}'
        o += f'<i class="{uid}{i}{" l" if i == n - 1 else ""}">{v}</i>'
    css += f'@media (prefers-reduced-motion:reduce){{.H [class^={uid}]{{animation:none;opacity:0}}.H .{uid}{n - 1}{{opacity:1}}}}'
    return f'<style>{css}</style><span class="cnt">{o}</span>'

# ------------------------------------------------------------------ strings (the handoff holds all four languages)
T5 = {
 'he': dict(tour='חדש העונה', of='%d / %d', side='צד %s', play='סיור', pause='השהיה', again='שוב',
            km='ק״מ', m='מ׳', runs='מסלולים', newblue='מסלול כחול חדש', onmap='מסלול כחול, חדש במפה', approx='הקו במפה משוער',
            approx2='הקווים במפה משוערים', season='26/27', cov_cap='2 מסלולים · 3 רכבלים', cov_ft='תאורת לילה ושלג מלאכותי',
            tbars='מעליות גרירה', carpet='מסוע מקורה', beginners='באזור המתחילים', night='תאורת לילה', building='בהקמה, לפי MTA', lit='מוארים בלילה',
            lit_ft='<bdi>Pirveli</bdi> ו-<bdi>New Goodaura 3</bdi>', snow='שלג מלאכותי', snow_cap='חדשים העונה', snow_new_w='חדשים', guns_w='תותחי שלג', snow_ft='על <bdi>Soliko</bdi> ו-<bdi>Kikilo</bdi>',
            lit_w='מואר', snow_w='שלג מלאכותי', before='לפני שנוסעים', before_cap='הרכבלים עולים', before_ft='Fast Track בסקיפס פרימיום', dec='דצמ׳'),
 'en': dict(tour='New this season', of='%d / %d', side='%s side', play='Tour', pause='Pause', again='Again',
            km='km', m='m', runs='runs', newblue='New blue run', onmap='New on the map', approx='Approximate line',
            approx2='Approximate lines', season='26/27', cov_cap='2 runs · 3 lifts', cov_ft='Night lighting and snowmaking',
            tbars='T-bars', carpet='Covered carpet', beginners='Beginner area', night='Night lighting', building='Being built, per MTA', lit='Lit at night',
            lit_ft='Pirveli and New Goodaura 3', snow='Snowmaking', snow_cap='New this season', snow_new_w='new', guns_w='snow guns', snow_ft='On Soliko and Kikilo',
            lit_w='Lit', snow_w='Snowmaking', before='Before you go', before_cap='Lifts open', before_ft='Fast Track with the Premium Skipass', dec='Dec'),
}

# the stops in mountain order (the strip shows them; colours as the shipped strip: a run its colour, a lift ink)
STOPS5 = [('cp', 'var(--ink)'), ('tb', 'var(--ink)'), ('t3', 'var(--plateB)'), ('night', LAMP), ('snow', ICEB), ('k3', 'var(--plateB)')]
NSTOP = len(STOPS5)

def bar6(cur, fill=None):
    """C-8: a full-width story bar, one segment per stop (9): seen ones in their colour, the current one filling from the
    start edge as its time runs, coming ones a 14 % ink track. No cluster in the middle, no empty sides."""
    o = ''
    for n, (k, c) in enumerate(STOPS5):
        if n == cur:
            st = f'--c: {c}' + (f'; animation: none; transform: scaleX({fill:.2f})' if fill is not None else '')
            o += f'<i style="background: color-mix(in srgb, {c} 28%, transparent)"><u style="{st}"></u></i>'
        else:
            o += f'<i style="background: {c if n < cur else "color-mix(in srgb, var(--ink) 14%, transparent)"}"></i>'
    return f'<div class="sg6" aria-hidden="true">{o}</div>'

def head5(cur, L='he', playing=True, fill=None, cover=False, side=None):
    """C-8: the tour's head. One row (title, an optional side word, the counter of stops, the 36 play or pause button)
    under the story bar. 66 high, at 516 (the chips are hidden while the tour plays, so the cards keep their place)."""
    T = T5[L]
    btn = (si('<path d="M8 5.5v13M16 5.5v13" stroke-width="3"/>', 16, 3) if playing else si(I_PLAY, 16, 0).replace('fill="none"', 'fill="currentColor"'))
    if cur >= NSTOP: btn = si('<path d="M4 12a8 8 0 1 0 2.4-5.7"/><path d="M4 4v4.5h4.5"/>', 18, 2.2)
    lab = T['again'] if cur >= NSTOP else (T['pause'] if playing else T['play'])
    pos = '' if cover else f'<span class="zps"><bdi dir="ltr">{T["of"] % (min(cur, NSTOP - 1) + 1, NSTOP)}</bdi></span>'
    sd = f'<span class="zsd">{T["side"] % "<bdi>Kobi</bdi>"}</span>' if side else ''
    bar = bar6(-1 if cover else (NSTOP if cur >= NSTOP else cur), fill)
    return (f'<div class="qhead qp t6">{bar}<div class="zr1"><b>{T["tour"]}</b>{sd}{pos}'
            f'<span class="pl5" role="button" aria-label="{lab}">{btn}</span></div></div>')

# ------------------------------------------------------------------ the cards (232 x 172; never a word in the number slot)
def panel_shape(lines, col, lift=False, h=110):
    return B.shapebox(B.minishape(lines, col, lift=lift, h=h), col)

def card5(left, on, panel, name, bar, mid, cap='', foot='', capc=None, star=True):
    fs = ' style="font-size: 14px"' if len(name) > 11 else ''
    nm = f'<span class="znm"><i style="background: {bar}"></i><b dir="auto"{fs}>{name}</b></span>'
    stx = f'<span class="st6">{flag(.7)}</span>' if star else ''
    cc = f' style="color: {capc}"' if capc else ''
    capx = f'<span class="zcp"{cc}>{cap}</span>' if cap else ''
    ftx = f'<span class="zft">{foot}</span>' if foot else ''
    return f'<div class="qcard qp" style="left: {left}px;{"" if on else " opacity: .72;"}">{panel}<span class="zmn">{nm}{mid}{capx}{ftx}</span>{stx}</div>'

def big(num, unit, anim=None):
    n = count(num, anim) if anim else num
    return f'<span class="zbg"><b>{n}</b><span>{unit}</span></span>'

def night_panel():
    dots = ''.join(f'<circle cx="{20 + 6 * math.sin(i * .9):.1f}" cy="{30 + i * 12}" r="2.2" fill="#FFD27A"/>' for i in range(6))
    return (f'<span class="zpn nt">{si(I_MOON, 22, 1.8)}<svg width="40" height="60" viewBox="0 10 40 70" aria-hidden="true">'
            f'<path d="M20 16 C26 30 14 42 22 56 S18 74 20 80" stroke="#FFD27A" stroke-width="10" opacity=".18" fill="none"/>{dots}</svg></span>')

def snow_panel(still=False):
    """C-6: a fan snow gun drawn in the app's stroke language pops in and shoots spray (never a photo: none is ours)"""
    g = ('<g class="gun6"%s fill="none" stroke="#2A8FD8" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">'
         '<path d="M22 104V66M14 104h16M22 84l-7 20M22 84l7 20"/>'
         '<g transform="rotate(-38 22 62)"><rect x="12" y="54" width="22" height="16" rx="7" fill="#fff"/><path d="M34 56.5v11"/><circle cx="20" cy="62" r="3.2"/></g></g>') % (' style="animation: none"' if still else '')
    import random
    rnd = random.Random(7); sp = ''
    for i in range(16):
        ang = math.radians(-58 + rnd.uniform(-16, 16)); d = rnd.uniform(16, 34)
        tx, ty = math.cos(ang) * d * .4, math.sin(ang) * d
        sp += (f'<circle cx="31" cy="48" r="{rnd.uniform(1.1, 2):.1f}" fill="#2A8FD8" style="--tx: {tx:.1f}px; --ty: {ty:.1f}px; {dl(i * .085)}"/>')
    spray = f'<g class="spr6">{sp}</g>' if not still else ''.join(
        f'<circle cx="{31 + rnd.uniform(-2, 10):.1f}" cy="{48 - rnd.uniform(4, 26):.1f}" r="1.5" fill="#2A8FD8" opacity="{rnd.uniform(.4, 1):.2f}"/>' for _ in range(12))
    return f'<span class="zpn sn"><svg width="44" height="112" viewBox="2 18 40 92" aria-hidden="true" style="overflow: visible">{spray}{g}</svg></span>'

def stop_card5(k, left, on, L='he', anim=False):
    T = T5[L]; BL = 'var(--plateB)'
    a = (lambda st: st) if anim and on else (lambda st: None)
    if k == 'cover_end':
        pn = f'<span class="zpn go"><b>{si('<path d="M4 12a8 8 0 1 0 2.4-5.7"/><path d="M4 4v4.5h4.5"/>', 18, 2.4)}</b>{T["again"]}</span>'
        return card5(left, on, pn, T['tour'], 'var(--acc)', big(T['season'], ''), T['cov_cap'], T['cov_ft'], star=True)
    if k == 'cover':
        pn = f'<span class="zpn go"><b>{si(I_PLAY, 18, 0).replace("fill=\"none\"", "fill=\"currentColor\"")}</b>{T["play"]}</span>'
        return card5(left, on, pn, T['tour'], 'var(--acc)', big(T['season'], ''), T['cov_cap'], T['cov_ft'], star=True)
    if k == 't3': return card5(left, on, panel_shape([T3], HEX['blue']), 'Tatra 3', BL, big('3.0', T['km'], a(['0.4', '1.1', '1.9', '2.6'])), T['newblue'], T['approx'])
    if k == 'k3': return card5(left, on, panel_shape([K3], HEX['blue']), 'Kobi 3', BL, big('3.0', T['km'], a(['0.4', '1.1', '1.9', '2.6'])), T['newblue'], T['approx'])
    if k == 'k2': return card5(left, on, panel_shape([K2], HEX['blue']), 'Kobi 2', BL, big('2.3', T['km'], a(['0.3', '0.9', '1.5', '2.0'])), T['onmap'], T['approx'])
    if k == 'ng':
        fx = (f'<span class="zfx"><span>{si(I_MOON, 18, 2).replace("currentColor", "#C68A12")}{T["lit_w"]}</span>'
              f'<span>{si(I_GUN, 18, 2).replace("currentColor", ICEB)}{T["snow_w"]}</span></span>')
        return card5(left, on, panel_shape([NG3], HEX['blue']), 'New Goodaura 3', BL, fx, T['newblue'], T['approx'])
    if k == 'tb':
        rows = (f'<span class="zbg rows"><div><b>{count("600", ["150", "300", "450"]) if anim and on else "600"}</b><span>{T["m"]}</span><em>Tatra</em></div>'
                f'<div><b>{count("800", ["200", "400", "600"]) if anim and on else "800"}</b><span>{T["m"]}</span><em>Snow Park</em></div></span>')
        return card5(left, on, panel_shape([TBT, B.TBS], 'var(--ink)', lift=True), T['tbars'], 'var(--ink)', rows, T['building'], T['approx2'])
    if k == 'cp': return card5(left, on, panel_shape([CPT], 'var(--ink)', lift=True, h=60), T['carpet'], 'var(--ink)', big('200', T['m'], a(['50', '100', '150'])), T['building'], T['approx'])
    if k == 'night':
        fx = f'<span class="zfx"><span>{si(I_MOON, 18, 2).replace("currentColor", "#C68A12")}<bdi>New Goodaura</bdi></span></span>'
        return card5(left, on, night_panel(), T['night'], LAMP, fx, T['building'], '', capc='#B07A10')
    if k == 'snow':
        rows = (f'<span class="zbg rows"><div><b>{count("7.5", ["1.9", "3.8", "5.6"]) if anim and on else "7.5"}</b><span>{T["km"]}</span><em class="hb">{T["snow_new_w"]}</em></div>'
                f'<div><b>{count("75", ["20", "40", "60"]) if anim and on else "75"}</b><span>{T["guns_w"]}</span></div></span>')
        return card5(left, on, snow_panel(still=not (anim and on)), T['snow'], ICEB, rows, '', T['snow_ft'])
    if k == 'before':
        pn = f'<span class="zpn bf">{si(I_GOND, 24, 1.8)}</span>'
        return card5(left, on, pn, T['before'], 'var(--acc)', big('20', T['dec']), T['before_cap'], T['before_ft'], star=False)

ORDER = ['cover'] + [s[0] for s in STOPS5]

def cards5(i, L='he', anim=True):
    """the selected card in the middle, its neighbours at the edges (i indexes ORDER: 0 is the cover)"""
    pos = ((i - 1, 330), (i, 79), (i + 1, -172)) if L == 'he' else ((i - 1, -172), (i, 79), (i + 1, 330))
    return ''.join(stop_card5(ORDER[n], left, n == i, L, anim) or '' for n, left in pos if 0 <= n < len(ORDER))

def shelf5(i, L='he', playing=True, fill=None, anim=True):
    return head5(i - 1, L, playing, fill, cover=(i == 0)) + cards5(i, L, anim)

# ------------------------------------------------------------------ the mountain at each stop
def stop_mount(k, mode_fixed=None, frac=None, star=None, L='he'):
    """the camera framed on the stop (the shipped framing: the thing in the free area above the shelf), its line drawn in"""
    st = frac is None
    if k == 't3':
        xa, ya = along(VH, T3, .5)
        ca = anchor(VH, T3, [(xa + 38, ya - 31, 52, 25)], labels=False) or (xa, ya, .5)
        fn = lambda m: hollow5(VH, T3, m, frac=frac)
        ex = lambda tr: qtag(tr(xa, ya)[0] + 38, tr(xa, ya)[1] - 6, 'Tatra 3', None) + pop(*tr(ca[0], ca[1]), L=L, still=star if not st else None)
        return mount_at(VH, T3, fn, ex, cy=270)
    if k == 'tb':
        k_ = 1.3; (xb, yb), (xs, ys) = along(VH, TBT, .5), along(VH, TBS20, .5)
        fn = lambda m: alift5(VH, TBT, m, frac=frac) + B.alift(VH, CPT, m, op=.45) + snowpark_tag(VH, m, frac)
        ex = lambda tr: (qtag(tr(xb, yb)[0] - 40, tr(xb, yb)[1] + 62, 'Tatra T-bar', None, ink=True) + qtag(tr(xs, ys)[0] + 10, tr(xs, ys)[1] - 18, 'Snow Park T-bar', None, ink=True)
                         + pop(*tr(xb, yb), L=L, still=star if not st else None) + pop(*tr(xs, ys), L=L, delay=.12, still=star if not st else None))
        return mount_at(VH, TBT + CPT + B.resample(B.TBS, 10).tolist(), fn, ex, cy=250, s=1.3)
    if k == 'k3':
        xk, yk = along(VK, K3, .42); ck = anchor(VK, K3, [(xk - 44, yk - 29, 48, 25)], box=(8, 8, 1e4, 1e4)) or (xk, yk)
        fn = lambda m: hollow5(VK, K3, m, frac=frac)
        ex = lambda tr: qtag(tr(xk, yk)[0] - 44, tr(xk, yk)[1] - 4, 'Kobi 3', None) + pop(*tr(ck[0], ck[1]), L=L, still=star if not st else None)
        return mount_at(VK, K3, fn, ex, cy=250, k=.8, kobi=True)

def snowpark_tag(V, m, frac):
    """the Snow Park T-bar runs on the old chair's line: no second line; the old line brightens as the T-bar draws"""
    pts = B.TBS; c = P.PAL[m]; x, y, vis, z, q = P.project(V, pts, lift=11, step=10); o = ''
    st = f' style="stroke-dashoffset: {1 - frac:.3f}"' if frac is not None else f' style="{dl(.12)}"'
    cls = '' if frac is not None else ' class="dw"'
    for ch in P.chunks(x, y, vis):
        o += f'<path pathLength="1" d="{P.pathd(ch)}" stroke="{c["wire"]}" stroke-width="2.6" stroke-linecap="round"{cls}{st}/>'
    return f'<g class="d5">{o}</g>'

def night_stop(L='he'):
    """night: only the New Goodaura lighting is new (MTA 9.12.2026; Pirveli was already lit, so it stays a quiet line).
    The mountain under the night palette, the real New Goodaura lift at full strength and its slope (our run
    `New Goodaura`) lighting up with lamp dots."""
    Rn = P.run_path(VH, 'New Goodaura'); xm, ym = P.at(Rn, Rn['cum'][-1] * .5)[:2]
    k = 1.75; Z = lambda x, y: (195 + (x - xm) * k, 290 + (y - ym) * k)
    def lit(m):
        lamp = ('<path d="{d}" stroke="%s" stroke-width="18" opacity=".24" fill="none" class="lampon" style="--dl: .3s"/>'
                '<path d="{d}" stroke="#FFF1CF" stroke-width="3" fill="none" class="lampon" style="--dl: .3s"/>'
                '<path d="{d}" stroke="%s" stroke-width="7" stroke-dasharray="0.1 12" stroke-linecap="round" fill="none" class="lampon" style="--dl: .3s"/>' % (LAMP, LAMP))
        return W.runline(VH, 'New Goodaura', m, lamp)
    lay = lambda mode, lt: (P.details(VH, mode, lt) + svg(VH, B.veil(mode, .5)) + P.runs_svg(VH, mode, 'ghost', glow=False) + P.lifts_svg(VH, mode, lt, dim=True)
                            + P.lifts_svg(VH, mode, lt, only=['New Goodaura']) + svg(VH, lit(mode)))
    zm = ('<div style="position: absolute; left: 0; top: 0; width: 390px; height: 844px; transform-origin: 0 0; transform: translate(%.1fpx, %.1fpx) scale(%s)">%s</div>'
          % (195 - xm * k, 290 - ym * k, k, pic('hero', 'morning', 'night') + both(lay)))
    a_, b_ = Z(*P.at(Rn, Rn['cum'][-1] * .35)[:2])
    return zm + qtag(a_ + 48, b_ - 6, 'New Goodaura', None)

SNOWR = ['Soliko 1', 'Soliko 2', 'Kikilo 1', 'Kikilo 2']
def snow_stop(L='he'):
    """snowmaking: the four runs and New Goodaura 3 lit, frost running down each line (dots travelling with the fall line)"""
    def lay_(m):
        pal = P.PAL[m]; o = ''
        haze = '#D8F1FF' if m == 'day' else ICE
        for k in SNOWR:
            col = pal[P.find(k)['color']]
            o += W.runline(VH, k, m, '<path pathLength="1" d="{d}" class="rise" stroke="%s" stroke-width="15" opacity=".95" fill="none" style="filter: blur(2.5px); --dl: %.2fs"/><path d="{d}" stroke="%s" stroke-width="5.2" fill="none"/><path d="{d}" stroke="%s" stroke-width="2.8" fill="none"/>'
                           '<path pathLength="1" d="{d}" class="frost" stroke="#FFFFFF" stroke-width="9" stroke-linecap="round" fill="none"/>' % (haze, .15 * SNOWR.index(k), pal['case'], col))
        return o
    ex = ''
    for k, dx in (('Soliko 1', 34), ('Kikilo 2', 40)):
        R = P.run_path(VH, k)
        for f in (.5, .55, .45, .6, .4, .65, .35, .7):
            x, y = P.at(R, R['cum'][-1] * f)[:2]
            if y + T0 < 400 and 20 < x < 370: break
        ex += qtag(x + dx + 20, y - 8, k, None, top0=T0, col=HEX[P.find(k)['color']])
    return B.mount(lay_, ex)

FRONT = [('t3', T3), ('tb', TBT), ('cp', CPT), ('sn', TBS20)]
def end_mount(L='he'):
    """the cover and the end: the camera on the whole front, every new line above the shelf, drawn in a cascade
    (120 ms apart), every star on its line (the round 4 merge rule: the Snow Park T-bar's mark merges into the carpet's)"""
    def fn(mode):
        return (hollow5(VH, T3, mode, chosen=False, delay=0)
                + alift5(VH, TBT, mode, delay=.24) + alift5(VH, CPT, mode, delay=.36))
    free = (-1e4, -1e4, 1e4, 1e4); placed = []
    for k, pts in FRONT:
        a_ = anchor(VH, pts, labels=False, box=free) or (*along(VH, pts, .5), .5)
        if any(math.hypot(a_[0] - q[0], a_[1] - q[1]) < 44 for q in placed): continue
        placed.append(a_)
    ex = lambda tr: ''.join(pop(*tr(q[0], q[1]), cap=False, delay=.12 * n) for n, q in enumerate(placed))
    return mount_at(VH, T3 + TBT + CPT, fn, ex, cy=300)

# ------------------------------------------------------------------ the boards
def wn_cover(L='he'):
    """stop 0, the cover: the lens opens on the whole front at rest, every new line draws itself in a cascade"""
    return end_mount(L) + top(L) + shelf5(0, L, playing=False)

def wn_stop(k, L='he'):
    i = ORDER.index(k)
    return stop_mount(k, L=L) + top(L) + shelf5(i, L)

def wn_lifts5(): return wn_stop('tb')

def wn_night5(): return night_stop() + top() + shelf5(ORDER.index('night'))

def wn_snow5(): return snow_stop() + top() + shelf5(ORDER.index('snow'))

def compass6(L='he'):
    """C-7: paused on the Kobi side, the compass (back to the front) and the side pill float above the head, never on it"""
    needle = '<path d="M12 4.5 15 12h-6z" fill="#E5352B" stroke="none"/><path d="M12 19.5 9 12h6z" fill="currentColor" stroke="none"/>'
    return (f'<div class="cmp6"><button class="zc qg" aria-label="{"חזרה לחזית" if L == "he" else "Back to the front"}">{si(needle, 24, 0)}</button>'
            f'<span class="zk qg">{si(I_MTNS, 17, 1.7)}<span>{T5[L]["side"] % "<bdi>Kobi</bdi>"}</span></span></div>')

def wn_kobi5():
    """playing: the tour owns the camera, so the side pill and the compass are hidden; the head says the side"""
    i = ORDER.index('k3')
    return stop_mount('k3') + top() + head5(i - 1, 'he', True, None, side=True) + cards5(i, 'he')

def wn_kobi_paused():
    i = ORDER.index('k3')
    return stop_mount('k3', frac=1, star=True) + top() + compass6() + head5(i - 1, 'he', False, .45, side=True) + cards5(i, 'he', anim=False)

def wn_end(L='he'):
    he = L == 'he'
    return (end_mount(L) + top(L) + head5(NSTOP, L, playing=False, fill=1)
            + stop_card5('k3', 330 if he else -172, False, L) + stop_card5('cover_end', 79, True, L))

def frame_phone(inner):
    return f'<div class="ph"><div>{inner}</div></div>'

def wn_storyboard():
    """one stop frame by frame (Tatra 3): the camera settles, the line draws, the star lands, the stop holds and moves on"""
    o = '<div class="bg5"></div>'
    fr = [('0.0 שנ׳ · המצלמה מגיעה', 'המצלמה ממסגרת את Tatra 3 מעל המדף, בתנועה של 0.8 שנ׳. הקו עוד לא מצויר, והכרטיס כבר במרכז.', 0.0, False, 0.0, '0.0'),
          ('0.8 שנ׳ · הקו נמשך', 'הקו נמשך מלמעלה למטה, 0.9 שנ׳, מהיר בהתחלה ורך בסוף. המספר בכרטיס עולה יחד איתו.', .55, False, 0.0, '1.9'),
          ('1.7 שנ׳ · הכוכב נוחת', 'הכוכב קופץ על הקו, 0.22 שנ׳ עם קפיצה קלה, ורטט קצר אחד.', 1.0, True, 0.0, '3.0'),
          ('1.9 עד 5.1 שנ׳ · עוצרים', 'המקף של התחנה בפס מתמלא במשך 3.2 שנ׳. נגיעה עוצרת, החלקה עוברת לידני. בסוף המדף עובר לבד לתחנה הבאה.', 1.0, True, .7, '3.0')]
    for n, (h, p, frac, star, fill, num) in enumerate(fr):
        x = 40 + (3 - n) * 284
        inner = stop_mount('t3', frac=frac, star=star) + top() + head5(2, 'he', True, fill) + cards5(3, 'he', anim=False).replace('<b>3.0</b>', f'<b>{num}</b>')
        o += f'<div class="sb5" style="left: {x}px; top: 40px">{frame_phone(inner)}<h3>{h}</h3><p>{p}</p></div>'
    # the time line of one stop
    segs = [(0, .8, 'מצלמה', 'var(--line)'), (.8, 1.7, 'קו', 'color-mix(in srgb, var(--plateB) 35%, transparent)'), (1.7, 1.9, '★', 'color-mix(in srgb, var(--acc) 40%, transparent)'), (1.9, 5.1, 'עצירה · הפס מתמלא', 'color-mix(in srgb, var(--ink) 8%, transparent)')]
    tl = ''.join(f'<i style="inset-inline-start: {a / 5.1 * 100:.2f}%; width: {(b - a) / 5.1 * 100:.2f}%; background: {c}">{t}</i>' for a, b, t, c in segs)
    o += f'<div class="tl5" style="left: 40px; right: 40px; top: 720px">{tl}</div>'
    o += ('<div style="position: absolute; left: 40px; right: 40px; top: 768px; font-size: 13px; line-height: 1.5; color: var(--ink2)">'
          'תחנה של רכבל: הכבל נמשך מהתחנה התחתונה למעלה, ואז העמודים והתחנות מופיעים. לילה: ההר עובר לצבעי הלילה בתוך 0.9 שנ׳, והמסלולים המוארים נדלקים אחד אחרי השני. '
          'שלג מלאכותי: ברק של כפור רץ במורד המסלולים כל זמן שהתחנה פתוחה. עם הפחתת תנועה או קורא מסך: אין ניגון אוטומטי, הקווים מופיעים שלמים.</div>')
    return o

def wn_cards(L='he'):
    """every card of the tour, in order, at the real size, and the end card (the cover with replay)"""
    o = '<div class="bg5"></div>'; keys = ORDER + ['cover_end']
    for n, k in enumerate(keys):
        r, c = divmod(n, 4)
        x = 40 + ((3 - c) if L == 'he' else c) * 262; y = 60 + r * 230
        lab = ('כריכה' if L == 'he' else 'Cover') if n == 0 else (('הסוף' if L == 'he' else 'End') if k == 'cover_end' else str(n))
        o += f'<div style="position: absolute; left: {x}px; top: {y - 594}px; width: 232px; height: 800px">{stop_card5(k, 0, True, L, anim=False)}</div>'
        o += f'<div style="position: absolute; left: {x}px; top: {y - 30}px; font-size: 13px; font-weight: 700; color: var(--ink2)">{lab}</div>'
    return o

def wn_route():
    """the order of the stops on the mountain: the front from the hub outward, one turn to Kobi, back to the whole front"""
    o = B.s_rest()
    R = P.run_path(VH, 'Soliko 1'); xs, ys = P.at(R, R['cum'][-1] * .5)[:2]
    Rn = P.run_path(VH, 'New Goodaura'); xn, yn = P.at(Rn, Rn['cum'][-1] * .5)[:2]
    pts = [(B.XC, B.YC), (B.XB, B.YB), (B.X3, B.Y3), (xn, yn + T0), (xs, ys + T0)]
    for n, (x, y) in enumerate(pts):
        o += f'<span class="rt5" style="left: {x:.0f}px; top: {y:.0f}px">{n + 1}</span>'
    path = 'M' + ' L'.join('%.0f %.0f' % p for p in pts) + ' L220 253'
    o += f'<svg width="390" height="844" style="position: absolute; inset: 0" aria-hidden="true"><path d="{path}" stroke="var(--ink)" stroke-width="2" stroke-dasharray="4 5" fill="none" opacity=".55"/></svg>'
    o += '<span class="rt5 k" style="left: 262px; top: 236px">6</span>'
    o += top()
    names = ['מסוע מקורה', 'מעליות גרירה', '<bdi>Tatra 3</bdi>', 'תאורת לילה', 'שלג מלאכותי', '<bdi>Kobi 3</bdi>']
    rows = ''.join(f'<span style="display: flex; align-items: center; gap: 6px; font-size: 12.5px; min-height: 28px; white-space: nowrap"><span class="rt5{" k" if n == 5 else ""}" style="position: static; transform: none; width: 24px; height: 24px; font-size: 12px; flex: none">{n + 1}</span>{t}</span>' for n, t in enumerate(names))
    o += (f'<div class="qsheet qg" style="padding-bottom: 28px; gap: 6px"><span class="qgrab"></span><b style="font-size: 17px">הסדר על ההר</b>'
          f'<div style="display: grid; grid-template-columns: 1fr 1fr 1fr; column-gap: 8px">{rows}</div>'
          f'<span style="font-size: 13px; color: var(--ink2)">פנייה אחת לצד <bdi>Kobi</bdi> (6), וחזרה בסוף להר כולו, עם ״שוב״.</span></div>')
    return o

def wn_know5():
    """WN7 without the entry insurance (Pini, 14.12.2026: never an amount, and it is not new this season): opening, day
    pass (site/data/prices.json, adult 1 day), Fast Track with the Premium Skipass, MTA's 4 cameras as the fourth tile."""
    st2 = B.st2
    tiles = (st2(I_GOND, '20.12', 'פתיחת העונה', 'יום ראשון · לפי MTA', False) + st2(I_TICKET, '120 ₾', 'כרטיס יום', 'מבוגר', False)
             + st2(I_GOND, '<span style="font-size: 26px">Fast Track</span>', 'נתיב מהיר בתור לרכבלים', 'Premium בלבד', False)
             + st2(B.I_CAM, '4', 'מצלמות חיות', 'של MTA', True))
    sheet = (f'<div class="qsheet qg" style="top: 220px"><span class="qgrab"></span><div style="display: flex; align-items: center; gap: 8px; min-height: 40px"><b style="font-size: 20px">לפני שנוסעים</b>'
             f'<span style="margin-inline-start: auto">{B.qnew("חדש העונה")}</span></div><div class="qtiles" style="gap: 10px">{tiles.replace("min-height:180px", "")}</div>'
             f'<a class="qsrc">{B.S["he"]["by_mta"]} <u>MTA</u> {si(I_EXT, 12, 2)}</a></div>')
    return B.s_rest() + '<div style="position: absolute; inset: 0; background: var(--veil)"></div>' + top() + sheet

_approx = B.approx_runs
B.approx_runs = lambda V, mode, keys=('t3',), lit=False, **kw: _approx(V, mode, tuple(k for k in keys if k not in ('ng', 'k2')), lit=lit, **kw)
B.MK = B.place_marks(VH, [('t3', T3), ('tb', TBT), ('cp', CPT), ('sn', TBS20)])
B.MARK_ITEMS = [m for m in B.MARK_ITEMS if m[0] != 'ng']

_B_PHONES = B.phones
def phones():
    base = _B_PHONES()
    base.pop('WN7.dc.html', None)
    # approved boards, made accurate (Pini, 14.12.2026: mark only what is certainly new; nothing announced is "open")
    def fix(key, pairs):
        v = list(base[key]); b_ = v[1]
        for x, y in pairs: b_ = b_.replace(x, y)
        v[1] = b_; base[key] = tuple(v)
    fix('WN2.dc.html', [('גלישת לילה', 'תאורת לילה')])
    fix('WN20.dc.html', [('Tatra 3 ו-New Goodaura 3 בקו חלול', 'Tatra 3 בקו חלול')])
    fix('WN18.dc.html', [('זמן עלייה ותחנות', 'בהקמה'), ('יהיו זמינים בפתיחת העונה', 'לפי MTA, הסיום מתוכנן לדצמבר')])
    base.update({
        'WN3.dc.html': ('הסיור, כריכה: כל החדש נמשך על ההר, ולחיצה על סיור (WN3)', wn_cover(), None),
        'WN4.dc.html': ('תחנה 2: מעליות הגרירה נמשכות מלמטה למעלה (WN4)', wn_lifts5(), None),
        'WN5.dc.html': ('תחנה 4: תאורת לילה חדשה ב-New Goodaura (WN5)', wn_night5(), 'night'),
        'WN6.dc.html': ('תחנה 5: השלג עולה מלמטה, ותותח שלג קופץ בכרטיס (WN6)', wn_snow5(), None),
        'WN11.dc.html': ('תחנה 6: פנייה אחת לצד Kobi, Kobi 3 נמשך (WN11)', wn_kobi5(), None),
        'WN17.dc.html': ('English: a stop of the tour (WN17)', wn_stop('t3', 'en'), None, 'en'),
        'WN21.dc.html': ('תחנה אחת, פריים אחרי פריים (WN21)', wn_storyboard(), None, 'he', 1180, 860),
        'WN22.dc.html': ('הסוף: כל החדש על ההר, ושוב (WN22)', wn_end(), None),
        'WN23.dc.html': ('כל הכרטיסים של הסיור, והסוף (WN23)', wn_cards('he'), None, 'he', 1130, 520),
        'WN24.dc.html': ('English: every card of the tour, and the end (WN24)', wn_cards('en'), None, 'en', 1130, 520),
        'WN25.dc.html': ('הסדר של התחנות על ההר (WN25)', wn_route(), None),
        'WN26.dc.html': ('צד Kobi בהשהיה: המצפן והתווית מעל הראש, לא עליו (WN26)', wn_kobi_paused(), None),
    })
    return base

def wn00():
    li = lambda s: '<li style="margin: 0 0 7px">%s</li>' % s
    col = lambda t, items: '<div style="flex: 1; min-width: 0"><h2 style="font-size: 19px; margin: 0 0 10px">%s</h2><ul style="margin: 0; padding-inline-start: 20px; font-size: 14.5px; line-height: 1.5">%s</ul></div>' % (t, ''.join(li(i) for i in items))
    body = ('<div dir="rtl" style="padding: 36px 44px; font-family: Heebo, system-ui, sans-serif; color: #0E2233; background: #F2F5F9; height: 100%%; box-sizing: border-box">'
            '<h1 style="font-size: 30px; margin: 0 0 6px">חדש העונה, סבב 5: הסיור מצייר את ההר</h1>'
            '<p style="font-size: 15.5px; margin: 0 0 22px; max-width: 1150px">כל תחנה בסיור מציירת את החדש על ההר מול העיניים: המצלמה מגיעה, הקו נמשך, הכוכב נוחת, והמספר בכרטיס עולה. הסיור מתנגן לבד, תחנה אחרי תחנה, בסדר של ההר ולא בסדר של הרשימה. הלוחות זזים: אפשר לראות את התנועה בקנבס.</p>'
            '<div style="display: flex; gap: 36px">%s%s%s</div></div>'
            % (col('מה יש בעמוד', [
                '<b>WN3</b> הכריכה: כל החדש נמשך על ההר, וכפתור סיור. <b>WN21</b> תחנה אחת, פריים אחרי פריים, עם הזמנים.',
                '<b>WN4</b> מעליות הגרירה. <b>WN5</b> תאורת הלילה ב-New Goodaura. <b>WN6</b> שלג מלאכותי. <b>WN11</b> צד Kobi, <b>WN26</b> צד Kobi בהשהיה. <b>WN22</b> הסוף.',
                '<b>WN23, WN24</b> כל הכרטיסים, בעברית ובאנגלית. <b>WN25</b> הסדר של התחנות על ההר. <b>WN17</b> תחנה באנגלית.',
                'שאר הלוחות (הקו החלול, הכוכב, כרטיס מסלול, התפריט) כמו שאישרת.']),
               col('מה השתנה', [
                'רק מה שבטוח חדש: שש התחנות ש-MTA הכריזו עליהן. Tatra 3, Kobi 3, שתי מעליות הגרירה, המסוע המקורה, התאורה החדשה ב-New Goodaura, ו-7.5 ק״מ של שלג מלאכותי. שני מסלולים ו״לפני שנוסעים״ יצאו מהסיור ומהמפה.',
                'מעליות הגרירה, המסוע והתאורה: ״בהקמה, לפי MTA״. שום כרטיס לא אומר שהם פתוחים.',
                'לילה: רק התאורה החדשה ב-New Goodaura, בלי מספר. הרכבל והמסלול האמיתיים נדלקים.',
                'הסיור מתנגן לבד, בסדר של ההר: מסוע, מעליות גרירה, Tatra 3, תאורת לילה, שלג, ורק אז פנייה אחת לצד Kobi. בסוף, ההר כולו והכריכה עם ״שוב״.',
                'הראש של המדף: פס התקדמות לכל הרוחב, קטע לכל תחנה (6), ושורה אחת: חדש העונה, ״3 / 6״ וכפתור עצירה.',
                'צד Kobi: בזמן הסיור אין כפתור ״צד Kobi״ ואין מצפן, והראש אומר ״צד Kobi״. בהשהיה הם צפים מעל הראש (WN26).',
                'שלג מלאכותי: השלג עולה מלמטה במורד המסלולים, ותותח שלג מצויר קופץ בכרטיס. 7.5 ק״מ חדשים, ו-75 תותחי שלג בלי ״חדשים״.']),
               col('שאלות לפיני', [
                '<b>1.</b> לאשר שהסיור מתנגן לבד (5 שניות לתחנה), או רק החלקה ביד עם אותו ציור של הקו? (ההמלצה: מתנגן לבד)',
                '<b>2.</b> לאשר את הסדר של ההר (WN25).',
                '<b>3.</b> לאשר את הטקסטים של הכרטיסים (WN23).'])))
    PB.wide('WN00.dc.html', 'חדש העונה, סבב 5: סיכום (WN00)', body, 1500, 780)

def write_canvas(cj, sizes):
    j = json.load(open(cj, encoding='utf8'))
    for p in j['pages']:
        if p['id'] == B.PAGE: p['name'] = B.PAGE_NAME
    old = [f for f, b in j['boards'].items() if b.get('page') == B.PAGE]
    for f in old: del j['boards'][f]
    j['order'] = [f for f in j['order'] if f not in old]
    rows = [['WN00'], ['WN3', 'WN21'], ['WN4', 'WN5', 'WN6', 'WN11', 'WN26', 'WN22', 'WN25'], ['WN23'], ['WN24', 'WN17'],
            ['WN1', 'WN20'], ['WN2', 'WN8', 'WN9', 'WN10', 'WN14', 'WN15'], ['WN12', 'WN13', 'WN19', 'WN18', 'WN16']]
    y = 0
    for r in rows:
        x = 0; hmax = 0
        for c in r:
            fn = c + '.dc.html'; title, w, h = sizes[fn]; j['boards'][fn] = dict(x=x, y=y, w=w, h=h, title=title, page=B.PAGE); j['order'].append(fn); x += w + 80; hmax = max(hmax, h)
        y += hmax + 180
    j['notes']['t' + B.PAGE] = dict(kind='title1', maxW=2800, page=B.PAGE, x=0, y=-300, text='חדש העונה, סבב 5: הסיור מצייר את ההר')
    j['launch'] = dict(view='canvas', page=B.PAGE)
    open(cj, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')

B.phones = phones
B.wn00 = wn00
B.write_canvas = write_canvas

if __name__ == '__main__':
    # wn3's main titles WN00 by its own round 3 name; fix the title after it runs
    B.main()
    cj = os.path.join(B.PROJ, 'canvas.json'); j = json.load(open(cj, encoding='utf8'))
    if 'WN00.dc.html' in j['boards']: j['boards']['WN00.dc.html']['title'] = 'חדש העונה, סבב 5: סיכום (WN00)'
    if 'WN00.dc.html' in j['boards']: j['boards']['WN00.dc.html']['h'] = 780
    open(cj, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')
