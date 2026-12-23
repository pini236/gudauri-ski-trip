# noise filter that only averages pixels whose surface points the same way, so grooves stay sharp.
# where too few neighbours agree (lumps, cloth, far ridges) it tries again with a looser rule
import numpy as np,numba as nb
@nb.njit(parallel=True,fastmath=True)
def clean(c,n,z,a,R=4,sn0=.045,sc0=.26):
    H,W=c.shape[:2]; o=c.copy()
    for y in nb.prange(H):
        for x in range(W):
            if a[y,x]<.5 or z[y,x]>5e4: continue
            l0=0.; m=0.; nx=ny=nz=0.
            for j in range(-1,2):
                for i in range(-1,2):
                    v=min(max(y+j,0),H-1); u=min(max(x+i,0),W-1)
                    if a[v,u]<a[y,x]-.2: continue
                    l0+=c[v,u,0]+c[v,u,1]+c[v,u,2]; m+=1; nx+=n[v,u,0]; ny+=n[v,u,1]; nz+=n[v,u,2]
            l0/=m; own=c[y,x,0]+c[y,x,1]+c[y,x,2]; l0=.75*l0+.25*own; nx/=m; ny/=m; nz/=m
            for tr in range(3):
                sn=sn0*(1.,2.6,6.)[tr]; sc=sc0*(1.,1.25,1.5)[tr]; K=1/(2*sn*sn); s0=s1=s2=sw=0.; zt=(z[y,x]*.02+.02)*(1.,1.5,3.)[tr]; RR=R if tr<2 else 2
                for j in range(-RR,RR+1):
                    v=y+j
                    if v<0 or v>=H: continue
                    for i in range(-RR,RR+1):
                        u=x+i
                        if u<0 or u>=W or abs(a[v,u]-a[y,x])>.08: continue
                        d=(n[v,u,0]-n[y,x,0])**2+(n[v,u,1]-n[y,x,1])**2+(n[v,u,2]-n[y,x,2])**2; dz=(z[v,u]-z[y,x])/(zt*(1+abs(j)*1.5)); l=c[v,u,0]+c[v,u,1]+c[v,u,2]; dl=(l-l0)/(sc*(l0+.12)); w=np.exp(-d*K-dz*dz-dl*dl*.5-(i*i+j*j)*(.05 if tr<2 else .16))
                        s0+=w*c[v,u,0]; s1+=w*c[v,u,1]; s2+=w*c[v,u,2]; sw+=w
                if sw>4.5: break
            if sw>.3: o[y,x,0]=s0/sw; o[y,x,1]=s1/sw; o[y,x,2]=s2/sw
    return o
