#!/usr/bin/env python3
"""Takes the outlines of the numerals and letters the card-room deck prints from Abril Fatface (SIL Open Font License) and writes
prototype-casino/src/glyphs-club.js. Needs fonttools and the font file (Google Fonts, "Abril Fatface", regular).
Usage: python3 design/games-yaniv/casino/tools/glyphs.py <AbrilFatface.ttf>"""
import json, os, sys
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
f = TTFont(sys.argv[1]); gs = f.getGlyphSet(); cmap = f.getBestCmap(); k = 1000 / f['head'].unitsPerEm; out = {}
for ch in 'A2345678910JQKOERYNIV':
    g = gs[cmap[ord(ch)]]; pen = SVGPathPen(gs, ntos=lambda v: str(int(round(v)))); g.draw(TransformPen(pen, (k, 0, 0, -k, 0, 0)))
    bp = BoundsPen(gs); g.draw(bp); out[ch] = {'d': pen.getCommands(), 'x0': round(bp.bounds[0] * k), 'x1': round(bp.bounds[2] * k)}
head = "/* Outlines of the numerals and letters the card-room deck prints, taken from Abril Fatface (SIL Open Font License) by casino/tools/glyphs.py.\n   1000 units to the em, cap height 700, y down, baseline at 0. Generated: do not edit by hand. */\n"
body = "(function (root) {\n  var G = " + json.dumps(out, separators=(',', ':')) + ";\n  if (typeof module !== 'undefined' && module.exports) module.exports = G; else root.CLUB_GLYPHS = G;\n})(typeof window !== 'undefined' ? window : this);\n"
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'prototype-casino', 'src', 'glyphs-club.js'); open(p, 'w').write(head + body); print(p, len(head + body))
