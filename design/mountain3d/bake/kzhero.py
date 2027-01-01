# Kazbek's great south side. Its own large form, and on it the fine shapes of a real alpine range (Teton Range, 1 m lidar of the USGS, public domain):
# walls, buttresses, couloirs and ledges. Snow lies where it can lie: on ledges and in couloirs, not on walls.
# writes the middle level's heights (mid_h.npy), and one close picture of the mountain: slope, rock, light in the hollows, and a finer outline
import numpy as np,cv2,sys,os,time,numba as nb
from tetlib import *
from kazbek import up,down
from PIL import Image
t0=time.time(); R=2.5; N=4096; X0=-3100.; Y1=22200.; x=(X0+(np.arange(N)+.5)*R).astype(np.float32); y=(Y1-(np.arange(N)+.5)*R).astype(np.float32); XX,YY=np.meshgrid(x,y)
SX,SY=2117.5,20777.5; rng=np.random.default_rng(4); SG=420.
def noise(s): # s in metres
    k=max(1,int(s/R/3)); n=N//k+2; q=blur(rng.normal(size=(n,n)),s/R/k); q=cv2.resize(q,(n*k,n*k),interpolation=cv2.INTER_CUBIC)[:N,:N]; return ((q-q.mean())/q.std()).astype(np.float32)
def wide(a,s): # a wide blur, done small; smoothed once more at full size, or the small grid would show in the slopes
    k=max(1,int(s/R/6)); q=np.sqrt(max((s/R)**2-(.62*k)**2,1.)); b=cv2.resize(a,(N//k,N//k),interpolation=cv2.INTER_AREA) if N%k==0 else cv2.resize(a,(N//k,N//k),interpolation=cv2.INTER_AREA); b=blur(b,q/k); b=cv2.resize(b,(N,N),interpolation=cv2.INTER_LINEAR); return blur(b,.62*k) if k>1 else b
if not os.path.exists('out/mid_h_old.npy'): np.save('out/mid_h_old.npy',np.load('out/mid_h.npy'))
mh=np.load('out/mid_h_old.npy'); D=np.hypot(XX-2040,YY-20780); S=.45*(1-sm(5500.,12500.,D)).astype(np.float32)
H0=blur(up(cv2.remap(mh,(XX+20480)/10-.5,(24480-YY)/10-.5,cv2.INTER_CUBIC).astype(np.float64),S).astype(np.float32),1.6)
# the scanned range at 2 m, its gaps filled smoothly, and the distance to them
a=np.load('lidar2/tet_x51y485.npy'); b=np.load('lidar2/tet_x51y484.npy'); T=np.concatenate([a,b[6:]],0); ok=np.isfinite(T); T[~ok]=0; q=cv2.resize(T,None,fx=.1,fy=.1,interpolation=cv2.INTER_AREA); w=cv2.resize(ok.astype(np.float32),None,fx=.1,fy=.1,interpolation=cv2.INTER_AREA); g=blur(q,14)/(blur(w,14)+1e-4); T=np.where(ok,T,cv2.resize(g,(T.shape[1],T.shape[0]),interpolation=cv2.INTER_CUBIC)).astype(np.float32)
V=cv2.distanceTransform(np.pad(ok.astype(np.uint8),1),cv2.DIST_L2,5)[1:-1,1:-1].astype(np.float32)*2.
def put(sc,ox,oy,anchor): # anchor in metres of the scan
    mx,my=(anchor[1]+(XX-ox)/sc/2.).astype(np.float32),(anchor[0]+(oy-YY)/sc/2.).astype(np.float32); return cv2.remap(T,mx,my,cv2.INTER_CUBIC,borderMode=cv2.BORDER_REFLECT)*sc,cv2.remap(V,mx,my,cv2.INTER_LINEAR,borderValue=0)*sc
wob=noise(300.); mS=sm(-1700.,300.,XX+270*wob-.25*(YY-SY)); A=np.zeros((N,N),np.float32); W=np.zeros((N,N),np.float32)
for sc,ox,oy,an,m in ((1.3,SX,SY,(3427,2958),mS),(1.25,-1500.,21500.,(1380,3400),1-mS)):
    t,v=put(sc,ox,oy,an); w=m*sm(150.,900.,v)+1e-6*(v>120); A+=(t-wide(t,SG))*w; W+=w
A/=np.maximum(W,1e-5); W=np.minimum(W,1.); L0=wide(H0,SG); ed=sm(0,700,np.minimum(np.minimum(XX-X0,X0+N*R-XX),np.minimum(YY-(Y1-N*R),Y1-YY+500)))
w=W*sm(3350.,3950.,wide(H0,200.)+90*wob)*sm(13500.,15800.,YY+360*wob)*ed; H=(L0+A*w+(H0-L0)*(1-w)).astype(np.float32); print('summit',H.max(),round(time.time()-t0,1))
# one summit, not two horns: the ridge to the left of it falls in one line, its teeth stay
rj0,rj1,ri0,ri1=int((SX-900-X0)/R),int((SX+40-X0)/R),int((Y1-21250)/R),int((Y1-20450)/R); q=H[ri0:ri1,rj0:rj1]; p=q.max(0); yr=blur(q.argmax(0)[None].astype(np.float32),30)[0]+ri0; xr=(X0+(np.arange(rj0,rj1)+.5)*R)-SX
p2=blur(p[None],20)[0]; d=(H.max()-6+.47*xr-p2)*sm(-820.,-560.,xr)*(1-sm(-120.,-10.,xr)); d=blur(np.clip(d,-140,90)[None],8)[0]; u=(np.arange(N)[:,None]-yr[None])*R; H[:,rj0:rj1]+=(d[None]*np.exp(-u*u/(2*230.**2))).astype(np.float32); print('ridge',d.min(),d.max())
# snow
def slope(a): gx,gy=grad(a,R); return np.hypot(gx,gy)
s1=slope(blur(H,1.1)); s2=slope(blur(H,4.)); s3=slope(wide(H,45.)); cv1=H-blur(H,4.); cv2_=H-wide(H,40.); gx,gy=grad(wide(H,60.),R); asp=np.arctan2(gx,gy)
n1,n2,n3,n4=noise(7.),noise(20.),noise(70.),noise(260.)
q=2.7*(s1-1.30)+1.5*(s2-1.12)+.55*(s3-.95)+.10*np.clip(cv1,-6,8)+.022*np.clip(cv2_,-25,30)+.20*n1+.20*n2+.16*n3+.14*n4-.12*np.cos(asp-2.2)
q-=.55*sm(5660.,5850.,H)*sm(-.2,1.,n3+.6); rock=sm(-.42,.42,q); low=1-sm(3000.,3900.,H); rock*=1-.35*low
n5,n6=noise(38.),noise(120.); lay0=H+.13*XX-.07*YY+46*n4+17*n3+5*n2
def ledge(S,wd,ph): # S metres from ledge to ledge, wd how tall the line of snow is
    f=(lay0/S+ph)%1.; d=np.minimum(f,1-f)*S; return np.exp(-(d/(wd*.5))**2)
LE=float(os.environ.get('LE','1')); l1=ledge(74.,13.,.2)*sm(-.35,.75,n6+.55*n5); l2=ledge(31.,8.,.55)*sm(.15,1.2,n5+.5*n6-.1); l3=ledge(170.,24.,.7)*sm(-.6,.6,n3+.3*n6)
led=np.clip(np.maximum(np.maximum(l1,.8*l2),l3),0,1)*sm(2.9,1.7,s2)*LE; rock0=rock.copy(); rock=rock*(1-.96*led)
Hs=H-(H-blur(H,2.2))*(1-rock0)*.75 # drifts round off what they cover
gx,gy=grad(Hs,R)
def planes(a,b,r): # of the four squares around a point, the one that is most of one slope
    k=r+1; c=r/2.; best=None
    ma,mb=cv2.blur(a,(k,k)),cv2.blur(b,(k,k)); v=cv2.blur(a*a,(k,k))-ma*ma+cv2.blur(b*b,(k,k))-mb*mb
    for ox,oy in ((-c,-c),(c,-c),(-c,c),(c,c)):
        M=np.float32([[1,0,ox],[0,1,oy]]); q=[cv2.warpAffine(z,M,(N,N),flags=cv2.INTER_NEAREST,borderMode=cv2.BORDER_REPLICATE) for z in (ma,mb,v)]
        if best is None: best=q
        else:
            t=q[2]<best[2]; best=[np.where(t,q[i],best[i]) for i in range(3)]
    return best[0],best[1]
FA=float(os.environ.get('FA','.85')); a1,b1=planes(gx,gy,8); a2,b2=planes(a1,b1,14); fx,fy=.45*a1+.55*a2,.45*b1+.55*b2; k9=1.22 # a little more relief between one plane and the next
gwx,gwy=blur(fx,16),blur(fy,16); fx,fy=gwx+(fx-gwx)*k9,gwy+(fy-gwy)*k9; fr=FA*sm(.25,.75,rock0); gx,gy=gx+(fx-gx)*fr,gy+(fy-gy)*fr
q9=led*sm(.3,.8,rock0); gx,gy=gx*(1-.55*q9),gy*(1-.55*q9) # snow on a ledge lies flatter than the wall
nz=1/np.sqrt(1+gx*gx+gy*gy); nx,ny=-gx*nz,-gy*nz
# light that reaches a place from the whole sky, and the two tones of the stone: layers that dip a little, and pale faces beside dark clefts
@nb.njit(parallel=True,fastmath=True)
def sky(h,r,K,st):
    n,m=h.shape; o=np.zeros((n,m),np.float32)
    for i in nb.prange(n):
        for j in range(m):
            s=0.
            for k in range(K):
                a=6.2832*(k+.5)/K; c=np.cos(a); d=np.sin(a); t=0.
                for u in st:
                    y=int(i+d*u); x=int(j+c*u)
                    if y<0 or x<0 or y>=n or x>=m: break
                    g=(h[y,x]-h[i,j])/(u*r)
                    if g>t: t=g
                s+=1./(1.+t*t)
            o[i,j]=s/K
    return o
h2=cv2.resize(H,(N//2,N//2),interpolation=cv2.INTER_AREA); ao=sky(h2,2*R,16,np.array([1.,2,3,5,8,13,21,34,55,89,130],np.float32)); ao=cv2.resize(ao,(N,N),interpolation=cv2.INTER_LINEAR)
lay=H+.16*XX-.10*YY+55*n4+14*n3; st=.5+.5*np.sin(lay/47.)*.6+.4*.5*np.sin(lay/17.+2*n4); tone=np.clip(.82+.30*(st-.5)+.05*n2+.05*n1+.018*np.clip(cv1,-7,7)+.008*np.clip(cv2_,-25,25)+.13*n4,.42,1.25)
half=lambda a:cv2.resize(a.astype(np.float32),(N//2,N//2),interpolation=cv2.INTER_AREA); nx,ny,rk,ao,tn=map(half,(nx,ny,rock,ao,tone)); und=half(np.clip(np.roll(led,7,0)*(1-led),0,1)*sm(.3,.8,rock0)); ao=ao*(1-.20*und); val=ao**1.15*(1-rk)+ao**1.15*tn*rk
np.save('out/kz_hero.npy',np.stack([nx,ny,rk,val]).astype(np.float32)); np.save('out/kz_H.npy',half(H)); np.save('out/kz_w.npy',half(w)); print('rock on the face',rk[(half(D)<3500)&(half(H)>4200)].mean(),'ao',ao.mean(),round(time.time()-t0,1))
# heights of the middle level, before the raising
m2=mh.copy(); X=-20480+(np.arange(4096)+.5)*10; Y=24480-(np.arange(4096)+.5)*10; j0=int(np.ceil((X0+20480)/10)); i0=int(np.ceil((24480-Y1)/10)); k=int(N*R/10); H10=cv2.resize(H,(k,k),interpolation=cv2.INTER_AREA); S10=.45*(1-sm(5500.,12500.,np.hypot(*(np.array(np.meshgrid(X[j0:j0+k],Y[i0:i0+k]))-np.array([2040.,20780.])[:,None,None])))); print('grid',X[j0]-5-X0,Y1-Y[i0]-5)
m2[i0:i0+k,j0:j0+k]=down(H10.astype(np.float64),S10); np.save('out/mid_h.npy',m2.astype(np.float32)); print('written',round(time.time()-t0,1),'change',np.abs(m2-mh).max())
def look(az,el,amb=.34):
    a,e=np.radians(az),np.radians(el); l=np.clip(nx*np.cos(e)*np.sin(a)+ny*np.cos(e)*np.cos(a)+np.sqrt(np.clip(1-nx*nx-ny*ny,0,1))*np.sin(e),0,1); c=(.90*(1-rk)+.20*rk)*(amb*val+.9*l*np.sqrt(val)); f,=front(half(H),5.,[np.clip(c,0,1).astype(np.float32)**.75],6.,tilt=1.5,z0=2600,z1=6000); return f
cv2.imwrite('out/kh1s.jpg',cv2.resize((np.vstack([np.hstack([look(225,16),look(120,6)]),np.hstack([look(180,26),look(255,4)])])*255).astype(np.uint8),None,fx=.5,fy=.75,interpolation=cv2.INTER_AREA))
