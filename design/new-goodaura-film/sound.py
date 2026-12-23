"""Helmet microphone, synthesised from the same timings as the picture: wind, skis on groomed snow, edges in the turns, the lift overhead, the crowd at the end."""
import os,numpy as np,re,ast,sys
from scipy.signal import butter,sosfilt,sosfiltfilt
from scipy.io import wavfile
R=48000;r=np.random.default_rng(5)
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'film.py')).read();sec=[float(x) for x in re.findall(r"sec=([\d.]+)",src)][:8];span=[tuple(map(float,x.split(','))) for x in re.findall(r"dict\(s=\(([-\d.,]+)\)",src)][:8]
def bp(x,a,b,o=2):return sosfilt(butter(o,[a/(R/2),min(b/(R/2),.99)],'band',output='sos'),x)
def slow(n,f):
    x=r.normal(size=int(n/R*50)+8);x=sosfiltfilt(butter(1,min(f/25,.9),output='sos'),x);x/=x.std()+1e-9;return np.interp(np.arange(n)/R*50,np.arange(len(x)),x)
out=[]
for k,(T,(a,b)) in enumerate(zip(sec,span),1):
    n=int(round(T*25))*R//25;t=np.arange(n)/R;v=(b-a)/T/11.;ch=[]
    turn=np.abs(np.sin(2*np.pi*t/4.6+k))**2*(k in(5,6,7));w=r.normal(size=n)
    crunch=np.maximum(r.normal(size=n),2.6)-2.6;gl=bp(w,900,5200)*.20*v+bp(r.normal(size=n),240,900)*.30*v
    rough={1:1.,2:1.25,3:1.15,4:1.1,5:.9,6:.9,7:.95,8:.85}[k];ribs=1+.35*np.sin(2*np.pi*np.cumsum(38*v*(1+.05*slow(n,2)))/R)*(k in(2,3,4))
    ski=gl*ribs*rough*(.75+.25*slow(n,3).clip(-1,2))+bp(crunch,700,6000)*1.3*v
    edge=bp(r.normal(size=n),1300,7500)*.55*turn*(1+.3*slow(n,9))
    for c in(0,1):
        g=np.clip(1+.45*slow(n,.7)+.2*slow(n,4),.2,3);wind=(bp(r.normal(size=n),45,260)*1.5+bp(r.normal(size=n),260,900)*.42)*g*v**1.4
        x=wind*.42+ski*.55+edge*.42
        if k==4:
            u=np.exp(-((t-T*.60)/1.3)**2);hum=sum(np.sin(2*np.pi*f*t+c)*q for f,q in((58,.5),(116,.35),(174,.18),(232,.08)));x+=u*(hum*.05+bp(r.normal(size=n),300,1500)*.10*(1+np.sign(np.sin(2*np.pi*7.5*t))*.6))
        if k in(1,8):
            m=np.zeros(n)
            for q in range(26 if k==8 else 9):   # far voices: buzzing source through two moving formants
                f0=r.uniform(105,235)*(1+.06*slow(n,2.5));ph=2*np.pi*np.cumsum(f0)/R;s=np.sign(np.sin(ph))*.5+.5*np.sin(ph);f1=r.uniform(380,760);f2=r.uniform(1000,2100);sy=np.clip(slow(n,3.2)-.2,0,2)
                m+=(bp(s,f1*.85,f1*1.2,1)+.5*bp(s,f2*.9,f2*1.15,1))*sy*r.uniform(.3,1)
            m=sosfilt(butter(2,3200/(R/2),output='sos'),m);x+=m/(m.std()+1e-9)*(np.linspace(.015,.10,n) if k==8 else .018)
        ch.append(x)
    s=np.stack(ch,1);s=.72*s+.28*s[:,::-1]
    if k==8:s*=np.interp(t,[0,T*.6,T],[1,.75,.45])[:,None]
    e=np.minimum(1,np.minimum(t,t[::-1])/.012);out.append(s*e[:,None])
s=np.concatenate(out);s=s/np.sqrt((s**2).mean())*.11;s=np.tanh(s*1.3)/1.3
n=len(s);s*=np.minimum(1,np.minimum(np.arange(n)/R/.15,np.arange(n)[::-1]/R/.6))[:,None]
wavfile.write('film.wav',R,(s*32000).astype(np.int16));print(sum(sec),n/R,'peak',abs(s).max(),'rms',s.std())
