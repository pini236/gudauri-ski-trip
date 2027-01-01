# A tile of real mountain ground under snow: the small forms of open slopes, as a scan of a range shows them (Teton Range, lidar of the USGS, public domain),
# each piece turned so that it falls straight down, joined on a torus, and then snowed over: hollows fill, edges soften, a few stones stay.
import numpy as np,cv2,sys,time
from tetlib import *
t0=time.time(); n=1024; SC=float(sys.argv[1]) if len(sys.argv)>1 else .25 # the scan is laid down at this part of its size: a texel of it is 2 m, one of the tile 2*SC
a=np.load('lidar2/tet_x51y485.npy'); b=np.load('lidar2/tet_x51y484.npy'); T=np.concatenate([a,b[6:]],0); ok=np.isfinite(T); T[~ok]=0; del a,b
def wide(a,s):
    k=max(1,int(s/5)); q=cv2.resize(a,None,fx=1/k,fy=1/k,interpolation=cv2.INTER_AREA); return cv2.resize(blur(q,s/k),(a.shape[1],a.shape[0]),interpolation=cv2.INTER_CUBIC)
okf=ok.astype(np.float32); F=lambda s: wide(T,s)/np.maximum(wide(okf,s),1e-3)
L=F(34.); gx,gy=grad(L,2.); S=np.hypot(gx,gy); D=T-L; V=cv2.distanceTransform(np.pad(ok.astype(np.uint8),1),cv2.DIST_L2,5)[1:-1,1:-1]
ux,uy=gx/np.maximum(S,1e-3),gy/np.maximum(S,1e-3); co=np.hypot(wide(ux.astype(np.float32),55.),wide(uy.astype(np.float32),55.)); ms=wide(S.astype(np.float32),55.)
q=blur(T,1.2); ga,gb=grad(q,2.); st=np.hypot(ga,gb); cliff=wide((st>1.25).astype(np.float32),45.); va=np.sqrt(np.maximum(wide((D*D*(V>5)).astype(np.float32),45.),0)); fine=T-blur(T,3.); vf=np.sqrt(np.maximum(wide((fine*fine*(V>5)).astype(np.float32),45.),0))
print('slope',np.percentile(ms,[10,50,90]),'rough',np.percentile(va,[10,50,90]),'fine',np.percentile(vf,[10,50,90]),'cliff',np.percentile(cliff,[10,50,90]),round(time.time()-t0,1))
score=np.nan_to_num(sm(.34,.50,ms)*(1-sm(.72,.95,ms))*sm(.80,.97,co)*sm(1.,2.4,va)*(1-sm(5.,9.,va))*(1-sm(.004,.05,cliff))*sm(.03,.12,vf)*(V>190)); print('score',[round(float(np.percentile(score[V>190],p)),3) for p in (50,90,99,99.9)])
P=[]; sc=score.copy()
while len(P)<30:
    i,j=np.unravel_index(sc.argmax(),sc.shape)
    if sc[i,j]<.05: break
    P.append((i,j,float(sc[i,j]))); cv2.circle(sc,(int(j),int(i)),150,0,-1)
print(len(P),[(int(p[0]),int(p[1]),round(p[2],2),round(float(ms[p[0],p[1]]),2),round(float(va[p[0],p[1]]),1)) for p in P])
# what was found, each lit from the left
LT=[]
for i,j,_ in P[:30]:
    c=T[i-150:i+150,j-150:j+150]; vx,vy=-gx[i,j]/S[i,j],-gy[i,j]/S[i,j]; az=(np.degrees(np.arctan2(vx,vy))+75)%360; LT.append(shade(c,2.,az,28.)**.6)
W=np.vstack([np.hstack(LT[k:k+6]) for k in range(0,len(LT)//6*6,6)]); cv2.imwrite('out/snow_src.jpg',(W*255).astype(np.uint8)); np.save('out/snow_P.npy',np.array(P)); print('done',round(time.time()-t0,1))
# the tile
seed=int(sys.argv[2]) if len(sys.argv)>2 else 3; rng=np.random.default_rng(seed); hw=250; H=np.zeros((n,n),np.float64); W=np.zeros((n,n),np.float64); g=np.arange(-hw,hw)+.5; U,Vv=np.meshgrid(g,g); w0=(np.cos(np.clip(np.abs(U)/hw,0,1)*np.pi/2)*np.cos(np.clip(np.abs(Vv)/hw,0,1)*np.pi/2))**3.
K=1. # texels of the scan for a texel of the tile
use=[P[q] for q in (3,6,7,8,9,10,11,12,16,19,20,21,22,23,25,26,27,28,29)]; order=rng.permutation(len(use)); k=0 # chosen by eye: no cliff, no comb of channels, no straight line
for a in range(5):
    for c in range(5):
        i,j,_=use[order[k%len(use)]]; i=int(i); j=int(j); k+=1; x0=(c+.5*(a%2)+.15*rng.normal())*n/5; y0=(a+.15*rng.normal())*n/5
        vx,vy=-gx[i,j]/S[i,j],-gy[i,j]/S[i,j]; ax,ay=-vy,vx; fl=-1 if rng.random()<.5 else 1; du=U*fl*K; dv=Vv*K
        mx=(j+ax*du+vx*dv).astype(np.float32); my=(i-(ay*du+vy*dv)).astype(np.float32); q=cv2.remap(D.astype(np.float32),mx,my,cv2.INTER_CUBIC); v=cv2.remap(okf,mx,my,cv2.INTER_LINEAR); ww=w0*(v>.99); q=q-(q*ww).sum()/max(ww.sum(),1e-6)
        ii=(np.floor(y0).astype(int)+np.arange(-hw,hw))%n; jj=(np.floor(x0).astype(int)+np.arange(-hw,hw))%n; H[np.ix_(ii,jj)]+=q*ww; W[np.ix_(ii,jj)]+=ww
H=(H/np.maximum(W,1e-6)).astype(np.float32); print('tile',H.std(),W.min()) # metres of the scan, over texels of 2 m
pd=160; bl=lambda a,s: blur(np.pad(a,pd,mode='wrap'),s)[pd:-pd,pd:-pd]
H-=bl(H,46.)*.85
# snow over it: it fills the hollows and bridges small steps, and keeps the lips of the larger ones
h=H.copy()
for s,f in ((1.,1.),(2.2,1.),(4.5,.8)): b=bl(h,s); h=b+f*np.maximum(bl(np.maximum(h,b),s*.6)-b,0)
h=h*.55+bl(h,1.)*.45
sl=lambda q: ((np.roll(q,-1,1)-np.roll(q,1,1))/4.,(np.roll(q,-1,0)-np.roll(q,1,0))/4.) # texel 2 m
ga,gd=sl(h); print('slope across',ga.std(),'down',gd.std(),np.percentile(np.abs(ga),[50,90,99]))
def look(ga,gd,tilt,sun): Nx,Ny=-ga,-(gd-tilt); nz=1/np.sqrt(1+Nx*Nx+Ny*Ny); s=np.array(sun,float); s/=np.linalg.norm(s); d=np.clip((Nx*s[0]+Ny*s[1]+s[2])*nz,0,1); return np.clip(.13+.95*d,0,1)**.45
g0=sl(H); A=look(g0[0],g0[1],.5,(-.7,.25,.42)); B=look(ga,gd,.5,(-.7,.25,.42)); cv2.imwrite('out/snow_tile.jpg',(np.hstack([A,B])*255).astype(np.uint8),[1,92]); np.save('out/snow_tile.npy',np.stack([h,ga,gd,H])); print('done',round(time.time()-t0,1))
