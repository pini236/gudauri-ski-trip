# The great mountain behind the resort. The satellite relief gives its true shape but only soft flanks at 20 kilometres; here water and frost cut ribs,
# couloirs and cliffs into that shape (stream power with a stable slope, the true low frequencies are put back at every step), glaciers fill the gentle
# parts, and the rock follows the steep ground. Works on the raised mountain as it is shown, and writes the heights before the raising.
import numpy as np,cv2,numba as nb,heapq,time,sys
t0=time.time(); R=10.; J0,I0,W,Hh=1400,0,1700,1400   # window in the middle level (columns, rows)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); blur=lambda a,s:cv2.GaussianBlur(a,(0,0),s)
X=-20480+(J0+np.arange(W)+.5)*R; Y=24480-(I0+np.arange(Hh)+.5)*R; XX,YY=np.meshgrid(X,Y); D=np.hypot(XX-2040,YY-20780); S=.45*(1-sm(5500.,12500.,D))
def up(h,s): e=np.maximum(h-3000.,0); return h+s*(e-400*(1-np.exp(-e/400)))
def down(H,s):
    h=H.copy()
    for _ in range(12): e=np.maximum(h-3000.,0); f=h+s*(e-400*(1-np.exp(-e/400)))-H; h-=f/(1+s*(1-np.exp(-e/400)))
    return h
@nb.njit(cache=True)
def route(z,eps,seed):
    np.random.seed(seed); n,m=z.shape; N=n*m; f=z.copy().ravel(); rec=np.arange(N); dst=np.ones(N,np.float32); order=np.empty(N,np.int64); seen=np.zeros(N,np.uint8); hp=[(f[0],0)]; hp.pop()
    for i in range(n):
        for j in (0,m-1): k=i*m+j; seen[k]=1; heapq.heappush(hp,(f[k],k))
    for j in range(1,m-1):
        for i in (0,n-1): k=i*m+j; seen[k]=1; heapq.heappush(hp,(f[k],k))
    c=0
    while len(hp):
        h,k=heapq.heappop(hp); order[c]=k; c+=1; i=k//m; j=k%m
        for a in range(-1,2):
            for b in range(-1,2):
                u=i+a; v=j+b
                if (a==0 and b==0) or u<0 or v<0 or u>=n or v>=m: continue
                q=u*m+v
                if seen[q]: continue
                seen[q]=1; f[q]=max(f[q],h+eps); heapq.heappush(hp,(f[q],q))
    for k in range(N):
        i=k//m; j=k%m; best=0.
        if i==0 or j==0 or i==n-1 or j==m-1: continue
        for a in range(-1,2):
            for b in range(-1,2):
                if a==0 and b==0: continue
                q=(i+a)*m+j+b; d=1.4142135 if a and b else 1.; s=(f[k]-f[q])/d
                if s<=0: continue
                s=s*(-np.log(np.random.random()+1e-12))**-.55
                if s>best: best=s; rec[k]=q; dst[k]=d
    return f.reshape(n,m),rec,dst,order
@nb.njit(cache=True)
def cut(z,rec,dst,order,Kd,mexp,r,A0): # implicit step of dz/dt=-K A^m S
    n,m=z.shape; N=n*m; A=np.ones(N,np.float32)*r*r; f=z.ravel()
    for c in range(N-1,-1,-1):
        k=order[c]; q=rec[k]
        if q!=k: A[q]+=A[k]
    for c in range(N):
        k=order[c]; q=rec[k]
        if q!=k: F=Kd.ravel()[k]*max(A[k]-A0,0.)**mexp/(dst[k]*r); f[k]=(f[k]+F*f[q])/(1+F)
    return A.reshape(n,m)
@nb.njit(cache=True,parallel=True)
def talus(z,T,r,k,out): # frost: ground steeper than T gives to its lower neighbours
    n,m=z.shape
    for i in nb.prange(1,n-1):
        for j in range(1,m-1):
            d=0.
            for a in range(-1,2):
                for b in range(-1,2):
                    if a==0 and b==0: continue
                    l=(1.4142135 if a and b else 1.)*r; s=z[i+a,j+b]-z[i,j]; t=.5*(T[i,j]+T[i+a,j+b])*l
                    if s>t: d+=(s-t)
                    elif s<-t: d+=(s+t)
            out[i,j]=z[i,j]+k*d
@nb.njit(cache=True,parallel=True)
def streak(q,z,L): # noise drawn out along the fall line: snow runnels between the rocks
    n,m=z.shape; o=np.zeros((n,m),np.float32)
    for i in nb.prange(2,n-2):
        for j in range(2,m-2):
            t=0.; w=0.
            for sg in (-1.,1.):
                y=float(i); x=float(j)
                for k in range(L):
                    a=int(y); b=int(x)
                    if a<2 or b<2 or a>n-3 or b>m-3: break
                    gy=z[a+1,b]-z[a-1,b]; gx=z[a,b+1]-z[a,b-1]; l=np.sqrt(gx*gx+gy*gy)+1e-6; y+=sg*gy/l; x+=sg*gx/l; a=min(max(int(y+.5),0),n-1); b=min(max(int(x+.5),0),m-1); t+=q[a,b]; w+=1.
            o[i,j]=t/max(w,1.)
    return o
def erode(z,ref,r,its,K,mexp,keep,tal,A0,dif,seed):
    for q in range(its):
        f,rec,dst,order=route(z.astype(np.float32),.02*r/10,seed+q); cut(z,rec,dst,order,K,mexp,r,A0); z=z*(1-dif)+dif*blur(z,1.)
        o=z.copy()
        for _ in range(2): talus(z,tal,r,.12,o); z,o=o.copy(),o
        z=z+blur(ref-z,keep/r)*.6
    return z
if __name__=='__main__':
    B=np.load('out/mid_base_f.npy')[I0:I0+Hh,J0:J0+W]+.9*np.load('out/mid_det.npy')[I0:I0+Hh,J0:J0+W]; Z0=up(B.astype(np.float64),S).astype(np.float32); rng=np.random.default_rng(4)
    def noise(n,m,s): a=blur(rng.normal(size=(n,m)).astype(np.float32),s); return a/a.std()
    near=(1-sm(6200.,8200.,D)).astype(np.float32); G=lambda s: blur(Z0,s/R)
    # the real ribs and gullies, deeper
    gy,gx=np.gradient(G(150.),R); sl=np.hypot(gx,gy); steep=sm(.30,.80,sl).astype(np.float32)
    top=(sm(3700.,4700.,Z0)*(1-sm(2600.,4200.,D))).astype(np.float32); Z1=Z0+near*(.35+.65*steep)*((.50+.45*top)*(G(35.)-G(130.))+(.62-.40*top)*(G(130.)-G(520.)))
    # water and frost on the steep faces
    n2,m2=Hh//2,W//2; z=cv2.resize(blur(Z1,1.6),(m2,n2),interpolation=cv2.INTER_AREA); ref=z.copy(); st2=cv2.resize(steep*near,(m2,n2),interpolation=cv2.INTER_AREA); t2=cv2.resize(top,(m2,n2),interpolation=cv2.INTER_AREA)
    hard=np.clip(1+.6*noise(n2,m2,8)+.4*noise(n2,m2,3),.2,2.6).astype(np.float32); z=z+4.*noise(n2,m2,2.2)+4.*t2*noise(n2,m2,5.); tal=(1.0+.55*sm(-.8,1.0,noise(n2,m2,9))+.25*noise(n2,m2,3.)).clip(.65,2.1).astype(np.float32)
    z=erode(z.astype(np.float32),ref,20.,40,(.055*hard*(.06+.94*st2)*(1+.5*t2)).astype(np.float32),.42,300.,tal,1800.,.15,11); d=cv2.resize(z-ref,(W,Hh),interpolation=cv2.INTER_CUBIC); print('erosion',round(time.time()-t0,1),'relief',float(np.std(d).round(1)),flush=True)
    z=Z1+d*near; np.savez('out/kaz0.npz',z=z,Z0=Z0,S=S.astype(np.float32),D=D.astype(np.float32),near=near)
    from PIL import Image
    def hs(h,az,el): gy,gx=np.gradient(h,R); gy=-gy; L=(np.cos(el)*np.sin(az),np.cos(el)*np.cos(az),np.sin(el)); return np.clip((L[2]-gx*L[0]-gy*L[1])/np.sqrt(1+gx*gx+gy*gy),0,1)
    s=(slice(0,1000),slice(350,1350)); a=[(hs(h[s],np.radians(225),np.radians(22))**.7*255).astype(np.uint8) for h in (Z0,z)]; Image.fromarray(np.concatenate(a,1)).save('out/kz1.jpg',quality=90)
    # winter surface: snow fills the hollows, steep ground and ribs stay bare, ledges cross the walls
    H=z.copy(); cv_=blur(H,3.)-H; cw=blur(H,9.)-H; gy,gx=np.gradient(blur(H,.9),R); s1=np.hypot(gx,gy); asp=np.arctan2(gx,-gy)
    band=noise(Hh,W,2.0)*.35+np.sin((H+22*noise(Hh,W,26)+9*noise(Hh,W,7))/23.)*.55+np.sin((H+30*noise(Hh,W,40))/61.)*.45
    ice=sm(3800.,4700.,H)*(1-sm(3000.,5000.,D)); q=(s1-1.04)/.21*(1-ice)+ice*(-.75+.5*(s1-1.5))-.085*cv_*(1+ice)-.046*np.clip(cw,-45,45)*(1+.6*ice)+.50*band+.42*noise(Hh,W,1.1)+.35*noise(Hh,W,4)-.25*np.sin(asp-.6); rock=sm(-.55,.75,q).astype(np.float32); rock=np.maximum(rock,.0)*(1-.85*sm(2.6,4.4,cv_*.6+(1.2-s1)*2.))
    old=np.load('out/mid_rock.npy')[I0:I0+Hh,J0:J0+W]; rock=np.clip(np.maximum(rock,old*.55*sm(.55,.95,s1)),0,1)
    run=streak(rng.normal(size=(Hh,W)).astype(np.float32),blur(z,1.5),11); run/=run.std(); run2=streak(noise(Hh,W,1.6),blur(z,1.5),16); run2/=run2.std()
    led=.95*run+.75*run2+.55*np.sin((H+18*noise(Hh,W,12)+10*noise(Hh,W,4))/13.5)*(1-.6*sm(1.5,2.4,s1)); rock=rock*(1-.80*sm(.55,1.9,led))*(.80+.20*sm(-1.2,1.,run2))  # snow in runnels and on ledges inside the walls
    dep=np.clip((1-sm(.62,1.15,s1))*(1.5+.55*np.clip(cv_,-1.5,9.))+.35*np.clip(cv_,0,12)*(1-rock),0,16); H=H+blur(dep.astype(np.float32),.8); H=H-rock*(1.6+1.3*np.abs(band)).astype(np.float32)
    w=near; mh=np.load('out/mid_h.npy'); mr=np.load('out/mid_rock.npy'); mh[I0:I0+Hh,J0:J0+W]=down((up(mh[I0:I0+Hh,J0:J0+W].astype(np.float64),S)*(1-w)+H*w),S); mr[I0:I0+Hh,J0:J0+W]=old*(1-w)+rock*w
    np.save('out/mid_h.npy',mh.astype(np.float32)); np.save('out/mid_rock.npy',mr.astype(np.float32)); print('surface',round(time.time()-t0,1),'rock inside 5 km',float(rock[D<5000].mean().round(3)))
    b=(slice(0,1000),slice(350,1350)); im=hs(H[b],np.radians(225),np.radians(22))**.6*(1-.75*rock[b])*255; Image.fromarray(im.astype(np.uint8)).save('out/kz2.jpg',quality=90)
