#!/usr/bin/env python3
"""Group live location: members see each other on the mountain (design only, nothing is built).
Brief: docs/handoff/2026-12-15-group-location/BRIEF.md, Task 1. Canvas page `grp`, boards GL00 to GL19 in
design/redesign/canvas2/project/. Handoff: design/handoff/2026-12-15-group-location/README.md.

Built only from the shipped app, read in its code and its Android QA screenshots of 15.12.2026 (android-qa redesign3,
run 49521661081; the tester line blurred out; design/redesign/assets/gl/):
  * the group sheet (redesign/LivePeople.kt GroupSheet, Members, PRow, Av, AccButton, the tab picker, SignTrio, PSheet,
    RedConfirm, the member's ModalBottomSheet), checked against real-group-members / real-member-menu;
  * the mountain (assets/sc3/mtn-day, mtn-night: real screenshots), the shelf chip (LiveShelf.Chip, the cameras chip),
    the meetup mode's header bar (real-meet-where), food map name text with halo and NameTag, the lift panel numbers;
  * my dot is LiveWhere's (16, #2F7BFF, white ring 3, halo 7); a member is the person's circle Av (letter on their colour).
People, positions, times and distances are MOCK (the QA seed names). Station places are where real stations are in the
screenshot (Kudebi top, the Bidara top station, New Gudauri), placed by eye on the picture, not computed.

Usage:
  python3 design/redesign/tools/gl_boards.py boards [live-canvas.json]   # writes the boards and the grp page of canvas.json
  python3 design/redesign/tools/gl_boards.py preview <dir>              # plain pages for a local screenshot
"""
import os, sys, json, re, io, contextlib
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
with contextlib.redirect_stdout(io.StringIO()):
    import sc3_boards as S          # brings the app's parts (CSS3: sheet, chips, pins, rows, numbers, buttons)
MB, PB, ic, ROOT = S.MB, S.PB, S.ic, S.ROOT
OUT = MB.OUT
PAGE, PAGE_NAME = 'grp', 'מיקום חי בקבוצה (15.12)'
A = os.path.join(ROOT, 'design/redesign/assets')
IMG = {'mtn-d': '8291f0c93e6724c30699ccd389ba7cb2', 'mtn-n': '36e41a202b0dd38fd4311b497503e110',
       'menu-n': '6445d912e89330ee256b2f8717695977',
       'grp-d': '85024189fc2f77dfb32717a5591c2e60', 'grp-n': '37bc6bffa642a251dc357c6e4aba883f',
       'meet': '4288bb9cff5cf6e5e2f06ba3a39833c1', 'mmenu': 'ab6e5c4c70fb4710276219e7e2db1979',
       'meetups': 'd24224a28779ff3010820cf079abf40b', 'compare': '2f9e7eb8e183046989fc6f520e715e0d'}
LOCAL = {'mtn-d': 'sc3/mtn-day.jpg', 'mtn-n': 'sc3/mtn-night.jpg', 'menu-n': 'sc3/menu-night.jpg',
         'grp-d': 'gl/real-group-members.jpg', 'grp-n': 'gl/real-group-night.jpg', 'meet': 'gl/real-meet-where.jpg',
         'mmenu': 'gl/real-member-menu.jpg', 'meetups': 'gl/real-group-meetups.jpg', 'compare': 'gl/compare.jpg'}
B = lambda k: '/_blob/%s' % IMG[k]

# ------------------------------------------------------------------ the app's icons (ui/Icons.kt, 24 box, stroke)
def circ(cx, cy, r): return 'M%s %s a%s %s 0 1 0 %s 0 a%s %s 0 1 0 %s 0' % (cx - r, cy, r, r, 2 * r, r, r, -2 * r)
I = {
    'people': '<path d="%s"/><path d="M3 20c0-3.600 2.700-6 6-6s6 2.400 6 6"/><path d="%s"/><path d="M16 14.200c3 .2 5 2.400 5 5.800"/>' % (circ(9, 8.5, 3.2), circ(17, 9.5, 2.5)),
    'pin': '<path d="M12 21s-6.500-6.400-6.500-11.200a6.500 6.500 0 0 1 13 0C18.500 14.600 12 21 12 21z"/><path d="%s"/>' % circ(12, 9.8, 2.4),
    'clock': '<path d="%s"/><path d="M12 7v5l3.500 2"/>' % circ(12, 12, 9),
    'x': '<path d="M6 6l12 12M18 6L6 18"/>',
    'chev': '<path d="M9 6l6 6-6 6"/>',
    'back': '<path d="M19 12H5"/><path d="M11 6l-6 6 6 6"/>',
    'shield': '<path d="M12 3l8 3v6c0 4.500-3.400 8-8 9-4.600-1-8-4.500-8-9V6z"/><path d="M8.500 12l2.500 2.500 4.500-5"/>',
    'plus': '<path d="M12 5v14M5 12h14"/>',
    'nosig': '<path d="M2 8.500a15 15 0 0 1 20 0M5 12a10 10 0 0 1 14 0M8.500 15.500a5 5 0 0 1 7 0"/><path d="M3 3l18 18"/>',
    'warn': '<path d="M12 3.500 22 20H2z"/><path d="M12 10v4.500M12 17v.5"/>',
    'loc': '<path d="m3 11 18-8-8 18-2-8z"/>',
    'frame': '<path d="M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5"/>',
    'flag': '<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>',
    'out': '<path d="M10 4H4v16h6"/><path d="M14 12h7M17.500 8.500 21 12l-3.500 3.500"/>',
    'report': '<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>',
    'block': '<path d="%s"/><path d="M5.600 5.600l12.800 12.800"/>' % circ(12, 12, 9),
    'phone': '<path d="M7 2.500h10v19H7z"/><path d="M11 18.500h2"/>',
    'pause': '<path d="M9 6v12M15 6v12"/>',
    'play': '<path d="M8 5.500v13l10-6.500z"/>',
}
MORE = '<svg width="22" height="22" viewBox="0 0 24 24" aria-hidden="true" fill="currentColor"><circle cx="12" cy="5" r="1.600"/><circle cx="12" cy="12" r="1.600"/><circle cx="12" cy="19" r="1.600"/></svg>'
def g(k, s=20, w=2): return ic(I[k], s, w)
def mir(svg, he=True): return '<span style="display: flex; %s">%s</span>' % ('transform: scaleX(-1)' if he else '', svg)

# ------------------------------------------------------------------ mock people (the QA seed names; MOCK)
# colours: PeopleRules.COLORS; letters: PeopleRules.initial
COL = ['#7A5AE0', '#1F7A7A', '#B34A33', '#3B6FB8', '#8A6420', '#5C7A3A', '#6A5A8C']
PEO = {  # key: (he, en, letter, colour, day xy, night xy)
    'noa': ('נועה כהן', 'Noa Cohen', 'נ', COL[0], (321, 262), (335, 238)),
    'itai': ('איתי לוי', 'Itai Levi', 'א', COL[5], (183, 196), (166, 176)),
    'dana': ('דנה מזרחי', 'Dana Mizrahi', 'ד', COL[6], (137, 590), (130, 628)),
    'omer': ('עומר פרץ', 'Omer Peretz', 'ע', COL[3], (282, 314), (292, 298)),
    'tamar': ('תמר אברהם', 'Tamar Avraham', 'ת', COL[1], (240, 342), (240, 326)),
    'yoav': ('יואב שחר', 'Yoav Shahar', 'י', COL[6], None, None),
}
ME_D, ME_N = (163, 332), (163, 314)
def nm(k, L='he'): return PEO[k][0] if L == 'he' else PEO[k][1]
def letter(k, L='he'): return PEO[k][2] if L == 'he' else PEO[k][1][0]

CSS = """
/* Av: the person's circle, the first letter on their colour, white, bold, 42 percent of the size */
.H .zav{display:inline-flex;align-items:center;justify-content:center;border-radius:50%;color:#fff;font-weight:700;flex:none;box-sizing:border-box}
/* a member on the mountain: Av 30 with the food pin's 2 dp white border; chosen 40 with the 3 dp accent ring */
.H .zmb{position:absolute;transform:translate(-50%,-50%);width:30px;height:30px;font-size:13px;border:2px solid #fff;box-shadow:0 1px 4px rgba(8,18,36,.35);z-index:2}
.H .zmb.zon{width:40px;height:40px;font-size:17px;box-shadow:0 0 0 3px var(--acc),0 4px 10px rgba(8,18,36,.3);z-index:3}
.H .zmb.zst{opacity:.5;border-style:dashed}
.H .zmn{position:absolute;transform:translate(-50%,0);font-size:12.5px;font-weight:700;color:var(--ink);white-space:nowrap;text-shadow:0 0 3px var(--halo),0 0 3px var(--halo),0 0 6px var(--halo);z-index:2}
.H .zmn.zst{color:var(--ink2);font-weight:500}
.H .zme2{position:absolute;width:16px;height:16px;border-radius:50%;transform:translate(-50%,-50%);background:#2F7BFF;border:3px solid #fff;box-shadow:0 0 0 7px rgba(47,123,255,.25);box-sizing:content-box;z-index:2}
/* a stack of members that touch: the front circle and a count circle behind it */
.H .zstk{position:absolute;transform:translate(-50%,-50%);display:flex;align-items:center;z-index:2}
.H .zstk .zav{width:30px;height:30px;font-size:13px;border:2px solid #fff;box-shadow:0 1px 4px rgba(8,18,36,.35)}
.H .zstk .zav+.zav{margin-inline-start:-10px}
.H .zstk .zcnt{background:var(--surf);color:var(--ink);font-size:12.5px;border:2px solid #fff}
/* the shelf chip on the mountain (LiveShelf.Chip, as the cameras chip), with avatars or a stop end */
.H .zgch{position:absolute;height:36px;border-radius:18px;background:var(--surf);border:1px solid var(--line);box-shadow:0 3px 9px rgba(8,18,36,.2);display:flex;align-items:center;gap:7px;padding:0 13px 0 6px;font-size:13px;font-weight:500;color:var(--ink);box-sizing:border-box;white-space:nowrap}
.H [dir=rtl] .zgch{padding:0 6px 0 13px}
.H .zgch .zfa{display:flex}.H .zgch .zfa .zav{width:24px;height:24px;font-size:10.5px;border:2px solid var(--surf)}.H .zgch .zfa .zav+.zav{margin-inline-start:-8px}
.H .zgch.zon{background:var(--ink);color:var(--bg);border-color:transparent;font-weight:700;padding:0 0 0 12px}
.H [dir=rtl] .zgch.zon{padding:0 12px 0 0}
.H .zgch .zlvd{width:9px;height:9px;border-radius:50%;background:#2F7BFF;box-shadow:0 0 0 2.5px rgba(47,123,255,.35)}
.H .zgch .zsep{width:1px;height:20px;background:currentColor;opacity:.3}
.H .zgch .zsx{width:40px;height:36px;display:flex;align-items:center;justify-content:center;color:inherit}
.H .zgch.zoff{background:var(--surf);color:var(--ink2);border:1px dashed var(--ink2)}
.H .zgch.zoff .zlvd{background:none;border:1.5px solid var(--ink2);box-shadow:none;width:7px;height:7px}
/* the meetup mode's head bar (real-meet-where): a white pill, the sign at the start, X at the end */
.H .zhb{position:absolute;top:14px;left:12px;right:12px;height:56px;border-radius:28px;background:var(--surf);border:1px solid var(--line);box-shadow:0 3px 12px rgba(8,18,36,.18);display:flex;align-items:center;gap:10px;padding:0 6px 0 18px;box-sizing:border-box;font-size:15px;font-weight:500;color:var(--ink);z-index:6}
.H [dir=rtl] .zhb{padding:0 18px 0 6px}
.H .zhb .zht{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .zhb .zht b{font-weight:700}
/* the group sheet (GroupSheet): head, the tab picker, PRow rows, PBox */
.H .zgh{display:flex;align-items:center;gap:10px;margin-top:6px;flex:none}
.H .zgh .zc{flex:1;min-width:0;display:flex;flex-direction:column}
.H .zgh .zc b{font-size:21px;font-weight:700;line-height:1.3}
.H .zgh .zc span{font-size:12.5px;color:var(--ink2)}
.H .zinv{height:44px;border-radius:22px;border:1px solid var(--line);display:flex;align-items:center;gap:4px;padding:0 14px;color:var(--acc);font-size:14px;font-weight:700;flex:none}
.H .ztabs{display:flex;border-radius:22px;background:var(--line);margin-top:12px;flex:none}
.H .ztabs button{flex:1;height:44px;border-radius:22px;font-size:13px;font-weight:700;color:var(--ink)}
.H .ztabs button.zon{background:var(--acc);color:var(--onacc)}
.H .zpr2{display:flex;align-items:center;gap:12px;min-height:62px;border-bottom:1px solid var(--line);flex:none;text-align:start;width:100%}
.H .zpr2:last-child{border-bottom:0}
.H .zpr2 .zav{width:36px;height:36px;font-size:15px}
.H .zpr2 .zc{flex:1;min-width:0;display:flex;flex-direction:column}
.H .zpr2 .zc b{font-size:15.5px;font-weight:500;line-height:1.3;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .zpr2 .zc span{font-size:12.5px;color:var(--ink2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.H .zpr2 .ze{font-size:13.5px;color:var(--ink2);white-space:nowrap;flex:none}
.H .zpr2.zst .zav{opacity:.5}
.H .zrole{height:20px;border:1px solid var(--line);border-radius:9px;padding:0 7px;font-size:11px;font-weight:700;color:var(--ink2);display:flex;align-items:center;flex:none}
.H .zlocb{width:26px;height:26px;border-radius:50%;background:var(--tint);color:var(--acc);display:flex;align-items:center;justify-content:center;flex:none}
.H .zbox{border:1px solid var(--line);border-radius:22px;padding:12px 16px;display:flex;flex-direction:column;gap:10px;flex:none;margin-top:12px}
.H .zbox .zbt{font-size:12.5px;font-weight:700;color:var(--ink2)}
.H .zfaces{display:flex;flex:none}.H .zfaces .zav{width:32px;height:32px;font-size:14px;border:2px solid var(--surf)}.H .zfaces .zav+.zav{margin-inline-start:-9px}
.H .zacc{height:52px;border-radius:26px;background:var(--acc);color:var(--onacc);font-size:16px;font-weight:700;display:flex;align-items:center;justify-content:center;gap:8px;flex:none;width:100%}
.H .zacc.zsm{height:46px;border-radius:23px;font-size:15px}
.H .zsec{height:46px;border-radius:23px;border:1px solid var(--line);color:var(--ink);font-size:15px;font-weight:700;display:flex;align-items:center;justify-content:center;gap:6px;flex:none}
.H .zlink{min-height:44px;color:var(--acc);font-size:14.5px;font-weight:700;display:flex;align-items:center;justify-content:center;flex:none}
.H .zsmall{font-size:12.5px;color:var(--ink2);flex:none;line-height:1.45}
/* SignTrio: three signs, each in a 44 circle, the word under it; not buttons */
.H .ztrio{display:flex;justify-content:space-around;margin-top:14px;flex:none}
.H .ztrio div{display:flex;flex-direction:column;align-items:center;gap:6px;width:104px;text-align:center}
.H .ztrio i{width:44px;height:44px;border-radius:50%;background:var(--line);display:flex;align-items:center;justify-content:center;color:var(--ink);font-style:normal}
.H .ztrio span{font-size:13px;font-weight:500;line-height:1.3}
/* a switch row (SwitchRow) and the Material switch */
.H .zsw{display:flex;align-items:center;gap:12px;min-height:58px;border-bottom:1px solid var(--line);flex:none}
.H .zsw:last-child{border-bottom:0}
.H .zsw .zc{flex:1;min-width:0;display:flex;flex-direction:column}.H .zsw .zc b{font-size:15.5px;font-weight:500}.H .zsw .zc span{font-size:12.5px;color:var(--ink2)}
.H .zsw .zt{width:52px;height:32px;border-radius:16px;background:var(--line);position:relative;flex:none}
.H .zsw .zt::after{content:'';position:absolute;top:4px;inset-inline-start:4px;width:24px;height:24px;border-radius:50%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.3)}
.H .zsw .zt.zon{background:var(--acc)}.H .zsw .zt.zon::after{inset-inline-start:24px}
/* the dim of a PSheet */
.H .zdim{position:absolute;inset:0;background:rgba(6,11,22,.38)}
/* a status line (StatusLine): the sign and the words, in the sheet */
.H .zstl{display:flex;align-items:center;gap:10px;min-height:44px;border-radius:14px;background:var(--line);padding:6px 12px;font-size:14px;font-weight:500;flex:none;margin-top:10px}
.H .zstl.zbad{background:rgba(229,53,43,.12);color:var(--red)}
.H .zstl .zc{flex:1}
/* the transient line on the mountain (under the pill), as the top pill's own line */
.H .ztoast{position:absolute;top:86px;left:12px;right:12px;min-height:48px;border-radius:24px;background:var(--ink);color:var(--bg);display:flex;align-items:center;gap:10px;padding:0 8px 0 16px;font-size:14.5px;font-weight:500;box-sizing:border-box;z-index:6}
.H [dir=rtl] .ztoast{padding:0 16px 0 8px}
.H .ztoast .zc{flex:1}.H .ztoast button{height:36px;padding:0 14px;border-radius:18px;background:var(--bg);color:var(--ink);font-size:13.5px;font-weight:700}
/* the Material bottom sheet of the member's actions (real-member-menu) */
.H .zbs{position:absolute;left:0;right:0;bottom:0;background:var(--surf);border-radius:28px 28px 0 0;padding:10px 16px 22px;box-sizing:border-box;display:flex;flex-direction:column;box-shadow:0 -4px 16px rgba(8,18,36,.16)}
.H .zbs .zgb2{width:32px;height:4px;border-radius:2px;background:var(--ink2);opacity:.6;align-self:center;margin:6px 0 18px}
.H .zbs .zbt2{font-size:17px;font-weight:700;margin-bottom:8px}
.H .zbr{display:flex;align-items:center;gap:12px;min-height:54px;border-bottom:1px solid var(--line);font-size:15.5px;font-weight:500;text-align:start;width:100%}
.H .zbr .zc{flex:1;display:flex;flex-direction:column}.H .zbr .zc span{font-size:12.5px;color:var(--ink2);font-weight:400}
.H .zbr.zred{color:var(--red);font-weight:700;border-bottom:0}
.H .zrc{display:flex;align-items:center;justify-content:center;min-height:54px;border-radius:27px;background:var(--red);color:#fff;font-size:15.5px;font-weight:700;margin:6px 0;flex:none}
.H .zrad{width:22px;height:22px;border-radius:50%;border:2px solid var(--ink2);box-sizing:border-box;flex:none;display:flex;align-items:center;justify-content:center}
.H .zrad.zon{border-color:var(--acc)}.H .zrad.zon::after{content:'';width:11px;height:11px;border-radius:50%;background:var(--acc)}
/* the edge chip (decision 109, tools/maplabels chip rule): a person off the free map area */
.H .zedge{position:absolute;height:36px;border-radius:18px;background:var(--surf);border:1px solid var(--line);box-shadow:0 3px 9px rgba(8,18,36,.2);display:flex;align-items:center;gap:6px;padding:0 10px 0 4px;font-size:13px;font-weight:700;box-sizing:border-box;white-space:nowrap;z-index:4}
.H [dir=rtl] .zedge{padding:0 4px 0 10px}
.H .zedge .zav{width:26px;height:26px;font-size:11px}
/* large text (font scale 1.5): text grows, the trio becomes a column (SignTrio's rule) */
.H .zax .ztt{font-size:30px}.H .zax .zsmall{font-size:18.5px}.H .zax .ztabs button{font-size:19px;height:56px}
.H .zax .ztrio{flex-direction:column;gap:8px;align-items:stretch}.H .zax .ztrio div{flex-direction:row;width:auto;gap:12px;text-align:start}.H .zax .ztrio span{font-size:19.5px}
.H .zax .zacc{font-size:23px;height:64px;border-radius:32px}.H .zax .zlink{font-size:21px}
"""
MB.CSS = MB.CSS + CSS


def av(k, size=None, cls='', L='he'):
    st = ('width: %dpx; height: %dpx; font-size: %.0fpx; ' % (size, size, size * .42)) if size else ''
    return '<span class="zav %s" style="%sbackground: %s" aria-hidden="true">%s</span>' % (cls, st, PEO[k][3], letter(k, L))


def two(day, night):
    """a mark at its day place and its night place (the two real screenshots are framed differently)"""
    return '<span class="d">%s</span><span class="n">%s</span>' % (day, night)


def member(k, on=False, stale=False, name=True, L='he', below=True):
    o = []
    for xy in (PEO[k][4], PEO[k][5]):
        x, y = xy
        s = ('<span class="zav zmb %s %s" style="left: %dpx; top: %dpx; background: %s" role="img" aria-label="%s">%s</span>'
             % ('zon' if on else '', 'zst' if stale else '', x, y, PEO[k][3], nm(k, L), letter(k, L)))
        if on: s += S.nametag(x, y, nm(k, L)).replace('top: ', 'top: ', 1)
        elif name: s += '<span class="zmn %s" style="left: %dpx; top: %dpx">%s</span>' % ('zst' if stale else '', x, y + (19 if below else -36), nm(k, L).split()[0])
        o.append(s)
    return two(*o)


def me_dot():
    return two('<span class="zme2" style="left: %dpx; top: %dpx" role="img" aria-label="אני"></span>' % ME_D,
               '<span class="zme2" style="left: %dpx; top: %dpx" role="img" aria-label="אני"></span>' % ME_N)


def mtn(dy=0):
    st = 'position: absolute; left: 0; top: %dpx; width: 390px; height: 844px' % -dy
    return '<img class="d" alt="" src="%s" style="%s"><img class="n" alt="" src="%s" style="%s">' % (B('mtn-d'), st, B('mtn-n'), st)


def sheet(h, body, cls=''):
    return '<div class="zsh %s" style="height: %dpx"><span class="zgb"></span>%s</div>' % (cls, h, body)


def chip_group(L='he', faces=('noa', 'itai'), top=78, start=12):
    he = L == 'he'
    f = ''.join(av(k, L=L) for k in faces)
    return ('<button class="zgch" style="top: %dpx; inset-inline-start: %dpx" aria-label="%s"><span class="zfa">%s</span>%s</button>'
            % (top, start, ('הקבוצה, %d משתפים מיקום' % len(faces)) if he else ('Group, %d sharing their location' % len(faces)), f,
               ('הקבוצה · %d' % len(faces)) if he else ('Group · %d' % len(faces))))


def chip_sharing(L='he', top=78, state=None, text=None):
    """the pill, always on the mountain while the app sends (M-15): the chosen shelf chip (ink), my blue dot, the group,
    and a pause end; paused, no permission, no signal and outside the area are the outlined chip"""
    he = L == 'he'; T = lambda h, e: h if he else e
    lab = {None: T('משותף עם גודאורי 2027', 'Shared with Gudauri 2027'), 'paused': T('השיתוף עצור', 'Sharing paused'),
           'offline': T('משותף · אין קליטה', 'Shared · no signal'), 'outside': T('מחוץ לגודאורי · לא נשלח', 'Outside Gudauri · not sent'),
           'perm': T('אין הרשאת מיקום', 'No location permission'), 'two': T('משותף עם 2 קבוצות', 'Shared with 2 groups')}
    t = text or lab.get(state, lab[None])
    on = state in (None, 'two', 'joined')
    end = {'paused': ('<b style="color: var(--acc); padding: 0 12px">%s</b>' % T('המשך', 'Resume'), T('המשך שיתוף המיקום', 'Resume sharing location')),
           'perm': ('<b style="color: var(--acc); padding: 0 12px">%s</b>' % T('הגדרות', 'Settings'), T('פתיחת ההגדרות', 'Open settings'))}.get(
        state, (g('pause', 16, 2.4), T('עצירת שיתוף המיקום', 'Pause sharing location')))
    w = '' if on or state in ('paused', 'perm') else ''
    return ('<span class="zgch %s" style="top: %dpx; inset-inline-start: 12px; padding: 0"><button style="display: flex; align-items: center; gap: 7px; height: 36px; padding-inline-start: 12px; padding-inline-end: 4px" aria-label="%s"><i class="zlvd"></i>%s</button>'
            '<i class="zsep"></i><button class="zsx" style="width: auto; min-width: 40px" aria-label="%s">%s</button></span>'
            % ('zon' if on else 'zoff', top, t + T('. פתיחת הקבוצה על ההר', '. Open the group on the mountain'), t, end[1], end[0]))


def headbar(text, L='he', icon='people'):
    he = L == 'he'
    return ('<div class="zhb"><span style="color: var(--acc); display: flex">%s</span><span class="zht">%s</span><button class="zx4" aria-label="%s">%s</button></div>'
            % (g(icon, 20), text, 'סגירה' if he else 'Close', g('x', 20, 2.2)))


def prow_person(k, line, end='', L='he', stale=False, me=False):
    return ('<button class="zpr2 %s">%s<span class="zc"><b>%s%s</b><span>%s</span></span><span class="ze">%s</span></button>'
            % ('zst' if stale else '', av(k, L=L), nm(k, L), (' (אני)' if L == 'he' else ' (me)') if me else '', line, end))


def prow_me(line, L='he'):
    return ('<div class="zpr2"><span class="zav" style="width: 36px; height: 36px; background: #2F7BFF; font-size: 15px">%s</span><span class="zc"><b>%s</b><span>%s</span></span></div>'
            % ('ש' if L == 'he' else 'S', 'שגיא (אני)' if L == 'he' else 'Sagi (me)', line))


# ================================================================== boards
def gl1(L='he'):
    """the group sheet of a member who said "not now": one box at the top, who is on the mountain, and the way in"""
    top = '<div style="position: absolute; left: 0; top: 0; width: 390px; height: 844px"><img class="d" alt="" src="%s" style="width: 390px"><img class="n" alt="" src="%s" style="width: 390px"></div>' % (B('grp-d'), B('grp-n'))
    head = ('<div class="zgh"><span class="zc"><b>גודאורי 2027</b><span>6 חברים · 10 ינו׳ עד 15 ינו׳</span></span><button class="zinv">%s הזמנה</button></div>' % g('plus', 18))
    box = ('<div class="zbox"><div style="display: flex; align-items: center; gap: 12px"><span class="zfaces">%s%s%s</span>'
           '<span style="flex: 1; display: flex; flex-direction: column"><b style="font-size: 15.5px; font-weight: 700">3 על ההר עכשיו</b><span class="zsmall">נועה, איתי ודנה</span></span></div>'
           '<button class="zacc zsm">להצטרף למפה</button></div>' % (av('noa'), av('itai'), av('dana')))
    tabs = '<div class="ztabs"><button>מפגשים</button><button>טיסות</button><button>שיאים</button><button class="zon">חברים</button></div>'
    rows = (prow_person('noa', 'GD 101 · הלוך 10 ינו׳', '<span class="zrole">מנהל</span>')
            + prow_person('itai', 'GD 101 · הלוך 10 ינו׳', '') + prow_person('dana', 'GD 101 · הלוך 10 ינו׳', '<span class="zrole">מנהל</span>')
            + prow_person('omer', 'GD 101 · הלוך 10 ינו׳', ''))
    return top + '<div class="zsh" style="height: 643px; top: 201px"><span class="zgb"></span>%s%s%s<div style="margin-top: 6px">%s</div></div>' % (head, box, tabs, rows)


def gl2():
    """the real night menu; only the group tile's line changes: who is on the mountain now (the meetup pill stays)"""
    line = ('<span style="position: absolute; left: 24px; width: 156px; top: 391px; height: 24px; background: #202737; display: flex; align-items: center; '
            'justify-content: flex-start; gap: 6px; font-size: 12.5px; color: #A9B9CC; white-space: nowrap" dir="rtl">'
            '<i style="width: 8px; height: 8px; border-radius: 50%; background: #2F7BFF; flex: none"></i>3 על ההר עכשיו</span>')
    return '<img class="zrb" alt="" src="%s">' % B('menu-n') + line


def gl3(L='he'):
    """paused: one tap on the pill's end; nothing is sent, and the others leave my map too (reciprocity)"""
    return mtn() + me_dot() + chip_sharing(L, state='paused') + S.cam_chip(False, False, L).replace('top: 78px', 'top: 122px')


def consent(L='he', ax=False, group='גודאורי 2027', until='16 בינו׳'):
    """the one card, once per group, right after joining or creating it (M-15 section 2): who, what, when, until when,
    where to pause; an explicit yes, and "not now" keeps the person in the group"""
    he = L == 'he'
    T = lambda h, e: h if he else e
    pv = ('<div style="position: relative; height: 96px; border-radius: 18px; overflow: hidden; margin-top: 12px; flex: none; border: 1px solid var(--line)">'
          '<img class="d" alt="" src="%s" style="position: absolute; width: 780px; left: -230px; top: -470px"><img class="n" alt="" src="%s" style="position: absolute; width: 780px; left: -220px; top: -420px">'
          '<span class="zav zmb" style="left: 50%%; top: 44px; background: #2F7BFF">%s</span><span class="zmn" style="left: 50%%; top: 62px">%s</span></div>'
          % (B('mtn-d'), B('mtn-n'), T('ש', 'S'), T('שגיא', 'Sagi')))
    trio = ('<div class="ztrio"><div><i>%s</i><span>%s</span></div><div><i>%s</i><span>%s</span></div><div><i>%s</i><span>%s</span></div></div>'
            % (g('people', 20), T('רק חברי הקבוצה', 'Group members only'), g('pin', 20), T('השם שלך ונקודה', 'Your name and a dot'),
               g('phone', 20), T('רק כשהאפליקציה פתוחה בגודאורי', 'Only while the app is open in Gudauri')))
    small = '<p class="zsmall" style="margin-top: 14px; text-align: center">%s</p>' % T('עד %s · עצירה בלחיצה במפה' % until, 'Until 16 Jan · pause with one tap on the map')
    btn = ('<button class="zacc" style="margin-top: 14px">%s</button><button class="zlink">%s</button>'
           % (T('להצטרף למפה', 'Join the map'), T('לא עכשיו', 'Not now')))
    sub = '<span class="zsmall" style="margin-top: 2px">%s</span>' % group
    return '<span class="ztt">%s</span>%s%s%s%s%s' % (T('הקבוצה על ההר', 'The group on the mountain'), sub, pv if not ax else '', trio, small, btn)


def gl4(L='he', group='גודאורי 2027', until='16 בינו׳'):
    return mtn() + '<div class="zdim"></div>' + sheet(470, consent(L, group=group, until=until))


def gl5(L='he'):
    """on the mountain, by itself: the pill, and every member who joined the map, by name"""
    return (mtn() + member('noa', L=L) + member('itai', L=L) + member('omer', stale=True, L=L) + member('dana', L=L) + me_dot()
            + chip_sharing(L) + S.cam_chip(False, False, L).replace('top: 78px', 'top: 122px'))


def gl6(L='he'):
    """a new member who said yes on their own card: a dot with a name like everyone, and a one-time line on the pill with the
    pause beside it; a notice, not a question (M-15 section 1)"""
    return (mtn() + member('noa', L=L) + member('itai', L=L) + member('dana', L=L) + member('tamar', L=L) + me_dot()
            + chip_sharing(L, state='joined', text='בקבוצה עכשיו גם תמר אברהם') + S.cam_chip(False, False, L).replace('top: 78px', 'top: 122px'))


def people_sheet(L='he', night=False, groups=False):
    he = L == 'he'; T = lambda h, e: h if he else e
    gc = ''
    if groups:
        gc = ('<div class="zcr" role="tablist"><button class="zfc zon" aria-pressed="true">גודאורי 2027 · 3</button>'
              '<button class="zfc" aria-pressed="false">%s · 1</button></div>' % T('סקי עם המשפחה', 'Family ski'))
    rows = (prow_person('noa', T('ליד <bdi>Kudebi</bdi> · עכשיו', 'Near Kudebi · now'), T('1.6 ק״מ', '1.6 km'), L)
            + prow_person('itai', T('ליד <bdi>Bidara</bdi> · לפני 20 שנ׳', 'Near Bidara · 20 s ago'), T('1.1 ק״מ', '1.1 km'), L)
            + prow_person('dana', T('ב-<bdi>New Gudauri</bdi> · עכשיו', 'In New Gudauri · now'), T('2.4 ק״מ', '2.4 km'), L)
            + prow_person('omer', T('המיקום לא התעדכן · לפני 4 דק׳', 'Location not updated · 4 min ago'), '', L, stale=True))
    quiet = '<p class="zsmall" style="margin-top: 10px">%s</p>' % T('עוד 2 בקבוצה לא על המפה', '2 more in the group are not on the map')
    return '<span class="ztt">%s</span>%s<div style="margin-top: 4px">%s</div>%s' % (T('הקבוצה על ההר', 'The group on the mountain'), gc, rows, quiet)


def edge_chip(k, x, y, L='he'):
    he = L == 'he'
    return ('<button class="zedge" style="left: %dpx; top: %dpx" aria-label="%s">%s%s<span style="display: flex">%s</span></button>'
            % (x, y, ('%s, מחוץ למסך, למטה' % nm(k, L)) if he else ('%s, off screen, below' % nm(k, L)), av(k, L=L), nm(k, L).split()[0],
               ic('<path d="M12 5v14M6 13l6 6 6-6"/>', 16, 2.2)))


def gl7(L='he', night=False, groups=False):
    """the group on the mountain: the meetup mode's head bar, everyone who shares by name, a list sheet; a member under the
    sheet gets the edge chip"""
    he = L == 'he'; H = 432
    o = mtn() + member('noa', L=L) + member('itai', L=L) + member('omer', stale=True, L=L) + me_dot()
    o += headbar(('<b>%s</b> · %s' % ('גודאורי 2027', '4 על ההר')) if he else ('<b>Gudauri 2027</b> · 4 on the mountain'), L)
    o += edge_chip('dana', 24 if not he else 266, 844 - H - (40 if groups else 0) - 48, L)
    return o + sheet(H + (40 if groups else 0), people_sheet(L, night, groups))


def gl8(L='he'):
    """a member chosen: their circle grows with the accent ring and the name tag; the person card"""
    he = L == 'he'; T = lambda h, e: h if he else e; H = 372
    o = mtn() + member('noa', on=True, L=L) + member('itai', L=L) + member('omer', stale=True, L=L) + me_dot()
    o += headbar(('<b>%s</b> · %s' % ('גודאורי 2027', '4 על ההר')) if he else ('<b>Gudauri 2027</b> · 4 on the mountain'), L)
    head = ('<div class="zph">%s<span class="zc"><b>%s</b><span>%s</span></span><button class="zx4" aria-label="%s">%s</button><button class="zx4" aria-label="%s">%s</button></div>'
            % (av('noa', 44, L=L), nm('noa', L), T('ליד התחנה העליונה של <bdi>Kudebi</bdi>', 'Near the top station of Kudebi'),
               T('פעולות על נועה כהן', 'Actions on Noa Cohen'), MORE, T('סגירה', 'Close'), g('x', 20, 2.2)))
    nums = ('<div class="zst"><div><b>1.6</b><span>%s</span></div><div><b style="font-size: 20px; line-height: 33px">%s</b><span>%s</span></div></div>'
            % (T('ק״מ ממך', 'km from you'), T('עכשיו', 'now'), T('עודכן', 'updated')))
    bt = ('<div class="zb2" style="margin-top: 18px"><button class="za">%s %s</button><button class="zo">%s %s</button></div>'
          % (g('frame', 18), T('שנינו על המפה', 'Both of us'), g('flag', 18), T('מפגש כאן', 'Meet here')))
    return o + sheet(H, head + nums + bt)


def gl11():
    """the rules where marks meet (wide): crops of the real mountain, drawn at 2x"""
    cell = lambda title, sub, inner, dx, dy: (
        '<div style="display: flex; flex-direction: column; gap: 10px; width: 400px">'
        '<div style="position: relative; width: 400px; height: 300px; border-radius: 18px; overflow: hidden; border: 1px solid rgba(14,34,51,.14)">'
        '<div style="position: absolute; left: 0; top: 0; width: 390px; height: 844px; transform: translate(%dpx, %dpx) scale(2); transform-origin: 0 0">%s%s</div></div>'
        '<b style="font-size: 17px">%s</b><span style="font-size: 14px; line-height: 1.5; color: #3C4753">%s</span></div>' % (max(dx, -380), dy, mtn(), inner, title, sub))
    noa = PEO['noa'][4]
    stack = ('<span class="zstk" style="left: %dpx; top: %dpx">%s<span class="zav zcnt">+1</span></span><span class="zmn" style="left: %dpx; top: %dpx">נועה ועוד 1</span>'
             % (noa[0], noa[1], av('noa'), noa[0] + 6, noa[1] + 19))
    flag = ('<span class="znt" style="left: 321px; top: 214px">Kudebi</span>' + '<span class="zav zmb" style="left: 321px; top: 262px; background: %s">נ</span>' % COL[0])
    medot = ('<span class="zme2" style="left: 176px; top: 318px"></span><span class="zav zmb" style="left: 196px; top: 312px; background: %s">א</span><span class="zmn" style="left: 196px; top: 331px">איתי</span>' % COL[5])
    stale = ('<span class="zav zmb zst" style="left: 282px; top: 314px; background: %s">ע</span><span class="zmn zst" style="left: 282px; top: 333px">עומר</span>' % COL[3])
    hide = ('<span class="zav zmb" style="left: 228px; top: 300px; background: %s">נ</span><span class="zav zmb" style="left: 282px; top: 314px; background: %s">ע</span><span class="zmn" style="left: 228px; top: 319px">נועה</span>' % (COL[0], COL[3]))
    cells = (cell('שניים נוגעים: עיגול מחסנית', 'שלושה או יותר בתוך 30 פיקסל, או שניים שהעיגולים שלהם נוגעים: העיגול של הקרוב לאמצע מקדימה, ומאחוריו עיגול ספירה. לחיצה מקרבת אליהם. אותו כלל של מפת האוכל (food-clusters).', stack, -442, -374)
             + cell('דגל של רכבל נבחר מנצח', 'כשרכבל נבחר, הדגל שלו מעל הכל. העיגול של החבר נשאר, השם שלו יורד. כלל הדגל (map-flags) לא משתנה.', flag, -440, -330)
             + cell('אני ליד חבר', 'הנקודה הכחולה שלי תמיד מעל. עיגול של חבר שנוגע בה זז 20 פיקסל הצידה, לא מסתיר אותי.', medot, -152, -486)
             + cell('לא התעדכן דקה', 'חצי שקוף, מסגרת מקווקווה, השם באפור. אחרי 10 דקות בלי עדכון יורד מהמפה ונשאר רק בשורה ברשימה.', stale, -364, -478)
             + cell('שמות שמתנגשים', 'שם מתחת לעיגול רק כשהוא לא נוגע בשם אחר או בתווית של פסגה; הקרוב לאמצע ראשון. השאר בלי שם, והשם בלחיצה.', hide, -310, -464))
    body = ('<div class="H HW" dir="rtl" style="width: 2300px; height: 760px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL11 · איפה סימנים נפגשים</p><h2 style="margin: 6px 0 24px">חבר על ההר הוא העיגול של האדם, כמו ברשימת החברים, עם המסגרת הלבנה של סיכות המפה</h2>'
            '<div style="display: flex; gap: 36px">%s</div></div>' % cells)
    return body


def gl12(L='he'):
    """the group sheet when I am on the map: the box says it, with "open on the mountain" and pause; the members who are
    on the map carry a small badge and a place line; the others keep their flight line (one calm list)"""
    top = '<div style="position: absolute; left: 0; top: 0; width: 390px; height: 844px"><img class="d" alt="" src="%s" style="width: 390px"><img class="n" alt="" src="%s" style="width: 390px"></div>' % (B('grp-d'), B('grp-n'))
    head = '<div class="zgh"><span class="zc"><b>גודאורי 2027</b><span>6 חברים · 10 ינו׳ עד 15 ינו׳</span></span><button class="zinv">%s הזמנה</button></div>' % g('plus', 18)
    box = ('<div class="zbox"><div style="display: flex; align-items: center; gap: 12px"><span class="zfaces"><span class="zav" style="background: #2F7BFF">ש</span>%s%s%s</span>'
           '<span style="flex: 1; display: flex; flex-direction: column"><b style="font-size: 15.5px; font-weight: 700">אני ועוד 3 על ההר</b><span class="zsmall">עד 16 בינו׳</span></span></div>'
           '<div style="display: flex; gap: 10px"><button class="zacc zsm" style="flex: 1">%s פתיחה על ההר</button><button class="zsec" style="padding: 0 18px">%s עצירה</button></div></div>'
           % (av('noa'), av('itai'), av('dana'), g('people', 18), g('pause', 16, 2.4)))
    tabs = '<div class="ztabs"><button>מפגשים</button><button>טיסות</button><button>שיאים</button><button class="zon">חברים</button></div>'
    loc = '<span class="zlocb" aria-label="על המפה">%s</span>' % g('loc', 14, 2.2)
    rows = (prow_person('noa', 'ליד <bdi>Kudebi</bdi> · עכשיו', loc + '<span class="zrole">מנהל</span>')
            + prow_person('itai', 'ליד <bdi>Bidara</bdi> · לפני 20 שנ׳', loc) + prow_person('dana', 'ב-<bdi>New Gudauri</bdi>', loc + '<span class="zrole">מנהל</span>')
            + prow_person('omer', 'GD 101 · הלוך 10 ינו׳', '') + prow_person('tamar', 'GD 101 · הלוך 10 ינו׳', ''))
    return top + '<div class="zsh" style="height: 643px; top: 201px"><span class="zgb"></span>%s%s%s<div style="margin-top: 6px">%s</div></div>' % (head, box, tabs, rows)


def gl14(L='he', armed=False):
    """the person card's three dots: the Material sheet of the member's actions (real-member-menu), block and report"""
    he = L == 'he'
    o = mtn() + member('noa', on=True, L=L) + member('itai', L=L) + me_dot() + '<div class="zdim"></div>'
    rows = ('<button class="zbr"><span style="display: flex; color: var(--ink2)">%s</span><span class="zc">%s<span>%s</span></span></button>'
            % (g('block', 20), 'הסתרה הדדית מנועה כהן' if not armed else 'חסימה של נועה כהן', 'בלי מיקום, לשני הכיוונים, בכל הקבוצות'))
    if armed: rows = '<div class="zrc">לחיצה נוספת חוסמת</div>'
    rows += ('<button class="zbr zred"><span style="display: flex">%s</span><span class="zc">דיווח על נועה כהן</span></button>' % g('report', 20))
    return o + '<div class="zbs"><span class="zgb2"></span><span class="zbt2">נועה כהן</span>%s</div>' % rows


def gl15(L='he'):
    """report (M-14 section 4): three reasons, then the email app opens to the support address with the member's name and
    the group, never a position; hiding from each other is on by default in the same sheet"""
    o = mtn() + '<div class="zdim"></div>'
    rr = lambda t, on: '<button class="zbr" role="radio" aria-checked="%s"><i class="zrad %s"></i><span class="zc">%s</span></button>' % ('true' if on else 'false', 'zon' if on else '', t)
    body = ('<span class="ztt">דיווח על נועה כהן</span><p class="zsmall" style="margin-top: 4px">בלי הודעה לנועה. נפתח מייל לצוות של <bdi>Gudi</bdi> עם השם והקבוצה, בלי מיקום.</p><div style="margin-top: 8px">%s%s%s</div>'
            '<div class="zsw"><span class="zc"><b>גם הסתרה הדדית</b><span>בלי מיקום, לשני הכיוונים, בכל הקבוצות</span></span><i class="zt zon"></i></div>'
            '<button class="zacc" style="background: var(--red); color: #fff; margin-top: 12px">שליחה במייל</button><button class="zlink">ביטול</button>'
            % (rr('המיקום שלי משמש להטריד אותי', True), rr('האדם הזה לא מוכר לי', False), rr('משהו אחר', False)))
    return o + sheet(540, body)


def gl16():
    """large text (Android font scale 1.5, iPhone AX2): the one card; the trio becomes a column, the sheet scrolls"""
    return mtn() + '<div class="zdim"></div>' + sheet(800, '<div class="zax" style="display: flex; flex-direction: column">%s</div>' % consent('he', ax=True))


def edges():
    def ph(title, sub, inner, night=False):
        return ('<div style="display: flex; flex-direction: column; gap: 10px; width: 242px">'
                '<div style="width: 242px; height: 523px; border-radius: 22px; overflow: hidden; position: relative; border: 1px solid rgba(14,34,51,.14)">'
                '<div style="width: 390px; height: 844px; transform: scale(.62); transform-origin: 0 0; position: absolute; left: 0; top: 0">'
                '<div class="%s"><div class="scr" dir="rtl">%s</div></div></div></div>'
                '<b style="font-size: 16px; line-height: 1.3">%s</b><span style="font-size: 13.5px; line-height: 1.5; color: #3C4753">%s</span></div>'
                % ('night' if night else 'day', inner, title, sub))
    ended = (mtn() + me_dot() + '<div class="ztoast"><span style="display: flex">%s</span><span class="zc">הטיול נגמר. המפה של הקבוצה נסגרה</span></div>' % g('clock', 20))
    nexttrip = mtn() + '<div class="zdim"></div>' + sheet(470, consent('he', group='סקי עם המשפחה', until='9 במרץ'))
    perm = mtn() + me_dot() + chip_sharing('he', state='perm')
    off = (mtn() + member('noa', stale=True) + member('itai', stale=True) + me_dot() + chip_sharing('he', state='offline'))
    outside = (mtn() + member('noa') + member('itai') + chip_sharing('he', state='outside'))
    left_ = (mtn() + me_dot() + '<div class="ztoast"><span style="display: flex">%s</span><span class="zc">יצאת מגודאורי 2027. המיקום לא משותף שם יותר</span></div>' % g('out', 20))
    cells = (ph('הטיול נגמר', 'ההסכמה נגמרת יום אחרי הטיול (M-15): הפס נעלם, הנקודות יורדות, ושורת הפס העליון אומרת את זה פעם אחת.', ended)
             + ph('הטיול הבא', 'קבוצה חדשה או טיול חדש: אותו כרטיס, פעם אחת. כלום לא עובר מטיול לטיול.', nexttrip)
             + ph('אין הרשאת מיקום', 'הפס במקומו, מקווקו, עם ״הגדרות״. רק ״בזמן השימוש״, אף פעם ״תמיד״. כלום לא נשלח.', perm)
             + ph('אין קליטה', 'הפס אפור ומקווקו. החברים חצי שקופים עד העדכון הבא. כלום לא נשלח מאוחר.', off)
             + ph('מחוץ לגודאורי', 'מחוץ לאזור כלום לא נשלח, והפס אומר את זה. החברים נשארים.', outside, night=True)
             + ph('יצאתי או הוצאתי', 'השיתוף בקבוצה נעצר בשרת מיד, השורה שלי נמחקת, והפס העליון אומר את זה פעם אחת.', left_))
    return ('<div class="H HW" dir="rtl" style="width: 1820px; height: 860px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL13 · מקרי קצה</p><h2 style="margin: 6px 0 24px">כל מצב אומר את עצמו במקום אחד: הפס על ההר, או השורה של הפס העליון</h2>'
            '<div style="display: flex; gap: 40px">%s</div></div>' % cells)


STR = [  # key, he, en, ru, ka
    ('app.loc_card_title', 'הקבוצה על ההר', 'The group on the mountain', 'Группа на горе', 'ჯგუფი მთაზე'),
    ('app.loc_card_who', 'רק חברי הקבוצה', 'Group members only', 'Только участники группы', 'მხოლოდ ჯგუფის წევრები'),
    ('app.loc_card_what', 'השם שלך ונקודה', 'Your name and a dot', 'Ваше имя и точка', 'თქვენი სახელი და წერტილი'),
    ('app.loc_card_when', 'רק כשהאפליקציה פתוחה בגודאורי', 'Only while the app is open in Gudauri', 'Только пока приложение открыто в Гудаури', 'მხოლოდ როცა აპი გახსნილია გუდაურში'),
    ('app.loc_card_until', 'עד {date} · עצירה בלחיצה במפה', 'Until {date} · pause with one tap on the map', 'До {date} · пауза одним нажатием на карте', '{date}-მდე · პაუზა ერთი შეხებით რუკაზე'),
    ('app.loc_join', 'להצטרף למפה', 'Join the map', 'Показать меня на карте', 'რუკაზე შეერთება'),
    ('app.loc_not_now', 'לא עכשיו', 'Not now', 'Не сейчас', 'ახლა არა'),
    ('app.loc_pill', 'משותף עם {group}', 'Shared with {group}', 'Видно группе «{group}»', 'ზიარდება: {group}'),
    ('app.loc_pill_n', 'משותף עם {n} קבוצות', 'Shared with {n} groups', 'Видно группам: {n}', 'ზიარდება {n} ჯგუფთან'),
    ('app.loc_pill_a11y', '{text}. פתיחת הקבוצה על ההר', '{text}. Open the group on the mountain', '{text}. Открыть группу на горе', '{text}. ჯგუფის გახსნა მთაზე'),
    ('app.loc_pause_a11y', 'עצירת שיתוף המיקום', 'Pause sharing location', 'Приостановить показ геопозиции', 'მდებარეობის გაზიარების პაუზა'),
    ('app.loc_paused', 'השיתוף עצור', 'Sharing paused', 'Показ на паузе', 'გაზიარება შეჩერებულია'),
    ('app.loc_resume', 'המשך', 'Resume', 'Продолжить', 'გაგრძელება'),
    ('app.loc_pause', 'עצירה', 'Pause', 'Пауза', 'პაუზა'),
    ('app.loc_joined', 'בקבוצה עכשיו גם {name}', '{name} is in the group now', '{name} теперь в группе', '{name} ახლა ჯგუფშია'),
    ('app.loc_on_mountain', '{n} על ההר עכשיו', '{n} on the mountain now', 'На горе сейчас: {n}', 'მთაზე ახლა: {n}'),
    ('app.loc_me_and', 'אני ועוד {n} על ההר', 'Me and {n} more on the mountain', 'Я и ещё {n} на горе', 'მე და კიდევ {n} მთაზე'),
    ('app.loc_until', 'עד {date}', 'Until {date}', 'До {date}', '{date}-მდე'),
    ('app.loc_open_mountain', 'פתיחה על ההר', 'Open on the mountain', 'Открыть на горе', 'მთაზე გახსნა'),
    ('app.loc_mode_bar', '{group} · {n} על ההר', '{group} · {n} on the mountain', '{group} · на горе: {n}', '{group} · მთაზე: {n}'),
    ('app.loc_near', 'ליד {place}', 'Near {place}', 'У {place}', '{place}-თან'),
    ('app.loc_in', 'ב-{place}', 'In {place}', 'В {place}', '{place}-ში'),
    ('app.loc_now', 'עכשיו', 'now', 'сейчас', 'ახლა'),
    ('app.loc_ago_s', 'לפני {n} שנ׳', '{n} s ago', '{n} с назад', '{n} წმ-ის წინ'),
    ('app.loc_ago_m', 'לפני {n} דק׳', '{n} min ago', '{n} мин назад', '{n} წთ-ის წინ'),
    ('app.loc_stale', 'המיקום לא התעדכן', 'Location not updated', 'Геопозиция не обновлялась', 'მდებარეობა არ განახლებულა'),
    ('app.loc_quiet', 'עוד {n} בקבוצה לא על המפה', '{n} more in the group are not on the map', 'Ещё {n} в группе не на карте', 'ჯგუფში კიდევ {n} არ არის რუკაზე'),
    ('app.loc_from_you', 'ממך', 'from you', 'от вас', 'თქვენგან'),
    ('app.loc_updated', 'עודכן', 'updated', 'обновлено', 'განახლდა'),
    ('app.loc_both', 'שנינו על המפה', 'Both of us', 'Мы оба на карте', 'ორივე რუკაზე'),
    ('app.loc_meet_here', 'מפגש כאן', 'Meet here', 'Встреча здесь', 'შეხვედრა აქ'),
    ('app.loc_more_n', '{name} ועוד {n}', '{name} and {n} more', '{name} и ещё {n}', '{name} და კიდევ {n}'),
    ('app.loc_member_a11y', '{name}, {where}, {ago}, {dist} ממך', '{name}, {where}, {ago}, {dist} from you', '{name}, {where}, {ago}, {dist} от вас', '{name}, {where}, {ago}, {dist} თქვენგან'),
    ('app.loc_off_screen_a11y', '{name}, מחוץ למסך', '{name}, off screen', '{name}, за краем экрана', '{name}, ეკრანს მიღმა'),
    ('app.loc_no_perm', 'אין הרשאת מיקום', 'No location permission', 'Нет доступа к геопозиции', 'მდებარეობაზე წვდომა არ არის'),
    ('app.loc_settings', 'הגדרות', 'Settings', 'Настройки', 'პარამეტრები'),
    ('app.loc_offline', 'משותף · אין קליטה', 'Shared · no signal', 'Видно · нет сети', 'ზიარდება · კავშირი არ არის'),
    ('app.loc_outside', 'מחוץ לגודאורי · לא נשלח', 'Outside Gudauri · not sent', 'Вне Гудаури · не отправлено', 'გუდაურის გარეთ · არ იგზავნება'),
    ('app.loc_trip_over', 'הטיול נגמר. המפה של הקבוצה נסגרה', 'The trip is over. The group map closed', 'Поездка закончилась. Карта группы закрыта', 'მოგზაურობა დასრულდა. ჯგუფის რუკა დაიხურა'),
    ('app.loc_left_group', 'יצאת מ{group}. המיקום לא משותף שם יותר', 'You left {group}. Your location is no longer shared there', 'Вы вышли из «{group}». Геопозиция там больше не видна', 'თქვენ დატოვეთ {group}. მდებარეობა იქ აღარ ზიარდება'),
    ('app.loc_hide', 'הסתרה הדדית מ{name}', 'Hide from each other: {name}', 'Скрыть друг от друга: {name}', 'ურთიერთ დამალვა: {name}'),
    ('app.loc_hide_sub', 'בלי מיקום, לשני הכיוונים, בכל הקבוצות', 'No location, both ways, in every group', 'Без геопозиции, в обе стороны, во всех группах', 'მდებარეობის გარეშე, ორივე მხრივ, ყველა ჯგუფში'),
    ('app.loc_hide_confirm', 'לחיצה נוספת חוסמת', 'Tap again to block', 'Нажмите ещё раз', 'შეეხეთ კიდევ ერთხელ'),
    ('app.loc_report', 'דיווח על {name}', 'Report {name}', 'Пожаловаться: {name}', 'საჩივარი: {name}'),
    ('app.loc_report_sub', 'בלי הודעה ל{name}. נפתח מייל לצוות של Gudi עם השם והקבוצה, בלי מיקום.', '{name} is not told. An email to the Gudi team opens with the name and the group, never a location.', '{name} не узнает. Откроется письмо команде Gudi с именем и группой, без геопозиции.', '{name} ვერ გაიგებს. გაიხსნება წერილი Gudi-ს გუნდთან სახელით და ჯგუფით, მდებარეობის გარეშე.'),
    ('app.loc_report_hide', 'גם הסתרה הדדית', 'Also hide from each other', 'Также скрыть друг от друга', 'ასევე ურთიერთ დამალვა'),
    ('app.loc_r_harass', 'המיקום שלי משמש להטריד אותי', 'My location is used to bother me', 'Мою геопозицию используют, чтобы мне досаждать', 'ჩემს მდებარეობას შემაწუხებლად იყენებენ'),
    ('app.loc_r_unknown', 'האדם הזה לא מוכר לי', "I don't know this person", 'Я не знаю этого человека', 'ამ ადამიანს არ ვიცნობ'),
    ('app.loc_r_other', 'משהו אחר', 'Something else', 'Другое', 'სხვა'),
    ('app.loc_report_send', 'שליחה במייל', 'Send by email', 'Отправить письмом', 'ელფოსტით გაგზავნა'),
    ('app.loc_menu_sub', '{n} על ההר עכשיו', '{n} on the mountain now', 'На горе сейчас: {n}', 'მთაზე ახლა: {n}'),
    ('app.loc_invite_hint', 'יש בקבוצה ילדים? עדיף הזמנה עם אישור מנהל', 'Kids in the group? Better invite with admin approval', 'В группе есть дети? Лучше приглашать с одобрением админа', 'ჯგუფში ბავშვები არიან? სჯობს მოწვევა ადმინის თანხმობით'),
]


def gl00():
    q = lambda n, t, r: ('<div style="border: 1px solid rgba(14,34,51,.14); border-radius: 16px; padding: 14px 18px; background: #fff; display: flex; flex-direction: column; gap: 6px">'
                         '<b style="font-size: 17px">%d. %s</b><span style="font-size: 15px; color: #0F5C31"><b>ההמלצה:</b> %s</span></div>' % (n, t, r))
    li = lambda b, t: '<li style="margin-bottom: 8px"><b>%s</b> %s</li>' % (b, t)
    tag = '<span style="display: inline-block; font-size: 12px; font-weight: 700; color: #3D2A9E; background: #E7E0FA; border-radius: 9px; padding: 1px 8px; margin-inline-start: 6px">M-15</span>'
    body = ('<div class="H HW" dir="rtl" style="width: 1500px; height: 860px; box-sizing: border-box; padding: 44px 56px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL00 · מיקום חי בקבוצה, הגרסה הפשוטה</p><h1 style="margin: 6px 0 10px">כרטיס אחד, ואז זה פשוט עובד</h1>'
            '<p class="lead" style="max-width: 1360px">מצטרפים לקבוצה, עונים פעם אחת על כרטיס קצר, ומאז, כל עוד האפליקציה פתוחה בגודאורי, החברים רואים זה את זה על ההר. '
            'פס קטן על ההר אומר שזה פועל, ולחיצה אחת עוצרת. בלי טיימר, בלי בחירת זמן, בלי להדליק בכל פתיחה. '
            'חבר על ההר הוא העיגול שלו מרשימת החברים, עם המסגרת הלבנה של סיכות המפה; אני הנקודה הכחולה של ״איפה אני״. הכל בנוי מחלקים של האפליקציה.</p>'
            '<div style="display: grid; grid-template-columns: 1fr 1fr; gap: 28px; margin-top: 26px">'
            '<div><h2 style="margin-bottom: 12px">איך זה עובד</h2><ul style="font-size: 15.5px; line-height: 1.55; padding-inline-start: 20px; margin: 0">'
            + li('הכרטיס (GL4):' + tag, 'פעם אחת לקבוצה, מיד אחרי הצטרפות או יצירה: מי רואה, מה רואים, מתי, עד מתי (יום אחרי הטיול) ואיפה עוצרים. ״לא עכשיו״ משאיר אותך בקבוצה.')
            + li('מי שלא הצטרף (GL1, GL2):', 'קופסה בראש גיליון הקבוצה, ״3 על ההר עכשיו״ ו״להצטרף למפה״. באריח הקבוצה בתפריט: כמה על ההר.')
            + li('על ההר (GL5, GL3, GL6):' + tag, 'הפס תמיד גלוי כשנשלח מיקום: ״משותף עם גודאורי 2027״ ועצירה בקצה. עצור: גם אני לא רואה אחרים. חבר חדש: שורה אחת על הפס.')
            + li('החברים (GL7 עד GL10):', 'לחיצה על הפס פותחת את ״הקבוצה על ההר״, בתבנית של מצב המפגש. חבר נבחר: ״שנינו על המפה״ ו״מפגש כאן״.')
            + li('קצוות (GL13), דיווח וחסימה (GL14, GL15), טקסט גדול ונגישות (GL16, GL17).', '')
            + '</ul><h2 style="margin: 18px 0 10px">לפי הארכיטקט (M-15)</h2><p style="font-size: 15px; line-height: 1.55">כל מה שמסומן ' + tag + ' נקבע בהכרעה שלו: ההסכמה נגמרת יום אחרי הטיול (או 30 יום בלי תאריכים), הפס חייב להיות על המסך כל זמן שנשלח מיקום, חבר חדש מקבל שורה ולא שאלה, נשלח רק כשהאפליקציה פתוחה. '
            'טלפון בכיס: החבר הופך חצי שקוף אחרי דקה ויורד מהמפה אחרי 10 דקות. זה הסיכון העיקרי, ובודקים אותו על שני טלפונים.</p>'
            '<h2 style="margin: 18px 0 10px">אמיתי ודוגמה</h2><p style="font-size: 15px; line-height: 1.55"><b>אמיתי:</b> צילומי המסך של ההר, התפריט וגיליון הקבוצה (אנדרואיד, 15.12.2026). <b>דוגמה:</b> האנשים, המקומות, הזמנים והמרחקים.</p></div>'
            '<div><h2 style="margin-bottom: 12px">שאלות לפיני</h2><div style="display: flex; flex-direction: column; gap: 12px">'
            + q(1, 'מי שעונה ״לא עכשיו״ על הכרטיס: רואה את האחרים?', 'לא. רק מי שעל המפה רואה את המפה. פשוט, והוגן.')
            + q(2, 'חבר בלי חשבון רשום (הצטרף בקוד) משתתף?', 'כן. חבר שהוזמן הוא חבר אמיתי; לחייב הרשמה על ההר היה הורג את זה בטיול. אורח בלי קבוצה: לא.')
            + q(3, 'חבר שלא הצטרף למפה: איך הוא מופיע?', 'רק ברשימת החברים, כרגיל, ושורה שקטה אחת ברשימה של ההר (״עוד 2 בקבוצה לא על המפה״). לא על המפה, בלי לחץ.')
            + '</div><p style="font-size: 14px; line-height: 1.55; color: #3C4753; margin-top: 16px">ועוד שורה אחת שהארכיטקט ביקש במסך ההזמנה: ״יש בקבוצה ילדים? עדיף הזמנה עם אישור מנהל״ (לא מצויר כאן).</p></div></div></div>')
    return body


def gl18():
    rows = ''.join('<tr><td style="direction: ltr; text-align: left; font-family: monospace; font-size: 12.5px">%s</td><td>%s</td><td style="direction: ltr; text-align: left">%s</td><td style="direction: ltr; text-align: left">%s</td><td style="direction: ltr; text-align: left">%s</td></tr>' % r for r in STR)
    return ('<div class="H HW" dir="rtl" style="width: 2000px; height: 1960px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL18 · מחרוזות</p><h2 style="margin: 6px 0 6px">כל הטקסט החדש, בארבע שפות (רוסית וגאורגית לבדיקת תוכן)</h2>'
            '<p class="cap" style="margin-bottom: 14px">מפתחות app.loc_*; הכל ב-i18n/strings.json, אזור app. ריבוי: מספרים דרך plurals בכל פלטפורמה. שמות מקומות ואנשים בתוך bdi.</p>'
            '<style>.gls{border-collapse: collapse; width: 100%%; font-size: 14px; background: #fff} .gls td,.gls th{border: 1px solid rgba(14,34,51,.14); padding: 6px 10px; vertical-align: top; text-align: start} .gls th{background: #E9EEF4}</style>'
            '<table class="gls"><thead><tr><th>מפתח</th><th>עברית</th><th>English</th><th>Русский</th><th>ქართული</th></tr></thead><tbody>%s</tbody></table></div>' % rows)


def gl17():
    items = [('עיגול של חבר על ההר', 'כפתור. ״נועה כהן, ליד Kudebi, עכשיו, 1.6 קילומטר ממך״. חבר שלא התעדכן: ״עומר פרץ, המיקום לא התעדכן, לפני 4 דקות״.'),
             ('הנקודה שלי', 'תמונה, ״אני״. לא כפתור (כמו היום).'),
             ('הפס', 'שני כפתורים: ״משותף עם גודאורי 2027. פתיחת הקבוצה על ההר״ ו״עצירת שיתוף המיקום״ (בעצירה: ״המשך שיתוף המיקום״). שורת חבר חדש מוכרזת פעם אחת.'),
             ('צ׳יפ קצה', 'כפתור: ״דנה מזרחי, מחוץ למסך, למטה״. לחיצה מזיזה את המפה אליה.'),
             ('הכרטיס', 'הכותרת ראשונה, אחריה שם הקבוצה; שלושת הסימנים הם טקסט, לא כפתורים; ״להצטרף למפה״ הוא הכפתור הראשי, ״לא עכשיו״ השני.'),
             ('עיגול מחסנית', 'כפתור: ״נועה כהן ועוד 1. לחיצה מקרבת״.'),
             ('הסדר במצב הקבוצה', 'פס הכותרת, ואז הרשימה בגיליון לפי מרחק, ואז העיגולים על המפה. מי שקורא מסך לא צריך את המפה.'),
             ('אדום', 'אף פעם לא הסימן היחיד: לדיווח יש מילה וסמל.'),
             ('לילה ומצב כהה', 'אותם רכיבים עם אסימוני הלילה. העיגולים של האנשים לא משתנים; המסגרת נשארת לבנה. GL9 בלילה; הפס בלילה בהיר, כמו כפתור התפריט בלילה.'),
             ('טקסט גדול', 'הטקסט גדל, הסימנים עוברים לטור (כלל SignTrio), הגיליון נגלל. GL16. השמות על ההר לא גדלים מעבר ל-18; השם המלא ברשימה.'),
             ('תנועה', 'עיגול עובר למקום חדש ב-300 מילישניות, בלי עקבות. ״הפחתת תנועה״: קפיצה עם דהייה של 150. אין דופק ואין הבהוב.')]
    li = ''.join('<div style="border-bottom: 1px solid rgba(14,34,51,.14); padding: 10px 0; display: flex; gap: 18px"><b style="width: 220px; flex: none; font-size: 15.5px">%s</b><span style="font-size: 15px; line-height: 1.5">%s</span></div>' % x for x in items)
    return ('<div class="H HW" dir="rtl" style="width: 1300px; height: 1000px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL17 · נגישות, לילה ותנועה</p><h2 style="margin: 6px 0 16px">TalkBack ו-VoiceOver קוראים את אותו הדבר</h2>%s</div>' % li)


def gl19():
    return ('<div class="H HW" dir="rtl" style="width: 1700px; height: 780px; box-sizing: border-box; padding: 40px 50px; background: #F6F7F9">'
            '<p style="font-size: 13px; font-weight: 700; letter-spacing: .04em; color: #6B3FD4">GL19 · מול האפליקציה האמיתית</p><h2 style="margin: 6px 0 6px">משמאל לכל זוג צילום מסך מהאפליקציה (אנדרואיד, 15.12.2026), מימין הלוח החדש</h2>'
            '<p class="cap" style="margin-bottom: 16px">גיליון הקבוצה מול GL1; מצב ״איפה נפגשים״ מול GL7; הגיליון של פעולות על חבר מול GL14. אותו גיליון, אותן לשוניות, אותן שורות, אותו פס כותרת; מה שחדש נבנה רק מהם.</p>'
            '<img alt="" src="%s" style="width: 1600px; display: block; border-radius: 12px"></div>' % B('compare'))


BOARDS = [  # code, title, fn, fixed mode, lang
    ('GL4', 'הכרטיס · פעם אחת לקבוצה, אחרי הצטרפות (GL4)', gl4, None, 'he'),
    ('GL1', 'גיליון הקבוצה · מי שאמר ״לא עכשיו״ (GL1)', gl1, None, 'he'),
    ('GL2', 'התפריט · אריח הקבוצה אומר כמה על ההר (GL2)', gl2, 'night', 'he'),
    ('GL5', 'על ההר · הפס, והחברים מופיעים לבד (GL5)', gl5, None, 'he'),
    ('GL3', 'עצירה · לחיצה אחת על הקצה (GL3)', gl3, None, 'he'),
    ('GL6', 'חבר חדש · שורה אחת על הפס (GL6)', gl6, None, 'he'),
    ('GL7', 'הקבוצה על ההר · רשימה וצ׳יפ קצה (GL7)', gl7, None, 'he'),
    ('GL8', 'חבר נבחר · הכרטיס (GL8)', gl8, None, 'he'),
    ('GL9', 'בלילה · שתי קבוצות, אחת על המפה (GL9)', lambda: gl7('he', True, True), 'night', 'he'),
    ('GL10', 'English · a member chosen (GL10)', lambda: gl8('en'), None, 'en'),
    ('GL12', 'גיליון הקבוצה · כשאני על המפה (GL12)', gl12, None, 'he'),
    ('GL14', 'פעולות על חבר · הסתרה ודיווח (GL14)', gl14, None, 'he'),
    ('GL15', 'דיווח · מייל לצוות, והסתרה הדדית (GL15)', gl15, None, 'he'),
    ('GL16', 'טקסט גדול · הכרטיס (GL16)', gl16, None, 'he'),
]
WIDE = [('GL00', 'סיכום, המלצות ושאלות (GL00)', gl00, 1500, 860), ('GL11', 'איפה סימנים נפגשים (GL11)', gl11, 2300, 760),
        ('GL13', 'מקרי קצה (GL13)', edges, 1820, 860), ('GL17', 'נגישות, לילה ותנועה (GL17)', gl17, 1300, 1000),
        ('GL18', 'מחרוזות בארבע שפות (GL18)', gl18, 2000, 1960), ('GL19', 'מול האפליקציה האמיתית (GL19)', gl19, 1700, 780)]
MINE = [w[0] + '.dc.html' for w in WIDE] + [b[0] + '.dc.html' for b in BOARDS]


def write_canvas(src):
    j = json.load(open(src, encoding='utf8'))
    for fn in list(j['boards']):
        if j['boards'][fn].get('page') == PAGE: j['boards'].pop(fn)
    j['order'] = [f for f in j['order'] if f in j['boards']]
    j['notes'] = {k: v for k, v in j.get('notes', {}).items() if v.get('page') != PAGE}
    if not any(p['id'] == PAGE for p in j['pages']): j['pages'].append({'id': PAGE, 'name': PAGE_NAME})
    T = {b[0]: b[1] for b in BOARDS}; W = {w[0]: w for w in WIDE}
    place = [('GL00', 0, 0, 1500, 860, W['GL00'][1]), ('GL19', 1580, 0, 1700, 780, W['GL19'][1])]
    rows = [('1 · כרטיס אחד, פעם אחת', ['GL4', 'GL1', 'GL2']), ('2 · על ההר, לבד', ['GL5', 'GL3', 'GL6']),
            ('3 · החברים על ההר', ['GL7', 'GL8', 'GL9', 'GL10']), ('4 · הקבוצה, דיווח וחסימה, טקסט גדול', ['GL12', 'GL14', 'GL15', 'GL16'])]
    y = 900 + 420
    for i, (name, codes) in enumerate(rows):
        j['notes']['grp_t%d' % (i + 1)] = dict(kind='title1', maxW=1800, page=PAGE, x=0, y=y - 300, text=name)
        for k, c in enumerate(codes): place.append((c, 470 * k, y, 390, 844, T[c]))
        y += 844 + 520
    j['notes']['grp_t5'] = dict(kind='title1', maxW=2200, page=PAGE, x=0, y=y - 300, text='5 · קצוות, סימנים שנפגשים, נגישות, מחרוזות')
    for c in ('GL13', 'GL11'):
        place.append((c, 0, y, W[c][3], W[c][4], W[c][1])); y += W[c][4] + 160
    place.append(('GL17', 0, y, 1300, 1000, W['GL17'][1])); place.append(('GL18', 1380, y, 2000, 1960, W['GL18'][1]))
    j['notes']['tgrp'] = dict(kind='title1', maxW=3200, page=PAGE, x=0, y=-300, text='מיקום חי בקבוצה, הגרסה הפשוטה: כרטיס אחד, ואז זה עובד')
    for c, x, y_, w, h, t in place:
        j['boards'][c + '.dc.html'] = dict(x=x, y=y_, w=w, h=h, title=t, page=PAGE); j['order'].append(c + '.dc.html')
    open(os.path.join(OUT, 'canvas.json'), 'w', encoding='utf8').write(json.dumps(j, ensure_ascii=False, indent=1) + '\n')


def wide_html(fn, title, body, w, h):
    html = S.PB_wide_html(title, body, w, h).replace('</style>\n</helmet>', PB.WCSS + '.HW h1,.HW h2,.HW p{margin:0}</style>\n</helmet>', 1)
    open(os.path.join(OUT, fn), 'w', encoding='utf8').write(html)


def boards(src):
    for code, t, fn, fx, lang in BOARDS:
        PB.phone(code + '.dc.html', t, fn(), night=fx == 'night', fixed=fx, lang=lang)
    for code, t, fn, w, h in WIDE: wide_html(code + '.dc.html', t, fn(), w, h)
    write_canvas(src)
    # importing the older board tools writes their boards as a side effect: remove those that git does not track and the
    # canvas does not list (never a tracked file)
    import subprocess
    tracked = set(subprocess.run(['git', 'ls-files', OUT], capture_output=True, text=True, cwd=ROOT).stdout.split())
    known = set(json.load(open(os.path.join(OUT, 'canvas.json'), encoding='utf8'))['boards'])
    for f in os.listdir(OUT):
        rel = os.path.relpath(os.path.join(OUT, f), ROOT)
        if f.endswith('.dc.html') and f not in known and rel not in tracked: os.remove(os.path.join(OUT, f))
    print('wrote', len(MINE), 'boards to', OUT)


def preview(out):
    os.makedirs(out, exist_ok=True)
    loc = {IMG[k]: os.path.join(A, v) for k, v in LOCAL.items() if k in IMG}
    c2 = json.load(open(os.path.join(ROOT, 'design/redesign/canvas2/assets.json')))['map']
    for k, v in PB.IMG.items(): loc[v] = loc[c2.get(v, v)] = os.path.join(A, 'pk-' + k + '.jpg')
    for fn in MINE:
        s = open(os.path.join(OUT, fn), encoding='utf8').read()
        s = s.replace('<script src="./support.js"></script>', '').replace('<x-dc>', '').replace('</x-dc>', '').replace('<helmet>', '').replace('</helmet>', '')
        s = re.sub(r'<script type="text/x-dc".*?</script>', '', s, flags=re.S)
        s = re.sub(r'/_blob/([0-9a-f]{32})', lambda m: 'file://' + loc.get(m.group(1), '/missing/' + m.group(1)), s)
        for mode in ('day', 'night'):
            open(os.path.join(out, fn.replace('.dc.html', '-%s.html' % mode)), 'w', encoding='utf8').write(s.replace('{{mode}}', mode))


if __name__ == '__main__':
    a = sys.argv[1:] or ['boards']
    if a[0] == 'boards': boards(a[1])
    elif a[0] == 'preview': boards(a[2]); preview(a[1])
