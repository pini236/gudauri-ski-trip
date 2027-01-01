# packs the close picture of Kazbek: slope (two grey pictures), rock, light; and its heights for the outline
import numpy as np,cv2,os,sys
from encode import *
z=np.load('out/kz_hero.npy'); H=np.load('out/kz_H.npy'); nx,ny,rk,val=z
enc=lambda v:np.sign(v)*np.sqrt(np.abs(v)) # finer steps near the flat
for q in ((90,84,80),):
    gray(127.5+127.5*nx,'kaz_x.webp',q[0]); gray(127.5+127.5*ny,'kaz_y.webp',q[0]); gray(rk*255,'kaz_r.webp',q[1]); gray(np.clip(val/1.1,0,1)*255,'kaz_v.webp',q[2])
    print(q,[round(os.path.getsize(OUT+f'kaz_{k}.webp')/1e6,2) for k in 'xyrv'])
h=cv2.resize(H,(1024,1024),interpolation=cv2.INTER_AREA); print('heights',h.min(),h.max())
