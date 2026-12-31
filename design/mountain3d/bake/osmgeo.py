# Open map vectors -> local metres, saved as one json for the bakes
import pyarrow.parquet as pq,shapely,json,numpy as np
from pyproj import Transformer
tr=Transformer.from_crs('EPSG:4326','EPSG:32638',always_xy=True); E0,N0=tr.transform(44.495,42.51)
def loc(g): return shapely.transform(g,lambda c: np.c_[np.array(tr.transform(c[:,0],c[:,1])).T-[E0,N0]])
def load(t): 
    d=pq.read_table(f'osm/{t}.parquet').to_pylist(); return [(r,loc(shapely.from_wkb(r['geometry']))) for r in d]
def co(g): return [[round(float(a),1) for a in p] for p in shapely.get_coordinates(g)]
o={}
S=load('segment'); o['roads']=[dict(c=r['class'],n=(r.get('names') or {}).get('primary') if r.get('names') else None,sub=r['subtype'],fl=[f for x in (r.get('road_flags') or []) for f in x['values']],p=co(g)) for r,g in S if r['subtype']=='road']
print(len(o['roads'])); import collections; print(collections.Counter(r['c'] for r in o['roads']).most_common())
B=load('building'); o['b']=[dict(p=co(g.exterior if g.geom_type=='Polygon' else max(g.geoms,key=lambda a:a.area).exterior),h=r.get('height'),f=r.get('num_floors'),c=r.get('class'),n=(r.get('names') or {}).get('primary') if r.get('names') else None) for r,g in B]
I=load('infrastructure'); o['inf']=[dict(c=r['class'],s=r['subtype'],n=(r.get('names') or {}).get('primary') if r.get('names') else None,t=g.geom_type,p=co(g)) for r,g in I if r['subtype'] in ('aerialway','power','communication','bridge') or r['class'] in('viewpoint',)]
L=load('land'); o['land']=[dict(c=r['class'],s=r['subtype'],e=r.get('elevation'),n=(r.get('names') or {}).get('primary') if r.get('names') else None,t=g.geom_type,p=co(g) if g.geom_type in('Point','LineString','Polygon') else [co(x) for x in g.geoms]) for r,g in L]
U=load('land_use'); print(collections.Counter((r['subtype'],r['class']) for r,g in U).most_common(20)); W=load('water'); print(collections.Counter((r['subtype'],r['class'],g.geom_type) for r,g in W).most_common(20))
o['water']=[dict(c=r['class'],s=r['subtype'],t=g.geom_type,p=co(g)) for r,g in W]
json.dump(o,open('osm/local.json','w'),ensure_ascii=False)
tk=[r for r in o['roads'] if r['c'] in('trunk','primary','motorway')]; print('trunk',len(tk),[ (r['fl'],len(r['p'])) for r in tk if r['fl']][:20])
