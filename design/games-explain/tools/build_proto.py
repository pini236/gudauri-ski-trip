#!/usr/bin/env python3
"""Builds the playable design prototype of the explaining game into one self-contained page.
prototype/src/{style.css,body.html,sound.js,app.js,shots.js} + content/*.json (no pictures: the look is CSS and inline SVG)
-> prototype/index.html (published as its own private artifact; a design reference, not the build, not linked from the site).
Usage: python3 design/games-explain/tools/build_proto.py [--publish <fragment path>]"""
import os,sys,json
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
rd=lambda *p:open(os.path.join(R,*p),encoding='utf-8').read()
packs=json.loads(rd('content','packs.json'));night=json.loads(rd('content','night.json'))
for k in ('note',):packs.pop(k,None);night.pop(k,None)
night.pop('names',None)
body=rd('prototype','src','body.html')
data='const PACKS=%s,NIGHT=%s;'%tuple(json.dumps(x,ensure_ascii=False,separators=(',',':')) for x in (packs,night))
js=data+'\n'+rd('prototype','src','sound.js')+'\n'+rd('prototype','src','app.js').replace('/*SHOTS*/',rd('prototype','src','shots.js'))
html='''<!doctype html>
<html lang="he" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover,user-scalable=no">
<title>אב־טיפוס אליאס</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Rubik:wght@400;500;700;800;900&family=Suez+One&display=swap">
<style>
%s
</style>
</head>
<body>
%s
<script>
%s
</script>
</body>
</html>
'''%(rd('prototype','src','style.css'),body,js.replace('</script>','<\\/script>'))
open(os.path.join(R,'prototype','index.html'),'w',encoding='utf-8').write(html);print(len(html)//1024,'KB')
# --publish <path>: the same page as a fragment for the Artifact tool (it wraps the file in its own skeleton)
if '--publish' in sys.argv:
    frag=html.split('<head>')[1].replace('</head>\n<body>','').replace('</body>\n</html>\n','')
    frag='\n'.join(l for l in frag.split('\n') if not l.startswith('<meta '))
    open(sys.argv[sys.argv.index('--publish')+1],'w',encoding='utf-8').write(frag);print('fragment written')
