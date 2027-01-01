# second half of snowbake.py while it is being tuned: from the joined relief to the slopes of snow
import numpy as np,cv2,sys,time
from tetlib import *
t0=time.time(); H=np.load('out/snow_tile.npy')[3]; n=H.shape[0]; pd=160
pw=lambda a: np.pad(a,pd,mode='wrap'); cu=lambda a: a[pd:-pd,pd:-pd]; bl=lambda a,s: cu(blur(pw(a),s))
sl=lambda q: ((np.roll(q,-1,1)-np.roll(q,1,1))/4.,(np.roll(q,-1,0)-np.roll(q,1,0))/4.)
# the grid of the scan goes, the lips of the ground stay: each slope is averaged only with its like
h=bl(H,1.25); ga,gd=sl(h); G=np.dstack([ga,gd,np.zeros_like(ga)]).astype(np.float32); G=np.pad(G,((pd,pd),(pd,pd),(0,0)),mode='wrap')
for k,(sc,ss) in enumerate(((.10,3.),(.07,3.4),(.055,3.6))): G=cv2.bilateralFilter(G,-1,sc,ss)
G=G[pd:-pd,pd:-pd]; fa,fd=G[...,0],G[...,1]
# snow takes the sharpest stones down: no slope of the small forms beyond what snow holds
m=np.hypot(fa,fd); lim=.34; k=np.where(m>1e-4,lim*np.tanh(m/lim)/np.maximum(m,1e-4),1.); fa=fa*k; fd=fd*k
stone=np.clip((bl(np.abs(H-bl(H,2.)),2.)-.16)/.22,0,1); print('stones',stone.mean(),(stone>.5).mean())
print('slope',fa.std(),fd.std(),np.percentile(np.abs(fa),[50,90,99]))
def look(ga,gd,tilt,sun): Nx,Ny=-ga,-(gd-tilt); nz=1/np.sqrt(1+Nx*Nx+Ny*Ny); s=np.array(sun,float); s/=np.linalg.norm(s); d=np.clip((Nx*s[0]+Ny*s[1]+s[2])*nz,0,1); return np.clip(.13+.95*d,0,1)**.45
A=look(fa,fd,.5,(-.7,.25,.42)); B=look(fa,fd,.5,(.5,.6,.35)); cv2.imwrite('out/snow_tile2.jpg',(np.hstack([A,B])*255).astype(np.uint8),[1,92]); np.save('out/snow_g.npy',np.stack([fa,fd,stone]).astype(np.float32)); print('done',round(time.time()-t0,1))
