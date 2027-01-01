# Local streets, paths and the floodlit lines, added to scene.json (width, x0, y0, x1, y1 ... in metres)
import json,numpy as np,math
from surface import ll
from encode import OUT
S=json.load(open(OUT+'scene.json')); D=json.load(open('osm/local.json')); w=np.array([x[:2] for x in S['w']])
W={'trunk':7.6,'secondary':7.,'tertiary':6.,'residential':5.4,'unclassified':5.4,'service':4.6,'footway':2.2,'steps':1.8,'track':2.6}
near=lambda x,y,r:np.hypot(w[:,0]-x,w[:,1]-y).min()<r
def simp(p,e=.6): # Douglas-Peucker
    if len(p)<3: return p
    a,b=np.array(p[0]),np.array(p[-1]); q=np.array(p[1:-1]); d=b-a; l=np.hypot(*d); k=np.abs(d[0]*(q[:,1]-a[1])-d[1]*(q[:,0]-a[0]))/l if l>1e-6 else np.hypot(*(q-a).T); i=int(k.argmax())
    return [p[0],p[-1]] if k[i]<e else simp(p[:i+2],e)[:-1]+simp(p[i+1:],e)
out=[]
for r in D['roads']:
    c=r['c']; fl=r['fl']
    if c not in W or 'is_tunnel' in fl: continue
    if 'is_under_construction' in fl and not (c in('trunk','secondary') and 'is_link' in fl and all(-1150<p[0]<0 and -4850<p[1]<-4250 for p in r['p'])): continue
    if c=='trunk' and 'is_link' not in fl: continue # the main road is in the relief already
    R={'track':45,'footway':70,'steps':70}.get(c,260); run=[]
    for p in r['p']+[None]:
        ok=p is not None and abs(p[0])<6100 and abs(p[1])<6100 and near(p[0],p[1],R)
        if ok: run.append([float(p[0]),float(p[1])])
        else:
            if len(run)>1: out.append([W[c]]+[round(v,1) for q in simp(run) for v in q])
            run=[]
S['way']=out
RL=json.load(open('/home/user/gudauri-ski-trip/site/data/runs-and-lifts.json')); NR=json.load(open('/home/user/gudauri-ski-trip/site/data/new-routes.json'))
S['lit']=[[round(float(v),1) for q in simp([list(map(float,p)) for p in ll(g)]) for v in q] for g in [s['g'] for p in RL['pistes'] if 'yes' in (p.get('lit') or []) for s in p['segs']]+[l['g'] for l in NR['litLines']]]
json.dump(S,open(OUT+'scene.json','w'),separators=(',',':')); import os; print('ways',len(out),sum(len(o)//2 for o in out),'points; lit',[len(l)//2 for l in S['lit']],os.path.getsize(OUT+'scene.json'))
