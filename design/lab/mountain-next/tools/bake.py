#!/usr/bin/env python3
"""Bakes the mountain-next data. Real: heights (site/data/terrain.json; open Terrain Tiles on AWS outside it), runs, lifts,
buildings, roads. Drawn: the fine relief (erode.cpp, a high-pass of at most about 20 m, almost none on the runs) and the rock.
Run: WORK=<scratch dir> python3 tools/bake.py"""
import json, math, os, base64, subprocess, urllib.request
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.join(H,'../../../..'); OUT=os.path.join(H,'../data'); W=os.environ['WORK']; os.makedirs(W,exist_ok=True)
J=lambda f:json.load(open(os.path.join(ROOT,'site/data',f)))
T=J('terrain.json'); R=J('runs-and-lifts.json'); B=J('buildings.json'); NR=J('new-routes.json')
la0,lo0=T['proj']['lat0'],T['proj']['lon0']; KX=111320*math.cos(math.radians(la0)); KY=111320
XZ=lambda p:((p[1]-lo0)*KX,-(p[0]-la0)*KY)
d=T['dem']; dem=np.frombuffer(base64.b64decode(d['b64']),'<i2').reshape(d['ny'],d['nx']).astype(np.float64)
def cubic(a,fx,fy):
    x=np.clip(np.floor(fx).astype(int),0,a.shape[1]-1); y=np.clip(np.floor(fy).astype(int),0,a.shape[0]-1); u=fx-x; v=fy-y
    # B-spline: smooth curvature, no steps from whole-metre heights
    w=lambda t:[(1-t)**3/6,(3*t**3-6*t**2+4)/6,(-3*t**3+3*t**2+3*t+1)/6,t**3/6]
    wu,wv=w(u),w(v); o=0
    for j in range(4):
        for i in range(4): o=o+wv[j]*wu[i]*a[np.clip(y+j-1,0,a.shape[0]-1),np.clip(x+i-1,0,a.shape[1]-1)]
    return o
def model(x,z): return cubic(dem,(x-d['x0'])/(d['x1']-d['x0'])*(d['nx']-1),(z-d['y0'])/(d['y1']-d['y0'])*(d['ny']-1))
def tiles(x,z,Z):
    lon=lo0+x/KX; la=np.radians(la0-z/KY); n=2**Z*256
    fx=(lon+180)/360*n-.5; fy=(1-np.log(np.tan(la)+1/np.cos(la))/math.pi)/2*n-.5
    a0,b0,a1,b1=int(fx.min())//256,int(fy.min())//256,int(fx.max()+2)//256,int(fy.max()+2)//256
    big=np.zeros(((b1-b0+1)*256,(a1-a0+1)*256),np.float32)
    def get(t):
        f=f'{W}/t{Z}_{t[0]}_{t[1]}.png'
        if not os.path.exists(f): open(f,'wb').write(urllib.request.urlopen(f'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{Z}/{t[0]}/{t[1]}.png',timeout=60).read())
        q=np.asarray(Image.open(f).convert('RGB')).astype(np.float32); big[(t[1]-b0)*256:(t[1]-b0+1)*256,(t[0]-a0)*256:(t[0]-a0+1)*256]=q[...,0]*256+q[...,1]+q[...,2]/256-32768
    with ThreadPoolExecutor(8) as ex: list(ex.map(get,[(i,j) for i in range(a0,a1+1) for j in range(b0,b1+1)]))
    return cubic(big,fx-a0*256,fy-b0*256)
N,CELL=2048,8.; CX,CZ=-410.,0.; X0=CX-N*CELL/2; Z0=CZ-N*CELL/2
FN,FS=1024,96000.; FX0=CX-FS/2; FZ0=CZ-FS/2; FC=FS/FN
gx,gz=np.meshgrid(FX0+(np.arange(FN)+.5)*FC,FZ0+(np.arange(FN)+.5)*FC)
far=tiles(gx,gz,11).astype(np.float32)
x,z=np.meshgrid(X0+(np.arange(N)+.5)*CELL,Z0+(np.arange(N)+.5)*CELL)
o=np.maximum.reduce([d['x0']-x,x-d['x1'],d['y0']-z,z-d['y1']]); ss=lambda a,b,t:(lambda k:k*k*(3-2*k))(np.clip((t-a)/(b-a),0,1))
k=ss(-500,-40,o); h=model(x,z)*(1-k)+tiles(x,z,12)*k
def bil(a,fx,fy):
    fx=np.clip(fx,0,a.shape[1]-1.001);fy=np.clip(fy,0,a.shape[0]-1.001);i=fx.astype(int);j=fy.astype(int);u=fx-i;v=fy-j
    return (a[j,i]*(1-u)+a[j,i+1]*u)*(1-v)+(a[j+1,i]*(1-u)+a[j+1,i+1]*u)*v
ed=np.minimum.reduce([x-X0,X0+N*CELL-x,z-Z0,Z0+N*CELL-z]); k=1-ss(40,700,ed)
h=h*(1-k)+bil(far,(x-FX0)/FC-.5,(z-FZ0)/FC-.5)*k
# distance to a set of polylines, up to lim metres
def dist(lines,lim):
    D=np.full((N,N),lim,np.float32)
    for L in lines:
        for (ax,az),(bx,bz) in zip(L,L[1:]):
            i0,i1=int((min(ax,bx)-lim-X0)/CELL),int((max(ax,bx)+lim-X0)/CELL)+2; j0,j1=int((min(az,bz)-lim-Z0)/CELL),int((max(az,bz)+lim-Z0)/CELL)+2
            i0,j0=max(i0,0),max(j0,0); sx,sz=x[j0:j1,i0:i1],z[j0:j1,i0:i1]
            if not sx.size: continue
            vx,vz=bx-ax,bz-az; t=np.clip(((sx-ax)*vx+(sz-az)*vz)/(vx*vx+vz*vz+1e-9),0,1); D[j0:j1,i0:i1]=np.minimum(D[j0:j1,i0:i1],np.hypot(sx-ax-t*vx,sz-az-t*vz))
    return D
runs=[]
for p in R['pistes']:
    for s in p['segs']: runs.append((p,s.get('area'),[XZ(q) for q in s['g']]))
Dr=dist([r[2] for r in runs],64)
pr=lambda a:[(a[i],a[i+1]) for i in range(0,len(a)-1,2)]
roads=[(r[0],pr(r[1])) for r in T['env']['roads']]+[(1,[tuple(q) for q in r['p']]) for r in B['roads']]
Drd=dist([r[1] for r in roads],24)
bc=[tuple(np.mean(b['p'],0)) for b in B['b']]; Db=dist([[c,(c[0]+1,c[1])] for c in bc],64)
prot=np.maximum.reduce([1-ss(22,60,Dr),1-ss(6,20,Drd),1-ss(30,60,Db)]).astype(np.float32)
h.astype(np.float32).tofile(W+'/h.f32'); prot.tofile(W+'/prot.f32')
subprocess.check_call(['g++','-O3','-march=native','-pthread','-o',W+'/erode',H+'/erode.cpp']); print(subprocess.check_output([W+'/erode',str(N)],cwd=W).decode())
hd=np.fromfile(W+'/hd.f32',np.float32).reshape(N,N); ao=np.fromfile(W+'/ao.f32',np.float32).reshape(N,N)
gz_,gx_=np.gradient(hd,CELL); bz_,bx_=np.gradient(h,CELL)
sl=np.degrees(np.arctan(np.hypot(gx_,gz_))); sb=np.degrees(np.arctan(np.hypot(bx_,bz_)))
def blur(a,r):
    for ax in (0,1,0,1):
        c=np.cumsum(np.pad(a,[(r+1,r) if i==ax else (0,0) for i in (0,1)],'edge'),ax,dtype=np.float64); a=(np.take(c,range(2*r+1,c.shape[ax]),ax)-np.take(c,range(0,c.shape[ax]-2*r-1),ax))/(2*r+1)
    return a
conv=np.clip((hd-blur(hd,4))/7,-1,1)          # wind bares the ribs, snow stays in the gullies
rock=np.clip(.5+(.55*sl+.45*sb-35.5)/22+conv*.42,0,1)*(1-prot)
S=6.0; q8=lambda a:np.clip(np.round(a*255),0,255).astype(np.uint8)
nm=np.stack([q8(.5+np.arctan(gx_)/math.pi),q8(.5+np.arctan(gz_)/math.pi),q8(ao)],-1); Image.fromarray(nm).save(OUT+'/normal.webp',quality=93,method=6)
Image.fromarray(np.stack([q8(rock),q8(np.clip(Dr/64,0,1)),q8(1-ss(2,9,Drd))],-1)).save(OUT+'/cover.webp',quality=90,method=6)
def png16(a,f):
    v=np.clip(np.round((a-0)*8),0,65535).astype(np.uint16); Image.fromarray(np.stack([v>>8,v&255,v*0],-1).astype(np.uint8)).save(f,optimize=True)
hs=(hd[::2,::2]+hd[1::2,::2]+hd[::2,1::2]+hd[1::2,1::2])/4; png16(hs,OUT+'/height.png'); png16(far,OUT+'/far.png')
# lines
hm=lambda p:round(float(model(np.array([p[0]]),np.array([p[1]]))[0]),1)
def res(L,st):
    o=[L[0]]
    for a,b in zip(L,L[1:]):
        n=max(1,int(math.hypot(b[0]-a[0],b[1]-a[1])/st+.5)); o+=[(a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n) for i in range(1,n+1)]
    return o
r1=lambda L:[round(c,1) for p in L for c in p]
RR=[]
for p in R['pistes']:
    G=[r1([XZ(q) for q in s['g']]) for s in p['segs'] if not s.get('area')]; A=[r1([XZ(q) for q in s['g']]) for s in p['segs'] if s.get('area')]
    hh=[hm(XZ(q)) for s in p['segs'] for q in s['g']]
    if G or A: RR.append(dict(drop=round(max(hh)-min(hh)),top=round(max(hh)),k=p['key'],n=p['name'],c=p['color'],len=p['len'],ref=p['refs'],lit='yes' in p['lit'],kind=p.get('kind'),g=G,a=A))
LL=[dict(n=l['name'],k=l['kind'],len=l['len'],dur=l.get('dur'),occ=l.get('occ'),rise=l.get('rise'),g=r1([XZ(q) for q in l['g']])) for l in R['lifts']]
hq=lambda c:round(float(hd[int((c[1]-Z0)/CELL),int((c[0]-X0)/CELL)]),1)
BB=[dict(p=r1(b['p']),h=b['h'],r=b.get('rh',0),s=b['look']) for b in B['b']]
# spindrift sources: the high crests
c2=hd-blur(hd,14); ys,xs=np.where((c2>np.percentile(c2,99.3))&(hd>2950)&(ed>1500)); rng=np.random.default_rng(3); I=rng.choice(len(ys),min(700,len(ys)),False)
crest=[[round(float(X0+(xs[i]+.5)*CELL),0),round(float(hd[ys[i],xs[i]]),0),round(float(Z0+(ys[i]+.5)*CELL),0)] for i in I]
kz=np.unravel_index(np.argmax(np.where(np.hypot(gx,gz+21000)<5000,far,0)),far.shape)
json.dump(dict(near=[X0,Z0,N*CELL],far=[FX0,FZ0,FS],runs=RR,lifts=LL,buildings=BB,styles={k:[v.get('base'),v.get('wall'),v.get('upper')] for k,v in B['styles'].items()},peaks=[[p['n'],p['ele'],p['x'],p['y']] for p in T['peaks'] if not p['pass']],
  kazbek=[round(float(gx[kz])),round(float(gz[kz])),round(float(far[kz]))],lit=[r1([tuple(q) if abs(q[0])>90 else XZ(q) for q in l['g']]) for l in NR['litLines']] if NR.get('litLines') and 'g' in NR['litLines'][0] else [],crest=crest),open(OUT+'/scene.json','w'),separators=(',',':'))
print({f:os.path.getsize(OUT+'/'+f)//1024 for f in os.listdir(OUT)},'kazbek',gx[kz],gz[kz],far[kz]); print(NR['litLines'][0].keys())
