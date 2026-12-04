#!/usr/bin/env python3
"""Builds the Midnight test copy of the Yaniv prototype into one page (design/games-yaniv/third/README.md):
prototype-third/template.html + src/style.css + src/night.css (the two table images inlined) + the shared reference engine (tools/yaniv/*.js, read only)
+ the recorded card sounds (CC0, design/games-yaniv/audio/, made by the card-room session; read from disk if present, else from its branch)
+ src/*.js. Usage: python3 design/games-yaniv/third/tools/build_proto.py"""
import base64, json, os, subprocess
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
REPO = os.path.join(R, '..', '..')
P = 'prototype-third/'
def rd(p): return open(os.path.join(R, p), encoding='utf-8').read()
def b64(p): return base64.b64encode(open(os.path.join(R, p), 'rb').read()).decode()

SOUNDS = ['card-tick-1', 'card-tick-2', 'card-lay-1', 'card-lay-2', 'card-lay-3', 'card-lay-4', 'card-take-1', 'card-take-2',
          'deck-riffle', 'deck-square-1', 'deck-square-2', 'wood-tap-1', 'wood-tap-2', 'wood-tap-3', 'pad-heavy'] + \
         ['card-deal-%d' % i for i in range(1, 6)] + ['card-slide-%d' % i for i in range(1, 5)]
REFS = ['origin/claude/games-yaniv-cardroom2', 'origin/main']
def sound(name):
    p = os.path.join(R, 'audio', name + '.ogg')
    if os.path.exists(p): return open(p, 'rb').read()
    for ref in REFS:
        r = subprocess.run(['git', 'show', ref + ':design/games-yaniv/audio/' + name + '.ogg'], cwd=REPO, capture_output=True)
        if r.returncode == 0: return r.stdout
    raise SystemExit('missing sound ' + name + ': run git fetch origin claude/games-yaniv-cardroom2')

css = rd(P + 'src/style.css') + '\n' + rd(P + 'src/night.css')
for img in ['table-base.jpg', 'table-fire.jpg']:
    css = css.replace('url("../img/' + img + '")', 'url("data:image/jpeg;base64,' + b64(P + 'img/' + img) + '")')
assert '../img/' not in css
snd = 'window.NIGHT_SOUNDS=' + json.dumps({n: base64.b64encode(sound(n)).decode() for n in SOUNDS}) + ';'
t = rd(P + 'template.html').replace('/*STYLE*/', css)
js = '\n'.join([snd] + [open(os.path.join(REPO, 'tools/yaniv', f), encoding='utf-8').read() for f in ['yaniv.js', 'bots.js']] + [rd(p) for p in [P + 'src/text.js', P + 'src/audio.js', P + 'src/fx.js',
                                         P + 'src/glyphs-night.js', P + 'src/deck-night.js', P + 'src/courts-night.js', P + 'src/game.js']])
assert '</script' not in js
t = t.replace('/*JS*/', js)
open(os.path.join(R, P, 'index.html'), 'w', encoding='utf-8').write(t)
print(P + 'index.html', len(t) // 1024, 'KB')
