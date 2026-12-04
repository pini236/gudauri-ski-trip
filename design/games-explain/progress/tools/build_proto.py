#!/usr/bin/env python3
"""Builds the progress-display test copy of the explaining game: design/games-explain/prototype-progress/index.html.
prototype-progress/src/{style.css,prog.css,body.html,sound.js,app.js,prog.js,shots.js} + ../content/*.json -> one self-contained page.
Usage: python3 design/games-explain/progress/tools/build_proto.py [--publish <fragment path>]"""
import os,sys,json
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')
rd=lambda *p:open(os.path.join(R,*p),encoding='utf-8').read()
packs=json.loads(rd('content','packs.json'));night=json.loads(rd('content','night.json'))
for k in ('note',):packs.pop(k,None);night.pop(k,None)
night.pop('names',None)
S=lambda f:rd('prototype-progress','src',f)
body=S('body.html')
data='const PACKS=%s,NIGHT=%s;'%tuple(json.dumps(x,ensure_ascii=False,separators=(',',':')) for x in (packs,night))
app=S('app.js').replace('/*PROG*/',S('prog.js')).replace('/*SHOTS*/',S('shots.js'))
js=data+'\n'+S('sound.js')+'\n'+app
assert '</script' not in js
html='''<!doctype html>
<html lang="he" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover,user-scalable=no">
<title>תצוגות ההתקדמות באליאס</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Rubik:wght@400;500;700;800;900&family=Suez+One&display=swap">
<style>
%s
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
'''%(S('style.css'),S('prog.css'),body,js)
open(os.path.join(R,'prototype-progress','index.html'),'w',encoding='utf-8').write(html);print(len(html)//1024,'KB')
if '--publish' in sys.argv:
    frag=html.split('<head>')[1].replace('</head>\n<body>','').replace('</body>\n</html>\n','')
    frag='\n'.join(l for l in frag.split('\n') if not l.startswith('<meta '))
    open(sys.argv[sys.argv.index('--publish')+1],'w',encoding='utf-8').write(frag);print('fragment written')
