# Sky visibility (cosine weighted, tilted surface) and horizon distances for the bounce light
import numpy as np,cv2,time,numba as nb,sys
from horizon import horizon
from sunmap import up
@nb.njit(parallel=True,fastmath=True)
def addsky(h,H,r,sa,ca,AO,TV):
    n,m=h.shape
    for i in nb.prange(n):
        a=max(i-1,0); b=min(i+1,n-1)
        for j in range(m):
            c=max(j-1,0); d=min(j+1,m-1); gx=(h[i,d]-h[i,c])/((d-c)*r); gy=(h[a,j]-h[b,j])/((b-a)*r); q=1/np.sqrt(1+gx*gx+gy*gy); nx=-gx*q; ny=-gy*q
            A=nx*sa+ny*ca; t=H[i,j]; t=-1. if t<-8 else t; pl=gx*sa+gy*ca; t=max(t,pl); th=np.arctan(t); c2=np.cos(th)**2
            v=A*(np.pi/4-th/2-np.sin(2*th)/4)+q*c2/2; AO[i,j]+=max(v,0.)
def bake(h,r,fup,naz=40):
    AO=np.zeros(h.shape,np.float32); 
    for k in range(naz):
        az=(k+.5)*360/naz; H=horizon(h,az,r)
        if fup is not None: H=np.maximum(H,fup(az))
        a=np.radians(az); addsky(h,H,r,np.float32(np.sin(a)),np.float32(np.cos(a)),AO,None)
    return AO*2/naz
if __name__=='__main__' and len(sys.argv)>1 and sys.argv[1]=='mid': np.save('out/mid_ao.npy',bake(np.load('out/mid_h.npy'),10.,None,32)); sys.exit()
if __name__=='__main__':
    t=time.time(); h0=np.load('out/core_h.npy'); h1=np.load('out/mid_h.npy'); h2=np.load('out/far_h.npy')
    from sunmap import raised; h1,_=raised(h1,h2); h2=np.load('out/far_h_up.npy')
    a2=bake(h2,80.,None,24); np.save('out/far_ao.npy',a2); print('far',a2.mean(),time.time()-t,flush=True)
    a1=bake(h1,10.,None,32); np.save('out/mid_ao.npy',a1); print('mid',a1.mean(),time.time()-t,flush=True)
    a0=bake(h0,3.,lambda az: up(horizon(h1,az,10.,450.),4096,3.,-6144,6144,10.,-20480,24480),36); np.save('out/core_ao.npy',a0); print('core',a0.mean(),a0.min(),a0.max(),time.time()-t,flush=True)
