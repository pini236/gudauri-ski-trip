# Winter surface of the 40.96 km area at 10 m
import numpy as np,cv2,time
from sfs import blur
from surface import slope,settle,sm
from scipy.special import ndtri
t0=time.time(); B=(np.load('out/mid_base_f.npy')+.9*np.load('out/mid_det.npy')).astype(np.float32); rf=np.load('out/rockfr.npy'); rk=np.clip(.55*rf[0]+.45*rf[1],0,1).astype(np.float32); fo=np.load('out/forest10.npy').astype(np.float32); ev=np.load('out/everg10.npy').astype(np.float32)
s1=slope(cv2.GaussianBlur(B,(0,0),.8),10.); cv=blur(B,3)-B; d=np.maximum(2.0*(1-sm(.75,1.4,s1))*(1+np.clip(cv*.25,-.7,2.)),0)*(1-.8*rk); S=B+d; S=settle(S.copy(),B,(np.clip(d/1.5,0,1)*.6).astype(np.float32),3,np.zeros_like(B))
rkf=np.clip(rk*(1-fo),0,1); pr=B-blur(B,3); pr=pr/8+1.5*s1; rng=np.random.default_rng(5); pr+=.25*rng.normal(size=B.shape).astype(np.float32); mu=blur(pr,4); sd=np.sqrt(np.maximum(blur(pr*pr,4)-mu*mu,1e-3)); th=ndtri(np.clip(1-np.clip(rkf*1.1-.02,0,1),.002,.998)).astype(np.float32); th=np.where(rkf<.03,9,th)
rock=np.clip(.55*sm(-.6,.6,(pr-mu)/sd-th)+.45*np.clip(rkf*1.2,0,1),0,1)*(rkf>.03)
for n,a in (('mid_h',S),('mid_rock',rock),('mid_forest',fo),('mid_ever',ev)): np.save(f'out/{n}.npy',a.astype(np.float32))
print('mid',rock.mean(),time.time()-t0)
