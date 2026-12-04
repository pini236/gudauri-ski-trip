#!/usr/bin/env python3
"""Index numerals and small capitals of the card-room deck, as outlines, from Besley (SIL Open Font License 1.1, by Owen Earl / indestructible type*).
Writes prototype-casino/src/glyphs-club.js. Besley has one width, and a jumbo index needs condensed letters and a condensed 10, so the wide
glyphs are narrowed here the way a punch-cutter would: the outline is scaled in x and then the stems are given back their weight
(every point moves outward along x by the miter of its two edges), so thin strokes, serifs and curves keep their own thickness.
Needs fonttools and brotli:  pip install fonttools brotli
Usage: python3 design/games-yaniv/casino/tools/glyphs.py <Besley variable font .woff2 or .ttf> [out.js]"""
import json, math, os, sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.boundsPen import BoundsPen

WGHT = 760          # numerals and index letters
SMALL_WGHT = 640    # the small capitals (YANIV, JOKER)

def contours(gs, name):
    pen = DecomposingRecordingPen(gs); gs[name].draw(pen); out = []; cur = None
    for op, args in pen.value:
        if op == 'moveTo': cur = [('M', [list(args[0])])]
        elif op == 'lineTo': cur.append(('L', [list(args[0])]))
        elif op == 'qCurveTo': cur.append(('Q', [list(a) for a in args]))
        elif op == 'curveTo': cur.append(('C', [list(a) for a in args]))
        elif op in ('closePath', 'endPath'): out.append(cur); cur = None
    return out

def flat(c): return [p for _, pts in c for p in pts]

def area(pts):
    a = 0.0
    for i in range(len(pts)):
        x0, y0 = pts[i]; x1, y1 = pts[(i + 1) % len(pts)]; a += x0 * y1 - x1 * y0
    return a / 2

def embolden_x(cs, d):
    """move every point outward along x by d times the x part of the miter of its two edges (y is left alone)"""
    if not d: return
    big = max(cs, key=lambda c: abs(area(flat(c)))); sign = 1.0 if area(flat(big)) < 0 else -1.0     # outer contours clockwise (y up): outside is to the left
    for c in cs:
        pts = flat(c); n = len(pts); uniq = [0]
        for i in range(1, n):
            if abs(pts[i][0] - pts[uniq[-1]][0]) > 1e-6 or abs(pts[i][1] - pts[uniq[-1]][1]) > 1e-6: uniq.append(i)
        if len(uniq) > 1 and abs(pts[uniq[-1]][0] - pts[uniq[0]][0]) < 1e-6 and abs(pts[uniq[-1]][1] - pts[uniq[0]][1]) < 1e-6: uniq.pop()
        m = len(uniq); shift = {}
        if m < 3: continue
        for k in range(m):
            p0 = pts[uniq[k - 1]]; p1 = pts[uniq[k]]; p2 = pts[uniq[(k + 1) % m]]
            ax, ay = p1[0] - p0[0], p1[1] - p0[1]; bx, by = p2[0] - p1[0], p2[1] - p1[1]
            la, lb = math.hypot(ax, ay), math.hypot(bx, by); ax, ay, bx, by = ax / la, ay / la, bx / lb, by / lb
            n1 = (-ay * sign, ax * sign); n2 = (-by * sign, bx * sign); dot = n1[0] * n2[0] + n1[1] * n2[1]
            mx = (n1[0] + n2[0]) / (1 + dot) if dot > -0.8 else 0.0
            mx = max(-1.6, min(1.6, mx)); shift[uniq[k]] = d * mx
        last = 0.0
        for i in range(n):                      # a repeated point moves with its twin
            if i in shift: last = shift[i]
            else:
                for j in uniq:
                    if abs(pts[i][0] - pts[j][0]) < 1e-6 and abs(pts[i][1] - pts[j][1]) < 1e-6: last = shift[j]; break
            pts[i][0] += last

def path(cs, k):
    def f(v): return str(int(round(v)))
    def P(p): return f(p[0] * k) + ' ' + f(-p[1] * k)
    d = ''
    for c in cs:
        for op, pts in c:
            if op in ('M', 'L'): d += op + P(pts[0])
            elif op == 'C': d += 'C' + ' '.join(P(p) for p in pts)
            else:                               # TrueType quadratics: implied on-curve points between the off-curve ones
                prev = None
                for i, p in enumerate(pts[:-1]):
                    nxt = pts[i + 1]
                    end = nxt if i == len(pts) - 2 else [(p[0] + nxt[0]) / 2, (p[1] + nxt[1]) / 2]
                    d += 'Q' + P(p) + ' ' + P(end)
        d += 'Z'
    return d

def glyph(gs, cmap, ch, k, sx=1.0, bold=0.0):
    cs = contours(gs, cmap[ord(ch)])
    for c in cs:
        for p in flat(c): p[0] *= sx
    embolden_x(cs, bold / k)
    xs = [p[0] for c in cs for p in flat(c)]; ys = [p[1] for c in cs for p in flat(c)]
    return {'d': path(cs, k), 'x0': round(min(xs) * k), 'x1': round(max(xs) * k), 'y0': round(-max(ys) * k), 'y1': round(-min(ys) * k)}

def load(fn, wght):
    f = TTFont(fn)
    if 'fvar' in f: f = instancer.instantiateVariableFont(f, {'wght': wght})
    gs = f.getGlyphSet(); cmap = f.getBestCmap(); bp = BoundsPen(gs); gs[cmap[ord('H')]].draw(bp)
    return gs, cmap, 700.0 / bp.bounds[3]      # cap height becomes 700 units

# the wide glyphs: (x scale, weight given back to the stems in units of the 700 cap)
NARROW = {'A': (.60, 24), 'K': (.59, 26), 'Q': (.68, 18), 'J': (.84, 6), 'T1': (.46, 12), 'T0': (.53, 14)}

def build(fn):
    gs, cmap, k = load(fn, WGHT); out = {}
    for ch in '23456789AKQJ':
        sx, b = NARROW.get(ch, (1.0, 0)); out[ch] = glyph(gs, cmap, ch, k, sx, b)
    for key, ch in (('T1', '1'), ('T0', '0')): sx, b = NARROW[key]; out[key] = glyph(gs, cmap, ch, k, sx, b)
    out['0'] = glyph(gs, cmap, '0', k)
    gs2, cmap2, k2 = load(fn, SMALL_WGHT)
    for ch in 'YANIVJOKER': out['s' + ch] = glyph(gs2, cmap2, ch, k2)
    return out

if __name__ == '__main__':
    out = build(sys.argv[1])
    head = "/* Outlines of the index numerals and small capitals the card-room deck prints. Face: Besley (SIL Open Font License 1.1), weight " + str(WGHT) + ";\n   the wide letters and the 10 are narrowed and their stems restored by casino/tools/glyphs.py. 1000 units to the em is not kept: cap height is 700, y down,\n   baseline at 0. Keys: 2..9 A K Q J, T1 and T0 (the two halves of the 10), 0 (the joker's worth), sX (small capitals). Generated: do not edit by hand. */\n"
    body = "(function (root) {\n  var G = " + json.dumps(out, separators=(',', ':')) + ";\n  if (typeof module !== 'undefined' && module.exports) module.exports = G; else root.CLUB_GLYPHS = G;\n})(typeof window !== 'undefined' ? window : this);\n"
    p = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'prototype-casino', 'src', 'glyphs-club.js')
    open(p, 'w').write(head + body); print(p, len(head + body), {c: out[c]['x1'] - out[c]['x0'] for c in out})
