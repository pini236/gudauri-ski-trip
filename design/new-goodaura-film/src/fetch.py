# Real ground, free sources: Copernicus GLO-30 height and one Sentinel-2 L2A scene (7 Jan 2026) -> local grids, x east, y north
import numpy as np,rasterio,urllib.request,os
from pyproj import CRS
from rasterio.transform import from_origin
from rasterio.warp import reproject,Resampling
from paths import G,WORK
os.environ['AWS_NO_SIGN_REQUEST']='YES'
DEM='https://copernicus-dem-30m.s3.amazonaws.com/Copernicus_DSM_COG_10_N42_00_E044_00_DEM/Copernicus_DSM_COG_10_N42_00_E044_00_DEM.tif'
S2='https://sentinel-cogs.s3.us-west-2.amazonaws.com/sentinel-s2-l2a-cogs/38/T/MN/2026/1/S2A_38TMN_20260107_0_L2A/'
crs=CRS.from_proj4('+proj=aeqd +lat_0=42.51 +lon_0=44.495 +ellps=WGS84 +units=m'); H=16000
def grid(src,res):
    n=int(2*H/res); o=np.zeros((n,n),np.float32)
    with rasterio.open(src) as d: reproject(rasterio.band(d,1),o,dst_transform=from_origin(-H,H,res,res),dst_crs=crs,resampling=Resampling.cubic)
    return o
t=WORK+'/cop30.tif'
if not os.path.exists(t): urllib.request.urlretrieve(DEM,t)
np.save(G+'dem20.npy',grid(t,20)); np.save(G+'s2a.npy',np.stack([grid(S2+b+'.tif',10) for b in('B04','B03','B02','B08')],-1))
