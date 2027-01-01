# A tile of real alpine wall for the middle distance: slope across, slope down, clefts, where snow lies.
# Pieces of a scanned range (Teton Range, lidar of the USGS, public domain), each turned so that it falls straight down, joined on a torus.
import numpy as np,cv2,sys,time
from tetlib import *
t0=time.time(); n=1024; TX=1.0 # texture texels, metres per texel on the wall
SC=.5 # the scan is laid on our crags at half its size: they are lower
a=np.load('lidar2/tet_x51y485.npy'); b=np.load('lidar2/tet_x51y484.npy'); T=np.concatenate([a,b[6:]],0); ok=np.isfinite(T); T[~ok]=0; del a,b
def wide(a,s,w=None): # s in scan texels
    k=max(1,int(s/5)); q=cv2.resize(a,None,fx=1/k,fy=1/k,interpolation=cv2.INTER_AREA); return cv2.resize(blur(q,s/k),(a.shape[1],a.shape[0]),interpolation=cv2.INTER_CUBIC)
okf=ok.astype(np.float32); F=lambda s: wide(T,s)/np.maximum(wide(okf,s),1e-3)
L=F(38.); gx,gy=grad(L,2.); S=np.hypot(gx,gy); asp=np.arctan2(gx,gy) # uphill direction
D=T-L; V=cv2.distanceTransform(np.pad(ok.astype(np.uint8),1),cv2.DIST_L2,5)[1:-1,1:-1]
ux,uy=gx/np.maximum(S,1e-3),gy/np.maximum(S,1e-3); co=np.hypot(wide(ux.astype(np.float32),60.),wide(uy.astype(np.float32),60.)); ms=wide(S.astype(np.float32),60.); va=np.sqrt(np.maximum(wide((D*D*(V>5)).astype(np.float32),60.),0))
score=np.nan_to_num(sm(.9,1.25,ms)*(1-sm(1.7,2.1,ms))*sm(.80,.97,co)*sm(6.,16.,va)*(V>190)); print("T",T.shape,'score',[round(float(np.percentile(score[V>190],q)),3) for q in (50,90,99)],round(time.time()-t0,1))
# the best places, not too near to one another
P=[]; sc=score.copy(); 
while len(P)<26:
    i,j=np.unravel_index(sc.argmax(),sc.shape); 
    if sc[i,j]<.06: break
    P.append((i,j,float(sc[i,j]))); cv2.circle(sc,(int(j),int(i)),120,0,-1)
print(len(P),[(p[0],p[1],round(p[2],2)) for p in P[:10]])
rng=np.random.default_rng(int(sys.argv[1]) if len(sys.argv)>1 else 5); H=np.zeros((n,n),np.float64); W=np.zeros((n,n),np.float64); hw=230; g=np.arange(-hw,hw)+.5; U,Vv=np.meshgrid(g,g); w0=(np.cos(np.clip(np.abs(U)/hw,0,1)*np.pi/2)*np.cos(np.clip(np.abs(Vv)/hw,0,1)*np.pi/2))**2.6
k=0
for a in range(5):
    for c in range(5):
        i,j,_=P[(k*7)%len(P)]; k+=1; x0=(c+.5*(a%2)+.16*rng.normal())*n/5; y0=(a+.16*rng.normal())*n/5
        vx,vy=-gx[i,j]/S[i,j],-gy[i,j]/S[i,j]; ax,ay=vy*-1.,vx # down (x east, y north), across
        ax,ay=-vy,vx; fl=-1 if rng.random()<.5 else 1
        du=U*fl*TX/SC/2.; dv=Vv*TX/1.55/SC/2. # in scan texels of 2 m
        mx=(j+ax*du+vx*dv).astype(np.float32); my=(i-(ay*du+vy*dv)).astype(np.float32); q=cv2.remap(D.astype(np.float32),mx,my,cv2.INTER_CUBIC)*SC; v=cv2.remap(okf,mx,my,cv2.INTER_LINEAR); ww=w0*(v>.99); q=q-(q*ww).sum()/ww.sum()
        ii=(np.floor(y0).astype(int)+np.arange(-hw,hw))%n; jj=(np.floor(x0).astype(int)+np.arange(-hw,hw))%n; H[np.ix_(ii,jj)]+=q*ww; W[np.ix_(ii,jj)]+=ww
H=(H/np.maximum(W,1e-6)).astype(np.float32); print('tile',H.std(),W.min(),round(time.time()-t0,1))
pad=128; wr=lambda a: np.pad(a,pad,mode='wrap'); cut=lambda a: a[pad:-pad,pad:-pad]; bl=lambda a,s: cut(blur(wr(a),s)); wb=lambda a,s: cut(cv2.resize(blur(cv2.resize(wr(a),None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),s/4),(n+2*pad,n+2*pad),interpolation=cv2.INTER_CUBIC))
H-=wb(H,60.)*.55; h=wr(bl(H,.7)); gv,gu=np.gradient(h,TX); gu,gv=cut(gu),cut(gv)*1.55 # slope across, and along the horizontal way down
SMOOTH=lambda q,snow: q*(1-snow)+bl(q,2.6)*snow
st=np.hypot(gu,-1.45+gv) # how steep it really is
def steep(s): q=wr(bl(H,s)); a,b=np.gradient(q,TX); return np.hypot(cut(b),-1.45+cut(a)*1.55)
rn=lambda s: (lambda q: (q-q.mean())/q.std())(bl(rng.normal(size=(n,n)).astype(np.float32),s))
q=1.5*(steep(1.)-1.12)+1.5*(steep(3.)-1.02)+.5*(steep(9.)-1.15)+.10*np.clip(H-bl(H,2.5),-3,4)+.05*np.clip(H-wb(H,14.),-10,12)+.10*rn(1.2)+.12*rn(4.)+.14*rn(16.)
snow=1-np.clip(.5+q*.55,0,1) # 1 snow, 0 bare wall
sn2=sm(.35,.9,bl(snow,1.2)); gu=SMOOTH(gu,sn2); gv=SMOOTH(gv,sn2); cav=np.ones((n,n),np.float32)
for s,kk in ((1.2,.55),(3.,.22),(8.,.085),(22.,.03)): cav*=np.exp(-kk*np.maximum(bl(H,s)-H,0))
cav=np.clip(cav*(.86+.05*rn(.8)+.07*rn(3.)+.05*rn(12.)),0,1); b9=np.clip(.16+.62*cav,0,1)
enc=lambda g: np.clip(.5+g/5.2*1.0,0,1)
A=[enc(gu),enc(gv),b9,np.clip(snow,0,1)]; print([ (round(float(x.mean()),3),round(float(x.std()),3)) for x in A])
Q=np.vstack([np.hstack([A[0],A[1]]),np.hstack([A[2],A[3]])]); np.save('out/wall.npy',Q.astype(np.float32))
from PIL import Image
Image.fromarray((Q*255+.5).astype(np.uint8)).save('web/data/wall.webp',quality=int(sys.argv[2]) if len(sys.argv)>2 else 82,method=6)
# a look: sun from the left above, and only sky
def look(sun): 
    Nx,Ny=-gu,-( -1.45+gv); nz=1/np.sqrt(1+Nx*Nx+Ny*Ny); L=np.array([-.55,.45,.70]); L/=np.linalg.norm(L); d=np.clip((Nx*L[0]-Ny*-L[1]*-1+1*L[2])*nz,0,1); al=np.where(snow>.5,.92,.20*b9*1.9); E=(.95*d if sun else 0)+.22+.25*nz; return np.clip(al*E*(1. if sun else 1.5),0,1)**.45
cv2.imwrite('out/wall_look.jpg',(np.hstack([look(1),look(0)])*255).astype(np.uint8),[1,90]); print('done',round(time.time()-t0,1))
