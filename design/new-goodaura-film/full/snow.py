"""The groomed run close up. Everything lives in run coordinates (s along, d to the right) and is baked to one height map per shot."""
from terr import *
import numba as nb
PS,PD=.035,.011         # texel, metres
@nb.njit(cache=True,inline='always')
def hh(i,j,k):
    n=(i*374761393+j*668265263+k*1274126177)&0xFFFFFFFF
    n=((n^(n>>13))*1274126177)&0xFFFFFFFF
    return ((n^(n>>16))&0xFFFFFF)/16777215.
@nb.njit(cache=True)
def n2(x,y,k):
    ix=int(math.floor(x));iy=int(math.floor(y));fx=x-ix;fy=y-iy
    u=fx*fx*(3-2*fx);v=fy*fy*(3-2*fy)
    return ((hh(ix,iy,k)*(1-u)+hh(ix+1,iy,k)*u)*(1-v)+(hh(ix,iy+1,k)*(1-u)+hh(ix+1,iy+1,k)*u)*v)*2-1
@nb.njit(cache=True)
def f2(x,y,k,o):
    t=0.;a=1.;m=0.
    for i in range(o):t+=a*n2(x*2**i+7.7*i,y*2**i+3.1*i,k+i);m+=a;a*=.5
    return t/m
@nb.njit(cache=True)
def st(a,b,x):
    t=min(max((x-a)/(b-a),0.),1.);return t*t*(3-2*t)
@nb.njit(parallel=True,cache=True)
def bake(ns,nd,s0,d0,WL,WR,fresh,traf,tr,seed):
    """tr rows: base d, amplitude, wavelength, phase, wander seed, half gap, depth, s start, s end, carve"""
    H=np.zeros((ns,nd),np.float32);C=np.ones((ns,nd),np.float32)
    for i in nb.prange(ns):
        s=s0+i*PS;a=WL[i];b=WR[i]
        wob=.10*n2(s/23.,.5,seed+3)+.03*n2(s/6.,.7,seed+4)
        for j in range(nd):
            d=d0+j*PD
            if d<-a-.4 or d>b+.5:continue
            e=st(-a-.4,-a+.3,d)*(1-st(b-.4,b+.5,d))
            q=(d+wob+60.+1.15)/4.7;p=math.floor(q);r=(q-p)*4.7      # groomer pass
            off=hh(int(p),5,seed)
            brk=f2(s*.33+off*50,d*.9,seed+11,4)
            keep=fresh[i]+.55*brk-.28*st(.0,1.,traf[i])*(1+f2(s*.12,d*.35,seed+31,3))
            keep=st(.05,.42,keep)
            w=.037;ph=(r/w+.35*n2(s*.8,r*3.,seed+7)*.35)
            c=ph-math.floor(ph);cor=(1-abs(2*c-1)**1.7)            # rounded ribs, narrow grooves
            jit=max(0.,1+.55*n2(s*9.,math.floor(ph)*1.3,seed+17)+.45*f2(s*2.2,d*2.6,seed+18,3))          # each rib breaks up along its length
            ce=min(st(.0,.10,r),1-st(4.60,4.70,r))
            h=.0078*cor*jit*keep*ce
            sm=math.exp(-((r-.02)/.045)**2)+math.exp(-((r-4.68)/.045)**2)
            h+=.042*sm*(.30+.70*keep)*(.55+.6*max(0.,f2(s*.8,p*9.,seed+23,3)+.3))   # ridge left between two passes
            mid=math.exp(-((r-2.35)/.03)**2)*(.012 if off>.5 else -.012);h+=mid*keep
            rough=1-keep
            h+=rough*(.020*f2(s*2.3,d*3.1,seed+41,5)+.007*n2(s*17.,d*21.,seed+47))
            h+=.0062*f2(s*8.,d*11.,seed+51,4)*(1+.8*n2(s*.9,d*1.3,seed+52))
            # loose crumbs
            for sc,rad,den in ((.11,.024,.10),(.26,.05,.035)):
                cx=math.floor(s/sc);cy=math.floor(d/sc);k=hh(int(cx),int(cy),seed+61)
                dn=den*(.35+1.8*max(0.,f2(s*.21,d*.5,seed+71,2)+.15)+1.6*sm)
                if k<dn:
                    ux=(s/sc-cx-.3-.4*hh(int(cx),int(cy),seed+62))*sc;uy=(d/sc-cy-.3-.4*hh(int(cx),int(cy),seed+63))*sc
                    g=rad*(.5+.7*hh(int(cx),int(cy),seed+64));t=1-(ux*ux+uy*uy)/(g*g)
                    if t>0:h+=g*.75*math.sqrt(t)
            H[i,j]=h*e;C[i,j]=1-.055*(1-keep)*e*(.5+.5*n2(s*.6,d*1.7,seed+81))-.03*off*e
        for k in range(tr.shape[0]):
            T=tr[k]
            if s<T[7] or s>T[8]:continue
            fd=st(T[7],T[7]+3,s)
            x=2*math.pi*(s/T[2])+T[3];c=T[0]+T[1]*math.sin(x)+.5*n2(s/14.,T[4],5)+.05*n2(s/1.7,T[4],6)
            sl=T[1]*2*math.pi/T[2]*math.cos(x);cs=1/math.sqrt(1+sl*sl)
            carve=T[9]*(abs(math.sin(x)))
            for g in (-1.,1.):
                cc=c+g*(T[5]+.09*n2(s/5.,T[4]+g*3.,12))/cs;hw=(.026+.045*carve)/cs;dp=T[6]*(1+carve)*fd*max(0.,.55+.75*f2(s*.6,T[4]+g*5.,8,3))
                j0=int((cc-3.2*hw-d0)/PD);j1=int((cc+3.2*hw-d0)/PD)+1
                for j in range(max(j0,0),min(j1,nd)):
                    d=d0+j*PD
                    if d<-a or d>b:continue
                    u=(d-cc)/hw
                    if abs(u)<1:H[i,j]=H[i,j]*(.25+.6*abs(u)**4)-dp*(1-u**4)
                    side=math.exp(-((abs(u)-1.35)/.42)**2)*(1. if carve<.2 or u*math.sin(x)>0 else .3)
                    H[i,j]+=side*dp*.75*(1+.6*n2(s*8.,d*30.,9))*(1+carve)
    return H,C
def tracks(rng,n,s0,s1,WLm,WRm,carve):
    T=[]
    for k in range(n):
        lane=rng.uniform(-WLm+.6,WRm-.6);c=rng.random()<carve
        a=rng.uniform(.8,3.2) if c else rng.uniform(0,.35)*rng.random();L=rng.uniform(13,38) if c else rng.uniform(25,90)
        q=rng.uniform(s0-60,s1);e=q+rng.uniform(40,220)
        T.append([lane,a,L,rng.uniform(0,6.3),rng.uniform(0,99),rng.uniform(.09,.22),rng.uniform(.0025,.0105)*(.7 if c else 1),q,(q+rng.uniform(8,45)) if c else e,1. if c else 0.])
    return np.array(T,float)
def image(name,A):
    h,w=A.shape;im=bpy.data.images.new(name,w,h,float_buffer=True,alpha=False);im.colorspace_settings.name='Non-Color'
    im.pixels.foreach_set(np.repeat(A[...,None],4,2).astype(np.float32).ravel());im.pack();return im
def material(HI=None,CI=None):
    m=bpy.data.materials.new('snow');t=NT(m);g=t.n('ShaderNodeNewGeometry').outputs['Position']
    o=t.attr('off').outputs['Fac']
    grain=t.n('ShaderNodeTexNoise',{'Scale':30.,'Detail':4.,'Roughness':.75,'Vector':g}).outputs[0]
    wind=t.n('ShaderNodeTexNoise',{'Scale':1.3,'Detail':7.,'Roughness':.62,'Distortion':.6,'Vector':t.n('ShaderNodeMapping',{'Vector':g,'Scale':(1.,.45,1.),'Rotation':(0,0,.6)}).outputs[0]}).outputs[0]
    h=t.m('ADD',t.m('MULTIPLY',grain,.011),t.m('MULTIPLY',t.m('MULTIPLY',wind,.12),o))
    col=(.875,.895,.925,1)
    if HI:
        uv=t.n('ShaderNodeUVMap').outputs[0]
        x=t.n('ShaderNodeTexImage',{'Vector':uv},image=HI,extension='CLIP',interpolation='Linear').outputs[0]
        h=t.m('ADD',h,x)
        y=t.n('ShaderNodeTexImage',{'Vector':uv},image=CI,extension='EXTEND').outputs[0]
        col=t.mix(y,(0,0,0),(.875,.895,.925))
    bp=t.n('ShaderNodeBump',{'Height':h,'Distance':1.,'Strength':1.})
    df=t.n('ShaderNodeBsdfDiffuse',{'Color':col,'Roughness':.4,'Normal':bp.outputs[0]})
    gl=t.n('ShaderNodeBsdfGlossy',{'Color':(.9,.95,1,1),'Roughness':.42,'Normal':bp.outputs[0]})
    fr=t.n('ShaderNodeFresnel',{'IOR':1.16,'Normal':bp.outputs[0]})
    mx=t.n('ShaderNodeMixShader',{0:fr.outputs[0],1:df.outputs[0],2:gl.outputs[0]});t.out(mx.outputs[0]);return m
def cells(x,y,sz,k):
    """blocky heights: nearest jittered cell"""
    X,Y=x/sz,y/sz;ix,iy=np.floor(X),np.floor(Y);B=np.full(X.shape,9.);H=np.zeros(X.shape);B2=B.copy()
    for a in (-1,0,1):
        for b in (-1,0,1):
            jx,jy=ix+a,iy+b;q=np.hypot(X-jx-_h01(jx,jy,k),Y-jy-_h01(jx,jy,k+1));c=q<B;B2=np.where(c,B,np.minimum(B2,q));H=np.where(c,_h01(jx,jy,k+2),H);B=np.where(c,q,B)
    return H*np.clip((B2-B)*7.,0,1)**.6*(.8+.2*np.clip(1-B,0,1))
def _h01(a,b,k):
    from world import _h
    return _h(a,b,k)
def edges(s,d,x,y,A):
    """relief of the run's sides: cut bank and ploughed blocks on the left, soft berm and second lane on the right. A: dict of strengths"""
    a,b=wl(s),wr(s);u=-(d+a);z=np.zeros(np.shape(s))
    LF,RT=A('left',s),A('right',s);rk=LF*(.35+.9*np.clip(.35+fbm(s/11,d*0+1.5,71,3)*1.25,0,1))
    wob=.35*fbm(s/2.3,d*0+4,73,4);v=u+wob
    field=.34*LF*ss(-.05,.55,v)*(1-ss(9,24,u))
    ridge=np.exp(-((v-.55)/.42)**2)*.33*rk
    sj=s+.12*fbm(s/.3,d/.3,3,3);dj=d+.12*fbm(s/.3,d/.3,7,3)
    blk=(cells(sj,dj,.62,5)*.15+cells(sj,dj,.27,8)*.065+cells(sj,dj,.12,12)*.035+.24*fbm(s/1.1,d/.6,15,4)+.13*fbm(s/.22,d/.2,13,4,True))*np.exp(-((v-.65)/.62)**2)*rk*1.75
    spill=cells(s,d,.16,21)*.10*np.exp(-((v+.35)/.5)**2)*rk*(_h01(np.floor(s/.16),np.floor(d/.16),3)>.55)
    z+=field+ridge+blk+spill
    w=d-b;rr=RT
    z+=rr*(.42*np.exp(-((w-.7+.25*fbm(s/7,0*s,81,3))/.75)**2)+.12*ss(.2,2,w)*(1-ss(10,30,w)))
    z+=rr*cells(s,d,.17,31)*.06*np.exp(-((w-.2)/.5)**2)
    # old ski tracks in the soft snow beside the run
    z+=0
    return z
def powder(s,d,P,A=.16):
    """old tracks in the soft snow beside the run; P: the list of all of them for the whole run"""
    z=np.zeros(np.shape(s));s0,s1=s[0,0],s[-1,0]
    for q,side,d0_,amp,L,ph,g,dr,a0,a1 in P:
        if q+41<s0 or q-41>s1:continue
        i0,i1=np.searchsorted(s[:,0],[q-41,q+41]);S_,D_=s[i0:i1],d[i0:i1]
        x=2*np.pi*S_/L+ph;c=d0_+amp*np.sin(x)+dr*(S_-q);sl=np.hypot(1,amp*2*np.pi/L*np.cos(x));e=(D_ if side>0 else -D_)-(wr(S_) if side>0 else wl(S_))-c
        for h,aa in((-g,a0),(g,a1)):
            t=(e/sl-h)/.075;z[i0:i1]+=(-np.exp(-t**4)+.55*np.exp(-((abs(t)-1.7)/.55)**2))*A*aa*ss(1.5,2.6,c)*ss(q-40,q-34,S_)*(1-ss(q+30,q+40,S_))
    return z
KEY=np.array([-90,-56,30,100,155,300,380,453,575,640,707,860,1004,1140,1294,1380,1430,1700.])
LOOK=dict(left=[.55,.55,.8,1.15,1.,.8,.6,.45,.85,.6,.3,.25,.2,.2,.2,.15,.15,.15],right=[.7,.7,.7,.9,1.,.8,.7,.6,.7,.45,.3,.25,.25,.25,.25,.2,.15,.15],
 fresh=[.22,.22,.36,.42,.44,.40,.38,.34,.36,.18,.06,0,-.05,.02,.10,-.02,-.12,-.12],traf=[.35,.35,.15,.05,0,.05,.1,.2,.2,.45,.7,.8,.9,.8,.7,.9,1,1],
 carve=[.08,.08,.03,0,0,0,.02,.05,.12,.3,.45,.55,.6,.55,.5,.4,.35,.35],n=[46,46,20,8,7,12,20,34,26,50,80,90,100,85,80,110,120,120],
 pl=[4,4,8,8,7,9,16,16,9,8,8,6,6,6,6,0,0,0],pr=[2,2,3,2,1,4,6,8,6,8,8,8,8,6,6,0,0,0])
def A(k,s):return np.interp(np.asarray(s)-SA,KEY,LOOK[k])
def everything():
    """all tracks of the whole run, once, so that neighbouring pieces agree"""
    r=np.random.default_rng(77);T=[];P=[]
    for q in np.arange(SA-150,SA+1640,.25):
        if r.random()<A('n',q)/265*.25:
            c=r.random()<A('carve',q);a=r.uniform(.8,3.2) if c else r.uniform(0,.35)*r.random();L=r.uniform(13,38) if c else r.uniform(25,90);e=q+r.uniform(40,220)
            T.append([r.uniform(-wl(q)+.6,wr(q)-.6),a,L,r.uniform(0,6.3),r.uniform(0,99),r.uniform(.09,.22),r.uniform(.0025,.0105)*(.7 if c else 1),q,(q+r.uniform(8,45)) if c else e,1. if c else 0.])
        for side,k in((-1,'pl'),(1,'pr')):
            if r.random()<A(k,q)/215*.25:P.append((q,side,r.uniform(1.5,16),r.uniform(.5,4),r.uniform(14,30),r.uniform(0,6.3),r.uniform(.10,.2),r.uniform(-.12,.12),r.uniform(.4,1),r.uniform(.4,1)))
    return np.array(T,float),P
def strip(s0,s1,dl=-40.,dr=42.):
    """s0..s1 in run coordinates. returns object and height sampler"""
    TR,PW=everything();S=s0+np.arange(int((s1-s0)/.075))*.075;seed=3;mat=True;m=(s0+s1)/2;a,b=float(wl(np.array(m))),float(wr(np.array(m)))
    def dens(d):   # lateral spacing
        e=np.minimum(abs(d+a+.4),abs(d-b-.5));return np.clip(.05+.022*np.maximum(e-1.2,0),.05,.32)
    D=[dl]
    while D[-1]<dr:D.append(D[-1]+float(dens(np.array(D[-1]))))
    D=np.array(D);SS,DD=np.meshgrid(S,D,indexing='ij');x,y=at(SS,DD)
    fade=ss(0,5,DD-dl)*ss(0,5,dr-DD)*ss(0,3,SS-s0)*ss(0,3,s1-SS)
    base,_=macro(x,y,SS,DD)
    z=base+fade*(edges(SS,DD,x,y,A)+powder(SS,DD,PW))
    off=ss(0,1.0,np.maximum(-DD-wl(SS),DD-wr(SS)))
    ta=max(float(wl(S).max()),float(wr(S).max()))+.7;t0=-float(wl(S).max())-.7;t1=float(wr(S).max())+.7
    ns,nd=int((s1-s0)/PS),int((t1-t0)/PD);sg=s0+np.arange(ns)*PS
    T=TR[(TR[:,8]>s0)&(TR[:,7]<s1)]
    H,C=bake(ns,nd,s0,t0,wl(sg),wr(sg),A('fresh',sg),A('traf',sg),T,seed*100)
    mt=material(image('H',H),image('C',C)) if mat else None
    uv=np.c_[((DD-t0)/(t1-t0)).ravel(),((SS-s0)/(s1-s0)).ravel()]
    o=mesh('strip',np.c_[x.ravel(),y.ravel(),z.ravel()],grid_faces(*SS.shape),mt,{'off':off.ravel()},uv)
    from scipy.interpolate import RegularGridInterpolator
    f=RegularGridInterpolator((S,D),z,bounds_error=False,fill_value=None)
    def hz(s,d):return float(f((s,d)))
    def hole(X,Y):
        q,e=sd(X,Y);i=np.minimum(np.minimum(q-s0,s1-q),np.minimum(e-dl,dr-e));return .9*ss(.3,4,i)
    return o,hz,hole
