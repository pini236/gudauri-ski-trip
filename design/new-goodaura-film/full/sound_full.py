"""One continuous helmet microphone for the whole run, driven by the speed, the turns and the places of full.py."""
import os,sys;sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
import sys
from full import CS,TS,SW,N,FPS,hero_s,hero_d,cd,SA
import numpy as np
from scipy.signal import butter,sosfilt,sosfiltfilt
from scipy.io import wavfile
R=48000;r=np.random.default_rng(5);n=N*R//FPS;t=np.arange(n)/R;tc=np.arange(0,n/R+.1,.05);cs=np.array([CS(x) for x in tc]);S=np.interp(t,tc,cs);V=np.interp(t,tc,np.gradient(cs,tc))/11.5
bp=lambda x,a,b,o=2:sosfilt(butter(o,[a/(R/2),b/(R/2)],'band',output='sos'),x)
def slow(f):
    m=int(n/R*50)+8;x=sosfiltfilt(butter(1,min(f/25,.9),output='sos'),r.normal(size=m));x/=x.std()+1e-9;return np.interp(t*50,np.arange(m),x)
K=lambda *p:np.interp(S,*np.array(p,float).T)
sw=np.interp(S,[-90,590,660,1040,1230,1340,1390,1465],[0,0,.9,1,.7,.6,.1,0]);turn=np.sin(2*np.pi*t/4.6)**2*sw
ribs=K((-90,.2),(60,.4),(600,.35),(720,.1),(1465,0));rough=K((-90,1.),(100,1.2),(600,1.1),(720,.9),(1465,.85));brake=np.interp(S,[1428,1445,1460,1465],[0,.8,.7,0])
crowd=K((-90,.02),(-30,.03),(20,.0),(1340,.0),(1385,.02),(1420,.045),(1455,.10),(1465,.12))
passes=[(TS(s),w,a) for s,w,a in((563,1.3,1.),(1050,1.4,.7),(1120,1.2,.5),(1410,1.2,.6))];th=TS(428)
L=np.zeros((n,2))
for c in(0,1):
    a_=r.normal(size=n);g=np.clip(1+.45*slow(.7)+.2*slow(4),.2,3);wind=(bp(r.normal(size=n),45,260)*1.5+bp(a_,260,900)*.42)*g*np.maximum(V,.05)**1.4
    b=r.normal(size=n);cr=np.maximum(r.normal(size=n),2.6)-2.6;rb=1+ribs*np.sin(2*np.pi*np.cumsum(38*V*(1+.05*slow(2)))/R)
    ski=(bp(b,900,5200)*.20+bp(r.normal(size=n),240,900)*.30)*V*rb*rough*(.75+.25*slow(3).clip(-1,2))+bp(cr,700,6000)*1.3*V
    edge=bp(r.normal(size=n),1300,7500)*.55*(turn+brake)*(1+.3*slow(9))
    x=wind*.42+ski*.55+edge*.42
    hum=sum(np.sin(2*np.pi*f*t+c)*q for f,q in((58,.5),(116,.35),(174,.18),(232,.08)));rat=bp(r.normal(size=n),300,1500)*(1+np.sign(np.sin(2*np.pi*7.5*t))*.6)
    for t0,wd,am in passes:x+=np.exp(-((t-t0)/wd)**2)*am*(hum*.05+rat*.10)
    pan=1.2 if c else .5;x+=pan*np.exp(-((t-th)/.55)**2)*(bp(b,700,4500)*.32+bp(a_,120,500)*.35)      # the skier who overtakes on the right
    m=np.zeros(n)
    for q in range(24):
        f0=r.uniform(105,235)*(1+.06*slow(2.5));p=2*np.pi*np.cumsum(f0)/R;s=np.sign(np.sin(p))*.5+.5*np.sin(p);f1=r.uniform(380,760);f2=r.uniform(1000,2100);m+=(bp(s,f1*.85,f1*1.2,1)+.5*bp(s,f2*.9,f2*1.15,1))*np.clip(slow(3.2)-.2,0,2)*r.uniform(.3,1)
    m=sosfilt(butter(2,3200/(R/2),output='sos'),m);x+=m/m.std()*crowd;L[:,c]=x
s=.72*L+.28*L[:,::-1];s=s/np.sqrt((s**2).mean())*.11;s=np.tanh(s*1.3)/1.3;s*=np.minimum(1,np.minimum(t/.3,t[::-1]/1.))[:,None]
wavfile.write('film.wav',R,(s*32000).astype(np.int16));print('sound',n/R,'s peak',abs(s).max().round(2),'rms by 10 s',[round(float(s[i*R*10:(i+1)*R*10].std()),3) for i in range(int(n/R/10)+1)])
