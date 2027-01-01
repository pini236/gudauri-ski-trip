# packs the tile of cloudreal.py: a coarse part in twelve bits and the fine rest in eight
import numpy as np,cv2,json,os,sys
from PIL import Image
k=sys.argv[1] if len(sys.argv)>1 else '49_82_51'; amp=float(sys.argv[2]) if len(sys.argv)>2 else 1.
h=np.load(f'sea/H_{k}.npy')*amp; N=1024
def bsp(a,n): # the same rounding curve as the page uses (cubic B-spline), from a small tile to n x n
    m=a.shape[0]; u=(np.arange(n)+.5)*m/n-.5; i=np.floor(u).astype(int); f=u-i; g=1-f; w=np.array([g**3,4-3*f*f*(2-f),4-3*g*g*(2-g),f**3])/6; o=sum(w[q][:,None]*a[(i+q-1)%m] for q in range(4)); return sum(w[q][None]*o[:,(i+q-1)%m] for q in range(4))
n=256; k2=np.hypot(np.fft.fftfreq(N),np.fft.fftfreq(N)[:,None]); lowf=np.real(np.fft.ifft2(np.fft.fft2(h)*np.exp(-(k2/.055)**2))); q=lowf.reshape(n,4,n,4).mean((1,3)); lo,hi=float(q.min()),float(q.max()); v=np.round((q-lo)/(hi-lo)*4095).astype(int); rgb=np.zeros((n,n,3),'u1'); rgb[...,0]=v>>4; rgb[...,1]=(v&15)*16; Image.fromarray(rgb).save('web/data/cloud_h.webp',lossless=True,method=6)
L=bsp(v/4095*(hi-lo)+lo,N); D=h-L; r=float(np.percentile(np.abs(D),99.95)); c=np.clip(np.sign(D)*np.sqrt(np.minimum(np.abs(D)/r,1)),-1,1); im=np.round(c*127.5+127.5).astype('u1'); Image.fromarray(im).save('web/data/cloud_d.webp',quality=88,method=6)
b=np.asarray(Image.open('web/data/cloud_d.webp').convert('L')).astype(float); c=(b-127.5)/127.5; E=L+np.sign(c)*c*c*r-h; json.dump({'lo':round(lo,2),'hi':round(hi,2),'mean':round(float(h.mean()),2),'rng':round(r,2)},open('web/data/cloud.json','w'))
print('std %.1f low %.1f rest %.1f range %.1f error %.2f m'%(h.std(),L.std(),D.std(),r,E.std()),[os.path.getsize('web/data/cloud_'+x)//1000 for x in ('h.webp','d.webp')])
