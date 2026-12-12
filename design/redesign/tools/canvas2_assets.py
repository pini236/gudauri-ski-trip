#!/usr/bin/env python3
"""The board tools name pictures by their asset id on the OLD canvas. On the new canvas (canvas2) those ids do not
resolve, so the boards showed no mountain (3.12.2026). Run this after generating boards into canvas2: it rewrites every
/_blob/<old id> to the copy in the new canvas (canvas2/assets.json) and fails on an id with no copy, so a missing
picture is caught before publishing (copy it with an Artifact asset publish from the old canvas, then add it to the map).
Usage: python3 design/redesign/tools/canvas2_assets.py [board files...]   (default: every board in canvas2/project)"""
import os, re, sys, json, glob
HERE = os.path.dirname(os.path.abspath(__file__)); C2 = os.path.join(HERE, '..', 'canvas2')
M = json.load(open(os.path.join(C2, 'assets.json'), encoding='utf8'))['map']; NEW = set(M.values())
files = sys.argv[1:] or sorted(glob.glob(os.path.join(C2, 'project', '*.dc.html')))
bad = set()
for f in files:
    s = open(f, encoding='utf8').read()
    def sub(m):
        i = m.group(1)
        if i in NEW: return m.group(0)
        if i not in M: bad.add((os.path.basename(f), i)); return m.group(0)
        return '/_blob/' + M[i]
    t = re.sub(r'/_blob/([0-9a-f]{32})', sub, s)
    if t != s: open(f, 'w', encoding='utf8').write(t); print('remapped', os.path.basename(f))
if bad:
    sys.exit('no copy in the new canvas for: %s' % sorted(bad))
