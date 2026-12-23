"""Linear render + distance -> the look of a helmet camera: haze, motion blur from the real camera move, sparkle, contrast, sharpening."""
from geo_paths import S
import sys,math,numpy as np,cv2,OpenEXR,glob,os
from concurrent.futures import ProcessPoolExecutor
MIX=float(os.environ.get('MIX','.6'))
SUN_AZ,SUN_EL=math.radians(143),math.radians(23);SD=np.array([math.sin(SUN_AZ)*math.cos(SUN_EL),math.cos(SUN_AZ)*math.cos(SUN_EL),math.sin(SUN_EL)])
def load(p):
    with OpenEXR.File(p) as f:
        for q in f.parts:
            for k,v in q.channels.items():
                if 'Combined' in k:rgb=v.pixels[...,:3]
                elif 'Noisy' in k:nz=v.pixels[...,:3]
                elif 'Depth' in k:z=v.pixels
                elif 'Index' in k:ix=v.pixels
    # on snow keep part of what the denoiser takes for noise: it is the texture of the snow
    rgb=np.array(rgb,np.float32);nz=np.array(nz,np.float32);z=np.array(z,np.float32);l0=lum(rgb)+1e-4;q=np.clip(lum(nz)/l0,.4,1.9)
    a=np.where((ix==2)&(z<2500),MIX,0.)*np.clip((cv2.GaussianBlur(l0,(0,0),2)-.35)/.45,.22,1);rgb=rgb*(1+(q-1)*a)[...,None]
    return np.array(rgb,np.float32),np.array(z,np.float32),np.array(ix,np.float32)
def basis(y,p,r):
    f=np.array([math.sin(y)*math.cos(p),math.cos(y)*math.cos(p),math.sin(p)]);R=np.array([math.cos(y),-math.sin(y),0]);u=np.cross(R,f);c,s=math.cos(r),math.sin(r);return R*c+u*s,u*c-R*s,f
FIX=None
def lum(c):return c@np.array([.2126,.7152,.0722],np.float32)
import numba as nb
@nb.njit(cache=True)
def _v(x,y,k):
    ix,iy=math.floor(x),math.floor(y);u,v=x-ix,y-iy;r=0.
    for a in(0,1):
        for b in(0,1):
            n=(int(ix+a)*374761393+int(iy+b)*668265263+k*1274126177)&0xFFFFFFFF;n=((n^(n>>13))*1274126177)&0xFFFFFFFF
            r+=((n^(n>>16))&0xFFFFFF)/16777215.*(u if a else 1-u)*(v if b else 1-v)
    return r*2-1
@nb.njit(cache=True)
def grain(x,y,fp):
    o=np.zeros(len(x))
    for i in range(len(x)):
        for k,(L,A) in enumerate(((.022,.085),(.048,.085),(.10,.065),(.23,.05),(.6,.04),(1.7,.035))):
            f=min(max((L/fp[i]-1.6)/2.5,0.),1.)
            if f>0:o[i]+=A*f*_v(x[i]/L+k*3.3,(y[i]+.3*x[i])/L,k)
    return o
def curve(x):
    """filmic: soft toe, long straight, white rolls off late"""
    x=np.maximum(x,0);a,b,c,d,e=2.51,.03,2.43,.59,.14;return np.clip(x*(a*x+b)/(x*(c*x+d)+e),0,1)
def one(p,out,W=None,seed=0):
    c,z,ix=load(p);h,w=z.shape;m=np.load(p[:-4]+'.npy');e,(y,pi,r),e2,(y2,p2,r2),fov=m[:3],m[3:6],m[6:9],m[9:12],m[12]
    F=w/2/math.tan(fov/2);X,Y=np.meshgrid(np.arange(w)+.5-w/2,h/2-np.arange(h)-.5);R,U,V=basis(y,pi,r)
    D=(X[...,None]*R+Y[...,None]*U+F*V)/F;n=np.linalg.norm(D,axis=-1);Du=D/n[...,None];sky=z>1e6;dist=np.where(sky,2e5,z)*n
    cs=np.clip(Du@SD,-1,1)
    # sparkle: facets that mirror the sun, only close by, world anchored
    near=(ix==2)&(dist<26)&(lum(c)>.45)
    if near.any():
        P=e+D[near]*z[near][:,None];q=np.floor(P/.022).astype(np.int64);k=(q[:,0]*374761393+q[:,1]*668265263+q[:,2]*2147483647)&0xFFFFFFFF;k=((k^(k>>13))*1274126177)&0xFFFFFFFF;k=(k^(k>>16))&0xFFFFFFFF
        g=(k&0xFFFF)/65535.;ph=(k>>16)/65535.*6.28;vw=Du[near]@np.array([31.,47.,23.]);hit=(g>.9965)*np.clip(np.sin(vw*9+ph),0,1)**6;c[near]+=(hit*1.6*np.clip(1-dist[near]/26,0,1))[:,None]
    # grain of the snow itself, fixed to the ground, each octave fading out before it can alias
    sn=(ix==2)&(dist<90)
    if sn.any():
        P=e+D[sn]*z[sn][:,None];G=grain(P[:,0],P[:,1],dist[sn]/F*np.sqrt(np.clip(dist[sn]/1.9,1,40)));c[sn]*=(1+G)[:,None].astype(np.float32)
    # softer small clouds than the ones rendered (cloudfix.py)
    global FIX
    if FIX is None and os.path.exists(S+'w/skyfix.npy'):FIX=np.load(S+'w/skyfix.npy')
    if FIX is not None and sky.any():
        H,WW=FIX.shape[:2];q=Du[sky];az=np.arctan2(q[:,0],q[:,1])%(2*np.pi);el=np.arcsin(np.clip(q[:,2],-1,1))
        mu=(az/2/np.pi*WW-.5).astype(np.float32);mv=((el+np.pi/2)/np.pi*H-.5).astype(np.float32);nn=len(mu);N=30000;pd=-nn%N;mu=np.pad(mu,(0,pd)).reshape(-1,N);mv=np.pad(mv,(0,pd)).reshape(-1,N)
        c[sky]*=cv2.remap(FIX,mu,mv,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE).reshape(-1,3)[:nn]
    # haze
    be=np.array([1/30e3,1/23e3,1/16.5e3]);t=np.exp(-dist[...,None]*be);hz=np.array([.40,.53,.74])*(1+1.3*np.clip(cs,0,1)[...,None]**6);
    c=np.where(sky[...,None],c,c*t+hz*(1-t)).astype(np.float32)
    # motion blur from camera movement
    R2,U2,V2=basis(y2,p2,r2);P=e+D*np.where(sky,1e6,z)[...,None]-e2;zz=np.maximum(P@V2,.05);mx=F*(P@R2)/zz-X;my=-(F*(P@U2)/zz-Y)
    L=np.hypot(mx,my);k=.55*np.minimum(1,.030*w/np.maximum(L*.55,1e-3));mx,my=(mx*k).astype(np.float32),(my*k).astype(np.float32);rm=1-cv2.dilate((ix==1).astype(np.float32),np.ones((3,3)));mx=cv2.blur(mx,(5,5))*rm;my=cv2.blur(my,(5,5))*rm;gx,gy=np.meshgrid(np.arange(w,dtype=np.float32),np.arange(h,dtype=np.float32))
    a=np.zeros_like(c)
    for s in map(np.float32,np.linspace(-.5,.5,7)):a+=cv2.remap(c,gx+mx*s,gy+my*s,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)
    c=a/7
    # lens: veil and bloom
    b=cv2.GaussianBlur(np.maximum(c-1.35,0),(0,0),w/160)*.35+cv2.GaussianBlur(np.maximum(c-1.6,0),(0,0),w/28)*.35;c=c+b
    sx=SD@R,SD@U,SD@V
    if sx[2]>.1:c=c+np.array([1.,.96,.9])*(.10*math.exp(-max(0,math.hypot(sx[0]/sx[2]*F/w,(sx[1]/sx[2]*F-h/2)/w*(sx[1]/sx[2]*F>h/2)))*2.2))
    # tone
    l=lum(c)[...,None];c=l+(c-l)*1.10;c=np.where(sky[...,None],c*.80,l+(c*np.array([1.10,1.0,.85])-l)*np.where(ix==2,.80,1.)[...,None]);c=curve(c*.47)**(1/2.2)
    sm=cv2.GaussianBlur(c.astype(np.float32),(0,0),w/60);c=c+(c-sm)*.16              # the camera's local contrast
    s1=cv2.GaussianBlur(c.astype(np.float32),(0,0),1.1*w/1280);c=c+(c-s1)*.55         # and its sharpening
    l=lum(c)[...,None];c=l+(c-l)*1.13
    rng=np.random.default_rng(seed);g=cv2.GaussianBlur(rng.normal(0,1,(h,w)).astype(np.float32),(0,0),.7)*.011;c=c+g[...,None]*(1.2-l)
    v=1-.10*((X/w*2)**2+(Y/w*2)**2)**1.2;c=c*v[...,None]
    cv2.imwrite(out,(np.clip(c,0,1)*255+rng.random((h,w,1))).clip(0,255).astype(np.uint8)[...,::-1]);return out
if __name__=='__main__':
    src,dst=sys.argv[1:3];os.makedirs(dst,exist_ok=True);J=[]
    for i,p in enumerate(sorted(q for q in glob.glob(src+'/*.exr') if 'tmp' not in q)):
        o=dst+'/'+os.path.basename(p)[:-4]+'.png'
        if not os.path.exists(o) or os.path.getmtime(o)<os.path.getmtime(p) or 'force' in sys.argv:J.append((p,o,None,i))
    with ProcessPoolExecutor(4) as E:
        for _ in E.map(one,*zip(*J)) if J else []:pass
    print('graded',len(J))
