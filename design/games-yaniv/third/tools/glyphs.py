#!/usr/bin/env python3
"""Takes the outlines of the numerals and letters the cabin deck prints from Fraunces (SIL Open Font License; variable: weight 640,
optical size 96, SOFT 100, WONK 0) and writes prototype-third/src/glyphs-night.js, so no font ships for the cards.
Needs fonttools and the font file (Google Fonts, "Fraunces", the variable upright file).
Usage: python3 design/games-yaniv/third/tools/glyphs.py <Fraunces[SOFT,WONK,opsz,wght].ttf>"""
import json, os, sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
f = TTFont(sys.argv[1])
f = instancer.instantiateVariableFont(f, {'wght': 640, 'opsz': 96, 'SOFT': 100, 'WONK': 0})
gs = f.getGlyphSet(); cmap = f.getBestCmap(); k = 1000 / f['head'].unitsPerEm; out = {}
cap = f['OS/2'].sCapHeight * k
for ch in 'A234567891JQK0':
    g = gs[cmap[ord(ch)]]; pen = SVGPathPen(gs, ntos=lambda v: str(int(round(v)))); g.draw(TransformPen(pen, (k, 0, 0, -k, 0, 0)))
    bp = BoundsPen(gs); g.draw(bp); b = bp.bounds
    out[ch] = {'d': pen.getCommands(), 'x0': round(b[0] * k), 'x1': round(b[2] * k), 'y0': round(-b[3] * k), 'y1': round(-b[1] * k), 'adv': round(g.width * k)}
head = "/* Outlines of the numerals and letters the cabin deck prints, taken from Fraunces (SIL Open Font License) by third/tools/glyphs.py.\n   1000 units to the em, cap height %d, y down, baseline at 0. Generated: do not edit by hand. */\n" % round(cap)
body = "(function (root) {\n  var G = " + json.dumps(out, separators=(',', ':')) + ";\n  G.cap = %d;\n  if (typeof module !== 'undefined' && module.exports) module.exports = G; else root.NIGHT_GLYPHS = G;\n})(typeof window !== 'undefined' ? window : this);\n" % round(cap)
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'prototype-third', 'src', 'glyphs-night.js'); open(p, 'w').write(head + body); print(p, len(head + body), 'cap', cap)
