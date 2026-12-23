# The skier's ride, baked: where the eye is and where it looks, for each frame (and half frames)
import numpy as np,snow,sys
from scipy import ndimage as ni
FPS=30; SEC=48.; SUB=4
def bake():
    w=snow.load(); s0=float(w.r['s0']); n=int(SEC*FPS*SUB)+8*SUB; t=(np.arange(n)-4*SUB)/(FPS*SUB); dt=t[1]-t[0]
    v=np.interp(t,[-1,0,5,12,20,28,36,44,50],[11.2,11.5,12.8,14.2,15.4,16.2,16.0,15.6,15.4]); v=ni.gaussian_filter1d(v,.8/dt,mode='nearest')
    s=s0+4+np.cumsum(v)*dt; s-=np.interp(0,t,s)-(s0+4)
    # linked turns: wavelength in metres, slowly varying
    ph=np.cumsum(v*dt/np.interp(t,[0,10,20,30,40,50],[80,72,78,74,70,72]))*2*np.pi
    A=np.interp(t,[-1,0,4,10,17,22,30,38,44,50],[.7,.8,1.6,1.9,1.7,2.0,2.2,1.9,2.0,1.8]); mid=ni.gaussian_filter1d((np.interp(s,np.arange(len(w.C)),w.C[:,6]-w.C[:,7]))/2,2.2/dt)
    d=mid+A*np.sin(ph+.4)+.35*np.sin(ph*.37+1); d=ni.gaussian_filter1d(d,.12/dt)
    x,y,_,_=snow.at(w,s,d); x=ni.gaussian_filter1d(x,.10/dt,mode='nearest'); y=ni.gaussian_filter1d(y,.10/dt,mode='nearest')
    vx,vy=np.gradient(x,dt),np.gradient(y,dt); sp=np.hypot(vx,vy); yaw=np.unwrap(np.arctan2(vx,vy))
    lat=sp*np.gradient(yaw,dt)                       # + = turning right
    zg=snow.z_at(w,x,y,.45); zs=ni.gaussian_filter1d(zg,.13/dt)
    rng=np.random.default_rng(3); nz=lambda f,seed:(lambda q:q/q.std())(ni.gaussian_filter1d(np.random.default_rng(seed).standard_normal(n),1/(f*2*np.pi*dt)))
    lean=np.arctan(ni.gaussian_filter1d(lat,.15/dt)/9.81)
    z=zs+1.74*np.cos(lean*.85)-.03*np.abs(np.sin(ph+.4))+.012*nz(1.6,1)+.004*nz(6,2)
    ex,ey=x+np.sin(np.pi/2+yaw)*np.sin(lean)*1.05,y+np.cos(np.pi/2+yaw)*np.sin(lean)*1.05   # body leans into the turn
    look=np.interp(t+1.35,t,x),np.interp(t+1.35,t,y); lk=np.unwrap(np.arctan2(look[0]-x,look[1]-y))
    ax=np.interp(np.clip(s+45,0,len(w.C)-1),np.arange(len(w.C)),w.C[:,0]),np.interp(np.clip(s+45,0,len(w.C)-1),np.arange(len(w.C)),w.C[:,1]); al=np.unwrap(np.arctan2(ax[0]-x,ax[1]-y))
    yw=ni.gaussian_filter1d(.45*lk+.55*al,.45/dt,mode='nearest')+np.radians(.35)*nz(.5,4)+np.radians(.07)*nz(5,5)
    yw+=np.radians(np.interp(t,[0,17,21,24.5,28,50],[0,0,4,4,0,0]))      # a glance up at the chairs
    slope=ni.gaussian_filter1d(np.gradient(zs,dt)/sp,.5/dt); pit=np.arctan(slope)*.75-np.radians(np.interp(t,[-1,0,17,21,25,29,50],[9.5,9.5,8.5,5.5,5.5,8.5,8.5]))+np.radians(.30)*nz(.7,6)+np.radians(.10)*nz(6,7)
    rol=lean*.24+np.radians(.30)*nz(.8,8)+np.radians(.08)*nz(7,9)
    np.savez(snow.B+'ride.npz',t=t,s=s,d=d,x=x,y=y,ex=ex,ey=ey,ez=z,zg=zs,yaw=yw,pitch=pit,roll=rol,v=sp,lat=lat,lean=lean,ph=ph)
    i=slice(4*SUB,-4*SUB,FPS*SUB*4); print('s',(s[i]-s0).round()); print('v km/h',(sp[i]*3.6).round()); print('lean',np.degrees(np.abs(lean)).max(),'roll',np.degrees(np.abs(rol)).max(),'heading',np.degrees(yw[i]).round()%360)
    print('eye over snow min',(z-zg).min(),'yaw rate max',np.degrees(np.abs(np.gradient(yw,dt))).max())
if __name__=='__main__': bake()
