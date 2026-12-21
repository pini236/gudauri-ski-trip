"""Builds the binary inputs of the film from the site's own data (nothing invented):
gen/height.f32   elevation model, 40 m grid upsampled (Catmull-Rom) + small fractal relief away from the runs (look only)
gen/runs.f32     distance field of the real run lines: distance, metres along the run (RG)
gen/runsid.u8    colour index of the nearest run
gen/meta.json    grids, lifts, the chosen run"""
import json,base64,math,os,numpy as np
from PIL import Image, ImageFilter
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..');G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'gen');os.makedirs(G,exist_ok=True)
t=json.load(open(R+'/site/data/terrain.json'));d=t['dem'];r=json.load(open(R+'/site/data/runs-and-lifts.json'))
H=np.frombuffer(base64.b64decode(d['b64']),dtype='<i2').reshape(d['ny'],d['nx']).astype(np.float64)
W,Hh=1900,2004
def up(a,n,ax):
    a=np.moveaxis(a,ax,0);m=a.shape[0];x=np.linspace(0,m-1,n);i=np.floor(x).astype(int);f=(x-i)[:,None]
    g=lambda k:a[np.clip(i+k,0,m-1)]
    o=.5*(2*g(0)+(g(1)-g(-1))*f+(2*g(-1)-5*g(0)+4*g(1)-g(2))*f*f+(-g(-1)+3*g(0)-3*g(1)+g(2))*f**3)
    return np.moveaxis(o,0,ax)
h=up(up(H,W,1),Hh,0)
# light smoothing of the integer steps of the model
k=np.array([1,4,6,4,1])/16
for ax in(0,1):
    p=np.pad(h,[(2,2) if a==ax else (0,0) for a in(0,1)],mode='edge');h=sum(k[i]*np.take(p,range(i,i+h.shape[ax]),axis=ax) for i in range(5))
xs=np.linspace(d['x0'],d['x1'],W);ys=np.linspace(d['y0'],d['y1'],Hh)
lat0,lon0=t['proj']['lat0'],t['proj']['lon0'];MX=111320*math.cos(math.radians(lat0));MY=110574*1.0045
xy=lambda p:((p[1]-lon0)*MX,(lat0-p[0])*MY)
def hs(x,y):
    fx=(x-d['x0'])/(d['x1']-d['x0'])*(W-1);fy=(y-d['y0'])/(d['y1']-d['y0'])*(Hh-1);i,j=int(fx),int(fy);a,b=fx-i,fy-j
    return (h[j,i]*(1-a)+h[j,i+1]*a)*(1-b)+(h[j+1,i]*(1-a)+h[j+1,i+1]*a)*b
# run field, 4 m
bx0,by0,bx1,by1=-2600,-2700,3000,5700;FW,FH=1400,2100
fx=np.linspace(bx0,bx1,FW);fy=np.linspace(by0,by1,FH)
D=np.full((FH,FW),1e3,np.float32);S=np.zeros((FH,FW),np.float32);C=np.zeros((FH,FW),np.uint8)
ci={'green':1,'blue':2,'red':3,'black':4};hero=[];HERO='Tatra 2'
for p in r['pistes']:
    if not p['named']: continue
    s0=0
    for sg in p['segs']:
        if sg['area']: continue
        pts=[xy(q) for q in sg['g']]
        if hs(*pts[0])<hs(*pts[-1]): pts=pts[::-1]
        if p['key']==HERO: hero+=pts
        for (ax,ay),(cx,cy) in zip(pts,pts[1:]):
            L=math.hypot(cx-ax,cy-ay)
            if L<.01: continue
            m=170;i0,i1=np.searchsorted(fx,[min(ax,cx)-m,max(ax,cx)+m]);j0,j1=np.searchsorted(fy,[min(ay,cy)-m,max(ay,cy)+m])
            X,Y=np.meshgrid(fx[i0:i1],fy[j0:j1]);u=np.clip(((X-ax)*(cx-ax)+(Y-ay)*(cy-ay))/L**2,0,1)
            dd=np.hypot(X-ax-u*(cx-ax),Y-ay-u*(cy-ay));w=dd<D[j0:j1,i0:i1]
            D[j0:j1,i0:i1][w]=dd[w];S[j0:j1,i0:i1][w]=(s0+u*L)[w];C[j0:j1,i0:i1][w]=ci[p['color']]
            s0+=L
# fractal relief, away from the groomed corridors
rng=np.random.default_rng(7)
def noise(cell):
    n=(int(Hh/cell)+3,int(W/cell)+3);im=Image.fromarray(rng.random(n).astype(np.float32));return np.asarray(im.resize((W,Hh),Image.BICUBIC))-.5
f=sum((1-abs(2*noise(c)))*a for c,a in((40,1),(20,.55),(10,.3),(5,.17)));f-=f.mean()
gy,gx=np.gradient(h,ys[1]-ys[0],xs[1]-xs[0]);sl=np.hypot(gx,gy)
gi=np.clip(np.searchsorted(fx,xs),0,FW-1);gj=np.clip(np.searchsorted(fy,ys),0,FH-1);near=D[np.ix_(gj,gi)]
near=np.where((ys[:,None]<by0)|(ys[:,None]>by1)|(xs[None]<bx0)|(xs[None]>bx1),1e3,near)
amp=np.clip((sl-.18)/.5,0,1)*26+4
h2=h+f*amp*np.clip((near-40)/110,0,1)
h2.astype('<f4').tofile(G+'/height.f32');np.stack([D,S],-1).astype('<f4').tofile(G+'/runs.f32');C.tofile(G+'/runsid.u8')
lifts=[]
for l in r['lifts']:
    if l['kind'] not in('gondola','chair_lift') or l['name'] in('Khada','Snow Park'): continue
    lifts.append({'name':l['name'],'kind':l['kind'],'p':[xy(q) for q in l['g']]})
json.dump({'W':W,'H':Hh,'x0':d['x0'],'x1':d['x1'],'y0':d['y0'],'y1':d['y1'],'FW':FW,'FH':FH,'fx0':bx0,'fx1':bx1,'fy0':by0,'fy1':by1,'lifts':lifts,'hero':hero,'peaks':t['peaks']},open(G+'/meta.json','w'))
print('hero',len(hero),[(round(x),round(y),round(hs(x,y))) for x,y in hero[::6]],'gap max',max(math.dist(a,b) for a,b in zip(hero,hero[1:])))
