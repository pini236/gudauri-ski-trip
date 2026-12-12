#!/usr/bin/env python3
"""Builds the playable design prototype page: prototype/template.html with tools/render/data.js and engine.js inlined.
Writes prototype/index.html (published as its own private artifact; not the build, not linked from the site)."""
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
t=open(os.path.join(R,'prototype','template.html'),encoding='utf-8').read()
for tag,f in (('/*DATA*/','data.js'),('/*ENGINE*/','engine.js')):
    assert tag in t; t=t.replace(tag,open(os.path.join(R,'tools','render',f),encoding='utf-8').read().replace('</script>','<\\/script>'))
open(os.path.join(R,'prototype','index.html'),'w',encoding='utf-8').write(t);print(len(t),'bytes')
