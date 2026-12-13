#!/usr/bin/env python3
"""Round 3 of "useful places and live cameras" (correction round D2b; brief: docs/handoff/2026-12-13-whats-new-design-2/BRIEF.md,
section "Correction round for D2"). Canvas page `svc`, boards SC00, SC1-SC7, SC10-SC13 in design/redesign/canvas2/project/.
Design only, nothing is built. Handoff: design/handoff/2026-12-13-services-layer-2/README.md, section "Round 3".

Pini rejected round 2 (snow-capped sign plates on posts, frosted lenses): that came from the OLD site language. This round is
built only from the shipped app, read in its code (app/android/.../redesign: LiveFood, LiveSheets, LiveShelf, LiveMenu,
LiveLifts) and checked against its real screenshots (Android QA runs of 13.12.2026, assets/sc3/; SC7 sets them side by side):
  * SC10 and SC1 ARE real screenshots (the tester line removed), with only the new chip and the two new tiles added;
  * a place is the food map's round pin (26, white border, glyph), ink like the ticket office pin, help in red;
  * the places screen is the food screen: back, compass, where-am-I, the opaque sheet, chips, rows, clusters, quiet dots;
  * cameras: the mountain chip of the shelf, the pin family in a dashed "about here" ring, thumbnails like the run card videos.

Usage:
  python3 design/redesign/tools/sc3_boards.py boards          # writes the boards and the svc page of canvas.json
  python3 design/redesign/tools/sc3_boards.py preview <dir>   # plain pages for a local screenshot (pictures from the repo)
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

if len(sys.argv) > 1 and sys.argv[1] == 'render':   # round 2's three painted views (already in the canvas)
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
PAGE, PAGE_NAME = 'svc', 'מקומות שימושיים ומצלמות חיות · סבב 3 (13.12)'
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


# ---------------------------------------------------------------- the real app's parts (read in app/android/.../redesign)
# Sheet: SheetInk + LiveSheet (opaque surface, 28 top corners, 1 dp line, grabber 38 x 5). Pins: LiveFood.PinDot (26 circle,
# 2 dp white border, 14 glyph; chosen 40 with a 3 dp accent ring), NameTag (ink pill 26, 38 above), ClusterDot (40 accent,
# 46 surface ring, 56 halo), QuietDot (10 accent at 45 percent in a 13 surface ring). Chips: FoodChipPill (44, accent when on,
# 1.5 dp line when off). Rows: FoodRow (36 circle, 15.5 bold, 12.5 line). Place head: PlaceHead (44 circle, 21 bold, X 44;
# "ניווט" accent 46 and "שיתוף" outlined 46). Mountain chip: LiveShelf.Chip (36, ink when on, surface and 1 dp line when off).
# Menu tile: LiveMenu.Tile (radius 22, 1 dp line, 36 tint circle with the accent icon). State dot: LiveLifts (open green, closed
# red, no report an empty ring); live = the record red (#E5352B). The map is the app's own picture (hero-*.webp, peak.py).
IMG.update({'real-mtn-day': '8291f0c93e6724c30699ccd389ba7cb2', 'real-mtn-night': '36e41a202b0dd38fd4311b497503e110',
            'real-menu-night': '6445d912e89330ee256b2f8717695977', 'compare': 'b2123ce067a880f151fa93f550fee7f6'})   # canvas asset ids
REAL = os.path.join(ROOT, 'design/redesign/assets/sc3')

CSS3 = """
.H{--surf:#F7FAFD;--case:#FFFFFF;--red:#E5352B;--onred:#FFFFFF;--pin:#0E2233;--onpin:#FFFFFF;--tint:rgba(107,63,212,.11);--tile:rgba(255,255,255,.74)}
.H .night{--surf:#0F1828;--case:#FFFFFF;--red:#E5352B;--onred:#FFFFFF;--pin:#EAF1F8;--onpin:#0F1828;--tint:rgba(183,156,255,.17);--tile:#202737}
.H .zrb{position:absolute;left:0;top:0;width:390px;height:844px}
/* LiveSheet */
.H .zsh{position:absolute;left:0;right:0;bottom:0;background:var(--surf);border:1px solid var(--line);border-bottom:0;border-radius:28px 28px 0 0;box-shadow:0 -4px 16px rgba(8,18,36,.16);padding:10px 18px 0;box-sizing:border-box;display:flex;flex-direction:column;gap:0;overflow:hidden}
.H .zsh .zgb{width:38px;height:5px;border-radius:3px;background:var(--line);align-self:center;flex:none}
.H .zsh .ztt{font-size:21px;font-weight:700;line-height:1.25;margin-top:8px}
/* glass circles of the food screen: 44, surface, 1 dp line, shadow 8 */
.H .zgc{position:absolute;width:44px;height:44px;border-radius:50%;background:var(--surf);border:1px solid var(--line);box-shadow:0 3px 9px rgba(8,18,36,.22);display:flex;align-items:center;justify-content:center;box-sizing:border-box;color:var(--ink)}
/* FoodChipPill */
.H .zcr{display:flex;gap:8px;margin:8px -18px 4px;padding:0 18px;overflow:hidden;flex:none}
.H .zfc{height:44px;padding:0 14px;border-radius:22px;border:1.5px solid var(--line);display:flex;align-items:center;gap:6px;font-size:15px;font-weight:600;white-space:nowrap;flex:none;box-sizing:border-box;color:var(--ink)}
.H .zfc.zon{background:var(--acc);border-color:transparent;color:var(--onacc)}
.H .zfc.zhp{color:var(--red)}.H .zfc.zhp.zon{background:var(--red);color:var(--onred)}
/* PinDot, NameTag, ClusterDot, QuietDot */
.H .zpd{position:absolute;width:26px;height:26px;border-radius:50%;transform:translate(-50%,-50%);border:2px solid #FFFFFF;box-sizing:border-box;display:flex;align-items:center;justify-content:center;background:var(--pin);color:var(--onpin);box-shadow:0 1px 4px rgba(8,18,36,.3)}
.H .zpd.zhp{background:var(--red);color:var(--onred)}
.H .zpd.zon{width:40px;height:40px;box-shadow:0 0 0 3px var(--acc),0 4px 10px rgba(8,18,36,.3);z-index:3}
.H .zpd.zdim{opacity:.35}
.H .znt{position:absolute;transform:translate(-50%,0);height:26px;padding:0 10px;border-radius:13px;background:var(--ink);color:var(--bg);font-size:12.5px;font-weight:700;display:flex;align-items:center;white-space:nowrap;z-index:4;direction:ltr}
.H .zpn{position:absolute;transform:translate(-50%,0);font-size:12.5px;font-weight:700;color:var(--ink);white-space:nowrap;text-shadow:0 0 3px var(--halo),0 0 3px var(--halo),0 0 6px var(--halo);direction:ltr}
.H .zcl{position:absolute;width:56px;height:56px;border-radius:50%;transform:translate(-50%,-50%);background:rgba(107,63,212,.30);display:flex;align-items:center;justify-content:center}
.H .night .zcl{background:rgba(183,156,255,.30)}
.H .zcl i{width:46px;height:46px;border-radius:50%;background:var(--surf);display:flex;align-items:center;justify-content:center;font-style:normal}
.H .zcl b{width:40px;height:40px;border-radius:50%;background:var(--acc);color:var(--onacc);font-size:16px;font-weight:700;display:flex;align-items:center;justify-content:center}
.H .zqd{position:absolute;width:13px;height:13px;border-radius:50%;transform:translate(-50%,-50%);background:var(--surf);display:flex;align-items:center;justify-content:center}
.H .zqd::after{content:'';width:10px;height:10px;border-radius:50%;background:var(--acc);opacity:.45}
.H .zme{position:absolute;width:16px;height:16px;border-radius:50%;transform:translate(-50%,-50%);background:#2F7BFF;border:3px solid #fff;box-shadow:0 0 0 7px rgba(47,123,255,.25)}
/* FoodRow, with the distance of the station's places list */
.H .zfr{display:flex;align-items:center;gap:12px;min-height:58px;border-bottom:1px solid var(--line);text-align:start;flex:none}
.H .zfr .zci{width:36px;height:36px;border-radius:50%;display:flex;align-items:center;justify-content:center;flex:none;background:var(--pin);color:var(--onpin)}
.H .zfr .zci.zhp{background:var(--red);color:var(--onred)}
.H .zfr .zc{flex:1;min-width:0;display:flex;flex-direction:column}
.H .zfr .zc b{font-size:15.5px;font-weight:700;line-height:1.3;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .zfr .zc span{font-size:12.5px;color:var(--ink2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .zfr .ze{font-size:13.5px;color:var(--ink2);white-space:nowrap;flex:none;font-variant-numeric:tabular-nums}
.H .zatt{font-size:11.5px;color:var(--ink2);padding-top:10px;flex:none}
/* PlaceHead and its two buttons */
.H .zph{display:flex;align-items:center;gap:12px;margin-top:8px;flex:none}
.H .zph .zci{width:44px;height:44px;border-radius:50%;display:flex;align-items:center;justify-content:center;flex:none;background:var(--pin);color:var(--onpin)}
.H .zph .zci.zhp{background:var(--red);color:var(--onred)}
.H .zph .zc{flex:1;min-width:0;display:flex;flex-direction:column}
.H .zph .zc b{font-size:21px;font-weight:700;line-height:1.25}
.H .zph .zc span{font-size:12.5px;color:var(--ink2)}
.H .zx4{width:44px;height:44px;display:flex;align-items:center;justify-content:center;flex:none;color:var(--ink)}
.H .zb2{display:flex;gap:10px;margin-top:10px;flex:none}
.H .zb2>*{flex:1;height:46px;border-radius:23px;display:flex;align-items:center;justify-content:center;gap:6px;font-size:15px;font-weight:700;box-sizing:border-box}
.H .zb2 .za{background:var(--acc);color:var(--onacc)}.H .zb2 .zo{border:1px solid var(--line);color:var(--ink)}
.H .zb2 .zr{background:var(--red);color:var(--onred)}
/* the lift panel's numbers */
.H .zst{display:flex;gap:26px;margin-top:14px;flex:none}
.H .zst div{display:flex;flex-direction:column;gap:0}
.H .zst b{font-size:30px;font-weight:400;line-height:1.1;direction:ltr;text-align:start}
.H [dir=rtl] .zst b{text-align:end}
.H .zst span{font-size:12.5px;color:var(--ink2)}
/* 112: a row of the list with the red circle and a red button */
.H .zsos{display:flex;align-items:center;gap:12px;min-height:66px;border-bottom:1px solid var(--line);flex:none}
.H .zsos .zci{width:36px;height:36px;border-radius:50%;background:var(--red);color:var(--onred);display:flex;align-items:center;justify-content:center;flex:none}
.H .zsos .zc{flex:1;display:flex;flex-direction:column}
.H .zsos .zc b{font-size:21px;font-weight:700;line-height:1.2;direction:ltr;text-align:start}
.H [dir=rtl] .zsos .zc b{text-align:end}
.H .zsos .zc span{font-size:12.5px;color:var(--ink2)}
.H .zsos .zdl{height:46px;padding:0 22px;border-radius:23px;background:var(--red);color:var(--onred);font-size:15px;font-weight:700;display:flex;align-items:center;gap:6px;flex:none}
/* LiveShelf.Chip on the mountain (the cameras chip) */
.H .zmc{position:absolute;height:36px;padding:0 13px 0 12px;border-radius:18px;background:var(--surf);border:1px solid var(--line);box-shadow:0 3px 9px rgba(8,18,36,.2);display:flex;align-items:center;gap:7px;font-size:13px;font-weight:500;color:var(--ink);box-sizing:border-box;white-space:nowrap}
.H .zmc.zon{background:var(--ink);color:var(--bg);border-color:transparent;font-weight:700}
.H .zmc .zlv{width:8px;height:8px;border-radius:50%;background:var(--red);box-shadow:0 0 0 2px var(--case)}
/* cameras: the four in the sheet are thumbnails like the run card's videos */
.H .zcv{display:flex;justify-content:space-between;margin-top:12px;flex:none}
.H .zcv button{display:flex;flex-direction:column;align-items:center;gap:7px;width:80px}
.H .zcv b{font-size:12.5px;font-weight:700;direction:ltr;white-space:nowrap}.H .zcv button.zo b{font-weight:500;color:var(--ink2)}
.H .zth{position:relative;width:80px;height:60px;border-radius:12px;overflow:hidden;background:#9FB6DA;box-sizing:border-box}
.H .zth .zin{position:absolute;width:390px;height:844px;transform-origin:0 0}
.H .zth .zin img{position:absolute;left:0;top:0;width:390px}.H .zth .zin svg{position:absolute;left:0;top:0}
.H .zth.zoff .zin{filter:grayscale(1);opacity:.38}
.H .zth.zoff::after{content:'';position:absolute;inset:0;border-radius:12px;border:1.5px dashed var(--ink2)}
.H .zth.zon::after{content:'';position:absolute;inset:0;border-radius:12px;box-shadow:inset 0 0 0 3px var(--acc)}
.H .zth .zrd{position:absolute;top:6px;inset-inline-start:6px;width:10px;height:10px;border-radius:50%;background:var(--red);box-shadow:0 0 0 2px #fff;z-index:2}
.H .zsd{display:inline-flex;align-items:center;gap:8px;font-size:15px;white-space:nowrap}
.H .zsd i{width:10px;height:10px;border-radius:50%;box-sizing:border-box;flex:none}
.H .zsd.zlv i{background:var(--red)}.H .zsd.zoff{color:var(--ink2)}.H .zsd.zoff i{border:1.5px solid var(--ink2)}
.H .zpr{height:52px;border-radius:26px;background:var(--acc);color:var(--onacc);font-size:16px;font-weight:700;display:flex;align-items:center;justify-content:center;gap:8px;margin-top:14px;flex:none}
.H .zpr.zo{background:none;border:1px solid var(--line);color:var(--ink);font-weight:500;font-size:15px}
/* a camera on the map: the pin family with the camera glyph, inside a dashed "about here" ring */
.H .zaz{position:absolute;width:52px;height:52px;border-radius:50%;transform:translate(-50%,-50%);border:1.5px dashed var(--acc);background:rgba(107,63,212,.10);box-sizing:border-box}
.H .night .zaz{background:rgba(183,156,255,.14)}
.H .zaz.zon{width:64px;height:64px}
.H .zpd .zlr{position:absolute;top:-3px;inset-inline-end:-3px;width:9px;height:9px;border-radius:50%;background:var(--red);box-shadow:0 0 0 2px #fff}
.H .zpd.zon .zlr{top:-1px;inset-inline-end:-1px}
/* menu tile (LiveMenu.Tile), placed over the real menu */
.H .zmt{position:absolute;height:100px;border-radius:22px;background:var(--tile);border:1px solid var(--line);box-sizing:border-box;padding:12px 14px;display:flex;flex-direction:column;justify-content:space-between}
.H .zmt .zti{width:36px;height:36px;border-radius:50%;background:var(--tint);color:var(--acc);display:flex;align-items:center;justify-content:center}
.H .zmt b{font-size:16px;font-weight:700;line-height:1.25;display:block}
.H .zmt span{font-size:12.5px;color:var(--ink2);display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .zmt .zte{position:absolute;top:12px;inset-inline-end:12px;display:flex;align-items:center;gap:6px;font-size:12.5px;font-weight:700;color:var(--ink2)}
"""
MB.CSS = MB.CSS + CSS3


def src(key):
    return '/_blob/%s' % IMG[key]


def realbg(key_d, key_n=None):
    if key_n is None: return '<img class="zrb" alt="" src="%s">' % src(key_d)
    return '<img class="zrb d" alt="" src="%s"><img class="zrb n" alt="" src="%s">' % (src(key_d), src(key_n))


# glyphs: the food screen's own (fork, cup) plus the services set; 24 box, stroke
def gly(kind, s=14, w=2.2):
    if kind == 'wc':
        return ('<svg width="%d" height="%d" viewBox="0 0 24 24" aria-hidden="true"><text x="12" y="16.3" text-anchor="middle" font-family="Heebo,system-ui,sans-serif" '
                'font-weight="900" font-size="11.5" fill="currentColor">WC</text></svg>' % (s, s))
    if kind == 'parking':
        return ('<svg width="%d" height="%d" viewBox="0 0 24 24" aria-hidden="true"><text x="12" y="19" text-anchor="middle" font-family="Heebo,system-ui,sans-serif" '
                'font-weight="900" font-size="19" fill="currentColor">P</text></svg>' % (s, s))
    if kind == 'rescue':
        return '<svg width="%d" height="%d" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="4.200" stroke-linecap="round" aria-hidden="true"><path d="M12 5v14M5 12h14"/></svg>' % (s, s)
    return ic(G_[kind], s, w)


X_ = '<path d="M6 6l12 12M18 6 6 18"/>'
FWD = '<path d="M5 12h14M13 6l6 6-6 6"/>'          # Icons.forward: drawn mirrored in RTL like the app
BACK = '<path d="M5 12h14M13 6l6 6-6 6"/>'
INFO = '<circle cx="12" cy="12" r="9"/><path d="M12 11v5.500M12 7.600v.1"/>'
LOC = '<path d="m3 11 18-8-8 18-2-8z"/>'
COMPASS = ('<svg width="20" height="20" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2.500 15.300 12H8.700z" fill="#E5352B"/>'
           '<path d="M12 21.500 8.700 12h6.600z" fill="currentColor"/></svg>')


def gcirc(x, y, inner, label):
    return '<button class="zgc" style="left: %dpx; top: %dpx" aria-label="%s">%s</button>' % (x, y, label, inner)


def food_chrome(L='he', sheet_top=500, compass=True):
    """the food screen's controls (LiveFood): back at the start corner, the compass at the end, where-am-I riding the sheet"""
    he = L == 'he'
    bk = '<span style="display: flex; %s">%s</span>' % ('' if he else 'transform: scaleX(-1)', ic(BACK, 22, 2.2))
    o = ('<button class="zgc" style="top: 19px; inset-inline-start: 12px" aria-label="%s">%s</button>' % ('חזרה' if he else 'Back', bk))
    if compass: o += '<button class="zgc" style="top: 19px; inset-inline-end: 12px" aria-label="%s">%s</button>' % ('צפון למעלה' if he else 'North up', COMPASS)
    o += ('<button class="zgc" style="top: %dpx; inset-inline-end: 12px" aria-label="%s">%s</button>'
          % (sheet_top - 56, 'איפה אני' if he else 'Where am I', ic(LOC, 21, 2)))
    return o


def pin(x, y, kind, on=False, dim=False, live=False, glyph=None):
    g = glyph or kind
    return ('<span class="zpd %s %s %s" style="left: %.0fpx; top: %.0fpx">%s%s</span>'
            % ('zhp' if kind in HELP else '', 'zon' if on else '', 'zdim' if dim else '', x, y, gly(g, 22 if on else 14), '<i class="zlr"></i>' if live else ''))


def nametag(x, y, text, on=True):
    return '<span class="znt" style="left: %.0fpx; top: %.0fpx">%s</span>' % (x, y - (38 + 26 - 13) if on else y - 51, text)


def cluster(x, y, n):
    return '<span class="zcl" style="left: %.0fpx; top: %.0fpx"><i><b>%d</b></i></span>' % (x, y, n)


def qdot(x, y): return '<span class="zqd" style="left: %.0fpx; top: %.0fpx"></span>' % (x, y)


def me(V, ll):
    x, y, _, _ = P.pt(V, *EN(ll)); return '<span class="zme" style="left: %.0fpx; top: %.0fpx"></span>' % (x, y)


def pts(V, items, ymax=560, ymin=70):
    o = []
    for s in items:
        x, y, vis, _ = P.pt(V, *EN(s['ll']))
        if 14 < x < 376 and ymin < y < ymax: o.append((float(x), float(y), s))
    return o


def group(pp, r=30, gap=(78, 30)):
    """the food map's rule (FoodLabels): 3 or more within 30 px become one counted circle, 2 stay plain pins; a single pin
    gets its name when it does not collide with a name already placed, the one nearest the centre first"""
    left = sorted(pp, key=lambda p: math.hypot(p[0] - 195, p[1] - 300)); out = []; names = []
    while left:
        x, y, s = left.pop(0)
        near = [p for p in left if math.hypot(p[0] - x, p[1] - y) < r]
        for p in near: left.remove(p)
        g = [(x, y, s)] + near
        if len(g) >= 3:
            out.append(('c', sum(p[0] for p in g) / len(g), sum(p[1] for p in g) / len(g), [p[2] for p in g]))
        else:
            for gx, gy, gs in g:
                ok = len(g) == 1 and bool(gs.get('name')) and all(abs(gx - a) > gap[0] or abs(gy - b) > gap[1] for a, b in names)
                if ok: names.append((gx, gy))
                out.append(('p', gx, gy, gs, ok))
    return out


def marks(V, focus=None, sel=None, names=True, ymax=560):
    o = ''
    if focus is not None:
        for x, y, s in pts(V, [s for s in SV if s['kind'] not in focus], ymax): o += qdot(x, y)
    inf = [s for s in SV if focus is None or s['kind'] in focus]
    tags = ''
    for g in group(pts(V, inf, ymax)):
        if g[0] == 'c': o += cluster(g[1], g[2], len(g[3]))
        else:
            _, x, y, s, nm = g
            if s is sel:
                o += pin(x, y, s['kind'], on=True); tags += nametag(x, y, title(s))
            else:
                o += pin(x, y, s['kind'], dim=bool(sel) and s['kind'] != sel['kind'])
                if nm and not sel and names: tags += '<span class="zpn" style="left: %.0fpx; top: %.0fpx">%s</span>' % (x, y + 17, s['name'])
    return o + tags


def mapbg(v, dy=0):
    st = 'left: 0; top: %dpx; width: 390px; height: 844px' % -dy
    return ('<img class="pic d" alt="" src="/_blob/%s" style="%s"><img class="pic n" alt="" src="/_blob/%s" style="%s">' % (IMG[v + '-day'], st, IMG[v + '-night'], st)
            + '<div style="position: absolute; left: 0; top: %dpx">%s</div>' % (-dy, PB.base(v, cabins=False)))


def chips(on, L='he'):
    o = ''
    for cid, he, en, ks, g in RAIL:
        n = '' if cid == 'help' else ' · %d' % count(cid)
        o += ('<button class="zfc %s %s" aria-pressed="%s">%s%s%s</button>'
              % ('zon' if cid == on else '', 'zhp' if cid == 'help' else '', 'true' if cid == on else 'false',
                 gly('rescue', 13) if cid == 'help' else '', he if L == 'he' else en, n))
    return '<div class="zcr" role="tablist">%s</div>' % o


def dtext(m, L='he'):
    n, u = dparts(m, L); return '<bdi>%s %s</bdi>' % (n, u) if L == 'en' else '%s %s' % (n, u)


def kindname(s, L): return NAME[s['kind']][0 if L == 'he' else 1]


def frow(s, me_, L='he', line=None):
    t, w = tw(s, L)
    line = line or ('%s · %s' % (kindname(s, L), w) if s.get('name') else w)
    return ('<button class="zfr"><span class="zci %s">%s</span><span class="zc"><b>%s</b><span>%s</span></span><span class="ze">%s</span></button>'
            % ('zhp' if s['kind'] in HELP else '', gly(s['kind'], 19), t, line, dtext(dist(s['ll'], me_), L)))


def tw(s, L):
    if not s.get('name'):
        t, w = near_t(s, L)
        if t: return '%s %s' % (kindname(s, L), t.replace('ליד', 'ליד') if L == 'he' else t.replace('By', 'by')), w
        return kindname(s, L), where(s, L)
    return title(s, L), where(s, L)


def sheet(h, body):
    return '<div class="zsh" style="height: %dpx"><span class="zgb"></span>%s</div>' % (h, body)


def byd(kinds, me_): return sorted([s for s in SV if s['kind'] in kinds], key=lambda s: dist(s['ll'], me_))


def osm_line(L='he'):
    return '<p class="zatt">%s · © OpenStreetMap</p>' % ('כדאי לבדוק במקום' if L == 'he' else 'Worth checking on the spot')


# ---------------------------------------------------------------- useful places
def places_all(L='he'):
    H = 400; T = 844 - H
    o = mapbg('svn') + marks(VW['svn'], None, ymax=T - 8) + me(VW['svn'], ME) + food_chrome(L, T)
    near = [byd(ks, ME)[0] for ks in ({'wc'}, {'atm'}, {'parking'})]
    body = ('<span class="ztt">%s</span>%s%s' % ('מקומות שימושיים' if L == 'he' else 'Useful places', chips('all', L), ''.join(frow(s, ME, L) for s in near)))
    return o + sheet(H, body)


def places_kind(cid='wc', L='he', v='svn', me_=ME, n=4):
    H = 400; T = 844 - H; ks = RK[cid][3]; it = byd(ks, me_)
    o = mapbg(v) + marks(VW[v], ks, ymax=T - 8) + me(VW[v], me_) + food_chrome(L, T)
    body = '<span class="ztt">%s</span>%s%s' % ('מקומות שימושיים' if L == 'he' else 'Useful places', chips(cid, L), ''.join(frow(s, me_, L) for s in it[:n]))
    return o + sheet(H, body)


def places_help(L='he'):
    H = 440; T = 844 - H; it = byd(HELP, ME_UP)
    o = mapbg('svm') + marks(VW['svm'], HELP, ymax=T - 8) + me(VW['svm'], ME_UP) + food_chrome(L, T)
    he = L == 'he'
    sos = ('<div class="zsos"><span class="zci">%s</span><span class="zc"><b>112</b><span>%s</span></span><button class="zdl" aria-label="%s">%s %s</button></div>'
           % (ic(G_['phone'], 19, 2), 'חירום, בכל גאורגיה' if he else 'Emergency, all of Georgia', 'חיוג לחירום, 112' if he else 'Call emergency, 112',
              ic(G_['phone'], 17, 2), 'חיוג' if he else 'Call'))
    body = '<span class="ztt">%s</span>%s%s%s' % ('מקומות שימושיים' if he else 'Useful places', chips('help', L), sos, ''.join(frow(s, ME_UP, L) for s in it[:3]))
    return o + sheet(H, body)


def place_card(s, L='he', v='svn', me_=ME, H=392):
    he = L == 'he'; T = 844 - H
    o = mapbg(v) + marks(VW[v], {s['kind']}, sel=s, ymax=T - 8) + me(VW[v], me_) + food_chrome(L, T)
    t = s.get('tags') or {}
    line = '%s · %s' % (kindname(s, L), where(s, L))
    op = t.get('operator')
    head = ('<div class="zph"><span class="zci %s">%s</span><span class="zc"><b>%s</b><span>%s</span>%s</span><button class="zx4" aria-label="%s">%s</button></div>'
            % ('zhp' if s['kind'] in HELP else '', gly(s['kind'], 22), title(s, L), line, ('<span><bdi>%s</bdi></span>' % op) if op else '', 'סגירה' if he else 'Close', ic(X_, 20, 2.2)))
    bt = ('<div class="zb2"><button class="za">%s %s</button><button class="zo">%s %s</button></div>'
          % ('<span style="display: flex; %s">%s</span>' % ('transform: scaleX(-1)' if he else '', ic(FWD, 18, 2.2)), 'ניווט' if he else 'Directions', ic(G_['share'], 18, 2), 'שיתוף' if he else 'Share'))
    n, u = dparts(dist(s['ll'], me_), L)
    st = '<div><b>%s</b><span>%s %s</span></div>' % (n, u, 'ממך' if he else 'from you')
    if t.get('opening_hours') == '24/7': st += '<div><b>24/7</b><span>%s</span></div>' % ('פתוח תמיד' if he else 'Always open')
    elif t.get('opening_hours'): st += '<div><b style="font-size: 20px; line-height: 33px">%s</b><span>%s</span></div>' % (t['opening_hours'], 'שעות' if he else 'Hours')
    if t.get('fee') in ('yes', 'no'):
        st += '<div><b style="font-size: 20px; line-height: 33px">%s</b><span>%s</span></div>' % ((('בתשלום' if he else 'Paid') if t['fee'] == 'yes' else ('חינם' if he else 'Free')), 'כניסה' if he else 'Entry')
    rest = [x for x in byd({s['kind']}, s['ll']) if x is not s][:1]
    mo = ('<p style="font-size: 12.5px; font-weight: 700; color: var(--ink2); margin-top: 16px; flex: none">%s</p>%s'
          % (('עוד %s קרוב' if he else 'Another %s nearby') % (kindname(s, L) if he else kindname(s, L).lower()), ''.join(frow(x, me_, L) for x in rest))) if rest else ''
    d = s.get('ts', '')[:10].split('-')
    upd = (' · %s %d.%d.%s' % ('עודכן' if he else 'updated', int(d[2]), int(d[1]), d[0])) if len(d) == 3 else ''
    return o + sheet(H, head + bt + '<div class="zst">%s</div>' % st + mo + '<p class="zatt"><bdi>© OpenStreetMap</bdi>%s</p>' % upd)


# ---------------------------------------------------------------- live cameras
def thumb(cam, state=None, sel=False, w=80, h=60, zoom=1.6):
    x, y, _, _ = P.pt(VH, *EN(CAMS[cam][1])); x, y = float(x), float(y)
    lines = ('<span class="d">%s</span><span class="n">%s</span>'
             % (P.runs_svg(VH, 'day', 'line') + P.lifts_svg(VH, 'day', 'morning', cabins=False), P.runs_svg(VH, 'night', 'line') + P.lifts_svg(VH, 'night', 'night', cabins=False)))
    inner = ('<span class="zin" style="left: %.1fpx; top: %.1fpx; transform: scale(%.2f)"><img class="d" alt="" src="%s"><img class="n" alt="" src="%s">%s</span>'
             % (w / 2 - x * zoom, h / 2 - y * zoom, zoom, PB.U('hero-morning'), PB.U('hero-night'), lines))
    return ('<span class="zth %s %s" style="width: %dpx; height: %dpx">%s%s</span>'
            % ('zoff' if state == 'off' else '', 'zon' if sel else '', w, h, inner, '<i class="zrd"></i>' if state == 'on' else ''))


def cam_marks(sel=None, states=None, dy=0):
    o = ''; tag = ''
    for i, (nm, ll, he, en) in enumerate(CAMS):
        x, y, _, _ = P.pt(VH, *EN(ll)); y -= dy; s = sel == i; st = states[i] if states else None
        o += '<span class="zaz %s" style="left: %.0fpx; top: %.0fpx"></span>' % ('zon' if s else '', x, y)
        o += pin(x, y, 'cam', on=s, live=st == 'on', glyph='cam')
        if s: tag = nametag(x, y, nm)
    return o + tag


def cams_sheet(sel=0, states=None, L='he', H=330):
    he = L == 'he'; nm, ll, nhe, nen = CAMS[sel]
    if states is None: sub = '4 מצלמות של MTA' if he else '4 MTA cameras'
    else:
        k = states.count('on')
        sub = ('4 מצלמות של MTA · %s' % ('כרגע לא משדרות' if k == 0 else '%d משדרות עכשיו' % k)) if he else ('4 MTA cameras · %s' % ('none live right now' if k == 0 else '%d live now' % k))
    head = ('<div class="zph"><span class="zc"><b>%s</b><span>%s</span></span><button class="zx4" aria-label="%s">%s</button></div>'
            % ('מצלמות חיות' if he else 'Live cameras', sub, 'סגירה' if he else 'Close', ic(X_, 20, 2.2)))
    ls = ''
    for i, c in enumerate(CAMS):
        st = states[i] if states else None
        ls += ('<button class="%s" aria-pressed="%s">%s<b>%s</b></button>'
               % ('' if i == sel else 'zo', 'true' if i == sel else 'false', thumb(i, st, sel=i == sel), c[0].replace('MTA ', '').replace(' Gudauri', '')))
    st = states[sel] if states else None
    state = '' if st is None else ('<span class="zsd %s"><i></i>%s</span>' % ('zlv' if st == 'on' else 'zoff', (('משדרת עכשיו' if he else 'Live now') if st == 'on' else ('לא משדרת כרגע' if he else 'Not live right now'))))
    det = ('<div style="display: flex; align-items: center; gap: 10px; margin-top: 14px; padding-top: 12px; border-top: 1px solid var(--line); flex: none">'
           '<span style="display: flex; flex-direction: column; min-width: 0; flex: 1"><b style="font-size: 19px; font-weight: 700; line-height: 1.25; direction: ltr; text-align: start; width: max-content">%s</b>'
           '<span style="font-size: 12.5px; color: var(--ink2)">%s</span></span>%s</div>' % (nm, nhe if he else nen, state))
    ext = ic(G_['ext'], 17, 2)
    btn = (('<button class="zpr zo">%s %s</button>' % ('לעמוד המצלמות של MTA' if he else "MTA's cameras page", ext)) if st == 'off'
           else ('<button class="zpr">%s %s</button>' % ('צפייה באתר MTA' if he else 'Watch on MTA', ext)))
    return sheet(H, head + '<div class="zcv">%s</div>' % ls + det + btn)


def cam_chip(on=False, live=False, L='he', top=78):
    he = L == 'he'
    return ('<button class="zmc %s" style="top: %dpx; inset-inline-start: 12px" aria-pressed="%s">%s%s%s</button>'
            % ('zon' if on else '', top, 'true' if on else 'false', ic(G_['cam'], 17, 2), 'מצלמות חיות' if he else 'Live cameras', '<i class="zlv"></i>' if live else ''))


def cams_rest():
    """the real mountain screen (Android QA shots, the tester line removed), plus the cameras chip"""
    return realbg('real-mtn-day', 'real-mtn-night') + cam_chip(False, False)


def cams_mode(sel=0, states=None, L='he'):
    H = 330; T = 844 - H; dy = 150
    o = ('<div style="position: absolute; left: 0; top: -%dpx; width: 390px; height: 844px">%s</div>' % (dy, PB.pic('hero', 'morning', 'night') + PB.base('hero', cabins=False))
        + '<div style="position: absolute; left: 0; right: 0; top: %dpx; bottom: 0; background: var(--bg)"></div>' % (844 - dy))
    o += cam_marks(sel, states, dy) + food_chrome(L, T, compass=True)
    o += cam_chip(True, bool(states and 'on' in states), L, top=19).replace('inset-inline-start: 12px', 'inset-inline-start: 66px')
    return o + cams_sheet(sel, states, L, H)


# ---------------------------------------------------------------- the menu (the real night menu, two tiles added)
def menu_tiles():
    tl = lambda x, icon, t, s, end='': ('<button class="zmt" style="left: %dpx; width: 180px; top: 653px"><span class="zti">%s</span>%s<span><b>%s</b><span>%s</span></span></button>'
                                       % (x, icon, ('<span class="zte">%s</span>' % end) if end else '', t, s))
    d = dparts(dist(byd({'wc'}, ME)[0]['ll'], ME))
    return (tl(200, ic(INFO, 20, 2), 'מקומות שימושיים', 'שירותים · %s %s ממך' % d)
            + tl(10, ic(G_['cam'], 20, 2), 'מצלמות חיות', '4 מצלמות של MTA'))


def menu_screen():
    return realbg('real-menu-night') + menu_tiles()


# ---------------------------------------------------------------- summary and the comparison board
def sc00():
    li = lambda b, t: '<li><b>%s</b> %s</li>' % (b, t)
    q = lambda n, t, r: '<div class="q"><span class="qn">%d</span><span><b>%s</b><br>%s</span></div>' % (n, t, r)
    body = ('<div><p class="k">SC00 · סבב 3 · 13.12.2026 · עיצוב בלבד, שום דבר לא נבנה</p><h1 style="font-size: 40px; font-weight: 900; line-height: 1.15; margin-top: 4px">מקומות שימושיים ומצלמות חיות, בחלקים של האפליקציה עצמה</h1></div>'
            '<div style="display: flex; gap: 22px; align-items: stretch">'
            '<div class="card" style="flex: 1.15"><h2 style="font-size: 22px">מה השתנה מסבב 2</h2><ul>%s</ul></div>'
            '<div class="card" style="flex: 1"><h2 style="font-size: 22px">שלוש שאלות לפיני</h2>%s</div></div>'
            '<div class="card"><h2 style="font-size: 22px">מה אמיתי ומה דוגמה</h2><ul>%s</ul></div>'
            % (''.join([
                li('בלי שלג ובלי שלטים על עמודים.', 'כל מקום הוא סיכה עגולה כמו במפת האוכל: עיגול 26 עם מסגרת לבנה וסמל. רגיל בצבע הדיו (כמו הסיכה של קופת הכרטיסים), עזרה באדום.'),
                li('אותו מסך כמו מפת האוכל.', 'חזרה, מצפן, ״איפה אני״, גיליון עם צ׳יפים, רשימה ושורות של מפת האוכל. כמה מקומות קרובים הם עיגול סגול עם מספר, ומה שמחוץ לבחירה נקודה שקטה.'),
                li('ההר הראשי והתפריט מצולמים מהאפליקציה.', 'SC10 ו-SC1 הם צילומי מסך אמיתיים מבדיקות האנדרואיד (13.12), ורק הצ׳יפ והאריחים החדשים נוספו עליהם.'),
                li('מצלמה שלא משדרת:', 'תמונה אפורה במסגרת מקווקווה ועיגול ריק, כמו ״אין דיווח״ ברשימת הרכבלים. משדרת: הנקודה האדומה של כפתור ההקלטה.'),
                li('נשאר מסבב 2:', 'אריח בתפריט, סינון לפי סוג, עזרה עם 112, מצב מצלמות עם ארבע מצלמות וסימון ״בערך כאן״, כפתור אחד לאתר של MTA.')]),
               q(1, 'מצלמות על ההר: צ׳יפ שפותח מצב (SC10, SC11), או גם ארבע סיכות קבועות על ההר?', 'ההמלצה: הצ׳יפ. ההר נשאר נקי, והמצלמות מחכות בלחיצה אחת.')
               + q(2, 'בתמונה של כל מצלמה: חלק ההר שלנו שליד המצלמה, או רק סמל?', 'ההמלצה: ההר שלנו. ככה רואים איפה היא, ואין בזה תמונה של MTA.')
               + q(3, 'שירותים ושאר המקומות בצבע הדיו, ועזרה באדום (SC7)?', 'ההמלצה: כן. צבע לכל סוג יהפוך את המפה לקישוט, והסמל כבר אומר מה זה.'),
               ''.join([
                li('אמיתי:', 'כל 73 המקומות מ-OpenStreetMap (13.12.2026); צילומי המסך של ההר והתפריט; התמונה המצוירת של ההר (זו שבאפליקציה); שמות ארבע המצלמות של MTA.'),
                li('דוגמה:', 'הנקודה ״אני״ והמרחקים; מצבי ״משדרת״ (היום כל הארבע לא משדרות, ועוד אין קריאה מ-MTA).'),
                li('מיקום המצלמות לא ידוע.', 'כל מצלמה יושבת ליד מקום אמיתי שלנו בתוך עיגול מקווקו, והמילים אומרות רק ״ליד״.')])))
    MB.wide('SC00.dc.html', 'סיכום, המלצות ושאלות (SC00)', body, 1500, 900)


def sc7():
    body = ('<div class="H" dir="rtl" style="width: 1700px; height: 2780px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9; font-family: Heebo, system-ui, sans-serif">'
            '<p style="font-size: 15px; font-weight: 700; color: #6B3FD4">SC7 · מול האפליקציה האמיתית</p>'
            '<h2 style="font-size: 30px; font-weight: 900; margin: 4px 0 6px">משמאל צילום מסך מהאפליקציה (אנדרואיד, 13.12.2026), מימין הלוח החדש</h2>'
            '<p style="font-size: 16px; color: #3C4753; margin-bottom: 18px">שורה 1: מפת האוכל מול SC3 ו-SC2. שורה 2: כרטיס הרכבל מול כרטיס המקום SC5; התפריט האמיתי מול SC1. שורה 3: ההר האמיתי מול SC10; מפת האוכל מול מצב המצלמות SC11. אותו גיליון, אותם צ׳יפים, אותן סיכות עגולות ואותם כפתורים עגולים; מה שחדש נבנה רק מהם.</p>'
            '<img alt="" src="%s" style="width: 1600px; display: block; border-radius: 12px"></div>') % src('compare')
    open(os.path.join(OUT, 'SC7.dc.html'), 'w', encoding='utf8').write(PB_wide_html('מול האפליקציה האמיתית (SC7)', body, 1700, 2780))


def PB_wide_html(title_, body, w, h):
    return ('<!doctype html>\n<html lang="he">\n<head>\n<meta charset="utf-8">\n<title>%s</title>\n<script src="./support.js"></script>\n</head>\n<body>\n<x-dc>\n<helmet>\n%s\n<style>%s</style>\n</helmet>\n%s\n</x-dc>\n'
            '<script type="text/x-dc" data-dc-script data-props=\'{"$preview":{"width":%d,"height":%d}}\'>\nclass Component extends DCLogic {\nrenderVals() {\nreturn {};\n}\n}\n</script>\n</body>\n</html>\n'
            % (title_, MB.FONT, MB.CSS, body, w, h))


BOARDS = [  # (file, title, body fn, fixed mode or None, lang)
    ('SC1', 'התפריט · שני אריחים חדשים, על התפריט האמיתי (SC1)', lambda: menu_screen(), 'night', 'he'),
    ('SC2', 'מקומות שימושיים · נפתח על ״הכל״ (SC2)', lambda: places_all(), None, 'he'),
    ('SC3', 'מקומות שימושיים · שירותים (SC3)', lambda: places_kind('wc'), None, 'he'),
    ('SC4', 'עזרה · 112 ועמדות הצלה, בלילה (SC4)', lambda: places_help(), 'night', 'he'),
    ('SC5', 'כרטיס מקום · כספומט (SC5)', lambda: place_card(byd({'atm'}, ME)[0]), None, 'he'),
    ('SC6', 'Place card · ticket office, night, English (SC6)', lambda: place_card([s for s in SV if s.get('name') == 'Ski Pass Office'][0], L='en'), 'night', 'en'),
    ('SC10', 'ההר במנוחה · הצ׳יפ ״מצלמות חיות״, על המסך האמיתי (SC10)', lambda: cams_rest(), None, 'he'),
    ('SC11', 'מצב מצלמות · בלי קריאה מ-MTA (SC11)', lambda: cams_mode(0, None), None, 'he'),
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
    place = [('SC00.dc.html', 0, 0, 1500, 900, 'סיכום, המלצות ושאלות (SC00)'), ('SC7.dc.html', 2900, 0, 1700, 2780, 'מול האפליקציה האמיתית (SC7)')]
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
    sc7(); sc00(); write_canvas()
    known = set(json.load(open(os.path.join(OUT, 'canvas.json'), encoding='utf8'))['boards'])
    for f in os.listdir(OUT):          # importing mtn_boards writes its own boards as a side effect: not ours, not in this canvas
        if f.endswith('.dc.html') and f not in known: os.remove(os.path.join(OUT, f))
    print('wrote', len(MINE), 'boards to', OUT)


def preview(out):
    """plain pages for a local screenshot: no canvas runtime, pictures from the repo"""
    os.makedirs(out, exist_ok=True)
    A = os.path.join(ROOT, 'design/redesign/assets'); c2 = json.load(open(os.path.join(ROOT, 'design/redesign/canvas2/assets.json')))['map']
    loc = {v: os.path.join(SC2, k + '.jpg') for k, v in IMG.items() if k.startswith('sv')}
    for k in ('real-mtn-day', 'real-mtn-night', 'real-menu-night'): loc[IMG[k]] = os.path.join(REAL, k[5:] + '.jpg')
    loc[IMG['compare']] = os.path.join(REAL, 'compare.jpg')
    for k, v in PB.IMG.items():
        loc[v] = loc[c2.get(v, v)] = os.path.join(A, 'pk-' + k + '.jpg')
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
