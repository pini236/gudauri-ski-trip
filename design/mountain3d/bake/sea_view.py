import os,json,numpy as np,rasterio,cv2,sys
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',GDAL_HTTP_MAX_RETRY='3',CPL_VSIL_CURL_ALLOWED_EXTENSIONS='.tif')
from concurrent.futures import ThreadPoolExecutor
B='/vsicurl/https://sentinel-cogs.s3.us-west-2.amazonaws.com/'; g=json.load(open('sea/rank.json'))
def f(k):
    with rasterio.open(B+g[k][7]+'B04.tif') as d: return k,d.read(1,out_shape=(1372,1372)).astype(np.float32)
ks=[int(x) for x in sys.argv[2:]]; T=[]
with ThreadPoolExecutor(8) as ex:
    for k,a in ex.map(f,ks):
        np.save(f'sea/o_{k}.npy',a); v=a[a>3500]; lo,hi=(np.percentile(v,[2,99.5]) if v.size>1000 else (0,10000)); im=np.clip((a-lo*.75)/(hi-lo*.75),0,1); im=cv2.resize((im*255).astype(np.uint8),(686,686),interpolation=cv2.INTER_AREA); im=cv2.cvtColor(im,cv2.COLOR_GRAY2BGR); cv2.putText(im,f'{k} {g[k][0]} el{g[k][3]:.0f} az{g[k][2]:.0f}',(6,20),0,.55,(0,200,255),2); T.append(im); print(k,g[k][0],lo,hi)
while len(T)%3: T.append(np.zeros((686,686,3),np.uint8))
cv2.imwrite(sys.argv[1],np.vstack([np.hstack(T[i:i+3]) for i in range(0,len(T),3)]),[1,90])
