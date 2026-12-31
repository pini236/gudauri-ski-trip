# Spectral clear-sky model (Rayleigh, aerosol, ozone, multiple scattering, spherical Earth) -> linear sRGB tables for the shader
import numpy as np,time,json,sys
t0=time.time(); RG=6360e3; RT=6460e3
wl=np.linspace(400,700,16) # nm
def cmf(l):
    g=lambda m,s1,s2: np.exp(-.5*((l-m)*np.where(l<m,s1,s2))**2)
    X=.362*g(442.0,.0624,.0374)+1.056*g(599.8,.0264,.0323)-.065*g(501.1,.0490,.0382); Y=.821*g(568.8,.0213,.0247)+.286*g(530.9,.0613,.0322); Z=1.217*g(437.0,.0845,.0278)+.681*g(459.0,.0385,.0725); return np.stack([X,Y,Z])
M=np.array([[3.2406,-1.5372,-.4986],[-.9689,1.8758,.0415],[.0557,-.2040,1.0570]])
# solar spectrum (W/m2/nm, top of atmosphere, coarse) 
sl=np.array([400,420,440,460,480,500,520,540,560,580,600,620,640,660,680,700]); ss=np.array([1.60,1.70,1.83,2.03,2.05,1.93,1.86,1.88,1.83,1.84,1.77,1.70,1.64,1.56,1.50,1.43]); SUN=np.interp(wl,sl,ss)
RGB=(M@cmf(wl))*SUN[None]  # 3 x W : maps relative spectral factor -> rgb
RGB/= (RGB.sum(1).mean()); wb=RGB.sum(1); print('sun white rgb',wb)
RGB=RGB/wb[:,None]          # white balance: the unattenuated sun is white (daylight balanced camera)
bR=1.24062e-6*(wl/1000)**-4.0*1e0*1.05  # Rayleigh at sea level (1/m)  ~ 1.24e-6*l^-4 (l in um)
VIS=float(sys.argv[1]) if len(sys.argv)>1 else 1.0
bMs=2.2e-6*(wl/550)**-1.1*VIS; bMe=bMs/.92; HR,HM=8000.,1300.
oz=np.array([.0,.0,.12,.35,.75,1.3,1.9,2.9,3.85,4.6,5.1,4.4,3.0,2.1,1.35,.85])*1e-21*1e-4 # m2 per molecule (Chappuis)
bO=oz*2.687e20*330*1e0/ (1.0*15000)  # 330 DU spread by a tent of 15 km half width -> peak density equivalent
def dens(h): return np.exp(-h/HR),np.exp(-h/HM)*1.0,np.maximum(0,1-np.abs(h-25000)/15000)
def ext(h): r,m,o=dens(h); return r[...,None]*bR+m[...,None]*bMe+o[...,None]*bO
def hit(r,mu,R): d=r*r*(mu*mu-1)+R*R; return d
# transmittance table  (altitude, cos zenith)
NH,NM=64,256
hs=(np.linspace(0,1,NH)**2)*(RT-RG); mus=np.sign(np.linspace(-1,1,NM))*np.abs(np.linspace(-1,1,NM))**2.0*1.0
def trans(h,mu,n=200):
    r=RG+h; L=-r*mu+np.sqrt(np.maximum(hit(r,mu,RT),0)); s=(np.arange(n)+.5)/n; dt=L[...,None]/n; t=s*L[...,None]; rr=np.sqrt(r[...,None]**2+t*t+2*r[...,None]*t*mu[...,None]); tau=0
    a=rr-RG; e=ext(np.maximum(a,0)); tau=(e*dt[...,None]).sum(-2); T=np.exp(-tau); g=(mu<0)&(hit(r,mu,RG)>0); T[g]=0; return T
Hh,Mm=np.meshgrid(hs,mus,indexing='ij'); TT=trans(Hh,Mm)
def Tlook(h,mu):
    u=np.clip(np.sqrt(np.clip(h,0,RT-RG)/(RT-RG)),0,1)*(NH-1); v=(np.sign(mu)*np.sqrt(np.abs(mu))+1)/2*(NM-1); i=np.minimum(u.astype(int),NH-2); j=np.minimum(v.astype(int),NM-2); f=(u-i)[...,None]; g=(v-j)[...,None]
    return (TT[i,j]*(1-f)+TT[i+1,j]*f)*(1-g)+(TT[i,j+1]*(1-f)+TT[i+1,j+1]*f)*g
pR=lambda c: 3/(16*np.pi)*(1+c*c)
def pM(c,g=.78): return 3/(8*np.pi)*(1-g*g)*(1+c*c)/((2+g*g)*(1+g*g-2*g*c)**1.5)
ALB=.45
# multiple scattering (Hillaire 2020): table over altitude and sun cosine
def march(h,mu,cs_fn,n,Lmax=None):
    pass
def ms_table():
    A=np.linspace(0,1,20)**1.5*(RT-RG)*.6; C=np.linspace(-.35,1,40); nd=64; k=np.arange(nd)+.5; ph=np.arccos(1-2*k/nd); th=np.pi*(1+5**.5)*k; D=np.stack([np.cos(th)*np.sin(ph),np.sin(th)*np.sin(ph),np.cos(ph)],-1)
    PSI=np.zeros((20,40,len(wl)))
    for a,h in enumerate(A):
        r=RG+h; mu=D[:,2]; g=(mu<0)&(hit(r,mu,RG)>0); Lg=-r*mu-np.sqrt(np.maximum(hit(r,mu,RG),0)); La=-r*mu+np.sqrt(np.maximum(hit(r,mu,RT),0)); L=np.where(g,Lg,La); n=24; s=((np.arange(n)+.5)/n)**1.0; t=s*L[:,None]; dt=L[:,None]/n
        P=D[:,None,:]*t[...,None]; P[...,2]+=r; rr=np.linalg.norm(P,axis=-1); al=np.maximum(rr-RG,0); e=ext(al); tau=np.cumsum(e*dt[...,None],1)-.5*e*dt[...,None]; T=np.exp(-tau); dR,dM,_=dens(al); sc=dR[...,None]*bR+dM[...,None]*bMs
        f=(T*sc*dt[...,None]).sum(1).mean(0)
        for c,cs in enumerate(C):
            S=np.array([np.sqrt(1-cs*cs),0,cs]); ms=(P@S)/rr; Ts=Tlook(al,ms); L2=(T*sc*Ts*dt[...,None]).sum(1)/(4*np.pi)
            if g.any():
                Pg=D*Lg[:,None]; Pg=Pg+np.array([0,0,r]); ng=Pg/np.linalg.norm(Pg,axis=-1,keepdims=True); mg=ng@S; Tv=np.exp(-(e*dt[...,None]).sum(1)); L2+=g[:,None]*Tv*np.maximum(mg,0)[:,None]*Tlook(np.zeros(nd),mg)*ALB/np.pi
            PSI[a,c]=L2.mean(0)/(1-f)
    return A,C,PSI
A_,C_,PSI=ms_table(); print('ms',time.time()-t0)
def Pl(h,c):
    u=np.clip((np.clip(h,0,None)/((RT-RG)*.6))**(1/1.5),0,1)*19; v=np.clip((c+.35)/1.35,0,1)*39; i=np.minimum(u.astype(int),18); j=np.minimum(v.astype(int),38); f=(u-i)[...,None]; g=(v-j)[...,None]
    return (PSI[i,j]*(1-f)+PSI[i+1,j]*f)*(1-g)+(PSI[i,j+1]*(1-f)+PSI[i+1,j+1]*f)*g
def sky(h,D,S,Lmax=None,n=56,mie=True): # D (...,3) view dirs (z up), S sun dir -> spectral radiance (sun irradiance = 1)
    r=RG+h; mu=D[...,2]; g=(mu<0)&(hit(r,mu,RG)>0); Lg=-r*mu-np.sqrt(np.maximum(hit(r,mu,RG),0)); La=-r*mu+np.sqrt(np.maximum(hit(r,mu,RT),0)); L=np.where(g,Lg,La)
    if Lmax is not None: L=np.minimum(L,Lmax)
    e0=np.linspace(0,1,n+1)**2.2; t=((e0[1:]+e0[:-1])/2)*L[...,None]; dt=(e0[1:]-e0[:-1])*L[...,None]; P=D[...,None,:]*t[...,None]; P[...,2]+=r; rr=np.linalg.norm(P,axis=-1); al=np.maximum(rr-RG,0); e=ext(al); od=e*dt[...,None]; tau=np.cumsum(od,-2)-.5*od; T=np.exp(-tau)
    dR,dM,_=dens(al); ms=(P@S)/rr; Ts=Tlook(al,ms); c=D@S; a=dR[...,None]*bR; b=dM[...,None]*bMs
    J=Ts*(a*pR(c)[...,None,None]+b*pM(c)[...,None,None])+Pl(al,ms)*(a+b); return (T*J*dt[...,None]).sum(-2),np.exp(-od.sum(-2))
if __name__=='__main__':
    OBS=3300.; EL=np.array([-14,-12,-10,-8.5,-7,-6,-5,-4,-3.2,-2.4,-1.7,-1,-.4,.2,.8,1.5,2.3,3.2,4.3,5.6,7.2,9.2,11.5,14.5,18,22,26],float)
    NA,NE=48,64; az=(np.linspace(0,1,NA)**1.6)*np.pi; ev=np.linspace(-1,1,NE); elv=np.where(ev<0,-(np.abs(ev)**2)*14,(ev**2)*90)*np.pi/180
    E,A=np.meshgrid(elv,az,indexing='ij'); D=np.stack([np.cos(E)*np.cos(A),np.cos(E)*np.sin(A),np.sin(E)],-1)
    SK=np.zeros((len(EL),NE,NA,3),np.float32); IR=[];TR=[]
    k=np.arange(400)+.5; ph=np.arccos(1-k/400); th=np.pi*(1+5**.5)*k; H=np.stack([np.cos(th)*np.sin(ph),np.sin(th)*np.sin(ph),np.cos(ph)],-1)
    alts=np.array([1000,1500,2000,2500,3000,3500,4000,5000.])
    for i,el in enumerate(EL):
        S=np.array([np.cos(np.radians(el)),0,np.sin(np.radians(el))]); L,_=sky(OBS,D,S); SK[i]=(L@RGB.T)
        Lh,_=sky(2600.,H,S,n=40); Lh=Lh@RGB.T; w=2*np.pi/400; e0=(Lh*H[:,2:3]).sum(0)*w; ex=(Lh*H[:,0:1]).sum(0)*w; em=Lh.sum(0)*w
        IR.append(np.concatenate([e0,ex,em])); TR.append((Tlook(alts,np.full(8,np.sin(np.radians(el)))-0*alts)@RGB.T))
    # the sun seen from height h can be below the horizontal: table by altitude is taken with the local dip included by Tlook
    np.savez('out/sky.npz',SK=np.maximum(SK,0),EL=EL,az=az,elv=elv,IR=np.array(IR),TR=np.array(TR),alts=alts)
    IR=np.array(IR); TR=np.array(TR)
    for i in range(0,len(EL),2): print(EL[i],'E_sky',IR[i,:3].round(4),'T_sun@3000',TR[i,4].round(3),'ratio sun/sky horiz',round(float(TR[i,4,1]*max(np.sin(np.radians(EL[i])),0)/IR[i,1]),2))
    # picture: panorama strips
    from PIL import Image
    rows=[]
    for i in (26,21,17,14,12,10,8,6,4): 
        im=np.concatenate([SK[i][::-1,::-1],SK[i][::-1]],1)[:50]; ex=.22/np.median(im[...,1]); x=im*ex; x=x*(1+x/9)/(1+x); rows.append(np.clip(x,0,1)**(1/2.2))
    Image.fromarray((np.concatenate(rows,0)*255).astype(np.uint8)).resize((960,50*9*4),3).save('out/sky.jpg',quality=90); print(time.time()-t0)
