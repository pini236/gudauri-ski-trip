#!/usr/bin/env python3
"""Builds the card-room test copy of the Yaniv prototype into one page: prototype-casino/template.html + src/style.css + src/club.css
+ the shared engine (engine/*.js, read only) + src/*.js. Usage: python3 design/games-yaniv/casino/tools/build_proto.py"""
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')
def rd(p): return open(os.path.join(R,p),encoding='utf-8').read()
P='prototype-casino/'
t=rd(P+'template.html').replace('/*STYLE*/',rd(P+'src/style.css')+'\n'+rd(P+'src/club.css'))
js='\n'.join(rd(p) for p in ['engine/yaniv.js','engine/bots.js',P+'src/text.js',P+'src/audio.js',P+'src/fx.js',P+'src/glyphs-club.js',P+'src/deck-club.js',P+'src/game.js'])
assert '</script' not in js
t=t.replace('/*JS*/',js)
open(os.path.join(R,P,'index.html'),'w',encoding='utf-8').write(t)
print(P+'index.html',len(t)//1024,'KB')
