"""Skiers and snowboarders from signed distances: every garment is its own closed surface."""
from bl import *
import numba as nb
from skimage.measure import marching_cubes
from snow import n2,f2
@nb.njit(cache=True,parallel=True)
def field(nx,ny,nz,o,h,P,k,fold,seed):
    """P rows: ax ay az bx by bz ra rb sx(ellipse squash across x) """
    F=np.empty((nx,ny,nz),np.float32)
    for i in nb.prange(nx):
        x=o[0]+i*h
        for j in range(ny):
            y=o[1]+j*h
            for l in range(nz):
                z=o[2]+l*h;d=9.
                for q in range(P.shape[0]):
                    p=P[q];ax,ay,az=p[3]-p[0],p[4]-p[1],p[5]-p[2];L=ax*ax+ay*ay+az*az
                    t=0. if L<1e-9 else min(max(((x-p[0])*ax+(y-p[1])*ay+(z-p[2])*az)/L,0.),1.)
                    r=p[6]+(p[7]-p[6])*t
                    e=math.sqrt((x-p[0]-ax*t)**2+(y-p[1]-ay*t)**2+(z-p[2]-az*t)**2)-r
                    if d>8:d=e
                    else:
                        w=max(k-abs(d-e),0.)/k;d=min(d,e)-w*w*k*.25
                if fold>0 and abs(d)<.05:
                    a=abs(n2((x+y*.6)*6.+1.3*n2(z*9.,x*4.,seed+5),z*13.+2.*n2(x*7.,y*7.,seed),seed))
                    b=n2((x-y)*17.,z*21.,seed+9);d+=fold*(a*1.5-.45)+fold*.25*b
                F[i,j,l]=d
    return F
def surf(P,k,h,fold=0.,seed=0,carve=None):
    P=np.array(P,float);r=np.maximum(P[:,6],P[:,7])[:,None]+.05
    lo=np.minimum(P[:,:3],P[:,3:6])-r;hi=np.maximum(P[:,:3],P[:,3:6])+r;lo=lo.min(0);hi=hi.max(0)
    n=np.ceil((hi-lo)/h).astype(int)+1;F=field(*n,lo,h,P,k,fold,seed)
    if carve is not None:
        g=np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*h for i in range(3)],indexing='ij'),-1);F=np.maximum(F,carve(g).astype(np.float32))
    v,f,_,_=marching_cubes(F,0.);return v*h+lo,f[:,::-1]
def unit(v):return v/np.linalg.norm(v)
def joints(c=.35,lean=0.,w=.13,tw=0.,arm=(.25,.25),reach=(.32,.32),fwd=.28,stag=.0,head=0.,drop=(0.,0.)):
    """c crouch, lean sideways (rad, + = right), w half stance, arm spread, reach forward, fwd torso pitch"""
    J={}
    sh=.10+.32*c;th=.12+.75*c
    for i,sg in enumerate((-1,1)):
        q=sg*stag;a=np.array([sg*w,-.05+q,.17]);k=a+.43*np.array([sg*.05,math.sin(sh),math.cos(sh)]);hp=k+.45*np.array([-sg*.05,-math.sin(th),math.cos(th)])
        J['a%d'%i]=a;J['k%d'%i]=k;J['h%d'%i]=hp
    m=(J['h0']+J['h1'])/2;J['pel']=m
    for i,sg in enumerate((-1,1)):J['h%d'%i]=m+np.array([sg*.095,0,0])
    up=np.array([0,math.sin(fwd),math.cos(fwd)]);J['up']=up;ch=m+up*.40;J['ch']=ch;J['nk']=ch+up*.17+np.array([0,.01,0]);J['hd']=J['nk']+np.array([math.sin(head)*.02,.055,.155])
    ct,st_=math.cos(tw),math.sin(tw)
    for i,sg in enumerate((-1,1)):
        s=ch+up*.09+np.array([sg*.19*ct,sg*.19*st_,0]);e=s+.29*unit(np.array([sg*arm[i],reach[i]*.35-.12,-.9]));hn=e+.27*unit(np.array([sg*arm[i]*.25,reach[i]*2.1+.05,-.42-drop[i]]))
        J['s%d'%i]=s;J['e%d'%i]=e;J['w%d'%i]=hn
    if lean:
        rot=lambda q,a:np.array([q[0]*math.cos(a)+q[2]*math.sin(a),q[1],q[2]*math.cos(a)-q[0]*math.sin(a)])
        m2=rot(J['pel'],lean);m2[2]-=.02
        for k_ in ('ch','nk','hd','s0','e0','w0','s1','e1','w1'):J[k_]=m2+rot(J[k_]-m,lean*.35)
        J['pel']=m2;J['up']=rot(J['up'],lean*.35)
        for i,sg in enumerate((-1,1)):
            h_=m2+rot(np.array([sg*.088,0,0]),lean*.5);a_=J['a%d'%i].copy();a_[2]=.17-.05*abs(math.sin(lean));a_[1]+=.10*(sg*lean>0)
            v=a_-h_;L=np.linalg.norm(v);l1=l2=max(.44,L/2+.004);u_=v/L;hh_=math.sqrt(max(l1*l1-(L/2)**2,0));f_=np.array([0,1.,0]);f_=f_-u_*(f_@u_);f_/=np.linalg.norm(f_)
            J['h%d'%i]=h_;J['k%d'%i]=h_+u_*L/2+f_*hh_;J['a%d'%i]=a_
    return J
def sitting():
    J=joints(0.,0,.11,fwd=-.08,arm=(.12,.12),reach=(.5,.5));J={k:v.copy() for k,v in J.items()};p=np.array([0,0,.12])
    d=p-J['pel']
    for k in ('pel','ch','nk','hd','s0','e0','w0','s1','e1','w1'):J[k]=J[k]+d
    for i,sg in enumerate((-1,1)):
        J['h%d'%i]=p+np.array([sg*.095,0,0]);J['k%d'%i]=p+np.array([sg*.11,.44,.02]);J['a%d'%i]=p+np.array([sg*.11,.52,-.40])
    return J
def P_(a,b,ra,rb):return [*a,*b,ra,rb]
class Mats:
    """shared material cache"""
    def __init__(s):s.c={}
    def __call__(s,name,col,**k):
        q=(name,tuple(np.round(col,3)))
        if q not in s.c:s.c[q]=flat(name,col,**k)
        return s.c[q]
M=Mats()
def cloth(c):return M('cloth',c,r=.78,spec=.25,noise=38.,bump=(55.,.004))
def person(J,look,h=.016,seed=1,kind='ski',name='p',coll=True,hood=True):
    """look: jacket, yoke (or None), pants, helmet, glove, gear colours"""
    vs,fs,mi=[],[],[];mats=[];off=0
    def add(v,f,m):
        nonlocal off
        if m not in mats:mats.append(m)
        vs.append(v);fs.append(f+off);mi.append(np.full(len(f),mats.index(m)));off+=len(v)
    # trousers
    p=[P_(J['h0'],J['h1'],.135,.135),P_(J['pel']+[0,-.03,.02],J['pel']+J['up']*.12,.14,.13)]
    for i in (0,1):p+=[P_(J['h%d'%i],J['k%d'%i],.118,.092),P_(J['k%d'%i],J['a%d'%i]+(J['k%d'%i]-J['a%d'%i])*.06,.092,.098)]
    v,f=surf(p,.07,h,.013,seed);add(v,f,cloth(look['pants']))
    # jacket
    u=J['up'];lat=unit(J['s1']-J['s0']);p=[]
    for sg in (-1,1):p+=[P_(J['pel']+lat*sg*.075-u*.05,J['ch']+lat*sg*.075,.140,.135)]
    p+=[P_(J['ch']+u*.05-lat*.12,J['ch']+u*.05+lat*.12,.115,.115),P_(J['ch']+u*.08,J['nk']+u*.03,.11,.075),P_(J['pel']-u*.09-lat*.05,J['pel']-u*.09+lat*.05,.165,.165)]
    if hood:p+=[P_(J['nk']+[-.05,-.085,-.0],J['nk']+[.05,-.085,-.0],.068,.068)]
    for i in (0,1):p+=[P_(J['s%d'%i],J['e%d'%i],.080,.068),P_(J['e%d'%i],J['w%d'%i],.069,.058)]
    v,f=surf(p,.075,h,.012,seed+3)
    if look.get('yoke') is not None:
        c=v[f].mean(1);t=(c-J['ch'])@u;arm=np.zeros(len(c),bool);
        yk=(t>.035)|((abs((c-J['ch'])@lat)>.20)&(t>-.12))
        m0,m1=cloth(look['jacket']),cloth(look['yoke'])
        o0=off;add(v,f,m0)
        if m1 not in mats:mats.append(m1)
        mi[-1]=np.where(yk,mats.index(m1),mats.index(m0))
    else:add(v,f,cloth(look['jacket']))
    if look.get('pack') is not None:
        b=J['ch']-np.array([0,.19,.10]);v,f=surf([P_(b+[-.07,0,-.14],b+[-.07,0,.12],.085,.075),P_(b+[.07,0,-.14],b+[.07,0,.12],.085,.075)],.06,h,.006,seed+8);add(v,f,cloth(look['pack']))
    # head
    H=J['hd'];hm=M('helmet',look['helmet'],r=.32,spec=.5);dk=M('dark',(.012,.012,.014),r=.35,spec=.5)
    v,f=surf([P_(H+[0,-.022,.012],H+[0,.022,.016],.128,.124),P_(H+[-.085,-.005,-.055],H+[.085,-.005,-.055],.052,.052)],.05,max(h*.6,.008))
    c=v[f].mean(1)-H;band=(abs(c[:,2]-.012+c[:,1]*.08)<.021)
    add(v,f,hm);mats.append(dk) if dk not in mats else None;mi[-1]=np.where(band,mats.index(dk),mats.index(hm))
    v,f=surf([P_(H+[-.045,.105,.0],H+[.045,.105,.0],.047,.047)],.03,max(h*.6,.008));add(v,f,M('lens',look.get('lens',(.05,.02,.012)),r=.12,spec=.9))
    v,f=surf([P_(H+[0,.045,-.055],H+[0,.03,-.10],.078,.072),P_(H+[0,.01,-.10],J['nk'],.07,.075)],.05,h);add(v,f,cloth(look.get('buff',(.06,.05,.07))))
    # gloves, boots
    p=[]
    for i in (0,1):
        d=unit(J['w%d'%i]-J['e%d'%i]);p.append(P_(J['w%d'%i],J['w%d'%i]+d*.085,.052,.048))
    v,f=surf(p,.02,h);add(v,f,cloth(look['glove']))
    p=[];q=.05
    for i in (0,1):
        a=J['a%d'%i];k=J['k%d'%i];dn=unit(a-k)
        ft=a+dn*.075;p+=[P_(a+unit(k-a)*.10,a+dn*.04,.082,.072),P_(ft+[0,-.07,0],ft+[0,.17,-.012],.056,.050)]
    v,f=surf(p,.03,h);add(v,f,M('boot',look.get('boot',(.03,.03,.035)),r=.4,spec=.5))
    B=Build()
    if kind=='ski':
        for i in (0,1):
            a=J['a%d'%i];k=J['k%d'%i];n=np.array([math.sin(look.get('_lean',0.)),0,math.cos(look.get('_lean',0.))]);c=a-n*.155;side=np.cross([0,1,0],n);side=unit(side)
            t=np.linspace(-.82,.90,26);w=.052+.016*np.abs(t/.9)**2.2;w=np.where(t>.78,w*np.sqrt(np.clip(1-((t-.78)/.122)**2,.03,1)),w);w=np.where(t<-.76,w*np.sqrt(np.clip(1-((t+.76)/.065)**2,.05,1)),w)
            r=np.where(t>.55,.085*((t-.55)/.35)**2,0)+np.where(t<-.65,.03*((t+.65)/.17)**2,0)
            C=c+np.outer(t,[0,1,0])+np.outer(r+.012,n)
            B.ribbon(C,side,n,w,.011,M('ski',look.get('ski',(.012,.012,.014)),r=.25,spec=.6))
            B.box(c+n*.045+[0,-.10,0],(.07,.10,.05),M('bind',(.05,.05,.055),r=.4),R=np.c_[side,[0,1,0],n]);B.box(c+n*.04+[0,.17,0],(.06,.08,.045),M('bind',(.05,.05,.055),r=.4),R=np.c_[side,[0,1,0],n])
            if look.get('poles',True):
                g=J['w%d'%i];sg=-1 if i==0 else 1;e=np.array([g[0]+sg*look.get('pout',.10),g[1]-look.get('pback',.55),look.get('pz',.05)])
                gx=g+unit(g-e)*.12;B.tube([gx,g],.015,M('grip',(.02,.02,.02),r=.6));B.tube([g,e],.0085,M('pole',look.get('polec',(.75,.75,.74)),r=.35,spec=.5));B.tube([e+unit(g-e)*.07,e+unit(g-e)*.085],.045,M('grip',(.02,.02,.02),r=.6),8)
    elif kind=='board':
        t=np.linspace(-.78,.78,30);w=.125+.02*np.abs(t/.78)**2;w=np.where(abs(t)>.62,w*np.sqrt(np.clip(1-((abs(t)-.62)/.165)**2,.02,1)),w);r=np.where(abs(t)>.55,.07*((abs(t)-.55)/.23)**2,0)
        a=(J['a0']+J['a1'])/2;C=np.outer(t,[1,0,0])+[a[0],a[1]+.05,0]+np.outer(r+.02,[0,0,1.]);B.ribbon(C,np.array([0,1.,0]),np.array([0,0,1.]),w,.012,M('ski',look.get('ski',(.02,.02,.03)),r=.25,spec=.6))
    if B.v:
        v,F_,m=B.data();
        for q in range(len(F_)):
            for z in m[q]:
                if B.m[z] not in mats:mats.append(B.m[z])
        fs=[np.concatenate(fs)];mi=[np.concatenate(mi)]
        for q in range(len(F_)):fs.append(F_[q]+off);mi.append(np.array([mats.index(B.m[z]) for z in m[q]]))
        vs.append(v)
        o=mesh(name,np.concatenate(vs),fs,mats,mi=np.concatenate(mi),coll=coll)
    else:o=mesh(name,np.concatenate(vs),np.concatenate(fs),mats,mi=np.concatenate(mi),coll=coll)
    return o
class Build:
    """collects boxes, tubes and polygons into one mesh"""
    def __init__(s):s.v=[];s.f={};s.n=0;s.m=[]
    def _m(s,m):
        if m not in s.m:s.m.append(m)
        return s.m.index(m)
    def add(s,v,f,m):
        v=np.asarray(v,float);f=np.asarray(f);k=f.shape[1];s.f.setdefault(k,[[],[]]);s.f[k][0].append(f+s.n);s.f[k][1].append(np.full(len(f),s._m(m)));s.v.append(v);s.n+=len(v)
    def box(s,c,sz,m,yaw=0.,R=None):
        q=np.array([[i,j,k] for i in(-.5,.5) for j in(-.5,.5) for k in(-.5,.5)])*np.array(sz)
        if R is None:cs,sn=math.cos(yaw),math.sin(yaw);R=np.array([[cs,-sn,0],[sn,cs,0],[0,0,1.]])
        s.add(q@np.asarray(R).T+np.asarray(c),[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]],m)
    def tube(s,p,r,m,n=8,cap=True):
        p=np.asarray(p,float);r=np.broadcast_to(r,len(p));T=np.gradient(p,axis=0) if len(p)>2 else np.repeat(p[1:]-p[:1],2,0)
        T=T/np.linalg.norm(T,axis=1,keepdims=True);a=np.array([0,0,1.]) if abs(T[0][2])<.9 else np.array([1.,0,0])
        U=np.cross(T,a);U/=np.linalg.norm(U,axis=1,keepdims=True);W=np.cross(T,U);t=np.arange(n)/n*2*np.pi
        v=p[:,None]+r[:,None,None]*(np.cos(t)[None,:,None]*U[:,None]+np.sin(t)[None,:,None]*W[:,None])
        s.add(v.reshape(-1,3),grid_faces(len(p),n,True),m)
        if cap:s.add(v[0],[list(range(n))],m);s.add(v[-1],[list(range(n))[::-1]],m)
    def ribbon(s,C,side,n,w,th,m):
        side=np.asarray(side);n=np.asarray(n);v=np.stack([C-side*w[:,None]-n*th/2,C+side*w[:,None]-n*th/2,C+side*w[:,None]+n*th/2,C-side*w[:,None]+n*th/2],1);s.add(v.reshape(-1,3),grid_faces(len(C),4,True),m)
    def poly(s,v,m):s.add(v,[list(range(len(v)))],m)
    def prism(s,xy,z0,z1,m,top=None):
        n=len(xy);xy=np.asarray(xy);v=np.r_[np.c_[xy,np.full(n,z0)],np.c_[xy,np.full(n,z1)]];i=np.arange(n);j=(i+1)%n
        s.add(v,np.c_[i,j,j+n,i+n],m);s.poly(np.c_[xy,np.full(n,z1)],top or m)
    def data(s):return np.concatenate(s.v),[np.concatenate(a) for a,b in s.f.values()],[np.concatenate(b) for a,b in s.f.values()]
    def obj(s,name='o',smooth=False,coll=True):
        v,f,m=s.data();return mesh(name,v,f,s.m,mi=np.concatenate(m),smooth=smooth,coll=coll)
def lin(h):
    c=np.array([int(h[i:i+2],16) for i in (1,3,5)])/255;return tuple(((c+.055)/1.055)**2.4*(c>.04)+c/12.92*(c<=.04))
HERO=dict(jacket=lin('#54553a'),yoke=lin('#cfccc4'),pants=lin('#524a37'),helmet=lin('#e6e6e4'),glove=lin('#3b3a30'),ski=lin('#1c1c20'),polec=(.72,.72,.70),buff=lin('#cfcac0'))
