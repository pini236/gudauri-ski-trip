import json,math,numpy as np
from scipy.ndimage import map_coordinates,gaussian_filter
from geo_paths import R,S
LAT0,LON0=42.476,44.497
KY=111132.95-559.85*math.cos(2*math.radians(LAT0))+1.175*math.cos(4*math.radians(LAT0));KX=111412.84*math.cos(math.radians(LAT0))-93.5*math.cos(3*math.radians(LAT0))
def xy(lat,lon):return (np.asarray(lon)-LON0)*KX,(np.asarray(lat)-LAT0)*KY
def ll(x,y):return np.asarray(y)/KY+LAT0,np.asarray(x)/KX+LON0
class Dem:
    def __init__(s,f,sm=0):
        d=np.load(f);s.h=d['h'].astype(float);s.z=int(d['z']);s.x0=int(d['x0']);s.y0=int(d['y0'])
        if sm:s.h=gaussian_filter(s.h,sm)
    def __call__(s,x,y):
        la,lo=ll(x,y);n=2**s.z
        px=((lo+180)/360*n-s.x0)*256-.5;py=((1-np.arcsinh(np.tan(np.radians(la)))/np.pi)/2*n-s.y0)*256-.5
        r=map_coordinates(s.h,[np.atleast_1d(py),np.atleast_1d(px)],order=1,mode='nearest');return r if np.ndim(py) else float(r[0])
rl=json.load(open(R+'runs-and-lifts.json'))
def seg(i):
    for p in rl['pistes']:
        for q in p['segs']:
            if q['id']==i:return np.stack(xy(*np.array(q['g'])[:,:2].T),1)
def lift(n):
    for l in rl['lifts']:
        if l['name']==n:return np.stack(xy(*np.array(l['g'])[:,:2].T),1)
