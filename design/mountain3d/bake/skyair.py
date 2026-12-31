# add: horizontal air light colour per sun height and azimuth (source radiance of the haze), and base heights as deflated 16 bit streams
import numpy as np,json,zlib,os,sys
sys.argv=['sky.py']
from sky import *
from encode import OUT
Z=np.load('out/sky.npz'); EL=Z['EL']; NA=24; az=(np.linspace(0,1,NA)**1.6)*np.pi; el=np.radians(-2.5); D=np.stack([np.cos(el)*np.cos(az),np.cos(el)*np.sin(az),np.full(NA,np.sin(el))],-1); A=[]
for e in EL:
    S=np.array([np.cos(np.radians(e)),0,np.sin(np.radians(e))]); I,T=sky(3300.,D,S,Lmax=45e3,n=60); A.append(np.maximum((I@RGB.T)/(1-(T@RGB.T)/1.0+1e-6),0))
A=np.array(A); print(A[:,0,1][::4],A[:,-1,1][::4]); b=np.exp(-0/8000)*bR@RGB.T; print('ext rgb per km at sea level',b*1e3,(bMe@RGB.T)*1e3)
z=Z; json.dump({'EL':EL.tolist(),'NA':len(z['az']),'NE':len(z['elv']),'IR':z['IR'].round(7).tolist(),'TR':z['TR'].clip(0).round(5).tolist(),'alts':z['alts'].tolist(),'AIR':A.round(6).tolist(),'extR':(b).tolist(),'extM':(bMe@RGB.T).tolist()},open(OUT+'sky.json','w'))
from PIL import Image
for n in('core','mid','far'):
    im=np.asarray(Image.open(OUT+n+'_b.png')).astype(np.int64); v=im[...,0]*256+im[...,1]; p=v.copy(); p[:,1:]-=v[:,:-1]; p[1:]-=v[:-1]; p[1:,1:]+=v[:-1,:-1]; z16=(((p<<1)^(p>>63))&65535).astype(np.uint16); raw=(z16>>8).astype(np.uint8).tobytes()+(z16&255).astype(np.uint8).tobytes(); c=zlib.compress(raw,9); open(OUT+n+'_b.bin','wb').write(c); print(n,v.shape,'MB',len(c)/1e6,'png',os.path.getsize(OUT+n+'_b.png')/1e6)
