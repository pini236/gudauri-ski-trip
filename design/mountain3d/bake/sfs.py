# Fine relief from shading: refine the 30 m elevation model to 10 m using clear winter satellite scenes.
# Sen2Cor divided the reflectance by the illumination of a ~30 m DEM (checked: best match is GLO-30 smoothed 20 m),
# so  c_true = V/Vmean * c(G20m(h0)).  Solve least squares for the height correction (Gauss-Newton, FFT-preconditioned CG).
import numpy as np,cv2,time,sys
import numba as nb
from scipy import fft as sf
R=10.; N=4096
SC=[('S2B_38TMN_20261219_0_L2A',167.3,22.7),('S2B_38TMN_20250108_0_L2A',164.6,23.5),('S2A_38TMN_20231230_0_L2A',165.9,22.7),('S2A_38TMN_20241221_0_L2A',164.6,22.2),
('S2B_38TMN_20260103_0_L2A',165.3,23.0),('S2A_38TMN_20210121_1_L2A',160.4,25.0),('S2C_38TMN_20260115_0_L2A',161.3,23.8),('S2B_38TMN_20260130_0_L2A',159.2,26.9),
('S2B_38TMN_20240210_0_L2A',158.0,29.9),('S2A_38TMN_20210210_1_L2A',157.9,30.1),('S2B_38TMN_20220220_0_L2A',156.9,33.4),('S2A_38TMN_20200219_1_L2A',159.8,33.5),
('S2A_38TMN_20260311_1_L2A',158.6,41.3),('S2C_38TMN_20250304_0_L2A',159.0,38.6)]
def blur(a,s): # 3 box passes ~ gaussian sigma s (px)
    k=int(round(np.sqrt(12*s*s/3+1)))|1
    for _ in range(3): a=cv2.blur(a,(k,k),borderType=cv2.BORDER_REPLICATE)
    return a
def sun(az,el):
    a,e=np.radians(az),np.radians(el); return np.float32(np.sin(a)*np.cos(e)),np.float32(np.cos(a)*np.cos(e)),np.float32(np.sin(e))
@nb.njit(parallel=True,fastmath=True)
def accumulate(h,hs,V,Vm,w,Lx,Ly,Lz,r,A11,A12,A22,B1,B2):
    n,m=h.shape
    for i in nb.prange(1,n-1):
        for j in range(1,m-1):
            if w[i,j]<=0: continue
            gx=(h[i,j+1]-h[i,j-1])/(2*r); gy=(h[i-1,j]-h[i+1,j])/(2*r)
            sx=(hs[i,j+1]-hs[i,j-1])/(2*r); sy=(hs[i-1,j]-hs[i+1,j])/(2*r)
            cs=(Lz-sx*Lx-sy*Ly)/np.sqrt(1+sx*sx+sy*sy)
            if cs<.06: continue
            q=1/np.sqrt(1+gx*gx+gy*gy); c=(Lz-gx*Lx-gy*Ly)*q
            t=V[i,j]/Vm[i,j]; t=min(max(t,.15),2.2); d=min(t*cs,1.)-c
            a=-Lx*q-c*q*q*gx; b=-Ly*q-c*q*q*gy
            u=w[i,j]*min(1.,cs*6)
            u*=1/(1+(d/.15)**2)   # robust
            A11[i,j]+=u*a*a; A12[i,j]+=u*a*b; A22[i,j]+=u*b*b; B1[i,j]+=u*a*d; B2[i,j]+=u*b*d
@nb.njit(parallel=True,fastmath=True)
def div(P,Q,r,out): # adjoint of central differences: out = Dx^T P + Dy^T Q
    n,m=P.shape
    for i in nb.prange(n):
        for j in range(m):
            v=np.float32(0.)
            if j>=1: v+=P[i,j-1]
            if j<m-1: v-=P[i,j+1]
            if i<n-1: v+=Q[i+1,j]
            if i>=1: v-=Q[i-1,j]
            out[i,j]=v/(2*r)
@nb.njit(parallel=True,fastmath=True)
def flux(d,A11,A12,A22,lam,r,P,Q):
    n,m=d.shape
    for i in nb.prange(n):
        for j in range(m):
            if i==0 or j==0 or i==n-1 or j==m-1: P[i,j]=0; Q[i,j]=0; continue
            gx=(d[i,j+1]-d[i,j-1])/(2*r); gy=(d[i-1,j]-d[i+1,j])/(2*r)
            P[i,j]=(A11[i,j]+lam)*gx+A12[i,j]*gy; Q[i,j]=A12[i,j]*gx+(A22[i,j]+lam)*gy
@nb.njit(parallel=True,fastmath=True)
def lap(d,out,k):
    n,m=d.shape
    for i in nb.prange(n):
        for j in range(m):
            a=d[i,j]; s=-4*a; s+=d[i-1,j] if i>0 else a; s+=d[i+1,j] if i<n-1 else a; s+=d[i,j-1] if j>0 else a; s+=d[i,j+1] if j<m-1 else a
            out[i,j]=s*k
def solve(A11,A12,A22,B1,B2,mu,lam,bi,it=30,dd=None):
    n,m=A11.shape; P=np.empty_like(A11); Q=np.empty_like(A11); t=np.empty_like(A11); t2=np.empty_like(A11)
    div(B1,B2,R,t); rhs=t.copy()
    if dd is not None: rhs-=mu*dd
    def Aop(x):
        flux(x,A11,A12,A22,lam,R,P,Q); o=np.empty_like(x); div(P,Q,R,o); lap(x,t,1/(R*R)); lap(t,t2,bi/(R*R)); o+=mu*x; o+=t2; return o
    kx=2*np.pi*sf.rfftfreq(m,R); ky=2*np.pi*sf.fftfreq(n,R); a1,a2=float(A11.mean())*.7,float(A22.mean())*.7
    sx=(np.sin(kx*R)/R)**2; sy=(np.sin(ky*R)/R)**2; kk=((2-2*np.cos(kx*R))[None,:]+(2-2*np.cos(ky*R))[:,None])/(R*R)
    M=(1/((a1+lam)*sx[None,:]+(a2+lam)*sy[:,None]+mu+bi*kk*kk)).astype(np.float32)
    pre=lambda r: sf.irfft2(sf.rfft2(r,workers=4)*M,s=r.shape,workers=4)
    x=np.zeros_like(rhs); r=rhs; z=pre(r); p=z.copy(); rz=float(np.vdot(r,z)); r0=rz
    for k in range(it):
        Ap=Aop(p); al=rz/float(np.vdot(p,Ap)); x+=al*p; r=r-al*Ap; z=pre(r); rz2=float(np.vdot(r,z)); p=z+(rz2/rz)*p; rz=rz2
        if rz<r0*1e-5: break
    print('  cg',k+1,rz/r0,flush=True); return x
if __name__=='__main__':
    t0=time.time(); h0=np.load('out/h_mid0.npy').astype(np.float32); hs=blur(h0,2.0); h=h0.copy()
    data=[]
    for n,az,el in SC:
        b={k:np.load(f'mid/{n}_{k}.npy').astype(np.float32) for k in ('B08','B04','B03','B02')}
        V=(b['B03']+b['B04'])*.5; rat=b['B08']/np.maximum(b['B02'],1); br=b['B04']/np.maximum(b['B02'],1)
        w=np.clip((rat-.74)/.08,0,1)*np.clip((1.05-br)/.05,0,1)*np.clip((br-.80)/.05,0,1)*np.clip((V-3500)/1500,0,1)
        w=cv2.erode(w,np.ones((3,3),np.uint8))
        den=blur(w,30); Vm=blur(V*w,30)/np.maximum(den,1e-3); w*=(den>.05)
        data.append((V,Vm,w.astype(np.float32),sun(az,el)))
    print('load',time.time()-t0,flush=True)
    for o in range(3):
        A=[np.zeros((N,N),np.float32) for _ in range(5)]
        for V,Vm,w,L in data: accumulate(h,hs,V,Vm,w,*L,R,*A)
        for a in A: a/=len(data)
        d=solve(*A,mu=6e-4,lam=.012,bi=.6,it=24,dd=h-h0); h+=d
        print('outer',o,'std step',d.std(),'corr std',(h-h0).std(),time.time()-t0,flush=True)
    np.save('out/h_mid1.npy',h); np.save('out/sfs_w.npy',(A[0]+A[2]).astype(np.float32))
