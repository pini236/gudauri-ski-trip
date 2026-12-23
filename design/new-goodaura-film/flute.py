"""Avalanche flutes: noise smeared down the fall line of the real slopes, 8 m raster around the resort."""
from world import *
import numba as nb
@nb.njit(parallel=True)
def lic(N,gx,gy,n):
    h,w=N.shape;O=np.zeros_like(N)
    for i in nb.prange(h):
        for j in range(w):
            t=0.;c=0.
            for sg in(-1.,1.):
                y,x=float(i),float(j)
                for k in range(n):
                    a,b=int(y+.5),int(x+.5)
                    if a<0 or b<0 or a>=h or b>=w:break
                    q=1-k/n;t+=N[a,b]*q;c+=q;y+=sg*gy[a,b]*.8;x+=sg*gx[a,b]*.8
            O[i,j]=t/max(c,1e-6)
    return O
st=8.;ax=np.arange(-10500,10500,st);X,Y=np.meshgrid(ax,ax);Z=MID(X,Y);r=np.random.default_rng(3)
G=gaussian_filter(Z,7);gy,gx=np.gradient(G,st);g=np.hypot(gx,gy)+1e-6;ux,uy=gx/g,gy/g
W=gaussian_filter(r.normal(size=Z.shape),2.2);W/=W.std();A=lic(W,ux,uy,42);A/=A.std()
W=gaussian_filter(r.normal(size=Z.shape),1.);W/=W.std();B=lic(W,ux,uy,24);B/=B.std()
A=1-1.6*np.abs(A);B=1-1.4*np.abs(B)            # sharp ribs, rounded chutes
np.save(S+'w/flute.npy',np.stack([A,B]).astype(np.float32));print(A.std(),B.std())
