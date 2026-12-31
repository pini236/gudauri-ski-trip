import numpy as np,cv2
from view1 import win
from PIL import Image
g=lambda n,b: np.load(f'mid/{n}_{b}.npy').astype(np.float32)
A='S2C_38TMN_20260823_0_L2A'; r,n,b,gr,s=[g(A,k) for k in('B04','B08','B02','B03','B11')]
nd=(n-r)/np.maximum(n+r,1); rf=np.load('out/rockfr.npy').max(0)
f=np.clip((nd-.74)/.08,0,1)*np.clip((520-r)/160,0,1)*np.clip((2300-s)/500,0,1)
W='S2A_38TMN_20241221_0_L2A'; rw,nw=g(W,'B04'),g(W,'B08'); ev=np.clip(((nw-rw)/np.maximum(nw+rw,1)-.38)/.2,0,1)*(rw<1200)
forest=f*np.clip((rf-.12)/.3,0,1); np.save('out/forest10.npy',forest.astype(np.float32)); np.save('out/everg10.npy',(ev*f).astype(np.float32))
print('forest',forest.mean(),'evergreen',(ev*f).mean())
s_=win(-10000,10000,-14000,8000); im=np.stack([rf[s_],forest[s_],(ev*f)[s_]],-1); Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).resize((1000,1100)).save('out/fo.png')
tc=np.stack([r,gr,b],-1)[s_]; Image.fromarray((np.clip(tc/2600,0,1)**.6*255).astype(np.uint8)).resize((1000,1100)).save('out/su.jpg',quality=88)
a=np.concatenate([np.array(Image.open('out/fo.png')),np.array(Image.open('out/su.jpg'))],1); Image.fromarray(a).save('out/fo.jpg',quality=88)
