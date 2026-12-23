"""Route and ground of the New Goodaura run: real elevation (SRTM tiles), real run line (OSM), piste shaped on top."""
from geo import *
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d
NEAR=Dem(S+'dem/near.npz',2.6);MID=Dem(S+'dem/mid.npz');MID.h=MID.h+.55*(MID.h-gaussian_filter(MID.h,3.));FAR=Dem(S+'dem/far.npz')
def ss(a,b,x):
    t=np.clip((np.asarray(x,float)-a)/(b-a),0,1);return t*t*(3-2*t)
# ---- noise (own value noise, vectorised)
def _h(ix,iy,s):
    n=(ix.astype(np.int64)*374761393+iy.astype(np.int64)*668265263+s*1274126177)&0xFFFFFFFF
    n=((n^(n>>13))*1274126177)&0xFFFFFFFF
    return ((n^(n>>16))&0xFFFFFF)/float(0xFFFFFF)
def vn(x,y,s=0):
    ix,iy=np.floor(x),np.floor(y);fx,fy=x-ix,y-iy
    u,v=fx**3*(fx*(fx*6-15)+10),fy**3*(fy*(fy*6-15)+10)
    a,b,c,d=_h(ix,iy,s),_h(ix+1,iy,s),_h(ix,iy+1,s),_h(ix+1,iy+1,s)
    return ((a*(1-u)+b*u)*(1-v)+(c*(1-u)+d*u)*v)*2-1
def fbm(x,y,s=0,o=4,ridge=False,g=.5):
    t=0.;a=1.;n=0.
    for i in range(o):
        q=vn(x*2**i+17.3*i,y*2**i-9.1*i,s+i);t=t+a*((1-2*abs(q)) if ridge else q);n+=a;a*=g
    return t/n
# ---- route
def _route():
    K=seg(1259783840)            # end of Kikilo 1, past the Kikilo station
    A=seg(1217683224);G=seg(158820418);B=seg(1259783831);C=seg(668794725)
    i0=np.argmin(np.hypot(*(G-A[-1]).T));i1=np.argmin(np.hypot(*(G-B[0]).T))
    j=np.argmin(np.hypot(*(C-B[-1]).T));k=np.argmin(np.hypot(*(G-C[-1]).T))
    i2=np.argmin(np.hypot(*(G-np.array([-371,-551])).T))
    P=np.vstack([K[-4:-1],A,G[i0+1:i1],B,C[j+1:],G[k+1:i2+1]])
    keep=[0]
    for q in range(1,len(P)):
        if np.hypot(*(P[q]-P[keep[-1]]))>6:keep.append(q)
    P=P[keep];t=P[-1]-P[-2];t/=np.hypot(*t);return np.vstack([P,[P[-1]+t*q for q in (40,80,120)]])
P=_route()
_l=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]
_s=np.arange(0,_l[-1],1.)
_x=gaussian_filter1d(np.interp(_s,_l,P[:,0]),16,mode='nearest');_y=gaussian_filter1d(np.interp(_s,_l,P[:,1]),16,mode='nearest')
RS=np.r_[0,np.cumsum(np.hypot(np.diff(_x),np.diff(_y)))];RX,RY=_x,_y
SA=RS[np.argmin(np.hypot(RX-390,RY-506))]      # s where New Goodaura begins (Kikilo base)
_z=gaussian_filter1d(NEAR(RX,RY),22,mode='nearest')
RZ=np.minimum.accumulate(_z-np.arange(len(_z))*0.0)  # always descends
RZ=gaussian_filter1d(RZ,8,mode='nearest')
TX=np.gradient(RX,RS);TY=np.gradient(RY,RS);_n=np.hypot(TX,TY);TX/=_n;TY/=_n
def at(s,d=0):
    """world xy of (s along, d to the right)"""
    x,y=np.interp(s,RS,RX),np.interp(s,RS,RY);tx,ty=np.interp(s,RS,TX),np.interp(s,RS,TY)
    return x+ty*d,y-tx*d
_T=cKDTree(np.c_[RX,RY])
def sd(x,y):
    """nearest route coordinate: s, d (right positive)"""
    q=np.c_[np.ravel(x),np.ravel(y)];_,i=_T.query(q,workers=4)
    i0=np.clip(i,1,len(RS)-2);dx,dy=q[:,0]-RX[i0],q[:,1]-RY[i0]
    a=dx*TX[i0]+dy*TY[i0];s=RS[i0]+a
    ex,ey=np.interp(s,RS,TX),np.interp(s,RS,TY);cx,cy=np.interp(s,RS,RX),np.interp(s,RS,RY)
    d=(q[:,0]-cx)*ey-(q[:,1]-cy)*ex
    far=(i==0)|(i==len(RS)-1)
    d=np.where(far,np.sign(d)*np.hypot(dx,dy),d)
    return s.reshape(np.shape(x)),d.reshape(np.shape(x))
# half widths of the groomed run: narrow road first, then wide slopes
def wl(s):return np.interp(s-SA,[-80,-10,45,80,560,640,800,1100,1400],[9,9,6,4.6,5.2,9,20,24,20])
def wr(s):return np.interp(s-SA,[-80,-10,45,80,560,640,800,1100,1400],[12,14,12,9.5,10,14,26,28,20])
def ground(x,y):
    """macro ground, metres"""
    x=np.asarray(x,float);y=np.asarray(y,float);r=np.hypot(x+150,y-0)
    lim=np.abs(x)<4000;z=np.where(r<3400,NEAR(x,y),0);z2=MID(x,y);w=ss(2400,3300,r)
    z=z*(1-w)+z2*w;w=ss(20000,24000,np.hypot(x,y));z=z*(1-w)+FAR(x,y)*w
    return z
def shaped(x,y,s=None,d=None):
    """ground with the run cut into it (no small detail)"""
    if s is None:s,d=sd(x,y)
    z=ground(x,y);zr=np.interp(s,RS,RZ);a,b=wl(s),wr(s)
    f=np.where(d<0,1-ss(a,a+26,-d),1-ss(b,b+34,d))
    bank=np.where(d>b,np.minimum((d-b)*.10,2.2),0)*ss(60,110,s-SA)*(1-ss(560,640,s-SA))
    return z*(1-f)+(zr+bank)*f
if __name__=='__main__':
    print('SA',SA,'len',RS[-1])
    for q in range(0,int(RS[-1]),100):
        print(q,int(q-SA),[round(float(v),1) for v in at(q)],round(float(np.interp(q,RS,RZ)),1),'head',round(math.degrees(math.atan2(np.interp(q,RS,TX),np.interp(q,RS,TY)))%360))
