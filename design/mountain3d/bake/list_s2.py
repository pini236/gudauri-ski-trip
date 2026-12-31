import urllib.request, re, json, sys
from concurrent.futures import ThreadPoolExecutor
B='https://sentinel-cogs.s3.us-west-2.amazonaws.com/'
def ls(prefix,delim='/'):
    out=[];tok=None
    while True:
        u=f"{B}?list-type=2&prefix={prefix}&delimiter={delim}"+(f"&continuation-token={urllib.parse.quote(tok)}" if tok else '')
        x=urllib.request.urlopen(u,timeout=40).read().decode()
        out+=re.findall(r'<CommonPrefixes><Prefix>(.*?)</Prefix>',x)
        m=re.search(r'<NextContinuationToken>(.*?)</NextContinuationToken>',x)
        if not m: return out
        tok=m.group(1)
import urllib.parse
jobs=[(y,m) for y,ms in ((2019,(1,2,3,12)),(2020,(1,2,3,12)),(2021,(1,2,3,12)),(2022,(1,2,3,12)),(2023,(1,2,3,12)),(2024,(1,2,3,12)),(2025,(1,2,3,12)),(2026,(1,2,3,4,12))) for m in ms]
def f(j):
    y,m=j; r=[]
    try: ps=ls(f'sentinel-s2-l2a-cogs/38/T/MN/{y}/{m}/')
    except Exception as e: return [('ERR',str(e))]
    for p in ps:
        n=p.rstrip('/').split('/')[-1]
        try:
            d=json.load(urllib.request.urlopen(B+p+n+'.json',timeout=30)); pr=d['properties']
            r.append((pr.get('datetime','')[:16],n,round(pr.get('eo:cloud_cover',-1),1),round(pr.get('view:sun_azimuth',0),1),round(pr.get('view:sun_elevation',0),1),round(pr.get('s2:snow_ice_percentage',pr.get('s2:snow_ice_percentage',-1)) or -1,1),p))
        except Exception as e: r.append(('?',n,str(e)[:40],0,0,0,p))
    return r
R=[]
with ThreadPoolExecutor(12) as ex:
    for r in ex.map(f,jobs): R+=r
R.sort(key=lambda a:str(a[0]))
json.dump(R,open('s2list.json','w'))
good=[r for r in R if isinstance(r[2],(int,float)) and r[2]>=0 and r[2]<25]
print(len(R),len(good))
for r in good: print(*r[:6])
