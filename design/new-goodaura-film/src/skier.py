# A skier: distance-field body in skiing stance, split to bones, posed per frame. x right, y forward, z up, metres. Feet at z=.05
import numpy as np
from skimage.measure import marching_cubes
from shapes import *
from bake import vn
import numba as nb
J=dict(hip=(0,-.13,.90),chest=(0,.05,1.24),neck=(0,.12,1.46),head=(0,.17,1.60))
SIDE={}
for n,s in(('L',-1),('R',1)):
    SIDE[n]=dict(hp=(s*.11,-.12,.88),kn=(s*.135,.15,.52),an=(s*.125,-.02,.17),sh=(s*.205,.07,1.40),el=(s*.36,.13,1.15),ha=(s*.36,.41,1.10))
@nb.njit(parallel=True,fastmath=True)
def field(X,Y,Z,A,B,ra,rb,part,K,fold):
    nx,ny,nz=len(X),len(Y),len(Z); D=np.empty((nx,ny,nz),np.float32)
    for i in nb.prange(nx):
        for j in range(ny):
            for k in range(nz):
                x,y,z=X[i],Y[j],Z[k]; f=0.;
                for q in range(len(A)):
                    bx,by,bz=B[q,0]-A[q,0],B[q,1]-A[q,1],B[q,2]-A[q,2]; px,py,pz=x-A[q,0],y-A[q,1],z-A[q,2]; L=bx*bx+by*by+bz*bz
                    t=min(1.,max(0.,(px*bx+py*by+pz*bz)/L)) if L>1e-9 else 0.
                    d=np.sqrt((px-t*bx)**2+(py-t*by)**2+(pz-t*bz)**2)-(ra[q]*(1-t)+rb[q]*t); f+=np.exp(-d/K)
                d=-K*np.log(f+1e-30); w=(.5-abs(vn(x*9+z*6+y*3,z*15+y*9,3)))*1.1+(.5-abs(vn(x*21-y*17,z*30+x*6,4)))*.5; D[i,j,k]=d+fold*w
    return D
def solid(caps,K,fold,res):
    A=np.array([c[0] for c in caps],float); B=np.array([c[1] for c in caps],float); ra=np.array([c[2] for c in caps],float); rb=np.array([c[3] for c in caps],float); m=max(ra.max(),rb.max())+.05
    lo=np.minimum(A,B).min(0)-m; hi=np.maximum(A,B).max(0)+m; g=[np.arange(lo[i],hi[i],res) for i in range(3)]
    D=field(*g,A,B,ra,rb,np.zeros(1),K,fold); v,f,_,_=marching_cubes(D,0.,spacing=(res,)*3); return v+lo,f
def segd(P,a,b): a,b=np.asarray(a),np.asarray(b); t=np.clip(((P-a)@(b-a))/((b-a)@(b-a)+1e-9),0,1); return np.linalg.norm(P-a-t[:,None]*(b-a),axis=1)
BONES=['hips','chest','head','thL','shL','thR','shR','uaL','faL','uaR','faR']
def build(style,seed=0,res=.0115):
    """style: jacket, jacket2 (shoulders), pants, helmet, pack, board"""
    H,C,N,HD=[np.array(J[k]) for k in('hip','chest','neck','head')]; L,R=SIDE['L'],SIDE['R']; Vs,Fs,Cs,Bw=[],[],[],[]; n=0
    def put(v,f,c,w):
        nonlocal n
        f=np.asarray(f); f=np.c_[f,f[:,2]] if f.shape[1]==3 else f
        Vs.append(v); Fs.append(f+n); Cs.append(np.broadcast_to(np.asarray(c,float),(len(v),3)) if np.ndim(c)==1 else c); Bw.append(w); n+=len(v)
    one=lambda v,b:np.eye(11)[np.full(len(v),BONES.index(b))]
    def soft(v,bs,k=.05):
        seg={'hips':(H,(H+C)/2),'chest':((H+C)/2,N),'head':(HD,HD+[0,0,.05]),'thL':(L['hp'],L['kn']),'shL':(L['kn'],L['an']),'thR':(R['hp'],R['kn']),'shR':(R['kn'],R['an']),'uaL':(L['sh'],L['el']),'faL':(L['el'],L['ha']),'uaR':(R['sh'],R['el']),'faR':(R['el'],R['ha'])}
        w=np.zeros((len(v),11)); 
        for b in bs: w[:,BONES.index(b)]=np.exp(-(segd(v,*seg[b])/k))
        return w/w.sum(1,keepdims=True)
    # trousers: baggy, over the boots
    v,f=solid([(L['hp'],L['kn'],.118,.098),(L['kn'],np.array(L['an'])+[0,0,-.01],.095,.108),(R['hp'],R['kn'],.118,.098),(R['kn'],np.array(R['an'])+[0,0,-.01],.095,.108),(H+[-.07,-.02,.02],H+[.07,-.02,.02],.125,.125)],.022,.0085,res); kk=v[:,2]<.86; f=f[kk[f].any(1)]
    pc=np.tile(np.array(style['pants'],float),(len(v),1)); put(v,f,pc,soft(v,['hips','thL','shL','thR','shR']))
    # jacket: body, sleeves, collar, hem below the hips
    v,f=solid([(H+[-.075,.0,.0],C+[-.09,0,-.02],.163,.148),(H+[.075,0,.0],C+[.09,0,-.02],.163,.148),(C+[-.10,0,.06],C+[.10,0,.06],.135,.135),(N+[0,0,-.06],N+[0,0,.02],.085,.075),
      (np.array(L['sh'])+[.02,0,-.02],L['el'],.088,.072),(L['el'],np.array(L['ha'])+[0,-.07,.005],.070,.056),(np.array(R['sh'])+[-.02,0,-.02],R['el'],.088,.072),(R['el'],np.array(R['ha'])+[0,-.07,.005],.070,.056),(H+[-.08,-.01,-.10],H+[.08,-.01,-.10],.168,.168)],.026,.0075,res)
    jc=np.tile(np.array(style['jacket'],float),(len(v),1)); j2=style.get('jacket2'); 
    if j2 is not None:
        split=1.17+.012*np.sin(v[:,0]*20); up=(v[:,2]>split)&(segd(v,C,N)<.36); jc[up]=j2; arm=(np.minimum(segd(v,L['sh'],L['el']),segd(v,R['sh'],R['el']))<.10)&(v[:,2]>1.13); jc[arm]=j2
    hem=(v[:,2]<.80); jc[hem]*=.55; zipm=(abs(v[:,0])<.007)&(v[:,1]>.05); jc[zipm]*=.3
    put(v,f,jc,soft(v,['hips','chest','uaL','faL','uaR','faR']))
    # head: balaclava, helmet with rim, goggles
    v,f=solid([(HD+[0,.025,-.05],HD+[0,.02,.03],.082,.088)],.01,.0,res); put(v,f,style.get('buff',(.05,.05,.06)),one(v,'head'))
    v,f=solid([(HD+[0,-.02,.045],HD+[0,.01,.055],.122,.120),(HD+[-.055,-.025,-.015],HD+[.055,-.025,-.015],.082,.082)],.03,.0,res*.8); k=(v[:,2]>HD[2]+.012)|(v[:,1]<HD[1]+.015); f=f[k[f].all(1)]
    hc=np.tile(np.array(style['helmet'],float),(len(v),1)); vent=(abs(abs(v[:,0])-.045)<.009)&(abs(v[:,1]-HD[1]-.01)<.05)&(v[:,2]>HD[2]+.12); hc[vent]=.02; strap=(abs(v[:,2]-HD[2]-.025-.1*(v[:,1]-HD[1]))<.014); hc[strap]=(.03,.03,.035); put(v,f,hc,one(v,'head'))
    a=np.linspace(-1.25,1.25,15); z=np.linspace(-.043,.045,7); A,Z=np.meshgrid(a,z); r=.112-.10*(Z/.05)**4*.12; P=np.stack([np.sin(A)*r*.93,np.cos(A)*r+.018,Z+.022],-1)+HD; v,f=sheet(P); gc=np.tile(np.array(style['goggles'],float),(len(v),1)); put(v,f,gc,one(v,'head'))
    # gloves, boots
    for s,b,q in((L,'faL','shL'),(R,'faR','shR')):
        ha=np.array(s['ha']); v,f=solid([(ha+[0,-.06,0],ha+[0,.005,0],.047,.050),(ha+[-.025,.02,-.02],ha+[.025,.02,-.02],.032,.032),(ha+[0,.0,.02],ha+[0,.035,.035],.024,.02)],.012,.003,res*.8); put(v,f,(.035,.035,.04),one(v,b))
        an=np.array(s['an']); v,f=solid([(an+[0,-.05,.05],an+[0,-.08,-.07],.068,.058),(an+[0,-.08,-.075],an+[0,.14,-.082],.054,.046)],.02,.0,res*.8); bc=np.tile([.10,.10,.11],(len(v),1)); bu=(np.abs(np.sin((v[:,2])*70))>.93)&(v[:,1]>an[1]); bc[bu]=.45; put(v,f,bc,one(v,q))
        # ski with raised tip, sidecut, binding
        t=np.linspace(0,1,34); y=-.72+t*1.62; w=.037+.017*(2*abs(t-.47))**2.2; w*=np.clip((1-t)/.045,0,1)**.45*np.clip(t/.02,0,1)**.4; zz=.018+.075*np.clip((t-.88)/.12,0,1)**2+.018*np.clip((.05-t)/.05,0,1); 
        P=np.stack([np.stack([an[0]-w,y+an[1],zz],-1),np.stack([an[0]+w,y+an[1],zz],-1),np.stack([an[0]+w,y+an[1],zz+.014],-1),np.stack([an[0]-w,y+an[1],zz+.014],-1),np.stack([an[0]-w,y+an[1],zz],-1)],0); v,f=sheet(P)
        sc=np.tile(np.array(style['ski'],float),(len(v),1)); sc[(np.tile(t,5)>.80)&(np.tile(t,5)<.88)]=style.get('ski2',(.7,.7,.7)); put(v,f,sc,one(v,q))
        for y0,sz in((.15,(.075,.09,.045)),(-.14,(.075,.11,.055))): v,f=box(an+[0,y0,-.17+.06],sz); put(v,f,(.05,.05,.055),one(v,q))
        # pole
        d=np.array([.10*np.sign(an[0]),-.62,-.78]); d/=np.linalg.norm(d); P=ha+np.outer(np.linspace(-.10,1.05,8),d); v,f=tube(P,[.016,.015,.008,.008,.007,.007,.006,.004],7); pcx=np.tile(np.array(style.get('pole',(.5,.5,.52)),float),(len(v),1)); pcx[:14]=.03; put(v,f,pcx,one(v,b)); v,f=tube([P[-2]+d*.05,P[-2]+d*.065],[.045,.04],10); put(v,f,(.04,.04,.04),one(v,b))
    if style.get('pack') is not None:
        v,f=solid([(C+[-.07,-.20,-.16],C+[-.07,-.20,.14],.085,.075),(C+[.07,-.20,-.16],C+[.07,-.20,.14],.085,.075),(C+[0,-.27,-.12],C+[0,-.26,-.02],.06,.06)],.03,.006,res); put(v,f,style['pack'],one(v,'chest'))
    V=np.concatenate(Vs); F=np.concatenate(Fs); return dict(V=V,F=F,C=np.concatenate(Cs).astype(np.float32),W=np.concatenate(Bw))
def pose(m,turn,flex,lean,arm=0.,look=0.,plow=0.,t=0.):
    """turn -1..1 (left..right), flex 0..1, lean radians into the turn"""
    H,C,N,HD=[np.array(J[k]) for k in('hip','chest','neck','head')]; X,Y,Z=np.eye(3)
    T={}
    def about(p,R,base=None,off=(0,0,0)):
        A=np.eye(4); A[:3,:3]=R; p=np.asarray(p,float); A[:3,3]=p-R@p+np.asarray(off); return (base@A) if base is not None else A
    drop=-.10*flex; off=np.array([turn*.05,-.02*flex,drop]); hips=about(H,rot(Z,.22*turn)@rot(Y,.10*turn),off=off); T['hips']=hips
    T['chest']=about((H+C)/2,rot(X,-.12*flex-.04)@rot(Y,-.55*lean*.6)@rot(Z,.20*turn),hips); T['head']=about(N,rot(X,.12*flex+.05)@rot(Y,-.35*lean)@rot(Z,-look),T['chest'])
    for n,s in(('L',-1),('R',1)):
        q=SIDE[n]; hp=(hips@np.r_[q['hp'],1])[:3]; an=np.array(q['an'])+[0,.10*turn*s*-1*.8,0]; kn0,hp0=np.array(q['kn']),np.array(q['hp'])
        inside=.05*max(0,turn*s); an=an+[0,0,inside]; R=rot(Z,-s*plow); an=an+[s*plow*.9,0,0]
        a,b=np.linalg.norm(kn0-hp0),np.linalg.norm(np.array(q['an'])-kn0); v=an-hp; L=min(np.linalg.norm(v),a+b-1e-3); e=v/np.linalg.norm(v); c=(a*a-b*b+L*L)/(2*L); h=np.sqrt(max(a*a-c*c,0)); f=np.array([turn*.25-s*plow*.5,1,.0]); f-=e*(f@e); f/=np.linalg.norm(f); kn=hp+e*c+f*h
        def bone(p0,p1,q0,q1):
            u=(p1-p0)/np.linalg.norm(p1-p0); w=(q1-q0)/np.linalg.norm(q1-q0); ax=np.cross(u,w); sn=np.linalg.norm(ax); R=rot(ax,np.arctan2(sn,u@w)) if sn>1e-6 else np.eye(3); A=np.eye(4); A[:3,:3]=R; A[:3,3]=q0-R@p0; return A
        T['th'+n]=bone(hp0,kn0,hp,kn); S=np.eye(4); S[:3,:3]=R; S[:3,3]=an-R@np.array(q['an']); T['sh'+n]=S
        sw=arm*s; T['ua'+n]=about(q['sh'],rot(X,.25*sw+.05*np.sin(t*2+s))@rot(Y,-.10*s*abs(turn)),T['chest']); T['fa'+n]=about(q['el'],rot(X,.30*sw+.10*flex),T['ua'+n])
    A=np.stack([T[b] for b in BONES]); V=np.c_[m['V'],np.ones(len(m['V']))]; P=np.einsum('vb,bij,vj->vi',m['W'],A,V)[:,:3]
    # skis and boots stay flat, lower legs blend; then the whole figure leans into the turn around the feet
    return P@rot(Y,lean).T
STY=[dict(jacket=(.17,.165,.055),jacket2=(.72,.72,.70),pants=(.15,.145,.05),helmet=(.75,.75,.73),goggles=(.02,.02,.02),ski=(.05,.05,.05),ski2=(.6,.6,.6)),
 dict(jacket=(.018,.02,.028),pants=(.022,.024,.032),helmet=(.02,.02,.022),goggles=(.25,.09,.02),ski=(.35,.02,.02),pack=(.02,.02,.022)),
 dict(jacket=(.32,.02,.025),pants=(.02,.02,.024),helmet=(.04,.04,.045),goggles=(.02,.05,.12),ski=(.04,.10,.25),ski2=(.75,.75,.75)),
 dict(jacket=(.02,.13,.15),jacket2=(.015,.02,.025),pants=(.05,.05,.055),helmet=(.02,.02,.02),goggles=(.05,.03,.10),ski=(.02,.02,.02),ski2=(.55,.45,.02)),
 dict(jacket=(.62,.60,.57),pants=(.42,.03,.06),helmet=(.72,.72,.74),goggles=(.25,.08,.03),ski=(.70,.70,.72),ski2=(.3,.03,.1)),
 dict(jacket=(.05,.13,.42),pants=(.03,.03,.035),helmet=(.70,.71,.72),goggles=(.02,.02,.02),ski=(.55,.35,.02),pack=(.35,.05,.02)),
 dict(jacket=(.48,.42,.03),pants=(.05,.055,.06),helmet=(.03,.03,.03),goggles=(.02,.08,.10),ski=(.02,.25,.20)),
 dict(jacket=(.16,.05,.22),pants=(.55,.55,.54),helmet=(.03,.03,.035),goggles=(.22,.12,.02),ski=(.6,.6,.62),ski2=(.2,.05,.3)),
 dict(jacket=(.48,.13,.02),jacket2=(.03,.035,.045),pants=(.045,.05,.06),helmet=(.05,.05,.055),goggles=(.02,.05,.12),ski=(.03,.03,.03),pack=(.05,.055,.06)),
 dict(jacket=(.06,.22,.07),pants=(.03,.03,.035),helmet=(.6,.6,.58),goggles=(.02,.02,.02),ski=(.10,.10,.11))]
