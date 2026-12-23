"""Eight pieces of the run, top to bottom. film.py SHOT FRAMES(all|a,b,c|start:end:step) W SPP OUTDIR"""
from calib import *;from snow import *;from things import *
import os,sys,time
FPS=25
def ease(a,b,t):return a+(b-a)*t
# s0,s1 metres after the start of New Goodaura; sec; d path; look offset (deg, + right); pitch; strip look
SH={
1:dict(s=(-90,-22),sec=5.8,d=(1.5,.5),look=(2,3),pitch=-6.5,A=dict(left=.55,right=.7,n=46,fresh=.22,traf=.35,carve=.08,pl=4,pr=2),fov=100),
2:dict(s=(128,182),sec=4.6,d=(0,.6),look=(-3,-2),pitch=-8,A=dict(left=1.,right=1.,n=7,fresh=.44,traf=.0,carve=0.,pl=7,pr=1),fov=100),
3:dict(s=(424,482),sec=5.8,d=(-.4,.2),look=(0,-2),pitch=-7.5,A=dict(left=.45,right=.6,n=34,fresh=.34,traf=.2,carve=.05,pl=16,pr=8),fov=100),
4:dict(s=(538,612),sec=6.4,d=(1.2,2.),look=(-6,0),pitch=-4,A=dict(left=.85,right=.7,n=26,fresh=.36,traf=.2,carve=.12,pl=9,pr=6),fov=100),
5:dict(s=(668,746),sec=6.2,d=(3.,0.),look=(12,8),pitch=-7.5,A=dict(left=.3,right=.3,n=80,fresh=.06,traf=.7,carve=.45,pl=8,pr=8),fov=100),
6:dict(s=(968,1040),sec=5.2,d=(2.,0.),look=(-4,6),pitch=-6.5,A=dict(left=.2,right=.25,n=100,fresh=-.05,traf=.9,carve=.6,pl=6,pr=8),fov=100),
7:dict(s=(1243,1346),sec=7.0,d=(1.,4.),look=(-2,-12),pitch=-6.,A=dict(left=.2,right=.25,n=80,fresh=.10,traf=.7,carve=.5,pl=6,pr=6),fov=100),
8:dict(s=(1396,1464),sec=6.6,d=(0,-1.),look=(-3,8),pitch=-4.5,A=dict(left=.15,right=.15,n=120,fresh=-.12,traf=1.,carve=.35,pl=0,pr=0),fov=100)}
def nz(t,f,k):return float(fbm(np.array([t*f]),np.array([k*7.3+.5]),int(k),2)[0])
class Shot:
    def __init__(o,k):
        o.k=k;q=SH[k];o.q=q;o.n=int(round(q['sec']*FPS));a,b=q['s'];o.a,o.b=SA+a,SA+b
        o.st,o.hz,o.hole=strip(o.a-9,o.b+(135 if k!=8 else 78),q['A'],k,dl=-34 if k not in(5,6,7) else -40,dr=42 if k!=8 else 36)
        o.mv=[];o.rng=np.random.default_rng(100+k)
    def gz(o,s,d):
        s=np.asarray(s,float)
        if o.a-8<s<o.b+75 and -33<d<35:return o.hz(float(s),float(d))
        x,y=at(s,d);return float(macro(np.array([x]),np.array([y]))[0][0])
    def pl(o,s,d,dz=0.):x,y=at(s,d);return (float(x),float(y),o.gz(s,d)+dz)
    def head(o,s):return math.atan2(np.interp(s,RS,TX),np.interp(s,RS,TY))
    def cam(o,t):
        """eye, yaw, pitch, roll at t seconds"""
        q=o.q;T=q['sec'];u=t/T
        if o.k==8:u=u*(1.32-.32*u)
        s=o.a+(o.b-o.a)*u+.3*nz(t,.4,1);sw={5:1.6,6:1.8,7:1.2}.get(o.k,.35)
        dd=lambda t_:ease(*q['d'],t_/T)+sw*math.sin(2*math.pi*t_/4.6+o.k)
        d=dd(t);x,y=at(s,d);v=(q['s'][1]-q['s'][0])/T
        zz=np.mean([o.gz(s+e,d) for e in(-.8,-.3,.2,.8)])
        z=zz+1.74+.018*nz(t,2.6,2)-.05*abs(math.sin(math.pi*t/2.3+o.k))*(sw>1)
        turn=(dd(t+.05)-dd(t-.05))/.1/v
        hs=o.head(s+4)+np.mean([math.remainder(o.head(s+e)-o.head(s+4),2*math.pi) for e in(4,10,16,22)])
        yaw=hs+turn*.35+math.radians(ease(*q['look'],u)+1.3*nz(t,.55,3)+.22*nz(t,3.1,4))
        sl=(o.gz(s+14,d)-o.gz(s-2,d))/16
        pit=math.radians(q['pitch'])+math.atan(sl)*.55+math.radians(.8*nz(t,.5,5)+.25*nz(t,3.7,6))
        rol=math.radians(1.1*nz(t,.45,7)+.2*nz(t,3.3,8))+(-math.cos(2*math.pi*t/4.6+o.k)*.0+math.sin(2*math.pi*t/4.6+o.k)*-.035*(sw>1))
        return (float(x),float(y),float(z)),yaw,pit,rol,s,d
    # moving people
    def rider(o,look,kind,sf,df,hero=False,h=.026,base=None,hold=6):
        """sf(t), df(t): path; body follows its own turns"""
        o.mv.append(dict(look=look,kind=kind,s=sf,d=df,hero=hero,h=h,base=base or {},hold=1,ob=None,last=-99,seed=len(o.mv)+3))
    def stand(o,s,d,yaw,c=None,kind='ski',pose=None,h=.03):
        r=o.rng;c=c or PAL[r.integers(len(PAL))];J=joints(**(pose or dict(c=r.uniform(.02,.15),w=r.uniform(.12,.2),arm=(r.uniform(.05,.4),r.uniform(.05,.4)),reach=(r.uniform(-.1,.4),r.uniform(-.1,.4)),fwd=r.uniform(.02,.2),tw=r.uniform(-.3,.3)) if kind=='ski' else pose or dict(c=.15,w=.26,arm=(.3,.3),reach=(.0,.0),fwd=.1)))
        p=person(J,dict(c,pout=r.uniform(.05,.2),pback=r.uniform(-.2,.3)),h,int(r.integers(99)),kind);p.location=o.pl(SA+s,d);p.rotation_euler=(0,0,-yaw);return p
    def update(o,f):
        t=f/FPS
        for m in o.mv:
            s,d=m['s'](t),m['d'](t);e=.12;s1,d1,s0,d0=m['s'](t+e),m['d'](t+e),m['s'](t-e),m['d'](t-e)
            P0,P1,P=[np.array(at(a_,b_)) for a_,b_ in((s0,d0),(s1,d1),(s,d))];v=(P1-P0)/(2*e);sp=np.hypot(*v)+1e-6;yaw=math.atan2(*v)
            acc=(P1+P0-2*P)/e**2;lat=float(acc@np.array([v[1],-v[0]])/sp);lean=float(np.clip(math.atan(lat/9.8)*1.05,-.62,.62))
            if f-m['last']>=m['hold'] or m['ob'] is None or f<m['last']:
                b=m['base'];w=b.get('w',.13)
                J=joints(c=b.get('c',.22)+.45*abs(lean)+.05*nz(t,.8,m['seed']),lean=lean if m['kind']=='ski' else 0.,w=w+.03*abs(lean),tw=b.get('tw',0.)-.5*lean+.06*nz(t,.6,m['seed']+20),arm=(b.get('arm',.28)+.12*nz(t,.7,m['seed']+1),b.get('arm',.28)+.12*nz(t,.7,m['seed']+2)),reach=(b.get('reach',.30)+.15*nz(t,.5,m['seed']+3)+.4*lean,b.get('reach',.30)+.15*nz(t,.5,m['seed']+4)-.4*lean),fwd=b.get('fwd',.24)+.25*abs(lean),stag=.05*np.sign(lean)*min(1,abs(lean)*4))
                ob=person(J,dict(m['look'],_lean=lean,pout=.10+.1*nz(t,.5,m['seed']+6),pz=.10 if abs(lean)<.1 else .22),m['h'],m['seed'],m['kind'],'r%d'%m['seed'],coll=m['ob'] is None)
                if m['ob'] is None:m['ob']=ob
                else:
                    old=m['ob'].data;m['ob'].data=ob.data;bpy.data.objects.remove(ob)
                    if old.users==0:bpy.data.meshes.remove(old)
                m['last']=f
            z=.5*(o.gz(s+.5,d)+o.gz(s-.5,d));sl=(o.gz(s+.9,d)-o.gz(s-.9,d))/1.8
            m['ob'].location=(float(P[0]),float(P[1]),z-.012);ro=0 if m['kind']=='ski' else math.pi/2*m['base'].get('side',1)
            M_=Matrix.Rotation(-yaw,4,'Z')@Matrix.Rotation(math.atan(sl*math.cos(yaw-o.head(s))),4,'X')
            if m['kind']!='ski':M_=M_@Matrix.Rotation(lean,4,'Y')@Matrix.Rotation(ro,4,'Z')
            m['ob'].rotation_euler=M_.to_euler()
        for l in getattr(o,'lines',[]):l(t)
        o.spray(f)
    def spray(o,f):
        """snow thrown up by carving skis"""
        V=[];g=FPS
        for m in o.mv:
            if not m['hero'] and m['h']>.03:continue
            for back in range(0,14):
                fb=f-back;t=fb/g;e=.12
                if t<0:continue
                s,d=m['s'](t),m['d'](t);P0,P1,P=[np.array(at(m['s'](t+a_),m['d'](t+a_))) for a_ in(-e,e,0)];v=(P1-P0)/(2*e);sp=np.hypot(*v)+1e-6;lat=float((P1+P0-2*P)@np.array([v[1],-v[0]])/sp)/e**2
                k=int(np.clip((abs(lat)-1.2)*26,0,130))
                if not k:continue
                r=np.random.default_rng(fb*31+m['seed']);age=back/g+r.uniform(0,1/g,k);sd_=-np.sign(lat);nr=np.array([v[1],-v[0]])/sp
                w=v*r.uniform(.1,.6,(k,1))+nr*sd_*r.gamma(2.,.7,(k,1));vz=r.gamma(2.,.55,k);z0=o.gz(s,d)
                p=np.c_[P+nr*r.uniform(-.2,.2,(k,1))-v/sp*r.uniform(0,.7,(k,1))+w*age[:,None],z0+.02+vz*age-4.9*age**2];ok=p[:,2]>z0-.03;V.append(np.c_[p,r.gamma(1.6,.0045,k)+.002][ok])
        if getattr(o,'sp',None):bpy.data.objects.remove(o.sp);o.sp=None
        if V:
            V=np.concatenate(V)
            if len(V):
                T=np.array([[1,1,1],[1,-1,-1],[-1,1,-1],[-1,-1,1]])*.7;v=(V[:,None,:3]+T[None]*V[:,None,3:]).reshape(-1,3);i=np.arange(len(V))[:,None,None]*4
                o.sp=mesh('spray',v,(i+np.array([[0,1,2],[0,3,1],[0,2,3],[1,3,2]])).reshape(-1,3),snowm(),smooth=False)
    def ropeway(o,name,tw,hts,half,speed,gap,car,near,R=420,gond=False,occ=(3,5,0,6,2)):
        a=lift(name)[0];b=lift(name)[-1];L=np.hypot(*(b-a));u=(b-a)/L;pts=np.array([a+u*l for l in tw]) if np.isscalar(tw[0]) else np.array(tw)
        zg=[float(shaped(np.array([p[0]]),np.array([p[1]]))[0]) for p in pts];q=Line(pts,zg,hts,half,speed,gap)
        for p,z,h in zip(pts[1:-1],zg[1:-1],hts[1:-1]):
            if np.hypot(*(p-near))<R*1.6:
                s_,d_=sd(p[:1],p[1:]);tower(p[0],p[1],o.gz(s_[0],d_[0]),q.yaw,h-.35,gond)
        q.ropes();items=[]
        rg=np.random.default_rng(5);var=[car] if gond else [chair(n,rg) for n in occ]
        for i,(l,sd_) in enumerate(q.carriers(near,R)):
            if gond:ob=link(car,name='g');kids=[]
            else:
                pt=var[i%len(var)] if sd_>0 else var[min(2,len(var)-1)] if i%3 else var[0];ob=link(pt[0]);[link(dd_,lc,0,ob) for dd_,lc in pt[1:]]
            items.append((ob,l,sd_))
        def mv(t):
            for ob,l,sd_ in items:
                p=q.pos(np.clip(l+sd_*speed*t,q.l[0],q.l[-1]),sd_);ob.location=tuple(p);ob.rotation_euler=(0,0,-(q.yaw if sd_>0 else q.yaw+math.pi))
        o.lines=getattr(o,'lines',[])+[mv]
    def poles(o,side,step,off=1.5,s0=None):
        for s in np.arange(o.q['s'][0]+(s0 or 5),o.q['s'][1]+120,step):
            w=float(wl(np.array(SA+s)) if side<0 else wr(np.array(SA+s)))+off;pole(*o.pl(SA+s,side*w),2.1,o.rng.normal(0,.03))
def dress(o):
    k=o.k;lin_=lambda a,v:(lambda t:SA+a+v*t);r=o.rng;c0=np.array(at((o.a+o.b)/2+30))
    BL=PAL[8];turns=lambda base,amp,per,ph:(lambda t:base+amp*math.sin(2*math.pi*t/per+ph))
    if k in(1,):
        h=o.head(SA-43);x,y=at(SA-41,26);kikilo((float(x),float(y)),h,o.gz(SA-41,15)-.15)
        q=kiosk();q.location=o.pl(SA-28,-14.5,-.1);q.rotation_euler=(0,0,-h+.12)
        def place(u,v):x,y=at(SA-22+u,-9.5-v);return (float(x),float(y),o.gz(SA-22+u,-9.5-v))
        q=terrace(place);q.location=o.pl(SA-21,-8.6);q.rotation_euler=(0,0,-h+.25)
        q=cabin_blue();q.location=o.pl(SA+14,21,-.1);q.rotation_euler=(0,0,-h-.15)
        q=snowmobile();q.location=o.pl(SA-13,13);q.rotation_euler=(0,0,-h+.8)
        fence([o.pl(SA-30+i*.2,-10.6-i*1.3) for i in range(4)],'#c02a35',.8)
        o.stand(-8,5.2,h+.5,PAL[2]|dict(pants=lin('#d8b21c')));o.stand(3,2.2,h-1.,PAL[3]);o.stand(-30,9.5,h+2.2);o.stand(-29,11,h-.8);o.stand(-26.5,12,h+3);o.stand(-19,-10.5,h+1.4);o.stand(-10,-12.5,h-2);o.stand(-12.,-11.3,h+.6)
        o.rider(BL,'board',lin_(2,4.),turns(3.5,.8,4,0),h=.035,base=dict(w=.26,c=.35,arm=.5,side=1))
        o.poles(-1,38,2.2,75);tw=[0,60,160,260,360,470,580,700,820,940,1060,1180,1290]
        o.ropeway('Kikilo',tw,[5.5]+[10.5]*11+[6],2.9,3.,24,None,np.array(at(SA-40,40)),260)
    if k==2:o.poles(-1,27,1.7,11)
    if k==3:
        o.poles(-1,44,2.4,52)
        sf=lambda t:SA+424+9.35*t+(-3.2+3.0*t-.13*t*t if t<11 else 0);o.rider(HERO,'ski',sf,lambda t:2.75-1.75*ss(1.2,4.8,t)+.10*math.sin(t*1.3),True,.0135,base=dict(c=.16,w=.12,arm=.26,reach=.28,fwd=.16))
        q=kiosk();q.location=o.pl(SA+590,52,-.3)
    if k in(3,4,5):
        L=1235;tw=[0]+[l for l in (22,95,180,265,350,435,555,640,725,815,905,1000,1100,1190)]+[L]
        o.ropeway('New Goodaura',tw,[6.5,9]+[11.]*12+[8,6],3.0,4.6,21,None,c0,560 if k!=4 else 430)
    if k in(5,6,3,4):
        o.ropeway('Goodaura',[tuple(p) for p in lift('Goodaura')],[6]+[12.5]*(len(lift('Goodaura'))-2)+[6],3.3,5.,64 if k!=6 else 46,cabin('#7c2026'),c0,900 if k!=6 else 600,True)
        o.ropeway('Soliko',[tuple(p) for p in lift('Soliko')],[6]+[11.]*(len(lift('Soliko'))-2)+[6],3.0,4.6,30,None,c0,800,occ=(0,4))
    if k==4:
        o.poles(-1,30,2.,16);o.rider(HERO,'ski',lambda t:o.cam(t)[4]+11.5-3.6*ss(1,6.5,t),lambda t:1.6+.55*math.sin(t*1.05),True,.0135,base=dict(c=.18,arm=.3,reach=.3,fwd=.18))
        o.rider(BL,'board',lin_(608,3.2),turns(13,1.4,5,1),h=.035,base=dict(w=.26,c=.4,arm=.5,side=-1));o.rider(PAL[4],'ski',lin_(628,3.),turns(10.5,1.,4,2),h=.035);o.rider(PAL[6],'ski',lin_(645,5.),turns(3,2,4,0),h=.04);o.stand(640,9,1.);o.stand(641.5,10,2.4)
    if k==5:
        o.rider(HERO,'ski',lambda t:o.cam(t)[4]+7.6+2.6*ss(0,6,t),lambda t:o.cam(t)[5]*.35+3.4+2.3*math.sin(2*math.pi*t/3.5+.6),True,.0135,base=dict(c=.30,arm=.34,reach=.36,fwd=.24))
        o.rider(dict(PAL[0],pack=lin('#23262c')),'ski',lin_(683,12.2),turns(9.5,2.2,3.9,2.),h=.024);o.rider(PAL[10],'ski',lin_(706,9),turns(15,2.5,4.2,1.),h=.035);o.rider(BL,'board',lin_(716,7),turns(-4,3,5,.5),h=.035,base=dict(w=.26,c=.4,arm=.55,side=1));o.rider(PAL[1],'ski',lin_(760,8),turns(2,5,5,2),h=.045);o.rider(PAL[7],'ski',lin_(775,6),turns(10,4,5,0),h=.045)
        for a in range(4):o.stand(700+a*1.6,-10-a*.7,r.uniform(0,6),h=.03)
    if k==6:
        o.rider(HERO,'ski',lambda t:o.cam(t)[4]+10.5+1.5*math.sin(t*.7),lambda t:o.cam(t)[5]*.35+2.2+2.5*math.sin(2*math.pi*t/3.4+2.2),True,.0135,base=dict(c=.30,arm=.34,reach=.36,fwd=.24))
        o.rider(PAL[3],'ski',lin_(1000,10),turns(-8,3,4,1),h=.035);o.rider(PAL[0],'ski',lin_(1022,9),turns(-11,3,4.4,2.5),h=.035);o.rider(PAL[5],'ski',lin_(1060,7),turns(8,4,5,0),h=.045)
        village((-330,-600),330)
    if k==7:
        L=1235;tw=[0]+[l for l in (22,95,180,265,350,435,555,640,725,815,905,1000,1100,1190)]+[L];o.ropeway('New Goodaura',tw,[6.5,9]+[11.]*12+[8,6],3.0,4.6,21,None,c0,420)
        village((-330,-650),460)
        o.rider(BL,'ski',lin_(1272,9.5),turns(-6,2.5,4.4,1),h=.028);o.rider(PAL[2],'ski',lin_(1312,8),turns(2,4,5,2),h=.04);o.rider(PAL[7],'board',lin_(1345,6),turns(8,3,5,0),h=.04,base=dict(w=.26,c=.4,arm=.5));o.stand(1366,-7,2.);o.stand(1367,-8.4,.4);o.stand(1372,3,1.);[o.stand(1385+i*3.,-6+i*1.7%9,i) for i in range(7)]
        fence([o.pl(SA+1322+i*4,-11.5-.1*i) for i in range(14)],'#2f6fb0',1.3)
    if k==8:
        L=1235;tw=[0]+[l for l in (22,95,180,265,350,435,555)]+[640];o.ropeway('New Goodaura',tw,[6.0,9]+[11.]*6+[11],3.0,2.2,21,None,c0,420)
        village((-330,-680),480);a,b=lift('New Goodaura');u=(b-a)/np.hypot(*(b-a));p=a-u*2
        q=base_station();s_,d_=sd(p[:1],p[1:]);q.location=(*p,o.gz(s_[0],d_[0]-6)-.2);q.rotation_euler=(0,0,math.atan2(u[1],u[0]))
        h=o.head(SA+1450);B=Build();pk=M('flag',lin('#d8587c'),r=.7);B.tube([(0,0,0),(0,0,4.6)],.03,GREY());yy=np.linspace(0,1,8);v=np.array([(x_*.95+.03,.10*math.sin(x_*5+z_*1.3),1.0+z_) for z_ in np.linspace(0,3.5,12) for x_ in yy]);B.add(v,grid_faces(12,8),pk);q=B.obj('flag',True);q.location=o.pl(SA+1462,9.5);q.rotation_euler=(0,0,-h)
        fence([o.pl(SA+1404+i*4,12.5+.35*i) for i in range(9)],'#2f86c8',1.4)
        rr=np.random.default_rng(12)
        for i in range(46):
            a_=rr.uniform(0,1);s=1474+22*rr.random()**1.3;d=rr.normal(6,4.2) if i%3 else rr.uniform(-16,12);o.stand(s,d,rr.uniform(0,6.28),kind='ski' if rr.random()<.8 else 'board',h=.032)
        for s,d in((1452,-8.),(1453.2,-9.),(1454,-7.4),(1466,-13),(1467,-12),(1460,8.2),(1461,7)):o.stand(s,d,rr.uniform(0,6.28),h=.026)
        o.rider(PAL[1],'board',lin_(1444,5.4),turns(1.5,1.6,5,.4),h=.02,base=dict(w=.27,c=.35,arm=.5,side=1));o.rider(PAL[2]|dict(pants=lin('#15171d')),'ski',lin_(1412,7.0),turns(-5,.8,4,0),h=.022);o.rider(PAL[9],'ski',lin_(1430,6),turns(-10,1,4,1),h=.03)
if __name__=='__main__':
    k,fr,W,spp,out=int(sys.argv[1]),sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),sys.argv[5];os.makedirs(out,exist_ok=True);t0=time.time()
    sc=reset();world(sc,np.load(S+'w/sky.npy'));sun(sc);o=Shot(k);dress(o);m=(o.a+o.b)/2+20
    x,y=at(m);polar(x,y,[snowfar()],o.hole,yaw=math.degrees(o.head(m)));cam=camera(sc,o.q['fov'],W,W*9//16)
    for n_ in('strip','terrain'):bpy.data.objects[n_].pass_index=2
    cy=sc.cycles;cy.samples=spp;cy.use_denoising=True;cy.denoiser='OPENIMAGEDENOISE';cy.denoising_prefilter=os.environ.get('PF','FAST');cy.max_bounces=3;cy.diffuse_bounces=2;cy.glossy_bounces=2;cy.transparent_max_bounces=6;cy.use_adaptive_sampling=False;cy.caustics_reflective=False;cy.caustics_refractive=False;cy.sample_clamp_indirect=4
    sc.render.use_persistent_data=True;sc.render.use_simplify=False
    vl=sc.view_layers[0];vl.use_pass_z=True;vl.use_pass_object_index=True;sc.render.image_settings.media_type='MULTI_LAYER_IMAGE';sc.render.image_settings.file_format='OPEN_EXR_MULTILAYER';sc.render.image_settings.color_depth='16';sc.render.image_settings.exr_codec='ZIP'
    F=range(o.n) if fr=='all' else range(*[int(q) if q else d_ for q,d_ in zip((fr+'::').split(':')[:3],(0,o.n,1))]) if ':' in fr else [int(q) for q in fr.split(',')]
    print('built',round(time.time()-t0,1),'frames',o.n,flush=True)
    for f in F:
        if f>=o.n:break
        p=f'{out}/s{k}_{f:04d}'
        if os.path.exists(p+'.exr') and os.path.exists(p+'.npy'):continue
        t=time.time();o.update(f)
        for m_ in o.mv:m_['ob'].pass_index=1
        e,yw,pi,ro,s,d=o.cam(f/FPS);look(cam,e,yw,pi,ro);cy.seed=f*7+k*1000
        e2=o.cam((f+.25)/FPS)[:4]
        sc.render.filepath=p+'.tmp.exr';bpy.ops.render.render(write_still=True);np.save(p+'.npy',np.array([*e,yw,pi,ro,*e2[0],*e2[1:],math.radians(o.q['fov'])]));os.replace(p+'.tmp.exr',p+'.exr')
        print('frame',k,f,round(time.time()-t,1),flush=True)
