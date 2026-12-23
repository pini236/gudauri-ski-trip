"""Real data -> local metres. Origin: lat0 42.51 lon0 44.495 (same as the app), x east, y NORTH here."""
import json,numpy as np
from pyproj import Transformer
LAT0,LON0=42.51,44.495
_f=Transformer.from_crs('EPSG:4326',f'+proj=aeqd +lat_0={LAT0} +lon_0={LON0} +datum=WGS84',always_xy=True)
_i=Transformer.from_crs(f'+proj=aeqd +lat_0={LAT0} +lon_0={LON0} +datum=WGS84','EPSG:4326',always_xy=True)
def xy(ll): ll=np.asarray(ll,float); return np.stack(_f.transform(ll[...,1],ll[...,0]),-1)
def inv(x,y): return _i.transform(x,y)
