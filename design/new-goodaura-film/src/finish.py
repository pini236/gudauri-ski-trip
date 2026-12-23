# EXR -> picture: sky behind, real haze by distance, camera response, a little grain
import numpy as np,cv2,sys,math,OpenEXR,numba as nb
from bake import B
from sky import SAZ,SEL
from scipy import ndimage as ni
CIR=None
S=np.array([math.sin(math.radians(SAZ))*math.cos(math.radians(SEL)),math.cos(math.radians(SAZ))*math.cos(math.radians(SEL)),math.sin(math.radians(SEL))])
def skyview(R,W,H,f):
    global CIR
    if CIR is None: CIR=np.load(B+'cirrus.npy')
    x=(np.arange(W)+.5-W/2)/f; y=-(np.arange(H)+.5-H/2)/f; X,Y=np.meshgrid(x,y); v=np.stack([X,Y,-np.ones_like(X)],-1); v/=np.linalg.norm(v,axis=-1,keepdims=True); d=v@R.T
    el=np.degrees(np.arcsin(np.clip(d[...,2],-1,1))); az=np.degrees(np.arctan2(d[...,0],d[...,1]))%360
    c=cv2.remap(CIR,((az-130)/.05).astype(np.float32),((44-el)/.05).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
    e=np.clip(el,0,60)[...,None]; cs=(d@S)[...,None]
    top=np.array([.060,.125,.265]); mid=np.array([.135,.235,.40]); low=np.array([.46,.56,.66])
    k1=1-np.exp(-e/7.5); k2=1-np.exp(-np.maximum(e-3,0)/20); base=(low*(1-k1)+mid*k1)*(1-k2)+top*k2
    base=base*(1+.55*np.clip(cs,0,1)**3)
    cl=np.array([.60,.635,.67])*(.80+.75*np.clip(cs,0,1)**3)*(.72+.28*np.clip(e/14,0,1))
    a=np.clip(c,0,1)[...,None]*.80
    return base*(1-a)+cl*a, d
def tone(x):
    # camera curve: soft shoulder, slight toe
    x=np.maximum(x,0); y=x*(1+x/ 6.0)/(1+x*.62); y=np.clip(y,0,1); s=np.where(y<=.0031308,12.92*y,1.055*np.maximum(y,1e-6)**(1/2.4)-.055); s=s+.16*(s*(1-s))*(2*s-1)*2.2
    return s
def finish(exr,out,fr,cam,scale=1.,final=(1920,1080)):
    ch={k:v for p in OpenEXR.File(exr).parts for k,v in p.channels.items()}; g=lambda n:np.asarray(ch[n].pixels,np.float32)
    k=[q for q in ch if 'Combined' in q or q in('RGBA','RGB')][0]; c=g(k); z=[q for q in ch if 'Depth' in q or q.endswith('.Z') or q=='Z'][0]; z=g(z); z=z[...,0] if z.ndim==3 else z
    nk=sorted(q for q in ch if 'Normal' in q); c=np.ascontiguousarray(c)
    if nk: import dn; c=c.copy(); c[...,:3]=dn.clean(np.ascontiguousarray(c[...,:3]),np.ascontiguousarray(np.stack([g(q) for q in nk],-1) if len(nk)==3 else g(nk[0])),np.ascontiguousarray(z),np.ascontiguousarray(c[...,3]))
    H,W=c.shape[:2]; rgb,a=c[...,:3],np.clip(c[...,3:4],0,1); f=W/2/math.tan(cam['fov']/2)
    sk,d=skyview(cam['R'],W,H,f)
    z=np.where(z>5e4,0,z); dist=z[...,None]
    be=np.array([1.5e-5,2.3e-5,3.9e-5])*.9; T=np.exp(-dist*be); air=np.array([.50,.60,.72])
    WB=np.array([.985,1.0,1.0]); E=cam.get('ev',.605)
    x=rgb*WB*E; x=x*T+air*(1-T)*a; x=x+sk*(1-a)
    # veiling glare and lens bloom
    b=cv2.GaussianBlur(x,(0,0),W/45); x=x*.955+b*.045
    y=np.arange(H)[:,None]/H-.5; xx=np.arange(W)[None]/W-.5; vg=1-.20*(xx**2*1.0+y**2*.6)*2; x=x*vg[...,None]
    s=tone(x); 
    if (W,H)!=final and scale==1.: s=cv2.resize(s.astype(np.float32),final,interpolation=cv2.INTER_LANCZOS4)
    l=s.mean(-1,keepdims=True); s=l+(s-l)*1.04
    bl=cv2.GaussianBlur(s.astype(np.float32),(0,0),1.1); s=s+(s-bl)*.20
    r=np.random.default_rng(fr); gr=r.standard_normal(s.shape[:2]).astype(np.float32); gr=cv2.GaussianBlur(gr,(0,0),.6); s=s+gr[...,None]*.0085
    cv2.imwrite(out,(np.clip(s[...,::-1],0,1)*255+r.random(s.shape)*.999).astype(np.uint8)); return s
