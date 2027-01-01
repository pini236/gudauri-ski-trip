import numpy as np,cv2
from tetlib import *
a=np.load('lidar2/tet_x51y485.npy'); b=np.load('lidar2/tet_x51y484.npy') # 2 m, overlap 12 m
A=np.concatenate([a[:-6],b[6-6+6:]],0); print(A.shape) 
m=~np.isfinite(A); A[m]=0; f=blur((~m).astype(np.float32),60)+1e-6; g=blur(A,60)/f; A[m]=g[m]
A=cv2.resize(A,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA); m=cv2.resize(m.astype(np.float32),(A.shape[1],A.shape[0]),interpolation=cv2.INTER_AREA)>.3; np.save('lidar2/tet4.npy',A.astype(np.float32)); print(A.shape,A.max(),np.unravel_index(A.argmax(),A.shape)) # 4 m
h=shade(A,4.,130,25); o=(h*255*(~m)).astype(np.uint8); cv2.imwrite('out/tet_top.jpg',cv2.resize(o,None,fx=.3,fy=.3,interpolation=cv2.INTER_AREA))
