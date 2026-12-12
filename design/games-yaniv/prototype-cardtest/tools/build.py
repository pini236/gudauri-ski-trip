#!/usr/bin/env python3
"""Builds the TEST COPY of the Yaniv prototype (more cards in hand) into prototype-cardtest/index.html. The original prototype is not touched."""
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); O=os.path.join(R,'..')
def rd(base,p): return open(os.path.join(base,p),encoding='utf-8').read()
t=rd(R,'template.html').replace('/*STYLE*/',rd(R,'src/style.css'))
js='\n'.join([rd(R,'engine/yaniv.js'),rd(R,'engine/bots.js')]+[rd(R,'src/'+f) for f in ['text.js','audio.js','fx.js','game.js']])
assert '</script' not in js
t=t.replace('/*JS*/',js)
open(os.path.join(R,'index.html'),'w',encoding='utf-8').write(t); print('index.html',len(t)//1024,'KB')
