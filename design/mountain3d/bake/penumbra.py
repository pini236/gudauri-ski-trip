# Soft edges for the shadows of the mountains: the sun is a disc, so the further away the ridge that throws the shadow, the wider its edge.
# For every place the distance to that ridge is found (at the minute the sun comes and at the minute it goes); the minutes are smoothed over the width of the edge, and the width is kept
import numpy as np,cv2,numba as nb,time,os,sys
from encode_all import *
from sunmap import raised
from horizon import sunpos
K=.0093*3.2 # the width of the edge per metre of distance: three times as wide as in nature, or from ten kilometres it reads as a cut
@nb.njit(fastmath=True)
def at(h,x,y,x0,y1,r):
    n=h.shape[0]; u=(x-x0)/r-.5; v=(y1-y)/r-.5; j=int(u); i=int(v)
    if j<0 or i<0 or j>=n-1 or i>=n-1: return -1e9
    f=u-j; g=v-i; return (h[i,j]*(1-f)+h[i,j+1]*f)*(1-g)+(h[i+1,j]*(1-f)+h[i+1,j+1]*f)*g
@nb.njit(parallel=True,fastmath=True)
def dist(T,AZ,EL,T0,DT,h0,h1,h2,lev,R0,X0,Y1,base):
    n=T.shape[0]; D=np.zeros((n,n),np.float32)
    for i in nb.prange(n):
        for j in range(n):
            t=T[i,j]
            if t<486 or t>1094: D[i,j]=400.; continue
            k=int((t-T0)/DT); k=max(0,min(k,AZ.shape[0]-1)); az=AZ[k]; el=EL[k]; sx=np.sin(az); sy=np.cos(az); te=np.tan(el); x=X0+(j+.5)*R0; y=Y1-(i+.5)*R0
            z=at(h0,x,y,-6144.,6144.,3.) if lev==0 else at(h1,x,y,-20480.,24480.,10.) if lev==1 else at(h2,x,y,-81920.,93920.,80.)
            s=base; best=-1e9; bs=base
            while s<26000.:
                px=x+sx*s; py=y+sy*s; h=-1e9
                if lev==0 and s<900.: h=at(h0,px,py,-6144.,6144.,3.)
                if h<-1e8 and lev<2: h=at(h1,px,py,-20480.,24480.,10.)
                if h<-1e8: h=at(h2,px,py,-81920.,93920.,80.)
                if h<-1e8: break
                e=(h-(z+s*te-s*s/(2*6371000*1.13)))/s
                if e>best: best=e; bs=s
                s+=max(base*.7,.018*s)
            D[i,j]=bs
    return D
def vblur(a,sg): # blur whose width (in texels) changes from place to place
    S=[0.,.7,1.4,2.8,5.6,11.2,22.4]; B=[a]+[cv2.GaussianBlur(a,(0,0),s) for s in S[1:]]; o=np.zeros_like(a); S=np.array(S); k=np.clip(np.searchsorted(S,sg,side='right')-1,0,len(S)-2); f=np.clip((sg-S[k])/(S[k+1]-S[k]),0,1)
    for q in range(len(S)-1): m=k==q; o+=np.where(m,B[q]*(1-f)+B[q+1]*f,0)
    return o.astype(np.float32)
def work(n,H0,H1,H2):
    t0=time.time(); lev,r,X0,Y1,f,lo,hi,base=dict(core=(0,6.,-6144.,6144.,2,8.,63.,9.),mid=(1,20.,-20480.,24480.,2,24.,63.,24.),far=(2,80.,-81920.,93920.,1,90.,130.,120.))[n]
    a1,b1,a2,b2=np.load(f'out/{n}_sun.npy'); none=(b2<=0); F=half(np.where(none,1095.,a1).astype(np.float32),f); L=half(np.where(none,485.,b2).astype(np.float32),f)
    ts=np.arange(485,1096,1.); az,el=sunpos(ts); az=np.radians(az); el=np.radians(el); out=[]; W=[]
    for q,T in ((0,F),(1,L)):
        D=dist(T,az,el,485.,1.,H0,H1,H2,lev,r,X0,Y1,base); w=np.clip(K*D,lo,hi); m=cv2.erode(cv2.dilate(w,np.ones((3,3))),np.ones((3,3))); w=np.maximum(cv2.GaussianBlur(w,(0,0),1.6),cv2.GaussianBlur(m,(0,0),1.6)*.9); G=vblur(T,np.maximum(w/r/2.5,dict(core=1.15,mid=1.,far=.8)[n])); # where the shadow of one ridge gives way to that of another the minutes jump: drawn over a few values, or the edge shows their squares
        out.append(G); W.append(w); print(n,'first' if q==0 else 'last','distance',np.percentile(D,[10,50,90]).round(),'width',np.percentile(w,[10,50,90]).round(1),round(time.time()-t0,1),flush=True)
    return out,W
if __name__=='__main__':
    H0=cv2.GaussianBlur(np.load('out/core_h.npy'),(0,0),3.); h1,_=raised(np.load('out/mid_h.npy'),np.load('out/far_h.npy')); H1=cv2.GaussianBlur(h1,(0,0),1.); H2=np.load('out/far_h_up.npy')
    for n in (sys.argv[1:] or ('core','mid','far')):
        (F,L),(wF,wL)=work(n,H0,H1,H2); gray(tfirst(F).astype(np.float32),f'{n}_s0.webp',92 if n!='far' else 90); gray(tlast(L).astype(np.float32),f'{n}_s1.webp',92 if n!='far' else 90)
        if n!='far':
            im=np.asarray(Image.open(OUT+f'{n}_m.jpg').convert('RGB')).copy(); im[...,2]=np.clip(half(wF)*4,0,255); Image.fromarray(im).save(OUT+f'{n}_m.jpg',quality=88,subsampling=0,optimize=True); gray(half(wL)*4,f'{n}_w.webp',80)
        print([(k,round(os.path.getsize(OUT+f'{n}_{k}')/1e6,3)) for k in ('s0.webp','s1.webp')+(('m.jpg','w.webp') if n!='far' else ())])
    os.system('sh manifest.sh')
