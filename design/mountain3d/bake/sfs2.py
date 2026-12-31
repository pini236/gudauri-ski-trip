# v2: heights at cell corners (nodes), shading at cell centres (no Nyquist null), diffuse term, MTF compensation, red+NIR
import numpy as np,cv2,time
import numba as nb
from scipy import fft as sf
from scipy.ndimage import map_coordinates,spline_filter
from sfs import SC,blur,sun
R=10.; N=4096
@nb.njit(parallel=True,fastmath=True)
def accumulate(h,hs,T,w,Lx,Ly,Lz,r,f,A11,A12,A22,B1,B2):
    n,m=T.shape
    for i in nb.prange(n):
        for j in range(m):
            if w[i,j]<=0: continue
            gx=((h[i,j+1]-h[i,j])+(h[i+1,j+1]-h[i+1,j]))/(2*r); gy=((h[i,j]-h[i+1,j])+(h[i,j+1]-h[i+1,j+1]))/(2*r)
            sx=((hs[i,j+1]-hs[i,j])+(hs[i+1,j+1]-hs[i+1,j]))/(2*r); sy=((hs[i,j]-hs[i+1,j])+(hs[i,j+1]-hs[i+1,j+1]))/(2*r)
            cs=(Lz-sx*Lx-sy*Ly)/np.sqrt(1+sx*sx+sy*sy)
            if cs<.05: continue
            q=1/np.sqrt(1+gx*gx+gy*gy); c=(Lz-gx*Lx-gy*Ly)*q
            t=min(max(T[i,j],.1),2.5); d=min(max((cs+f)*t-f,0.),1.)-c
            a=-Lx*q-c*q*q*gx; b=-Ly*q-c*q*q*gy
            u=w[i,j]*min(1.,cs*5)/(1+(d/.35)**2)
            A11[i,j]+=u*a*a; A12[i,j]+=u*a*b; A22[i,j]+=u*b*b; B1[i,j]+=u*a*d; B2[i,j]+=u*b*d
@nb.njit(parallel=True,fastmath=True)
def flux(d,A11,A12,A22,lam,r,P,Q):
    n,m=P.shape
    for i in nb.prange(n):
        for j in range(m):
            gx=((d[i,j+1]-d[i,j])+(d[i+1,j+1]-d[i+1,j]))/(2*r); gy=((d[i,j]-d[i+1,j])+(d[i,j+1]-d[i+1,j+1]))/(2*r)
            P[i,j]=(A11[i,j]+lam)*gx+A12[i,j]*gy; Q[i,j]=A12[i,j]*gx+(A22[i,j]+lam)*gy
@nb.njit(parallel=True,fastmath=True)
def div(P,Q,r,out):
    n,m=P.shape
    for i in nb.prange(n+1):
        for j in range(m+1):
            v=0.
            if i<n and j<m: v+=-P[i,j]+Q[i,j]
            if i<n and j>0: v+=P[i,j-1]+Q[i,j-1]
            if i>0 and j<m: v+=-P[i-1,j]-Q[i-1,j]
            if i>0 and j>0: v+=P[i-1,j-1]-Q[i-1,j-1]
            out[i,j]=v/(2*r)
@nb.njit(parallel=True,fastmath=True)
def lap(d,out,k):
    n,m=d.shape
    for i in nb.prange(n):
        for j in range(m):
            a=d[i,j]; s=-4*a; s+=d[i-1,j] if i>0 else a; s+=d[i+1,j] if i<n-1 else a; s+=d[i,j-1] if j>0 else a; s+=d[i,j+1] if j<m-1 else a
            out[i,j]=s*k
def solve(A,mu,lam,bi,it,dd):
    A11,A12,A22,B1,B2=A; n=N+1; P=np.empty_like(A11); Q=np.empty_like(A11); t=np.empty((n,n),np.float32); t2=t.copy()
    div(B1,B2,R,t); rhs=t-mu*dd
    def Aop(x):
        flux(x,A11,A12,A22,lam,R,P,Q); o=np.empty_like(x); div(P,Q,R,o); lap(x,t,1/(R*R)); lap(t,t2,bi/(R*R)); o+=mu*x; o+=t2; return o
    kx=2*np.pi*sf.rfftfreq(n,R); ky=2*np.pi*sf.fftfreq(n,R); a1,a2=float(A11.mean())*.7,float(A22.mean())*.7
    cx,cy=(2-2*np.cos(kx*R))/R**2,(2-2*np.cos(ky*R))/R**2; hx,hy=np.cos(kx*R/2)**2,np.cos(ky*R/2)**2; kk=cx[None,:]+cy[:,None]
    M=(1/((a1+lam)*cx[None,:]*hy[:,None]+(a2+lam)*cy[:,None]*hx[None,:]+mu+bi*kk*kk)).astype(np.float32)
    pre=lambda r: sf.irfft2(sf.rfft2(r,workers=4)*M,s=r.shape,workers=4)
    x=np.zeros_like(rhs); r=rhs; z=pre(r); p=z.copy(); rz=float(np.vdot(r,z)); r0=rz
    for k in range(it):
        Ap=Aop(p); al=rz/float(np.vdot(p,Ap)); x+=al*p; r=r-al*Ap; z=pre(r); rz2=float(np.vdot(r,z)); p=z+(rz2/rz)*p; rz=rz2
        if rz<r0*3e-5: break
    print('  cg',k+1,rz/r0,flush=True); return x
def nodes(h): # centres -> nodes
    C=spline_filter(np.pad(h,2,mode='edge'),order=3,output=np.float32); n=N+1; o=np.empty((n,n),np.float32)
    from concurrent.futures import ThreadPoolExecutor
    j=np.arange(n)-.5+2
    def f(a):
        i=np.arange(a,min(a+256,n))-.5+2; I,J=np.meshgrid(i,j,indexing='ij'); o[a:a+len(i)]=map_coordinates(C,[I,J],order=3,prefilter=False,mode='nearest')
    with ThreadPoolExecutor(4) as ex: list(ex.map(f,range(0,n,256)))
    return o
if __name__=='__main__':
    t0=time.time(); h0=nodes(np.load('out/h_mid0.npy').astype(np.float32)); hs=blur(h0,2.0); h=h0.copy(); data=[]
    for n,az,el in SC:
        b={k:np.load(f'mid/{n}_{k}.npy').astype(np.float32) for k in ('B08','B04','B02')}
        rat=b['B08']/np.maximum(b['B02'],1); br=b['B04']/np.maximum(b['B02'],1)
        w=np.clip((rat-.72)/.08,0,1)*np.clip((1.06-br)/.05,0,1)*np.clip((br-.78)/.05,0,1)*np.clip((b['B04']-2200)/1200,0,1)
        w=cv2.erode(w,np.ones((3,3),np.uint8)); den=blur(w,30); T=0
        for k,wt in (('B04',.45),('B08',.55)):
            V=b[k]; V=np.maximum(V+.75*(V-cv2.GaussianBlur(V,(0,0),1.0)),0); T=T+wt*V/np.maximum(blur(b[k]*w,30)/np.maximum(den,1e-3),1)
        w*=(den>.04); data.append((T.astype(np.float32),w.astype(np.float32),sun(az,el)))
    print('load',time.time()-t0,flush=True)
    for o in range(3):
        A=[np.zeros((N,N),np.float32) for _ in range(5)]
        for T,w,L in data: accumulate(h,hs,T,w,*L,R,.10,*A)
        for a in A: a/=len(data)
        d=solve(A,5e-4,.006,.10,20,h-h0); h+=d
        print('outer',o,'std step',d.std(),'corr std',(h-h0).std(),time.time()-t0,flush=True)
    np.save('out/hn_mid1.npy',h); np.save('out/hn_mid0.npy',h0); np.save('out/sfs_w.npy',(A[0]+A[2]).astype(np.float32))
