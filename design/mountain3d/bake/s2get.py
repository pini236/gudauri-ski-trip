import os,sys,json,numpy as np,rasterio
os.environ['GDAL_DISABLE_READDIR_ON_OPEN']='EMPTY_DIR'; os.environ['GDAL_HTTP_MAX_RETRY']='4'; os.environ['GDAL_HTTP_RETRY_DELAY']='1'
from rasterio.windows import from_bounds
from pyproj import Transformer
from concurrent.futures import ThreadPoolExecutor
LAT0,LON0=42.51,44.495
B='/vsicurl/https://sentinel-cogs.s3.us-west-2.amazonaws.com/'
L={r[1]:r for f in ('data/s2list.json','data/s2summer.json') if os.path.exists(f) for r in json.load(open(f))}
tr=Transformer.from_crs('EPSG:4326','EPSG:32638',always_xy=True)
E0,N0=tr.transform(LON0,LAT0)
def read(name,band,w,e,s,n,res=None):
    p=B+L[name][6]+band+'.tif'
    with rasterio.open(p) as d:
        win=from_bounds(E0+w,N0+s,E0+e,N0+n,d.transform)
        r=res or d.res[0]; shp=(int(round((n-s)/r)),int(round((e-w)/r)))
        a=d.read(window=win,boundless=True,fill_value=0,out_shape=(d.count,)+shp)
        return a
if __name__=='__main__':
    names=sys.argv[1:]
    from PIL import Image,ImageDraw
    def f(n):
        try: return n,read(n,'TCI',-14000,14000,-13000,23000,res=40)
        except Exception as ex: return n,str(ex)
    ims=[]
    with ThreadPoolExecutor(8) as ex:
        for n,a in ex.map(f,names):
            if isinstance(a,str): print(n,a[:200]); continue
            im=Image.fromarray(np.moveaxis(a,0,-1)); ImageDraw.Draw(im).text((6,6),n,fill=(255,0,0)); ims.append(im); print(n,a.mean())
    W=6;w,h=ims[0].size
    S=Image.new('RGB',(W*w,((len(ims)+W-1)//W)*h))
    for k,i in enumerate(ims): S.paste(i,((k%W)*w,(k//W)*h))
    S.thumbnail((2600,2600)); S.save('s2sheet.jpg',quality=85); print(S.size)
