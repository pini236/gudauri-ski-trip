# The relief of the cloud sea: one tile of 3.8 km, domes upon domes with rounded valleys and no creases. Writes web/data/cloud_h.webp and cloud.json
import numpy as np, json
from PIL import Image
N=1024; rng=np.random.default_rng(11)
yy,xx=np.mgrid[0:N,0:N]/N
def smooth(seed,cut,pw=1.):
    r=np.random.default_rng(seed); f=np.fft.fft2(r.standard_normal((N,N))); k=np.hypot(np.fft.fftfreq(N)*N,(np.fft.fftfreq(N)*N)[:,None]); g=np.real(np.fft.ifft2(f*np.exp(-(k/cut)**2)*(1/np.maximum(k,1))**pw)); return (g-g.mean())/g.std()
def blur(a,s): k=np.hypot(np.fft.fftfreq(N),np.fft.fftfreq(N)[:,None]); return np.real(np.fft.ifft2(np.fft.fft2(a)*np.exp(-2*(np.pi*k*s)**2)))
def cells(n,seed,k,an=1.,warp=.30,lo=.15,pw=1.3):
    # soft union of domes: every cell has its own strength, and where two meet the join is round
    r=np.random.default_rng(seed); px=(r.random((n,n))*.86+.07); py=(r.random((n,n))*.86+.07); w=lo+(1-lo)*r.random((n,n))**pw; rot=r.random((n,n))*np.pi
    X=(xx*n+warp*smooth(seed+50,n*.9)+warp*.5*smooth(seed+52,n*2.2))%n; Y=(yy*n+warp*smooth(seed+51,n*.9)+warp*.5*smooth(seed+53,n*2.2))%n; I=np.floor(X).astype(int); J=np.floor(Y).astype(int); s=np.zeros((N,N))
    for dj in range(-2,3):
        for di in range(-2,3):
            i=(I+di)%n; j=(J+dj)%n; dx=I+di+px[j,i]-X; dy=J+dj+py[j,i]-Y; c=np.cos(rot[j,i]); q=np.sin(rot[j,i]); a=dx*c+dy*q; b=-dx*q+dy*c; R=.62+.34*w[j,i]
            h=w[j,i]*(1-((a/an)**2+(b*an)**2)/(R*R)); s+=np.exp(k*h)
    h=np.log(s)/k; return (h-h.min())/(h.max()-h.min())
A=blur(cells(5,3,6.,1.15,.15,.02,1.9),11); B=blur(cells(12,5,6.,1.12,.16,.06,1.4),6.5); C=blur(cells(28,7,6.,1.08,.16,.12,1.),3.6)
nz=lambda a:(a-a.min())/(a.max()-a.min()); A,B,C=nz(A),nz(B),nz(C); big=blur(A,8); h=165*A**1.35+(44+70*big)*B**1.25+(10+26*blur(B,5))*C
h+=18*smooth(21,3.); h=blur(h,1.2); lo,hi=float(h.min()),float(h.max()); print('lo %.0f hi %.0f mean %.0f std %.0f'%(lo,hi,h.mean(),h.std()))
gy,gx=np.gradient(h,3800/N); print('slope mean %.2f  90%% %.2f'%(np.hypot(gx,gy).mean(),np.percentile(np.hypot(gx,gy),90)))
q=np.real(np.fft.ifft2(np.fft.fft2(h)*(np.hypot(np.fft.fftfreq(N),np.fft.fftfreq(N)[:,None])<.25)))[::2,::2]; lo,hi=float(q.min()),float(q.max()); v=np.round((q-lo)/(hi-lo)*4095).astype(int); rgb=np.zeros((N//2,N//2,3),'u1'); rgb[...,0]=v>>4; rgb[...,1]=(v&15)*16; Image.fromarray(rgb).save('web/data/cloud_h.webp',lossless=True,method=6)
json.dump({'lo':round(lo,1),'hi':round(hi,1),'mean':round(float(h.mean()),1)},open('web/data/cloud.json','w'))
# a look from above, lit low from the left
n=(gx*-.93+gy*.3+.12)/np.sqrt(1+gx**2+gy**2); Image.fromarray(np.uint8(np.clip(n*1.1+.35,0,1)*255)).resize((700,700)).save('out/c5a.png'); Image.fromarray(np.uint8((h-lo)/(hi-lo)*255)).resize((700,700)).save('out/c5b.png')
