import os,json,numpy as np,rasterio,cv2,sys
from rasterio.windows import Window
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',GDAL_HTTP_MAX_RETRY='3',CPL_VSIL_CURL_ALLOWED_EXTENSIONS='.tif')
from concurrent.futures import ThreadPoolExecutor
B='/vsicurl/https://sentinel-cogs.s3.us-west-2.amazonaws.com/'; g=json.load(open('sea/rank.json'))
J=[(49,82,51),(49,90,42),(7,51,92),(7,56,49),(59,44,33),(9,35,34),(9,70,30),(45,40,88)]; n=1100
def f(j):
    k,x,y=j
    with rasterio.open(B+g[k][7]+'B04.tif') as d: return j,d.read(1,window=Window(int(x*100-n/2),int(y*100-n/2),n,n),boundless=True,fill_value=0).astype(np.float32)
T=[]
with ThreadPoolExecutor(8) as ex:
    for j,a in ex.map(f,J):
        np.save('sea/w_%d_%d_%d.npy'%j,a); v=a[a>1500]; lo,hi=np.percentile(v,[1,99.7]); im=(np.clip((a-lo)/(hi-lo),0,1)*255).astype(np.uint8); im=cv2.cvtColor(im,cv2.COLOR_GRAY2BGR); cv2.putText(im,'%d %d %d'%j,(10,30),0,.9,(0,200,255),2); T.append(im); print(j,lo,hi)
cv2.imwrite('sea/w1.jpg',np.vstack([np.hstack(T[i:i+2]) for i in (0,2)]),[1,90]); cv2.imwrite('sea/w2.jpg',np.vstack([np.hstack(T[i:i+2]) for i in (4,6)]),[1,90])
