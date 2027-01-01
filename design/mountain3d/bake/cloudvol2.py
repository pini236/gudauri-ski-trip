# The sea of cloud, second shape: a low deck with long swells, curdled all over, a few turrets. Same light as cloudvol.py (run inside a volume).
import numpy as np,numba as nb,cv2,sys,time,json
import cloudvol as C
from cloudvol import h3,march,view,blur,inside,sunpos
from PIL import Image
N=C.N; S=C.S; dx=C.dx; dz=C.dz; NZ=C.NZ
@nb.njit(fastmath=True,inline='always')
def g2(i,j,n,m,s,x,y): u,v,w=h3(i%n,j%m,7,s); a=6.2831853*u; return np.cos(a)*x+np.sin(a)*y
@nb.njit(fastmath=True)
def pe(x,y,n,m,s): # gradient noise, periodic with n by m cells
    i,j=int(np.floor(x)),int(np.floor(y)); f,g=x-i,y-j; u,v=f*f*f*(f*(f*6-15)+10),g*g*g*(g*(g*6-15)+10)
    a=g2(i,j,n,m,s,f,g)*(1-u)+g2(i+1,j,n,m,s,f-1,g)*u; b=g2(i,j+1,n,m,s,f,g-1)*(1-u)+g2(i+1,j+1,n,m,s,f-1,g-1)*u; return 1.45*(a*(1-v)+b*v)
@nb.njit(fastmath=True,inline='always')
def g3(i,j,k,n,s,x,y,z):
    u,v,w=h3(i%n,j%n,k+64,s); a=6.2831853*u; c=2*v-1; r=np.sqrt(max(1-c*c,0.)); return r*np.cos(a)*x+r*np.sin(a)*y+c*z
@nb.njit(fastmath=True)
def p3(x,y,z,n,s): # gradient noise in three dimensions, periodic in x and y
    i,j,k=int(np.floor(x)),int(np.floor(y)),int(np.floor(z)); f,g,h=x-i,y-j,z-k; u=f*f*f*(f*(f*6-15)+10); v=g*g*g*(g*(g*6-15)+10); w=h*h*h*(h*(h*6-15)+10); r=0.
    for c in range(2):
        wc=w if c else 1-w
        for b in range(2):
            wb=v if b else 1-v
            for a in range(2): r+=wc*wb*(u if a else 1-u)*g3(i+a,j+b,k+c,n,s,f-a,g-b,h-c)
    return r*1.55
@nb.njit(fastmath=True)
def dome(x,y,n,s,sh): # soft domes of many sizes, joined without a seam
    i,j=int(np.floor(x)),int(np.floor(y)); r=0.
    for b in range(-2,3):
        for a in range(-2,3):
            u,v,w=h3((i+a)%n,(j+b)%n,71,s); R=.34+.62*w*w; d=((i+a+u-x)**2+(j+b+v-y)**2)/(R*R); r+=np.exp(-d*sh)*(.35+.65*w)
    return r
@nb.njit(parallel=True,fastmath=True)
def tops(N,S):
    T=np.zeros((N,N),np.float32); A=np.zeros((N,N),np.float32)
    for j in nb.prange(N):
        for i in range(N):
            X,Y=(i+.5)/N,(j+.5)/N; X1=X+.010*pe(X*5,Y*5,5,5,41)+.0045*pe(X*13,Y*13,13,13,42); Y1=Y+.010*pe(X*5,Y*5,5,5,43)+.0045*pe(X*13,Y*13,13,13,44)
            u,v=2*X1-Y1,X1+2*Y1 # u points to the sun, the swells lie across it
            # the cells of the lattice must close after one tile: u grows by 2 or 1, v by 1 or 2
            sw=.62*pe(u*2,v*1,2,1,1)+.46*pe(u*4,v*2,4,2,2)
            a=pe(u*7,v*4,7,4,3); b=pe(u*12+.4,v*8,12,8,4); c=pe(u*22,v*15+.3,22,15,5); e=pe(u*41,v*30,41,30,6)
            bl=lambda q:1.15*np.sqrt(q*q+.030)-.40 # round backs, wide soft hollows, no seam
            f=.50*a+.50*bl(a)+.42*(.45*b+.55*bl(b))+.20*(.5*c+.5*bl(c))+.075*e
            act=pe(X*3+.3,Y*3,3,3,8)*.9+pe(X*7,Y*7,7,7,9)*.55; act=min(max(.10+act*1.25,0.),1.); act=act*act*(3-2*act)
            t=dome(X1*17,Y1*17,17,11,1.3)*.58+dome(X1*34,Y1*34,34,12,1.3)*.30+dome(X1*71,Y1*71,71,13,1.3)*.12
            T[j,i]=118.+26.*sw+30.*f*(1.+.5*act)+act*(40.*t-10.); A[j,i]=act
    return T,A
@nb.njit(parallel=True,fastmath=True)
def density(T,A,N,NZ,dx,dz,S):
    D=np.zeros((NZ,N,N),np.float32)
    for j in nb.prange(N):
        for i in range(N):
            X,Y=(i+.5)/N,(j+.5)/N; top=T[j,i]; act=A[j,i]
            for k in range(NZ):
                z=k*dz; d=top-z
                if d>70.: D[k,j,i]=1.; continue
                if d<-34.: continue
                zz=z/S*.9
                u,v=2*X-Y,X+2*Y; p,q=3*X-2*Y,2*X+3*Y # each size of curd lies on a lattice turned another way
                wx=.0016*p3(u*27,v*27,zz*61,27,51); wy=.0016*p3(u*27+.5,v*27,zz*61,27,52)
                e=.52*p3((p+wx*3)*23,(q+wy*3)*23,zz*83,23,53)+.29*p3((u+wx*2)*74,(v+wy*2)*74,zz*165,74,54)+.19*p3((X+wx)*330,(Y+wy)*330,zz*330,330,55)
                d+=e*(13.+6.*act)*max(0.,1.-max(d,0.)/70.); w=24.-11.*act; t=min(max((d+5.)/w,0.),1.); D[k,j,i]=t*t*(3-2*t)*(.55+.45*min(max((d+5.)/60.,0.),1.))
    return D
if __name__=='__main__':
    t0=time.time(); T,A=tops(N,S); print('tops',T.min(),T.mean(),T.max(),'active',A.mean()); D=density(T,A,N,NZ,dx,dz,S); print('density',D.shape,round(time.time()-t0,1),flush=True); SIG=.046
    J=np.ones_like(D); _,H=view(D,J,dz,SIG); print('height',H.min(),H.mean(),H.max()); m=np.arange(505,786.); az,el=sunpos(m); K=[]
    for e in C.EL:
        a=float(np.interp(e,el,az)); Q=march(D,np.sin(np.radians(a)),np.cos(np.radians(a))*-1. if 0 else np.cos(np.radians(a)),np.tan(np.radians(max(e,.9))),dx,dz,SIG); R,_=view(D,inside(D,Q,SIG),dz,SIG); K.append(R); print('sun',e,round(a),R.min(),R.mean(),R.max(),round(time.time()-t0,1),flush=True)
    A=0.; W=0.
    for e,w,n in ((80.,.9,1),(42.,1.25,5),(14.,.55,6)):
        for q in range(n): a=2*np.pi*(q+.3)/n; Q=march(D,np.sin(a),np.cos(a),np.tan(np.radians(e)),dx,dz,SIG*.55); A=A+w/n*np.exp(-Q); W+=w/n
    A=A/W; A=.6*A+.4*blur(A*D,40.)/(blur(D,40.)+.02); R,_=view(D,A.astype(np.float32),dz,SIG); print('sky',R.min(),R.mean(),R.max(),round(time.time()-t0,1)); np.save('out/cv2.npy',np.stack([H]+K+[R]))
    if len(sys.argv)>2: C.export(H,K,R)
    def s(a): lo,hi=np.percentile(a,[.5,99.5]); return np.clip((a-lo)/(hi-lo)*255,0,255).astype(np.uint8)
    cv2.imwrite('out/cv2.jpg',np.hstack([s(H),s(K[1]),s(K[3]),s(R)]),[1,90])
