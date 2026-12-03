#!/usr/bin/env python3
"""Local look at the boards: writes each project/*.dc.html as a plain page (its <x-dc> body, g.css, the
uploaded pictures swapped for the files in assets/) into a folder. Usage: preview.py <out dir> [board ...]"""
import os,re,sys,json
HERE=os.path.dirname(os.path.abspath(__file__));R=os.path.join(HERE,'..');A=json.load(open(os.path.join(R,'assets.json')))['map']
inv={v:k for k,v in A.items()};out=sys.argv[1];os.makedirs(out,exist_ok=True)
font=os.path.abspath(os.path.join(R,'..','..','app/android/app/src/main/res/font'))
for f in sorted(os.listdir(os.path.join(R,'project'))):
    if not f.endswith('.dc.html') or (len(sys.argv)>2 and f[:-8] not in sys.argv[2:]):continue
    s=open(os.path.join(R,'project',f),encoding='utf-8').read();body=re.search(r'<x-dc>(.*)</x-dc>',s,re.S).group(1)
    body=re.sub(r'<helmet>.*?</helmet>','',body,flags=re.S)
    body=re.sub(r'/_blob/([0-9a-f]{32})',lambda m:'file://'+os.path.abspath(os.path.join(R,'assets',inv[m.group(1)]+'.jpg')),body)
    css=open(os.path.join(R,'project','g.css'),encoding='utf-8').read()
    open(os.path.join(out,f[:-8]+'.html'),'w',encoding='utf-8').write('<!doctype html><meta charset="utf-8"><style>@font-face{font-family:Heebo;src:url(file://%s/heebo.ttf);font-weight:100 900}@font-face{font-family:"Noto Sans Georgian";src:url(file://%s/noto_sans_georgian.ttf);font-weight:100 900}body{margin:0}%s</style>%s'%(font,font,css,body))
