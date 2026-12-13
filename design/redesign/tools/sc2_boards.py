#!/usr/bin/env python3
"""Round 2 of "useful places and live cameras" (brief: docs/handoff/2026-12-13-whats-new-design-2/BRIEF.md, D2).
Canvas page `svc`, boards SC00-SC7 and SC10-SC13 in design/redesign/canvas2/project/ (round 1 boards are replaced).
Design only, nothing is built. Handoff: design/handoff/2026-12-13-services-layer-2/README.md.

Built on the approved boards (ux_boards.py: the painted mountain, the glass sheet, the menu tiles), not on its own look:
  * the map is the painted mountain (peak.py, the same renderer as the app's picture), three new views of it;
  * a place is a small SIGN PLATE on a post with snow on it (the piste sign family, `.sgn`), never a flat dot;
  * a camera is a LENS that shows the piece of our own mountain picture near it (never MTA's picture).

Usage:
  python3 design/redesign/tools/sc2_boards.py render <dir>    # the six map pictures (then upload them as canvas assets)
  python3 design/redesign/tools/sc2_boards.py boards          # writes the boards and the svc page of canvas.json
  python3 design/redesign/tools/sc2_boards.py preview <dir>   # plain pages for a local screenshot (pictures from the repo)
Positions: OpenStreetMap only (design/redesign/assets/sc/osm-services.json, (c) OpenStreetMap contributors, ODbL).
MTA's map is never used for a position (accuracy rule 2). Camera marks are "near" a real place of ours, never a point."""
import os, sys, json, math, re
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import peak as P
from mountain import EN, ROOT


def view(lat, lon, S, W, H, yc, pitch=33, haze=None):
    e, n = EN([lat, lon]); k = S * math.sin(math.radians(pitch))
    v = dict(az=0, S=S, c=(e, n), near=(H - yc) / k + 60, far=yc / k + 60, W=W, H=H, y_c=yc, p=(pitch, pitch, 1, 2))
    if haze is not None: v['haze'] = haze
    return v


P.VIEWS['svc'] = view(42.4668, 44.4872, 0.27, 390, 844, 330)             # both villages
P.VIEWS['svn'] = view(42.4703, 44.4884, 0.43, 390, 844, 300, haze=0.15)  # New Gudauri
P.VIEWS['svm'] = view(42.4820, 44.4945, 0.17, 390, 844, 330)             # the village up to the Kudebi top
SC2 = os.path.join(ROOT, 'design/redesign/assets/sc2')
IMG = {'svc-day': '7cba70f58f38043a7dcb8da7dd709f07', 'svc-night': '56cee240a15dd5fcfe9c684464736383',
       'svn-day': '71a16232fbf55cf77d6235136221a8d7', 'svn-night': '9cf6d0c017f41ac4b89f41e4d578ce7d',
       'svm-day': '76c2cabbafe3e616a5b0ab72ae656171', 'svm-night': '92fc3fae7016f8a4db27fbaf7260613f'}

if len(sys.argv) > 1 and sys.argv[1] == 'render':
    for v in ('svc', 'svn', 'svm'):
        for li, nm in (('morning', 'day'), ('night', 'night')):
            V, im = P.render(v, li); P.save(V, v); im.convert('RGB').save(os.path.join(sys.argv[2], '%s-%s.jpg' % (v, nm)), quality=86)
    sys.exit(0)

import mtn_boards as MB
import peak_boards as PB
import ux_boards as U
from v56_boards import ic, top, ctl_sw, veil
VH = PB.VH
VW = {k: P.load(k) for k in ('svc', 'svn', 'svm')}
PB.VIEW.update(VW)
OUT = MB.OUT
PAGE, PAGE_NAME = 'svc', 'מקומות שימושיים ומצלמות חיות · סבב 2 (13.12)'
SV = json.load(open(os.path.join(ROOT, 'design/redesign/assets/sc/osm-services.json')))['items']
STN = {s['id']: s for s in json.load(open(os.path.join(ROOT, 'site/data/places.json')))['stations']}
ME = [42.4713, 44.4931]                     # a sample "me", by the Goodaura bottom station
ME_UP = [42.4912, 44.4978]                  # a sample "me" on the mountain, by the Soliko top
# MTA's four cameras (mta.ski/en/resorts/gudauri-kobi#webcams; 13.12.2026: all offline). MTA gives no position: each
# mark is NEAR a real place of ours and the words never say more than "near".
CAMS = [('Soliko', [42.470979, 44.487538], 'ליד הרכבל <bdi>Soliko</bdi>', 'Near the Soliko lift'),
        ('Vitamin Gudauri', [42.49028, 44.498764], 'ליד <bdi>Vitamin Cafe</bdi>', 'Near Vitamin Cafe'),
        ('Goodaura', [42.492531, 44.494212], 'ליד הרכבל <bdi>Goodaura</bdi>', 'Near the Goodaura lift'),
        ('MTA Kudebi', [42.497037, 44.507485], 'ליד הרכבל <bdi>Kudebi</bdi>', 'Near the Kudebi lift')]

# ---------------------------------------------------------------- glyphs (24 box, stroke) and kinds
G_ = {
    'atm': '<rect x="2.500" y="6" width="19" height="12" rx="2"/><circle cx="12" cy="12" r="2.600"/><path d="M6 9.500v5M18 9.500v5"/>',
    'fuel': '<path d="M5 21V5a2 2 0 0 1 2-2h6a2 2 0 0 1 2 2v16M4 21h12M7 9h6"/><path d="M15 11h2a2 2 0 0 1 2 2v4a1.500 1.500 0 0 0 3 0V9l-3-3"/>',
    'rental': '<path d="M5 20 16 3M9 21 20 4M3.500 18.500l3 2M7.500 19.500l3 2"/>',
    'tickets': '<path d="M3 8a2 2 0 0 0 2-2h14a2 2 0 0 0 2 2v2a2 2 0 0 0 0 4v2a2 2 0 0 0-2 2H5a2 2 0 0 0-2-2v-2a2 2 0 0 0 0-4z"/><path d="M14 6v12" stroke-dasharray="2 2.400"/>',
    'kids': '<circle cx="12" cy="5" r="2.400"/><path d="M12 8v7M7 11l5-2 5 2M9 21l3-6 3 6"/>',
    'view': '<circle cx="7" cy="15" r="4"/><circle cx="17" cy="15" r="4"/><path d="M11 15h2M5 11l2-6h3l1 6M19 11l-2-6h-3l-1 6"/>',
    'pharmacy': '<rect x="3" y="8.500" width="18" height="7" rx="3.500" transform="rotate(-40 12 12)"/><path d="m9.300 9.300 5.400 5.400"/>',
    'police': '<path d="M12 3l8 3v6c0 5-3.500 8-8 9-4.500-1-8-4-8-9V6z"/>',
    'phone': '<path d="M5 4h4l2 5-2.500 1.500a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2z"/>',
    'cam': '<rect x="2.500" y="6.500" width="13" height="11" rx="2.500"/><path d="m15.500 10.500 6-3.500v10l-6-3.500"/>',
    'ext': '<path d="M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5"/>',
    'share': '<path d="M12 15V4M8 7.500 12 3.500l4 4M5 12v6.500A1.500 1.500 0 0 0 6.500 20h11a1.500 1.500 0 0 0 1.500-1.500V12"/>',
    'all': '<rect x="4" y="4" width="6.500" height="6.500" rx="1.800"/><rect x="13.500" y="4" width="6.500" height="6.500" rx="1.800"/><rect x="4" y="13.500" width="6.500" height="6.500" rx="1.800"/><rect x="13.500" y="13.500" width="6.500" height="6.500" rx="1.800"/>',
    'compass': '<circle cx="12" cy="12" r="9"/><path d="m15.500 8.500-2 5-5 2 2-5z"/>',
}


def gl(kind, s=16, w=2.1):
    """the glyph of a kind, drawn for a sign plate"""
    if kind in ('wc', 'parking'):
        t, fs = ('WC', 11.5) if kind == 'wc' else ('P', 17)
        return ('<svg width="%d" height="%d" viewBox="0 0 24 24" aria-hidden="true"><text x="12" y="%.1f" text-anchor="middle" font-family="Heebo,system-ui,sans-serif" '
                'font-weight="900" font-size="%s" fill="currentColor">%s</text></svg>' % (s, s, 16.2 if kind == 'wc' else 18.2, fs, t))
    if kind == 'rescue':
        return '<svg width="%d" height="%d" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="4.400" stroke-linecap="round" aria-hidden="true"><path d="M12 4.500v15M4.500 12h15"/></svg>' % (s, s)
    return ic(G_[kind], s, w)


HELP = {'rescue', 'pharmacy', 'police'}
NAME = {'wc': ('שירותים', 'Toilets'), 'atm': ('כספומט', 'ATM'), 'parking': ('חניה', 'Parking'), 'fuel': ('תחנת דלק', 'Fuel station'),
        'rental': ('השכרת ציוד', 'Ski rental'), 'tickets': ('קופת כרטיסים', 'Ticket office'), 'kids': ('גן משחקים', 'Playground'),
        'view': ('תצפית', 'Viewpoint'), 'rescue': ('עמדת הצלה', 'Rescue post'), 'pharmacy': ('בית מרקחת', 'Pharmacy'), 'police': ('משטרה', 'Police')}
# the rail: (id, he, en, kinds, glyph). "Help" is second, so it shows without a scroll.
RAIL = [('all', 'הכל', 'All', None, 'all'), ('help', 'עזרה', 'Help', HELP, 'rescue'), ('wc', 'שירותים', 'Toilets', {'wc'}, 'wc'),
        ('atm', 'כספומט', 'ATM', {'atm'}, 'atm'), ('parking', 'חניה', 'Parking', {'parking', 'fuel'}, 'parking'),
        ('rental', 'השכרה', 'Rental', {'rental'}, 'rental'), ('tickets', 'קופות', 'Tickets', {'tickets'}, 'tickets'),
        ('kids', 'לילדים', 'Kids', {'kids'}, 'kids'), ('view', 'תצפיות', 'Views', {'view'}, 'view')]
RK = {r[0]: r for r in RAIL}


def count(cid):
    ks = RK[cid][3]; return len(SV) if ks is None else sum(1 for s in SV if s['kind'] in ks)


def dist(a, b):
    kx = 111320 * math.cos(math.radians(42.48)); return math.hypot((a[0] - b[0]) * 111320, (a[1] - b[1]) * kx)


def dparts(m, L='he'):
    if m < 1000: return '%d' % int(round(m, -1)), ('מ׳' if L == 'he' else 'm')
    return '%.1f' % (m / 1000), ('ק״מ' if L == 'he' else 'km')


def near_t(s, L='he'):
    """an unnamed place in a list of one kind: the title says where, the line says how far from that station"""
    st = STN[s['near']]; end = next(((e['lift'], e['end']) for e in st['ends'] if e['lift']), None)
    if s['nearM'] > 600 or not end: return None, None
    lift, e = end; m = int(round(s['nearM'], -1))
    if L == 'he': return 'ליד <bdi>%s</bdi>' % lift, 'התחנה %s%s' % ('העליונה' if e == 'top' else 'התחתונה', (' · %d מ׳ ממנה' % m) if m >= 100 else '')
    return 'By %s' % lift, 'The %s station%s' % (e, (' · %d m away' % m) if m >= 100 else '')


def where(s, L='he'):
    """where a place is: the nearest station of ours (site/data/places.json), else the village or the mountain"""
    st = STN[s['near']]; end = next(((e['lift'], e['end']) for e in st['ends'] if e['lift']), None)
    if s['nearM'] > 600 or not end:
        return ('בכפר' if s['vil'] else 'על ההר') if L == 'he' else ('In the village' if s['vil'] else 'On the mountain')
    lift, e = end
    if L == 'he': return 'ליד התחנה %s של <bdi>%s</bdi>' % ('העליונה' if e == 'top' else 'התחתונה', lift)
    return 'Near the %s station of %s' % (e, lift)


def title(s, L='he'):
    return ('<bdi>%s</bdi>' % s['name']) if s.get('name') else NAME[s['kind']][0 if L == 'he' else 1]


# ---------------------------------------------------------------- CSS, in the dialect of the approved boards
CSS2 = """
.H{--case:#FFFFFF;--help:#C4261D;--onhelp:#FFFFFF;--helpt:rgba(196,38,29,.07);--snow:#FFFFFF;--snsh:rgba(60,95,165,.45);--lens:#0E2233}
.H .night{--case:#0B1220;--help:#FF6B61;--onhelp:#2A0603;--helpt:rgba(255,107,97,.10);--snow:#FFFFFF;--snsh:rgba(10,20,50,.7);--lens:#060B16}
/* the sign plate: a piste sign that carries a service */
.H .pp{position:relative;width:34px;height:30px;border-radius:8px;background:var(--ink);color:var(--bg);border:1.5px solid var(--case);box-sizing:border-box;display:flex;align-items:center;justify-content:center;flex:none}
.H .pp.help{background:var(--help);color:var(--onhelp)}
.H .pp.s{width:24px;height:22px;border-radius:6px}
.H .pp.m{width:28px;height:26px;border-radius:7px}
.H .pp.l{width:46px;height:40px;border-radius:11px;border-width:2px}
.H .pp.xl{width:68px;height:60px;border-radius:16px;border-width:2.5px}
.H .pp .sn{position:absolute;left:-2.5px;top:-5px;filter:drop-shadow(0 1px 0 var(--snsh));pointer-events:none}
.H .pp.l .sn{top:-7px;left:-3px}.H .pp.xl .sn{top:-10px;left:-4px}
.H .sn path,.H .scp path{fill:var(--snow)}
/* on the mountain: the plate on its post, standing in the snow */
.H .sg{position:absolute;transform:translate(-50%,-100%);display:flex;flex-direction:column;align-items:center;filter:drop-shadow(0 3px 3px rgba(10,25,60,.30))}
.H .sg>i{display:block;width:2.5px;height:9px;background:var(--ink);border-radius:0 0 2px 2px}
.H .sg.help>i{background:var(--help)}
.H .sg::after{content:'';display:block;width:14px;height:5px;border-radius:50%;background:rgba(20,45,100,.30);margin-top:-2.5px}
.H .night .sg::after{background:rgba(0,0,0,.5)}
.H .sg.sel{z-index:4}.H .sg.sel>i{height:13px;width:3px}
.H .sg.sel .pp{box-shadow:0 0 0 3px var(--acc),0 0 0 10px rgba(107,63,212,.22)}
.H .night .sg.sel .pp{box-shadow:0 0 0 3px var(--acc),0 0 0 10px rgba(183,156,255,.26)}
.H .sg.dim{opacity:.38}
.H .sg .nm{position:absolute;top:100%;margin-top:2px;white-space:nowrap;font-size:11.5px;font-weight:700;color:var(--ink);text-shadow:0 0 3px var(--halo),0 0 3px var(--halo),0 0 7px var(--halo);direction:ltr}
/* several places in one spot: one post, the plates stacked like a fingerpost */
.H .sg.tt .pp{margin-top:-2px}.H .sg.tt .pp:first-child{margin-top:0}
.H .sg.tt .pp:nth-child(1){transform:translateX(-4px)}.H .sg.tt .pp:nth-child(2){transform:translateX(4px)}
.H .sg .ct{position:absolute;top:-9px;inset-inline-end:-15px;min-width:21px;height:21px;padding:0 5px;box-sizing:border-box;border-radius:11px;background:var(--case);color:var(--ink);font-size:12px;font-weight:700;display:flex;align-items:center;justify-content:center;box-shadow:0 0 0 1.5px var(--ink);direction:ltr}
.H .qd{position:absolute;width:8px;height:8px;border-radius:50%;transform:translate(-50%,-50%);background:var(--ink);opacity:.5;box-shadow:0 0 0 1.5px var(--case)}
/* the rail of kinds: the legend and the filter in one row */
.H .kr{display:flex;gap:8px;margin:0 -16px;padding:8px 16px 2px;overflow:hidden}
.H .kc{position:relative;flex:none;width:68px;height:86px;border-radius:18px;background:var(--tile);border:1px solid var(--line);display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;box-sizing:border-box}
.H .kc b{font-size:12.5px;font-weight:700;line-height:1;white-space:nowrap}
.H .kc small{font-size:11.5px;color:var(--ink2);line-height:1;font-variant-numeric:tabular-nums}
.H .kc.on{background:var(--ink);color:var(--bg);border-color:transparent}
.H .kc.on small{color:var(--bg);opacity:.72}
.H .kc.on .pp{background:var(--bg);color:var(--ink);border-color:transparent}
.H .kc.hp b{color:var(--help)}
.H .kc.hp.on{background:var(--help);color:var(--onhelp)}.H .kc.hp.on b{color:var(--onhelp)}
.H .kc.hp.on .pp{background:var(--onhelp);color:var(--help)}
/* rows */
.H .ur{display:flex;align-items:center;gap:12px;min-height:62px;text-align:start;width:100%}
.H .ur+.ur{border-top:1px solid var(--line)}
.H .ur .c{flex:1;min-width:0;display:flex;flex-direction:column;gap:2px}
.H .ur .c b{font-size:15.5px;font-weight:700;line-height:1.2}
.H .ur .c span{font-size:12.5px;color:var(--ink2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .dm{display:flex;align-items:baseline;gap:3px;white-space:nowrap;font-variant-numeric:tabular-nums;flex:none}
.H .dm b{font-size:22px;font-weight:300;line-height:1;direction:ltr}
.H .dm small{font-size:11.5px;color:var(--ink2)}
.H .un{display:flex;align-items:center;gap:13px;height:86px;border-radius:22px;background:var(--tint);padding:0 16px;box-sizing:border-box;text-align:start;width:100%}
.H .un .c{flex:1;min-width:0;display:flex;flex-direction:column;gap:2px}
.H .un .k{font-size:11.5px;font-weight:700;color:var(--acc)}
.H .un .c b{font-size:17px;font-weight:700;line-height:1.2}
.H .un .c span{font-size:12.5px;color:var(--ink2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .un .dm b{font-size:34px}
.H .att{font-size:11.5px;color:var(--ink2);text-align:center}
.H .oa{position:absolute;inset-inline-start:12px;height:24px;padding:0 9px;border-radius:12px;font-size:11px;color:var(--ink2);display:flex;align-items:center;direction:ltr}
/* emergency */
.H .sos{display:flex;align-items:center;gap:13px;height:80px;border-radius:22px;border:1.5px solid var(--help);background:var(--helpt);padding-inline:14px 12px;box-sizing:border-box}
.H .sos .ph{width:44px;height:44px;border-radius:50%;background:var(--help);color:var(--onhelp);display:flex;align-items:center;justify-content:center;flex:none}
.H .sos .c{flex:1;display:flex;flex-direction:column;gap:1px}
.H .sos .c small{font-size:12.5px;font-weight:700;color:var(--help)}
.H .sos .c b{font-size:36px;font-weight:300;line-height:1;direction:ltr;text-align:start;letter-spacing:.01em}
.H [dir=rtl] .sos .c b{text-align:end}
.H .sos .dial{height:48px;padding:0 24px;border-radius:24px;background:var(--help);color:var(--onhelp);font-size:16px;font-weight:700;flex:none}
/* the place card */
.H .pch{display:flex;align-items:flex-start;gap:14px}
.H .pch .stk{position:relative;margin-top:-44px;display:flex;flex-direction:column;align-items:center;filter:drop-shadow(0 6px 8px rgba(10,25,60,.28));flex:none}
.H .pch .stk>i{display:block;width:4px;height:18px;background:var(--ink)}
.H .pch .stk.help>i{background:var(--help)}
.H .pch .c{flex:1;min-width:0;display:flex;flex-direction:column;gap:2px;padding-top:2px}
.H .pch .k{font-size:12.5px;font-weight:700;color:var(--ink2)}
.H .pch .c b{font-size:23px;font-weight:700;line-height:1.15}
.H .fx{display:flex;gap:0;border-top:1px solid var(--line);border-bottom:1px solid var(--line);padding:12px 0}
.H .fx>div{flex:1;display:flex;flex-direction:column;gap:4px;padding-inline:14px;min-width:0}
.H .fx>div+div{border-inline-start:1px solid var(--line)}
.H .fx>div:first-child{padding-inline-start:2px}
.H .fx b{font-size:30px;font-weight:300;line-height:1;white-space:nowrap;direction:ltr;text-align:start;display:flex;align-items:baseline;gap:4px}
.H [dir=rtl] .fx b{flex-direction:row-reverse;justify-content:flex-end}
.H .fx b small{font-size:13px;font-weight:400;color:var(--ink2)}
.H .fx span{font-size:12px;color:var(--ink2);white-space:nowrap}
.H .bt{display:flex;gap:8px}
.H .bt .pri,.H .bt .sec{display:flex;align-items:center;justify-content:center;gap:8px}
/* the lens: a camera, showing the piece of our mountain picture near it */
.H .ln{position:relative;display:block;border-radius:50%;background:var(--lens);box-shadow:0 0 0 1.5px rgba(255,255,255,.9),0 6px 14px rgba(8,18,40,.38);flex:none}
.H .ln .lim{position:absolute;inset:4px;border-radius:50%;overflow:hidden;background:#9FB6DA}
.H .ln .lim img{position:absolute;left:0;top:0;width:390px;max-width:none}.H .ln .lim .lw{position:absolute;width:390px;height:844px;transform-origin:0 0}.H .ln .lim svg{position:absolute;left:0;top:0}
.H .ln .lgs{position:absolute;inset:4px;border-radius:50%;background:radial-gradient(circle at 30% 22%,rgba(255,255,255,.62) 0,rgba(255,255,255,0) 30%),radial-gradient(circle at 74% 84%,rgba(150,190,255,.28) 0,rgba(150,190,255,0) 42%);box-shadow:inset 0 0 0 1.5px rgba(8,16,34,.55),inset 0 5px 12px rgba(0,10,30,.45)}
.H .ln.off .lim .lw{filter:blur(3px) saturate(.35)}
.H .ln.off .lgs{background:radial-gradient(circle at 30% 22%,rgba(255,255,255,.5) 0,rgba(255,255,255,0) 30%),rgba(214,226,244,.56)}
.H .night .ln.off .lgs{background:radial-gradient(circle at 30% 22%,rgba(255,255,255,.28) 0,rgba(255,255,255,0) 30%),rgba(12,20,38,.62)}
.H .ln .tly{position:absolute;top:0;inset-inline-end:0;width:13px;height:13px;border-radius:50%;background:#E5352B;box-shadow:0 0 0 2.5px var(--case),0 0 0 6px rgba(229,53,43,.28)}
.H .ln .scp{position:absolute;left:50%;top:-7px;transform:translateX(-50%);filter:drop-shadow(0 1px 0 var(--snsh))}
.H .ln.sel{box-shadow:0 0 0 1.5px rgba(255,255,255,.9),0 0 0 4.5px var(--acc),0 8px 18px rgba(8,18,40,.4)}
/* a camera on the mountain: a small dark lens with the camera glyph */
.H .cmd{position:relative;display:flex;align-items:center;justify-content:center;border-radius:50%;background:var(--lens);color:#FFFFFF;box-shadow:0 0 0 2px #FFFFFF,0 4px 10px rgba(8,18,40,.42)}
.H .cmd::before{content:'';position:absolute;inset:0;border-radius:50%;background:radial-gradient(circle at 30% 22%,rgba(255,255,255,.34) 0,rgba(255,255,255,0) 34%)}
.H .cmd.sel{box-shadow:0 0 0 2px #FFFFFF,0 0 0 5px var(--acc),0 6px 14px rgba(8,18,40,.45)}
.H .cmd .tly{position:absolute;top:-2px;inset-inline-end:-2px;width:11px;height:11px;border-radius:50%;background:#E5352B;box-shadow:0 0 0 2px #FFFFFF}
.H .cmd .scp{position:absolute;left:50%;top:-6px;transform:translateX(-50%);filter:drop-shadow(0 1px 0 var(--snsh))}
.H .cmd.off{color:rgba(255,255,255,.62)}
/* "about here": a soft "about here", the lens beside it, never a point */
.H .cz{position:absolute;transform:translate(-50%,-50%);border-radius:50%;border:1.5px dashed var(--acc);background:rgba(107,63,212,.13)}
.H .night .cz{background:rgba(183,156,255,.16)}
.H .cmk{position:absolute;transform:translate(-50%,-50%)}

.H .lv{display:inline-flex;align-items:center;gap:6px;height:26px;padding:0 10px 0 9px;border-radius:13px;font-size:12.5px;font-weight:700;white-space:nowrap}
.H .lv i{width:8px;height:8px;border-radius:50%;flex:none}
.H .lv.on{background:rgba(229,53,43,.12);color:var(--help)}.H .lv.on i{background:#E5352B;box-shadow:0 0 0 3px rgba(229,53,43,.25)}
.H .lv.off{background:var(--line);color:var(--ink2)}.H .lv.off i{background:var(--ink2);opacity:.6}
.H .cl{display:flex;justify-content:space-between;padding:6px 2px 0}
.H .cl button{display:flex;flex-direction:column;align-items:center;gap:8px;width:80px}
.H .cl b{font-size:12.5px;font-weight:700;line-height:1.15;white-space:nowrap;direction:ltr}
.H .cl button.o b{font-weight:500;color:var(--ink2)}
.H .cch{position:absolute;top:106px;inset-inline-start:12px;height:36px;padding-inline:11px 14px;border-radius:18px;display:flex;align-items:center;gap:7px;font-size:13.5px;font-weight:700}
.H .cch::before{content:'';position:absolute;inset:-4px}
.H .cch.on{background:var(--ink);color:var(--bg);border-color:transparent}
.H .cch .rd{width:7px;height:7px;border-radius:50%;background:#E5352B;box-shadow:0 0 0 2.5px rgba(229,53,43,.25)}
.H .usheet.v{overflow:visible}
.H .xb2{width:44px;height:44px;border-radius:50%;display:flex;align-items:center;justify-content:center;flex:none;background:var(--line);margin-inline-start:auto}
.H .scr[dir=ltr] .bk svg{transform:scaleX(-1)}
.H .cp{position:absolute;top:52px;inset-inline-end:12px;width:44px;height:44px;border-radius:50%;display:flex;align-items:center;justify-content:center;padding:0}
.H .te2{position:absolute;top:12px;inset-inline-end:12px;display:flex;align-items:center}
.H .te2 .pp+.pp{margin-inline-start:-7px}
"""
MB.CSS = MB.CSS + CSS2


def snow(w, h=8):
    """a lip of snow for the top of a sign, w wide: a rounded back and soft drips (drawn, the site's snow motif)"""
    W = w + 5; n = max(2, round(W / 9.5)); st = W / n; y = h * .58
    d = 'M0 %.1f C0 %.1f %.1f 0 %.1f 0 C%.1f 0 %.1f %.1f %.1f %.1f' % (y, h * .1, W * .22, W * .5, W * .78, W, h * .1, W, y)
    for k in range(n):
        x1 = W - k * st; x0 = x1 - st
        d += ' Q%.1f %.1f %.1f %.1f' % ((x0 + x1) / 2, h * (1.25 if k % 2 == 0 else .95), x0, y)
    return '<svg class="sn" width="%.0f" height="%d" viewBox="0 0 %.1f %d" aria-hidden="true"><path d="%sZ"/></svg>' % (W, h + 2, W, h + 2, d)


PSZ = {'s': (24, 13, 6), 'm': (28, 15, 7), '': (34, 18, 8), 'l': (46, 24, 10), 'xl': (68, 36, 14)}


def plate(kind, size='', sn=True, cls=''):
    w, g, sh = PSZ[size]
    return '<span class="pp %s %s %s">%s%s</span>' % (size, 'help' if kind in HELP else '', cls, snow(w, sh) if sn else '', gl(kind, g))


def sign(x, y, kind, sel=False, dim=False, name=None):
    return ('<div class="sg %s %s %s" style="left: %.0fpx; top: %.0fpx">%s<i></i>%s</div>'
            % ('help' if kind in HELP else '', 'sel' if sel else '', 'dim' if dim else '', x, y, plate(kind, 'l' if sel else 'm'),
               ('<span class="nm">%s</span>' % name) if name else ''))


def totem(x, y, kinds, n):
    ks = sorted(set(kinds), key=lambda k: (k not in HELP, -kinds.count(k)))[:2]
    return ('<div class="sg tt" style="left: %.0fpx; top: %.0fpx">%s<i></i><span class="ct">%d</span></div>'
            % (x, y, ''.join(plate(k, 'm' if len(ks) == 1 else 's', sn=(i == 0)) for i, k in enumerate(ks)), n))


def qdot(x, y): return '<span class="qd" style="left: %.0fpx; top: %.0fpx"></span>' % (x, y)


def you(V, ll):
    x, y, _, _ = P.pt(V, *EN(ll)); return '<span class="you" style="left: %.0fpx; top: %.0fpx"></span>' % (x, y)


def pts(V, items, ymax=560, ymin=96):
    o = []
    for s in items:
        x, y, vis, _ = P.pt(V, *EN(s['ll']))
        if 14 < x < 376 and ymin < y < ymax: o.append((float(x), float(y), s))
    return o


def group(pp, rx=38, ry=50):
    """places whose signs would touch become one post (the drawing of the rule: a fixed footprint, merge while touching)"""
    cl = [dict(x=x, y=y, it=[s]) for x, y, s in pp]
    while True:
        best = None
        for i in range(len(cl)):
            for k in range(i + 1, len(cl)):
                dx, dy = abs(cl[i]['x'] - cl[k]['x']), abs(cl[i]['y'] - cl[k]['y'])
                if dx < rx and dy < ry and (best is None or dx + dy < best[0]): best = (dx + dy, i, k)
        if not best: return cl
        _, i, k = best; a, b = cl[i], cl.pop(k); n, m = len(a['it']), len(b['it'])
        a['x'] = (a['x'] * n + b['x'] * m) / (n + m); a['y'] = (a['y'] * n + b['y'] * m) / (n + m); a['it'] += b['it']


def marks(V, focus=None, sel=None, names=False, ymax=560, L='he'):
    """the map layer: the focus kinds as signs (grouped), every other place a quiet dot"""
    o = ''
    inf = [s for s in SV if focus is None or s['kind'] in focus]
    if focus is not None:
        for x, y, s in pts(V, [s for s in SV if s['kind'] not in focus], ymax): o += qdot(x, y)
    for c in sorted(group(pts(V, inf, ymax)), key=lambda c: c['y']):
        if len(c['it']) > 1 and not (sel and sel in c['it']):
            o += totem(c['x'], c['y'], [s['kind'] for s in c['it']], len(c['it']))
        else:
            s = sel if (sel and sel in c['it']) else c['it'][0]
            o += sign(c['x'], c['y'], s['kind'], sel=s is sel, dim=bool(sel) and s is not sel,
                      name=('<bdi>%s</bdi>' % s['name']) if (names and s.get('name')) else None)
    return o


def mapbg(v):
    st = 'left: 0; top: 0; width: 390px; height: 844px'
    return ('<img class="pic d" alt="" src="/_blob/%s" style="%s"><img class="pic n" alt="" src="/_blob/%s" style="%s">' % (IMG[v + '-day'], st, IMG[v + '-night'], st)
            + PB.base(v, cabins=False))


def chrome(L='he'):
    return ('<button class="bk glass" aria-label="%s">%s</button><button class="cp glass" aria-label="%s">%s</button>'
            % ('חזרה' if L == 'he' else 'Back', ic(U.P_BACK, 20, 2), 'צפון למעלה' if L == 'he' else 'North up', ic(G_['compass'], 21, 1.8)))


def rail(on, L='he'):
    o = ''
    for cid, he, en, ks, g in RAIL:
        hp = cid == 'help'
        o += ('<button class="kc %s %s" aria-pressed="%s">%s<b>%s</b>%s</button>'
              % ('on' if cid == on else '', 'hp' if hp else '', 'true' if cid == on else 'false',
                 plate(g, '', sn=True, cls='help' if hp else ''), he if L == 'he' else en, '' if hp else '<small>%d</small>' % count(cid)))
    return '<div class="kr" role="group">%s</div>' % o


def dm(m, L='he'):
    n, u = dparts(m, L); return '<span class="dm"><b>%s</b><small>%s</small></span>' % (n, u)


def tw(s, L, bykind):
    if bykind and not s.get('name'):
        t, w = near_t(s, L)
        if t: return t, w
    return title(s, L), where(s, L)


def row(s, me, L='he', bykind=False):
    t, w = tw(s, L, bykind)
    return ('<button class="ur">%s<span class="c"><b>%s</b><span>%s</span></span>%s</button>'
            % (plate(s['kind'], '', sn=False), t, w, dm(dist(s['ll'], me), L)))


def nearest(s, me, L='he', bykind=False):
    t, w = tw(s, L, bykind)
    return ('<button class="un">%s<span class="c"><span class="k">%s</span><b>%s</b><span>%s</span></span>%s</button>'
            % (plate(s['kind'], 'l'), 'הכי קרוב אליך' if L == 'he' else 'Nearest to you', t, w, dm(dist(s['ll'], me), L)))


def osm(top_):
    return '<span class="oa glass" style="top: %dpx">© OpenStreetMap</span>' % top_


def sheet(h, body, cls=''):
    return '<div class="usheet glass %s" style="height: %dpx; padding: 10px 16px 0; gap: 12px">%s%s</div>' % (cls, h, '<div class="grab"></div>', body)


def byd(kinds, me): return sorted([s for s in SV if s['kind'] in kinds], key=lambda s: dist(s['ll'], me))


# ---------------------------------------------------------------- useful places: the screens
def places_all(L='he'):
    """opening: everything, grouped; the list answers "the nearest of each kind" """
    H = 396
    o = mapbg('svc') + marks(VW['svc'], None, ymax=844 - H - 6) + you(VW['svc'], ME) + chrome(L) + osm(844 - H - 34)
    rows = ''
    order = [('wc', {'wc'}), ('atm', {'atm'}), ('parking', {'parking'}), ('rental', {'rental'})]
    first = byd({'wc'}, ME)[0]
    body = '<span class="ttl">%s</span>%s%s' % ('מקומות שימושיים' if L == 'he' else 'Useful places', rail('all', L), nearest(first, ME, L))
    for k, ks in order[1:3]: rows += row(byd(ks, ME)[0], ME, L)
    body += '<div style="display: flex; flex-direction: column; margin-top: -6px">%s</div>' % rows
    return o + sheet(H, body)


def places_kind(cid='wc', L='he', v='svn', me=ME, n=3, names=False):
    H = 396; ks = RK[cid][3]; it = byd(ks, me)
    o = mapbg(v) + marks(VW[v], ks, names=names, ymax=844 - H - 6) + you(VW[v], me) + chrome(L) + osm(844 - H - 34)
    body = ('<span class="ttl">%s</span>%s%s<div style="display: flex; flex-direction: column; margin-top: -6px">%s</div>'
            % ('מקומות שימושיים' if L == 'he' else 'Useful places', rail(cid, L), nearest(it[0], me, L, True), ''.join(row(s, me, L, True) for s in it[1:n])))
    return o + sheet(H, body)


def places_help(L='he'):
    H = 430; it = byd(HELP, ME_UP)
    o = mapbg('svm') + marks(VW['svm'], HELP, ymax=844 - H - 6) + you(VW['svm'], ME_UP) + chrome(L) + osm(844 - H - 34)
    sos = ('<div class="sos"><span class="ph">%s</span><span class="c"><small>%s</small><b>112</b></span><button class="dial" aria-label="%s">%s</button></div>'
           % (ic(G_['phone'], 21, 2), 'חירום, בכל גאורגיה' if L == 'he' else 'Emergency, all of Georgia', 'חיוג לחירום, 112' if L == 'he' else 'Call emergency, 112',
              'חיוג' if L == 'he' else 'Call'))
    body = ('<span class="ttl">%s</span>%s%s<div style="display: flex; flex-direction: column; margin-top: -6px">%s</div>'
            % ('מקומות שימושיים' if L == 'he' else 'Useful places', rail('help', L), sos, ''.join(row(s, ME_UP, L, True) for s in it[:3])))
    return o + sheet(H, body)


def facts(s, me, L='he'):
    """the strip of the card: the distance, and only what OSM really says about this place"""
    t = s.get('tags') or {}; he = L == 'he'
    n, u = dparts(dist(s['ll'], me), L)
    f = ['<div><b>%s<small>%s</small></b><span>%s</span></div>' % (n, u, 'ממך' if he else 'from you')]
    if t.get('opening_hours') == '24/7':
        f.append('<div><b>24/7</b><span>%s</span></div>' % ('פתוח תמיד' if he else 'Always open'))
    elif t.get('opening_hours'):
        f.append('<div><b style="font-size: 19px; font-weight: 500; height: 30px; align-items: center">%s</b><span>%s</span></div>' % (t['opening_hours'], 'שעות' if he else 'Hours'))
    if t.get('fee') in ('yes', 'no'):
        f.append('<div><b style="font-size: 19px; font-weight: 500; height: 30px; align-items: center; direction: inherit">%s</b><span>%s</span></div>'
                 % ((('בתשלום' if he else 'Paid') if t['fee'] == 'yes' else ('חינם' if he else 'Free')), 'כניסה' if he else 'Entry'))
    return '<div class="fx">%s</div>' % ''.join(f[:3])


def card(s, me, L='he', more=1):
    he = L == 'he'; hp = s['kind'] in HELP
    d = s.get('ts', '')[:10].split('-'); upd = '%s.%s.%s' % (int(d[2]), int(d[1]), d[0]) if len(d) == 3 else ''
    op = (s.get('tags') or {}).get('operator')
    sub = where(s, L) + (('</span><span class="sub"><bdi>%s</bdi>' % op) if op else '')
    head = ('<div class="pch"><span class="stk %s">%s<i></i></span><span class="c"><span class="k">%s</span><b>%s</b><span class="sub">%s</span></span>'
            '<button class="xb2" aria-label="%s">%s</button></div>'
            % ('help' if hp else '', plate(s['kind'], 'xl'), NAME[s['kind']][0 if he else 1] if s.get('name') else ('מקום שימושי' if he else 'Useful place'), title(s, L), sub,
               'סגירה' if he else 'Close', ic(U.P_X, 19, 2)))
    bt = ('<div class="bt"><button class="pri">%s %s</button><button class="sec" style="flex: none">%s %s</button></div>'
          % (ic(U.P_NAV, 19, 2), 'ניווט' if he else 'Directions', ic(G_['share'], 18, 2), 'שיתוף' if he else 'Share'))
    rest = [x for x in byd({s['kind']}, s['ll']) if x is not s][:more]
    mo = ('<p style="font-size: 12.5px; font-weight: 700; color: var(--ink2); margin-top: 4px">%s</p><div style="display: flex; flex-direction: column; margin-top: -8px">%s</div>'
          % (('עוד %s קרוב' if he else 'Another %s nearby') % (NAME[s['kind']][0] if he else NAME[s['kind']][1].lower()), ''.join(row(x, me, L, True) for x in rest))) if rest else ''
    att = '<p class="att"><bdi>© OpenStreetMap</bdi>%s</p>' % ((' · %s %s' % ('עודכן' if he else 'updated', upd)) if upd else '')
    return head + facts(s, me, L) + bt + mo + att


def place_card(pick, L='he', v='svn', me=ME, H=408):
    s = pick
    o = mapbg(v) + marks(VW[v], {s['kind']}, sel=s, ymax=844 - H - 50) + you(VW[v], me) + chrome(L)
    return o + sheet(H, card(s, me, L), cls='v')


# ---------------------------------------------------------------- the menu
def near_svg(svg, x, y, r):
    """the lines of a picture, only those that pass within r of (x, y): keeps a lens light"""
    def keep(m):
        n = [float(v) for v in re.findall(r'-?\d+\.?\d*', m.group(1))]
        return m.group(0) if any(abs(n[i] - x) < r and abs(n[i + 1] - y) < r for i in range(0, len(n) - 1, 2)) else ''
    svg = re.sub(r'<path[^>]*? d="([^"]+)"[^>]*?/>', keep, svg)
    return re.sub(r'<(?:circle|rect|ellipse)[^>]*?/>', '', svg)


def lens(d, cam=0, state=None, sel=False, snowcap=False, zoom=1.0, lines=False):
    """a camera's lens, d wide: inside it the piece of the mountain picture near the camera (ours, painted), under glass.
    state: None (no reading from MTA) | 'off' | 'on'"""
    x, y, _, _ = P.pt(VH, *EN(CAMS[cam][1])); x, y = float(x), float(y); r = (d - 8) / 2
    ov = ''
    if lines:
        rr = r / zoom + 12
        ov = ('<span class="d">%s</span><span class="n">%s</span>'
              % (near_svg(P.runs_svg(VH, 'day', 'line'), x, y, rr) + near_svg(P.lifts_svg(VH, 'day', 'morning', cabins=False), x, y, rr),
                 near_svg(P.runs_svg(VH, 'night', 'line'), x, y, rr) + near_svg(P.lifts_svg(VH, 'night', 'night', cabins=False), x, y, rr)))
    im = ('<span class="lw" style="left: %.1fpx; top: %.1fpx; transform: scale(%.2f)"><img class="d" alt="" src="%s"><img class="n" alt="" src="%s">%s</span>'
          % (r - x * zoom, r - y * zoom, zoom, PB.U('hero-morning'), PB.U('hero-night'), ov))
    cap = ''
    if snowcap:
        w = d * .62; cap = '<span class="scp">%s</span>' % snow(w, max(7, round(d * .13))).replace('class="sn"', '')
    return ('<span class="ln %s %s" style="width: %dpx; height: %dpx"><span class="lim">%s</span><span class="lgs"></span>%s%s</span>'
            % ('off' if state == 'off' else '', 'sel' if sel else '', d, d, im, cap, '<span class="tly"></span>' if state == 'on' else ''))


def cmark(d, state=None, sel=False):
    cap = '<span class="scp">%s</span>' % snow(d * .6, 6).replace('class="sn"', '') if state == 'off' else ''
    return ('<span class="cmd %s %s" style="width: %dpx; height: %dpx">%s%s%s</span>'
            % ('sel' if sel else '', 'off' if state == 'off' else '', d, d, ic(G_['cam'], round(d * .52), 2), cap, '<span class="tly"></span>' if state == 'on' else ''))


def menu(L='he'):
    he = L == 'he'
    t1 = ('<button class="tl"><span class="ti" style="background: none; width: auto; justify-content: flex-start">%s</span><span class="te2">%s</span>'
          '<span><span class="tt" style="display: block">%s</span><span class="ts" style="display: block">%s</span></span></button>'
          % (plate('wc', '', sn=True), plate('atm', 's', sn=False) + plate('parking', 's', sn=False) + plate('rescue', 's', sn=False),
             'מקומות שימושיים' if he else 'Useful places', ('שירותים · %s %s ממך' if he else 'Toilets · %s %s from you') % dparts(dist(byd({'wc'}, ME)[0]['ll'], ME), L)))
    t2 = ('<button class="tl"><span class="ti" style="background: none; width: auto; justify-content: flex-start">%s</span><span class="te2" style="gap: 0">%s</span>'
          '<span><span class="tt" style="display: block">%s</span><span class="ts" style="display: block">%s</span></span></button>'
          % (lens(38, 3, zoom=.9), ''.join('<span style="margin-inline-start: -8px; display: flex">%s</span>' % lens(26, i, zoom=.8) for i in (0, 1, 2)),
             'מצלמות חיות' if he else 'Live cameras', '4 מצלמות על ההר' if he else '4 cameras on the mountain'))
    m = U.menu('trip', L)
    m = re.sub(r'<img alt="" src="/_blob/[0-9a-f]{32}"[^>]*>', '', m)      # the games thumbnails are not in the new canvas' asset store
    return m.replace('</div><div class="foot">', t1 + t2 + '</div><div class="foot">', 1)


def menu_screen():
    return U.mountain() + veil(0, 844, 'rgba(40,62,110,.14)') + menu()


# ---------------------------------------------------------------- live cameras
def cam_chip(on=False, live=None, L='he'):
    he = L == 'he'
    return ('<button class="cch glass %s" aria-pressed="%s">%s%s%s</button>'
            % ('on' if on else '', 'true' if on else 'false', ic(G_['cam'], 18, 2), 'מצלמות חיות' if he else 'Live cameras', '<span class="rd"></span>' if live else ''))


def cam_marks(sel=None, states=None, dy=0):
    o = ''
    off = [(-30, -22), (30, -20), (-32, -6), (-30, -14)]     # the lens sits beside the place, never on it
    for i, (nm, ll, he, en) in enumerate(CAMS):
        x, y, _, _ = P.pt(VH, *EN(ll)); y -= dy
        s = sel == i
        o += '<span class="cz" style="left: %.0fpx; top: %.0fpx; width: %dpx; height: %dpx"></span>' % (x, y, 38 if s else 30, 38 if s else 30)
        o += ('<span class="cmk" style="left: %.0fpx; top: %.0fpx">%s</span>'
              % (x + off[i][0] * (1.25 if s else 1), y + off[i][1] * (1.25 if s else 1), cmark(40 if s else 30, states[i] if states else None, sel=s)))
        if s:
            o += '<div class="tag" style="left: %.0fpx; top: %.0fpx; height: 26px; border-radius: 13px; font-size: 12.5px; z-index: 3">%s</div>' % (x + off[i][0] * 1.25, y + off[i][1] * 1.25 - 38, nm)
    return o


def cams_sheet(sel=0, states=None, L='he'):
    """all four at a glance, one chosen. states: None = we have no reading from MTA; else a list of 'on' / 'off'"""
    he = L == 'he'; nm, ll, nhe, nen = CAMS[sel]
    if states is None: sub = '4 מצלמות של MTA' if he else '4 MTA cameras'
    else:
        k = states.count('on')
        sub = ('4 מצלמות של MTA · %s' % ('כרגע לא משדרות' if k == 0 else '%d משדרות עכשיו' % k)) if he else ('4 MTA cameras · %s' % ('not live right now' if k == 0 else '%d live now' % k))
    head = ('<div style="display: flex; align-items: center; gap: 10px"><span style="display: flex; flex-direction: column; gap: 1px"><span class="ttl">%s</span><span class="sub">%s</span></span>'
            '<button class="xb2" aria-label="%s">%s</button></div>' % ('מצלמות חיות' if he else 'Live cameras', sub, 'סגירה' if he else 'Close', ic(U.P_X, 19, 2)))
    ls = ''
    for i, c in enumerate(CAMS):
        st = states[i] if states else None
        ls += ('<button class="%s" aria-pressed="%s">%s<b>%s</b></button>'
               % ('' if i == sel else 'o', 'true' if i == sel else 'false', lens(64, i, st, sel=i == sel, snowcap=st == 'off', zoom=1.15, lines=True), c[0].replace('MTA ', '').replace(' Gudauri', '')))
    st = states[sel] if states else None
    pill = '' if st is None else ('<span class="lv %s"><i></i>%s</span>' % (st, (('משדרת עכשיו' if he else 'Live now') if st == 'on' else ('לא משדרת כרגע' if he else 'Not live right now'))))
    det = ('<div style="display: flex; align-items: center; gap: 10px; border-top: 1px solid var(--line); padding-top: 12px"><span style="display: flex; flex-direction: column; gap: 1px; min-width: 0">'
           '<b style="font-size: 19px; font-weight: 700; line-height: 1.2; direction: ltr; unicode-bidi: isolate; text-align: start; width: max-content">%s</b><span class="sub">%s</span></span>'
           '<span style="margin-inline-start: auto">%s</span></div>' % (nm, nhe if he else nen, pill))
    lab = 'צפייה באתר MTA' if he else 'Watch on MTA'
    if st == 'off':
        btn = '<button class="sec" style="display: flex; align-items: center; justify-content: center; gap: 8px; width: 100%%">%s %s</button>' % (('לעמוד המצלמות של MTA' if he else "MTA's cameras page"), ic(G_['ext'], 17, 2))
    else:
        btn = '<button class="pri" style="display: flex; align-items: center; justify-content: center; gap: 8px; width: 100%%; flex: none">%s %s</button>' % (lab, ic(G_['ext'], 18, 2))
    return sheet(338, head + '<div class="cl">%s</div>' % ls + det + btn)


def mountain_top(L='he'):
    if L == 'en': return U.root_en()
    return U.mountain()


def cams_rest(L='he'):
    return mountain_top(L) + ctl_sw('pic') + U.dock(L) + cam_chip(False, None, L)


def cams_mode(sel=0, states=None, L='he'):
    dy = 150     # the view rises so the four cameras sit above the sheet (as the food map moves the mountain)
    o = ('<div style="position: absolute; left: 0; top: -%dpx; width: 390px; height: 844px">%s%s</div>'
         % (dy, PB.pic('hero', 'morning', 'night') + PB.base('hero', cabins=False), cam_marks(sel, states))
         + '<div style="position: absolute; left: 0; right: 0; top: %dpx; bottom: 0; background: var(--bg)"></div>' % (844 - dy))
    if L == 'he': o += top()
    else: o += top(text='11 of 14 lifts open · <span dir="ltr">−7°</span>', eg=False).replace('left: 64px', 'left: 12px; right: 64px').replace('left: 12px; padding: 0', 'right: 12px; left: auto; padding: 0')
    return o + cam_chip(True, bool(states and 'on' in states), L) + cams_sheet(sel, states, L)


# ---------------------------------------------------------------- the language board and the summary
def lang_board():
    def sw(mode):
        V = VW['svn']; pic_ = IMG['svn-day' if mode == 'day' else 'svn-night']
        s = [x for x in SV if x['kind'] == 'wc'][0]
        cell = lambda inner, cap: ('<div style="display: flex; flex-direction: column; align-items: center; gap: 12px"><div style="height: 96px; display: flex; align-items: flex-end; justify-content: center; position: relative; width: 100%%">%s</div>'
                                   '<span style="font-size: 12.5px; font-weight: 500; color: var(--ink); text-shadow: 0 0 6px var(--halo), 0 0 3px var(--halo)">%s</span></div>' % (inner, cap))
        st = lambda inner: '<div style="position: relative; width: 60px; height: 0">%s</div>' % inner
        row1 = (cell(st(sign(30, 0, 'wc')), 'מקום') + cell(st(sign(30, 0, 'atm', sel=True)), 'נבחר') + cell(st(totem(30, 0, ['rescue', 'wc', 'kids'], 3)), 'כמה במקום אחד')
                + cell(st(sign(30, 0, 'rescue')), 'עזרה') + cell(st(qdot(30, -6)), 'מחוץ לבחירה') + cell('<div style="position: relative; width: 70px; height: 60px"><span class="cz" style="left: 44px; top: 40px; width: 30px; height: 30px"></span><span class="cmk" style="left: 18px; top: 22px">%s</span></div>' % cmark(30), 'מצלמה, בערך כאן'))
        kinds = ''.join('<div style="display: flex; flex-direction: column; align-items: center; gap: 7px; width: 56px">%s<span style="font-size: 12px; font-weight: 500; line-height: 1.2; text-align: center; text-shadow: 0 0 6px var(--halo), 0 0 3px var(--halo)">%s</span></div>'
                        % (plate(k, 'l'), NAME[k][0]) for k in ['wc', 'atm', 'parking', 'fuel', 'rental', 'tickets', 'kids', 'view', 'rescue', 'pharmacy', 'police'])
        lenses = ''.join('<div style="display: flex; flex-direction: column; align-items: center; gap: 9px">%s<span style="font-size: 12.5px; font-weight: 500; text-shadow: 0 0 6px var(--halo), 0 0 3px var(--halo)">%s</span></div>' % (l, c) for l, c in
                         [(lens(72, 3, None, zoom=1.2, lines=True), 'אין קריאה מ-MTA'), (lens(72, 3, 'off', snowcap=True, zoom=1.2, lines=True), 'לא משדרת'), (lens(72, 3, 'on', zoom=1.2, lines=True), 'משדרת'), (lens(72, 3, 'on', sel=True, zoom=1.2, lines=True), 'נבחרה')])
        return ('<div class="%s" style="position: relative; width: 740px; height: 560px; border-radius: 28px; overflow: hidden; flex: none"><div class="scr" dir="rtl">'
                '<img alt="" src="/_blob/%s" style="position: absolute; left: 0; top: -420px; width: 740px">'
                '<div style="position: absolute; inset: 0; padding: 44px 40px 0; display: flex; flex-direction: column; gap: 44px; box-sizing: border-box">'
                '<div style="display: flex; justify-content: space-between; align-items: flex-end">%s</div>'
                '<div style="display: flex; justify-content: space-between">%s</div>'
                '<div style="display: flex; justify-content: space-around; align-items: flex-end; padding-top: 6px">%s</div></div></div></div>') % (mode, pic_, row1, kinds, lenses)
    return ('<div class="H" dir="rtl" style="width: 1640px; height: 680px; box-sizing: border-box; padding: 60px; display: flex; gap: 40px; background: #F6F7F9">%s%s</div>' % (sw('day'), sw('night')))


def wide_h(fn, title_, body, w, h):
    s = '''<!doctype html>
<html lang="he">
<head>
<meta charset="utf-8">
<title>%s</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
%s
<style>%s</style>
</helmet>
%s
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{"$preview":{"width":%d,"height":%d}}'>
class Component extends DCLogic {
renderVals() {
return {};
}
}
</script>
</body>
</html>
''' % (title_, MB.FONT, MB.CSS, body.strip(), w, h)
    open(os.path.join(OUT, fn), 'w', encoding='utf8').write(s)


def sc00():
    li = lambda b, t: '<li><b>%s</b> %s</li>' % (b, t)
    q = lambda n, t, r: '<div class="q"><span class="qn">%d</span><span><b>%s</b><br>%s</span></div>' % (n, t, r)
    body = ('<div><p class="k">SC00 · סבב 2 · 13.12.2026 · עיצוב בלבד, שום דבר לא נבנה</p><h1 style="font-size: 40px; font-weight: 900; line-height: 1.15; margin-top: 4px">מקומות שימושיים כשלטים על ההר, ומצלמות חיות כמצב שבוחרים</h1></div>'
            '<div style="display: flex; gap: 22px; align-items: stretch">'
            '<div class="card" style="flex: 1.15"><h2 style="font-size: 22px">מה מוצע</h2><ul>%s</ul></div>'
            '<div class="card" style="flex: 1"><h2 style="font-size: 22px">שלוש שאלות לפיני</h2>%s</div></div>'
            '<div class="card"><h2 style="font-size: 22px">מה אמיתי ומה דוגמה</h2><ul>%s</ul></div>'
            % (''.join([
                li('שלט, לא נקודה.', 'כל מקום הוא שלט קטן על עמוד עם שלג, ממשפחת שלטי המסלולים של האפליקציה. עזרה באדום. כמה מקומות באותה נקודה הם עמוד אחד עם כמה שלטים ומספר (SC7).'),
                li('ההר נשאר נקי.', 'על ההר הראשי אין שום דבר חדש במנוחה. המקומות חיים במסך משלהם, שנפתח מאריח בתפריט (SC1), על אותה מפה שזזה של מפת האוכל.'),
                li('מסילת סוגים במקום צ׳יפים של טקסט.', 'שורה אחת של שלטים: גם מקרא וגם סינון. בוחרים סוג, השלטים שלו נדלקים וכל השאר נקודות שקטות (SC2, SC3).'),
                li('רשימה שעונה על השאלה.', 'ב״הכל״: הקרוב ביותר מכל סוג. בסוג: הקרוב ביותר בגדול, והשאר לפי מרחק (SC2, SC3).'),
                li('כרטיס מקום.', 'השלט שנבחר נטוע בראש הכרטיס; מרחק, ורק מה ש-OpenStreetMap באמת יודע (פתוח תמיד, בתשלום); ניווט ושיתוף (SC5, SC6).'),
                li('עזרה.', 'שנייה במסילה, תמיד נראית. בראשה 112 עם כפתור חיוג שפותח את החייגן ולעולם לא מחייג לבד (SC4).'),
                li('מצלמות חיות.', 'צ׳יפ קבוע על ההר, מתחת לשורת המצב (SC10). נגיעה פותחת מצב מצלמות: ארבע עדשות על ההר ליד המקומות שלהן, וגיליון עם ארבעתן (SC11 עד SC13). גם אריח בתפריט (SC1).'),
                li('עדשה.', 'בכל עדשה רואים את חלק ההר שלנו שליד המצלמה, לא תמונה של MTA. לא משדרת: עדשה מכוסה כפור ושלג. משדרת: נורה אדומה. הצפייה עצמה באתר של MTA.')]),
               q(1, 'המצלמות על ההר: צ׳יפ שפותח מצב (SC10, SC11), או גם ארבע עדשות קבועות על ההר במנוחה?', 'ההמלצה: הצ׳יפ. הוא נראה מיד, ובמצב המצלמות העדשות על המפה. במנוחה ההר נשאר נקי.')
               + q(2, 'בעדשה: חלק ההר שלנו שליד המצלמה (מצויר), או רק סמל מצלמה?', 'ההמלצה: ההר שלנו. יפה, מראה איפה המצלמה, ואין בו תמונה של MTA. אם זה נקרא כמו שידור, נרד לסמל.')
               + q(3, 'במסך המקומות: מסילת שלטים (SC2), או צ׳יפים של טקסט כמו במפת האוכל?', 'ההמלצה: המסילה. היא גם המקרא של המפה, ו״עזרה״ בולטת בה בלי גלילה.'),
               ''.join([
                li('אמיתי:', 'כל 73 המקומות והמיקומים שלהם מ-OpenStreetMap (13.12.2026); ההר המצויר, המסלולים והרכבלים מהנתונים שלנו; שמות ארבע המצלמות כפי ש-MTA כותבת אותם.'),
                li('דוגמה:', 'הנקודה ״אני״ והמרחקים ממנה; מצב ״משדרת״ (היום כל הארבע לא משדרות, ואין לנו עדיין קריאה אוטומטית מ-MTA).'),
                li('מיקום המצלמות אינו ידוע.', 'MTA לא מפרסמת מיקום, ולכן כל עדשה יושבת ליד מקום אמיתי שלנו בתוך עיגול מקווקו של ״בערך כאן״, והמילים אומרות רק ״ליד״.'),
                li('הלוחות הקודמים (סבב 1) הוחלפו.', 'נשמרו רק הרעיונות שאהבת: אריח בתפריט, סינון לפי סוג, עזרה באדום עם 112.')])))
    MB.wide('SC00.dc.html', 'סיכום, המלצות ושאלות (SC00)', body, 1500, 900)


BOARDS = [  # (file, title, body fn, fixed mode or None, lang)
    ('SC1', 'התפריט · שני אריחים חדשים (SC1)', lambda: menu_screen(), None, 'he'),
    ('SC2', 'מקומות שימושיים · נפתח על ״הכל״ (SC2)', lambda: places_all(), None, 'he'),
    ('SC3', 'מקומות שימושיים · שירותים (SC3)', lambda: places_kind('wc'), None, 'he'),
    ('SC4', 'עזרה · 112 ועמדות הצלה, בלילה (SC4)', lambda: places_help(), 'night', 'he'),
    ('SC5', 'כרטיס מקום · כספומט (SC5)', lambda: place_card(byd({'atm'}, ME)[0]), None, 'he'),
    ('SC6', 'Place card · ticket office, night, English (SC6)', lambda: place_card([s for s in SV if s.get('name') == 'Ski Pass Office'][0], L='en'), 'night', 'en'),
    ('SC10', 'ההר במנוחה · הצ׳יפ ״מצלמות חיות״ (SC10)', lambda: cams_rest(), None, 'he'),
    ('SC11', 'מצב מצלמות · ארבע עדשות, בלי קריאה מ-MTA (SC11)', lambda: cams_mode(0, None), None, 'he'),
    ('SC12', 'מצב מצלמות · לא משדרות כרגע (SC12)', lambda: cams_mode(2, ['off'] * 4), None, 'he'),
    ('SC13', 'Cameras mode · two live, night, English (SC13)', lambda: cams_mode(3, ['on', 'off', 'off', 'on'], L='en'), 'night', 'en'),
]
MINE = ['SC00.dc.html', 'SC7.dc.html'] + [b[0] + '.dc.html' for b in BOARDS]
OLD = ['SC%s.dc.html' % i for i in ('00', 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13)]


def write_canvas():
    cj = os.path.join(OUT, 'canvas.json'); j = json.load(open(cj, encoding='utf8'))
    for fn in OLD:
        j['boards'].pop(fn, None)
        if fn not in MINE and os.path.exists(os.path.join(OUT, fn)): os.remove(os.path.join(OUT, fn))
    j['order'] = [f for f in j.get('order', []) if f not in OLD]
    for k in [k for k, v in j.get('notes', {}).items() if v.get('page') == PAGE and k != 'tsvc']: del j['notes'][k]
    T = {b[0] + '.dc.html': b[1] for b in BOARDS}
    place = [('SC00.dc.html', 0, 0, 1500, 900, 'סיכום, המלצות ושאלות (SC00)'), ('SC7.dc.html', 1580, 0, 1640, 680, 'השפה: שלטים ועדשות, ביום ובלילה (SC7)')]
    rows = [('מקומות שימושיים', ['SC1', 'SC2', 'SC3', 'SC4', 'SC5', 'SC6']), ('מצלמות חיות', ['SC10', 'SC11', 'SC12', 'SC13'])]
    y = 900 + 420
    for i, (name, codes) in enumerate(rows):
        j.setdefault('notes', {})['svc_t%d' % (i + 1)] = dict(kind='title1', maxW=2700, page=PAGE, x=0, y=y - 300, text=name)
        for k, c in enumerate(codes): place.append((c + '.dc.html', 470 * k, y, 390, 844, T[c + '.dc.html']))
        y += 844 + 520
    for fn, x, y_, w, h, t in place:
        j['boards'][fn] = dict(x=x, y=y_, w=w, h=h, title=t, page=PAGE); j['order'].append(fn)
    [pg for pg in j['pages'] if pg['id'] == PAGE][0]['name'] = PAGE_NAME
    open(cj, 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


def boards():
    for code, t, fn, fx, lang in BOARDS:
        PB.phone(code + '.dc.html', t, fn(), night=fx == 'night', fixed=fx, lang=lang)
    wide_h('SC7.dc.html', 'השפה: שלטים ועדשות, ביום ובלילה (SC7)', lang_board(), 1640, 680)
    sc00()
    write_canvas()
    known = set(json.load(open(os.path.join(OUT, 'canvas.json'), encoding='utf8'))['boards'])
    for f in os.listdir(OUT):          # importing mtn_boards writes its own boards as a side effect: not ours, not in this canvas
        if f.endswith('.dc.html') and f not in known: os.remove(os.path.join(OUT, f))
    print('wrote', len(MINE), 'boards to', OUT)


def preview(out):
    """plain pages for a local screenshot: no canvas runtime, pictures from the repo"""
    os.makedirs(out, exist_ok=True)
    A = os.path.join(ROOT, 'design/redesign/assets'); c2 = json.load(open(os.path.join(ROOT, 'design/redesign/canvas2/assets.json')))['map']
    loc = {v: os.path.join(SC2, k + '.jpg') for k, v in IMG.items()}
    for k, v in PB.IMG.items():
        loc[v] = loc[c2.get(v, v)] = os.path.join(A, 'pk-' + k + '.jpg')
    for k, v in U.THUMB.items():
        loc[v] = os.path.join(ROOT, 'site/games/thumbs', {'fresh': 'fresh-snow'}.get(k, k) + '.webp')
    for fn in MINE:
        s = open(os.path.join(OUT, fn), encoding='utf8').read()
        s = s.replace('<script src="./support.js"></script>', '').replace('<x-dc>', '').replace('</x-dc>', '').replace('<helmet>', '').replace('</helmet>', '')
        s = re.sub(r'<script type="text/x-dc".*?</script>', '', s, flags=re.S)
        s = re.sub(r'/_blob/([0-9a-f]{32})', lambda m: 'file://' + loc.get(m.group(1), '/missing/' + m.group(1)), s)
        for mode in ('day', 'night'):
            open(os.path.join(out, fn.replace('.dc.html', '-%s.html' % mode)), 'w', encoding='utf8').write(s.replace('{{mode}}', mode))


if __name__ == '__main__':
    a = sys.argv[1:] or ['boards']
    if a[0] == 'boards': boards()
    elif a[0] == 'preview': boards(); preview(a[1])
