# Winter surface of the core area (12.288 km, 3 m): bare relief -> roads, pads -> snow cover -> groomed runs -> rock/forest/road masks
import numpy as np,cv2,json,time,sys
import numba as nb
from sfs import blur
t0=time.time(); R=3.0; N=4096; X0,Y1=-6144.,6144.
def lg(*a): print(round(time.time()-t0,1),*a,flush=True)
D=json.load(open('osm/local.json')); RL=json.load(open('/home/user/gudauri-ski-trip/site/data/runs-and-lifts.json'))
from pyproj import Transformer
tr=Transformer.from_crs('EPSG:4326','EPSG:32638',always_xy=True); E0,N0=tr.transform(44.495,42.51)
def ll(g): a=np.array(g,float); x,y=tr.transform(a[:,1],a[:,0]); return np.c_[np.array(x)-E0,np.array(y)-N0]
def px(p): p=np.asarray(p,float); return np.c_[(p[:,0]-X0)/R-.5,(Y1-p[:,1])/R-.5]
def lines(ps,w=1,val=1,dt=np.uint8):
    m=np.zeros((N,N),dt)
    for p in ps: cv2.polylines(m,[np.round(px(p)*16).astype(np.int32)],False,val,w,cv2.LINE_8,4)
    return m
def dist(m,pad=90): # exact near the lines, 999 further than ~pad texels
    ys=np.flatnonzero(m.any(1)); xs=np.flatnonzero(m.any(0)); o=np.full(m.shape,999.,np.float32)
    if len(ys)==0: return o
    a,b,c,d=max(ys[0]-pad,0),min(ys[-1]+pad,N),max(xs[0]-pad,0),min(xs[-1]+pad,N); o[a:b,c:d]=cv2.distanceTransform((m[a:b,c:d]==0).astype(np.uint8),cv2.DIST_L2,5)*R; return o
def crop10(a): # 10 m centre grid -> core 3 m
    M=np.float32([[R/10,0,(X0+20480)/10+R/20-.5],[0,R/10,(24480-Y1)/10+R/20-.5]]); return cv2.warpAffine(a,M,(N,N),flags=cv2.INTER_CUBIC|cv2.WARP_INVERSE_MAP,borderMode=cv2.BORDER_REPLICATE)
sm=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
@nb.njit(parallel=True,fastmath=True)
def slope(h,r):
    n,m=h.shape; o=np.empty_like(h)
    for i in nb.prange(n):
        a=max(i-1,0); b=min(i+1,n-1)
        for j in range(m):
            c=max(j-1,0); d=min(j+1,m-1); gx=(h[i,d]-h[i,c])/((d-c)*r); gy=(h[b,j]-h[a,j])/((b-a)*r); o[i,j]=np.sqrt(gx*gx+gy*gy)
    return o
@nb.njit(parallel=True,fastmath=True)
def settle(S,B,k,it,mind): # diffuse the snow surface, never below the ground
    n,m=S.shape; T=S.copy()
    for q in range(it):
        A,C=(S,T) if q%2==0 else (T,S)
        for i in nb.prange(1,n-1):
            for j in range(1,m-1):
                l=A[i-1,j]+A[i+1,j]+A[i,j-1]+A[i,j+1]-4*A[i,j]; l2=A[i-1,j-1]+A[i+1,j-1]+A[i-1,j+1]+A[i+1,j+1]-4*A[i,j]
                v=A[i,j]+k[i,j]*(.16*l+.04*l2); f=B[i,j]+mind[i,j]; C[i,j]=v if v>f else f
    return S if it%2==0 else T
if __name__=='__main__':
    B=(np.load('out/core_base_f.npy')+np.load('out/core_det.npy')).astype(np.float32)
    rf=np.load('out/rockfr.npy'); rock10=np.clip(.55*rf[0]+.45*rf[1],0,1); fo10=np.load('out/forest10.npy'); ev10=np.load('out/everg10.npy')
    rk=np.clip(crop10(rock10),0,1); fo=np.clip(crop10(cv2.GaussianBlur(fo10,(0,0),.7)),0,1); ev=np.clip(crop10(cv2.GaussianBlur(ev10,(0,0),1.)),0,1); lg('in',B.shape)
    # --- roads -------------------------------------------------------
    cls={'trunk':(4.8,1.),'primary':(4.5,1.),'secondary':(3.6,.8),'tertiary':(3.4,.7),'residential':(2.8,.55),'unclassified':(2.6,.5),'service':(2.4,.5)}
    road=np.zeros((N,N),np.float32); rh=B.copy()
    skip=lambda r: any(f in('is_tunnel','is_under_construction') for f in r['fl'])
    for c in ('service','unclassified','residential','tertiary','secondary','primary','trunk'):
        L=[r['p'] for r in D['roads'] if r['c']==c and not skip(r)]
        if not L: continue
        w,v=cls[c]; m=lines(L); d=dist(m); g=blur(np.where(d<6,B,0),5)/np.maximum(blur((d<6).astype(np.float32),5),1e-4)
        k=1-sm(w*.9,w+5.5,d); k=np.where(blur((d<6).astype(np.float32),5)>1e-3,k,0); B=B*(1-k)+g*k; road=np.maximum(road,v*(1-sm(w-.9,w+.9,d)))
        # ploughed banks
        B+=.55*np.exp(-((d-w-1.6)/1.2)**2)*(v>.45)
    lg('roads',road.mean())
    # --- buildings: flat pads -----------------------------------------
    pad=np.zeros((N,N),np.uint8)
    for b in D['b']:
        p=px(b['p']); 
        if p.min()<-20 or p.max()>N+20: continue
        cv2.fillPoly(pad,[np.round(p*16).astype(np.int32)],1,cv2.LINE_8,4)
    pd=dist(pad); g=blur(np.where(pd<9,B,0),4)/np.maximum(blur((pd<9).astype(np.float32),4),1e-4); k=np.where(pd<20,1-sm(4,16,pd),0); B=B*(1-k)+np.where(k>0,g,0)*k
    lg('pads')
    # --- runs ----------------------------------------------------------
    W={'green':19,'blue':18,'red':16,'black':12}; groom=np.zeros((N,N),np.float32); rc=[]; runpx=[]
    for p in RL['pistes']:
        for s in p['segs']:
            q=ll(s['g'])
            if s.get('area'): 
                m=np.zeros((N,N),np.uint8); cv2.fillPoly(m,[np.round(px(q)*16).astype(np.int32)],1,cv2.LINE_8,4); d=np.where(m>0,0,dist(m)); g=1-sm(0,8,d)
            else:
                w=W[p['color']]*(0.45 if p.get('kind')=='ski-way' else 1); d=dist(lines([q])); g=(1-sm(w-3,w+5,d))*(0.55 if p['color']=='black' else 1)
            groom=np.maximum(groom,g)
    lg('runs',groom.mean())
    # --- snow ----------------------------------------------------------
    s1=slope(cv2.GaussianBlur(B,(0,0),1.2),R); s2=slope(B,R); cv=blur(B,5)-B; cv2_=blur(B,14)-B
    ld=dist(lines([ll(l['g']) for l in RL['lifts']])); rdd=dist((road>.35).astype(np.uint8)); bdc=dist(cv2.morphologyEx(cv2.resize(pad,(N//4,N//4),interpolation=cv2.INTER_AREA),cv2.MORPH_CLOSE,np.ones((3,3),np.uint8)).repeat(4,0).repeat(4,1))
    rk=rk*sm(20,60,bdc)*sm(8,22,ld)*np.where(s1>.55,1,sm(8,26,rdd)); rkf=np.clip(rk*(1-fo),0,1)
    depth=(1.25*(1-sm(.75,1.45,s1))+.2*(1-sm(1.2,2.2,s2)))*(1+np.clip(cv*.5+cv2_*.16,-.75,1.6))*(1-.85*sm(.15,.75,rkf))*(1-road)*(1-.8*(pd<3)); depth=np.maximum(depth,0)
    S=B+depth; kd=np.clip(depth/1.2,0,1)*(1-road)
    S=settle(S.copy(),B,(kd*.8).astype(np.float32),8,np.zeros((N,N),np.float32)); lg('snow',depth.mean())
    # groomed: wide smooth ribbon with a soft edge and a little berm
    Sg=blur(S,4.2); Sg=blur(Sg*groom+S*(1-groom),2.6); S2=S*(1-groom)+Sg*groom; S=S2; lg('groom')
    # --- rock mask: keep the satellite's fraction, decide where by relief
    pr=1.9*np.clip(B-blur(B,6),-6,6)/3+1.1*np.clip(B-blur(B,2),-3,3)+2.4*s2+.8*s1+2.*np.clip(.12-(S-B),-1,.12); rng=np.random.default_rng(2)
    n1=cv2.resize(rng.normal(size=(N//2,N//2)).astype(np.float32),(N,N),interpolation=cv2.INTER_CUBIC); n2=rng.normal(size=(N,N)).astype(np.float32); pr+=.32*n1+.12*cv2.GaussianBlur(n2,(0,0),.7)
    mu=blur(pr,9); sd=np.sqrt(np.maximum(blur(pr*pr,9)-mu*mu,1e-3)); z=(pr-mu)/sd
    from scipy.special import ndtri
    f=np.clip(cv2.GaussianBlur(rkf,(0,0),1.2)*1.12-.02,0,1); th=ndtri(np.clip(1-f,.002,.998)).astype(np.float32); th=np.where(f<.012,9,th)
    rock=np.clip((z-th)*.42+.5,0,1)*(f>.012)*(1-sm(.2,.6,groom))*(1-sm(.1,.4,road))*(pd>1); lg('rock',rock.mean(),rkf.mean())
    rs=sm(.42,.62,rock); S=np.where(rs>.5,np.minimum(S,B+.12),S); S=S*(1-.85*rs)+.85*rs*B
    for n,a in (('core_ld',np.minimum(ld,999.)),('core_h',S),('core_B',B),('core_rock',rock),('core_road',road),('core_groom',groom),('core_forest',fo),('core_ever',ev),('core_pad',(pd<1).astype(np.float32)),('core_depth',S-B)): np.save(f'out/{n}.npy',a.astype(np.float32))
    lg('saved')
