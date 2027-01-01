# the ski area: steep ground away from runs, lifts, roads and houses gets real bands of rock, ribs and gullies
import numpy as np,cv2,time,os,sys
from tetlib import *
from crag import wide
R=3.; N=4096; t0=time.time()
def facedist(m,far=150.): d=cv2.distanceTransform((m<=0).astype(np.uint8),cv2.DIST_L2,5)*R; return np.minimum(d,far)
def noise(rng,s): k=max(1,int(s/R/3)); n=N//k+2; q=blur(rng.normal(size=(n,n)),s/R/k); q=cv2.resize(q,(n*k,n*k),interpolation=cv2.INTER_CUBIC)[:N,:N]; return ((q-q.mean())/q.std()).astype(np.float32)
def slope(a): gx,gy=grad(a,R); return np.hypot(gx,gy)
def snowrock(H,rng,R0=R,bias=0.,f=1.):
    """where rock shows: on walls and ribs, not on ledges and not in gullies. f: texels are f times coarser than they would like to be"""
    s1=slope(blur(H,.8)); s2=slope(blur(H,2.6)); s3=slope(wide(H,16.)); c1=H-blur(H,3.); c2=H-wide(H,20.)
    n1,n2,n3,n4=noise(rng,7.),noise(rng,22.),noise(rng,80.),noise(rng,300.)
    q=2.3*(s1-1.18)+1.3*(s2-1.02)+.5*(s3-.90)+.16*np.clip(c1,-5,6)+.035*np.clip(c2,-16,20)+.18*n1+.20*n2+.18*n3+.16*n4+bias
    return sm(-.40,.40,q),(n1,n2,n3,n4),q
if __name__=='__main__':
    if not os.path.exists('out/core_h_old.npy'): np.save('out/core_h_old.npy',np.load('out/core_h.npy')); np.save('out/core_rock_old.npy',np.load('out/core_rock.npy'))
    T=np.load('out/core_h_old.npy'); D=np.load('out/crag_core.npy'); rng=np.random.default_rng(8)
    gr=np.load('out/core_groom.npy'); ld=np.load('out/core_ld.npy'); rd=np.load('out/core_road.npy'); pad=np.load('out/core_pad.npy'); fo=np.load('out/core_forest.npy')
    keep=sm(28.,95.,facedist(gr>.08))*sm(14.,45.,np.minimum(ld,150))*sm(10.,40.,facedist(rd>.3))*sm(25.,90.,facedist(pad>.5)); sl=slope(wide(T,14.)); w=sm(.57,.82,sl+.05*noise(rng,120.)+.03*noise(rng,40.))*keep*(1-.55*fo); TL=wide(T,25.)
    A=.85; H=T+w*A*D-.30*w*(T-TL); rock,nz,q=snowrock(H,rng); rock*=sm(.0,.30,w)*(1-.6*fo); old=np.load('out/core_rock_old.npy'); rock=np.maximum(rock,old*(1-sm(.2,.6,w))) ; print('w',w.mean(),'rock',rock.mean(),'old',old.mean(),round(time.time()-t0,1))
    Hs=H-(H-blur(H,1.5))*(1-rock)*w*.7; np.save('out/cc_h.npy',Hs.astype(np.float32)); np.save('out/cc_rock.npy',rock.astype(np.float32)); np.save('out/cc_w.npy',w.astype(np.float32))
    def pic(H,rk,az=177,el=26):
        sh=shade(H,R,az,el); c=(.90*(1-rk)+.20*rk)*(.30+.85*sh); return np.clip(c,0,1)**.8
    a,b=pic(T,old),pic(Hs,rock); cv2.imwrite('out/cc1.jpg',(np.hstack([cv2.resize(x,(1000,1000),interpolation=cv2.INTER_AREA) for x in (a,b)])*255).astype(np.uint8))
    y,x=1500,2700; cv2.imwrite('out/cc2.jpg',(np.hstack([c[y:y+1000,x:x+1000] for c in (a,b)])*255).astype(np.uint8))
