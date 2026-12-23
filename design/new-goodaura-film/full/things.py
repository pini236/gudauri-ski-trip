"""Lifts, stations, hotels and the small stuff beside the run."""
import zlib
from people import *
from world import *
SNOWM=None
def snowm():
    return M('snowcap',(.87,.89,.92),r=.85,spec=.1,bump=(5.,.05))
GREY=lambda:M('steel',(.33,.35,.37),r=.45,spec=.5,noise=1.5)
DARK=lambda:M('darksteel',(.06,.065,.07),r=.45,spec=.5)
RED=lambda:M('padred',lin('#b3242c'),r=.7)
def tower(x,y,z,yaw,h=10.5,gond=False):
    """yaw: direction of the line"""
    B=Build();n=16;B.tube([(0,0,-1.5),(0,0,h*.5),(0,0,h)],np.array([.36,.31,.26]),GREY(),n)
    B.tube([(0,0,-1),(0,0,1.7)],.50,RED(),n);B.tube([(0,0,1.7),(0,0,1.78)],.52,snowm(),n)
    W=5.6 if not gond else 6.2;B.box((0,0,h+.05),(W,.34,.36),GREY());B.box((0,0,h+.95),(.16,.16,1.6),GREY());B.box((0,0,h+1.7),(2.6,.12,.12),GREY())
    for sg in(-1,1):
        X=sg*W/2;B.box((X,0,h-.05),(.16,4.6,.30),DARK());B.box((X-sg*.75,0,h+.22),(.65,4.4,.05),GREY())
        for q in(-1,1):B.box((X-sg*1.08,q*1.1,h+.75),(.035,2.2,.035),GREY());B.box((X-sg*1.08,q*2.15,h+.48),(.035,.035,.55),GREY());B.box((X-sg*1.08,0,h+.48),(.035,.035,.55),GREY())
        B.box((X-sg*.75,0,h+.27),(.6,4.2,.08),snowm())
        for q in np.linspace(-2.,2.,8):B.tube([(X+sg*.10,q,h+.12),(X+sg*.22,q,h+.12)],.21,DARK(),12)
        B.tube([(X-sg*.3,.0,h),(sg*.2,0,h-1.3)],.08,GREY())
    for q in np.arange(2.2,h-.4,.33):B.box((0,-.42,q),(.38,.03,.03),GREY())
    for q in(-.19,.19):B.box((q,-.42,h/2+1),(.03,.03,h-2.2),GREY())
    B.box((.0,-.44,3.1),(.5,.03,.5),M('sign',(.8,.8,.78)))
    o=B.obj('tower');o.location=(x,y,z);o.rotation_euler=(0,0,-yaw);return o,W/2+.16
def chair(people=0,rng=None,bubble=False):
    """six seat chair, hangs from (0,0,0), faces +y"""
    B=Build();s=DARK();B.tube([(0,0,.05),(0,.0,-.35),(0,-.30,-.95),(0,-.42,-1.9),(0,-.30,-2.55)],.045,GREY());B.box((0,0,0),(.16,.55,.20),GREY())
    B.box((0,-.32,-2.5),(3.1,.07,.07),s);W=3.05
    for i in range(6):
        x=(i-2.5)*.51;B.box((x,-.05,-3.02),(.47,.50,.09),M('seat',(.03,.03,.035),r=.7));B.box((x,-.33,-2.72),(.47,.09,.62),M('seat',(.03,.03,.035),r=.7))
    B.tube([(-W/2,-.38,-2.45),(W/2,-.38,-2.45)],.035,GREY());B.tube([(-W/2,.18,-3.08),(W/2,.18,-3.08)],.03,GREY())
    for sg in(-1,1):B.tube([(sg*W/2,-.38,-2.45),(sg*W/2,-.38,-3.1),(sg*W/2,.2,-3.1)],.03,GREY());B.tube([(sg*W/2,-.35,-2.5),(sg*W/2,.35,-2.62),(sg*W/2,.42,-3.2),(sg*W/2*.8,.55,-3.55)],.022,GREY())
    B.tube([(-W/2,.42,-2.72),(W/2,.42,-2.72)],.022,GREY());B.tube([(-W/2*.8,.55,-3.55),(W/2*.8,.55,-3.55)],.022,GREY())
    # wind shield folded back over the seat
    t=np.linspace(-.25,1.45,9);yy=-.45-.62*np.sin(t);zz=-2.65+.75*(1-np.cos(t))+.25*t;g=M('bubble',(.03,.045,.07),r=.1,spec=.8,alpha=.72)
    v=np.array([(x,a,b) for a,b in zip(yy,zz) for x in np.linspace(-1.5,1.5,6)]);B.add(v,grid_faces(9,6),g)
    o=B.obj('chair',coll=False)
    parts=[o.data]
    if people:
        rng=rng or np.random.default_rng(1);st_=np.sort(rng.choice(6,people,replace=False))
        for q in st_:
            c=PAL[rng.integers(len(PAL))];p=person(sitting(),dict(c,poles=False),.035,int(q),'ski','sit',False,hood=False);parts.append((p.data,((q-2.5)*.51,-.12,-3.02)))
    return parts
PAL=[dict(jacket=lin(a),pants=lin(b),helmet=lin(c),glove=(.02,.02,.02)) for a,b,c in (('#17191f','#121318','#17171a'),('#c22a2c','#1b1c22','#202024'),('#1d3f86','#17181d','#e2e2e0'),('#2a8fb5','#c7cf2b','#1a1a1c'),('#5b5f63','#2a2b2f','#1b1b1e'),('#d79aa0','#15161b','#e8e6e2'),('#20402f','#1b1b1c','#1c1c1f'),('#d8d7d2','#1c1d22','#111114'),('#101218','#c99a1f','#17171a'),('#7a2230','#22242a','#dcdcda'),('#26437c','#c9a31c','#1b1b20'),('#0f1013','#0f1013','#0f1013'))]
def link(data,loc=(0,0,0),yaw=0.,parent=None,name='i',rot=None):
    o=bpy.data.objects.new(name,data);bpy.context.scene.collection.objects.link(o);o.location=loc;o.rotation_euler=rot or (0,0,-yaw)
    if parent:o.parent=parent
    return o
def cabin(col='#8d2027'):
    B=Build();c=M('cab',lin(col),r=.3,spec=.6);g=M('glass',(.012,.016,.022),r=.05,spec=1.)
    B.tube([(0,0,.05),(0,0,-.5),(0,.0,-1.35)],.05,GREY());B.box((0,0,0),(.18,.6,.22),GREY());B.box((0,0,-1.42),(1.2,1.3,.10),DARK())
    t=np.arange(20)/20*2*np.pi;sx=np.sign(np.cos(t))*abs(np.cos(t))**.45;sy=np.sign(np.sin(t))*abs(np.sin(t))**.45
    prof=[(-1.48,.70),(-1.58,.92),(-1.75,1.0),(-2.05,1.04),(-2.75,1.06),(-3.10,1.02),(-3.38,.93),(-3.5,.75)];V=np.array([(sx[i]*r*.98,sy[i]*r*1.02,z) for z,r in prof for i in range(20)]);F=grid_faces(8,20,True)
    for k in range(7):B.add(V,F[k*20:(k+1)*20],g if k in(2,3) else c)
    B.poly(V[:20],snowm());B.poly(V[-20:],DARK())
    for sx_ in(-1,1):
        for sy_ in(-1,1):B.box((sx_*.98,sy_*1.0,-2.4),(.12,.12,1.),c)
        B.box((sx_*1.12,0,-3.0),(.12,1.1,.3),DARK())
    return B.obj('cabin',coll=False).data
class Line:
    """a ropeway: towers at given points, two ropes, carriers that move"""
    def __init__(s,pts,zg,hts,half,speed,gap):
        s.p=np.array(pts,float);s.z=np.array(zg)+np.array(hts);d=s.p[-1]-s.p[0];s.u=d/np.linalg.norm(d);s.r=np.array([s.u[1],-s.u[0]]);s.yaw=math.atan2(*s.u)
        s.l=(s.p-s.p[0])@s.u;s.half=half;s.v=speed;s.gap=gap
    def z_(s,l):
        i=np.clip(np.searchsorted(s.l,l)-1,0,len(s.l)-2);a,b=s.l[i],s.l[i+1];t=(l-a)/(b-a);return s.z[i]*(1-t)+s.z[i+1]*t-4*t*(1-t)*(b-a)**2*.00022
    def pos(s,l,side):q=s.p[0]+s.u*l+s.r*side*s.half;return np.array([q[0],q[1],s.z_(l)])
    def ropes(s):
        B=Build();l=np.linspace(s.l[0],s.l[-1],int((s.l[-1]-s.l[0])/8)+2)
        for sd_ in(-1,1):B.tube([s.pos(q,sd_) for q in l],.034,DARK(),5)
        B.tube([s.pos(q,0)+[0,0,1.3] for q in l],.02,DARK(),4);return B.obj('ropes',True)
    def carriers(s,near,R,t=0.):
        """list of (place at t=0, side, number) of those near the point at time t; side +1 goes up on the right, -1 comes down"""
        out=[];L=s.l[-1]-s.l[0]
        for sd_ in(1,-1):
            for k in range(int(L/s.gap)):
                l=(k*(L/int(L/s.gap))+(0 if sd_>0 else s.gap*.43))%L;q=s.pos(s.l[0]+(l+sd_*s.v*t)%L,sd_)
                if np.hypot(*(q[:2]-near))<R:out.append((l,sd_,k))
        return out
# ------------------------------------------------------------ hotels
GLASS=lambda:M('win',(.010,.013,.018),r=.04,spec=1.)
DK=.52
def facade(B,a,b,z0,floors,fh,st,rng,style):
    L=np.hypot(*(b-a));t=(b-a)/L;o=np.array([t[1],-t[0]]);wm=[M('wall',tuple(np.array(lin(st[k]))*DK),r=.85,noise=1.2,spec=.2) for k in('base','wall','upper')]
    fr=M('frame',(.55,.54,.52) if style=='chalet' else (.05,.05,.055),r=.5);bal=M('bal',tuple(np.array(lin('#6a5a3a' if style=='louver' else st['bal']))*(1 if style=='louver' else .6)),r=.7,noise=3.)
    P=lambda u,w,z:np.array([*(a+t*u+o*w),z])
    if L<1.2:B.add([P(0,0,z0-3),P(L,0,z0-3),P(L,0,z0+floors*fh),P(0,0,z0+floors*fh)],[[0,1,2,3]],wm[1]);return
    n=max(1,int(round(L/3.3)));w=L/n;B.add([P(0,0,z0-4),P(L,0,z0-4),P(L,0,z0),P(0,0,z0)],[[0,1,2,3]],wm[0])
    for f in range(floors):
        m=wm[0] if f==0 else wm[2] if f>=floors-max(1,floors//3) else wm[1]
        for i in range(n):
            u=i*w;z=z0+f*fh;door=style!='plain' and (i+f*0)%2==0 and f>0
            x0,x1=u+w*(.22 if door else .27),u+w*(.78 if door else .73);y0,y1=z+(.12 if door else .85),z+fh*.82
            if style=='louver':x0,x1,y0,y1=u+w*.14,u+w*.60,z+.25,z+fh*.86
            if style=='plain' and f>0:B.add([P(u,0,z),P(u+w,0,z),P(u+w,0,z+fh),P(u,0,z+fh)],[[0,1,2,3]],m);continue
            v=[P(u,0,z),P(u+w,0,z),P(u+w,0,z+fh),P(u,0,z+fh),P(x0,0,y0),P(x1,0,y0),P(x1,0,y1),P(x0,0,y1)]+[P(x0,-.22,y0),P(x1,-.22,y0),P(x1,-.22,y1),P(x0,-.22,y1)]
            B.add(v,[[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7],[4,5,9,8],[5,6,10,9],[6,7,11,10],[7,4,8,11]],m)
            j=rng.normal(0,.012,3);B.add([P(x0,-.2+j[0],y0),P(x1,-.2+j[1],y0),P(x1,-.2+j[2],y1),P(x0,-.2,y1)],[[0,1,2,3]],GLASS() if rng.random()>.13 else M('curtain',(.11,.10,.09),r=.5,spec=.8))
            xm=(x0+x1)/2;ya=math.atan2(t[1],t[0]);B.box(P(xm,-.17,(y0+y1)/2),(.06,.05,y1-y0),fr,ya)
            if style=='louver':
                for q in np.linspace(u+w*.66,u+w*1.0,5):B.box(P(q,.10,z+fh/2),(.07,.22,fh),bal,ya)
                B.box(P(u+w/2,.05,z+fh-.1),(w,.14,.16),wm[0],ya)
            elif door and rng.random()<.8:
                B.box(P(u+w/2,.65,z+.02),(w*.86,1.3,.14),wm[0],ya);B.box(P(u+w/2,1.27,z+1.05),(w*.86,.06,.07),bal,ya)
                for q in np.linspace(u+w*.08,u+w*.92,9):B.box(P(q,1.27,z+.55),(.07 if style=='chalet' else .03,.04,1.),bal,ya)
                B.box(P(u+w/2,1.27,z+1.12),(w*.86,.12,.07),snowm(),ya)
def building(b,st,xy,zg,rng):
    P=np.array(xy,float)
    if .5*np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1])<0:P=P[::-1]
    B=Build();H=b['h'];fl=max(1,int(b.get('lv') or round(H/3.1)));fh=H/fl;n=len(P);style=st['facade']
    for i in range(n):facade(B,P[i],P[(i+1)%n],zg,fl,fh,st,rng,style)
    e1=np.roll(P,-1,0)-P;e1/=np.linalg.norm(e1,axis=1,keepdims=True);e0=np.roll(e1,1,0);no=np.c_[e1[:,1],-e1[:,0]];np_=np.roll(no,1,0);bi=no+np_;bi/=np.maximum((bi*no).sum(1,keepdims=True),.35)
    z=zg+H;sn=snowm();ev=M('eave',lin(st['eave']),r=.7)
    if st['roof']=='flat':
        B.prism(P+bi*.15,z,z+.7,ev);B.prism(P-bi*.10,z+.55,z+.95,sn)
        c=P.mean(0)
        for q in range(max(2,int(b['h']/3))):
            i=rng.integers(n);p=P[i]*.55+P[(i+1)%n]*.2+c*.25;B.box((*p,z+1.5),(rng.uniform(1.2,3.5),rng.uniform(1.2,2.5),rng.uniform(1.,2.)),M('unit',(.12,.12,.13),r=.5));B.box((*p,z+2.6),(2,1.4,.25),sn)
    else:
        rh=max(b.get('rh') or 3.5,3.);O=P+bi*.9;I=P-bi*min(5.,.36*min(np.linalg.norm(np.roll(P,-1,0)-P,axis=1).max(),16));i=np.arange(n);j=(i+1)%n
        B.prism(O,z-.25,z+.05,ev);v=np.r_[np.c_[O,np.full(n,z+.05)],np.c_[O,np.full(n,z+.42)],np.c_[I,np.full(n,z+rh)]]
        B.add(v,np.r_[np.c_[i,j,j+n,i+n],np.c_[i+n,j+n,j+2*n,i+2*n]],sn);B.poly(np.c_[I,np.full(n,z+rh)],sn)
        wd=M('wall',tuple(np.array(lin(st['upper']))*DK),r=.85,noise=1.2,spec=.2)
        for k in range(n):       # gabled dormers
            a,b_=P[k],P[(k+1)%n];L=np.hypot(*(b_-a));t=(b_-a)/L;o=np.array([t[1],-t[0]])
            for u in np.arange(5.5,L-3,8.5):
                w_=2.6 if (u//8.5)%2 else 3.4;g=lambda du,ow,zz:np.array([*(a+t*(u+du)+o*ow),zz]);h1=1.7;h2=h1+w_*.72
                v=[g(-w_,.35,z),g(w_,.35,z),g(w_,.35,z+h1),g(0,.35,z+h2),g(-w_,.35,z+h1)];B.add(v,[[0,1,2,3,4]],wd)
                B.add([g(-w_,.35,z),g(-w_,-6,z),g(-w_,-6,z+h1),g(-w_,.35,z+h1),g(w_,.35,z),g(w_,-6,z),g(w_,-6,z+h1),g(w_,.35,z+h1)],[[0,1,2,3],[4,5,6,7]],wd)
                for sg in(-1,1):
                    e=w_+.6;q=[g(0,.95,z+h2+.05),g(sg*e,.95,z+h1-.45),g(sg*e,-7,z+h1-.45),g(0,-7,z+h2+.05)];q2=[x+[0,0,.38] for x in q];B.add(q+q2,[[0,1,5,4],[1,2,6,5],[2,3,7,6]],sn);B.add(q2,[[0,1,2,3]],sn);B.add([x-[0,0,.02] for x in q],[[0,1,2,3]],ev)
                    B.add([g(0,.97,z+h2+.03),g(sg*e,.97,z+h1-.47),g(sg*e,.97,z+h1-.80),g(0,.97,z+h2-.32)],[[0,1,2,3]],ev)
                B.add([g(-.8,.37,z+.5),g(.8,.37,z+.5),g(.8,.37,z+h1+.5),g(-.8,.37,z+h1+.5)],[[0,1,2,3]],GLASS())
                B.box(g(0,.75,z+.1),(2.2,.8,.12),ev,math.atan2(t[1],t[0]))
        for q in range(3):
            k=rng.integers(n);p=I[k]*.6+I[(k+1)%n]*.4;B.box((*p,z+rh+.6),(.9,.7,2.4),wd);B.box((*p,z+rh+1.9),(1.2,1.,.25),sn)
    return B.obj('hotel')
def village(near,R):
    j=json.load(open(R_+'buildings.json'));rng=np.random.default_rng(4)
    for b in j['b']:
        p=np.array(b['p']);la=42.51-p[:,1]/111320.;lo=44.495+p[:,0]/(111320*math.cos(math.radians(42.51)));x,y=xy(la,lo)
        if np.hypot(x.mean()-near[0],y.mean()-near[1])>R or b['look']=='station':continue
        building(b,j['styles'][b['look']],np.c_[x,y],float(np.min(shaped(x,y))),np.random.default_rng(zlib.crc32(str(b['id']).encode())))
R_=R
def pole(x,y,z,h=2.1,lean=0.):
    B=Build();Y=M('py',lin('#c9cf1e'),r=.5);K=DARK()
    for i in range(6):B.tube([(0,0,h*i/6),(0,0,h*(i+1)/6)],.026,(K,Y)[i%2] if i<5 else Y,8)
    o=B.obj('pole',True);o.location=(x,y,z-.15);o.rotation_euler=(lean,lean*.6,0);return o
def terrace(place):
    """cafe tables; place(u,v)->xyz (u along the run, v away from it)"""
    rng=np.random.default_rng(3);B=Build();C=Build();k=M('wire',(.018,.018,.02),r=.5)
    for sg in(-1,1):
        C.tube([(sg*.27,-.24,0),(sg*.27,-.26,.65),(sg*.25,-.30,.88)],.016,k,6);C.tube([(sg*.27,.25,0),(sg*.27,.25,.65),(sg*.27,-.26,.67)],.016,k,6)
    for q in np.linspace(-.24,.24,11):C.box((q,-.29,.68),(.022,.015,.42),k)
    for q in np.linspace(-.22,.24,9):C.box((0,q,.44),(.52,.03,.015),k)
    C.box((0,-.30,.89),(.52,.03,.04),k);cd=C.obj('chairs',coll=False).data
    T=Build();T.box((0,0,.73),(.75,.75,.035),k);T.tube([(0,0,0),(0,0,.72)],.035,k);T.box((0,0,.02),(.45,.45,.03),k);T.box((0,0,.765),(.72,.72,.04),snowm());td=T.obj('table',coll=False).data
    G=Build();G.box((0,0,.73),(1.8,.8,.05),M('green',lin('#86a81f'),r=.5));G.box((0,0,.36),(.1,.6,.7),k);gd=G.obj('gt',coll=False).data
    for i in range(7):
        for j in range(3):
            u,v=i*2.35+rng.uniform(-.3,.3),j*2.5+rng.uniform(-.3,.3);link(gd if (i*3+j)%5==1 else td,place(u,v),rng.uniform(0,3))
            for a in rng.permutation(4)[:rng.integers(2,5)]:
                an=a*math.pi/2+rng.uniform(-.25,.25);link(cd,place(u+.72*math.sin(an),v+.72*math.cos(an)),rot=(0,0,rng.uniform(-.3,.3)+an))
    b=Build();b.box((0,0,.85),(.75,.08,1.6),M('board',(.02,.02,.02),r=.6));b.box((0,.045,1.32),(.55,.01,.18),M('chalk',(.5,.5,.48)))
    for q in range(9):b.box((-.08,.045,1.1-q*.09),(.45-.12*(q%3),.01,.022),M('chalk',(.5,.5,.48)))
    b.box((.62,0,.45),(.32,.32,.9),k);o=b.obj('board');return o
def kikilo(sx,yaw,z):
    """lower Kikilo station: white framed black glazed box over an open platform"""
    B=Build();w=M('stw',(.72,.71,.68),r=.6,noise=.6);k=M('pv',(.010,.012,.016),r=.12,spec=.9);d=M('hall',(.05,.05,.055),r=.8);s=snowm();b=M('beige',lin('#c9c3b2'),r=.8)
    L=27.;D=11.
    B.box((0,0,6.1),(L,D,3.9),w);B.box((0,-D/2-.03,6.1),(L-.9,.12,3.2),k)
    for q in np.linspace(-L/2+.45,L/2-.45,14):B.box((q,-D/2-.10,6.1),(.05,.05,3.2),DARK())
    B.box((0,-D/2-.10,6.1),(L-.9,.05,.05),DARK());B.box((0,0,8.25),(L+.5,D+.5,.5),s);B.box((0,1.,2.1),(L-3,D-4,4.2),d)
    for q in np.linspace(-L/2+1.5,L/2-1.5,6):B.box((q,-D/2+.8,2.),(.45,.45,4.3),w)
    B.box((L*.28,-D/2-.5,1.6),(9,1.2,3.2),b);B.box((L*.28,-D/2-.9,3.4),(9.6,2.4,.5),s)
    B.box((-8.5,-D/2-6.,.65),(5.2,3.6,5.3),b);B.box((-8.5,-D/2-6.,3.6),(5.9,4.3,.75),s);B.box((-7.,-D/2-7.82,1.2),(1.0,.06,2.1),w);B.box((-9.6,-D/2-7.82,2.5),(.9,.05,.3),DARK())
    # tall white shed behind with a long snowed roof
    v=[(-L/2-1,D/2+1,-5),(-L/2-1,D/2+20,-5),(-L/2-1,D/2+20,4.),(-L/2-1,D/2+1,9.5)];v2=[(L/2-6,*p[1:]) for p in v];B.add(v+v2,[[0,1,2,3],[4,7,6,5],[0,3,7,4],[1,5,6,2]],w);B.add([np.array(p)+[0,0,.4] for p in(v[3],v[2],v2[2],v2[3])],[[0,1,2,3]],s)
    for q in np.linspace(-L/2-3,-L/2+6,16):B.box((q,-D/2-3.,.6),(.04,.04,1.1),M('orange',lin('#c4452a'),r=.6))
    for zz in(.3,.7,1.12):B.box((-L/2+1.5,-D/2-3.,zz),(9.2,.03,.05),M('orange',lin('#c4452a'),r=.6))
    o=B.obj('kikilo');o.location=(*sx,z);o.rotation_euler=(0,0,-yaw);return o
def cabin_blue():
    B=Build();c=M('blue',lin('#1c55a8'),r=.5,noise=2.);B.box((0,0,1.3),(6.2,2.5,2.6),c)
    for q in np.arange(-3,3.05,.28):B.box((q,-1.27,1.3),(.06,.05,2.5),c)
    B.box((0,0,2.72),(6.7,3.1,.16),M('pink',lin('#c0566b'),r=.6));B.box((0,.2,2.88),(6.4,2.6,.22),snowm());B.box((.6,-1.30,1.55),(1.1,.05,.9),M('frame',(.6,.6,.58)));B.box((.6,-1.33,1.55),(.95,.05,.75),GLASS());return B.obj('blue')
def kiosk():
    B=Build();B.box((0,0,1.35),(5.4,3.6,2.7),M('khut',(.045,.042,.042),r=.7));B.box((0,0,2.95),(6.4,4.6,.35),snowm());B.box((0,0,2.72),(6.3,4.5,.12),M('stw',(.72,.71,.68),r=.6,noise=.6))
    for q in(-1.6,0,1.6):
        B.box((q,-1.83,1.6),(1.35,.06,1.3),M('frame',(.6,.6,.58)));B.box((q,-1.86,1.6),(1.2,.06,1.15),GLASS())
        B.box((2.73,q*.65,1.6),(.06,.95,1.3),GLASS())
    return B.obj('kiosk')
def base_station():
    """New Goodaura base: timber lined canopy, black curved cover, white shed"""
    B=Build();wd=M('timber',lin('#7a4a28'),r=.6,noise=3.);k=M('cover',(.014,.015,.018),r=.35,spec=.6);s=snowm();w=M('stw',(.72,.71,.68),r=.6,noise=.6)
    L=24.;D=11.;t=np.linspace(0,math.pi,12);pr=[(math.cos(a)*D*.56,5.6+math.sin(a)*2.9) for a in t]
    v=np.array([(x,y,z) for x in np.linspace(-L/2,L/2,13) for y,z in pr]);B.add(v,grid_faces(13,12),k);B.add(v[:12],[list(range(12))],k);B.add(v[-12:],[list(range(12))],k)
    v2=v[:, :]*[1,.86,1]+[0,0,.55];v2=v2.reshape(13,12,3)[:,3:9].reshape(-1,3);B.add(v2,grid_faces(13,6),s)
    for x in np.linspace(-L/2+.6,L/2-.6,14):B.tube([(x,y*1.012,z+.03) for y,z in pr],.05,DARK(),4)
    B.box((0,0,5.35),(L+3,D+4.5,.5),wd);B.box((0,0,5.68),(L+3.2,D+4.7,.22),s)
    for x in np.linspace(-L/2,L/2,6):
        for y in(-D/2-1,D/2+1):B.box((x,y,2.5),(.4,.4,5.2),wd)
    B.box((0,1.5,2.4),(L-4,D-4,4.8),M('hall',(.05,.05,.055),r=.8));B.box((-3,-D/2+3.4,1.7),(6,.1,2.6),GLASS())
    for y in np.linspace(-3.4,5.4,9):B.box((L/2-1.97,y,2.4),(.05,.06,4.8),DARK())
    B.box((L/2-1.96,-1.2,2.),(.05,2.6,2.2),GLASS());B.box((L/2-1.96,3.4,1.2),(.05,1.2,2.3),M('door',(.35,.05,.05),r=.5));B.box((L/2+.03,0,7.0),(.04,3.6,.9),M('stw',(.72,.71,.68),r=.6,noise=.6))
    for y in np.linspace(-D*.5,D*.5,9):B.box((L/2+.03,y,5.6+.5*math.sqrt(max(0,1-(y/(D*.56))**2))*2.8),(.05,.06,math.sqrt(max(0,1-(y/(D*.56))**2))*2.8),DARK())
    B.box((-L/2-9,3,3.8),(14,12,7.6),w)
    v=[(-L/2-16.3,-3.4,7.5),(-L/2-1.7,-3.4,7.5),(-L/2-1.7,9.4,7.5),(-L/2-16.3,9.4,7.5),(-L/2-16.3,3,10.),(-L/2-1.7,3,10.)];B.add(v,[[0,1,5,4],[2,3,4,5]],s);B.add(v,[[0,4,3],[1,2,5]],w);return B.obj('base')
def fence(pts,col='#2f7fc0',h=1.3,net=True):
    B=Build();m=M('net',lin(col),r=.7,alpha=.55) if net else None
    for i,p in enumerate(pts):
        B.tube([p,np.array(p)+[0,0,h+.25]],.03,M('post',lin(col) if not net else (.03,.05,.12),r=.5),6)
        if i and net:
            q=pts[i-1];B.add([q,p,np.array(p)+[0,0,h],np.array(q)+[0,0,h*.93]],[[0,1,2,3]],m)
    return B.obj('fence')
def snowmobile():
    B=Build();k=M('dark',(.012,.012,.014),r=.35,spec=.5);B.box((0,-.2,.35),(.5,2.,.45),k);B.box((0,.55,.62),(.7,1.1,.45),M('smob',(.10,.10,.11),r=.3,spec=.6));B.box((0,-.5,.75),(.4,1.1,.2),k)
    for sg in(-1,1):B.box((sg*.45,1.1,.08),(.13,1.1,.05),k);B.tube([(sg*.45,1.1,.1),(sg*.2,.8,.5)],.03,GREY())
    B.box((0,1.0,1.1),(.55,.04,.45),GLASS());B.tube([(-.35,.35,1.05),(.35,.35,1.05)],.02,k);return B.obj('smob')
