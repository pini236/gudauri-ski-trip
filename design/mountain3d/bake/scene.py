# Runs, lifts with towers and hanging cables, buildings, traffic: one small file in local metres
import json,numpy as np,cv2,math
from surface import ll,px,R,N
from encode import OUT
RL=json.load(open('/home/user/gudauri-ski-trip/site/data/runs-and-lifts.json')); D=json.load(open('osm/local.json')); B=json.load(open('out/buildings.json'))
h0=np.load('out/core_h.npy'); h1=np.load('out/mid_h.npy')
def samp(a,x,y,x0,y1,r): u=np.clip((np.asarray(x)-x0)/r-.5,0,a.shape[1]-1.001); v=np.clip((y1-np.asarray(y))/r-.5,0,a.shape[0]-1.001); i=u.astype(int); j=v.astype(int); f=u-i; g=v-j; return (a[j,i]*(1-f)+a[j,i+1]*f)*(1-g)+(a[j+1,i]*(1-f)+a[j+1,i+1]*f)*g
def Z(x,y): x=np.asarray(x,float); y=np.asarray(y,float); c=(np.abs(x)<6050)&(np.abs(y)<6050); return np.where(c,samp(h0,np.clip(x,-6100,6100),np.clip(y,-6100,6100),-6144,6144,3.),samp(h1,x,y,-20480,24480,10.))
def re(p,n): # resample to n equal steps
    p=np.asarray(p,float); s=np.r_[0,np.cumsum(np.hypot(*np.diff(p[:,:2],axis=0).T))]; t=np.linspace(0,s[-1],n); return np.stack([np.interp(t,s,p[:,k]) for k in range(p.shape[1])],1),s[-1]
sun0=np.load('out/core_sun.npy',mmap_mode='r'); sun1=np.load('out/mid_sun.npy',mmap_mode='r')
def lit(x,y): # minutes 485..1094 x points
    x=np.asarray(x); y=np.asarray(y); c=(np.abs(x)<6100)&(np.abs(y)<6100); i0=np.clip(((6144-y)/3).astype(int),0,4095); j0=np.clip(((x+6144)/3).astype(int),0,4095); i1=np.clip(((24480-y)/10).astype(int),0,4095); j1=np.clip(((x+20480)/10).astype(int),0,4095); v=np.where(c,np.array(sun0[:,i0,j0]),np.array(sun1[:,i1,j1])); t=np.arange(485,1095)[:,None]; return ((t>=v[0])&(t<=v[1]))|((t>=v[2])&(t<=v[3]))
runs=[]; W={'green':19,'blue':18,'red':16,'black':12}
for p in RL['pistes']:
    segs=[]
    for s in p['segs']:
        q=ll(s['g'])
        if s.get('area') or len(q)<2: continue
        a,L=re(q,max(4,int(np.hypot(*np.diff(q,axis=0).T).sum()/12)))
        if L<120: continue
        z=Z(a[:,0],a[:,1]); a=a if z[0]>=z[-1] else a[::-1]; segs.append((a,L))
    if not segs: continue
    P=np.concatenate([a for a,_ in segs]); z=Z(P[:,0],P[:,1]); l=lit(P[:,0],P[:,1]).mean(1); on=np.flatnonzero(l>.55); on=[int(on[0]+485),int(on[-1]+485)] if len(on) else None
    runs.append(dict(k=p['key'],n=p['name'] or '',c=p['color'],L=int(p['len'] or sum(L for _,L in segs)),drop=int(round(z.max()-z.min())),sun=on,w=W[p['color']]*(.5 if p.get('kind')=='ski-way' else 1),p=[a.round(1).tolist() for a,_ in segs]))
for r in runs: print(r['k'],r['c'],r['L'],r['drop'],r['sun'] and ['%d:%02d'%divmod(t,60) for t in r['sun']])
print({i['c'] for i in D['inf']}); py=np.array([i['p'][0] for i in D['inf'] if i['c']=='pylon']); print('pylons',len(py))
lifts=[]
for l in RL['lifts']:
    q=ll(l['g']); q=q if Z(*q[0])<=Z(*q[-1]) else q[::-1]; s=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]; L=s[-1]
    if L<250: continue
    g=l['kind']=='gondola'; ch=l['kind']=='chair_lift'
    # towers: mapped ones near the line, gaps filled at the usual spacing, and more where the ground bulges
    t=[]; u=np.linspace(0,L,int(L/4)+2); X=np.interp(u,s,q[:,0]); Y=np.interp(u,s,q[:,1]); z=Z(X,Y)
    if len(py):
        d=np.hypot(X[:,None]-py[:,0],Y[:,None]-py[:,1]); k=np.flatnonzero(d.min(0)<16); t=sorted(float(u[d[:,i].argmin()]) for i in k)
    t=[x for x in t if 12<x<L-12]; T=[8.]+t+[L-8.]; full=[T[0]]; sp=170. if g else 120. if ch else 90.
    for b in T[1:]:
        a=full[-1]; n=int(round((b-a)/sp)) if (b-a)>sp*1.5 else 1
        full+= [a+(b-a)*k/n for k in range(1,n)]+[b]
    T=np.array(full); tz=np.interp(T,u,z); hh=np.full(len(T),13. if g else 11. if ch else 6.); hh[0]=hh[-1]=7.5 if (g or ch) else 4.
    for it in range(60): # raise towers until the hanging rope clears the snow
        rope=np.empty_like(u); bad=False
        for a in range(len(T)-1):
            m=(u>=T[a])&(u<=T[a+1]); f=(u[m]-T[a])/(T[a+1]-T[a]); S=T[a+1]-T[a]; rope[m]=(tz[a]+hh[a])*(1-f)+(tz[a+1]+hh[a+1])*f-.022*S*4*f*(1-f); c=(rope[m]-z[m]); lim=(7. if g else 6. if ch else 2.); 
            if c[2:-2].size and c[2:-2].min()<lim and S>30:
                bad=True; hh[a]=min(hh[a]+(1. if a>0 else .3),32); hh[a+1]=min(hh[a+1]+(1. if a+1<len(T)-1 else .3),32)
        if not bad: break
    rope[u<T[0]]=rope[u>=T[0]][0]; rope[u>T[-1]]=rope[u<=T[-1]][-1]; m=max(int(L/12),16); P,_=re(np.c_[X,Y,rope],m)
    lifts.append(dict(n=l['name'] or '',k='g' if g else 'c' if ch else 'd',L=int(L),v=6. if g else 5. if ch else 2.5,sp=62. if g else 34. if ch else 24.,p=P.round(1).tolist(),t=[[round(float(np.interp(a,s,q[:,0])),1),round(float(np.interp(a,s,q[:,1])),1),round(float(b),1),round(float(c),1)] for a,b,c in zip(T,tz,hh)])); print(l['name'],l['kind'],int(L),'towers',len(T),'mapped',len(t),'max h',hh.max().round(1))
bl=[]
for b in B:
    p=np.array(b['p']); z=Z(p[:,0],p[:,1]); bl.append([p.round(1).tolist(),round(float(z.min()),1),round(float(z.mean()),1),b['h'],b['rh'],b['s']])
road=[]
for r in D['roads']:
    if r['c']!='trunk' : continue
    q=np.array(r['p']); L=np.hypot(*np.diff(q,axis=0).T).sum() if len(q)>1 else 0
    if L<300 or np.abs(q[:,0]).max()>14000 or q[:,1].min()<-15000 or q[:,1].max()>18000 or 'is_tunnel' in r['fl']: continue
    a,_=re(q,max(6,int(L/14))); road.append(a.round(1).tolist())
# street lamps in the villages
lamp=[]; cen=np.array([np.mean(b['p'],0) for b in B])
for r in D['roads']:
    if r['c'] not in('trunk','residential','service','unclassified','tertiary','secondary'): continue
    q=np.array(r['p']); L=np.hypot(*np.diff(q,axis=0).T).sum() if len(q)>1 else 0
    if L<30: continue
    a,_=re(q,max(2,int(L/(38 if r['c']!='trunk' else 45)))); 
    for x,y in a:
        if abs(x)<6000 and abs(y)<6000 and (np.hypot(cen[:,0]-x,cen[:,1]-y)<48).sum()>=1: lamp.append([round(float(x),1),round(float(y),1)])
print('buildings',len(bl),'roads',len(road),sum(len(r) for r in road)*14/1000,'km lamps',len(lamp))
ST={k:[v['wall'],v['upper'],v['bal'],v['base']] for k,v in json.load(open('/home/user/gudauri-ski-trip/site/data/buildings.json'))['styles'].items()}; print(ST.keys())
json.dump(dict(runs=runs,lifts=lifts,b=bl,st=ST,road=road,lamp=lamp),open(OUT+'scene.json','w'),separators=(',',':')); import os; print(os.path.getsize(OUT+'scene.json')/1e6,'MB')
