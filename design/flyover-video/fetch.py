"""Downloads the winter satellite bands and puts them with the elevation tile on one 10 m grid: data/geo.npz."""
import os;D=os.environ.get('GDATA','data')
import numpy as np,rasterio,json
from rasterio.warp import transform
from scipy.ndimage import map_coordinates
from geo import *
import cv2
# 10 m grid 16x16 km for everything
x=np.arange(-9000,9000,10.);y=np.arange(-12000,8000,10.);X,Y=np.meshgrid(x,y);lon,lat=inv(X,Y)
with rasterio.open(D+'/dem.tif') as d:
    a=d.read(1);r=(lat-d.transform.f)/d.transform.e-.5;c=(lon-d.transform.c)/d.transform.a-.5
    Z=map_coordinates(a,[r,c],order=3,mode='nearest')
out=dict(x=x,y=y,Z=Z.astype('f4'))
import os
os.environ['GDAL_DISABLE_READDIR_ON_OPEN']='EMPTY_DIR'
B='https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/38/T/MN/2026/'
from concurrent.futures import ThreadPoolExecutor
def get(k):
    n,u=k
    with rasterio.open(B+u) as d:
        xs,ys=transform('EPSG:4326',d.crs,lon.ravel(),lat.ravel());xs=np.array(xs).reshape(X.shape);ys=np.array(ys).reshape(X.shape)
        w=rasterio.windows.from_bounds(xs.min()-50,ys.min()-50,xs.max()+50,ys.max()+50,d.transform)
        im=d.read(window=w,boundless=True).astype('f4');t=d.window_transform(w)
        r=(ys-t.f)/t.e-.5;c=(xs-t.c)/t.a-.5
        return n,np.stack([map_coordinates(q,[r,c],order=1) for q in im],-1).squeeze()
J=[('mar','3/S2A_38TMN_20260311_1_L2A/TCI.tif'),('jan','1/S2B_38TMN_20260130_0_L2A/TCI.tif'),('mar08','3/S2A_38TMN_20260311_1_L2A/B08.tif'),('mar04','3/S2A_38TMN_20260311_1_L2A/B04.tif')]
with ThreadPoolExecutor(4) as e:
    for n,v in e.map(get,J): out[n]=v; print(n,v.shape,v.mean())
np.savez_compressed(D+'/geo.npz',**out)
