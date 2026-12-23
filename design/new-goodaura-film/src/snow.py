# Height of the snow at any world point, already filtered to the size of the pixel that will see it
import numpy as np,numba as nb
from bake import vn,h2,DS,DD,D0,B,G
from scipy import ndimage as ni
PER=.029
class World: pass
def load():
    w=World(); r=np.load(B+'run.npz'); w.r={k:r[k] for k in r.files}
    w.C=np.stack([r['c'][:,0],r['c'][:,1],r['t'][:,0],r['t'][:,1],r['z'],r['tilt'],r['wl'],r['wr'],r['hl'],r['hr']],1).astype(np.float64)
    for k in 'HWO': setattr(w,k,np.load(B+k+'.npy',mmap_mode='r')); setattr(w,k+'o',np.load(B+k+'o.npy'))
    try: w.N=np.load(B+'near.npy'); w.I=np.load(B+'idx.npy')
    except Exception:
        h=np.load(G+'h10.npy'); y,x=np.mgrid[-2600:-4900:-2.5,-1000:1300:2.5]
        w.N=ni.map_coordinates(ni.spline_filter(h[1700:2200,1400:1850].astype(np.float64)),[(16000-y)/10-.5-1700,(x+16000)/10-.5-1400],order=3,prefilter=False).astype(np.float64)
        from scipy.spatial import cKDTree
        d,i=cKDTree(w.C[:,:2]).query(np.stack([x,y],-1)); w.I=np.where(d<75,i,-1).astype(np.int32); np.save(B+'near.npy',w.N); np.save(B+'idx.npy',w.I)
    return w
@nb.njit(fastmath=True)
def cub(a,x,y):
    u=(x+1000)/2.5; v=(-2600-y)/2.5; j=int(np.floor(u)); i=int(np.floor(v)); f=u-j; g=v-i
    if i<1 or j<1 or i>a.shape[0]-3 or j>a.shape[1]-3: return -1e9
    r=0.
    for m in range(-1,3):
        t=g-m; at=abs(t); wm=(1.5*at-2.5)*at*at+1 if at<1 else ((-.5*at+2.5)*at-4)*at+2
        q=0.
        for n in range(-1,3):
            s=abs(f-n); wn=(1.5*s-2.5)*s*s+1 if s<1 else ((-.5*s+2.5)*s-4)*s+2
            q+=wn*a[i+m,j+n]
        r+=wm*q
    return r
@nb.njit(fastmath=True)
def one(F,O,l,k,u,v):
    p,ns,nd=O[l,k,0],O[l,k,1],O[l,k,2]; u=u/(1<<l)-.5; v=v/(1<<k)-.5
    if u<0 or v<0 or u>=ns-1 or v>=nd-1: return 0.
    i=int(u); j=int(v); f=u-i; g=v-j; q=p+i*nd+j
    return float((F[q]*(1-g)+F[q+1]*g)*(1-f)+(F[q+nd]*(1-g)+F[q+nd+1]*g)*f)
@nb.njit(fastmath=True)
def rs(F,O,u,v,fu,fv):
    L,K=O.shape[0]-1,O.shape[1]-1
    a=min(max(np.log2(max(fu,1e-6)),0.),L-1e-3); b=min(max(np.log2(max(fv,1e-6)),0.),K-1e-3); l=int(a); k=int(b); a-=l; b-=k
    r=one(F,O,l,k,u,v)*(1-a)*(1-b)
    if a>0: r+=one(F,O,l+1,k,u,v)*a*(1-b)
    if b>0: r+=one(F,O,l,k+1,u,v)*(1-a)*b
    if a>0 and b>0: r+=one(F,O,l+1,k+1,u,v)*a*b
    return r
@nb.njit(fastmath=True)
def ss(a,b,x):
    t=min(1.,max(0.,(x-a)/(b-a))); return t*t*(3-2*t)
@nb.njit(fastmath=True)
def fd(f,lam): q=f/(lam*.55); return np.exp(-q*q) if q<3 else 0.
@nb.njit(fastmath=True)
def blobs(x,y,cell,k,dens):
    u=x/cell; v=y/cell; i=int(np.floor(u)); j=int(np.floor(v)); m=0.
    for a in range(-1,2):
        for b in range(-1,2):
            if h2(i+a,j+b,k)>dens: continue
            cx=i+a+.15+.7*h2(i+a,j+b,k+1); cy=j+b+.15+.7*h2(i+a,j+b,k+2); r=.28+.42*h2(i+a,j+b,k+3)
            dx=u-cx; dy=v-cy; th=6.28*h2(i+a,j+b,k+4); c=np.cos(th); s=np.sin(th); p=(dx*c+dy*s)/r; q=(dy*c-dx*s)/(r*(.6+.5*h2(i+a,j+b,k+5)))
            t=1-(p*p*p*p+q*q*q*q+.6*p*p*q*q)
            if t>0: 
                h=r*np.sqrt(np.sqrt(t))*(.75+.4*p*(h2(i+a,j+b,k+6)-.5))
                m=max(m,h)
    return m*cell
@nb.njit(fastmath=True)
def sd(C,I,x,y):
    i=int((-2600-y)/2.5+.5); j=int((x+1000)/2.5+.5)
    if i<0 or j<0 or i>=I.shape[0] or j>=I.shape[1] or I[i,j]<0: return -1.,1e9
    u=float(I[i,j]); n=C.shape[0]
    for _ in range(3):
        u=min(max(u,0.),n-1.001); k=int(u); f=u-k
        cx=C[k,0]*(1-f)+C[k+1,0]*f; cy=C[k,1]*(1-f)+C[k+1,1]*f; tx=C[k,2]*(1-f)+C[k+1,2]*f; ty=C[k,3]*(1-f)+C[k+1,3]*f
        u+=(x-cx)*tx+(y-cy)*ty
    return u,(x-cx)*(-ty)+(y-cy)*tx
@nb.njit(fastmath=True)
def ground(C,N,I,H,Ho,W,Wo,O,Oo,x,y,fr,ft,rx,ry):
    # returns height, tone. fr, ft: footprint along and across the view ray (rx,ry)
    f0=max(fr,ft)
    zn=cub(N,x,y); 
    if zn<-1e8: return zn,1.
    und=.16*vn(x/11,y/11,51)*fd(f0,11)+.05*vn(x/3.7+.3*y,y/3.7,52)*fd(f0,3.7)
    a=x*.5+y*.866; b=y*.5-x*.866
    crust=(.045*vn(a/1.1+vn(x/3,y/3,56),b/3.9,53)*(.5+.5*vn(x/17,y/17,57)))*fd(f0,1.1)+.012*vn(a/.21+vn(x/.7,y/.7,58),b/.62,54)*fd(f0,.21)*max(0.,vn(x/6,y/6,59)+.3)+.0022*vn(x/.028,y/.028,55)*fd(f0,.028)
    a=x*.60-y*.80; b=x*.80+y*.60; q=.5+.5*vn(x/60,y/60,45); q=min(1.,max(0.,q*1.7-.35))   # old traverses and wind lines
    st=0.; b1=b+2.2*vn(a/23,b/40,46)
    l1=vn(a/19,b1/1.5,47); st-=.10*max(0.,l1-.30)*fd(max(fr,ft),1.3)*q; l2=vn(a/31+9,b1/3.7,48); st+=.10*l2*fd(f0,3.4)*q; b2=x*.95+y*.31+3*vn(x/30,y/30,49); a2=y*.95-x*.31; st-=.16*max(0.,vn(a2/26,b2/2.1,44)-.45)*fd(f0,1.8)
    crust+=st
    s,d=sd(C,I,x,y)
    if d>1e8: return zn+und+crust+.25,.985
    u=min(max(s,0.),C.shape[0]-1.001); k=int(u); f=u-k
    P=C[k]*(1-f)+C[k+1]*f; z,tilt,wl,wr,hl,hr=P[4],P[5],P[6],P[7],P[8],P[9]
    fade=ss(-3,4,s)*ss(C.shape[0]-1,C.shape[0]-12,s)
    e=(d-wl) if d>0 else (-d-wr); hb=hl if d>0 else hr
    c=abs(rx*P[2]+ry*P[3]); q=np.sqrt(max(0.,1-c*c)); fs=c*fr+q*ft; fdd=q*fr+c*ft
    e2=e+.35*vn(s/2.3,d*.2+7,61)*fd(f0,2)+.12*vn(s/.6,d*.5,62)*fd(f0,.6)
    zp=z+tilt*min(max(d,-wr-3),wl+3)+.045*vn(s/6.5,d/5,63)*fd(f0,5)+.02*vn(s/2.1,d/2.6,64)*fd(f0,2)
    rough=1. if d>0 else .30
    # bank thrown up by the groomer
    crest=ss(-.15,.75,e2)*(1-.72*ss(.8,2.4,e2)); bank=hb*crest*(1+.45*vn(s/2.6,e*.6,65)*fd(f0,2)+.32*vn(s/.75,e*1.5,60)*fd(f0,.7))
    lvl=hb*.42*ss(.5,2.2,e2)
    ch=0.; m=ss(-.75,.1,e2)*(1-ss(1.5,2.9,e2))
    if m>0 and f0<.5:
        amp=m*rough*min(1.,hb*2.2)*(.35+.65*max(0.,vn(s/3.1,3.,66)+.55))
        if amp>0:
            wx=x+.05*vn(x*9,y*9,67); wy=y+.05*vn(x*9,y*9,68)
            ch=amp*(.95*blobs(wx,wy,.46,70,.55)*fd(f0,.3)+.85*blobs(wx+9,wy,.23,80,.6)*fd(f0,.15)+.8*blobs(wx,wy+7,.11,90,.6)*fd(f0,.07)+.012*vn(x*24,y*24,69)*fd(f0,.04))
    ins=1-ss(-.55,.0,e2); tone=1.
    zc=0.
    if ins>0:
        w=rs(W,Wo,s/DS/2,(d-D0)/DD/2,fs/DS/2,fdd/DD/2)/255.
        dp=d+.5*np.sin(s/57.)+.02*vn(s/3.,1.,71); g=dp/5.3; pn=np.floor(g); lat=(g-pn)*5.3; seam=min(lat,5.3-lat)
        ph=lat/PER; gi=int(np.floor(ph)); t=ph-gi; pr=np.sin(np.pi*t)**.6-.70
        brk=.80+.5*vn(s*1.1,gi*.37,72)+.55*vn(s*9,gi*.9,73)+.35*vn(s*23,gi*.7,77); fc=fd(fdd,PER)
        left=max(0.,1-w*1.12)*(1-ss(.05,.0,seam))
        zc+=.0088*pr*min(1.3,max(.15,brk))*left*fc
        zc+=.024*np.exp(-(seam/.05)**2)*(.6+.7*vn(s*.9,pn*3.3,74))*fd(fdd,.09)*(1-.6*w)
        zc+=rs(H,Ho,s/DS,(d-D0)/DD,fs/DS,fdd/DD)*1e-5
        zc+=(.0023*vn(x/.021,y/.021,75)+.0017*vn(x/.0085,y/.0085,76)*fd(f0,.0085))*fd(f0,.021)
        zc*=ins; tone=1-.055*left*(1-fc)*ins-.02*w*ins
    of=rs(O,Oo,s/.07,(d+60)/.07,fs/.07,fdd/.07)*1e-5
    k2=ss(1.2,16,e)
    zo=zp+lvl+bank+ch; zw=zn+und+.25
    out=ss(.6,2.4,e2)
    zz=zo*(1-k2)+zw*k2+(crust+of)*out+zc
    if fade<1: zz=zz*fade+(zn+und+crust)*(1-fade)
    # the cut meets the slope smoothly at the edge of the strip
    return zz+(zw+crust-zz)*ss(48,70,abs(d)),tone
@nb.njit(parallel=True,fastmath=True)
def fan(C,N,I,H,Ho,W,Wo,O,Oo,cx,cy,az,D,DR,dth):
    n,m=len(D),len(az); P=np.empty((n,m,3),np.float32); T=np.empty((n,m),np.float32)
    for i in nb.prange(n):
        for j in range(m):
            a=az[j]; rx=np.sin(a); ry=np.cos(a); x=cx+D[i]*rx; y=cy+D[i]*ry
            z,t=ground(C,N,I,H,Ho,W,Wo,O,Oo,x,y,DR[i],D[i]*dth,rx,ry); P[i,j,0]=x-cx; P[i,j,1]=y-cy; P[i,j,2]=z; T[i,j]=t
    return P,T
@nb.njit(parallel=True,fastmath=True)
def pts(C,N,I,H,Ho,W,Wo,O,Oo,X,Y,f):
    Z=np.empty(len(X))
    for i in nb.prange(len(X)): Z[i]=ground(C,N,I,H,Ho,W,Wo,O,Oo,X[i],Y[i],f,f,1.,0.)[0]
    return Z
def A(w): return (w.C,w.N,w.I,w.H,w.Ho,w.W,w.Wo,w.O,w.Oo)
def z_at(w,x,y,f=.3): return pts(*A(w),np.atleast_1d(np.asarray(x,float)),np.atleast_1d(np.asarray(y,float)),f)
def at(w,s,d):
    s=np.atleast_1d(np.asarray(s,float)); i=np.arange(len(w.C)); g=[np.interp(s,i,w.C[:,k]) for k in range(4)]; return g[0]-g[3]*d,g[1]+g[2]*d,g[2],g[3]
def rings(h,pix,R):
    d=.9; o=[d]
    while d<R: d+=min(max(.004,d*d*pix/h*1.0),max(.35,d*.0045)); o.append(d)
    D=np.array(o); return D,np.gradient(D)
