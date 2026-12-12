#!/usr/bin/env python3
"""Builds the score-display test copy of the Yaniv prototype into one page:
prototype-score/template.html + src/style.css + src/score.css + the shared engine (tools/yaniv/*.js, read only) + src/*.js.
No pictures: everything is CSS and SVG. Usage: python3 design/games-yaniv/score/tools/build_proto.py"""
import os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')          # design/games-yaniv
REPO = os.path.join(R, '..', '..')
P = 'prototype-score/'
def rd(p, base=R): return open(os.path.join(base, p), encoding='utf-8').read()
t = rd(P + 'template.html').replace('/*STYLE*/', rd(P + 'src/style.css') + '\n' + rd(P + 'src/score.css'))
js = '\n'.join([rd('tools/yaniv/yaniv.js', REPO), rd('tools/yaniv/bots.js', REPO)] + [rd(P + 'src/' + f) for f in ['text.js', 'audio.js', 'fx.js', 'score.js', 'game.js']])
assert '</script' not in js
t = t.replace('/*JS*/', js)
open(os.path.join(R, P, 'index.html'), 'w', encoding='utf-8').write(t)
print(P + 'index.html', len(t) // 1024, 'KB')
