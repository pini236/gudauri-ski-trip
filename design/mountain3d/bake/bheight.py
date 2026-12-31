# Building heights raster for shadows + one clean building list for the page
import json,numpy as np,cv2
from surface import px,N
D=json.load(open('osm/local.json')); G=json.load(open('/home/user/gudauri-ski-trip/site/data/buildings.json')); from pyproj import Transformer
tr=Transformer.from_crs('EPSG:4326','EPSG:32638',always_xy=True); E0,N0=tr.transform(44.495,42.51)
K=111320.0
def g2l(p): # repo file: metres from lat0/lon0, y south -> our frame
    a=np.array(p,float); lat=42.51-a[:,1]/110540.; lon=44.495+a[:,0]/(111320.*np.cos(np.radians(42.51))); x,y=tr.transform(lon,lat); return np.c_[np.array(x)-E0,np.array(y)-N0]
def area(p): x,y=p[:,0],p[:,1]; return .5*abs(np.dot(x,np.roll(y,-1))-np.dot(y,np.roll(x,-1)))
out=[]; bl=[]; ng=[]
for b in G['b']:
    p=g2l(b['p']); ng.append(p.mean(0)); out.append({'p':p.round(1).tolist(),'h':b['h'],'rh':b.get('rh',0),'s':b['look'],'n':b.get('n','')})
ng=np.array(ng); print('ng centre',ng.mean(0))
rs=np.random.default_rng(4); skipped=0
for b in D['b']:
    p=np.array(b['p'],float); p=p[:-1] if np.allclose(p[0],p[-1]) else p; c=p.mean(0); 
    if abs(c[0])>6100 or abs(c[1])>6100: continue
    if np.hypot(*(ng-c).T).min()<14: skipped+=1; continue
    A=area(p); 
    if A<18: continue
    h=b.get('h') or (b.get('f') or 0)*3.1 or (4.2+2.2*rs.random() if A<120 else 6.5+3*rs.random() if A<350 else 10+5*rs.random())
    out.append({'p':p.round(1).tolist(),'h':round(float(h),1),'rh':round(float(min(5.5,1.6+.09*np.sqrt(A)*2)),1),'s':'','n':b.get('n') or ''})
print(len(out),'buildings, replaced',skipped); json.dump(out,open('out/buildings.json','w'))
m=np.zeros((N,N),np.float32)
for b in out: t=np.zeros((1,1)); cv2.fillPoly(m,[np.round(px(b['p'])*16).astype(np.int32)],float(b['h']+.5*b['rh']),cv2.LINE_8,4)
np.save('out/core_bh.npy',m); print((m>0).sum())
