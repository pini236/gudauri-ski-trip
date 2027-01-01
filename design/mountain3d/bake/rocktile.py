# a tile of bare rock, 64 m wide: blocks and facets split along joints, ledges that hold snow.  r,g: slope across and down the wall, b: clefts (dark) and faces, a: where snow can lie
import numpy as np,cv2,numba as nb,sys
from PIL import Image
N=1024; W=64.; rng=np.random.default_rng(11); yy,xx=np.meshgrid((np.arange(N)+.5)/N,(np.arange(N)+.5)/N,indexing='ij'); xx=xx.astype(np.float32); yy=yy.astype(np.float32)
def blur(a,s): p=int(min(N,4*s+2)); b=np.pad(a,p,mode='wrap'); return cv2.GaussianBlur(b.astype(np.float32),(0,0),s)[p:-p,p:-p]
def noise(s,seed): r=np.random.default_rng(seed); q=blur(r.normal(size=(N,N)).astype(np.float32),s); return q/q.std()
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
@nb.njit(parallel=True,fastmath=True)
def chisel(X,Y,n,m,sx,sy,an,asp,h0,q):
    """the highest of many slanted blocks; n cells across, m down. returns height and how far the next block is below"""
    H=np.empty(X.shape,np.float32); E=np.empty(X.shape,np.float32); Id=np.empty(X.shape,np.int32)
    for i in nb.prange(X.shape[0]):
        for j in range(X.shape[1]):
            x=X[i,j]*n; y=Y[i,j]*m; a=int(np.floor(x)); b=int(np.floor(y)); v1=-1e9; v2=-1e9; id1=0
            for dy in range(-2,3):
                for dx in range(-2,3):
                    ci=(a+dx)%n; cj=(b+dy)%m; k=cj*n+ci; ux=x-(a+dx)-sx[k]; uy=y-(b+dy)-sy[k]; c=np.cos(an[k]); s=np.sin(an[k]); p=(ux*c+uy*s)*asp[k]; r=(-ux*s+uy*c)/asp[k]
                    d=max(abs(p),abs(r),.68*(abs(p)+abs(r))); v=h0[k]-q*d+.16*(ux*np.cos(9*h0[k]+an[k])+uy*np.sin(7*h0[k]+3*an[k]))
                    if v>v1: v2=v1; v1=v; id1=k
                    elif v>v2: v2=v
            H[i,j]=v1; E[i,j]=v1-v2; Id[i,j]=id1
    return H,E,Id
h=np.zeros((N,N),np.float32); crack=np.ones((N,N),np.float32); w1,w2=noise(70,1),noise(70,2); w3,w4=noise(18,3),noise(18,4); tone=np.zeros((N,N),np.float32)
for n,m,A,ck,seed in ((4,3,7.4,.07,1),(8,6,3.6,.07,2),(17,12,1.45,.09,3),(36,26,.52,.12,4),(76,58,.17,.0,5)):
    r=np.random.default_rng(seed); k=n*m; sx,sy=r.uniform(.1,.9,k),r.uniform(.1,.9,k); an=r.choice([.18,-.22,1.1],k)+r.normal(0,.16,k); asp=np.exp(r.normal(.12,.26,k)); h0=r.uniform(0,.62,k); f=.022/np.sqrt(n/4)
    H,E,Id=chisel((xx+f*w1+.07*f*w3)%1.,(yy+f*w2+.07*f*w4)%1.,n,m,sx,sy,an,asp,h0,1.15); part=sm(-.3,.9,noise(60./np.sqrt(n/4),40+seed)) if n>8 else 1.
    h+=A*(H-H.mean())*(.35+.65*part); tone+=(r.uniform(-1,1,k)[Id])*{4:.9,8:.8,17:.5,36:.3,76:.15}[n]
    if ck: crack*=1-(1-sm(0,ck,E))*(.75 if n<20 else .5)*(.25+.75*part)
h+=.055*noise(2.2,7)+.025*noise(1.,8)+.22*noise(9,9)
R=W/N; gx=(np.roll(h,-1,1)-np.roll(h,1,1))/(2*R); gy=(np.roll(h,-1,0)-np.roll(h,1,0))/(2*R) # y grows down the wall
cav=(h-blur(h,5))/.5*.35+(h-blur(h,18))/1.6*.5+(h-blur(h,60))/4.*.5; cav=np.clip(.5+.42*cav,0,1); tone=blur(tone,1.2); b=np.clip((.30+.62*cav)*(.35+.65*crack)+.085*tone,0,1)
gs=blur(gy,2.2)+.35*blur(gy,9); led=gs+.16*noise(6,21)+.16*noise(24,22)+.9*(cav-.5); led=blur(led,1.)
lo,hi=np.percentile(led,[2,98]); led=np.clip((led-lo)/(hi-lo),0,1); print('snow field',np.percentile(led,[10,25,50,75,90])); c9=sm(.60,.72,led); hs=blur(h,4.)*c9+h*(1-c9); gx=(np.roll(hs,-1,1)-np.roll(hs,1,1))/(2*R); gy=(np.roll(hs,-1,0)-np.roll(hs,1,0))/(2*R) # snow fills the small cracks
np.save('out/rock_h.npy',h); q=2.6; r8=np.clip(127.5+127.5*gx/q,0,255); g8=np.clip(127.5+127.5*gy/q,0,255); print('slope rms',gx.std(),gy.std(),'snow',led.mean(),'tone',b.mean(),b.std())
im=np.stack([r8,g8,b*255,led*255],-1).astype(np.uint8); np.save('out/rocktile.npy',im)
# how it looks on a wall of 55 degrees, lit from the upper left
def show(px,tile=2,base=55,az=(-.6,.45),el=.55):
    f=int(px*N/W) if px*N/W>1 else 1; a=im.astype(np.float32); a=np.tile(a,(tile,tile,1)); a=cv2.resize(a,None,fx=1/f,fy=1/f,interpolation=cv2.INTER_AREA) if f>1 else a; sx=(a[...,0]/127.5-1)*q; sy=(a[...,1]/127.5-1)*q; t=np.tan(np.radians(base)); n=np.stack([-sx,-(sy-t)*1.,np.ones_like(sx)],-1); n[...,1]=(t-sy); n/=np.linalg.norm(n,axis=-1,keepdims=True)
    L=np.array([az[0],az[1],el]); L/=np.linalg.norm(L); l=np.clip(n@L,0,1); s=sm(.56,.70,a[...,3]/255)[...,None]; rc=np.array([.12,.14,.165])*1.5*(a[...,2:3]/255)*1.5; al=rc*(1-s)+.9*s; c=al*(l[...,None]*1.15+np.array([.34,.28,.22])*(.5+.5*a[...,2:3]/255)); return np.clip(c,0,1)**.62*255
A=show(.0625,1)[:900,:900]; B=show(.25,4)[:900,:900]; C=show(.5,7)[:900,:900]; cv2.imwrite('out/rt.jpg',np.hstack([A,B[:900,:900] if B.shape[0]>=900 else cv2.copyMakeBorder(B,0,900-B.shape[0],0,0,cv2.BORDER_CONSTANT)]))
atl=np.vstack([np.hstack([im[...,0],im[...,1]]),np.hstack([im[...,2],im[...,3]])]); import os
for q in (70,80): Image.fromarray(atl,'L').convert('RGB').save(f'out/rock_{q}.webp',quality=q,method=6); print(q,os.path.getsize(f'out/rock_{q}.webp')/1e6)
os.system('cp out/rock_80.webp web/data/rock.webp')
