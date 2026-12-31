# Horizon angle of every texel toward one azimuth: sheared line sweep with a running convex hull, Earth curvature, minimum occluder distance
import numpy as np,numba as nb
RE=np.float64(6371000*1.13)  # with refraction
@nb.njit(fastmath=True)
def _line(z,zo,step,dmin,hx,hz,out,n):  # z along the line toward the sun is AHEAD: process from the sun side backwards
    top=0; ph=0
    for i in range(n):              # i=0 is the texel closest to the sun
        zi=z[i]
        xi=i*step; zt=zi-xi*xi/(2*RE)
        if zi<-1e8: out[i]=-9.; continue
        # hull query: best slope among hull points with distance >= dmin
        k=top-1
        while k>=0 and (xi-hx[k])<dmin: k-=1
        best=-9.
        while k>=0:
            s=(hz[k]-zt)/(xi-hx[k])
            if s>best: best=s; k-=1
            else: break
        out[i]=best+xi/RE if best>-8 else -9.
        # insert the point, keep upper hull
        if zo[i]<-1e8: continue
        zt=zo[i]-xi*xi/(2*RE)
        while top>=2 and (hz[top-1]-hz[top-2])*(xi-hx[top-1])<=(zt-hz[top-1])*(hx[top-1]-hx[top-2]): top-=1
        hx[top]=xi; hz[top]=zt; top+=1
@nb.njit(parallel=True,fastmath=True)
def _sweep(h,ho,ux,uy,r,dmin,out): # (ux,uy) unit vector toward the sun in array coords (col,row)
    N,M=h.shape
    if abs(ux)>=abs(uy):
        s=uy/ux; st=r*np.sqrt(1+s*s); sg=1 if ux>0 else -1
        # line k: col=c, row=k+s*(c-c0)
        lo=int(np.floor(min(0.,-s*(M-1))))-1; hi=int(np.ceil(max(float(N),N-s*(M-1))))+1; L=hi-lo+1
        H=np.empty((L,M),np.float32)
        for a in nb.prange(L):
            k=lo+a; z=np.empty(M,np.float64); zo=np.empty(M,np.float64); hx=np.empty(M,np.float64); hz=np.empty(M,np.float64); o=np.empty(M,np.float64)
            for i in range(M):
                c=M-1-i if sg>0 else i; y=k+s*c; j=int(np.floor(y)); f=y-j
                if j<-1 or j>N-1: z[i]=-1e9; zo[i]=-1e9
                else: j0=max(j,0); j1=min(j+1,N-1); z[i]=h[j0,c]*(1-f)+h[j1,c]*f; zo[i]=ho[j0,c]*(1-f)+ho[j1,c]*f
            _line(z,zo,st,dmin,hx,hz,o,M)
            for i in range(M): H[a,M-1-i if sg>0 else i]=o[i]
        for j in nb.prange(N):
            for c in range(M):
                y=j-s*c-lo; a=int(y); f=y-a; p=H[a,c]; q=H[min(a+1,L-1),c]; out[j,c]=p if q<-8 else (q if p<-8 else p*(1-f)+q*f)
    else:
        s=ux/uy; st=r*np.sqrt(1+s*s); sg=1 if uy>0 else -1
        lo=int(np.floor(min(0.,-s*(N-1))))-1; hi=int(np.ceil(max(float(M),M-s*(N-1))))+1; L=hi-lo+1
        H=np.empty((L,N),np.float32)
        for a in nb.prange(L):
            k=lo+a; z=np.empty(N,np.float64); zo=np.empty(N,np.float64); hx=np.empty(N,np.float64); hz=np.empty(N,np.float64); o=np.empty(N,np.float64)
            for i in range(N):
                c=N-1-i if sg>0 else i; y=k+s*c; j=int(np.floor(y)); f=y-j
                if j<-1 or j>M-1: z[i]=-1e9; zo[i]=-1e9
                else: j0=max(j,0); j1=min(j+1,M-1); z[i]=h[c,j0]*(1-f)+h[c,j1]*f; zo[i]=ho[c,j0]*(1-f)+ho[c,j1]*f
            _line(z,zo,st,dmin,hx,hz,o,N)
            for i in range(N): H[a,N-1-i if sg>0 else i]=o[i]
        for j in nb.prange(N):
            for c in range(M):
                y=c-s*j-lo; a=int(y); f=y-a; p=H[a,j]; q=H[min(a+1,L-1),j]; out[j,c]=p if q<-8 else (q if p<-8 else p*(1-f)+q*f)
def horizon(h,az,r,dmin=0.,ho=None): # az: degrees clockwise from north; returns tan of the horizon angle (-9 = nothing beyond dmin)
    a=np.radians(az); o=np.empty(h.shape,np.float32); _sweep(h,h if ho is None else ho,float(np.sin(a)),float(-np.cos(a)),float(r),float(dmin),o); return o
def sunpos(mins,day=12,month=1,year=2027,lat=42.51,lon=44.495,tz=4): # local minutes -> azimuth, elevation (deg, with refraction)
    import datetime as dt
    jd=dt.date(year,month,day).toordinal()+1721424.5+(np.asarray(mins,float)/60-tz)/24; T=(jd-2451545)/36525
    L=(280.46646+T*(36000.76983+.0003032*T))%360; M=np.radians(357.52911+T*(35999.05029-.0001537*T)); e=.016708634-T*.000042037
    C=np.sin(M)*(1.914602-T*.004817)+np.sin(2*M)*.019993+np.sin(3*M)*.000289; lam=np.radians(L+C-.00569-.00478*np.sin(np.radians(125.04-1934.136*T)))
    ep=np.radians(23+(26+(21.448-T*46.815)/60)/60+.00256*np.cos(np.radians(125.04-1934.136*T))); dec=np.arcsin(np.sin(ep)*np.sin(lam))
    y=np.tan(ep/2)**2; L0=np.radians(L); eq=4*np.degrees(y*np.sin(2*L0)-2*e*np.sin(M)+4*e*y*np.sin(M)*np.cos(2*L0)-.5*y*y*np.sin(4*L0)-1.25*e*e*np.sin(2*M))
    ts=(np.asarray(mins,float)+eq+4*lon-60*tz)%1440; ha=np.radians(ts/4-180); la=np.radians(lat)
    z=np.arccos(np.clip(np.sin(la)*np.sin(dec)+np.cos(la)*np.cos(dec)*np.cos(ha),-1,1)); el=90-np.degrees(z)
    az=(np.degrees(np.arctan2(np.sin(ha),np.cos(ha)*np.sin(la)-np.tan(dec)*np.cos(la)))+180)%360
    ref=np.where(el>-1.2,1.02/np.tan(np.radians(np.maximum(el,-1.2)+10.3/(np.maximum(el,-1.2)+5.11)))/60*.72,0); return az,el+ref
if __name__=='__main__':
    import time
    m=np.arange(480,1110,30); a,e=sunpos(m); print([(f'{int(x)//60}:{int(x)%60:02d}',round(float(p),1),round(float(q),1)) for x,p,q in zip(m,a,e)])
    h=np.load('out/core_h.npy'); horizon(h[:64,:64],130,3.)
    for az in (120,165,235):
        t=time.time(); o=horizon(h,az,3.); print(az,time.time()-t,np.degrees(np.arctan(np.percentile(o,[5,50,95]))))
