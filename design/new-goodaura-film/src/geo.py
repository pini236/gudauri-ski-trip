# Real ground: Copernicus GLO-30 height + Sentinel-2 (7.1.2026) -> 10 m height with satellite detail, and snow/rock albedo
import numpy as np,cv2,math
from scipy import ndimage as ni
from paths import G
def sun(lat,lon,doy,utc):
    dec=math.radians(-23.44*math.cos(2*math.pi*(doy+10)/365.25)); B=2*math.pi*(doy-81)/364
    eot=9.87*math.sin(2*B)-7.53*math.cos(B)-1.5*math.sin(B)
    ha=math.radians((utc+lon/15+eot/60-12)*15); la=math.radians(lat)
    el=math.asin(math.sin(la)*math.sin(dec)+math.cos(la)*math.cos(dec)*math.cos(ha))
    az=math.atan2(-math.sin(ha)*math.cos(dec),(math.sin(dec)-math.sin(el)*math.sin(la))/math.cos(el)/1.0) 
    az=math.atan2(-math.cos(dec)*math.sin(ha),math.cos(la)*math.sin(dec)-math.sin(la)*math.cos(dec)*math.cos(ha))
    return math.degrees(az)%360,math.degrees(el)
if __name__=='__main__':
    az,el=sun(42.48,44.5,7,8.0); print('acq sun',az,el,'| film sun 10 Jan 11:05 local',sun(42.48,44.5,10,7.08))
    d=np.load(G+'dem20.npy'); s=np.load(G+'s2a.npy')
    n=3200; yy,xx=np.mgrid[0:n,0:n]; h=ni.map_coordinates(ni.gaussian_filter(d,.6),[(yy+.5)/2-.5,(xx+.5)/2-.5],order=3,mode='nearest').astype(np.float32)
    A,E=math.radians(az),math.radians(el); sx,sy=math.sin(A),math.cos(A)
    def shade(h):
        gx=np.gradient(h,10,axis=1); gy=-np.gradient(h,10,axis=0)
        return np.clip((math.sin(E)-math.cos(E)*(gx*sx+gy*sy))/np.sqrt(1+gx*gx+gy*gy),0,1)
    # cast shadow at acquisition, marching towards the sun
    sh=np.zeros((n,n),bool)
    for k in range(1,170):
        t=k*10*(1+k/60); u=ni.shift(h,[sy*t/10,-sx*t/10],order=0,mode='nearest') if 0 else None
        ix=np.clip((xx+sx*t/10).astype(np.int32),0,n-1); iy=np.clip((yy-sy*t/10).astype(np.int32),0,n-1)
        sh|=h[iy,ix]>h+t*math.tan(E)+3
    lit=ni.gaussian_filter((~sh).astype(np.float32),.8)
    R,Gr,B=[s[...,i]/10000 for i in range(3)]; I=(R+Gr+B)/3
    # calibrate: I = alb*(a + b*ndl*lit) on clean snow
    nd=shade(h)*lit; m=(I>.35)
    X=np.stack([np.ones(m.sum()),nd[m]],1); c,_,_,_=np.linalg.lstsq(X,I[m],rcond=None); print('fit',c)
    amb=.17; k=np.percentile((I/(amb+nd*1.0))[(nd>.3)&(I>.4)],60); pred=k*(amb+nd); r=I/pred
    alb=np.clip(r,0,1.25)
    # brown rock/forest: low and not blue; shaded snow is blue
    blue=B/np.maximum(R,1e-3)
    snow=np.clip((I/(k*np.maximum(amb*.75,(amb+nd)*.55))-.45)/.5,0,1); snow=np.maximum(snow,np.clip((blue-1.18)/.25,0,1)*np.clip((I-.06)/.08,0,1))
    snow=snow.astype(np.float32); print('snow mean',snow.mean())
    res=np.clip(r-1,-.6,.6)*(snow>.6)*lit; res=res-ni.gaussian_filter(res,7); 
    D=-res*(amb+nd)/math.cos(E)*1.45
    ky=np.fft.fftfreq(n,10)[:,None]*2*np.pi; kx=np.fft.rfftfreq(n,10)[None]*2*np.pi
    kt=kx*sx-ky*sy; K2=kx**2+ky**2; F=np.fft.rfft2(D); hp=1-np.exp(-K2/(2*np.pi/160)**2); eps=(2*np.pi/140)**2*.25
    dz=np.fft.irfft2(F*(-1j*kt)/(kt**2+eps)*hp,s=(n,n)).astype(np.float32); print('detail std',dz.std(),np.percentile(abs(dz),99))
    dz=np.clip(dz,-9,9)
    h2=h+dz
    g0=ni.gaussian_filter(h,1.5); gx=np.gradient(g0,10,axis=1); gy=np.gradient(g0,10,axis=0); sl=np.hypot(gx,gy); w=np.random.default_rng(8).standard_normal((n,n)).astype(np.float32); lic=np.zeros((n,n),np.float32)
    for src,am in((ni.gaussian_filter(w,.55),1.),(ni.gaussian_filter(w[::-1],1.5)*2.4,1.3)):
        ac=src.copy(); 
        for sg in(-1,1):
            px,py=xx.astype(np.float32),yy.astype(np.float32)
            for k in range(14):
                ix=np.clip(px+.5,0,n-1).astype(np.int32); iy=np.clip(py+.5,0,n-1).astype(np.int32); q=sl[iy,ix]+1e-3; px=px+sg*gx[iy,ix]/q; py=py+sg*gy[iy,ix]/q; ac+=src[np.clip(py+.5,0,n-1).astype(np.int32),np.clip(px+.5,0,n-1).astype(np.int32)]*(1-k/15)
        lic+=am*ac/ac.std()
    q=ni.gaussian_filter(np.random.default_rng(12).standard_normal((n,n)).astype(np.float32),14); nzz=q/q.std()
    lic/=lic.std(); near=np.hypot((xx+.5)*10-16000-250,16000-(yy+.5)*10+3500); lic=-np.abs(lic)*1.3+1; am=np.clip((sl-.38)/.35,0,1)*np.clip((near-1500)/800,0,1); h2=h2+(1.6+2.6*np.clip(.5+.45*nzz,0,1.2))*lic*am
    c1,c2=np.corrcoef(I[m],nd[m])[0,1],np.corrcoef(I[m],(shade(h2)*lit)[m])[0,1]; print('corr with satellite before/after',c1,c2)
    np.save(G+'h10.npy',h2); np.save(G+'dz10.npy',dz)
    rg=np.random.default_rng(4); nz=sum(a*(lambda q:q/q.std())(ni.gaussian_filter(rg.standard_normal((n,n)).astype(np.float32),sg)) for a,sg in((.6,.7),(.5,1.6),(.35,4))); gx=np.gradient(h2,10,axis=1); gy=np.gradient(h2,10,axis=0); sl=np.hypot(gx,gy); lap=ni.gaussian_filter(h2,3)-h2
    e=snow-.34*np.clip((sl-.55)/.35,0,1.3)*(.45+.35*np.clip(nz,-1,2)+.45*np.clip(lic,-1,1))-.05*np.clip(-lap,0,3)*(sl>.5); snow=np.clip((e-.42)/.30,0,1).astype(np.float32); snow=snow*snow*(3-2*snow); print('snow after',snow.mean())
    rock=np.stack([R,Gr,B],-1)/np.maximum(pred,.05)[...,None]; rock=np.clip(rock*.55,.03,.3)
    rock=ni.gaussian_filter(rock,(1,1,0)); sn=np.array([.90,.915,.93])*np.clip(1+.55*np.clip(res,-.35,.12),.7,1)[...,None]; a=rock*(1-snow[...,None])+sn*snow[...,None]
    np.save(G+'alb10.npy',a.astype(np.float32)); np.save(G+'snow10.npy',snow)
    cv2.imwrite(G+'chk.png',np.hstack([(np.clip(I[1500:2300,900:1900]*1,0,1)*255),(np.clip(shade(h2)*lit*1.1+.17,0,1)*a.mean(-1)*255)[1500:2300,900:1900]]).astype(np.uint8))
