# The sound of the ride, from the same track as the picture: wind by speed, edges by turn, snow texture, chair lift when it is near
import numpy as np,snow; from scipy import signal as sg; from scipy.io import wavfile
from path import xy,L as LIFTS
SR=48000; R=np.load(snow.B+'ride.npz'); T=R['t']; DUR=48.; N=int(DUR*SR); t=np.arange(N)/SR; r=np.random.default_rng(1)
f=lambda k:np.interp(t,T,k)
v=f(R['v']); lat=f(R['lat']); lean=f(R['lean'])
def band(x,a,b,o=2): return sg.sosfilt(sg.butter(o,[a,b],'band',fs=SR,output='sos'),x)
def low(x,a,o=2): return sg.sosfilt(sg.butter(o,a,'low',fs=SR,output='sos'),x)
def slow(hz,seed): q=np.random.default_rng(seed).standard_normal(int(DUR*hz*4)+8); q=np.interp(t,np.arange(len(q))/(hz*4),q); return q
def st(fn): return np.stack([fn(np.random.default_rng(s).standard_normal(N)) for s in(11,12)],1)
k=(v/15.)
gust=np.clip(1+.28*slow(.5,3)+.18*slow(2.2,4),.3,2)
wind=st(lambda n:low(n,150)*2.2+band(n,150,520)*1.0+band(n,520,1700)*.34)*(k**2*gust)[:,None]*.16
buff=st(lambda n:low(n,55,3)*7)*(np.clip(slow(5,8),0,3)*k**2)[:,None]*.05
edge=np.clip(np.abs(lat)/4.,0,1.3); hiss=st(lambda n:band(n,900,3400)*.75+band(n,3400,9000)*.55)
grit=np.clip(sg.sosfilt(sg.butter(2,[25,160],'band',fs=SR,output='sos'),r.standard_normal(N))*7,0,2.5)       # corduroy and crumbs under the base
run=hiss*((.20+.95*edge**1.4)*k*(.55+.45*grit))[:,None]*.105
rum=st(lambda n:band(n,70,320))*(k*(.5+.6*grit)*(.6+.6*edge))[:,None]*.16
pan=np.clip(-np.sin(np.arctan(lat/6)),-1,1)*.35; run*=np.stack([1+pan,1-pan],1)
# the lift: hum and sheave clatter by distance to the line
q=xy(LIFTS['New Goodaura']['g']); a=q[0]; u=(q[1]-a)/np.hypot(*(q[1]-a)); X,Y=f(R['x']),f(R['y']); al=(X-a[0])*u[0]+(Y-a[1])*u[1]; ds=np.hypot(X-a[0]-al*u[0],Y-a[1]-al*u[1],)
g=1/(1+(np.hypot(ds,9)/16)**2); hum=sum(np.sin(2*np.pi*fr*t+ph)*am for fr,ph,am in((49,0,.5),(98.4,1,.4),(147,2,.22),(212,.5,.12)))*(1+.2*np.sin(2*np.pi*5.2*t)); cl=np.zeros(N)
for c in np.arange(.1,DUR,.19): i=int((c+.02*r.standard_normal())*SR); m=min(N-i,2600); cl[i:i+m]+=np.exp(-np.arange(m)/420)*np.sin(2*np.pi*(330+60*r.random())*np.arange(m)/SR)*r.uniform(.3,1)
lift=((hum*.5+band(cl,200,1800)*1.1+band(r.standard_normal(N),180,700)*.5)*g)[:,None]*.20*np.ones((1,2))
# other skiers passing close
for c,s in((6.5,-1),(13.6,-1),(16.4,-1),(21.8,-1),(29.3,1),(37.4,1),(42.8,1)):
    e=np.exp(-((t-c)/.42)**2); n=band(np.random.default_rng(int(c*10)).standard_normal(N),700,4200)*e*.075; run+=np.stack([n*(1-.6*s),n*(1+.6*s)],1)
o=wind+buff+run+rum+lift; env=np.clip(t/.5,0,1)*np.clip((DUR-t)/1.1,0,1); o*=env[:,None]; o=np.tanh(o*1.15/np.percentile(np.abs(o),99.7)*.75); o*=10**(-1.5/20)/np.abs(o).max()
wavfile.write(__import__('paths').WORK+'/audio.wav',SR,(o*32767).astype(np.int16)); print('rms dB',20*np.log10(np.sqrt((o**2).mean())),'closest to lift line at',t[ds.argmin()])
