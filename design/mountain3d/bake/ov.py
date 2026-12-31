import requests,re,io,sys,time,json
import pyarrow as pa,pyarrow.parquet as pq,pyarrow.compute as pc
from concurrent.futures import ThreadPoolExecutor
B='https://overturemaps-us-west-2.s3.us-west-2.amazonaws.com/'; REL='release/2026-12-16.0/'
BB=(44.36,42.40,44.66,42.66)
s=requests.Session(); s.mount('https://',requests.adapters.HTTPAdapter(pool_connections=32,pool_maxsize=32,max_retries=3))
def ls(p):
    out=[];tok=None
    while True:
        x=s.get(B,params={'list-type':'2','prefix':p,**({'continuation-token':tok} if tok else {})},timeout=40).text
        out+=re.findall(r'<Key>([^<]*)</Key>.*?<Size>(\d+)</Size>',x); m=re.search(r'<NextContinuationToken>(.*?)</Next',x)
        if not m: return [(a,int(b)) for a,b in out]
        tok=m.group(1)
class RF(io.RawIOBase):
    def __init__(f,k,n): f.k=k;f.n=n;f.p=0;f.c=None
    def seekable(f): return True
    def readable(f): return True
    def tell(f): return f.p
    def seek(f,o,w=0): f.p={0:o,1:f.p+o,2:f.n+o}[w]; return f.p
    def read(f,n=-1):
        if n<0: n=f.n-f.p
        if n==0: return b''
        a=f.p;b=min(a+n,f.n)
        if f.c and f.c[0]<=a and b<=f.c[0]+len(f.c[1]): d=f.c[1][a-f.c[0]:b-f.c[0]]
        else:
            r=s.get(B+f.k,headers={'Range':f'bytes={a}-{b-1}'},timeout=60); r.raise_for_status(); d=r.content
        f.p=b; return d
def one(a):
    k,n=a; f=RF(k,n); t0=max(0,n-(1<<20)); r=s.get(B+k,headers={'Range':f'bytes={t0}-{n-1}'},timeout=60); f.c=(t0,r.content)
    try: pf=pq.ParquetFile(pa.PythonFile(f,'r'))
    except Exception as e: return k,'ERR '+str(e)[:100]
    md=pf.metadata; ix={md.schema.column(i).path:i for i in range(md.num_columns)}; g=[]
    for i in range(md.num_row_groups):
        rg=md.row_group(i); st=[rg.column(ix[c]).statistics for c in ('bbox.xmin','bbox.xmax','bbox.ymin','bbox.ymax')]
        if any(x is None for x in st): g.append(i); continue
        if st[0].min<=BB[2] and st[1].max>=BB[0] and st[2].min<=BB[3] and st[3].max>=BB[1]: g.append(i)
    if not g: return k,None
    out=[]
    for i in g:
        t=pf.read_row_group(i); b=t['bbox'].combine_chunks(); m=pc.and_(pc.and_(pc.less_equal(b.field('xmin'),BB[2]),pc.greater_equal(b.field('xmax'),BB[0])),pc.and_(pc.less_equal(b.field('ymin'),BB[3]),pc.greater_equal(b.field('ymax'),BB[1]))); t=t.filter(m)
        if t.num_rows: out.append(t)
    return k,(pa.concat_tables(out) if out else None)
if __name__=='__main__':
    for ty in sys.argv[1:]:
        t0=time.time(); th,t=ty.split('/'); L=ls(f'{REL}theme={th}/type={t}/'); res=[];err=0
        with ThreadPoolExecutor(24) as ex:
            for k,r in ex.map(one,L):
                if isinstance(r,str): err+=1; print(r)
                elif r is not None: res.append(r)
        T=pa.concat_tables(res) if res else None
        if T is not None: pq.write_table(T,f'osm/{t}.parquet')
        print(ty,len(L),'files',err,'err',T.num_rows if T is not None else 0,'rows',round(time.time()-t0,1),'s',flush=True)
