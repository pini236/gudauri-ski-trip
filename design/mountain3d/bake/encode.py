# Pack the baked fields into small image files for the page; reports the slope error of every packed relief
import numpy as np,cv2,time,sys,os,json
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
OUT='web/data/'
def cr(f): # Catmull-Rom weights for phases of an up-scaling by 4 (texel centres)
    t=f; return np.stack([-.5*t+t*t-.5*t**3,1-2.5*t*t+1.5*t**3,.5*t+2*t*t-1.5*t**3,-.5*t*t+.5*t**3],-1)
def up4(b): # b: n x n coarse centres -> 4n x 4n fine centres, clamped edges; the shader does exactly this
    n=b.shape[0]; i=np.arange(4*n); u=(i+.5)/4-.5; k=np.floor(u).astype(int); W=cr(u-k).astype(np.float32); K=np.clip(k[:,None]+np.arange(-1,3)[None],0,n-1)
    a=np.einsum('ik,ikj->ij',W,b[K]); return np.einsum('jk,ijk->ij',W,a[:,K])
def save16(b,name,lo,step,blue=None): # 16 bit height in R,G
    v=np.clip(np.round((b-lo)/step),0,65535).astype(np.uint32); im=np.zeros(b.shape+(3,),np.uint8); im[...,0]=v>>8; im[...,1]=v&255
    if blue is not None: im[...,2]=blue
    Image.fromarray(im).save(OUT+name,optimize=True); return v*step+lo
def gray(a,name,q,ss=None):
    im=Image.fromarray(np.clip(np.round(a),0,255).astype(np.uint8))
    if name.endswith('.webp'): im.convert('RGB').save(OUT+name,quality=q,method=6)
    else: im.save(OUT+name,quality=q,optimize=True,progressive=False)
    return np.asarray(Image.open(OUT+name).convert('RGB'))[...,1].astype(np.float32)
def relief(h,name,r,rng,q,lo,step=.1,ext='jpg'):
    n=h.shape[0]//4; b=cv2.resize(h,(n,n),interpolation=cv2.INTER_AREA); b2=save16(b,name+'_b.png',lo,step).astype(np.float32); u=up4(b2); d=h-u
    c=np.sign(d)*np.sqrt(np.minimum(np.abs(d)/rng,1)); 
    v=gray(127.5+127.5*c,f'{name}_d.{ext}',q); c2=(v-127.5)/127.5; h2=u+np.sign(c2)*c2*c2*rng
    gx=lambda a:(a[1:-1,2:]-a[1:-1,:-2])/(2*r); e=gx(h2)-gx(h); s=[os.path.getsize(OUT+name+x) for x in ('_b.png',f'_d.{ext}')]
    print(name,ext,q,'MB',[round(x/1e6,2) for x in s],'clipped',float((np.abs(d)>rng).mean()),'height err',float(np.std(h2-h).round(3)),'slope err rms',float(np.std(e).round(4)),'p99',float(np.percentile(np.abs(e),99).round(4)),'of slope detail',float(np.std(gx(h)-gx(u)).round(4)),flush=True)
    return h2
if __name__=='__main__':
    t=time.time(); h0=np.load('out/core_h.npy')
    with ThreadPoolExecutor(4) as ex: list(ex.map(lambda a: relief(h0,a[0],3.,a[1],a[2],900.,.1,a[3]),[('t1',9.,80,'jpg'),('t2',9.,88,'jpg'),('t3',9.,80,'webp'),('t4',9.,90,'webp')]))
    print(time.time()-t)
