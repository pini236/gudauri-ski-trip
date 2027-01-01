import sys,json
from encode import *
from surface import px,ll,N as NN
T0,T1=485.,1095.
sm=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
half=lambda a,f=2: cv2.resize(a,(a.shape[1]//f,a.shape[0]//f),interpolation=cv2.INTER_AREA)
# time <-> byte: fine steps around sunrise (first light) and sunset (last light)
# one minute a step while the sun is low, coarser toward the middle of the day
def tfirst(t): return np.interp(t,[485,630,720,800,1095],[0,150,205,228,255])
def tlast(t): return np.interp(t,[485,780,860,950,1095],[0,27,50,105,255])
def suns(n,f,q=92,fg=2):
    a1,b1,a2,b2=np.load(f'out/{n}_sun.npy'); none=(b2<=0); 
    a1=np.where(none,1095.,a1); b2=np.where(none,485.,b2); gap=(a2-b1)*(~none); mid=np.where(gap>0,(a2+b1)/2,0.)
    F=half(tfirst(a1).astype(np.float32),f); L=half(tlast(b2).astype(np.float32),f); gray(F,f'{n}_s0.webp',q); gray(L,f'{n}_s1.webp',q)
    g=(gap>4).astype(np.float32); w=half(g,f*fg); m=half((mid*g).astype(np.float32),f*fg)
    # spread the middle of the gap into gap-free ground so that filtering is safe
    W,M=w.copy(),m.copy()
    for k in range(9): s=2**k; W2=cv2.GaussianBlur(w,(0,0),s); M2=cv2.GaussianBlur(m,(0,0),s); W=np.where(W<.02,W2,W); M=np.where(W<=W2+1e-9,np.where(W==W2,M2,M),M)
    mm=np.where(W>1e-5,M/np.maximum(W,1e-5),790.); gray((mm-T0)/(T1-T0)*255,f'{n}_g0.webp',88); hw=half((gap/2).astype(np.float32),f*fg); gray(np.where(hw>1,np.sqrt(np.minimum(hw,200)/200)*240+12,0),f'{n}_g1.webp',88)
    print(n,'sun MB',[round(os.path.getsize(OUT+f'{n}_{k}.webp')/1e6,2) for k in('s0','s1','g0','g1')],'gap share',float(g.mean().round(3)),'no sun',float(none.mean().round(3)),flush=True)
def ao(n,f):
    a=np.load(f'out/{n}_ao.npy'); h=np.load(f'out/{n}_h.npy'); r={'core':3.,'mid':10.,'far':80.}[n]; gy,gx=np.gradient(cv2.GaussianBlur(h,(0,0),1.2),r); nz=1/np.sqrt(1+gx*gx+gy*gy); o=np.clip(a*2/(1+nz),0,1); return half(o.astype(np.float32),f)
def core():
    h=np.load('out/core_h.npy'); relief(h,'core',3.,9.,90,900.,.1,'webp')
    gray(np.load('out/core_rock.npy')*255,'core_rock.webp',72); fo=np.load('out/core_forest.npy'); a=ao('core',4); im=np.stack([a*255,half(fo,4)*255,half(np.load('out/core_ever.npy'),4)*255],-1); Image.fromarray(np.clip(im,0,255).astype(np.uint8)).save(OUT+'core_m.jpg',quality=88,subsampling=0,optimize=True)
    # signed distances to the edge of the road and of the groomed snow (metres*8 around 128)
    rd=np.load('out/core_road.npy'); gr=np.load('out/core_groom.npy')
    def sdf(m,k): a=cv2.distanceTransform((m>.5).astype(np.uint8),cv2.DIST_L2,5); b=cv2.distanceTransform((m<=.5).astype(np.uint8),cv2.DIST_L2,5); return np.clip(128+(np.where(m>.5,a-.5,-(b-.5))*3.)*k,0,255).astype(np.float32)
    Image.fromarray(np.stack([half(sdf(rd,14.)),half(sdf(gr,5.)),half(sdf(gr,5.))],-1).clip(0,255).astype(np.uint8)).save(OUT+'core_l.jpg',quality=90,subsampling=0,optimize=True)
    print('core masks',[ (k,round(os.path.getsize(OUT+k)/1e6,2)) for k in('core_rock.webp','core_m.jpg','core_l.jpg')],flush=True)
def mid():
    h=np.load('out/mid_h.npy'); relief(h,'mid',10.,24.,88,800.,.1,'webp'); gray(np.load('out/mid_rock.npy')*255,'mid_rock.webp',74); a=ao('mid',4); im=np.stack([a*255,half(np.load('out/mid_forest.npy'),4)*255,half(np.load('out/mid_ever.npy'),4)*255],-1); Image.fromarray(np.clip(im,0,255).astype(np.uint8)).save(OUT+'mid_m.jpg',quality=86,subsampling=0,optimize=True); print('mid masks',[ (k,round(os.path.getsize(OUT+k)/1e6,2)) for k in('mid_rock.webp','mid_m.jpg')],flush=True)
def far():
    h=np.load('out/far_h.npy'); relief(h,'far',80.,120.,88,0.,.1,'webp')
    # rock on the far mountains by slope
    gy,gx=np.gradient(h,80.); s=np.hypot(gx,gy); rk=sm(.62,1.15,s)*sm(1500,2300,h)*.8; a=ao('far',2); snow=sm(900,1500,h+150*cv2.GaussianBlur(np.random.default_rng(1).normal(size=h.shape).astype(np.float32),(0,0),3)*6)
    Image.fromarray(np.clip(np.stack([a*255,half(rk.astype(np.float32))*255,half(snow.astype(np.float32))*255],-1),0,255).astype(np.uint8)).save(OUT+'far_m.jpg',quality=86,subsampling=0,optimize=True)
def sky():
    z=np.load('out/sky.npz'); json.dump({'EL':z['EL'].tolist(),'az':z['az'].round(5).tolist(),'elv':z['elv'].round(5).tolist(),'IR':z['IR'].round(7).tolist(),'TR':z['TR'].round(5).tolist(),'alts':z['alts'].tolist(),'shape':list(z['SK'].shape)},open(OUT+'sky.json','w')); np.float16(np.clip(z['SK'],0,60000)*1000).tofile(OUT+'sky.bin'); print('sky.bin MB',os.path.getsize(OUT+'sky.bin')/1e6)
if __name__=='__main__':
    t=time.time(); J=[core,mid,far,sky,lambda:suns('core',2),lambda:suns('mid',2),lambda:suns('far',1,90,2)]
    if len(sys.argv)>1: J=[globals()[a] for a in sys.argv[1:]]
    with ThreadPoolExecutor(3) as ex: [f.result() for f in [ex.submit(j) for j in J]]
    print('total MB',sum(os.path.getsize(OUT+f) for f in os.listdir(OUT) if not f.startswith('t'))/1e6,time.time()-t)
