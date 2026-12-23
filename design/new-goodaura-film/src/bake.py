# Bakes the run: centreline, piste profile, edges, and every ski track as height. Strip coordinates: s along the run, d to the LEFT of travel.
import numpy as np,numba as nb,sys
from path import *
from paths import B
DS,DD=.02,.0125; D0=-14.; D1=14.          # track strip
rng=np.random.default_rng(7)
def sm1(n,sig,seed): 
    r=np.random.default_rng(seed).standard_normal(n+int(8*sig)); v=ni.gaussian_filter1d(r,sig)[int(4*sig):int(4*sig)+n]; return v/v.std()
@nb.njit(fastmath=True)
def h2(i,j,k):
    n=(i*374761393+j*668265263+k*1274126177)&0xffffffff; n=((n^(n>>13))*1274126177)&0xffffffff; return ((n^(n>>16))&0xffffff)/16777215.
@nb.njit(fastmath=True)
def vn(x,y,k):
    i=int(np.floor(x)); j=int(np.floor(y)); f=x-i; g=y-j; f=f*f*f*(f*(f*6-15)+10); g=g*g*g*(g*(g*6-15)+10)
    return ((h2(i,j,k)*(1-f)+h2(i+1,j,k)*f)*(1-g)+(h2(i,j+1,k)*(1-f)+h2(i+1,j+1,k)*f)*g)*2-1
@nb.njit(fastmath=True)
def ski(H,W,Tn,s0,s1,dc,ang,wid,dep,rim,smear,seed,DS,DD,D0):
    # one ski: dc centre per s row; wid half width; dep depth; smear 0..1 how much corduroy is wiped
    nS,nD=H.shape
    for i in range(s0,s1):
        s=i*DS; c=dc[i-s0]; w=wid[i-s0]; a=dep[i-s0]*(1+.35*vn(s*1.3,seed*7.1,seed)); m=smear[i-s0]
        if a<=0: continue
        R=w+.10; j0=max(0,int((c-R-D0)/DD)); j1=min(nD-1,int((c+R-D0)/DD)+1)
        for j in range(j0,j1):
            x=(D0+j*DD-c); q=abs(x)/w
            if q<1.15:
                p=1-min(1.,max(0.,(q-.72)/.43)); p=p*p*(3-2*p)
                tilt=.35*x/w*rim[i-s0]           # edge set: one side deeper
                H[i,j]=min(H[i,j]*(1-.8*p*m),0.)*(1-p)+H[i,j]*(1-p)*0+(-a*(1+tilt))*p + H[i,j]*0 if m>.5 else H[i,j]-a*p*(1+tilt)
                W[i,j]=max(W[i,j],p*m)
            e=(abs(x)-w*1.12)/.028
            if e>-1.5 and e<3:
                side=1. if x*rim[i-s0]>0 else .35
                r=np.exp(-e*e)*a*.55*side*(.30+1.5*max(0.,vn(s*11,x*34+seed,seed+3))+.7*max(0.,vn(s*27,x*50+seed,seed+4)))
                H[i,j]+=r
@nb.njit(parallel=True,fastmath=True)
def rough(H,W,G,DS,DD,D0):
    # loose granules and crumbs, in patches
    nS,nD=H.shape
    for i in nb.prange(nS):
        s=i*DS
        for j in range(nD):
            d=D0+j*DD
            a0=s*.73+d*.68; b0=d*.73-s*.68
            m=vn(s*.16,d*.5,21)+.6*vn(s*.6,d*1.4,22)+.35*vn(s*2.2,d*4.2,23); m=min(1.,max(0.,(m-.12)*2.2)); m*=(1-.45*W[i,j])
            G[i,j]=m
            if m>0:
                a=s*.80+d*.6; b=d*.8-s*.6; e=s*.38-d*.92; f=d*.38+s*.92; g=max(0.,vn(a*18,b*18,31)-.05)*1.3+max(0.,vn(e*35,f*35,32)-.1)*.8; H[i,j]+=m*(.0150*g-.0025)
                W[i,j]=max(W[i,j],min(1.,m*.9))
            q=vn(a0*22,b0*22,33); q2=vn(a0*41+9,b0*41,34); H[i,j]+=.0021*(1-.5*W[i,j]*(1-m))*(q+.7*q2)
            c=vn((s*.8+d*.6)*8+.8*vn(s*11,d*11,43),(d*.8-s*.6)*8+.8*vn(s*11,d*11,44),41)
            if c>.70: H[i,j]+=(c-.70)*.12*(.3+m)
def rip(a,ls,ld,f):
    out=[[None]*ld for _ in range(ls)]
    cur=a.astype(np.float32)
    for l in range(ls):
        c2=cur
        for k in range(ld):
            out[l][k]=c2; 
            if k<ld-1: c2=(c2[:,0:c2.shape[1]//2*2:2]+c2[:,1:c2.shape[1]//2*2:2])*.5
        cur=(cur[0:cur.shape[0]//2*2:2]+cur[1:cur.shape[0]//2*2:2])*.5
    # flatten
    off=np.zeros((ls,ld,3),np.int64); n=0; fl=[]
    for l in range(ls):
        for k in range(ld): x=out[l][k]; off[l,k]=(n,x.shape[0],x.shape[1]); n+=x.size; fl.append(f(x).ravel())
    return np.concatenate(fl),off
if __name__=='__main__':
    c,s0=center(); n=len(c); s=np.arange(n)
    t=np.gradient(c,axis=0); t/=np.hypot(t[:,0],t[:,1])[:,None]; nl=np.stack([-t[:,1],t[:,0]],1)
    zn=hs(c[:,0],c[:,1]); z=ni.gaussian_filter1d(np.minimum.accumulate(ni.gaussian_filter1d(zn,16)),12)
    zl=hs(*(c+nl*9).T); zr=hs(*(c-nl*9).T); tilt=ni.gaussian_filter1d((zl-zr)/18,25)*.45
    wl=6.6+1.1*sm1(n,28,1)+2.6*np.exp(-((s-s0-520)/90)**2)+2.*np.exp(-((s-s0+10)/60)**2); wr=6.4+1.0*sm1(n,33,2)+3.2*np.exp(-((s-s0-560)/100)**2)+2.*np.exp(-((s-s0+10)/60)**2)
    wl=np.clip(wl,5,11.5); wr=np.clip(wr,5,11.5)
    hl=np.clip(.50+.17*sm1(n,18,3),.18,.9)*(1-.75*np.exp(-((s-s0-540)/45)**2)); hr=np.clip(.30+.13*sm1(n,22,4),.10,.6)*(1-.8*np.exp(-((s-s0-560)/60)**2))
    hl*=1-.9*np.exp(-((s-s0+15)/40)**2); hr*=1-.9*np.exp(-((s-s0+15)/40)**2)
    np.savez(B+'run.npz',c=c,t=t,nl=nl,z=z,tilt=tilt,wl=wl,wr=wr,hl=hl,hr=hr,s0=s0)
    nS=int(n/DS); nD=int((D1-D0)/DD); H=np.zeros((nS,nD),np.float32); W=np.zeros((nS,nD),np.float32); G=np.zeros((nS,nD),np.float32)
    ss=np.arange(nS)*DS; WL=np.interp(ss,s,wl); WR=np.interp(ss,s,wr)
    N=int(sys.argv[1]) if len(sys.argv)>1 else 270
    for k in range(N):
        a=rng.uniform(-60,n-60); ln=rng.choice([rng.uniform(25,110),rng.uniform(200,900)],p=[.45,.55]); i0=max(0,int(a/DS)); i1=min(nS,int((a+ln)/DS))
        if i1-i0<400: continue
        q=ss[i0:i1]; u=rng.random(); L=rng.uniform(28,75); A=rng.choice([rng.uniform(.1,.8),rng.uniform(1.2,4.2)],p=[.62,.38])
        ph=rng.uniform(0,6.28); base=rng.uniform(-1,1); mid=(WL-WR)[i0:i1]/2; half=(WL+WR)[i0:i1]/2
        wob=np.interp(q,np.linspace(q[0],q[-1],24),ni.gaussian_filter1d(rng.standard_normal(24),1.2))*.7
        dc=mid+base*(half-1)*.93+A*np.sin(2*np.pi*q/L+ph+.6*np.sin(q/L*2.1+ph))+wob
        lim=half-.5; x=(dc-mid)/lim; dc=mid+lim*np.tanh(x*1.05)
        cur=np.gradient(np.gradient(dc,DS),DS); cur=ni.gaussian_filter1d(cur,40); cu=np.clip(abs(cur)/.05,0,1)
        old=rng.random(); sep=rng.uniform(.16,.42)+.12*np.sin(q/9+ph)
        skid=np.clip((cu-.25)*rng.uniform(.2,1.8),0,1)
        for sd in (-1,1):
            wid=.032+.018*rng.random()+skid*rng.uniform(.03,.17)*(.6+.4*np.sin(q*.9+sd)); dep=(.006+.015*rng.random()**1.5)*(1-.55*old)*(1-.45*skid)*np.clip(1+.8*np.sin(q/rng.uniform(4,17)+ph*sd)*rng.random(),.12,2)
            sg=np.sign(cur)*np.clip(cu*3,0,1); smear=np.full(len(q),.55+.45*rng.random()); fe=np.clip(np.minimum(np.arange(len(q)),len(q)-1-np.arange(len(q)))*DS/2.5,0,1); dep=dep*fe; smear=smear*fe
            ski(H,W,G,i0,i1,(dc+sd*sep/2).astype(np.float32),dc,wid.astype(np.float32),dep.astype(np.float32),sg.astype(np.float32),smear.astype(np.float32),k*2+(sd>0),DS,DD,D0)
        if rng.random()<.16: # wide polished sweep (snowplough, sideslip)
            m0=rng.integers(0,max(1,len(q)-800)); m1=min(len(q),m0+int(rng.uniform(6,30)/DS)); e=np.sin(np.linspace(0,np.pi,m1-m0))
            ski(H,W,G,i0+m0,i0+m1,dc[m0:m1].astype(np.float32),dc,(.25+.55*rng.random()*e).astype(np.float32),(.006*e).astype(np.float32),np.zeros(m1-m0,np.float32),np.ones(m1-m0,np.float32),k*5+9,DS,DD,D0)
    print('tracks',N); rough(H,W,G,DS,DD,D0)
    print('H',H.min(),H.max(),'wiped',W[:,900:1300].mean())
    f,o=rip(H,8,7,lambda x:np.round(np.clip(x,-.32,.32)*1e5).astype(np.int16)); np.save(B+'H.npy',f); np.save(B+'Ho.npy',o)
    W2=(W[:nS//2*2,:nD//2*2].reshape(nS//2,2,nD//2,2).mean((1,3))); f,o=rip(W2,7,6,lambda x:(np.clip(x,0,1)*255).astype(np.uint8)); np.save(B+'W.npy',f); np.save(B+'Wo.npy',o)
    ds=.07; O0=-60.; nS=int(n/ds); nD=int(120/ds); O=np.zeros((nS,nD),np.float32); Z=np.zeros_like(O); ss=np.arange(nS)*ds; WL=np.interp(ss,s,wl); WR=np.interp(ss,s,wr)
    for k in range(270):
        a=rng.uniform(-30,n-40); ln=rng.uniform(30,220); i0=max(0,int(a/ds)); i1=min(nS,int((a+ln)/ds)); q=ss[i0:i1]
        if len(q)<200: continue
        L=rng.uniform(18,60); ph=rng.uniform(0,6.28); left=rng.random()<.5; off=rng.uniform(1.5,46)*(1 if rng.random()<.6 else .35); sl=rng.uniform(-.35,.35)
        d=(WL[i0:i1]+off if left else -WR[i0:i1]-off)+sl*(q-q[0])+rng.uniform(.3,2.6)*np.sin(2*np.pi*q/L+ph)
        out=np.where(d>0,d-WL[i0:i1],-d-WR[i0:i1]); fe=np.clip((out-1.2)/1.,0,1)*np.clip(np.minimum(np.arange(len(q)),len(q)-1-np.arange(len(q)))*ds/3,0,1)
        for sd in (-1,1): ski(O,Z,Z,i0,i1,(d+sd*.17).astype(np.float32),d,np.full(len(q),rng.uniform(.06,.10),np.float32),(rng.uniform(.03,.10)*fe).astype(np.float32),np.full(len(q),.3,np.float32),np.zeros(len(q),np.float32),k*3+sd,ds,ds,O0)
    for k in range(5): # snowmobile
        a=rng.uniform(0,n-300); i0=int(a/ds); i1=min(nS,int((a+rng.uniform(150,400))/ds)); q=ss[i0:i1]; d=(1 if k%2 else -1)*(WL[i0:i1]+rng.uniform(4,14)+5*np.sin(q/rng.uniform(30,60)+k)); fe=np.clip(np.minimum(np.arange(len(q)),len(q)-1-np.arange(len(q)))*ds/3,0,1)
        ski(O,Z,Z,i0,i1,d.astype(np.float32),d,np.full(len(q),.24,np.float32),(.09*fe).astype(np.float32),np.full(len(q),.3,np.float32),np.zeros(len(q),np.float32),k*3+901,ds,ds,O0)
    f,o=rip(O,7,7,lambda x:np.round(np.clip(x,-.32,.32)*1e5).astype(np.int16)); np.save(B+'O.npy',f); np.save(B+'Oo.npy',o)
    i=int((s0+200)/DS); import cv2; cv2.imwrite(B+'strip.png',np.clip(128+H[i:i+1000,300:1900]*4000,0,255))
