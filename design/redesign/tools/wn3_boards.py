#!/usr/bin/env python3
"""Round 3 of "new this season" (designer D1b, 13.12.2026). Canvas page `new`, boards WN00-WN19, replacing round 2 in place.

What changed from round 2 (wn2_boards.py, whose geometry helpers this reuses):
  1. Fidelity: every piece of app chrome is redrawn from the shipped code, not from the older canvas kit:
     top pill + me button (Shell/TopPillView.swift, MeButton.swift; Android TopPill.kt), the bottom bar with the real runs
     button (Runs/RunsButton.swift, the packaged mountain thumb), record and menu (Shell/Dock.swift), the picture/live switch
     and locate (Shell/StageControls.swift), the shelf head, strip, chips and cards (Runs/RunShelfView.swift), the run card
     (Runs/RunCardView.swift), the menu sheet (Shell/MenuSheet.swift), the pre-season sheet and the station sheet.
     Tokens from GudiDomain/RedesignTokens.swift (the same values as Android). Checked against the CI screenshots of
     ios.yml run 49150724715 (main) and android-qa store scenes; see design/handoff/2026-12-13-whats-new-2/README.md.
  2. The lines are the approximate routes of research/new-runs/approx/approx-routes.json (decision 110), in the
     "approximate route" look (beads on a soft band; lifts as a dotted cable with open station rings). The Snow Park T-bar
     shares the old chair's line: no second line is drawn on it.
  3. Run cards of approximate routes show only MTA's published length; descent, slope and profile say they come with the
     opening. No number computed from an approximate line is shown anywhere.
  4. No snow under the flag (no snow on anything).

Usage: python3 design/redesign/tools/wn3_boards.py [--preview <out dir> <dir with <asset id>.jpg>]"""
import os, sys, json, re, math, glob
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wn2_boards as W
from wn2_boards import P, VH, VK, KB, PB, MB, SL, UX, pic, both, svg, HEX, EN, LAMP, ICE, T0, ic, PROJ, resample
PAGE, PAGE_NAME = 'new', 'חדש העונה, סבב 3 (13.12)'
ROOT = P.ROOT

# ------------------------------------------------------------------ the approximate routes (decision 110)
AP = {r['id']: r for r in json.load(open(os.path.join(ROOT, 'research/new-runs/approx/approx-routes.json')))['routes']}
LN = {k: [EN(g) for g in r['line']] for k, r in AP.items()}
T3, K3, K2, NG3 = LN['tatra-3'], LN['kobi-3'], LN['kobi-2'], LN['new-goodaura-3']
TBT, CPT, TBS = LN['tbar-tatra'], LN['carpet-covered'], LN['tbar-snowpark']
km = lambda m: ('%.1f' % (m / 1000)) if m else None
MTA_KM = {'Tatra 3': km(AP['tatra-3']['mtaLenM']), 'Kobi 3': km(AP['kobi-3']['mtaLenM']), 'Kobi 2': km(AP['kobi-2']['mtaLenM']), 'New Goodaura 3': None}

def alift(V, pts, mode, op=1.0):
    """an approximate lift: the cable dotted (never a solid wire) and two open station rings"""
    c = P.PAL[mode]; x, y, vis, z, q = P.project(V, pts, lift=11, step=10); o = ''
    for ch in P.chunks(x, y, vis):
        d = P.pathd(ch)
        o += f'<path d="{d}" stroke="{c["case"]}" stroke-width="4.2" stroke-dasharray="0.1 5.5" stroke-linecap="round" opacity="{op}"/>'
        o += f'<path d="{d}" stroke="{c["wire"]}" stroke-width="2.4" stroke-dasharray="0.1 5.5" stroke-linecap="round" opacity="{op}"/>'
    xg, yg, visg, _, _ = P.project(V, pts, step=10)
    for i in (0, len(xg) - 1):
        o += f'<circle cx="{xg[i]:.1f}" cy="{yg[i]:.1f}" r="3.8" fill="{c["case"]}" stroke="{c["wire"]}" stroke-width="1.6" opacity="{op}"/>'
    return o

def approx_runs(V, mode, keys=('t3', 'ng'), lit=True, w=4.4, gap=9.5):
    m = {'t3': T3, 'k3': K3, 'k2': K2, 'ng': NG3}
    return ''.join(W.beads(V, m[k], mode, lit=lit, w=w, gap=gap) for k in keys)

def new_lifts(V, mode, op=1.0):
    return alift(V, TBT, mode, op) + alift(V, CPT, mode, op)

along = W.along

# ------------------------------------------------------------------ real tokens and chrome (CSS)
QCSS = """
.H{--glass:rgba(247,250,253,.92);--paper:#FFFDF7;--ink:#0E2233;--ink2:#40556A;--line:rgba(14,34,51,.14);--acc:#6B3FD4;--onacc:#FFFFFF;--onink:#FFFFFF;--halo:rgba(255,255,255,.95);--good:#198549;--veil:rgba(92,114,148,.44);--rred:#E5352B;--plateB:#1F5FC4}
.H .night{--glass:rgba(15,24,40,.92);--paper:#1B2638;--ink:#EAF1F8;--ink2:#A9B9CC;--line:rgba(234,241,248,.18);--acc:#B79CFF;--onacc:#0F1828;--onink:#0F1828;--halo:rgba(6,11,22,.95);--good:#46D08A;--veil:rgba(6,11,22,.58);--plateB:#5B9BFF}
.H .scr{font-family:'Heebo',system-ui,sans-serif}
.H .qg{background:var(--glass);border:1px solid var(--line);box-sizing:border-box}
.H .qp{background:var(--paper);border:1px solid var(--line);box-sizing:border-box}
.H .qme{position:absolute;top:60px;inset-inline-end:12px;width:52px;height:52px;border-radius:26px;display:flex;align-items:center;justify-content:center;color:var(--ink)}
.H .qpill{position:absolute;top:60px;inset-inline-start:12px;inset-inline-end:72px;height:52px;border-radius:26px;display:flex;align-items:center;padding:4px 6px}
.H .qpill .zlf{flex:1;display:flex;align-items:center;gap:10px;min-width:0;padding-inline-end:6px}
.H .qring{position:relative;width:38px;height:38px;flex:none}
.H .qring svg{position:absolute;inset:0}
.H .qring b{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-size:13px;font-weight:600;font-variant-numeric:tabular-nums}
.H .qpill .zt1{font-size:15px;font-weight:700;line-height:1.2;white-space:nowrap}
.H .qpill .zt2{font-size:12px;font-weight:500;color:var(--ink2);line-height:1.25;white-space:nowrap}
.H .qpill .zdv{width:1px;height:28px;background:var(--line);flex:none}
.H .qpill .zwx{display:flex;align-items:center;gap:8px;padding-inline-start:8px;flex:none}
.H .qpill .zwx b{font-size:17px;font-weight:700;font-variant-numeric:tabular-nums;direction:ltr}
.H .qdock{position:absolute;left:12px;right:12px;bottom:42px;height:64px;border-radius:32px;display:flex;align-items:center;gap:8px;padding:0 8px}
.H .qmenu{height:48px;border-radius:24px;background:var(--ink);color:var(--onink);display:flex;align-items:center;gap:8px;padding:0 18px;font-size:16px;font-weight:700;flex:none}
.H .qruns{position:relative;flex:1;height:48px;border-radius:24px;overflow:hidden;background:linear-gradient(#FFFFFF,#EDF5FA);border:1px solid rgba(13,33,51,.10);box-shadow:0 2px 8px rgba(0,0,0,.14);box-sizing:border-box}
.H .night .qruns{background:linear-gradient(#1C2B47,#121C30);border-color:rgba(255,255,255,.12)}
.H .qruns img{position:absolute;top:0;inset-inline-end:0;width:132px;height:48px;object-fit:cover}
.H .qruns .zw{position:absolute;inset-block:0;inset-inline-start:18px;display:flex;align-items:center;gap:7px}
.H .qruns .zw b{font-size:17px;font-weight:700}.H .qruns .zw span{font-size:13.5px;font-weight:700;color:var(--ink2)}
.H .qruns .zcv{position:absolute;inset-block:0;inset-inline-end:12px;display:flex;align-items:center;color:var(--ink);filter:drop-shadow(0 0 3px var(--halo))}
.H .qrec{width:48px;height:48px;border-radius:24px;background:#fff;border:1.5px solid rgba(14,34,51,.18);display:flex;align-items:center;justify-content:center;flex:none;box-sizing:border-box}
.H .qrec i{width:28px;height:28px;border-radius:14px;background:var(--rred)}
.H .night .qrec{background:rgba(255,255,255,.06);border-color:rgba(255,255,255,.55)}
.H .night .qruns img{opacity:.5}
.H .qctl{position:absolute;left:12px;top:590px;width:48px;display:flex;flex-direction:column;gap:8px}
.H .qsw{border-radius:24px;padding:3px;display:flex;flex-direction:column;gap:2px}
.H .qsw span{width:40px;height:40px;border-radius:20px;display:flex;align-items:center;justify-content:center;color:var(--ink)}
.H .qsw span.on{background:var(--ink);color:var(--onink)}
.H .qloc{width:48px;height:48px;border-radius:24px;display:flex;align-items:center;justify-content:center;color:var(--ink)}
.H .qpk{position:absolute;font-size:12.5px;font-weight:600;line-height:1.3;color:var(--ink);text-shadow:0 0 3px var(--halo),0 0 6px var(--halo);text-align:center;white-space:nowrap;transform:translate(-50%,0)}
.H .qpk small{display:block;font-size:11.5px;font-weight:500}
.H .qkobi{position:absolute;height:30px;border-radius:15px;display:flex;align-items:center;gap:6px;padding:0 10px;font-size:14px;font-weight:700;color:var(--ink);transform:translate(-50%,-50%);white-space:nowrap}
.H .qkobi .znb{position:absolute;top:-9px;inset-inline-start:-5px}
.H .qtag{position:absolute;display:flex;flex-direction:column;align-items:center;gap:3px;transform:translate(-50%,-100%);pointer-events:none}
.H .qtag .zp{height:26px;border-radius:8px;background:var(--plateB);color:#fff;border:1.5px solid #fff;display:flex;align-items:center;gap:5px;padding:0 8px;font-size:14px;font-weight:700;white-space:nowrap;box-shadow:0 2px 6px rgba(0,0,0,.18)}
.H .qtag .zp.ink{background:var(--ink);color:var(--onink);border-color:var(--halo)}
.H .qtag .zs{height:20px;border-radius:10px;background:var(--glass);border:1px solid var(--line);font-size:11.5px;font-weight:600;color:var(--ink2);padding:0 8px;display:flex;align-items:center;white-space:nowrap}
.H .qtag .zp .zfl path{stroke:#fff}.H .qtag .zp .zfl .pn{fill:#fff}
.H .qflag{position:absolute;transform:translate(-27%,-100%);pointer-events:none}
.H .qflag .pl{stroke:var(--ink)}.H .qflag .pn{fill:var(--acc);stroke:var(--halo);stroke-width:1.3;paint-order:stroke}
.H .qnew{display:inline-flex;align-items:center;gap:4px;height:22px;padding:0 9px 0 7px;border-radius:11px;background:color-mix(in srgb,var(--acc) 14%,transparent);color:var(--acc);font-size:12.5px;font-weight:700;white-space:nowrap;flex:none}
.H .qnew .pl{stroke:var(--acc)}.H .qnew .pn{fill:var(--acc)}
/* the shelf (RunShelfView) */
.H .qhead{position:absolute;left:12px;right:12px;top:430px;border-radius:22px;padding:11px 14px 12px;box-shadow:0 3px 10px rgba(0,0,0,.12);display:flex;flex-direction:column;gap:8px}
.H .qhead .zr1{display:flex;align-items:center;gap:8px}.H .qhead .zr1 b{flex:1;font-size:15.5px;font-weight:700;line-height:1.25}
.H .qhead .zr1 span{font-size:13px;font-weight:500;color:var(--ink2);white-space:nowrap}
.H .qstrip{height:34px;display:flex;align-items:flex-end;gap:2px}
.H .qstrip i{flex:1;border-radius:99px;display:block}
.H .qchips{position:absolute;inset-inline-start:0;top:522px;height:44px;display:flex;align-items:center;gap:6px;padding:0 12px;white-space:nowrap}
.H .qchip{height:36px;border-radius:18px;padding:0 13px;display:flex;align-items:center;gap:5px;font-size:13px;font-weight:500;color:var(--ink);background:var(--paper);border:1px solid var(--line);box-sizing:border-box;flex:none}
.H .qchip.on{background:var(--ink);color:var(--onink);font-weight:700;border-color:transparent}
.H .qchip.off{opacity:.45}
.H .qcard{position:absolute;top:594px;width:232px;height:172px;border-radius:24px;padding:14px 16px;display:flex;gap:12px;box-shadow:0 4px 14px rgba(0,0,0,.14)}
.H .qcard .zsh{width:52px;flex:none;border-radius:16px;display:flex;align-items:center;justify-content:center}
.H .qcard .zmn{flex:1;min-width:0;display:flex;flex-direction:column}
.H .qcard .znm{display:flex;align-items:center;gap:6px}.H .qcard .znm i{width:6px;height:20px;border-radius:3px;flex:none}
.H .qcard .znm b{font-size:17px;font-weight:700;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .qcard .zbg{margin-top:6px;display:flex;align-items:baseline;gap:4px}
.H .qcard .zbg b{font-size:42px;font-weight:300;line-height:1;font-variant-numeric:tabular-nums}
.H .qcard .zbg span{font-size:15px;font-weight:500;color:var(--ink2)}
.H .qcard .zcp{font-size:12.5px;font-weight:700;color:var(--acc);margin-top:6px;line-height:1.3}
.H .qcard .zft{font-size:12px;color:var(--ink2);margin-top:auto;line-height:1.35}
/* the run card (RunCardView) */
.H .qrc{position:absolute;left:27px;right:27px;border-radius:28px;padding:8px 16px 14px;box-shadow:0 2px 8px rgba(0,0,0,.16);display:flex;flex-direction:column}
.H .qrc .zhd{display:flex;align-items:flex-start;gap:10px;padding-top:6px}
.H .qrc .zsq{width:14px;height:14px;border-radius:3px;flex:none;margin-top:11px}
.H .qrc .znmc{flex:1;min-width:0;display:flex;flex-direction:column;align-items:flex-start;gap:5px}
.H .qrc .znmr{display:flex;align-items:center;gap:8px}
.H .qrc .znmr b{font-size:23px;font-weight:700;direction:ltr;white-space:nowrap}
.H .qrc .zdch{height:22px;border-radius:11px;background:var(--line);padding:0 9px;display:flex;align-items:center;gap:6px;font-size:12.5px;font-weight:700}
.H .qrc .zdch i{width:9px;height:9px;border-radius:50%}
.H .qrc .zway{font-size:13px;color:var(--ink2);direction:ltr}
.H .qrc .zshr{width:44px;height:44px;border-radius:22px;border:1px solid var(--line);display:flex;align-items:center;justify-content:center;flex:none;color:var(--ink)}
.H .qprof{position:relative;height:104px;margin-top:14px;border-radius:14px;background:color-mix(in srgb,var(--ink) 4%,transparent);display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;text-align:center}
.H .qprof::after{content:"";position:absolute;left:12px;right:12px;bottom:14px;border-bottom:1.5px dashed var(--line)}
.H .qprof b{font-size:14px;font-weight:700;display:flex;align-items:center;gap:6px}
.H .qprof a{font-size:12px;color:var(--ink2);display:inline-flex;align-items:center;gap:4px;min-height:24px}
.H .qprof a u{text-underline-offset:3px}
.H .qst{display:grid;grid-template-columns:1fr 1fr 1fr;margin-top:16px}
.H .qst div{display:flex;flex-direction:column;gap:2px;min-width:0}
.H .qst b{font-size:26px;font-weight:300;line-height:1.15;font-variant-numeric:tabular-nums}
.H .qst b.zw{font-size:16px;font-weight:500;color:var(--ink2);line-height:1.9}
.H .qst span{font-size:12px;color:var(--ink2);line-height:1.3;white-space:normal;padding-inline-end:6px}
.H .qride{margin-top:16px;height:50px;border-radius:25px;background:var(--acc);color:var(--onacc);display:flex;align-items:center;justify-content:center;gap:8px;font-size:16px;font-weight:700;width:100%}
.H .qride.wait{opacity:.42}
.H .qride.wait span{font-weight:500}
.H .qvid{margin-top:12px;min-height:48px;border-radius:18px;background:var(--line);display:flex;align-items:center;gap:10px;padding:8px 10px;box-sizing:border-box}
.H .qvid .ztx{flex:1;display:flex;flex-direction:column}.H .qvid .ztx b{font-size:14px;font-weight:700}.H .qvid .ztx span{font-size:12.5px;color:var(--ink2)}
.H .qvid .zup{width:32px;height:32px;border-radius:16px;background:var(--paper);display:flex;align-items:center;justify-content:center;color:var(--ink);flex:none}
.H .qside{position:absolute;width:24px;height:300px;border-radius:24px;background:var(--paper);opacity:.72;border:1px solid var(--line)}
.H .qdots{position:absolute;left:0;right:0;display:flex;justify-content:center;gap:6px}
.H .qdots i{width:6px;height:6px;border-radius:3px;background:color-mix(in srgb,var(--ink) 32%,transparent)}.H .qdots i.on{width:18px;background:var(--ink)}
.H .qh3{font-size:16px;font-weight:700;margin-top:18px}
.H .qcnd{display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:10px}
.H .qcnd div{border:1px solid var(--line);border-radius:14px;padding:8px 12px;display:flex;flex-direction:column}
.H .qcnd b{font-size:23px;font-weight:300}.H .qcnd strong{font-size:13px}.H .qcnd span{font-size:12.5px;color:var(--ink2)}
.H .qempty{font-size:13.5px;color:var(--ink2);margin-top:8px;min-height:44px;display:flex;align-items:center}
.H .qsrc{font-size:12px;color:var(--ink2);display:inline-flex;align-items:center;gap:5px;min-height:44px}
.H .qsrc u{text-underline-offset:3px}
/* sheets (menu, pre-season, station, discovery) */
.H .qsheet{position:absolute;left:0;right:0;bottom:0;border-radius:32px 32px 0 0;padding:10px 16px 34px;display:flex;flex-direction:column;gap:12px;box-sizing:border-box}
.H .qgrab{width:36px;height:5px;border-radius:3px;background:color-mix(in srgb,var(--ink) 22%,transparent);align-self:center;flex:none}
.H .qtrip{display:flex;min-height:112px;border-radius:20px}
.H .qtrip .za{flex:1;padding:16px;display:flex;align-items:center;font-size:17px;font-weight:700}
.H .qtrip .zb{width:112px;border-inline-start:1px dashed var(--line);display:flex;align-items:center;justify-content:center;color:var(--acc)}
.H .qtiles{display:grid;grid-template-columns:1fr 1fr;gap:12px}
.H .qtile{height:128px;border-radius:20px;padding:14px;display:flex;flex-direction:column;gap:6px;box-sizing:border-box;min-width:0}
.H .qtile .zr{display:flex;align-items:center}.H .qtile .zr .ze{margin-inline-start:auto}
.H .qic{width:36px;height:36px;border-radius:18px;background:color-mix(in srgb,var(--acc) 12%,transparent);color:var(--acc);display:flex;align-items:center;justify-content:center;flex:none}
.H .qtile .zt{margin-top:auto;font-size:16px;font-weight:700;white-space:nowrap}
.H .qtile .zl{font-size:13px;color:var(--ink2);line-height:1.3}
.H .qtile.wide{grid-column:1 / -1}
.H .qtile .znum{font-size:40px;font-weight:300;line-height:1;color:var(--acc);font-variant-numeric:tabular-nums}
.H .qfoot{display:flex;gap:12px}.H .qfoot span{flex:1;height:46px;border-radius:23px;border:1px solid var(--line);display:flex;align-items:center;justify-content:center;gap:7px;font-size:14px;font-weight:500}
.H .qseas{border-radius:28px;padding:14px 16px 16px;display:flex;flex-direction:column;gap:14px}
.H .qseas .ztop{display:flex;align-items:center;gap:14px}
.H .qseas .zrg{position:relative;width:84px;height:84px;flex:none;order:2}
.H .qseas .zrg b{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;font-size:34px;font-weight:300}
.H .qseas h2{margin:0;font-size:17px;font-weight:700}.H .qseas p{margin:2px 0 0;font-size:12.5px;color:var(--ink2);line-height:1.4}
.H .qst2{border-radius:20px;padding:14px;display:flex;flex-direction:column;min-height:180px;box-sizing:border-box}
.H .qst2 .zr{display:flex;align-items:center}.H .qst2 .zr .ze{margin-inline-start:auto;color:var(--ink2)}
.H .qst2 .zn{margin-top:auto;font-size:36px;font-weight:300;line-height:1.1;font-variant-numeric:tabular-nums}
.H .qst2 .zt{font-size:14px;font-weight:700;margin-top:4px}.H .qst2 .zs{font-size:12.5px;color:var(--ink2)}
.H .qbtn{height:50px;border-radius:25px;background:var(--acc);color:var(--onacc);display:flex;align-items:center;justify-content:center;gap:8px;font-size:16px;font-weight:700;flex:1}
.H .qbtn.sec{background:var(--glass);color:var(--ink);border:1px solid var(--line);flex:none;padding:0 22px;font-weight:500}
.H .qrow{display:flex;align-items:center;gap:10px;min-height:52px;border-top:1px solid var(--line)}
.H .qrow b{font-size:15px;font-weight:700}.H .qrow span{font-size:13px;color:var(--ink2)}
.H .qmk{position:absolute;display:flex;flex-direction:column;gap:10px}
.H .qmk h3{margin:0;font-size:13px;font-weight:700;color:var(--ink2)}
.H .qmk .rw{display:flex;align-items:center;gap:16px;flex-wrap:wrap}
.H .qmk .bx{border-radius:22px;padding:14px 16px;display:flex;align-items:center;gap:12px}
@keyframes qPl{0%{transform:translate(-27%,-100%) translateY(-22px);opacity:0}4%{transform:translate(-27%,-100%) translateY(3px);opacity:1}7%,93%{transform:translate(-27%,-100%);opacity:1}100%{transform:translate(-27%,-100%);opacity:0}}
@keyframes qFu{0%,4%{transform:scaleX(.1)}9%{transform:scaleX(1.18) skewY(-6deg)}13%{transform:scaleX(.94) skewY(4deg)}18%,100%{transform:none}}
@keyframes qUp{0%,58%{transform:translateY(110%)}66%,94%{transform:none;opacity:1}100%{transform:none;opacity:0}}
.H .qflag.an{animation:qPl 9s cubic-bezier(.3,1.3,.5,1) var(--d,0s) infinite both}
.H .qflag.an .pn{transform-origin:5px 6px;animation:qFu 9s ease-out var(--d,0s) infinite both}
.H .qup{animation:qUp 9s cubic-bezier(.2,.8,.2,1) infinite both}
@media (prefers-reduced-motion:reduce){.H .qflag.an,.H .qflag.an .pn,.H .qup{animation:none}}
"""
MB.CSS = MB.CSS + QCSS

# ------------------------------------------------------------------ icons (SF-symbol-like strokes)
I_PERSON = '<circle cx="12" cy="12" r="9.5"/><circle cx="12" cy="9.6" r="3.4"/><path d="M5.6 18.6c1.4-2.4 3.8-3.6 6.4-3.6s5 1.2 6.4 3.6"/>'
I_WIND = '<path d="M3 9h11.5a2.6 2.6 0 1 0-2.6-2.6"/><path d="M3 13h15a2.8 2.8 0 1 1-2.8 2.8"/><path d="M3 17h7"/>'
I_GRID = '<rect x="4" y="4" width="6.5" height="6.5" rx="1.6"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.6"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.6"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.6"/>'
I_PHOTO = '<rect x="3.5" y="5" width="17" height="14" rx="2.5"/><path d="m4 17 5-5 4 4 2.5-2.5L20 18"/><circle cx="15.5" cy="9.5" r="1.4"/>'
I_CUBE = '<path d="M12 3 4 7.5v9L12 21l8-4.5v-9z"/><path d="M4 7.5 12 12l8-4.5M12 12v9"/>'
I_LOC = '<path d="M20 4 4 11l7 2 2 7z"/>'
I_UP = '<path d="M6 14.5 12 8.5l6 6"/>'
I_SHARE = '<path d="M12 3v12M8 7l4-4 4 4"/><path d="M8 10H6.5A1.5 1.5 0 0 0 5 11.5v8A1.5 1.5 0 0 0 6.5 21h11a1.5 1.5 0 0 0 1.5-1.5v-8A1.5 1.5 0 0 0 17.5 10H16"/>'
I_PLAY = '<path d="M8 5.5v13l10.5-6.5z" fill="currentColor"/>'
I_PLANE = '<path d="M21 12c0-.8-.7-1.4-1.6-1.4H14L9.6 3.5H7.8l2.2 7.1H5.6L4 8.6H2.8L3.8 12l-1 3.4H4l1.6-2h4.4l-2.2 7.1h1.8L14 13.4h5.4c.9 0 1.6-.6 1.6-1.4z" fill="currentColor" stroke="none"/>'
I_TICKET = '<rect x="3.5" y="6.5" width="17" height="11" rx="2.5"/><rect x="7" y="9.5" width="10" height="5" rx="1"/>'
I_PEOPLE = '<circle cx="9" cy="8.5" r="3"/><path d="M3.5 18.5c.8-2.8 3-4.3 5.5-4.3s4.7 1.5 5.5 4.3"/><circle cx="16.5" cy="9" r="2.4"/><path d="M15.5 14.4c2.3 0 4.2 1.3 5 3.8"/>'
I_GAME = '<path d="M7 8h10a4 4 0 0 1 3.9 4.8l-.8 3.6a2.4 2.4 0 0 1-4.1 1.1L14.5 16h-5L8 17.5a2.4 2.4 0 0 1-4.1-1.1l-.8-3.6A4 4 0 0 1 7 8z"/><path d="M8 11v3M6.5 12.5h3"/><circle cx="15.5" cy="12" r=".9" fill="currentColor"/><circle cx="17.5" cy="13.6" r=".9" fill="currentColor"/>'
I_CHART = '<path d="M4 19h16"/><path d="m5 15 4.5-4.5 3.5 3 6-6.5"/><path d="M15 7h4v4"/>'
I_GOND = '<path d="M3.5 5.5 20.5 3.5"/><path d="M12 4.5v3"/><rect x="6.5" y="7.5" width="11" height="10" rx="2.5"/><path d="M6.5 12h11"/><path d="M9.5 17.5v2.5M14.5 17.5v2.5"/>'
I_FORK = '<path d="M7 3v6a2 2 0 0 0 4 0V3M9 9v12"/><path d="M16.5 3c-1.7 1.3-2.5 3.6-2.5 6.5 0 1.5.9 2.5 2.5 2.5V21"/>'
I_GEAR = '<circle cx="12" cy="12" r="3"/><path d="M12 2.5v2.6M12 18.9v2.6M4.6 4.6l1.8 1.8M17.6 17.6l1.8 1.8M2.5 12h2.6M18.9 12h2.6M4.6 19.4l1.8-1.8M17.6 6.4l1.8-1.8"/>'
I_GLOBE = '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c2.6 2.7 3.9 5.7 3.9 9s-1.3 6.3-3.9 9c-2.6-2.7-3.9-5.7-3.9-9S9.4 5.7 12 3z"/>'
I_MTNS = '<path d="m2.5 18 6.5-10 4 6 2.5-3.5L21.5 18z"/><path d="m7 11.2 2 1.6 1.8-1.4"/>'
I_CHEV = '<path d="m14.5 6-6 6 6 6"/>'
I_EXT = '<path d="M14 5h5v5M19 5l-8 8"/><path d="M11 6H7a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h9a2 2 0 0 0 2-2v-4"/>'
I_MOON = '<path d="M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z"/>'
I_GUN, I_TBAR, I_CARPET, I_CAM, I_SHLD = W.P_GUN, W.P_TBAR, W.P_CARPET, W.P_CAM, W.P_SHLD
I_FLAG = W.P_FLAG

def si(p, s=20, w=1.8, fill='none'):
    return f'<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="{fill}" stroke="currentColor" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{p}</svg>'

def flag(s=1.0, cls=''):
    """the "new" mark: a pole and a pennant (no snow under it)"""
    return (f'<svg class="zfl{cls}" width="{12 * s:.0f}" height="{21 * s:.0f}" viewBox="0 0 12 21" fill="none" aria-hidden="true">'
            f'<path class="pl" d="M2.5 20V2" stroke-width="1.9" stroke-linecap="round"/><path class="pn" d="M3.4 2.2 11.6 5.5 3.4 8.9z" stroke-linejoin="round"/></svg>')

def mflag(x, y, s=1.25, an=None, top0=0):
    a = f' an" style="left: {x:.0f}px; top: {y + top0:.0f}px; --d: {an}s' if an is not None else f'" style="left: {x:.0f}px; top: {y + top0:.0f}px'
    return f'<span class="qflag{a}">{flag(s)}</span>'

def qnew(t='חדש'):
    return f'<span class="qnew">{flag(.62)}{t}</span>'

# ------------------------------------------------------------------ strings (from i18n/strings.json; new keys marked)
S = {
 'he': dict(days='ימים לפתיחה', up="הרכבלים עולים ב-20 בדצמ׳", menu='תפריט', runs='מסלולים', km='ק״מ', m='מ׳', drop='מ׳ ירידה', steep='קטע תלול', len_mta='ק״מ, לפי MTA',
            open_='בפתיחה', prof='הפרופיל יהיה זמין בפתיחת העונה', approx='תוואי משוער', by_mta='לפי המפה של', ride='טיסה מעל המסלול', ride_wait='בפתיחת העונה',
            cond='התנאים עכשיו', blue='כחול · קל', kobi_side='צד', share='שיתוף',
            chips=['חדש העונה', 'לפי קושי', 'הארוכים', 'פתוחים', 'שלג חדש', 'בשמש עכשיו', 'גלישת לילה', 'שלג מלאכותי'],
            lens='חדש העונה · 6 חידושים', of='%d מתוך %d', newrun='מסלול כחול חדש', also='גם במפה עכשיו'),
 'en': dict(days='days to opening', up='Lifts start on 20 Dec', menu='Menu', runs='Runs', km='km', m='m', drop='m drop', steep='steepest', len_mta='km, per MTA',
            open_='at opening', prof='The profile comes with the opening', approx='approximate route', by_mta='Based on the map of', ride='Fly over the run', ride_wait='at the opening',
            cond='Conditions now', blue='Blue · easy', kobi_side='side', share='Share',
            chips=['New this season', 'By difficulty', 'Longest', 'Open', 'New snow', 'In the sun now', 'Night skiing', 'Snowmaking'],
            lens='New this season · 6 new', of='%d of %d', newrun='New blue run', also='Now on the map'),
}

# ------------------------------------------------------------------ chrome builders
def ring(p, n=None, size=38, w=3):
    r = (size - w) / 2; c = 2 * math.pi * r
    s = (f'<svg width="{size}" height="{size}" viewBox="0 0 {size} {size}" aria-hidden="true"><circle cx="{size/2}" cy="{size/2}" r="{r:.2f}" fill="none" stroke="var(--line)" stroke-width="{w}"/>'
         f'<circle cx="{size/2}" cy="{size/2}" r="{r:.2f}" fill="none" stroke="var(--acc)" stroke-width="{w}" stroke-linecap="round" stroke-dasharray="{c * p:.1f} {c:.1f}" transform="rotate(-90 {size/2} {size/2})"/></svg>')
    return s

def top(L='he', days=6, temp='−13°'):
    T = S[L]
    me = f'<div class="qme qg" role="button" aria-label="{"אני" if L == "he" else "Me"}">{si(I_PERSON, 26, 1.6)}</div>'
    pill = (f'<div class="qpill qg"><div class="zlf" role="button"><div class="qring">{ring(.78)}<b>{days}</b></div>'
            f'<div style="min-width: 0"><div class="zt1">{T["days"]}</div><div class="zt2">{T["up"]}</div></div></div>'
            f'<div class="zdv"></div><div class="zwx" role="button">{si(I_WIND, 22, 1.7)}<b>{temp}</b></div></div>')
    return pill + me

def dock(L='he', night=False):
    T = S[L]; img = W.__dict__.get('_x')  # unused
    th = 'eb72b084911c66702ce3e7b227082662' if night else ('0ef79fe76ff6aeb8c344f3fe128324d6' if L == 'en' else '0caedf74cbee228325cf2e30f797bd3c')
    mask = 'linear-gradient(to right, #000 0%, #000 46%, transparent 96%)' if L == 'he' else 'linear-gradient(to left, #000 0%, #000 46%, transparent 96%)'
    return (f'<div class="qdock qg"><button class="qmenu">{si(I_GRID, 18, 2)}{T["menu"]}</button>'
            f'<button class="qruns" aria-label="{T["runs"]}, 28"><img alt="" src="/_blob/{th}" style="-webkit-mask-image: {mask}; mask-image: {mask}">'
            f'<span class="zw"><b>{T["runs"]}</b><span>28</span></span><span class="zcv">{si(I_UP, 18, 2.4)}</span></button>'
            f'<button class="qrec" aria-label="{"הקלטה" if L == "he" else "Record"}"><i></i></button></div>')

def controls():
    return (f'<div class="qctl"><div class="qsw qg" role="radiogroup"><span class="on" role="radio">{si(I_PHOTO, 20, 1.8)}</span><span role="radio">{si(I_CUBE, 20, 1.8)}</span></div>'
            f'<button class="qloc qg" aria-label="איפה אני">{si(I_LOC, 20, 1.8)}</button></div>')

def peaks(kobi_new=True, L='he'):
    """the peak names and the Kobi side pill of the picture stage, where the real screen puts them (shell-he-day)"""
    h = 'מ׳' if L == 'he' else 'm'
    o = (f'<div class="qpk" style="left: 99px; top: 183px">Bidara<small dir="rtl">3,174 {h}</small></div>'
         f'<div class="qpk" style="left: 348px; top: 171px">Sadzele<small dir="rtl">3,307 {h}</small></div>'
         f'<div class="qpk" style="left: 350px; top: 308px">Kudebi<small dir="rtl">3,006 {h}</small></div>'
         f'<div class="qpk" style="left: 165px; top: 679px">New Gudauri</div>')
    nb = f'<span class="znb">{flag(.95)}</span>' if kobi_new else ''
    o += f'<div class="qkobi qg" style="left: 220px; top: 253px" dir="{"rtl" if L == "he" else "ltr"}">{nb}{si(I_MTNS, 18, 1.7)}<span>{"צד" if L == "he" else ""} <bdi>Kobi</bdi>{"" if L == "he" else " side"}</span></div>'
    return o

def qtag(x, y, name, sub=None, ink=False, top0=0, newmark=True, col=None):
    fl = flag(.7) if newmark else ''
    cs = f' style="background: {col}"' if col else ''
    return (f'<div class="qtag" style="left: {x:.0f}px; top: {y + top0:.0f}px"><span class="zp{" ink" if ink else ""}"{cs}>{fl}<bdi>{name}</bdi></span>'
            + (f'<span class="zs" dir="auto">{sub}</span>' if sub else '') + '</div>')

# ------------------------------------------------------------------ the mountain behind the shelf and the card (real veil)
def veil(mode, k=1):
    return '<rect width="390" height="844" fill="%s"/>' % (f'rgba(92,114,148,{.44 * k:.2f})' if mode == 'day' else f'rgba(6,11,22,{.58 * k:.2f})')

def mount(fn, extra='', k=1, light=None):
    def lay(mode, lt):
        return P.details(VH, mode, lt) + svg(VH, veil(mode, k)) + P.runs_svg(VH, mode, 'ghost', glow=False) + P.lifts_svg(VH, mode, lt, dim=True) + svg(VH, fn(mode))
    pc = pic('hero', top=T0) if not light else pic('hero', light, 'night', top=T0)
    return SL.stage(pc + both(lay, top=T0) + extra)

def mount_at(V, pts, fn, extra='', cy=225, s=1.0, k=1, view='hero', kobi=False):
    """the mountain moved so that the middle of `pts` sits at (195, cy): the chosen run framed above the card or shelf"""
    x, y, vis = W.proj(V, pts); i = len(x) // 2; cx0, cy0 = float(np.median(x)), float(np.median(y))
    tx, ty = 195 - s * cx0, cy - s * (float(y.min()) + float(y.max())) / 2
    tx = min(0, max(tx, 390 - s * V['W'])); ty = min(ty, 0)
    def lay(mode, lt):
        base = (P.details(V, mode, lt) + svg(V, veil(mode, k)) + P.runs_svg(V, mode, 'ghost', glow=False) + P.lifts_svg(V, mode, lt, dim=True))
        return base + svg(V, fn(mode))
    pc = KB.PB.pic('kobi', '3m', None) if kobi else pic('hero')
    # below the picture: the picture mirrored, under the same veil, so the moved mountain never shows an empty band
    mir = f'<div style="position: absolute; left: 0; top: {V["H"]}px; width: 390px; height: {V["H"]}px; transform: scaleY(-1); transform-origin: 50% 0; filter: brightness(.97)"><div style="position: absolute; inset: 0; transform: translateY(-100%)">{pc}</div></div>'
    mir = f'<div style="position: absolute; left: 0; top: {2 * V["H"]}px; width: 390px; height: {V["H"]}px; transform: scaleY(-1); transform-origin: 50% 0">{pc}<div style="position: absolute; inset: 0; background: var(--veil)"></div></div>'
    inner = mir + pc + both(lay)
    tags = extra(lambda a, b: (s * a + tx, s * b + ty)) if callable(extra) else extra
    return f'<div style="position: absolute; left: 0; top: 0; width: 390px; height: {V["H"]}px; transform-origin: 0 0; transform: translate({tx:.1f}px, {ty:.1f}px) scale({s})">{inner}</div>' + tags

def rest_layer(mode):
    return approx_runs(VH, mode, ('t3', 'ng'), lit=False, w=3.4, gap=8) + new_lifts(VH, mode)

X3, Y3 = along(VH, T3, .3); XN, YN = along(VH, NG3, .45)
XB, YB = along(VH, TBT, .5); XC, YC = along(VH, CPT, .5); XS, YS = along(VH, resample(TBS, 20).tolist(), .5)

def s_rest(L='he'):
    def lay(mode, lt): return svg(VH, rest_layer(mode))
    o = pic('hero', 'morning', 'night') + PB.base('hero', cabins=True) + both(lay)
    o += mflag(X3, Y3 - 2) + mflag(XN, YN - 2) + mflag(XB, YB - 6)
    return o + peaks(L=L)

# ------------------------------------------------------------------ the shelf of what is new
STOPS = [('t3', 'var(--plateB)', 30, 1), ('k3', 'var(--plateB)', 30, 0), ('tb', 'var(--ink)', 24, 1), ('cp', 'var(--ink)', 18, 0), ('ng', LAMP, 24, 1), ('sn', ICE, 24, 0),
         ('k2', 'var(--plateB)', 16, 1), ('g3', 'var(--plateB)', 16, 0), ('kn', 'var(--ink2)', 12, 1)]

def strip(cur, items=None):
    items = items or STOPS; o = ''
    for n, (k, c, h, g) in enumerate(items):
        o += f'<i style="height: {h + (4 if n == cur else 0)}px; background: {c}; opacity: {1 if n == cur else .6}{"; margin-inline-start: 5px" if g and n else ""}"></i>'
    return f'<div class="qstrip">{o}</div>'

def head(title, pos, st):
    return f'<div class="qhead qp"><div class="zr1"><b>{title}</b><span>{pos}</span></div>{st}</div>'

def chips(on=0, L='he', shift=0):
    T = S[L]; o = ''
    for n, t in enumerate(T['chips']):
        cl = ' on' if n == on else (' off' if n == 3 else '')
        lead = flag(.62) if n == 0 else (si(I_MOON, 14, 2) if n == 6 else (si(I_GUN, 14, 2) if n == 7 else ''))
        o += f'<span class="qchip{cl}">{lead}{t}</span>'
    side = 'right' if L == 'he' else 'left'
    return f'<div class="qchips" style="{side}: 0; transform: translateX({shift if L == "he" else -shift}px)">{o}</div>'

def minishape(lines, color, w=40, h=110, bead=True, lift=False):
    allp = np.concatenate([np.asarray(l) for l in lines]); e0, n0 = allp[:, 0].mean(), allp[:, 1].mean()
    s = min((w - 10) / max(np.ptp(allp[:, 0]), 1), (h - 12) / max(np.ptp(allp[:, 1]), 1)); o = ''
    for l in lines:
        q = np.asarray(l); xs = w / 2 + (q[:, 0] - e0) * s; ys = h / 2 - (q[:, 1] - n0) * s
        d = 'M' + ' '.join('%.1f %.1f' % p for p in zip(xs, ys))
        if lift:
            o += f'<path d="{d}" stroke="{color}" stroke-width="2.6" stroke-dasharray="0.1 5" stroke-linecap="round"/>'
            for i in (0, -1): o += f'<circle cx="{xs[i]:.1f}" cy="{ys[i]:.1f}" r="3" fill="var(--paper)" stroke="{color}" stroke-width="1.6"/>'
        else:
            o += f'<path d="{d}" stroke="{color}" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"{" stroke-dasharray=\"0.1 7\"" if bead else ""}/>'
            o += f'<circle cx="{xs[0]:.1f}" cy="{ys[0]:.1f}" r="2.6" fill="#fff" stroke="{color}" stroke-width="1.6"/>'
    return f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}" fill="none" aria-hidden="true">{o}</svg>'

def shapebox(inner, tint):
    return f'<span class="zsh" style="background: color-mix(in srgb, {tint} 12%, transparent)">{inner}</span>'

def card(left, on, shape, tint, name, bar, num, unit, cap, foot, newmark=True, capc=None):
    fs = ' style="font-size: 14px"' if len(name) > 11 else ''
    nm = (f'<span class="znm"><i style="background: {bar}"></i><b dir="auto"{fs}>{name}</b>{flag(.75) if newmark else ""}</span>')
    bg = f'<span class="zbg"><b>{num}</b><span>{unit}</span></span>' if num else ''
    cc = f' style="color: {capc}"' if capc else ''
    return (f'<div class="qcard qp" style="left: {left}px;{"" if on else " opacity: .72;"}">{shapebox(shape, tint)}<span class="zmn">{nm}{bg}'
            f'<span class="zcp"{cc}>{cap}</span><span class="zft">{foot}</span></span></div>')

BLUE = 'var(--plateB)'
def stop_card(k, left, on, L='he'):
    T = S[L]; he = L == 'he'
    if k == 't3': return card(left, on, minishape([T3], HEX['blue']), BLUE, 'Tatra 3', BLUE, MTA_KM['Tatra 3'], T['km'], T['newrun'], ('לפי MTA · תוואי משוער' if he else 'per MTA · approximate route'))
    if k == 'k3': return card(left, on, minishape([K3], HEX['blue']), BLUE, 'Kobi 3', BLUE, MTA_KM['Kobi 3'], T['km'], T['newrun'] + (' · צד Kobi' if he else ' · Kobi side'), ('לפי MTA · תוואי משוער' if he else 'per MTA · approximate route'))
    if k == 'tb': return card(left, on, minishape([TBT, TBS], 'var(--ink)', lift=True), 'var(--ink)', 'מעליות גרירה' if he else 'T-bars', 'var(--ink)', '2', 'חדשות' if he else 'new', 'Tatra ו-Snow Park' if he else 'Tatra and Snow Park', ('600 ו-800 מ׳ · לפי MTA' if he else '600 and 800 m · per MTA'))
    if k == 'cp': return card(left, on, minishape([CPT], 'var(--ink)', lift=True, h=60), 'var(--ink)', 'מסוע מקורה' if he else 'Covered carpet', 'var(--ink)', '200', T['m'], 'חדש באזור המתחילים' if he else 'New, beginner area', ('ליד ראש Goodaura · לפי MTA' if he else 'by the Goodaura top · per MTA'))
    if k == 'ng': return card(left, on, si(I_MOON, 30, 1.7).replace('currentColor', '#C68A12'), LAMP, 'גלישת לילה' if he else 'Night skiing', LAMP, '2', 'מסלולים' if he else 'runs', 'מוארים בלילה' if he else 'lit at night', 'השעות יפורסמו' if he else 'Hours to be published')
    if k == 'sn': return card(left, on, si(I_GUN, 30, 1.7).replace('currentColor', '#2A8FD8'), '#2A8FD8', 'שלג מלאכותי' if he else 'Snowmaking', '#2A8FD8', '12.5', T['km'], '7.5 ק״מ חדשים' if he else '7.5 km new', '75 תותחים · 7 מסלולים' if he else '75 guns · 7 runs')

def stop_cards(i, L='he'):
    keys = [s[0] for s in STOPS]; pos = ((i - 1, 330), (i, 79), (i + 1, -172)) if L == 'he' else ((i - 1, -172), (i, 79), (i + 1, 330))
    return ''.join(stop_card(keys[n], left, n == i, L) or '' for n, left in pos if 0 <= n < 6)

def shelf(i, L='he', on=0, title=None, pos=None, st=None, cds=None, shift=0):
    T = S[L]
    return head(title or T['lens'], pos or T['of'] % (i + 1, 9), st or strip(i)) + chips(on, L, shift) + (cds if cds is not None else stop_cards(i, L))

# ------------------------------------------------------------------ the run card of a new run (only MTA's length is shown)
RUNS = {'Tatra 3': dict(way='Goodaura ↓ Shino'), 'Kobi 3': dict(way='Kobi ↓ Kobi'), 'Kobi 2': dict(way='Kobi ↓ Kobi'), 'New Goodaura 3': dict(way='New Goodaura ↓ New Goodaura')}

def rcard(run='Tatra 3', L='he', state='peek', top_=330):
    T = S[L]; he = L == 'he'; R = RUNS[run]
    hd = (f'<div class="zhd"><span class="zsq" style="background: {BLUE}"></span><div class="znmc"><div class="znmr"><b>{run}</b>{qnew("חדש" if he else "New")}</div>'
          f'<span class="zdch"><i style="background: {BLUE}"></i>{T["blue"]}</span><span class="zway">{R["way"]}</span></div>'
          f'<button class="zshr" aria-label="{T["share"]}">{si(I_SHARE, 20, 1.8)}</button></div>')
    prof = (f'<div class="qprof"><b>{flag(.8)}{T["prof"]}</b><a>{T["approx"]} · {T["by_mta"]} <u>MTA</u> {si(I_EXT, 12, 2)}</a></div>')
    L_ = MTA_KM.get(run)
    lc = f'<b>{L_}</b>' if L_ else f'<b class="zw">{T["open_"]}</b>'
    st = (f'<div class="qst"><div>{lc}<span>{T["len_mta"]}</span></div><div><b class="zw">{T["open_"]}</b><span>{T["drop"]}</span></div>'
          f'<div><b class="zw">{T["open_"]}</b><span>{T["steep"]}</span></div></div>')
    ride = f'<button class="qride wait" disabled>{si(I_PLAY, 16, 0)}{T["ride"]} <span>· {T["ride_wait"]}</span></button>'
    vid = f'<div class="qvid"><span class="ztx"><span dir="auto"><bdi dir="ltr">−13°</bdi> · {T["cond"]}</span></span><span class="zup">{si(I_UP, 17, 2.4)}</span></div>'
    inner = hd + prof + st + ride
    if state == 'open':
        inner += (f'<div class="qh3">{"התנאים במסלול" if he else "Conditions on the run"}</div><div class="qcnd">'
                  f'<div><b><bdi dir="ltr">−9°</bdi></b><strong>{"למעלה" if he else "Top"}</strong><span>{"רוח 18 קמ״ש" if he else "wind 18 km/h"}</span></div>'
                  f'<div><b><bdi dir="ltr">−5°</bdi></b><strong>{"למטה" if he else "Bottom"}</strong><span>{"רוח 7 קמ״ש" if he else "wind 7 km/h"}</span></div></div>'
                  f'<div class="qh3">{"סרטונים מהמסלול" if he else "Videos from the run"}</div>'
                  f'<div class="qempty">{"המסלול חדש, עוד אין ממנו סרטונים" if he else "The run is new, no videos from it yet"}</div>')
        b = f'<div class="qrc qp" style="top: {top_}px; bottom: 0; border-radius: 28px 28px 0 0">{inner}</div>'
        return b
    inner += vid
    b = f'<div class="qrc qp" style="top: {top_}px">{inner}</div>'
    b += f'<div class="qside" style="left: -12px; top: {top_ + 66}px"></div><div class="qside" style="right: -12px; top: {top_ + 66}px"></div>'
    return b + f'<div class="qdots" style="top: {top_ + 450}px" aria-hidden="true">' + ''.join('<i class="%s"></i>' % ('on' if i == 3 else '') for i in range(7)) + '</div>'

def t3mount(tag=True, measured=False, L='he', cy=222):
    fn = (lambda m: W.solid(VH, T3, m)) if measured else (lambda m: W.beads(VH, T3, m))
    xa, ya = along(VH, T3, .5)
    tg = (lambda tr: qtag(tr(xa, ya)[0] + 38, tr(xa, ya)[1] - 6, 'Tatra 3', None if measured else S[L]['approx'], newmark=not measured)) if tag else ''
    return mount_at(VH, T3, fn, tg, cy=cy)

# ------------------------------------------------------------------ the screens
def wn_rest():
    return s_rest() + top() + controls() + dock()

def tile(icon, title, line, end='', cls=''):
    return (f'<div class="qtile qg{cls}" role="button"><span class="zr"><span class="qic">{si(icon, 17, 1.8)}</span><span class="ze">{end}</span></span>'
            f'<span class="zt">{title}</span><span class="zl">{line}</span></div>')

def wn_discover():
    def lay(mode, lt): return svg(VH, veil(mode, .6) + approx_runs(VH, mode, ('t3', 'ng')) + new_lifts(VH, mode))
    o = pic('hero', 'morning', 'night') + PB.base('hero', cabins=False) + both(lay)
    o += mflag(X3, Y3 - 2, 1.5, an=.2) + mflag(XB, YB - 6, 1.5, an=1.0) + mflag(XN, YN - 2, 1.5, an=1.8)
    o += peaks() + top()
    tiles = (tile(I_FLAG, '2 מסלולים', 'Tatra 3, Kobi 3') + tile(I_TBAR, '3 רכבלים', 'גרירה ומסוע') + tile(I_MOON, 'גלישת לילה', 'ו-7.5 ק״מ שלג מלאכותי'))
    sheet = (f'<div class="qsheet qg qup" style="padding-bottom: 34px"><span class="qgrab"></span>'
             f'<div style="display: flex; align-items: center; gap: 10px; min-height: 40px"><span class="qnew" style="height: 28px; font-size: 14px">{flag(.8)}26/27</span><b style="font-size: 22px">חדש העונה</b></div>'
             f'<div class="qtiles" style="grid-template-columns: 1fr 1fr 1fr; gap: 8px">{tiles.replace("qtile qg", "qtile qp").replace("height:128px", "")}</div>'
             f'<div style="display: flex; gap: 8px"><button class="qbtn">{si(I_PLAY, 16, 0)}סיור על ההר</button><button class="qbtn sec">אחר כך</button></div></div>')
    return o + sheet

def wn_tour(i=0, L='he'):
    return t3mount(L=L, cy=300) + top(L) + shelf(i, L)

def wn_lifts():
    def fn(m): return alift(VH, TBT, m) + alift(VH, CPT, m)
    def ex(tr):
        (b1, b2), (c1, c2), (s1, s2) = tr(XB, YB), tr(XC, YC), tr(XS, YS)
        return qtag(b1 - 40, b2 + 62, 'Tatra T-bar', 'תוואי משוער', ink=True) + qtag(c1 - 30, c2 - 18, 'מסוע מקורה', None, ink=True) + qtag(s1 + 62, s2 + 8, 'Snow Park T-bar', 'על הקו של הרכבל', ink=True)
    pts = TBT + CPT + resample(TBS, 10).tolist()
    return mount_at(VH, pts, fn, ex, cy=250, s=1.3) + top() + shelf(2)

def night_layer(m):
    lamp = ('<path d="{d}" stroke="%s" stroke-width="18" opacity=".22" fill="none"/><path d="{d}" stroke="#FFF1CF" stroke-width="3" fill="none"/>'
            '<path d="{d}" stroke="%s" stroke-width="7" stroke-dasharray="0.1 12" stroke-linecap="round" fill="none"/>' % (LAMP, LAMP))
    o = W.runline(VH, 'Pirveli', m, lamp)
    for ch in W.chunks(VH, NG3): o += f'<path d="{P.pathd(ch)}" stroke="{LAMP}" stroke-width="18" opacity=".22" fill="none"/>'
    return o + W.beads(VH, NG3, m, color='blue', lit=False, w=4.6, gap=9) + ''.join(
        f'<path d="{P.pathd(ch)}" stroke="{LAMP}" stroke-width="7" stroke-dasharray="0.1 18" stroke-dashoffset="9" stroke-linecap="round" fill="none"/>' for ch in W.chunks(VH, NG3))

def wn_night():
    R = P.run_path(VH, 'Pirveli'); xp, yp = P.at(R, R['cum'][-1] * .5)[:2]
    Z = lambda x, y: (195 + (x - 165) * 1.75, 300 + (y - 630) * 1.75)
    lay = lambda mode, lt: P.details(VH, mode, lt) + svg(VH, veil(mode, .5)) + P.runs_svg(VH, mode, 'ghost', glow=False) + P.lifts_svg(VH, mode, lt, dim=True) + svg(VH, night_layer(mode))
    zm = '<div style="position: absolute; left: 0; top: 0; width: 390px; height: 844px; transform-origin: 165px 630px; transform: translate(30px, -330px) scale(1.75)">%s</div>' % (pic('hero') + both(lay))
    (a, b), (c, d) = Z(xp, yp), Z(XN, YN)
    ex = qtag(a + 40, b - 6, 'Pirveli', None, newmark=False, col=HEX['green']) + qtag(c - 50, d - 8, 'New Goodaura 3', 'תוואי משוער')
    st = strip(0, [('a', LAMP, 30, 0), ('b', LAMP, 30, 0)])
    sh1 = shapebox(minishape([NG3], LAMP), LAMP).replace('class="zsh"', 'class="zsh" ')
    c1 = card(79, True, minishape([NG3], '#C68A12'), LAMP, 'New Goodaura 3', BLUE, '', '', 'מואר בלילה · מסלול חדש במפה', 'השעות יפורסמו · תוואי משוער', capc='#B07A10')
    c2 = card(-172, False, PB.mini('Pirveli', 40, 110), HEX['green'], 'Pirveli', HEX['green'], '', '', 'מואר בלילה', 'השעות יפורסמו', newmark=False, capc='#B07A10')
    return zm + ex + top() + shelf(0, on=6, title='גלישת לילה · 2 מסלולים מוארים', pos='1 מתוך 2', st=st, cds=c1 + c2, shift=520)

SNOWK = ['Soliko 1', 'Kikilo 2', 'Goodaura 1', 'Goodaura 2', 'New Goodaura', 'Pirveli']

def snow_layer(m):
    pal = P.PAL[m]; o = ''
    for k in SNOWK:
        c = pal[P.find(k)['color']]
        o += W.runline(VH, k, m, '<path d="{d}" stroke="%s" stroke-width="13" opacity=".85" fill="none" style="filter: blur(3px)"/><path d="{d}" stroke="%s" stroke-width="5.2" fill="none"/><path d="{d}" stroke="%s" stroke-width="2.8" fill="none"/>'
                       % ('#D8F1FF' if m == 'day' else ICE, pal['case'], c))
    for ch in W.chunks(VH, NG3): o += f'<path d="{P.pathd(ch)}" stroke="{"#D8F1FF" if m == "day" else ICE}" stroke-width="13" opacity=".85" fill="none" style="filter: blur(3px)"/>'
    return o + W.beads(VH, NG3, m, lit=False, w=4, gap=9)

def wn_snow():
    ex = ''
    for k, dx in (('Soliko 1', 30), ('Kikilo 2', 40)):
        R = P.run_path(VH, k); x, y = P.at(R, R['cum'][-1] * .4)[:2]; ex += mflag(x, y - 2, top0=T0) + qtag(x + dx, y - 8, k, None, top0=T0, newmark=False, col=HEX[P.find(k)['color']])
    for k in SNOWK[2:]:
        R = P.run_path(VH, k); x, y = P.at(R, R['cum'][-1] * .3)[:2]
        ex += ('<span class="qg" style="position: absolute; left: %.0fpx; top: %.0fpx; transform: translate(-50%%, -50%%); width: 24px; height: 24px; border-radius: 50%%; display: flex; align-items: center; justify-content: center; color: #2A8FD8">%s</span>'
               % (x, y + T0, si(I_GUN, 14, 2)))
    f = PB.facts('Soliko 1'); f2 = PB.facts('Kikilo 2')
    st = strip(0, [('a', BLUE, 30, 0), ('b', BLUE, 30, 0), ('c', BLUE, 22, 1), ('d', BLUE, 22, 0), ('e', BLUE, 22, 0), ('f', HEX['green'], 22, 0), ('g', BLUE, 22, 0)])
    c1 = card(79, True, PB.mini('Soliko 1', 40, 110), HEX[f['color']], 'Soliko 1', HEX[f['color']], '%.1f' % (f['len'] / 1000), 'ק״מ', 'תותחי שלג חדשים העונה', '%d מ׳ ירידה · כחול' % f['drop'], capc='#1F7FC4')
    c2 = card(-172, False, PB.mini('Kikilo 2', 40, 110), HEX[f2['color']], 'Kikilo 2', HEX[f2['color']], '%.1f' % (f2['len'] / 1000), 'ק״מ', 'תותחי שלג חדשים העונה', '', capc='#1F7FC4')
    return mount(snow_layer, ex) + top() + shelf(0, on=7, title='שלג מלאכותי · 7.5 ק״מ חדשים', pos='1 מתוך 7', st=st, cds=c1 + c2, shift=600)

def st2(icon, num, title, sub, end=True):
    return (f'<div class="qst2 qp" role="button"><span class="zr"><span class="qic">{si(icon, 17, 1.8)}</span>{"<span class=ze>" + si('<path d="m9.5 6 6 6-6 6"/>', 18, 2) + "</span>" if end else ""}</span>'
            f'<span class="zn" dir="ltr" style="text-align: left">{num}</span><span class="zt">{title}</span><span class="zs">{sub}</span></div>')

def wn_know():
    tiles = (st2(I_GOND, '20.12', 'פתיחת העונה', 'יום ראשון · לפי MTA', False) + st2(I_TICKET, '120 ₾', 'כרטיס יום, בלי שינוי', 'כמו בעונה שעברה', False)
             + st2(I_SHLD, '30,000 ₾', 'ביטוח בכניסה לגאורגיה', 'חובה מ-1.1.2026', False) + st2(I_GOND, '<span style="font-size: 26px">Fast Track</span>', 'נתיב מהיר ב-4 רכבלים', 'Premium בלבד', False))
    cam = (f'<div class="qrow" style="border-top: 0; border-radius: 20px; padding: 0 14px; min-height: 64px" role="button"><span class="qic">{si(I_CAM, 18, 1.8)}</span>'
           f'<span style="flex: 1; display: flex; flex-direction: column"><b>מצלמות חיות</b><span>4 מצלמות של MTA</span></span><span style="color: var(--ink2)">{si(I_CHEV, 18, 2)}</span></div>')
    sheet = (f'<div class="qsheet qg" style="top: 150px"><span class="qgrab"></span><div style="display: flex; align-items: center; gap: 8px; min-height: 40px"><b style="font-size: 20px">לפני שנוסעים</b>'
             f'<span style="margin-inline-start: auto">{qnew("חדש העונה")}</span></div><div class="qtiles" style="gap: 10px">{tiles.replace("min-height:180px", "")}</div>'
             f'{cam.replace("class=\"qrow\"", "class=\"qrow qp\"")}<a class="qsrc">{S["he"]["by_mta"]} <u>MTA</u> {si(I_EXT, 12, 2)}</a></div>')
    return s_rest() + '<div style="position: absolute; inset: 0; background: var(--veil)"></div>' + top() + sheet

def wn_kobi(night=False):
    mode = 'night' if night else 'day'
    xk, yk = along(VK, K3, .42); x2, y2 = along(VK, K2, .5)
    tg = lambda tr: qtag(tr(xk, yk)[0] - 44, tr(xk, yk)[1] - 4, 'Kobi 3', 'תוואי משוער') + qtag(tr(x2, y2)[0] + 40, tr(x2, y2)[1] - 4, 'Kobi 2', None)
    o = mount_at(VK, K3, lambda m: W.beads(VK, K2, m, lit=False, w=3.6, gap=8) + W.beads(VK, K3, m), tg, cy=250, k=.8, kobi=True)
    kc = f'<button class="qkobi qg" style="left: auto; top: 568px; inset-inline-start: 12px; transform: none" aria-label="צד Kobi. סיבוב חזרה">{si(I_MTNS, 18, 1.7)}<span>צד <bdi>Kobi</bdi></span></button>'
    return o + top() + kc + rcard('Kobi 3', top_=350).replace('qdots" style="top: 800px', 'qdots" style="top: 806px')

def wn_menu():
    th = ''.join(f'<span style="width: 26px; height: 26px; border-radius: 13px; margin-inline-start: -8px; border: 2px solid var(--paper); background: {c}"></span>' for c in ('#1F5FC4', '#7FA7D6', '#E9EEF4'))
    newt = (f'<div class="qtile qg wide" role="button" style="height: 104px"><span class="zr"><span class="qic">{flag(1.05)}</span><span class="ze znum">6</span></span>'
            f'<span class="zt">חדש העונה</span><span class="zl">2 מסלולים, 3 רכבלים, לילה ושלג</span></div>').replace('class="pl"', 'class="pl" style="stroke: var(--acc)"').replace('class="pn"', 'class="pn" style="fill: var(--acc)"')
    # code order (MenuSheet.tiles): ski pass, group, games, my days, lifts, food; in RTL the first is on the right
    tiles = (tile(I_TICKET, 'כרטיס סקי', '390 · 4 ימים') + tile(I_PEOPLE, 'הקבוצה שלי', 'הזמנת חברים לטיול')
             + tile(I_GAME, 'משחקים', '5 משחקים · גם בלי קליטה', '<span style="display: flex">%s</span>' % th) + tile(I_CHART, 'הימים שלי', 'יום גלישה לדוגמה')
             + tile(I_GOND, 'רכבלים ומזג אוויר', 'נפתחים ב-20 בדצמ׳, בעוד 6 ימים') + tile(I_FORK, 'אוכל ושתייה', '25 מקומות, בכפר ועל ההר'))
    sheet = (f'<div class="qsheet qg" style="top: 290px; padding-top: 10px"><span class="qgrab"></span>'
             f'<div class="qtrip qg"><span class="za">10 בינו׳ – 15 בינו׳ · 4 ימי סקי</span><span class="zb">{si(I_PLANE, 26, 0)}</span></div>'
             f'{newt}<div class="qtiles">{tiles}</div></div>')
    return s_rest() + '<div style="position: absolute; inset: 0; background: var(--veil)"></div>' + top() + sheet

def wn_season():
    rg = ring(.62, size=84, w=5)
    top_ = (f'<div class="ztop"><div style="flex: 1; min-width: 0"><h2>הרכבלים עולים ב-20 בדצמ׳</h2><p>יום ראשון · לפי MTA · מתוכננת, יכולה להשתנות עם השלג</p></div>'
            f'<div class="zrg">{rg}<b>6</b></div></div>')
    tl = (f'<div class="qtiles" style="gap: 12px">{st2(I_TICKET, "390₾", "כרטיס 4 ימים · מבוגר", "בקופה בכפר")}{st2(I_PLANE, "27", "ימים לטיסה", "4 ימי סקי · 11 עד 14.1")}</div>')
    nw = (f'<div class="qst2 qp" role="button" style="min-height: 0; flex-direction: row; align-items: center; gap: 12px; padding: 12px 14px">'
          f'<span class="qic" style="width: 44px; height: 44px; border-radius: 22px">{flag(1.15)}</span>'
          f'<span style="flex: 1; display: flex; flex-direction: column"><span class="zt" style="margin: 0">חדש העונה</span><span class="zs">2 מסלולים, 3 רכבלים, לילה ושלג</span></span>'
          f'<span style="font-size: 34px; font-weight: 300; color: var(--acc); line-height: 1">6</span><span style="color: var(--ink2)">{si(I_CHEV, 18, 2)}</span></div>').replace('class="pl"', 'class="pl" style="stroke: var(--acc)"')
    sheet = f'<div class="qseas qg" style="position: absolute; left: 12px; right: 12px; bottom: 30px"><span class="qgrab"></span>{top_}{tl}{nw}</div>'
    return s_rest() + top() + sheet

def wn_liftcard():
    """a new lift has its own card, like the station sheet, with its approximate shape at the start"""
    def fn(m): return alift(VH, TBT, m) + alift(VH, CPT, m, op=.5)
    ex = lambda tr: qtag(tr(XB, YB)[0] - 40, tr(XB, YB)[1] + 62, 'Tatra T-bar', 'תוואי משוער', ink=True)
    shp = shapebox(minishape([TBT], 'var(--ink)', lift=True, h=90), 'var(--ink)').replace('class="zsh"', 'class="zsh" style="width: 52px; height: 104px; border-radius: 16px; display: flex; align-items: center; justify-content: center; background: color-mix(in srgb, var(--ink) 10%, transparent)"')
    card_ = (f'<div class="qsheet qp" style="left: 12px; right: 12px; bottom: 30px; border-radius: 28px; padding: 10px 16px 16px; gap: 10px"><span class="qgrab"></span>'
             f'<div style="display: flex; gap: 14px; align-items: center">{shp}<div style="flex: 1; min-width: 0; display: flex; flex-direction: column; gap: 4px">'
             f'<div style="display: flex; align-items: center; gap: 8px"><b style="font-size: 22px">מעלית גרירה <bdi>Tatra</bdi></b>{qnew()}</div>'
             f'<span style="font-size: 13px; color: var(--ink2)">600 מ׳ · לפי MTA</span>'
             f'<span style="font-size: 13px; color: var(--ink2)">ליד ראש <bdi>Goodaura</bdi>, מעל הפיצול של <bdi>Tatra</bdi></span></div></div>'
             f'<div class="qrow"><span class="qic">{si(I_GOND, 17, 1.8)}</span><span style="flex: 1; display: flex; flex-direction: column"><b>זמן עלייה ותחנות</b><span>יהיו זמינים בפתיחת העונה</span></span></div>'
             f'<div class="qrow" style="padding-bottom: 0"><span class="qic">{flag(.95)}</span><span style="flex: 1; display: flex; flex-direction: column"><b>{S["he"]["approx"]}</b>'
             f'<span>{S["he"]["by_mta"]} <u>MTA</u></span></span><span style="color: var(--ink2)">{si(I_EXT, 16, 2)}</span></div></div>').replace('class="pl"', 'class="pl" style="stroke: var(--acc)"')
    return mount_at(VH, TBT + CPT, fn, ex, cy=300, s=1.3) + top() + card_

def wn_confirm():
    A = lambda s: '<div class="lay2 svA">%s</div>' % s
    B = lambda s: '<div class="lay2 svB">%s</div>' % s
    o = A(t3mount()) + B(t3mount(measured=True)) + top()
    meas = rcard('Tatra 3').replace(qnew('חדש'), qnew('חדש'))
    meas = re.sub(r'<div class="qprof">.*?</div>', '<div class="qprof" style="background: none"><span style="font-size: 13px; color: var(--ink2)">הפרופיל של המסלול, מהקו שנמדד</span></div>', meas, flags=re.S)
    meas = meas.replace(f'<b class="zw">{S["he"]["open_"]}</b><span>{S["he"]["drop"]}</span>', '<b>536</b><span>מ׳ ירידה</span>', 1)
    meas = meas.replace(f'<b class="zw">{S["he"]["open_"]}</b><span>{S["he"]["steep"]}</span>', '<b>19°</b><span>קטע תלול</span>', 1)
    meas = meas.replace(S['he']['len_mta'], 'ק״מ אורך').replace('qride wait" disabled', 'qride"').replace(f' <span>· {S["he"]["ride_wait"]}</span>', '')
    return o + A(rcard('Tatra 3')) + B(meas)

def wn_share():
    def lay(mode, lt): return svg(VH, W.beads(VH, T3, mode, w=5, gap=10))
    crop = ('<div style="position: absolute; left: %dpx; top: %dpx; width: 390px; height: 844px; transform: scale(1.5); transform-origin: %dpx %dpx">%s</div>'
            % (150 - X3, 150 - Y3, X3, Y3, pic('hero', 'sunset', 'night') + both(lay) + mflag(X3, Y3 - 2, 1.3)))
    cardh = ('<div class="shc">%s<div class="cp"><span style="display: flex; align-items: center; gap: 8px; justify-content: flex-end; direction: ltr">'
             '<span class="qnew" style="background: rgba(255,255,255,.18); color: #fff">%s חדש</span><b>Tatra 3</b></span>'
             '<span>מסלול כחול חדש בגודאורי · 3 ק״מ, לפי MTA · עונת <bdi>26/27</bdi></span><span style="font-size: 12px; opacity: .75; display: flex; justify-content: space-between"><bdi>Gudi</bdi><span>תוואי משוער</span></span></div></div>'
             % (crop, flag(.62).replace('class="pn"', 'class="pn" style="fill: #fff"').replace('class="pl"', 'class="pl" style="stroke: #fff"')))
    btn = (f'<div style="position: absolute; left: 35px; right: 35px; top: 546px; display: flex; gap: 8px"><button class="qbtn">{si(I_SHARE, 19, 2)} שיתוף</button><button class="qbtn sec">סגירה</button></div>')
    return t3mount(tag=False) + '<div style="position: absolute; inset: 0; background: var(--veil)"></div>' + cardh + btn

def wn_mark():
    def cell(x, y, w, title, inner): return '<div class="qmk" style="left: %dpx; top: %dpx; width: %dpx"><h3>%s</h3><div class="rw">%s</div></div>' % (x, y, w, title, inner)
    def mini(fn, w=250, h=150, cx=None, cy=None):
        cx = X3 if cx is None else cx; cy = Y3 if cy is None else cy
        return ('<div style="position: relative; width: %dpx; height: %dpx; border-radius: 22px; overflow: hidden; flex: none"><div style="position: absolute; left: %dpx; top: %dpx; width: 390px; height: 844px">%s</div></div>'
                % (w, h, w / 2 - cx, h / 2 - cy, pic('hero') + both(lambda m, l: svg(VH, fn(m)))))
    o = '<div style="position: absolute; inset: 0; background: var(--bg, #F2F5F9)"></div>'
    o += cell(40, 36, 520, 'הסימן: דגל שננעץ בהר (בלי שלג)', ''.join('<span class="bx qg"><span class="qflag" style="position: static; transform: none; display: block">%s</span></span>' % flag(s) for s in (4, 2.4, 1.4, 1)))
    o += cell(40, 196, 560, 'על כרטיס, על תג, בשבב', '<span class="bx qp" style="gap: 8px"><span style="width: 6px; height: 20px; border-radius: 3px; background: var(--plateB)"></span><b style="font-size: 17px" dir="ltr">Tatra 3</b>%s</span>%s'
              '<span style="position: relative; width: 150px; height: 64px">%s</span><span class="qchip on">%s חדש העונה</span>'
              % (flag(.75), qnew(), qtag(75, 60, 'Tatra 3', 'תוואי משוער'), flag(.62)))
    o += cell(40, 316, 1100, 'שלוש רמות של ידיעה על קו', '<div style="display: flex; flex-direction: column; gap: 6px">%s<span style="font-size: 13px">מסלול מדוד</span></div><div style="display: flex; flex-direction: column; gap: 6px">%s<span style="font-size: 13px">מסלול, תוואי משוער</span></div><div style="display: flex; flex-direction: column; gap: 6px">%s<span style="font-size: 13px">רכבל, תוואי משוער</span></div>'
              % (mini(lambda m: W.solid(VH, T3, m)), mini(lambda m: W.beads(VH, T3, m)), mini(lambda m: alift(VH, TBT, m) + alift(VH, CPT, m), cx=XB, cy=YB)))
    o += cell(640, 36, 520, 'שבבים חדשים במדף (אחרי השבבים הקיימים)', ''.join('<span class="qchip%s">%s%s</span>' % (' on' if n == 0 else '', l, S['he']['chips'][n]) for n, l in ((0, flag(.62)), (6, si(I_MOON, 14, 2)), (7, si(I_GUN, 14, 2)))))
    o += cell(640, 136, 520, 'English', '<span class="bx qp" style="gap: 8px"><span style="width: 6px; height: 20px; border-radius: 3px; background: var(--plateB)"></span><b style="font-size: 17px" dir="ltr">Kobi 3</b>%s</span>%s' % (flag(.75), qnew('New')))
    return o

def phones():
    return {
        'WN1.dc.html': ('הסימן: דגל, ושלוש רמות של קו (WN1)', wn_mark(), None, 'he', 1180, 560),
        'WN2.dc.html': ('הגילוי: פעם אחת אחרי העדכון (WN2)', wn_discover(), None),
        'WN3.dc.html': ('הסיור: Tatra 3 במדף (WN3)', wn_tour(0), None),
        'WN4.dc.html': ('הסיור: רכבלים חדשים (WN4)', wn_lifts(), None),
        'WN5.dc.html': ('גלישת לילה: שבב במדף (WN5)', wn_night(), 'night'),
        'WN6.dc.html': ('שלג מלאכותי: שבב במדף (WN6)', wn_snow(), None),
        'WN7.dc.html': ('לפני שנוסעים, ומקום למצלמות (WN7)', wn_know(), None),
        'WN8.dc.html': ('Tatra 3: כרטיס מסלול (WN8)', t3mount() + top() + rcard('Tatra 3'), None),
        'WN9.dc.html': ('Tatra 3: הכרטיס פתוח (WN9)', t3mount(tag=False) + top() + rcard('Tatra 3', state='open', top_=168), None),
        'WN10.dc.html': ('Tatra 3 בלילה (WN10)', t3mount() + top() + rcard('Tatra 3'), 'night'),
        'WN11.dc.html': ('צד Kobi: Kobi 3 ו-Kobi 2 (WN11)', wn_kobi(), None),
        'WN12.dc.html': ('ההר במנוחה: הכל מסומן, בלי עומס (WN12)', wn_rest(), None),
        'WN13.dc.html': ('הכניסה מהתפריט (WN13)', wn_menu(), None),
        'WN14.dc.html': ('הקו נמדד: מה משתנה (WN14)', wn_confirm(), None),
        'WN15.dc.html': ('שיתוף של מסלול חדש (WN15)', wn_share(), None),
        'WN16.dc.html': ('English: the run card (WN16)', t3mount(L='en') + top('en') + rcard('Tatra 3', 'en'), None, 'en'),
        'WN17.dc.html': ('English: the shelf (WN17)', wn_tour(0, 'en'), None, 'en'),
        'WN18.dc.html': ('רכבל חדש: הכרטיס שלו (WN18)', wn_liftcard(), None),
        'WN19.dc.html': ('גיליון לפני העונה: אריח חדש העונה (WN19)', wn_season(), None),
    }


def wn00():
    li = lambda s: '<li style="margin: 0 0 7px">%s</li>' % s
    col = lambda t, items: '<div style="flex: 1; min-width: 0"><h2 style="font-size: 19px; margin: 0 0 10px">%s</h2><ul style="margin: 0; padding-inline-start: 20px; font-size: 14.5px; line-height: 1.5">%s</ul></div>' % (t, ''.join(li(i) for i in items))
    body = ('<div dir="rtl" style="padding: 36px 44px; font-family: Heebo, system-ui, sans-serif; color: #0E2233; background: #F2F5F9; height: 100%%; box-sizing: border-box">'
            '<h1 style="font-size: 30px; margin: 0 0 6px">חדש העונה, סבב 3: התוואים המשוערים על ההר, והכל כמו באפליקציה</h1>'
            '<p style="font-size: 15.5px; margin: 0 0 22px; max-width: 1100px">הפס העליון, הסרגל התחתון וכפתור המסלולים, המדף, הכרטיס, התפריט והגיליונות צוירו מחדש מהקוד של האפליקציה ונבדקו מול צילומי מסך אמיתיים מהבנייה האחרונה. הקווים הם התוואים המשוערים שאישרת (החלטה 110).</p>'
            '<div style="display: flex; gap: 36px">%s%s%s</div></div>'
            % (col('מה יש בעמוד', [
                '<b>WN1</b> הסימן: דגל קטן, בלי שלג. שלוש רמות של קו: מדוד, מסלול בתוואי משוער (חרוזים), רכבל בתוואי משוער (כבל מנוקד וטבעות פתוחות).',
                '<b>WN2</b> הגילוי, פעם אחת אחרי העדכון. <b>WN3, WN4</b> הסיור במדף. <b>WN5</b> גלישת לילה, <b>WN6</b> שלג מלאכותי: שבבים במדף.',
                '<b>WN7</b> לפני שנוסעים. <b>WN8 עד WN10</b> כרטיס של Tatra 3. <b>WN11</b> צד Kobi: Kobi 3 ו-Kobi 2.',
                '<b>WN12</b> ההר במנוחה. <b>WN13</b> אריח בתפריט. <b>WN19</b> אריח בגיליון לפני העונה. <b>WN18</b> כרטיס של רכבל חדש.',
                '<b>WN14</b> כשמגיע קו מדוד. <b>WN15</b> שיתוף. <b>WN16, WN17</b> אנגלית.']),
               col('מה השתנה מסבב 2', [
                'כל המסלולים והרכבלים החדשים מצוירים בתוואי משוער: Tatra 3, Kobi 3, Kobi 2, New Goodaura 3, מעלית הגרירה ליד Tatra והמסוע המקורה.',
                'מעלית הגרירה של Snow Park נוסעת על הקו של הרכבל הישן, ולכן לא מצויר קו שני: רק תג על הקו הקיים.',
                'בכרטיס של מסלול חדש מופיע רק האורך ש-MTA פרסמה. ירידה, שיפוע ופרופיל: "בפתיחה". שום מספר לא מחושב מתוואי משוער.',
                'הפס העליון, כפתור המסלולים עם תמונת ההר, ההקלטה, התפריט, השבבים (הנבחר כהה), הכרטיס והתפריט עכשיו זהים לאפליקציה.']),
               col('שאלות לפיני', [
                '<b>1.</b> לאשר את הדגל כסימן של "חדש".',
                '<b>2.</b> לאשר את נוסח הביטוח (WN7): "ביטוח בכניסה לגאורגיה, 30,000 ₾, חובה מ-1.1.2026".',
                '<b>3.</b> Kobi 3 ו-Kobi 2 בביטחון נמוך (עד 150 מ׳ הצידה), והתוואי של Kobi 3 קצר ב-22% מ-3 הק״מ של MTA. להציג אותם כבר עכשיו, או רק אחרי הקלטת GPS? (ההמלצה: להציג, הם מסומנים "תוואי משוער").',
                'שעות גלישת הלילה לא פורסמו: הכרטיס אומר "השעות יפורסמו". הנוסחים ברוסית ובגאורגית מוצעים במסמך המסירה, לבדיקת התוכן.'])))
    PB.wide('WN00.dc.html', 'חדש העונה, סבב 3: סיכום (WN00)', body, 1500, 640)


def write_canvas(cj, sizes):
    j = json.load(open(cj, encoding='utf8'))
    for p in j['pages']:
        if p['id'] == PAGE: p['name'] = PAGE_NAME
    old = [f for f, b in j['boards'].items() if b.get('page') == PAGE]
    for f in old:
        del j['boards'][f]
        if f not in sizes and os.path.exists(os.path.join(PROJ, f)): os.remove(os.path.join(PROJ, f))
    j['order'] = [f for f in j['order'] if f not in old]
    rows = [['WN00'], ['WN1'], ['WN2', 'WN3', 'WN4', 'WN5', 'WN6', 'WN7'], ['WN8', 'WN9', 'WN10', 'WN11', 'WN14', 'WN15'], ['WN12', 'WN13', 'WN19', 'WN18', 'WN16', 'WN17']]
    y = 0
    for r in rows:
        x = 0; hmax = 0
        for c in r:
            fn = c + '.dc.html'; title, w, h = sizes[fn]; j['boards'][fn] = dict(x=x, y=y, w=w, h=h, title=title, page=PAGE); j['order'].append(fn); x += w + 80; hmax = max(hmax, h)
        y += hmax + 180
    j['notes']['t' + PAGE] = dict(kind='title1', maxW=2800, page=PAGE, x=0, y=-300, text='חדש העונה, סבב 3: התוואים המשוערים, והכל כמו באפליקציה')
    j['launch'] = dict(view='canvas', page=PAGE)
    open(cj, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


def preview(out, assets, files):
    os.makedirs(out, exist_ok=True)
    for fn in files:
        s = open(os.path.join(PROJ, fn), encoding='utf8').read()
        s = s.replace('<script src="./support.js"></script>', '').replace('<x-dc>', '').replace('</x-dc>', '').replace('<helmet>', '').replace('</helmet>', '')
        fixed = re.search(r'"night":\{"editor":"boolean","default":(true|false)', s); s = re.sub(r'<script type="text/x-dc".*?</script>', '', s, flags=re.S)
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
    wn00(); sizes['WN00.dc.html'] = ('חדש העונה, סבב 3: סיכום (WN00)', 1500, 640)
    write_canvas(cj, sizes)
    import subprocess
    subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'canvas2_assets.py')] + [os.path.join(PROJ, f) for f in sizes], check=not pv)
    if pv: preview(pv[0], pv[1], [f for f in sizes if f != 'WN00.dc.html'])
    for f in glob.glob(os.path.join(PROJ, 'H[01]*.dc.html')): os.remove(f)   # written by an import side effect of the kit
    print('ok', len(sizes), 'boards')


if __name__ == '__main__':
    main()
