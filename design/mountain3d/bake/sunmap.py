# When does the sun reach every point on 12 January?  Up to two lit intervals per texel, for the three terrain levels.
import numpy as np,cv2,time,json,numba as nb
from horizon import horizon,sunpos
t0=time.time()
h0=np.load('out/core_h.npy'); h1=np.load('out/mid_h.npy'); h2=np.load('out/h_far0.npy')
def raised(h1,h2): # the heights as they stand in the picture: Kazbek and the ranges behind it are higher than in the survey
  from kazbek import up as kup
  sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); X=-20480+(np.arange(4096)+.5)*10; Y=24480-(np.arange(4096)+.5)*10; XX,YY=np.meshgrid(X,Y); h1=kup(h1.astype(np.float64),.45*(1-sm(5500.,12500.,np.hypot(XX-2040,YY-20780)))).astype(np.float32)
  n=h2.shape[0]; X=-81920+80*(np.arange(n)+.5); Y=93920-80*(np.arange(n)+.5); XX,YY=np.meshgrid(X,Y); h2=kup(h2.astype(np.float64),.45*(1-sm(5500.,12500.,np.hypot(XX-2040,YY-20780)))); w=np.maximum(h2-1500,0); hb=sm(24000.,28000.,YY)*(1-sm(52000.,62000.,YY))*sm(4300.,8300.,XX-.1*(YY-27000))*(1-sm(20000.,30000.,XX))*(.50+.60*sm(33000.,42000.,YY)); return h1,(h2+hb*w*(w/1700.)**.8).astype(np.float32)
if __name__=="__main__": h1,h2=raised(h1,h2)
if __name__=="__main__":
  # the edge of a shadow follows the ridge, not every bump of the snow: both the ridge and the ground it falls on are taken a little smoother than they are drawn.
  # Houses are left out, they have a live shadow of their own
  h0=cv2.GaussianBlur(h0,(0,0),4.2); h1=cv2.GaussianBlur(h1,(0,0),1.25)
# paste the finer levels into the coarser ones so that they agree
def paste(H,hf,cx,cy,half,r,CX,CY,HALF):
    n=int(round(2*half/r)); a=cv2.resize(hf,(n,n),interpolation=cv2.INTER_AREA); j=int(round((cx-half-(CX-HALF))/r)); i=int(round((CY+HALF-(cy+half))/r)); w=np.ones((n,n),np.float32); k=max(4,n//40); w[:k]*=np.linspace(0,1,k)[:,None]; w[-k:]*=np.linspace(1,0,k)[:,None]; w[:,:k]*=np.linspace(0,1,k)[None]; w[:,-k:]*=np.linspace(1,0,k)[None]
    H=H.copy(); H[i:i+n,j:j+n]=H[i:i+n,j:j+n]*(1-w)+a*w; return H
def up(a,n,r,x0,y1,R,X0,Y1): M=np.float32([[r/R,0,(x0-X0)/R+r/(2*R)-.5],[0,r/R,(Y1-y1)/R+r/(2*R)-.5]]); return cv2.warpAffine(a,M,(n,n),flags=cv2.INTER_LINEAR|cv2.WARP_INVERSE_MAP,borderMode=cv2.BORDER_REPLICATE)
@nb.njit(parallel=True,fastmath=True)
def track(P,D,H,el,t,dt,T,cnt,first):
    n,m=H.shape
    for i in nb.prange(n):
        for j in range(m):
            d=np.float32(el-np.degrees(np.arctan(H[i,j]))) if H[i,j]>-8 else np.float32(el+4)
            p=P[i,j]; c=cnt[i,j]
            if first:
                if d>=0 and c<4: T[c,0,i,j]=t; T[c,1,i,j]=t+dt; cnt[i,j]=1
            else:
                if p<0 and d>=0:
                    if c<4: T[c,0,i,j]=t-dt+dt*(-p)/(d-p); T[c,1,i,j]=t; cnt[i,j]=c+1
                elif d>=0 and p>=0 and c>0 and c<=4: T[c-1,1,i,j]=t
                elif p>=0 and d<0 and c>0: T[c-1,1,i,j]=t-dt+dt*p/(p-d)
            P[i,j]=d
@nb.njit(parallel=True,fastmath=True)
def pick(T,cnt,O): # two longest intervals in time order; merge gaps under 5 min
    n,m=cnt.shape
    for i in nb.prange(n):
        for j in range(m):
            k=0; a=np.zeros(4,np.float32); b=np.zeros(4,np.float32)
            for q in range(cnt[i,j]):
                s,e=T[q,0,i,j],T[q,1,i,j]
                if k>0 and s-b[k-1]<3.2: b[k-1]=e
                else: a[k]=s; b[k]=e; k+=1
            while k>2:
                w=0
                for q in range(k):
                    if b[q]-a[q]<b[w]-a[w]: w=q
                for q in range(w,k-1): a[q]=a[q+1]; b[q]=b[q+1]
                k-=1
            if k==0: O[0,i,j]=O[1,i,j]=O[2,i,j]=O[3,i,j]=0
            else:
                O[0,i,j]=a[0]; O[1,i,j]=b[0]; O[2,i,j]=a[1] if k>1 else b[0]; O[3,i,j]=b[1] if k>1 else b[0]
if __name__=='__main__':
    h1=paste(h1,h0,0,0,6144,10.,0,4000,20480) if False else h1
    h2=paste(h2,h1,0,4000,20480,80.,0,12000,81920); np.save('out/far_h_up.npy',h2)
    ts=np.r_[np.arange(485,640,1.5),np.arange(640,930,6.),np.arange(930,1096,1.5)]; az,el=sunpos(ts); print(len(ts),ts[0],ts[-1])
    # surface of the cloud sea (terrain below it is drowned): the shadow of the massif lies on it
    sea=np.maximum(cv2.resize(h1,(1024,1024),interpolation=cv2.INTER_AREA),2080.)
    S=[(h0,'core'),(h1,'mid'),(h2,'far'),(sea,'sea')]; P=[np.empty(h.shape,np.float32) for h,_ in S]; T=[np.zeros((4,2)+h.shape,np.float32) for h,_ in S]; C=[np.zeros(h.shape,np.uint8) for h,_ in S]
    n=h2.shape[0]; X=-81920+80*(np.arange(n)+.5); Y=93920-80*(np.arange(n)+.5); far=h2.copy(); far[(np.abs(Y-4000)<20300)[:,None]&(np.abs(X)<20300)[None]]=-1e9
    for k,(t,a,e) in enumerate(zip(ts,az,el)):
        H2=horizon(h2,a,80.); F2=horizon(h2,a,80.,0.,far); f21=up(F2,4096,10.,-20480,24480,80.,-81920,93920)
        H1=np.maximum(horizon(h1,a,10.),f21); F1=np.maximum(horizon(h1,a,10.,450.),f21); H0=np.maximum(horizon(h0,a,3.),up(F1,4096,3.,-6144,6144,10.,-20480,24480)); H3=np.maximum(horizon(sea,a,40.),cv2.resize(f21,(1024,1024),interpolation=cv2.INTER_AREA))
        for q,H in enumerate((H0,H1,H2,H3)): track(P[q],None,H,float(e),float(t),float(ts[k]-ts[k-1]) if k else 1.5,T[q],C[q],k==0)
        if k%40==0: print(k,round(time.time()-t0,1),flush=True)
    for q,(h,n) in enumerate(S): O=np.empty((4,)+h.shape,np.float32); pick(T[q],C[q],O); np.save(f'out/{n}_sun.npy',O); print(n,'max intervals',C[q].max(),(C[q]>2).mean(),round(time.time()-t0,1),flush=True)
