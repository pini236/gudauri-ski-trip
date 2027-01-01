# picture colours -> light values: inverts the film curve of POSTFS, so that the light of every hour can be composed in the colours that are seen
import numpy as np
from scipy.optimize import least_squares
X=np.array([[.90,.055,.04],[.05,.89,.04],[.05,.055,.92]])
def post(c,lim_on=True):
    c=X@np.maximum(c,0); l=np.log2(np.maximum(c,1e-6)/.18); y=1/(1+np.exp(-(l*.84-.10))); g=y@np.array([.3,.6,.1]); y=g+(y-g)*1.2; y=y*(1+.055*(y-.5)*(1-y)*4)
    if not lim_on: return y*1.055-.004
    lim=.64*y[0]+.36*y[2] if y[0]>y[2] else .5*(y[0]+y[2])+.012; ov=max(y[1]-lim,0); s=1. if y[0]>=y[2] else 0.; y=y+np.array([.55*s,-.92,.30*s])*ov; return y*1.055-.004
def inv(rgb):
    t=np.array(rgb)/255.; t[1]=min(t[1],(.64*t[0]+.36*t[2]) if t[0]>t[2] else .5*(t[0]+t[2])+.012); b=None # the green limiter of the film is kept out of the inversion
    for g in (.2,.6,1.5):
        r=least_squares(lambda u: post(np.exp(u),False)-t,np.log(np.full(3,g)),method='lm',max_nfev=4000)
        if b is None or r.cost<b.cost: b=r
    return np.exp(b.x),b.cost
if __name__=='__main__':
    fmt=lambda c:'['+', '.join(('%.3g'%v).lstrip('0') if v<1 else '%.3g'%v for v in c)+']'
    SN=[(26,(254,252,248),(144,170,216)),(15,(254,251,243),(136,162,212)),(10,(254,246,230),(126,151,207)),(6.5,(254,235,210),(117,138,200)),(4,(253,221,190),(111,125,190)),(2.5,(252,205,173),(105,114,180)),(1.2,(250,186,160),(97,102,168)),(0,(240,158,148),(87,92,156)),(-1.2,(205,122,136),(78,88,142))]
    print('SNOW=['); 
    for e,a,b in SN:
        x,c1=inv(a); y,c2=inv(b); print(f'  [{e}, {fmt(x)}, {fmt(y)}], // {c1:.1e} {c2:.1e}')
    SK=[(14,(212,222,231),(194,211,229),(156,188,222),(80,130,196),(42,82,154)),(8,(226,214,214),(213,206,215),(172,186,217),(86,129,194),(41,77,148)),(5,(236,205,197),(230,199,204),(185,181,213),(91,125,190),(41,73,142)),(2.5,(232,188,186),(236,187,196),(195,173,208),(96,121,186),(41,69,136)),(.5,(204,166,184),(234,176,190),(197,165,204),(95,115,180),(41,65,130))]
    print('SKY=[')
    for r in SK:
        o=[inv(c) for c in r[1:]]; print(f'  [{r[0]}, '+', '.join(fmt(c[0]) for c in o)+f'], // {max(c[1] for c in o):.1e}')
