# Everything standing or moving on the run, at true scale. Lift lines and buildings from the repo's real coordinates.
import bpy,numpy as np,math,json
import snow,skier; from shapes import *; from path import xy,L as LIFTS
from scene import mesh,obj,mat,O,SUB,FPS
PAL=dict(steel=((.36,.37,.38),.45,.85),dark=((.028,.030,.034),.42,.0),rubber=((.012,.012,.013),.7,0),seat=((.022,.022,.026),.65,0),glass=((.02,.026,.034),.08,0),rope=((.10,.10,.105),.5,.6),red=((.26,.028,.02),.6,0),yellow=((.80,.86,.02),.45,0),black=((.015,.015,.015),.5,0),wood=((.17,.105,.06),.8,0),white=((.75,.76,.77),.5,0),cabin=((.05,.055,.062),.25,.0),conc=((.33,.32,.30),.85,0),blue=((.02,.10,.42),.6,0),jk1=((.30,.03,.03),.7,0),jk2=((.03,.10,.30),.7,0),jk3=((.04,.04,.05),.7,0),jk4=((.36,.33,.05),.7,0),orange=((.7,.18,.02),.5,0))
IDX=list(PAL)
def chair(people,seed,bubble=True):
    # six-seat chair with dark bubble. rope at origin, y = direction of travel (line), x across
    m=M(); i=IDX.index; r=np.random.default_rng(seed)
    m.add(*box([0,0,.02],[.16,.62,.13]),i('steel')); a=np.array([[0,0,-.05],[.02,0,-.35],[.02,-.03,-.9],[0,-.10,-1.45],[0,-.02,-1.80]]); m.add(*tube(a,[.055,.055,.05,.05,.055],8),i('steel'))
    z0=-1.85; m.add(*tube([[-1.62,0,z0],[1.62,0,z0]],.05,8),i('steel'))
    for s in(-1,1):
        m.add(*tube([[s*1.60,0,z0],[s*1.64,-.18,z0-.35],[s*1.64,-.26,z0-.95],[s*1.60,.02,z0-1.12],[s*1.60,.42,z0-1.10]],.032,8),i('steel')); m.add(*tube([[s*1.05,0,z0],[s*1.05,-.22,z0-.45],[s*1.05,-.26,z0-1.0]],.024,6),i('steel'))
    for k in range(6):
        x=-1.36+k*.545; m.add(*box([x,.12,z0-1.05],[.50,.50,.085]),i('seat')); m.add(*box([x,-.17,z0-.70],[.48,.075,.62],rot([1,0,0],.17)),i('seat'))
    if people is not None or not bubble:
        for s in(-.95,0,.95): m.add(*tube([[s,.55,z0-.72],[s,.66,z0-1.15],[s,.62,z0-1.58]],.016,6),i('steel'))
        m.add(*tube([[-1.55,.55,z0-.72],[1.55,.55,z0-.72]],.022,6),i('steel')); m.add(*tube([[-1.1,.62,z0-1.58],[1.1,.62,z0-1.58]],.018,6),i('steel'))
    if bubble:
        th=np.linspace(-.35,1.75,12) if people is not None and seed%2 else np.linspace(.55,2.65,12); x=np.linspace(-1.60,1.60,9); T,X=np.meshgrid(th,x,indexing='ij'); R=.86*(1-.05*(X/1.6)**4); P=np.stack([X,.02+R*np.cos(T)*.80,z0-.66+R*np.sin(T)],-1); m.add(*sheet(P),i('glass')); 
        for q in(P[0],P[-1],P[:,0],P[:,-1]): m.add(*tube(q,.016,5),i('steel'))
    if people is not None:
        for k in range(6):
            if r.random()>people: continue
            x=-1.36+k*.545; c=i(['jk1','jk2','jk3','jk4','jk3'][r.integers(5)]); p=i('jk3'); z=z0-.98
            m.add(*tube([[x,-.02,z+.02],[x,-.06,z+.30],[x,-.03,z+.55]],[.17,.19,.13],9),c); m.add(*tube([[x,-.01,z+.58],[x,.0,z+.70],[x,.0,z+.83]],[.09,.125,.085],9),i(['white','black','black'][r.integers(3)]))
            for s in(-1,1): 
                m.add(*tube([[x+s*.09,.0,z+.06],[x+s*.10,.45,z+.05],[x+s*.10,.50,z-.40]],[.095,.08,.07],7),p); m.add(*tube([[x+s*.17,-.02,z+.46],[x+s*.20,.18,z+.25],[x+s*.12,.42,z+.27]],[.065,.055,.045],6),c); m.add(*box([x+s*.10,.60,z-.50],[.10,1.62,.03],rot([1,0,0],-.18+.05*r.standard_normal())),i(['red','blue','black','white'][r.integers(4)])); m.add(*box([x+s*.10,.53,z-.42],[.11,.30,.13]),i('black'))
    return m.out()
def cabin(seed):
    m=M(); i=IDX.index; m.add(*box([0,0,.02],[.18,.7,.14]),i('steel')); m.add(*tube([[0,0,0],[.02,0,-.7],[0,0,-1.5]],.05,8),i('steel')); z=np.array([-1.5,-1.58,-1.9,-2.7,-3.45,-3.60]); w=np.array([.55,.80,.95,1.04,.98,.80]); a=np.linspace(0,2*np.pi,25); se=lambda c:np.sign(c)*abs(c)**.38
    P=np.stack([np.stack([w[k]*se(np.cos(a)),w[k]*.98*se(np.sin(a)),np.full(25,z[k])],-1) for k in range(6)]); v,f=sheet(P[:, ::-1]); c=np.repeat([i('steel'),i('steel'),i('glass'),i('cabin'),i('cabin')],24); m.add(v,f,c); m.add(*box([0,0,-1.5],[1.05,1.05,.03]),i('white')); m.add(*box([0,0,-3.6],[1.5,1.5,.03]),i('dark'))
    for s in(-1,1): m.add(*box([s*1.05,.0,-3.0],[.09,.7,.5]),i('steel'))
    return m.out()
def pylon(h,gauge,nw=6,gond=False):
    # y along the line, x across, origin at the rope mid-point, foot at -h
    m=M(); i=IDX.index; m.add(*tube([[0,0,-h-2],[0,0,-h*.55],[0,0,-.75]],[.52,.44,.36] if not gond else [.70,.6,.45],14),i('steel')); g=gauge/2
    m.add(*box([0,0,-.62],[gauge+1.5,.34,.42]),i('steel')); m.add(*tube([[-.33,0,-1.6],[-g*.75,0,-.75]],.07,6),i('steel')); m.add(*tube([[.33,0,-1.6],[g*.75,0,-.75]],.07,6),i('steel'))
    for s in(-1,1):
        L=.40*nw; m.add(*box([s*g,0,-.36],[.10,L*.86,.16]),i('steel')); m.add(*box([s*g+s*.62,0,-.62],[.62,L+.9,.035]),i('steel'))
        for k in range(nw): y=(k-(nw-1)/2)*.42; m.add(*tube([[s*g-.05,y,-.20],[s*g+.05,y,-.20]],.17,12),i('rubber'))
        for y in(-L/2-.4,0,L/2+.4): m.add(*tube([[s*g+s*.93,y,-.6],[s*g+s*.93,y,.42]],.018,5),i('steel'))
        m.add(*tube([[s*g+s*.93,-L/2-.4,.42],[s*g+s*.93,L/2+.4,.42]],.018,5),i('steel')); m.add(*tube([[s*g+s*.93,-L/2-.4,-.1],[s*g+s*.93,L/2+.4,-.1]],.014,5),i('steel'))
        m.add(*tube([[s*g*.86,0,-.5],[s*g*.86,0,1.15]],.055,6),i('steel'))
    m.add(*tube([[-g*.86-.5,0,1.15],[g*.86+.5,0,1.15]],.055,6),i('steel'))
    n=int(h/.55)
    for k in range(n): z=-h+.8+k*.55; r=.52-.16*(1-(-z)/h); m.add(*box([0,-r-.16,z],[.40,.025,.025]),i('steel'))
    for s in(-1,1): m.add(*tube([[s*.2,-.70,-h+.3],[s*.2,-.54,-.8]],.02,5),i('steel'))
    m.add(*box([0,.50 if not gond else .66,-h+3.2],[.55,.03,.42]),i('yellow')); m.add(*box([0,0,-h-.25],[1.9,1.9,1.0]),i('conc')); m.add(*tube([[0,0,-h+.2],[0,0,-h+1.25]],.70 if not gond else .88,16),i('red' if not gond else 'blue')); return m.out()
class Line:
    def __init__(s,T,name,gauge,h,span,spacing,speed,kind,phase=0,near=1500):
        q=xy(LIFTS[name]['g']); a,b=q[0],q[-1]; s.L=np.hypot(*(b-a)); s.a=a; s.u=(b-a)/s.L; s.n=np.array([s.u[1],-s.u[0]]); s.yaw=math.atan2(-s.u[0],s.u[1]); w=T.F.w
        n=max(2,round(s.L/span)); t=np.linspace(22,s.L-22,n+1); r=np.random.default_rng(len(name)); t[1:-1]+=r.uniform(-7,7,n-1); C=w.C[:,:2]; al=(C-a)@s.u; ac=np.abs((C-a)@s.n); j=ac.argmin()
        if ac[j]<3 and 0<al[j]<s.L:
            k=np.searchsorted(t,al[j]); sh=al[j]-(t[k-1]+t[k])/2; t[1:-1]+=sh*np.clip(1-np.abs(np.arange(1,n)-k+.5)/6,0,1); t[k-1]=min(t[k-1],al[j]-38); t[k]=max(t[k],al[j]+38)
        p=a+np.outer(t,s.u); z=snow.z_at(w,p[:,0],p[:,1],5.); bad=z<-1e8
        if bad.any():
            from path import hs; z[bad]=hs(p[bad,0],p[bad,1])
        hh=h+r.uniform(-1.2,1.5,n+1); hh[[0,-1]]=6.5
        # keep the rope clear of the ground between towers
        s.t,s.z=t,z+hh; me={}
        for k in range(1,n):
            v,f,c=pylon(hh[k],gauge,6 if kind=='chair' else 8,kind!='chair'); o=obj(f'{name}_p{k}',mesh('p',v,f,T.mats,True,c),(p[k,0]-O[0],p[k,1]-O[1],s.z[k]-O[2])); o.rotation_euler=(0,0,s.yaw); T.autosmooth(o)
        tt=np.arange(t[0],t[-1],7.); zz=s.rz(tt); 
        for sd in(-1,1):
            P=np.c_[s.a+np.outer(tt,s.u)+sd*gauge/2*s.n,zz]-O; v,f=tube(P,.027,5,False); obj(name+'_rope',mesh('r',v,f,[T.mats[IDX.index('rope')]]))
        s.T,s.g,s.sp,s.v=T,gauge,spacing,speed; N=int((t[-1]-t[0])/spacing); s.N=N; s.o=[]; s.ph=phase
        kinds=[T.empty,T.full] if kind=='chair' else [T.cab,T.cab]
        for sd,ms in((-1,kinds[0]),(1,kinds[1])):
            for k in range(N): o=obj(f'{name}_c',ms[(k*7+3)%len(ms)]); o.rotation_euler=(0,0,s.yaw+(math.pi if sd<0 else 0)); T.autosmooth(o); s.o.append((o,sd,k))
        s.key()
    def rz(s,t):
        k=np.clip(np.searchsorted(s.t,t)-1,0,len(s.t)-2); a,b=s.t[k],s.t[k+1]; f=(t-a)/(b-a); return s.z[k]*(1-f)+s.z[k+1]*f-4*f*(1-f)*(b-a)**2/95**2*1.7
    def key(s):
        n=(len(s.T.F.R['t'])-8*SUB)//SUB; ln=s.N*s.sp
        for o,sd,k in s.o:
            for f in range(-1,n+15,15):
                u=(k*s.sp+s.ph+sd*s.v*f/FPS)%ln; 
                p=s.a+(s.t[0]+u)*s.u+sd*s.g/2*s.n; o.location=(p[0]-O[0],p[1]-O[1],s.rz(np.array([s.t[0]+u]))[0]-O[2]); o.keyframe_insert('location',frame=f)
            for fc in s.T.F.curves(o):
                kp=fc.keyframe_points
                for q in kp: q.interpolation='LINEAR'
class Things:
    def __init__(s,F):
        s.F=F; s.mats=[mat(k,*v[:1],rough=v[1],metal=v[2]) for k,v in PAL.items()]; g=s.mats[IDX.index('glass')].node_tree.nodes['Principled BSDF']; g.inputs['Alpha'].default_value=.80; g.inputs['Specular IOR Level'].default_value=.8
        mk=lambda a:mesh('c',a[0],a[1],s.mats,True,a[2]); s.empty=[mk(chair(None,k)) for k in(2,4)]; s.full=[mk(chair(p,k)) for p,k in((.8,1),(.5,2),(.95,3),(.35,5),(.7,6))]; s.cab=[mk(cabin(0))]
        Line(s,'New Goodaura',5.6,10.5,92,31.,5.0,'chair',phase=11); Line(s,'Goodaura',5.6,12.,120,72.,5.0,'cabin',phase=20); Line(s,'Soliko',5.2,10.,125,46.,4.5,'chair',phase=9); Line(s,'Kikilo',5.6,10.5,105,38.,5.0,'chair',phase=3)
        s.poles(); s.village(); s.hut(); s.chunks(); s.riders()
    def autosmooth(s,o):
        me=o.data
        if me.get('as'): return
        me['as']=1
        try: me.set_sharp_from_angle(angle=math.radians(38))
        except Exception: pass
    def poles(s):
        w=s.F.w; r=np.random.default_rng(5); i=IDX.index; n=len(w.C); side=[]
        for S0,sd,st in((20,1,34),(38,-1,68)):
            q=S0
            while q<n-20: side.append((q+r.uniform(-4,4),sd)); q+=st
        for q,sd in side:
            wd=np.interp(q,np.arange(n),w.C[:,6 if sd>0 else 7]); x,y,_,_=snow.at(w,q,sd*(wd+.95+r.uniform(-.15,.4))); z=snow.z_at(w,x,y,.2)[0]; h=1.75+r.uniform(-.25,.2); k=r.normal(0,.07,2); m=M()
            for a,b,c in((-.4,.30,'yellow'),(.30,.42,'black'),(.42,.74,'yellow'),(.74,.86,'black'),(.86,1.,'yellow')): m.add(*tube([[k[0]*h*e,k[1]*h*e,h*e] for e in(a,b)],.021,8),i(c))
            a=m.out(); obj('poles',mesh('poles',a[0],a[1],s.mats,True,a[2]),(x[0]-O[0],y[0]-O[1],z-O[2]))
    def hut(s):
        # small wooden box beside the run, and a snow fence line, as in the reference frames
        w=s.F.w; m=M(); i=IDX.index
        for q,d,sz in((float(w.r['s0'])+250,31,(1.5,1.2,1.15)),(float(w.r['s0'])+470,-46,(2.2,1.8,1.9))):
            x,y,_,_=snow.at(w,q,d); z=snow.z_at(w,x,y,.5)[0]; R=rotz(.5+q); c=np.array([x[0],y[0],z])-O; m.add(*box(c+[0,0,sz[2]/2-.2],sz,R),i('wood')); m.add(*box(c+[0,0,sz[2]-.17],(sz[0]*1.12,sz[1]*1.12,.06),R),i('wood')); m.add(*box(c+[0,0,sz[2]-.02],(sz[0]*1.08,sz[1]*1.08,.24),R),i('white'))
        a=m.out(); obj('hut',mesh('hut',a[0],a[1],s.mats,False,a[2]))
    def chunks(s):
        # real lumps of snow thrown up by the groomer: noisy solids along both banks
        w=s.F.w; r=np.random.default_rng(11); n=len(w.C); from bake import vn
        i=np.arange(6)[:,None]*10; j=np.arange(10)[None]; F=np.stack([i+j,i+(j+1)%10,i+10+(j+1)%10,i+10+j],-1).reshape(-1,4); F=np.r_[F,[[0,9,8,7],[0,7,6,5],[0,5,4,3],[0,3,2,1],[60,61,62,63],[60,63,64,65],[60,65,66,67],[60,67,68,69]]]
        base=[]
        for k in range(14):
            u,v=np.meshgrid(np.linspace(0,2*np.pi,11)[:-1],np.linspace(.12,np.pi-.12,7)); P=np.stack([np.cos(u)*np.sin(v),np.sin(u)*np.sin(v),np.cos(v)],-1).reshape(-1,3); P=np.sign(P)*np.abs(P)**r.uniform(.6,.9); _,F=outward(P,F); nz=np.array([vn(p[0]*1.7+k*9,p[1]*1.7+p[2]*2.3,5)*.26+vn(p[0]*3+k,p[1]*3+p[2]*3,6)*.10 for p in P]); base.append(P*(1+nz)[:,None])
        N=15000; q=r.uniform(6,n-6,N); sd=np.where(r.random(N)<.66,1,-1); cl=np.array([vn(a/4.7,b*3.,8)+.6*vn(a/1.3,b*5.,9) for a,b in zip(q,sd)]); keep=r.random(N)<np.clip(.42+cl*1.0,.03,1); q,sd=q[keep],sd[keep]; N=len(q)
        wd=np.where(sd>0,np.interp(q,np.arange(n),w.C[:,6]),np.interp(q,np.arange(n),w.C[:,7])); hb=np.where(sd>0,np.interp(q,np.arange(n),w.C[:,8]),np.interp(q,np.arange(n),w.C[:,9])); e=r.normal(.45,.62,N); far=r.random(N)<.10; e[far]=r.uniform(-2.2,3.6,far.sum()); sz=.022+.055*r.random(N)**2.2+.10*r.random(N)**9; sz*=np.clip(hb/.42,.45,1.35); sz[far]*=.6
        x,y,_,_=snow.at(w,q,sd*(wd+e)); z=snow.z_at(w,x,y,.05); cell=(q//25).astype(int)
        for g in np.unique(cell):
            K=np.where(cell==g)[0]; c0=np.array([x[K].mean(),y[K].mean(),z[K].mean()]); V=np.empty((len(K),70,3),np.float32)
            for a,k in enumerate(K): V[a]=(base[k%14]*[1,r.uniform(.7,1.1),r.uniform(.6,.95)]*sz[k])@rot(r.standard_normal(3),r.uniform(0,3)).T+[x[k]-c0[0],y[k]-c0[1],z[k]-c0[2]+sz[k]*.35]
            obj('chunks',mesh('chunks',V.reshape(-1,3),(F[None]+np.arange(len(K))[:,None,None]*70).reshape(-1,4),[s.F.sm],True,attrs={'tone':np.full(len(K)*70,.985)}),tuple(c0-O))
        print('chunks',N)
    def village(s):
        J=json.load(open(__import__('paths').REPO+'/site/data/buildings.json')); from path import hs
        V,F,C=[],[],[]; n=0; hx=lambda h:np.array([int(h[k:k+2],16)/255 for k in(1,3,5)])**2.2; r=np.random.default_rng(2)
        def q(p,c):
            nonlocal n; V.append(np.asarray(p)); F.append([n,n+1,n+2,n+3]); C.append(np.tile(c,(4,1))); n+=4
        for b in J['b']:
            P=np.array(b['p'],float)*[1,-1]; P=P[:-1] if np.allclose(P[0],P[-1]) else P; ar=.5*np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1]); P=P if ar>0 else P[::-1]; c=P.mean(0); z0=hs(P[:,0],P[:,1]).min()-O[2]; h=b.get('h',15); lv=max(1,int(b.get('lv') or h/3.1)); st=J['styles'].get(b.get('look'),{}); wall=hx(st.get('wall','#d8cdb8')); up=hx(st.get('upper','#7a4c2c')); base=hx(st.get('base','#6e6a64')); fh=h/lv; P=P-O[:2]; c=c-O[:2]
            for k in range(len(P)):
                a,e=P[k],P[(k+1)%len(P)]; L=np.hypot(*(e-a)); nb=max(1,int(L/3.4)); u=(e-a)/L; nn=np.array([u[1],-u[0]])
                for fl in range(lv):
                    col=base if fl==0 else (up if fl>=lv-2 else wall); zz=z0+fl*fh+(2 if fl else 0)*0; z1=zz+fh; q([[*a,zz-(6 if fl==0 else 0)],[*e,zz-(6 if fl==0 else 0)],[*e,z1],[*a,z1]],col*.9)
                    for j in range(nb):
                        p0=a+u*(L*(j+.22)/nb)+nn*.06; p1=a+u*(L*(j+.78)/nb)+nn*.06; q([[*p0,zz+fh*.28],[*p1,zz+fh*.28],[*p1,zz+fh*.82],[*p0,zz+fh*.82]],np.array([.03,.035,.045])*r.uniform(.6,2.2))
                        if fl and j%2==k%2: q([[*(p0-u*.4+nn*1.1),zz+.05],[*(p1+u*.4+nn*1.1),zz+.05],[*(p1+u*.4+nn*1.1),zz+1.0],[*(p0-u*.4+nn*1.1),zz+1.0]],hx(st.get('bal','#c98b3e'))*.55)
            rh=b.get('rh',3.5) or 1.0; zt=z0+h; E=c+(P-c)*1.07; I=c+(P-c)*.35
            for k in range(len(P)): j=(k+1)%len(P); q([[*E[k],zt-.2],[*E[j],zt-.2],[*I[j],zt+rh],[*I[k],zt+rh]],np.array([.86,.88,.90])); q([[*E[k],zt-.75],[*E[j],zt-.75],[*E[j],zt-.2],[*E[k],zt-.2]],np.array([.07,.05,.04]))
            for k in range(1,len(P)-1,1): q([[*I[0],zt+rh],[*I[k],zt+rh],[*I[k+1],zt+rh],[*I[k+1],zt+rh]],np.array([.86,.88,.90]))
        obj('village',mesh('village',np.concatenate(V),F,[mat('vil',rough=.75,spec=.2,attr='col')],False,attrs={'col':np.concatenate(C)}))
    def riders(s):
        w=s.F.w; R=s.F.R; s0=float(w.r['s0']); s.m=[skier.build(q,k) for k,q in enumerate(skier.STY)]; mt=mat('cloth',rough=.72,spec=.25,attr='col'); mt2=mt
        # (style, time the camera passes, side offset there, own speed, turn wavelength, amplitude)
        P=[(1,6.5,-3.6,8.0,30,1.0),(0,13.5,3.3,9.5,36,1.5),(4,16.5,-4.6,7.0,24,.7),(2,21.8,3.9,9.0,34,1.2),(5,29.5,-3.7,9.8,38,1.5),(3,31.0,-6.0,7.6,26,.8),(6,37.5,4.0,8.6,30,1.2),(1,43.0,-4.0,9.5,34,1.3),(9,52,2.5,11.3,40,1.8),(7,55,-2.0,11.0,36,1.6),(0,60,0.5,11.8,42,2.0)]
        st=[(8,33.6,1,.9),(7,33.75,1,1.9)]        # two friends standing at the left edge
        T=R['t']; s.r=[]
        for k,(sty,tp,d0,v,L,A) in enumerate(P):
            i=np.interp(tp,T,np.arange(len(T))); sp=np.interp(tp,T,R['s']) if tp<T[-1] else R['s'][-1]+(tp-T[-1])*15.8; S=sp+v*(T-tp); mid=np.interp(sp,np.arange(len(w.C)),(w.C[:,6]-w.C[:,7])/2); ph=2*np.pi*(S-sp)/L*1.0; dc=np.interp(tp,T,R['d']) if tp<T[-1] else 0; hw=np.interp(sp,np.arange(len(w.C)),np.minimum(w.C[:,6],w.C[:,7]))
            if tp<T[-1] and abs(d0)<5: sg=np.sign(d0) if abs(d0-dc)>3.4 else (-1 if dc>0 else 1); d0=np.clip(dc+sg*3.7,-hw+.9,hw-.9); print('side',tp,round(float(dc),1),round(float(d0),1))
            D=d0+mid*0+A*np.sin(ph)*np.minimum(1,np.abs(S-sp)/14+.35); lim=np.interp(S,np.arange(len(w.C)),np.minimum(w.C[:,6],w.C[:,7]))-1.0; D=np.clip(D,-lim,lim) if abs(d0)<5 else D; s.add(sty,S,D,ph,mt,v,L,A)
        for sty,tp,sd,o in st:
            sp=np.interp(tp,T,R['s']); wd=np.interp(sp,np.arange(len(w.C)),w.C[:,6]); s.add(sty,np.full(len(T),sp),np.full(len(T),wd-o),None,mt,0,1,0)
        # clearance to the camera
        for k,q in enumerate(s.r): d=np.hypot(q['x']-R['x'],q['y']-R['y']); print('rider',k,'closest %.1f m at %.1f s'%(d.min(),T[d.argmin()]))
    def add(s,sty,S,D,ph,mt,v,L,A):
        w=s.F.w; ok=(S>2)&(S<len(w.C)-3); x,y,_,_=snow.at(w,np.clip(S,2,len(w.C)-3),D); T=s.F.R['t']
        z=snow.z_at(w,x,y,.35); m=s.m[sty]; o=obj('rider',mesh('rider',m['V'],m['F'],[mt],True,attrs={'col':m['C']})); s.r.append(dict(o=o,m=m,x=x,y=y,z=z,ok=ok,ph=ph,v=v,L=L,A=A,seed=len(s.r)))
    def frame(s,f,i):
        T=s.F.R['t']
        for q in s.r:
            o=q['o']; d=math.hypot(q['x'][i]-s.F.R['x'][i],q['y'][i]-s.F.R['y'][i]); vis=bool(q['ok'][i] and d<420); o.hide_render=not vis
            if not vis: continue
            if q['ph'] is None:
                dx,dy=s.F.R['x'][i]-q['x'][i],s.F.R['y'][i]-q['y'][i]; yaw=[2.3,-.9][q['seed']%2]+math.atan2(s.F.w.C[600,2],s.F.w.C[600,3]); V=skier.pose(q['m'],.0,-.35,0,arm=.05*math.sin(T[i]*.8+q['seed']),look=.3*math.sin(T[i]*.5+q['seed']),t=T[i])
            else:
                k=2; vx,vy=q['x'][i+k]-q['x'][i-k],q['y'][i+k]-q['y'][i-k]; yaw=math.atan2(vx,vy); K=(2*math.pi/q['L'])**2*q['A']; tr=math.sin(q['ph'][i]); ln=math.atan(K*q['v']**2/9.81)*1.15*tr  # d=+A sin: at left extreme turning right
                V=skier.pose(q['m'],tr*.9,.35+.45*abs(tr)+.08*math.sin(T[i]*9+q['seed']),ln,arm=.55*math.cos(q['ph'][i]),t=T[i]*3+q['seed'])
            # stand on the slope
            e=.6; g=snow.z_at(s.F.w,[q['x'][i]+e*math.sin(yaw),q['x'][i]-e*math.sin(yaw)],[q['y'][i]+e*math.cos(yaw),q['y'][i]-e*math.cos(yaw)],.3); V=V@rot([1,0,0],math.atan2(g[0]-g[1],2*e)).T@rotz(-yaw).T
            o.data.vertices.foreach_set('co',V.astype(np.float32).ravel()); o.data.update(); 
            for h in(0,2): o.location=(q['x'][i+h]-O[0],q['y'][i+h]-O[1],q['z'][i+h]-O[2]-.012); o.keyframe_insert('location',frame=f+h/SUB)
