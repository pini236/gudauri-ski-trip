# Fine relief below the data: real 3 m alpine lidar (USGS 3DEP, public domain, San Juan Mountains above the tree line)
# used as examples.  For every 96 m patch of our terrain find lidar patches with the same coarse shape, keep neighbours coherent, add their fine part.
import numpy as np,cv2,time,sys,glob
import numba as nb
from scipy.spatial import cKDTree
from scipy.ndimage import map_coordinates,spline_filter
from concurrent.futures import ThreadPoolExecutor
S=8; SP=4            # 8x8 samples every 4 px (12 m) at 3 m
TR=np.float32(3480)
def load(sig):
    lo,hi,ok=[],[],[]
    for f in sorted(glob.glob('lidar/*.npy')):
        E=np.load(f); m=np.isfinite(E); g=np.nan_to_num(E,nan=float(np.nanmean(E))); L=cv2.GaussianBlur(g,(0,0),sig); lo.append(L); hi.append(g-L)
        k=cv2.erode((m&(L>TR)).astype(np.uint8),np.ones((61,61),np.uint8)); ok.append(k)
    return np.stack(lo),np.stack(hi),np.stack(ok)
@nb.njit(fastmath=True,inline='always')
def bil(a,y,x):
    i=int(y); j=int(x); f=y-i; g=x-j
    return (a[i,j]*(1-g)+a[i,j+1]*g)*(1-f)+(a[i+1,j]*(1-g)+a[i+1,j+1]*g)*f
@nb.njit(parallel=True,fastmath=True)
def feats(lo,t,cy,cx,ca,sa,mir,out):
    for k in nb.prange(len(cy)):
        A=lo[t[k]]; q=0; s=0.
        for a in range(S):
            for b in range(S):
                v=(a-3.5)*SP; u=(b-3.5)*SP*mir[k]; y=cy[k]+sa[k]*u+ca[k]*v; x=cx[k]+ca[k]*u-sa[k]*v
                z=bil(A,y,x); out[k,q]=z; s+=z; q+=1
        s/=q
        for a in range(q): out[k,a]-=s
def split(F,al): # plane + residual, plane down-weighted
    g=(np.arange(S)-3.5)*SP*3.0; Y,X=np.meshgrid(g,g,indexing='ij'); X=X.ravel().astype(np.float32); Y=Y.ravel().astype(np.float32); n=(X*X).sum()
    gx=F@X/n; gy=F@Y/n; return F-(1-al)*(gx[:,None]*X[None]+gy[:,None]*Y[None])
@nb.njit(fastmath=True)
def coherent(TF,lo,ok,n1,n2,step,ct,cy,cx,cs,sn,mr,cost,al,X,Y,nn,kap,rev):
    H,W=ok.shape[1:]; f=np.zeros(S*S,np.float32); used=0
    for ii in range(n1*n2):
        p=n1*n2-1-ii if rev else ii; i=p//n2; j=p%n2; best=cost[p]*(1.0 if cost[p]>=0 else 1.0); bi=-1; by=0.;bx=0.
        for c in range(4):
            if rev: di,dj=((0,1),(1,0),(1,1),(1,-1))[c]
            else: di,dj=((0,-1),(-1,0),(-1,-1),(-1,1))[c]
            a=i+di; b=j+dj
            if a<0 or b<0 or a>=n1 or b>=n2: continue
            q=a*n2+b; u=-dj*step*mr[q]; v=-di*step; y=cy[q]+sn[q]*u+cs[q]*v; x=cx[q]+cs[q]*u-sn[q]*v
            if y<24 or x<24 or y>H-25 or x>W-25 or ok[ct[q],int(y),int(x)]==0: continue
            s=0.;k=0
            for a2 in range(S):
                for b2 in range(S):
                    v2=(a2-3.5)*SP; u2=(b2-3.5)*SP*mr[q]; z=bil(lo[ct[q]],y+sn[q]*u2+cs[q]*v2,x+cs[q]*u2-sn[q]*v2); f[k]=z; s+=z; k+=1
            s/=k; gx=0.;gy=0.
            for k in range(S*S): f[k]-=s; gx+=f[k]*X[k]; gy+=f[k]*Y[k]
            gx/=nn; gy/=nn; d=0.
            for k in range(S*S): e=f[k]-(1-al)*(gx*X[k]+gy*Y[k])-TF[p,k]; d+=e*e
            d*=kap
            if d<best: best=d; bi=q; by=y; bx=x
        if bi>=0: cost[p]=best; ct[p]=ct[bi]; cy[p]=by; cx[p]=bx; cs[p]=cs[bi]; sn[p]=sn[bi]; mr[p]=mr[bi]; used+=1
    return used
@nb.njit(parallel=True,fastmath=True)
def paint(hi,n1,n2,step,ps,ct,cy,cx,cs,sn,mr,H,W,off):
    out=np.zeros((H,W),np.float32); wt=np.zeros((H,W),np.float32); h=ps//2
    for col in range(4):
        for i in nb.prange((n1+1)//2):
            a=2*i+(col>>1)
            if a>=n1: continue
            for j in range(col&1,n2,2):
                p=a*n2+j; y0=off+a*step; x0=off+j*step; A=hi[ct[p]]
                for y in range(max(0,y0-h),min(H,y0+h)):
                    wy=np.cos(np.pi*(y+.5-y0)/ps)**2
                    for x in range(max(0,x0-h),min(W,x0+h)):
                        w=(wy*np.cos(np.pi*(x+.5-x0)/ps)**2)**1.6; v=y+.5-y0; u=(x+.5-x0)*mr[p]
                        yy=cy[p]+sn[p]*u+cs[p]*v; xx=cx[p]+cs[p]*u-sn[p]*v
                        # Catmull-Rom
                        i0=int(yy); j0=int(xx); f=yy-i0; g=xx-j0; s=0.
                        cy0=((-.5*f+1)*f-.5)*f; cy1=(1.5*f-2.5)*f*f+1; cy2=((-1.5*f+2)*f+.5)*f; cy3=(.5*f-.5)*f*f
                        cx0=((-.5*g+1)*g-.5)*g; cx1=(1.5*g-2.5)*g*g+1; cx2=((-1.5*g+2)*g+.5)*g; cx3=(.5*g-.5)*g*g
                        for q,cyq in ((-1,cy0),(0,cy1),(1,cy2),(2,cy3)): s+=cyq*(cx0*A[i0+q,j0-1]+cx1*A[i0+q,j0]+cx2*A[i0+q,j0+1]+cx3*A[i0+q,j0+2])
                        out[y,x]+=w*s; wt[y,x]+=w
    for i in nb.prange(H):
        for j in range(W): out[i,j]/=max(wt[i,j],1e-6)
    return out
def up(hn,x0,y1,r,n,R=10.,X0=-20480.,Y1=24480.): # cubic resample of node grid to pixel centres
    j0=int((x0-X0)/R)-4; i0=int((Y1-y1)/R)-4; m=int(n*r/R)+10; C=spline_filter(hn[i0:i0+m,j0:j0+m].astype(np.float64),order=3).astype(np.float32); o=np.empty((n,n),np.float32)
    xs=(x0+(np.arange(n)+.5)*r-X0)/R-j0; ys=(Y1-(y1-(np.arange(n)+.5)*r))/R-i0
    def f(a): I,J=np.meshgrid(ys[a:a+256],xs,indexing='ij'); o[a:a+256]=map_coordinates(C,[I,J],order=3,prefilter=False)
    with ThreadPoolExecutor(4) as ex: list(ex.map(f,range(0,n,256)))
    return o
def amplify(T,sig=3.0,al=.3,NC=1600000,step=16,ps=40,seed=1,kap=.45,log=True):
    t0=time.time(); H,W=T.shape; lo,hi,ok=load(sig); rng=np.random.default_rng(seed)
    dq=6 if ok.shape[1]>2000 else 2; idx=np.argwhere(ok[:,::dq,::dq]>0); k=idx[rng.integers(0,len(idx),NC)]; t=k[:,0].astype(np.int64); cy=(k[:,1]*dq+rng.random(NC)*dq).astype(np.float32); cx=(k[:,2]*dq+rng.random(NC)*dq).astype(np.float32)
    th=rng.random(NC)*2*np.pi; ca=np.cos(th).astype(np.float32); sa=np.sin(th).astype(np.float32); mr=np.where(rng.random(NC)<.5,-1,1).astype(np.float32)
    F=np.empty((NC,S*S),np.float32); feats(lo,t,cy,cx,ca,sa,mr,F); F=split(F,al); print('ex',ok.mean(),time.time()-t0,flush=True)
    off=step//2; n1=H//step; n2=W//step; Tl=cv2.GaussianBlur(T,(0,0),1.0); Tp=np.pad(Tl,32,mode='edge')[None]; gi,gj=np.meshgrid(np.arange(n1),np.arange(n2),indexing='ij'); n=n1*n2
    TF=np.empty((n,S*S),np.float32); feats(Tp,np.zeros(n,np.int64),(gi.ravel()*step+off+32-.5).astype(np.float32),(gj.ravel()*step+off+32-.5).astype(np.float32),np.ones(n,np.float32),np.zeros(n,np.float32),np.ones(n,np.float32),TF); TF=split(TF,al)
    C=np.cov(F[::40].T); ev,V=np.linalg.eigh(C); V=V[:,::-1][:,:11].astype(np.float32); print('pca',ev[::-1][:12].round(3),time.time()-t0,flush=True)
    tree=cKDTree(F@V,leafsize=24,balanced_tree=False,compact_nodes=False); print('tree',time.time()-t0,flush=True)
    d,q=tree.query(TF@V,k=1,eps=.6,workers=4); print('query',time.time()-t0,flush=True)
    ct=t[q].copy(); a=[z[q].copy() for z in (cy,cx,ca,sa,mr)]; cost=((F[q]-TF)**2).sum(1).astype(np.float32); print('rms res',np.sqrt(cost.mean()/64),np.sqrt((TF**2).mean()))
    g=(np.arange(S)-3.5)*SP*3.0; Y,X=np.meshgrid(g,g,indexing='ij'); X=X.ravel().astype(np.float32); Y=Y.ravel().astype(np.float32); nn=float((X*X).sum())
    for r in range(4): u=coherent(TF,lo,ok,n1,n2,step,ct,a[0],a[1],a[2],a[3],a[4],cost,al,X,Y,nn,kap if r==0 else .8,bool(r&1)); print('coherent',r,u/n,time.time()-t0,flush=True)
    D=paint(hi,n1,n2,step,ps,ct,*a,H,W,off); print('paint',D.std(),time.time()-t0,flush=True); return D
if __name__=='__main__':
    hn=np.load('out/hn_mid1.npy',mmap_mode='r'); n=4096; T=up(np.array(hn),-6144.,6144.,3.0,n); print('T',T.min(),T.max())
    D=amplify(T); np.save('out/core_base.npy',T); np.save('out/core_det.npy',D)
