"""Elevation tiles (SRTM and others, Terrarium format, public AWS bucket) -> dem/*.npz in the work folder."""
import os,subprocess,numpy as np,cv2
from concurrent.futures import ThreadPoolExecutor
from geo_paths import S
def grab(name,z,x0,y0,nx,ny):
    os.makedirs(S+'dem/c',exist_ok=True)
    def g(a):
        x,y=a;f=S+f'dem/c/{z}_{x}_{y}.png'
        if not os.path.exists(f):subprocess.run(['curl','-s','--retry','4','-o',f,f'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png'],check=True)
        i=cv2.imread(f).astype(float);return x,y,i[...,2]*256+i[...,1]+i[...,0]/256-32768
    A=np.zeros((ny*256,nx*256),np.float32)
    with ThreadPoolExecutor(12) as p:
        for x,y,h in p.map(g,[(x0+i,y0+j) for i in range(nx) for j in range(ny)]):A[(y-y0)*256:(y-y0+1)*256,(x-x0)*256:(x-x0+1)*256]=h
    np.savez(S+f'dem/{name}.npz',h=A,z=z,x0=x0,y0=y0);print(name,A.shape,A.min(),A.max())
for a in [('near', 14, 10214, 6049, 6, 6), ('mid', 12, 2548, 1508, 11, 10), ('far', 11, 1273, 752, 9, 9)]:grab(*a)
