#!/usr/bin/env python3
"""Builds the card-room test copy of the Yaniv prototype into one page: prototype-casino/template.html + src/style.css + src/club.css
+ the shared engine (tools/yaniv/*.js at the repo root, read only) + src/*.js, with the baked materials (prototype-casino/tex/, written by bake.py) and the
recorded sounds (audio/, see audio/SOURCES.md) put inside the page as data.
In the sources a baked picture is written tex:NAME (in CSS inside url(), in JS as a string); a sound is named in src/audio.js.
Usage: python3 design/games-yaniv/casino/tools/build_proto.py"""
import os, re, base64, json
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
def rd(p): return open(os.path.join(R, p), encoding='utf-8').read()
P = 'prototype-casino/'
MIME = {'webp': 'image/webp', 'png': 'image/png', 'jpg': 'image/jpeg', 'ogg': 'audio/ogg', 'opus': 'audio/ogg', 'mp3': 'audio/mpeg', 'm4a': 'audio/mp4'}
used = {}
def data(folder, name):
    b = open(os.path.join(R, folder, name), 'rb').read(); used[name] = len(b)
    return 'data:%s;base64,%s' % (MIME[name.rsplit('.', 1)[1]], base64.b64encode(b).decode())
def tex(s): return re.sub(r'tex:([A-Za-z0-9_.-]+\.(?:webp|png|jpg))', lambda m: data(P + 'tex', m.group(1)), s)

css = tex(rd(P + 'src/style.css') + '\n' + rd(P + 'src/club.css'))
ENGINE = '../../tools/yaniv/'      # the rules and the bots: the repo's reference engine, read only (it moved there in build step 0)
files = [ENGINE + 'yaniv.js', ENGINE + 'bots.js', P + 'src/text.js', P + 'src/audio.js', P + 'src/fx.js', P + 'src/glyphs-club.js', P + 'src/deck-club.js', P + 'src/mat-club.js', P + 'src/plate-club.js', P + 'src/game.js']
js = '\n'.join(rd(p) for p in files)
# the recorded sounds: every file the sound table names (AU_FILES in audio.js), as one object of data URIs
# Each one goes in twice: the Ogg Opus file itself, and an MP3 copy made here (ffmpeg) that the page decodes only when the
# browser cannot decode Opus in Ogg (older Safari).
import subprocess, tempfile
snd = {}
m = re.search(r'/\*SAMPLES\*/\s*(\[[^\]]*\])', js)
if m:
    tmp = tempfile.mkdtemp()
    for name in json.loads(m.group(1).replace("'", '"')):
        src = os.path.join(R, 'audio', name)
        if not os.path.exists(src): continue
        mp3 = os.path.join(tmp, name.rsplit('.', 1)[0] + '.mp3')
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', src, '-ac', '1', '-ar', '44100', '-c:a', 'libmp3lame', '-b:a', '56k', mp3], check=True)
        b = open(mp3, 'rb').read(); used[name + '.mp3'] = len(b)
        snd[name] = [data('audio', name), 'data:audio/mpeg;base64,' + base64.b64encode(b).decode()]
js = tex(js).replace('/*SAMPLE_DATA*/{}', json.dumps(snd))
assert '</script' not in js
t = rd(P + 'template.html').replace('/*STYLE*/', css).replace('/*JS*/', js)
open(os.path.join(R, P, 'index.html'), 'w', encoding='utf-8').write(t)
print(P + 'index.html', len(t) // 1024, 'KB;', len(used), 'baked files,', sum(used.values()) // 1024, 'KB before base64;', len(snd), 'sounds')
