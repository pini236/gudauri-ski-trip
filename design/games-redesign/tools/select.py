#!/usr/bin/env python3
"""The run-select screen: the five game runs on the app's own painted mountain (hero view of
design/redesign/tools/peak.py), projected with the picture's own formula. Writes render/select.js."""
import os,sys,json
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.join(HERE,'..','..','redesign','tools'))
import peak
V=peak.load('hero');out={}
for key in ('Pirveli','Kikilo 1','Tatra 2','Sadzele 3','Sadzele 1'):
    p=peak.find(key);ds=[];pts=[]
    for s in p['segs']:
        x,y,vis,z,q=peak.project(V,s)
        for ch in peak.chunks(x,y,vis): ds.append(peak.pathd(ch))
        pts+=[(float(a),float(b),float(c)) for a,b,c,v in zip(x,y,z,vis) if v]
    top=max(pts,key=lambda t:t[2]);bot=min(pts,key=lambda t:t[2])
    out[key]=dict(d=ds,top=[round(top[0],1),round(top[1],1)],bot=[round(bot[0],1),round(bot[1],1)],color=p['color'])
    print(key,len(ds),'chunks, top',out[key]['top'],'bottom',out[key]['bot'])
open(os.path.join(HERE,'render','select.js'),'w').write('window.GSEL='+json.dumps(dict(W=V['W'],H=V['H'],runs=out),separators=(',',':'))+';\n')
