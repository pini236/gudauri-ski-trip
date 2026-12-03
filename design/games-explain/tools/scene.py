#!/usr/bin/env python3
"""The pictures and the real geometry the explaining game's design uses, from the repo's own data only.

  * the app's painted mountain (design/redesign/tools/peak.py, hero view) in the four lights of an evening:
    after (the round starts), sunset (the clock runs out), blue (time is up), night (the cable and the winner);
  * the ridge line of that picture (the first ground pixel of every column), so a sun drawn behind it sets
    behind the real ridge;
  * the climb: the real chain of lifts Pirveli -> Soliko -> Kudebi, projected on the same picture, with the two
    junction stations and the altitudes from the elevation model.

Writes design/games-explain/assets/mtn-<light>.jpg and tools/scene.json. Needs numpy and Pillow; about a minute.
Usage: python3 design/games-explain/tools/scene.py"""
import os,sys,json
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));R=os.path.join(HERE,'..')
sys.path.insert(0,os.path.abspath(os.path.join(R,'..','redesign','tools')))
import peak
from mountain import elev
A=os.path.join(R,'assets');os.makedirs(A,exist_ok=True)
V=None
for li in ('after','sunset','blue','night'):
    V,im=peak.render('hero',li)
    im.save(os.path.join(A,'mtn-%s.jpg'%li),quality=84,subsampling=1);print(li,im.size)
dep,kd=V['dep'],V['kd']
# ridge: per screen x (points), the y of the first ground pixel
ridge=[]
for x in range(0,V['W']+1,3):
    j=min(int(x*kd),dep.shape[1]-1);col=dep[:,j]>=0;y=int(np.argmax(col)) if col.any() else dep.shape[0]
    ridge.append([x,round(y/kd,1)])
chain=[]
for name in ('Pirveli','Soliko','Kudebi'):
    l=peak.flift(name);b,t=peak.lift_ends(l);pts=l['pts'] if l['pts'][0]==b else l['pts'][::-1]
    x,y,vis,z,q=peak.project(V,pts,lift=11)
    n=len(x);step=max(1,n//40)
    idx=list(range(0,n,step));idx=idx if idx[-1]==n-1 else idx+[n-1]
    chain.append(dict(name=name,kind=l['kind'],len=l.get('len'),bottom=round(float(z[0])),top=round(float(z[-1])),
                      pts=[[round(float(x[i]),1),round(float(y[i]),1)] for i in idx],hidden=int((~vis).sum()),n=n))
    print(name,round(float(z[0])),round(float(z[-1])),'hidden',int((~vis).sum()),'of',n,[round(float(x[0])),round(float(y[0]))],[round(float(x[-1])),round(float(y[-1]))])
json.dump(dict(note='Real data: ridge = first ground pixel per column of the hero picture; chain = the lifts projected on it; altitudes from site/data/terrain.json.',
               W=V['W'],H=V['H'],ridge=ridge,chain=chain),open(os.path.join(HERE,'scene.json'),'w'),ensure_ascii=False)
print('ridge y min/max',min(r[1] for r in ridge),max(r[1] for r in ridge))
