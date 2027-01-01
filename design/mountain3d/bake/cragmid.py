# the mountains around: the same at 10 m, outside the ski area and outside Kazbek's own picture
import numpy as np,cv2,time,os
from tetlib import *
from crag import wide,amplify
import cragcore as cc
from kazbek import up,down
R=10.; N=4096; t0=time.time(); rng=np.random.default_rng(21)
def noise(s): k=max(1,int(s/R/3)); n=N//k+2; q=blur(rng.normal(size=(n,n)),s/R/k); q=cv2.resize(q,(n*k,n*k),interpolation=cv2.INTER_CUBIC)[:N,:N]; return ((q-q.mean())/q.std()).astype(np.float32)
def slope(a): gx,gy=grad(a,R); return np.hypot(gx,gy)
T=np.load('out/mid_h_kz.npy'); X=-20480+(np.arange(N)+.5)*10; Y=24480-(np.arange(N)+.5)*10; XX,YY=np.meshgrid(X,Y); S=.45*(1-sm(5500.,12500.,np.hypot(XX-2040,YY-20780)))
Tu=up(T.astype(np.float64),S).astype(np.float32) # Kazbek as it stands in the picture
sl=slope(wide(Tu,5.)); D,TL=amplify(Tu,R,1.35,1000.,230.,gain=1.2,K=90,need=cv2.dilate((sl>.45).astype(np.uint8),np.ones((41,41),np.uint8))>0); np.save('out/crag_mid.npy',D)
fo=np.load('out/mid_forest.npy'); old=np.load('out/mid_rock3.npy'); hz=np.zeros((N,N),np.float32); z=np.load('out/kz_w.npy'); hz[228:1252,1738:2762]=cv2.resize(z,(1024,1024),interpolation=cv2.INTER_AREA)
ax=np.maximum(np.abs(XX-2020),np.abs(YY-17080)); wz=1-sm(4650.,5060.,ax) # where the close picture rules
w=sm(.55,.80,sl+.04*noise(300.)+.03*noise(90.))*(1-.55*fo)*(1-wz); H=Tu+w*(.90*D)-.25*w*(Tu-TL)
s1=slope(blur(H,.6)); s2=slope(blur(H,1.6)); s3=slope(wide(H,7.)); c1=H-blur(H,2.); c2=H-wide(H,9.); n2,n3,n4=noise(30.),noise(90.),noise(350.)
hi=sm(2500.,3300.,H); q=2.3*(s1-1.04)+1.3*(s2-.94)+.5*(s3-.86)+.050*np.clip(c1,-9,12)+.018*np.clip(c2,-30,40)+.24*n2+.20*n3+.16*n4+.10*(hi-.5); rock=sm(-.42,.42,q)*sm(0,.3,w)*(1-.6*fo); rock=np.maximum(rock,old*(1-sm(.2,.6,w))); rock=rock*(1-wz)+old*wz
# the ski area itself as its own level has it
ch=np.load('out/cc_h.npy'); cr=np.load('out/cc_rock.npy'); M=np.float32([[R/3,0,(X[0]+6144)/3-.5],[0,R/3,(6144-Y[0])/3-.5]]); M[0,2]=(X[0]+6144.)/3-.5; M[1,2]=(6144.-Y[0])/3-.5
dn=lambda a:cv2.warpAffine(blur(a,1.5),M,(N,N),flags=cv2.INTER_LINEAR|cv2.WARP_INVERSE_MAP,borderMode=cv2.BORDER_REPLICATE)
k=1-sm(5400.,5950.,np.maximum(np.abs(XX),np.abs(YY))); H=H*(1-k)+dn(ch)*k; rock=rock*(1-k)+dn(cr)*k
Hs=H-(H-blur(H,.9))*(1-rock)*w*(1-k)*.6; np.save('out/cm_h.npy',down(Hs.astype(np.float64),S).astype(np.float32)); np.save('out/cm_rock.npy',rock.astype(np.float32)); print('w',w.mean(),'rock',rock.mean(),'was',old.mean(),round(time.time()-t0,1))
def pic(H,rk,az=177,el=26): sh=shade(H,R,az,el); return np.clip((.90*(1-rk)+.20*rk)*(.30+.85*sh),0,1)**.8
a,b=pic(Tu,old),pic(Hs,rock); cv2.imwrite('out/cm1.jpg',(np.hstack([cv2.resize(x,(1000,1000),interpolation=cv2.INTER_AREA) for x in (a,b)])*255).astype(np.uint8)); y,x=1400,2700; cv2.imwrite('out/cm2.jpg',(np.hstack([c[y:y+1000,x:x+1000] for c in (a,b)])*255).astype(np.uint8))
