# winter scenes of the neighbouring tiles, to find a real sea of cloud lit by a low sun
import urllib.request, urllib.parse, re, json
from concurrent.futures import ThreadPoolExecutor
B='https://sentinel-cogs.s3.us-west-2.amazonaws.com/'
def ls(prefix):
    out=[];tok=None
    while True:
        u=f"{B}?list-type=2&prefix={prefix}&delimiter=/"+(f"&continuation-token={urllib.parse.quote(tok)}" if tok else '')
        x=urllib.request.urlopen(u,timeout=40).read().decode(); out+=re.findall(r'<CommonPrefixes><Prefix>(.*?)</Prefix>',x); m=re.search(r'<NextContinuationToken>(.*?)</NextContinuationToken>',x)
        if not m: return out
        tok=m.group(1)
jobs=[(t,y,m) for t in ('38/T/MM','38/T/MN','38/T/LM','38/T/LN','38/T/NM') for y in range(2019,2027) for m in (11,12,1,2)]
def f(j):
    t,y,m=j; r=[]
    try: ps=ls(f'sentinel-s2-l2a-cogs/{t}/{y}/{m}/')
    except Exception as e: return []
    for p in ps:
        n=p.rstrip('/').split('/')[-1]
        try: d=json.load(urllib.request.urlopen(B+p+n+'.json',timeout=30)); q=d['properties']; r.append((q.get('datetime','')[:16],n,round(q.get('eo:cloud_cover',-1),1),round(q.get('view:sun_azimuth',0),1),round(q.get('view:sun_elevation',0),1),q.get('s2:nodata_pixel_percentage',0),p))
        except Exception: pass
    return r
R=[]
with ThreadPoolExecutor(24) as ex:
    for r in ex.map(f,jobs): R+=r
json.dump(R,open('sea/list.json','w')); g=[r for r in R if 12<r[2]<85 and (r[5] or 0)<40]; print(len(R),len(g))
