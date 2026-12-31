# Closed pits on mountain slopes are radar-model errors: fill them and smooth the patch
import numpy as np,cv2,time
from skimage.morphology import reconstruction
from sfs import blur
def depit(h,r,mind=1.5,name=''):
    t=time.time(); f=2; a=cv2.resize(h,(h.shape[1]//f,h.shape[0]//f),interpolation=cv2.INTER_AREA).astype(np.float32); s=a.copy(); s[1:-1,1:-1]=a.max(); fl=reconstruction(s,a,method='erosion').astype(np.float32); d=fl-a
    m=(d>mind).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(m,connectivity=8); print(name,'pits',n-1,'share',m.mean(),'max depth',d.max(),round(time.time()-t,1))
    # smooth a wide neighbourhood of each pit so that the rim goes too
    w=blur(cv2.dilate(m,np.ones((5,5),np.uint8)).astype(np.float32),60/(r*f)); w=np.clip(w*2.2,0,1); g=blur(fl,42/(r*f)); tgt=fl*(1-w)+g*w; dd=cv2.resize(tgt-a,(h.shape[1],h.shape[0]),interpolation=cv2.INTER_CUBIC); W=cv2.resize(w,(h.shape[1],h.shape[0]),interpolation=cv2.INTER_LINEAR); return h+dd,W
if __name__=='__main__':
    B=np.load('out/core_base.npy'); C,w=depit(B,3.,1.5,'core'); np.save('out/core_base_f.npy',C.astype(np.float32)); np.save('out/core_pitw.npy',w)
    B=np.load('out/mid_base.npy'); C,w=depit(B,10.,3.,'mid'); np.save('out/mid_base_f.npy',C.astype(np.float32))
