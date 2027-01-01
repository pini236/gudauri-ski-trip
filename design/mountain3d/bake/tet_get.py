# the Teton range, 1 m lidar of the USGS (public domain), read at 2 m
import os; os.environ['GDAL_DISABLE_READDIR_ON_OPEN']='EMPTY_DIR'; os.environ['GDAL_HTTP_MAX_RETRY']='4'; os.environ['GDAL_CACHEMAX']='512'
import rasterio,numpy as np,time
from concurrent.futures import ThreadPoolExecutor
B='/vsicurl/https://prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/1m/Projects/WY_GrandTetonNP_D22/TIFF/USGS_1M_12_%s_WY_GrandTetonNP_D22.tif'
def part(a):
    t,k,n=a
    with rasterio.open(B%t,OVERVIEW_LEVEL=0) as d:
        H,W=d.shape; r0,r1=H*k//n,H*(k+1)//n; return k,d.read(1,window=((r0,r1),(0,W))).astype(np.float32),d.shape,tuple(d.bounds)
if __name__=='__main__':
    for t in ('x51y485','x51y484'):
        s=time.time()
        with ThreadPoolExecutor(6) as ex: ps=sorted(ex.map(part,[(t,k,8) for k in range(8)]),key=lambda a:a[0])
        a=np.concatenate([p[1] for p in ps],0); a[(a<0)|~np.isfinite(a)]=np.nan; np.save('lidar2/tet_%s.npy'%t,a); print(t,a.shape,ps[0][3],np.nanmin(a),np.nanmax(a),round(np.isfinite(a).mean(),3),np.unravel_index(np.nanargmax(a),a.shape),round(time.time()-s,1),flush=True)
