"""Sky: deep winter blue, bright horizon, streaks of cirrus, a few small cumulus over the north west ridge. Linear RGB, equirect."""
from world import *
SUN_AZ,SUN_EL=math.radians(143),math.radians(23)
def sundir():return np.array([math.sin(SUN_AZ)*math.cos(SUN_EL),math.cos(SUN_AZ)*math.cos(SUN_EL),math.sin(SUN_EL)])
def make(w=4096,view=False):
    h=w//2;az=(np.arange(w)+.5)/w*2*np.pi;el=(np.arange(h)+.5)/h*np.pi-np.pi/2
    A,E=np.meshgrid(az,el);D=np.stack([np.sin(A)*np.cos(E),np.cos(A)*np.cos(E),np.sin(E)],-1)
    e=np.maximum(D[...,2],0);cs=D@sundir()
    t=np.clip(e/.9,0,1)[...,None]**.55
    zen=np.array([.050,.130,.36]);hor=np.array([.40,.55,.78])
    if view:zen,hor=np.array([.050,.150,.42]),np.array([.36,.52,.74])
    c=hor*(1-t)+zen*t
    c=c*(1+.9*np.clip(cs,0,1)[...,None]**3)+np.array([1,.97,.9])*(.55*np.clip(cs,0,1)**24+3*np.clip(cs,0,1)**400)[...,None]
    # cirrus on a plane 7 km up, stretched west-south-west
    k=1/np.maximum(D[...,2],.03);px,py=D[...,0]*k,D[...,1]*k
    an=math.radians(75);u=px*math.sin(an)+py*math.cos(an);v=px*math.cos(an)-py*math.sin(an)
    q=fbm(u*.22+.6*fbm(u*.5,v*.5,5,3),v*1.1+.8*fbm(u*.35,v*.35,9,3),21,6)
    r=fbm(u*.9,v*4.5,77,5)
    big=ss(-.55,.45,fbm(u*.13,v*.16,3,3)+.25*cs)
    cl=np.clip(ss(-.35,.85,q+.42*r)*big,0,1)*ss(.015,.12,D[...,2])
    veil=.16*ss(.0,.25,D[...,2])*(1-ss(.25,.8,D[...,2]))*(.5+.5*np.clip(cs,0,1))
    cl=np.clip(cl*.62+veil,0,.9)[...,None]
    c=c*(1-cl)+np.array([.80,.86,.95])*(1+.8*np.clip(cs,0,1)[...,None]**4)*cl
    # small cumulus: azimuth, elevation, width, height (degrees)
    for a0,e0,ww,hh,sd_ in ((290,12.5,4.2,1.3,1),(258,14,2.8,.9,3),(318,9.5,9,1.7,4),(340,12,7,1.9,5)):
        da=(np.degrees(A)-a0+180)%360-180;de=np.degrees(E)-e0
        m=(abs(da)<ww*2.2)&(abs(de)<hh*3)
        if not m.any():continue
        n=fbm(da[m]/ww*2.4+sd_*9,de[m]/hh*1.1,30+sd_,6,g=.6)
        rr=np.hypot(da[m]/ww,np.where(de[m]<0,de[m]*1.7,de[m])/hh)
        o=ss(.0,1.25,1-rr+1.15*n)*.8
        lit=np.clip(.98+.18*de[m]/hh+.2*n,.75,1.25)[:,None]*np.array([.97,1.0,1.06])
        c[m]=c[m]*(1-o[:,None])+lit*o[:,None]
    g=D[...,2]<0;c[g]=np.array([.62,.68,.78])
    return c.astype(np.float32)
if __name__=='__main__':
    np.save(S+'w/sky.npy',make(2048));c=make(4096,True);np.save(S+'w/skyv.npy',c)
    import cv2;v=np.clip(c*1.0,0,None);v=(v/(1+v*.35))**(1/2.2);cv2.imwrite(S+'w/sky.png',(np.clip(v[::-1],0,1)*255)[...,::-1])
