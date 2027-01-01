# The same real cloud deck, calmer: a winter fog that fills valleys lies nearly level, in slow swells, without pits. Bands of its relief are weighed again, the hollows are made shallow
import numpy as np,sys
k,o=sys.argv[1],sys.argv[2]; rms=float(sys.argv[3]) if len(sys.argv)>3 else 22.; W6=[float(v) for v in sys.argv[4].split(',')] if len(sys.argv)>4 else [.7,1.,.80,.36,.16,.09,.05]; cut=float(sys.argv[5]) if len(sys.argv)>5 else 260.
h=np.load(f'sea/H_{k}.npy'); N=1024; K=np.hypot(np.fft.fftfreq(N),np.fft.fftfreq(N)[:,None])/10.; lam=1/np.maximum(K,1e-9)
W=np.interp(np.log(lam),np.log([30,90,200,420,850,1700,4000]),W6[::-1]); f=lambda a,w: np.real(np.fft.ifft2(np.fft.fft2(a)*w))
g=f(h,W); g=(g-np.median(g))/g.std(); g=np.where(g<-.2,-.2-.8*np.tanh((-.2-g)/1.),g); g=np.where(g>1.5,1.5+.9*np.tanh((g-1.5)/.9),g); g=f(g,np.exp(-(K*cut)**2))+f(h,np.where(lam<500,W,0))/h.std()
g-=g.mean(); g*=rms/g.std(); np.save(f'sea/H_{o}.npy',g); gx=(np.roll(g,-1,1)-np.roll(g,1,1))/20; gy=(np.roll(g,-1,0)-np.roll(g,1,0))/20; print('std %.1f min %.0f max %.0f slope rms %.3f skew %.2f'%(g.std(),g.min(),g.max(),np.sqrt((gx**2+gy**2).mean()),(g**3).mean()/g.std()**3))
if __name__=='__main__':
    from cloudreal import light; import cv2
    L=[np.maximum(light(x,125,8,10.),0) for x in (np.load('sea/H_C.npy'),g)]; cv2.imwrite('out/calm.jpg',np.hstack([np.clip(x/.35*255,0,255).astype('u1') for x in L]))
