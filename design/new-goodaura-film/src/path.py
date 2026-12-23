import json,numpy as np
from scipy import ndimage as ni
from scipy.interpolate import CubicSpline
from pyproj import Transformer
from paths import G,REPO
T=Transformer.from_crs('EPSG:4326','+proj=aeqd +lat_0=42.51 +lon_0=44.495 +ellps=WGS84 +units=m',always_xy=True)
D=json.load(open(REPO+'/site/data/runs-and-lifts.json'))
P={p['key']:p for p in D['pistes']}; L={(l['name'] or str(l['id'])):l for l in D['lifts']}
def xy(g): g=np.array(g); x,y=T.transform(g[:,1],g[:,0]); return np.stack([x,y],1)
h10=np.load(G+'h10.npy',mmap_mode='r')
def hs(x,y,a=h10): return ni.map_coordinates(a[1500:2300,1300:2100],[(16000-np.asarray(y))/10-.5-1500,(np.asarray(x)+16000)/10-.5-1300],order=3)
def center():
    k=xy(P['Kikilo 1']['segs'][-1]['g'])[-4:-1]; n=xy(P['New Goodaura']['segs'][0]['g'])
    g=[s for s in P['Goodaura 2']['segs'] if s['id']==1259783831][0]['g']; a=xy(g)
    # the OSM way continues New Goodaura -> Goodaura 2 at the joint
    q=np.concatenate([k,n]); d=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]; s0=d[len(k)]
    e=xy([[42.476282,44.494576]]); 
    q=np.concatenate([q,e,a[1:6]]); d=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]
    s=np.arange(0,d[-1],1.); p=np.stack([np.interp(s,d,q[:,i]) for i in (0,1)],1)
    p=ni.gaussian_filter1d(p,14,axis=0,mode='nearest'); d=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]
    s=np.arange(0,d[-1],1.); return np.stack([np.interp(s,d,p[:,i]) for i in (0,1)],1),s0
if __name__=='__main__':
    c,s0=center(); z=hs(c[:,0],c[:,1]); print(len(c),'start at',s0,L.keys())
    t=np.gradient(c,axis=0); az=np.degrees(np.arctan2(t[:,0],t[:,1]))%360
    for i in range(0,len(c),40): print(i-int(s0),c[i].round(),round(float(z[i]),1),'az',round(az[i]),'slope%',round(float((z[max(i-15,0)]-z[min(i+15,len(z)-1)])/30*100),1))
    for k in ['New Goodaura','Kikilo','Goodaura','Soliko','Shino']:
        q=xy(L[k]['g']); print(k,q[0].round(),q[-1].round())
