# the same relief, with the long swells lower and the cells higher
import numpy as np,sys,cv2
from cloudreal import light
k,o=sys.argv[1],sys.argv[2]; a=[float(v) for v in sys.argv[3:7]] # weight of waves longer than 3 km, about 1.5 km, about 500 m, under 120 m
h=np.load(f'sea/H_{k}.npy'); N=1024; K=np.hypot(np.fft.fftfreq(N),np.fft.fftfreq(N)[:,None])/10.; lam=1/np.maximum(K,1e-9); W=np.interp(np.log(lam),np.log([20,120,500,1500,3500,1e6]),[a[3],a[3],a[2],a[1],a[0],a[0]]); g=np.real(np.fft.ifft2(np.fft.fft2(h)*W))
lim=float(sys.argv[7]) if len(sys.argv)>7 else 260.; g-=np.median(g); g=np.where(g<0,-lim*np.tanh(-g/lim),g); m=np.percentile(g,99.9); g=np.where(g>0,m*1.15*np.tanh(g/(m*1.15)),g); g-=g.mean(); np.save(f'sea/H_{o}.npy',g); gx=(np.roll(g,-1,1)-np.roll(g,1,1))/20; gy=(np.roll(g,-1,0)-np.roll(g,1,0))/20; print('std %.0f min %.0f max %.0f slope %.2f'%(g.std(),g.min(),g.max(),np.sqrt((gx**2+gy**2).mean())))
