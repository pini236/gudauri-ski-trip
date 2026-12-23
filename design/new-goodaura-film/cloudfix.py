"""Softer small clouds than sky.py draws: the ratio between the two skies, applied by grade.py."""
import os,numpy as np,cv2
from geo_paths import S
t=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'sky.py')).read().split("if __name__")[0]
i=t.index("    # small cumulus");j=t.index("    g=D[...,2]<0")
new='''
    for a0,e0,ww,hh,sd_ in ((290,12.5,4.6,1.5,1),(258,14,3.2,1.1,3),(318,9.5,9,1.8,4),(340,12,7,1.9,5)):
        da=(np.degrees(A)-a0+180)%360-180;de=np.degrees(E)-e0
        m=(abs(da)<ww*2.6)&(abs(de)<hh*4)
        x,y=da[m]/ww,de[m]/hh;wx=x+.35*fbm(x*1.5+sd_*7,y*.9,60+sd_,4);wy=y+.5*fbm(x*1.7,y*1.1+sd_*5,70+sd_,4)
        n=fbm(wx*1.9+sd_*9,wy*.9,30+sd_,7,g=.55);rr=np.hypot(wx,np.where(wy<0,wy*1.5,wy*.85))
        o=ss(-.05,1.35,1.05-rr+.75*n)**1.4*.72
        O=np.zeros(A.shape,np.float32);O[m]=o;yy,xx=np.where(m);b=np.s_[yy.min():yy.max()+1,xx.min():xx.max()+1];O[b]=.6*cv2.GaussianBlur(O[b],(0,0),1.6)+.4*cv2.GaussianBlur(O[b],(0,0),7);o=O[m]
        lit=np.clip(.93+.13*wy+.10*n,.72,1.12)[:,None]*np.array([.97,1.0,1.06])
        c[m]=c[m]*(1-o[:,None])+lit*o[:,None]
'''
ns={'__name__':'x'};exec("import cv2\n"+t[:i]+new+t[j:],ns);c=ns['make'](4096,True);old=np.load(S+'w/skyv.npy')
r=(c/np.maximum(old,1e-4)).astype(np.float32);np.save(S+'w/skyfix.npy',r);print(r.shape,r.min(),r.max(),(abs(r-1)>.01).mean())
