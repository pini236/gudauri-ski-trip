# One tile of the sea of cloud, 5.2 km, as a real volume: density from billows eroded by smaller billows, then the light of the sun and sky inside it.
# Output: the height where the eye stops, the light that leaves it for eight heights of the sun (the evening is the mirror of the morning), and the light of the sky.
import numpy as np,numba as nb,cv2,time,json,sys
from scipy.ndimage import gaussian_filter
from PIL import Image
from horizon import sunpos
nb.set_num_threads(4)
N=int(sys.argv[1]) if len(sys.argv)>1 else 512; S=5200.; dx=S/N; dz=dx*.8 if N<1024 else 4.2; ZT=300.; NZ=int(ZT/dz); t0=time.time()
@nb.njit(fastmath=True,inline='always')
def h3(x,y,z,s):
    a=np.uint32(x*73856093)^np.uint32(y*19349663)^np.uint32(z*83492791)^np.uint32(s*2654435761&0xffffffff); a=np.uint32((a^(a>>np.uint32(16)))*np.uint32(0x7feb352d)); a=np.uint32((a^(a>>np.uint32(15)))*np.uint32(0x846ca68b)); a=a^(a>>np.uint32(16)); return (a&np.uint32(1023))/1024.,((a>>np.uint32(10))&np.uint32(1023))/1024.,((a>>np.uint32(20))&np.uint32(1023))/1024.
@nb.njit(fastmath=True)
def wor(x,y,z,n,s): # inverted cell noise, periodic in x and y with n cells; coordinates in cells
    i,j,k=int(np.floor(x)),int(np.floor(y)),int(np.floor(z)); d=9.
    for c in range(-1,2):
        for b in range(-1,2):
            for a in range(-1,2):
                u,v,w=h3((i+a)%n,(j+b)%n,k+c+64,s); q=(i+a+u-x)**2+(j+b+v-y)**2+(k+c+w-z)**2
                if q<d: d=q
    return max(1.-np.sqrt(d),0.)
@nb.njit(fastmath=True)
def grad(i,j,n,s,x,y): u,v,w=h3(i%n,j%n,7,s); a=6.2831853*u; return np.cos(a)*x+np.sin(a)*y
@nb.njit(fastmath=True)
def per(x,y,n,s):
    i,j=int(np.floor(x)),int(np.floor(y)); f,g=x-i,y-j; u,v=f*f*f*(f*(f*6-15)+10),g*g*g*(g*(g*6-15)+10)
    a=grad(i,j,n,s,f,g)*(1-u)+grad(i+1,j,n,s,f-1,g)*u; b=grad(i,j+1,n,s,f,g-1)*(1-u)+grad(i+1,j+1,n,s,f-1,g-1)*u; return 1.45*(a*(1-v)+b*v)
@nb.njit(parallel=True,fastmath=True)
def density(N,NZ,dx,dz,S):
    D=np.zeros((NZ,N,N),np.float32)
    for j in nb.prange(N):
        for i in range(N):
            x,y=i*dx,j*dx; X,Y=x/S,y/S
            x1=X+.0035*per(X*16,Y*16,16,21)+.0014*per(X*41,Y*41,41,22); y1=Y+.0035*per(X*16,Y*16,16,23)+.0014*per(X*41,Y*41,41,24)
            und=.60*per(X*3,Y*3,3,1)+.34*per(X*7,Y*7,7,2)+.20*per(X*13,Y*13,13,3); act=per(X*4+.3,Y*4,4,5)*.8+per(X*9,Y*9,9,6)*.45; act=min(max(.36+act*1.15,0.),1.); act=act*act*(3-2*act)
            top=124.+27.*und+24.*act; bil=30.+92.*act
            for k in range(NZ):
                z=k*dz; 
                if z<top-.62*bil-40.: D[k,j,i]=1.; continue
                if z>top+.62*bil+4.: continue
                zz=z*.86; w=.56*wor(x1*13,y1*13,zz*13/S,13,31)+.29*wor(x1*27,y1*27,zz*27/S,27,32)+.15*wor(x1*55,y1*55,zz*55/S,55,33)
                d=(top-z)+(w-.44)*bil*1.55
                if d<-6.: continue
                e=.50*wor(x1*104,y1*104,zz*104/S,104,34)+.32*wor(X*203,Y*203,zz*203/S,203,35)+.18*wor(X*391,Y*391,zz*391/S,391,36)
                d-=(.66-e)*(20.+17.*act)*max(0.,1.-max(d,0.)/80.); t=min(max((d+1.)/13.,0.),1.); D[k,j,i]=t*t*(3-2*t)
    return D
@nb.njit(parallel=True,fastmath=True)
def march(D,ux,uy,te,dx,dz,sig): # optical depth toward the sun for every cell, top layer first
    NZ,N,_=D.shape; T=np.zeros(D.shape,np.float32); sh=dz/te/dx; n=max(1,int(np.ceil(sh*.9))); ds=dz*np.sqrt(1+1/(te*te))/n*sig
    for k in range(NZ-2,-1,-1):
        for j in nb.prange(N):
            for i in range(N):
                a=0.
                for q in range(n):
                    f=(q+.5)/n; x=i+ux*sh*f; y=j+uy*sh*f; I=int(np.floor(x)); J=int(np.floor(y)); fx=x-I; fy=y-J; I0=I%N; I1=(I+1)%N; J0=J%N; J1=(J+1)%N
                    p=(D[k,J0,I0]*(1-fx)+D[k,J0,I1]*fx)*(1-fy)+(D[k,J1,I0]*(1-fx)+D[k,J1,I1]*fx)*fy; r=(D[k+1,J0,I0]*(1-fx)+D[k+1,J0,I1]*fx)*(1-fy)+(D[k+1,J1,I0]*(1-fx)+D[k+1,J1,I1]*fx)*fy; a+=p*(1-f)+r*f
                x=i+ux*sh; y=j+uy*sh; I=int(np.floor(x)); J=int(np.floor(y)); fx=x-I; fy=y-J; I0=I%N; I1=(I+1)%N; J0=J%N; J1=(J+1)%N
                T[k,j,i]=a*ds+(T[k+1,J0,I0]*(1-fx)+T[k+1,J0,I1]*fx)*(1-fy)+(T[k+1,J1,I0]*(1-fx)+T[k+1,J1,I1]*fx)*fy
    return T
@nb.njit(parallel=True,fastmath=True)
def view(D,J,dz,sig): # what the eye gets from above: light leaving the cloud, and the height where it stops
    NZ,N,_=D.shape; R=np.zeros((N,N),np.float32); H=np.zeros((N,N),np.float32)
    for j in nb.prange(N):
        for i in range(N):
            tr=1.; r=0.; h=0.; w=0.
            for k in range(NZ-1,-1,-1):
                s=D[k,j,i]
                if s<=0: continue
                a=1-np.exp(-s*sig*dz); r+=tr*a*J[k,j,i]; h+=tr*a*k*dz; w+=tr*a; tr*=1-a
                if tr<.004: break
            R[j,i]=r/max(w,1e-3); H[j,i]=h/max(w,1e-3)
    return R,H
@nb.njit(parallel=True,fastmath=True)
def down(A,q): # mean of q x q x q cells
    Z,Y,X=A.shape; z=(Z+q-1)//q; B=np.zeros((z,Y//q,X//q),np.float32)
    for j in nb.prange(Y//q):
        for k in range(z):
            for i in range(X//q):
                a=0.;
                for c in range(q):
                    K=min(k*q+c,Z-1)
                    for b in range(q):
                        for d in range(q): a+=A[K,j*q+b,i*q+d]
                B[k,j,i]=a/(q*q*q)
    return B
@nb.njit(parallel=True,fastmath=True)
def up(B,q,Z,Y,X):
    z,y,x=B.shape; A=np.zeros((Z,Y,X),np.float32)
    for j in nb.prange(Y):
        v=(j+.5)/q-.5; J=int(np.floor(v)); fj=v-J; J0=J%y; J1=(J+1)%y
        for k in range(Z):
            w=min(max((k+.5)/q-.5,0.),z-1.); K=min(int(w),z-2); fk=w-K
            for i in range(X):
                u=(i+.5)/q-.5; I=int(np.floor(u)); fi=u-I; I0=I%x; I1=(I+1)%x
                a=(B[K,J0,I0]*(1-fi)+B[K,J0,I1]*fi)*(1-fj)+(B[K,J1,I0]*(1-fi)+B[K,J1,I1]*fi)*fj; b=(B[K+1,J0,I0]*(1-fi)+B[K+1,J0,I1]*fi)*(1-fj)+(B[K+1,J1,I0]*(1-fi)+B[K+1,J1,I1]*fi)*fj; A[k,j,i]=a*(1-fk)+b*fk
    return A
def blur(A,s): # wide blurs on a coarser grid
    q=max(1,int(s/1.9/max(dx,dz))); q=1 if q<2 else 2 if q<4 else 4; B=down(A,q) if q>1 else A; B=gaussian_filter(B,(s/dz/q,s/dx/q,s/dx/q),mode=('nearest','wrap','wrap'),truncate=2.6); return up(B,q,*A.shape) if q>1 else B
def inside(D,T,SIG): # light inside: what comes straight from the sun, and what wanders through the droplets
    s=np.exp(-T)*D; g=np.exp(-T*.30)*D; a=blur(D,26.)+.02; b=blur(D,75.)+.02
    return .36*np.exp(-T)+.40*blur(s,26.)/a+.24*blur(s,75.)/b+.16*np.exp(-T*.16)*1.
def export(H,K,R): # gray pictures, square root of the light
    O='web/data/'; lo,hi=float(H.min()),float(H.max()); q=lambda a,n,k: Image.fromarray(np.clip(a*255+.5,0,255).astype(np.uint8),'L').save(O+n,quality=k,method=6); f=lambda a: cv2.resize(a,(1024,1024),interpolation=cv2.INTER_CUBIC) if a.shape[0]!=1024 else a
    q(f((H-lo)/(hi-lo)),'cloud_h.webp',88); q(f(np.sqrt(np.clip(R/.7,0,1))),'cloud_s.webp',82); [q(f(np.sqrt(np.clip(k/.7,0,1))),f'cloud_{i}.webp',82) for i,k in enumerate(K)]
    json.dump({'lo':round(lo,1),'hi':round(hi,1),'mean':round(float(H.mean()),1),'lit':[round(float(np.percentile(k,85)),3) for k in K],'avg':[round(float(k.mean()),3) for k in K],'sky':round(float(R.mean()),3)},open('out/cloud.json','w')); print(open('out/cloud.json').read())
if __name__=='__main__':
    D=density(N,NZ,dx,dz,S); print('density',D.shape,round(time.time()-t0,1),flush=True); SIG=.050
    J=np.ones_like(D); _,H=view(D,J,dz,SIG); np.save('out/cv_h.npy',H); print('height',H.min(),H.mean(),H.max())
    EL=[.5,1.6,3.2,5.5,9.,14.,20.,25.5]; m=np.arange(505,786.); az,el=sunpos(m); K=[]
    for e in EL:
        a=float(np.interp(e,el,az)); T=march(D,np.sin(np.radians(a)),np.cos(np.radians(a)),np.tan(np.radians(max(e,.9))),dx,dz,SIG); R,_=view(D,inside(D,T,SIG),dz,SIG); K.append(R); print('sun',e,round(a),R.min(),R.mean(),R.max(),round(time.time()-t0,1),flush=True)
    A=0.; W=0.
    for e,w,n in ((80.,.9,1),(42.,1.25,5),(14.,.55,6)):
        for q in range(n): a=2*np.pi*(q+.3)/n; T=march(D,np.sin(a),np.cos(a),np.tan(np.radians(e)),dx,dz,SIG*.55); A=A+w/n*np.exp(-T); W+=w/n
    A=A/W; A=.6*A+.4*blur(A*D,40.)/(blur(D,40.)+.02); R,_=view(D,A.astype(np.float32),dz,SIG); print('sky',R.min(),R.mean(),R.max(),round(time.time()-t0,1)); np.save('out/cv_k.npy',np.stack(K+[R])); export(H,K,R)
