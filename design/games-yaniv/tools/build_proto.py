#!/usr/bin/env python3
"""Builds the Yaniv prototype into one page: prototype/template.html + src/style.css + the engine + src/*.js (no pictures: the cloth, the cards and the stamps are drawn in CSS and SVG). Usage: python3 design/games-yaniv/tools/build_proto.py"""
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
def rd(p): return open(os.path.join(R,p),encoding='utf-8').read()
t=rd('prototype/template.html').replace('/*STYLE*/',rd('prototype/src/style.css'))
js='\n'.join(rd(p) for p in ['engine/yaniv.js','engine/bots.js','prototype/src/text.js','prototype/src/audio.js','prototype/src/fx.js','prototype/src/game.js'])
assert '</script' not in js
t=t.replace('/*JS*/',js)
open(os.path.join(R,'prototype','index.html'),'w',encoding='utf-8').write(t)
print('prototype/index.html',len(t)//1024,'KB')
