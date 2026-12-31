# Download raw Sentinel-2 L2A bands for the mid domain (40.96 km, 10 m), centre (0,+4000) m from the origin
import sys,numpy as np,time,os
from concurrent.futures import ThreadPoolExecutor
import s2get
W,Eb,S,N=-20480,20480,-16480,24480
def job(a):
    n,b=a; f=f'mid/{n}_{b}.npy'
    if os.path.exists(f): return f,'have'
    for k in range(4):
        try:
            t=time.time(); x=s2get.read(n,b,W,Eb,S,N,res=10)[0].astype(np.uint16); np.save(f,x); return f,x.shape,int(x.mean()),round(time.time()-t,1)
        except Exception as e: err=str(e)[:150]; time.sleep(2*(k+1))
    return f,'ERR',err
if __name__=='__main__':
    names=sys.argv[1].split(','); bands=sys.argv[2].split(',')
    with ThreadPoolExecutor(10) as ex:
        for r in ex.map(job,[(n,b) for n in names for b in bands]): print(*r,flush=True)
