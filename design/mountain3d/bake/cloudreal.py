# The relief of the sea of cloud, from a real one: a cloud deck over the valleys of Georgia seen by Sentinel-2 at 10 m, its light turned into height, closed into a tile of 10.24 km
import os,json,sys,numpy as np,cv2
from PIL import Image
N=1024; OV=176; M=N+OV
def fetch(k,x,y):
    f=f'sea/W_{k}_{x}_{y}.npy'
    if os.path.exists(f): return np.load(f)
    import rasterio; from rasterio.windows import Window
    os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',CPL_VSIL_CURL_ALLOWED_EXTENSIONS='.tif'); g=json.load(open('sea/rank.json'))[k]; a=[]
    for b in ('B04','B03','B08'):
        with rasterio.open('/vsicurl/https://sentinel-cogs.s3.us-west-2.amazonaws.com/'+g[7]+b+'.tif') as d: a.append(d.read(1,window=Window(int(x*100-M/2),int(y*100-M/2),M,M)).astype(np.float32))
    a=np.array(a); np.save(f,a); return a
def seam(d): # the path down a strip where two pictures differ least
    h,w=d.shape; c=d.copy(); 
    for i in range(1,h):
        p=c[i-1]; q=np.minimum(p,np.minimum(np.r_[1e9,p[:-1]],np.r_[p[1:],1e9])); c[i]+=q
    j=int(np.argmin(c[-1])); o=np.zeros(h,int)
    for i in range(h-1,-1,-1):
        o[i]=j
        if i: lo=max(j-1,0); j=lo+int(np.argmin(c[i-1,lo:j+2]))
    return o
def close(a): # wrap left and right along the best seam
    L=a[:,:OV]; R=a[:,N:N+OV]; d=(cv2.GaussianBlur(L,(0,0),1.5)-cv2.GaussianBlur(R,(0,0),1.5))**2+.002; d[:,:6]=9; d[:,-6:]=9; s=seam(d); x=np.arange(OV)[None]; m=np.clip((x-s[:,None])/5.+.5,0,1); o=a[:,:N].copy(); o[:,:OV]=L*m+R*(1-m); return o
def blurp(a,s): k2=(np.fft.fftfreq(a.shape[0])[:,None]**2+np.fft.fftfreq(a.shape[1])[None]**2); return np.real(np.fft.ifft2(np.fft.fft2(a)*np.exp(-2*np.pi**2*k2*s*s)))
def relief(k,x,y,az,el,gain=.55,deep=.55,lo=4200.):
    b=fetch(k,x,y); I=b[0]*.5+b[1]*.5; g=cv2.GaussianBlur(I,(0,0),130); l=np.log(np.maximum(I,300)/g); l=np.clip(l,-1.1,.62); l=close(close(l).T).T; l-=l.mean()
    f=np.fft.fft2(l); ky=-np.fft.fftfreq(N)[:,None]/10.; kx=np.fft.fftfreq(N)[None]/10.; K=np.hypot(kx,ky); a,e=np.radians(az),np.radians(el); ks=kx*np.sin(a)+ky*np.cos(a); D=2*np.pi*gain/np.tan(e)*(-1j*ks+deep*K); D[0,0]=1; H=f/D*(1-np.exp(-(K*lo)**2)); H[0,0]=0; h=np.real(np.fft.ifft2(H)); return l,h
def light(h,az,el,r=10.): gx=(np.roll(h,-1,1)-np.roll(h,1,1))/(2*r); gy=-(np.roll(h,-1,0)-np.roll(h,1,0))/(2*r); a,e=np.radians(az),np.radians(el); return (-gx*np.sin(a)*np.cos(e)-gy*np.cos(a)*np.cos(e)+np.sin(e))/np.sqrt(1+gx*gx+gy*gy)
if __name__=='__main__':
    R=json.load(open('sea/rank.json')); out=[]
    for k,x,y in ((49,82,51),(49,90,42),(45,40,88)):
        l,h=relief(k,x,y,R[k][2],R[k][3]); gx=(np.roll(h,-1,1)-np.roll(h,1,1))/20; gy=(np.roll(h,-1,0)-np.roll(h,1,0))/20; print(k,x,y,'std %.0f min %.0f max %.0f slope rms %.2f'%(h.std(),h.min(),h.max(),np.sqrt((gx**2+gy**2).mean()))); np.save(f'sea/H_{k}_{x}_{y}.npy',h)
        u=lambda a,p=(1,99.5):(np.clip((a-np.percentile(a,p[0]))/(np.percentile(a,p[1])-np.percentile(a,p[0])),0,1)*255).astype(np.uint8)
        out.append(np.hstack([cv2.resize(u(v),(560,560),interpolation=cv2.INTER_AREA) for v in (np.roll(l,(300,300),(0,1)),h,np.maximum(light(h,250,14),0),np.maximum(light(h,60,10),0))]))
    cv2.imwrite('sea/h1.jpg',np.vstack(out),[1,90])
