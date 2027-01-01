# Steep ground gets the fine shapes of a real alpine range (Teton Range, 1 m lidar of the USGS, public domain).
# For every block of our relief the scan is searched for a place whose large form is the same (the same ridge, the same side of a valley, the same bowl),
# and only what is finer than the large form is taken from there: bands of rock, ribs, gullies, teeth on a crest. Gentle ground, runs, lifts, roads and houses stay as they are.
import numpy as np,cv2,time,sys
from tetlib import *
def source(R,scale):
    """the scan at R metres per texel, drawn scale times its size; and the metres to its edge"""
    a=np.load('lidar2/tet_x51y485.npy'); b=np.load('lidar2/tet_x51y484.npy'); T=np.concatenate([a[:-6],b[6:]],0); ok=np.isfinite(T); T[~ok]=0
    f=2.*scale/R; n=(int(T.shape[1]*f),int(T.shape[0]*f)); ok8=ok.astype(np.float32); q=cv2.resize(T,None,fx=.1,fy=.1,interpolation=cv2.INTER_AREA); w=cv2.resize(ok8,None,fx=.1,fy=.1,interpolation=cv2.INTER_AREA); g=blur(q,14)/(blur(w,14)+1e-4); T=np.where(ok,T,cv2.resize(g,(T.shape[1],T.shape[0]),interpolation=cv2.INTER_CUBIC)).astype(np.float32)
    S=cv2.resize(T,n,interpolation=cv2.INTER_AREA if f<1 else cv2.INTER_CUBIC)*scale; V=cv2.distanceTransform(np.pad(cv2.resize(ok.astype(np.uint8),n,interpolation=cv2.INTER_NEAREST),1),cv2.DIST_L2,5)[1:-1,1:-1].astype(np.float32)*R; return S,V
def wide(a,s): # a wide blur, done small, smoothed once more at full size
    k=max(1,int(s/6)); 
    if k==1: return blur(a,s)
    h,w=a.shape; q=np.sqrt(max(s*s-(.62*k)**2,1.)); b=cv2.resize(a,(max(2,w//k),max(2,h//k)),interpolation=cv2.INTER_AREA); b=blur(b,q/k); b=cv2.resize(b,(w,h),interpolation=cv2.INTER_LINEAR); return blur(b,.62*k)
def syms(S): return [np.ascontiguousarray(np.rot90(q,k)) for q in (S,S[:,::-1]) for k in range(4)]
def amplify(T,R,scale,half,sg,gain=1.25,stride=.42,K=90,seed=3,need=None):
    """returns the fine relief for every place of T. half: half a block in metres, sg: what counts as large form (sigma, metres)"""
    t0=time.time(); rng=np.random.default_rng(seed); S,V=source(R,scale); N=T.shape[0]; h=int(half/R); st=int(2*h*stride); m=7; off=np.linspace(-.86,.86,m)*h; oy,ox=np.meshgrid(off,off,indexing='ij'); oy=np.round(oy).astype(int).ravel(); ox=np.round(ox).astype(int).ravel(); cw=np.exp(-(ox**2+oy**2)/(h*.75)**2).astype(np.float32); cw=np.r_[cw,cw]
    L=wide(S,sg/R); D=S-L; DS,F,C=[],[],[]
    for q,(l,v,d) in enumerate(zip(syms(L),syms(V),syms(D))):
        gx,gy=grad(l,R); H,W=l.shape; step=max(2,int(h/6)); yy,xx=np.meshgrid(np.arange(h+1,H-h-1,step),np.arange(h+1,W-h-1,step),indexing='ij'); yy=yy.ravel(); xx=xx.ravel(); ok=v[yy,xx]>half*1.25; yy,xx=yy[ok],xx[ok]
        F.append(np.concatenate([gx[yy[:,None]+oy,xx[:,None]+ox],gy[yy[:,None]+oy,xx[:,None]+ox]],1).astype(np.float32)); C.append(np.stack([np.full(len(yy),q),yy,xx],1)); DS.append(d)
    F=np.concatenate(F)*np.sqrt(cw); C=np.concatenate(C); F2=(F*F).sum(1); print('places in the scan',len(C),round(time.time()-t0,1),flush=True)
    TL=wide(T,sg/R); gx,gy=grad(TL,R); gx*=gain; gy*=gain; P=np.pad(np.zeros((N,N),np.float32),h); W8=np.zeros_like(P); ws=np.clip(1-np.abs(np.linspace(-1,1,2*h)),0,1).astype(np.float32); win=np.minimum(ws[:,None],ws[None]); win=(np.sin(win*np.pi/2)**2+1e-4)
    nz=blur(rng.normal(size=(N+2*h,N+2*h)),max(6,h*.10)); nz=np.exp(nz/nz.std()*.38).astype(np.float32); cs=np.unique(np.minimum(np.arange(0,N+st,st),N)); used=np.zeros(len(C),np.float32); cnt=0
    for cy in cs:
        row=[(cy,cx) for cx in cs if need is None or need[max(0,cy-h):cy+h,max(0,cx-h):cx+h].any()]
        if not row: continue
        yy=np.array([r[0] for r in row])[:,None]+oy; xx=np.array([r[1] for r in row])[:,None]+ox; yy=np.clip(yy,0,N-1); xx=np.clip(xx,0,N-1); A=np.concatenate([gx[yy,xx],gy[yy,xx]],1)*np.sqrt(cw); E=F2[None]-2*A@F.T; sc=(A*A).sum(1)
        for r,(cy_,cx_) in enumerate(row):
            e=(E[r]+sc[r])*(1+.5*used); c=np.argpartition(e,K)[:K]; e0=e[c]; sl=(slice(cy_,cy_+2*h),slice(cx_,cx_+2*h)); w0=W8[sl]; cur=P[sl]; best=None; z=4; o=w0[::z,::z]; ov=o>1e-3
            for k,i in enumerate(c):
                q,y,x=C[i]; d=DS[q][y-h:y+h,x-h:x+h]; s=e0[k]/(e0.min()+1e-3)
                if ov.any(): dd=d[::z,::z]-cur[::z,::z]/np.maximum(o,1e-6); ww=ov*win[::z,::z]; s+=2.2*np.sqrt((dd*dd*ww).sum()/(ww.sum()+1e-6))/max(3.,np.sqrt((d[::z,::z]**2).mean()))
                if best is None or s<best[0]: best=(s,i,d)
            s,i,d=best; q,y,x=C[i]; near=(C[:,0]==q)&(np.abs(C[:,1]-y)<h*.5)&(np.abs(C[:,2]-x)<h*.5); used[near]+=1; w=(win*nz[sl])**4.5; P[sl]+=w*d; W8[sl]+=w; cnt+=1
    print('blocks',cnt,round(time.time()-t0,1),flush=True); q=W8**(1/4.5); q=q/np.percentile(q[q>0],60); return (P/np.maximum(W8,1e-12)*sm(.05,.45,q))[h:-h,h:-h].astype(np.float32),TL
if __name__=='__main__':
    T=np.load('out/core_h.npy'); gx,gy=grad(wide(T,20.),3.); s=np.hypot(gx,gy); D,L=amplify(T,3.,1.,330.,75.,need=cv2.dilate((s>.5).astype(np.uint8),np.ones((61,61),np.uint8))>0); np.save('out/crag_core.npy',D); print(np.abs(D).mean(),np.percentile(np.abs(D),[50,90,99]))
