import os; os.environ['GDAL_DISABLE_READDIR_ON_OPEN']='EMPTY_DIR'; os.environ['GDAL_HTTP_MAX_RETRY']='4'; os.environ['GDAL_CACHEMAX']='512'
import rasterio,numpy as np,time
from rasterio.enums import Resampling
from concurrent.futures import ThreadPoolExecutor
from lid_prev import P,T
R=3.0
def part(a):
    t,k,n=a
    with rasterio.open(P(t),OVERVIEW_LEVEL=0) as d: # 2 m overview
        H,W=d.shape; r0,r1=H*k//n,H*(k+1)//n
        return k,d.read(1,window=((r0,r1),(0,W))).astype(np.float32),d.shape
def tile(t):
    s=time.time()
    with ThreadPoolExecutor(6) as ex: ps=sorted(ex.map(part,[(t,k,6) for k in range(6)]),key=lambda a:a[0])
    a=np.concatenate([p[1] for p in ps],0); a[(a<0)|~np.isfinite(a)]=np.nan
    import cv2
    n=int(round(a.shape[0]*2/R)); m=np.isfinite(a).astype(np.float32); f=np.nan_to_num(a)
    f=cv2.GaussianBlur(f,(0,0),.55); m2=cv2.GaussianBlur(m,(0,0),.55); f=np.where(m2>.99,f/np.maximum(m2,1e-3),np.nan)
    b=cv2.resize(np.nan_to_num(f),(n,n),interpolation=cv2.INTER_CUBIC); mb=cv2.resize((m2>.99).astype(np.float32),(n,n),interpolation=cv2.INTER_LINEAR)
    b=np.where(mb>.999,b,np.nan).astype(np.float32); np.save('lidar/'+t[8:].replace('one_meter_','').replace('1M_13_','')[:12].strip('_')+'.npy',b)
    return t,a.shape,b.shape,np.isfinite(b).mean(),round(time.time()-s,1)
if __name__=='__main__':
    t0=time.time()
    with ThreadPoolExecutor(3) as ex:
        for r in ex.map(tile,T): print(*r,flush=True)
    print(time.time()-t0)
