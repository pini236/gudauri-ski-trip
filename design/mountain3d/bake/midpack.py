# the middle level after Kazbek's new face: heights, and the steepness map where the close picture takes over
import numpy as np,cv2,os
from encode import *
h=np.load('out/mid_h.npy'); relief(h,'mid',10.,24.,88,800.,.1,'webp')
m=np.load('out/mid_rock2.npy'); z=np.load('out/kz_hero.npy')[2]; i0,j0=228,1738; r=cv2.resize(z,(1024,1024),interpolation=cv2.INTER_AREA); a=np.abs((np.arange(1024)+.5)*10-5120); q=np.maximum(a[:,None],a[None]); w=np.clip((5060-q)/410,0,1); w=(w*w*(3-2*w)).astype(np.float32)
m[i0:i0+1024,j0:j0+1024]=m[i0:i0+1024,j0:j0+1024]*(1-w)+r*w; np.save('out/mid_rock3.npy',m.astype(np.float32)); Image.fromarray(np.clip(m*255,0,255).astype(np.uint8),'L').save('web/data/mid_rock.webp',quality=82,method=6); print('rock MB',os.path.getsize('web/data/mid_rock.webp')/1e6)
