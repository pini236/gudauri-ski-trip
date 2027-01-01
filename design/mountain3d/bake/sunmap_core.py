# The 3 m level again, without the houses: their shadows are drawn live, sharp, from the sun of the moment (shadow.js)
import numba as nb; nb.set_num_threads(3)
from sunmap import *
if __name__=='__main__':
    t0=time.time(); h0=np.load('out/core_h.npy'); h2=np.load('out/far_h.npy')
    ts=np.r_[np.arange(485,640,1.5),np.arange(640,930,6.),np.arange(930,1096,1.5)]; az,el=sunpos(ts); n=h2.shape[0]; X=-81920+80*(np.arange(n)+.5); Y=93920-80*(np.arange(n)+.5); far=h2.copy(); far[(np.abs(Y-4000)<20300)[:,None]&(np.abs(X)<20300)[None]]=-1e9
    P=np.empty(h0.shape,np.float32); T=np.zeros((4,2)+h0.shape,np.float32); C=np.zeros(h0.shape,np.uint8)
    for k,(t,a,e) in enumerate(zip(ts,az,el)):
        f21=up(horizon(h2,a,80.,0.,far),4096,10.,-20480,24480,80.,-81920,93920); F1=np.maximum(horizon(h1,a,10.,450.),f21); H0=np.maximum(horizon(h0,a,3.),up(F1,4096,3.,-6144,6144,10.,-20480,24480)); track(P,None,H0,float(e),float(t),float(ts[k]-ts[k-1]) if k else 1.5,T,C,k==0)
        if k%40==0: print(k,round(time.time()-t0,1),flush=True)
    O=np.empty((4,)+h0.shape,np.float32); pick(T,C,O); np.save('out/core_sun.npy',O); print('core done',round(time.time()-t0,1),flush=True)
    import encode_all; encode_all.suns('core',2)
