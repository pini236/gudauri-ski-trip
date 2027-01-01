# packs the sunlight hours and the light from the open sky for the ground as it stands now (after sunmap.py and aobake.py)
import sys,numpy as np
from encode_all import *
from sunmap import raised
def ao2(n,h,f):
    a=np.load(f'out/{n}_ao.npy'); r={'core':3.,'mid':10.,'far':80.}[n]; gy,gx=np.gradient(cv2.GaussianBlur(h,(0,0),1.2),r); nz=1/np.sqrt(1+gx*gx+gy*gy); return half(np.clip(a*2/(1+nz),0,1).astype(np.float32),f)
def save(a,n,q): Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(OUT+n,quality=q,subsampling=0,optimize=True); print(n,round(os.path.getsize(OUT+n)/1e6,2),flush=True)
def masks():
    h0=np.load('out/core_h.npy'); h1,_=raised(np.load('out/mid_h.npy'),np.load('out/far_h.npy')); h2=np.load('out/far_h_up.npy'); hf=np.load('out/far_h.npy')
    save(np.stack([ao2('core',h0,4)*255,half(np.load('out/core_forest.npy'),4)*255,half(np.load('out/core_ever.npy'),4)*255],-1),'core_m.jpg',88)
    save(np.stack([ao2('mid',h1,4)*255,half(np.load('out/mid_forest.npy'),4)*255,half(np.load('out/mid_ever.npy'),4)*255],-1),'mid_m.jpg',86)
    gy,gx=np.gradient(hf,80.); s=np.hypot(gx,gy); rk=sm(.62,1.15,s)*sm(1500,2300,hf)*.8; snow=sm(900,1500,hf+150*cv2.GaussianBlur(np.random.default_rng(1).normal(size=hf.shape).astype(np.float32),(0,0),3)*6)
    save(np.stack([ao2('far',h2,2)*255,half(rk.astype(np.float32))*255,half(snow.astype(np.float32))*255],-1),'far_m.jpg',86)
if __name__=='__main__':
    with ThreadPoolExecutor(3) as ex: [f.result() for f in [ex.submit(j) for j in (masks,lambda:suns('core',2),lambda:suns('mid',2),lambda:suns('far',1,90,2))]]
    os.system('sh manifest.sh; du -sb web/data')
