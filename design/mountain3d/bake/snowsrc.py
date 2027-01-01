import numpy as np,cv2
from tetlib import *
a=np.load('lidar2/tet_x51y485.npy'); b=np.load('lidar2/tet_x51y484.npy'); T=np.concatenate([a,b[6:]],0); ok=np.isfinite(T); T[~ok]=0; del a,b; P=np.load('out/snow_P.npy')
def wide(a,s):
    k=max(1,int(s/5)); q=cv2.resize(a,None,fx=1/k,fy=1/k,interpolation=cv2.INTER_AREA); return cv2.resize(blur(q,s/k),(a.shape[1],a.shape[0]),interpolation=cv2.INTER_CUBIC)
okf=ok.astype(np.float32); L=wide(T,34.)/np.maximum(wide(okf,34.),1e-3); gx,gy=grad(L,2.); S=np.hypot(gx,gy); D=(T-L).astype(np.float32); hw=150; g=np.arange(-hw,hw)+.5; U,V=np.meshgrid(g,g); out=[]
for k,(i,j,_) in enumerate(P):
    i=int(i); j=int(j); vx,vy=-gx[i,j]/S[i,j],-gy[i,j]/S[i,j]; ax,ay=-vy,vx; q=cv2.remap(D,(j+ax*U+vx*V).astype(np.float32),(i-(ay*U+vy*V)).astype(np.float32),cv2.INTER_CUBIC); q=blur(q,.9); gb,ga=np.gradient(q,2.); G=np.dstack([ga,gb,0*ga]).astype(np.float32)
    for sc,ss in ((.085,2.6),(.06,3.)): G=cv2.bilateralFilter(G,-1,sc,ss)
    Nx,Ny=-G[...,0],-(G[...,1]-.45); nz=1/np.sqrt(1+Nx*Nx+Ny*Ny); s=np.array((-.72,.2,.38)); s/=np.linalg.norm(s); d=np.clip((Nx*s[0]+Ny*s[1]+s[2])*nz,0,1); o=(np.clip(.1+1.05*d,0,1)**.45*255).astype(np.uint8); cv2.putText(o,str(k),(8,34),0,1.1,0,3); out.append(o)
cv2.imwrite('out/snow_src2.jpg',np.vstack([np.hstack(out[r*6:r*6+6]) for r in range(5)]),[1,92])
