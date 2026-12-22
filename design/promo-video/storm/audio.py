"""The sound, synthesised from scratch (no samples, no library, no rights to clear). 120 BPM, the cuts of the film sit on the beat.
python3 audio.py out.wav"""
import numpy as np,sys,wave
R=48000;D=19.5;N=int(R*D);rng=np.random.default_rng(3);t=np.arange(N)/R
L=np.zeros((N,2));wet=np.zeros((N,2))
def lp(x,fc):  # fft filter, soft edge
    X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/R);return np.fft.irfft(X/np.sqrt(1+(f/fc)**4),len(x))
def hp(x,fc):
    X=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/R);return np.fft.irfft(X*(f/fc)**2/np.sqrt(1+(f/fc)**4),len(x))
def put(x,at,g=1,pan=0,w=.2):
    i=int(at*R);
    if i<0:x=x[-i:];i=0
    x=x[:N-i];c=np.stack([x*np.sqrt((1-pan)/2),x*np.sqrt((1+pan)/2)],1)*1.414*g;L[i:i+len(x)]+=c;wet[i:i+len(x)]+=c*w
tt=lambda d:np.arange(int(d*R))/R
kf=lambda ks:np.interp(t,[k[0] for k in ks],[k[1] for k in ks])
def boom(d=2.4,f0=120,f1=31):
    q=tt(d);ph=2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-q*9))/R;return np.tanh(np.sin(ph)*2.2)*np.exp(-q*1.9)+.5*lp(rng.standard_normal(len(q)),900)*np.exp(-q*7)
def crash(d=2.6):q=tt(d);return hp(rng.standard_normal(len(q)),2500)*np.exp(-q*2.6)*.35
def kick():q=tt(.32);return np.sin(2*np.pi*np.cumsum(46+130*np.exp(-q*34))/R)*np.exp(-q*11)+.12*hp(rng.standard_normal(len(q)),3000)*np.exp(-q*300)
def hat(o=.05):q=tt(.14);return hp(rng.standard_normal(len(q)),7500)*np.exp(-q/o*2)
def clap():q=tt(.3);return hp(lp(rng.standard_normal(len(q)),5200),900)*(np.exp(-q*17)+.6*np.exp(-np.abs(q-.018)*220))
def pluck(f,d=.6,b=5):q=tt(d);return sum(np.sin(2*np.pi*f*k*q+.3*k)*np.exp(-q*b*(1+.55*k))/k for k in range(1,7))
def saw(f,q):return sum(np.sin(2*np.pi*f*k*q)/k for k in range(1,int(min(16,9000/f))+1))
def pad(fs,d,a=.4,r=.6,c=1500):
    q=tt(d);x=sum(saw(f*(1+dt),q+rng.random()) for f in fs for dt in(-.003,0,.0035));return lp(x,c)*np.clip(q/a,0,1)*np.clip((d-q)/r,0,1)/len(fs)
def whoosh(d,up=True,a=300,b=5200):
    q=tt(d);n=rng.standard_normal(len(q));k=q/d if up else 1-q/d;lo,mi,hi=lp(n,a),lp(n,(a*b)**.5),hp(lp(n,b),500);return(lo*(1-k)**2*2+mi*2*k*(1-k)*1.5+hi*k*k)*np.sin(np.pi*np.clip(q/d,0,1)**(1.6 if up else .7))**1.4
m=lambda n:440*2**((n-69)/12)
# wind
n1=rng.standard_normal(N);n2=rng.standard_normal(N);g=.8+.2*np.sin(2*np.pi*.7*t)+.18*np.sin(2*np.pi*1.9*t+1)
lowk=kf([(0,.9),(1.8,1.2),(2.05,.35),(4.5,.12),(7.3,.12),(8.3,.55),(10.95,.7),(11.15,.38),(12.05,.38),(12.25,.75),(13.3,.6),(14,.18),(15.4,.15),(16,.4),(17.4,.10),(19.5,.04)])*g
hik=kf([(0,.18),(1.9,.34),(2.1,.05),(7.6,.02),(8.4,.17),(10.95,.24),(11.12,.03),(12.08,.03),(12.25,.24),(13.4,.14),(14,.02),(15.5,.03),(16.1,.13),(17.4,.02),(19.5,0)])
for ch,(a,b) in enumerate(((n1,n2),(n2,n1))):
    L[:,ch]+=.75*lp(a,420)*lowk+.5*hp(lp(b,6500),1200)*hik
# riser to the birth, then the blow
q=tt(1.75);put((saw(55,q*(1+.45*(q/1.75)**2))*.12+hp(rng.standard_normal(len(q)),1500)*.09)*(q/1.75)**2.4,.25,1,w=.5)
put(boom(),2.0,1.05,w=.5);put(crash(),2.0,.8,w=.8);put(boom(1.6,70,28),2.5,.5)
q=tt(2.4);put(lp(rng.standard_normal(len(q)),130)*np.exp(-q*1.4)*2.2,2.0,.8)   # the mountain rumbles
put(pad([m(45),m(52),m(57),m(60),m(64)],2.9,.25,.5,1100),2.05,.20,w=.6)
# the runs light up: four on the floor, falling notes
A=[69,72,76,81]
for i in range(int((7.5-4.5)/.5)):
    at=4.5+i*.5;put(kick(),at,.85,w=.03);put(hat(),at+.25,.30,.3);
    if i%2:put(clap(),at,.24,w=.4)
prog=[(4.5,45,[57,60,64]),(5.5,41,[57,60,65]),(6.5,43,[59,62,67])]
for at,b,c in prog:
    for k in range(8):
        q=tt(.13);put(lp(saw(m(b-12+(12 if k%4==3 else 0)),q),420+90*k)*np.exp(-q*9),at+k*.125,.42,w=.05)
    put(pad([m(x) for x in c],1.05,.05,.2,2200),at,.13,w=.4)
sc=[93,88,86,84,81,79,76,74,72,69,67,64]
for i in range(20):put(pluck(m(sc[i%12]+(0 if i<12 else 5)),.7,6),4.8+i*.105,.085*(1-.02*i),np.sin(i*1.7)*.8,w=.8)
put(whoosh(.95),7.2,.85,w=.4)
# the descent
for i in range(6):
    at=8.0+i*.5;put(kick(),at,1,w=.03);put(hat(.09),at+.25,.38,-.3);
    if i%2:put(clap(),at,.30,w=.4)
    for k in range(4):q=tt(.125);b=[33,33,29,29,31,31][i];put(lp(saw(m(b+(12 if k==2 else 0)),q),900)*np.exp(-q*8),at+k*.125,.62,w=.05);put(hat(.03),at+k*.125,.13,.4)
for i in range(24):put(pluck(m([81,76,72,76][i%4]+[0,0,-4,-4,-2,-2][i//4]),.3,9),8+i*.125,.07,(-1)**i*.6,w=.6)
# in the air: everything drops away
put(whoosh(.5,False),10.85,.6,w=.6);put(pad([m(57),m(64),m(69),m(71),m(76)],1.6,.12,.4,2600),11.0,.17,w=1.1)
for at in(11.12,11.62):put(boom(.7,60,38),at,.42)
q=tt(.8);put(hp(rng.standard_normal(len(q)),1800)*(q/.8)**3*.22,11.38,1,w=.3)
put(boom(1.2,130,36),12.15,.85,w=.3);put(crash(1.4),12.15,.4,w=.5)
for i in range(2):
    at=12.5+i*.5;put(kick(),at,1,w=.03);put(hat(.09),at+.25,.38)
    for k in range(4):q=tt(.125);put(lp(saw(m([33,31][i]),q),1100)*np.exp(-q*8),at+k*.125,.62)
# up, and the whole day in view
put(whoosh(1.1),13.15,.7,w=.5)
for at,b,c in((13.5,41,[60,65,69,76]),(14.5,43,[62,67,71,74])):
    put(pad([m(x) for x in c],1.15,.08,.25,3000),at,.19,w=.6);q=tt(1.05);put(lp(saw(m(b-12),q),320)*np.exp(-q*.8),at,.42)
for i in range(4):put(kick(),13.5+i*.5,.75,w=.03);put(hat(),13.75+i*.5,.3);i%2 and put(clap(),13.5+i*.5,.24,w=.4)
for i in range(12):put(pluck(m([72,76,81,84,88,84][i%6]),.6,6),13.55+i*.1666,.07,np.sin(i*2.1)*.7,w=.8)
# the mountain becomes snow, the snow becomes the name
put(boom(2,110,30),15.5,.9,w=.5);put(crash(3),15.5,.55,w=.9);put(whoosh(1.75),15.7,.7,w=.7)
for i in range(46):put(pluck(m(rng.choice([84,86,88,91,93,96])),.5,9),15.75+1.6*(i/46)**.8,.035,rng.uniform(-.9,.9),w=1.2)
put(boom(1.8,80,33),17.5,.6,w=.3);put(pad([m(48),m(55),m(60),m(64),m(67),m(74)],2.0,.03,1.2,2800),17.5,.26,w=.9)
for i,n in enumerate((72,79,84,88)):put(pluck(m(n),1.8,2.6),17.5+i*.09,.13,(i-1.5)*.4,w=1.1)
# room
ir=rng.standard_normal((int(R*2.2),2))*np.exp(-np.arange(int(R*2.2))/R*3.1)[:,None];M=N+len(ir)
for ch in(0,1):
    i=lp(ir[:,ch],5200);L[:,ch]+=np.fft.irfft(np.fft.rfft(hp(wet[:,ch],180),M)*np.fft.rfft(i,M),M)[:N]*.012
L=np.stack([hp(L[:,c],24) for c in(0,1)],1);L/=np.percentile(np.abs(L),99.7);L=np.tanh(L*.95)*.86
L[-int(.5*R):]*=np.linspace(1,0,int(.5*R))[:,None]**1.5
w=wave.open(sys.argv[1],'wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(R);w.writeframes((L*32000).astype('<i2').tobytes());w.close()
for a in np.arange(0,D,1):x=L[int(a*R):int((a+1)*R)];print(f'{a:4.0f}s rms {20*np.log10(np.sqrt((x**2).mean())+1e-9):6.1f} dB peak {abs(x).max():.2f}')
