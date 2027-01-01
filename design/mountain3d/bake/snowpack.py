# packs the tile of open ground under snow: slope across, slope down, hollows, stones (2 x 2 in one grey picture)
import numpy as np,cv2,sys
from PIL import Image
from tetlib import *
q=int(sys.argv[1]) if len(sys.argv)>1 else 92; G=np.load('out/snow_g.npy'); H=np.load('out/snow_tile.npy')[3]; n=H.shape[0]; pd=160
bl=lambda a,s: blur(np.pad(a,pd,mode='wrap'),s)[pd:-pd,pd:-pd]
cav=np.ones((n,n),np.float32)
for s,k in ((2.,.35),(5.,.16),(14.,.05)): cav*=np.exp(-k*np.maximum(bl(H,s)-bl(H,.9),0))
enc=lambda g: np.clip(.5+g/.9,0,1)
A=[enc(G[0]),enc(G[1]),np.clip(cav,0,1),G[2]]; print([(round(float(x.mean()),3),round(float(x.std()),3)) for x in A])
Q=(np.vstack([np.hstack([A[0],A[1]]),np.hstack([A[2],A[3]])])*255+.5).astype(np.uint8); Image.fromarray(Q).save('web/data/snow.webp',quality=q,method=6)
import os; R=np.asarray(Image.open('web/data/snow.webp').convert('L')); print(os.path.getsize('web/data/snow.webp'),'error of the slopes',np.abs(R[:n].astype(int)-Q[:n]).mean()/255*.9)
