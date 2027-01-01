# overview of every candidate: true colour and short-wave infrared (cloud is bright in both, snow only in the first)
import os,json,numpy as np,rasterio,sys
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',GDAL_HTTP_MAX_RETRY='3',GDAL_HTTP_RETRY_DELAY='1',CPL_VSIL_CURL_ALLOWED_EXTENSIONS='.tif')
from concurrent.futures import ThreadPoolExecutor
import cv2
B='/vsicurl/https://sentinel-cogs.s3.us-west-2.amazonaws.com/'
R=json.load(open('sea/list.json')); g=[r for r in R if 12<r[2]<90 and (r[5] or 0)<60]
def rd(p,n,res):
    with rasterio.open(B+p) as d: return d.read(out_shape=(d.count,n,n))
def f(r):
    try: a=rd(r[6]+'TCI.tif',343,0); b=rd(r[6]+'B11.tif',343,0)[0]; return r,a,b
    except Exception as e: return r,None,str(e)[:80]
out=[]
with ThreadPoolExecutor(20) as ex:
    for r,a,b in ex.map(f,g):
        if a is None: continue
        v=a.mean(0).astype(np.float32); c=((v>120)&(b>1800)).astype(np.float32); k=31; m=cv2.boxFilter(c,-1,(k,k)); hp=v-cv2.GaussianBlur(v,(0,0),4); s=np.sqrt(cv2.boxFilter(hp*hp,-1,(k,k))); q=m.copy(); q[:16]=q[-16:]=0; q[:,:16]=q[:,-16:]=0
        full=q>.985; out.append((r[1],r[0],r[3],r[4],float(full.mean()),float(s[full].mean()) if full.any() else 0,float((c<.5).mean()),r[6])); np.save(f'sea/t_{r[1]}.npy',a)
json.dump(out,open('sea/scan.json','w')); print(len(g),len(out))
