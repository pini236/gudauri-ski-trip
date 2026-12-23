"""The whole run in one take, rendered in pieces that share one clock. full.py PIECE FRAMES(all|a,b|start:end:step in film frames) W SPP OUTDIR ; full.py plan"""
import os,sys;sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
HERE=os.path.dirname(os.path.abspath(__file__))+'/'
import film as F;from film import *
from scipy.interpolate import PchipInterpolator as PC
OV=8;STEP=84.
K=lambda *p:(lambda q:PC(*np.array(q,float).T,extrapolate=True))(p)
Kl=lambda *p:(lambda s:np.interp(s,*np.array(p,float).T))
SP=Kl((-90,11.4),(0,11.8),(300,11.6),(560,11.4),(650,11.8),(720,12.6),(900,13.4),(1100,13.6),(1330,13.2),(1395,11.4),(1435,8.),(1458,3.6),(1465,1.6))
_s=np.arange(-90,1465.01,.25);_t=np.r_[0,np.cumsum(.25/SP(_s[:-1]+.125))];DUR=float(_t[-1]);N=int(DUR*FPS)
_sm=gaussian_filter1d(np.interp(np.arange(0,DUR+2,.02),_t,_s),25,mode='nearest');_tt=np.arange(0,DUR+2,.02)
CS=lambda t:float(np.interp(t,_tt,_sm));TS=lambda s:float(np.interp(s,_sm,_tt))
DK_=K((-90,1.5),(-22,.5),(60,.2),(128,0),(182,.6),(300,.3),(424,-.4),(482,.2),(538,1.2),(612,2),(668,3),(746,0),(860,1.5),(968,2),(1040,0),(1140,-1),(1243,1),(1346,4),(1396,0),(1450,-2.5),(1480,-2.5))
SW=Kl((-90,.35),(590,.35),(660,1.6),(1040,1.8),(1110,1.5),(1230,1.2),(1340,1.1),(1390,.35),(1465,.1))
LK=K((-90,2),(-22,3),(60,2),(128,-3),(182,-2),(300,1),(424,0),(482,-2),(538,-6),(600,-2),(668,9),(746,8),(860,1),(968,-4),(1040,6),(1140,4),(1243,-2),(1346,-12),(1396,-3),(1464,8),(1500,8))
PT=K((-90,-6.5),(128,-8),(300,-7.8),(424,-7.5),(482,-7),(538,-4.5),(612,-5),(668,-7.5),(968,-6.5),(1243,-6),(1396,-4.5),(1500,-4.5))
def cd(t):return float(DK_(CS(t)))+float(SW(CS(t)))*math.sin(2*math.pi*t/4.6)
def pieces():
    a=-90.;P=[]
    while a<1465-20:b=min(a+STEP,1465);b=1465 if 1465-b<30 else b;P.append((a,b));a=b
    return P
class Full(Shot):
    def __init__(o,i):
        a,b=pieces()[i];o.i=i;o.f0=max(0,int(TS(a)*FPS));o.f1=min(N,int(TS(b)*FPS)+OV) if b<1465 else N
        q=lambda v:round(v/.525)*.525
        o.a,o.b=SA+a,SA+b;o.sa,o.sb=q(SA+a-9),q(min(SA+b+152,SA+1545));o.k=0;o.q=dict(s=(a,b),fov=100)
        o.st,o.hz,o.hole=strip(o.sa,o.sb);o.mv=[];o.rng=np.random.default_rng(1);o.mid=np.array(at((o.a+o.b)/2+30));o.tm=(o.f0+o.f1)/2/FPS;o.lines=[]
    def gz(o,s,d):
        if o.sa+1<s<o.sb-3 and -39<d<41:return o.hz(float(s),float(d))
        x,y=at(s,d);return float(macro(np.array([x]),np.array([y]))[0][0])
    def cam(o,t):
        s=SA+CS(t)+.3*nz(t,.4,1);dd=lambda t_:cd(t_);d=dd(t);sw=float(SW(s-SA));x,y=at(s,d);v=max(2.,(CS(t+.1)-CS(t-.1))/.2)
        z=np.mean([o.gz(s+e,d) for e in(-.8,-.3,.2,.8)])+1.74+.018*nz(t,2.6,2)-.05*min(1,max(0,sw-.35))*abs(math.sin(math.pi*t/2.3))
        turn=(dd(t+.05)-dd(t-.05))/.1/v;hs=o.head(s+4)+np.mean([math.remainder(o.head(s+e)-o.head(s+4),2*math.pi) for e in(4,10,16,22)])
        yaw=hs+turn*.35+math.radians(float(LK(s-SA))+1.3*nz(t,.55,3)+.22*nz(t,3.1,4))
        sl=np.mean([(o.gz(s+14+e,d)-o.gz(s-2+e,d))/16 for e in(-1.,0.,1.)])
        pit=math.radians(float(PT(s-SA)))+math.atan(sl)*.55+math.radians(.8*nz(t,.5,5)+.25*nz(t,3.7,6))
        rol=math.radians(1.1*nz(t,.45,7)+.2*nz(t,3.3,8))-math.sin(2*math.pi*t/4.6)*.035*min(1,max(0,(sw-.35)/1.2))
        return (float(x),float(y),float(z)),yaw,pit,rol,s,d
    def near_(o,s,back=14,fwd=245):return o.q['s'][0]-back<s<o.q['s'][1]+fwd
    def rider(o,n,look,kind,sf,df,hero=False,h=.026,base=None):
        """n: the skier's own number; only those within sight during this piece are built"""
        g=[sf(f/FPS)-SA-CS(f/FPS) for f in range(o.f0,o.f1+1,10)]
        if hero or (min(g)<250 and max(g)>-12):o.mv.append(dict(look=look,kind=kind,s=sf,d=df,hero=hero,h=h,base=base or {},hold=1,ob=None,last=-99,seed=n))
    def stand(o,n,s,d,yaw,c=None,kind='ski',h=.03):
        if not o.near_(s):return
        o.rng=np.random.default_rng(900+n);return Shot.stand(o,s,d,yaw,c,kind,None,h)
    def ropeway(o,name,tw,hts,half,speed,gap,car,R=420,gond=False,occ=(3,5,0,6,2),near=None):
        near=o.mid if near is None else near
        a=lift(name)[0];b=lift(name)[-1];L=np.hypot(*(b-a));u=(b-a)/L;pts=np.array([a+u*l for l in tw]) if np.isscalar(tw[0]) else np.array(tw)
        zg=[float(shaped(np.array([p[0]]),np.array([p[1]]))[0]) for p in pts];q=Line(pts,zg,hts,half,speed,gap)
        for p,z,h in zip(pts[1:-1],zg[1:-1],hts[1:-1]):
            if np.hypot(*(p-near))<R*1.6:s_,d_=sd(p[:1],p[1:]);tower(p[0],p[1],o.gz(s_[0],d_[0]),q.yaw,h-.35,gond)
        q.ropes();var=[car] if gond else [chair(n,np.random.default_rng(50+j)) for j,n in enumerate(occ)];items=[];LL=q.l[-1]-q.l[0]
        for l,sd_,k in q.carriers(near,R,o.tm):
            if gond:ob=link(car,name='g')
            else:
                pt=var[k%len(var)] if sd_>0 else var[min(2,len(var)-1)] if k%3 else var[0];ob=link(pt[0]);[link(dd_,lc,0,ob) for dd_,lc in pt[1:]]
            items.append((ob,l,sd_))
        def mv(t):
            for ob,l,sd_ in items:
                p=q.pos(q.l[0]+(l+sd_*speed*t)%LL,sd_);ob.location=tuple(p);ob.rotation_euler=(0,0,-(q.yaw if sd_>0 else q.yaw+math.pi))
        o.lines.append(mv)
# ------------------------------------------------------------ who else is on the run
def met(c,gap,v):
    """someone moving at v who is gap metres ahead of the camera when it passes c"""
    t0=TS(c);return lambda t:SA+c+gap+v*(t-t0)
def upto(sf,end,r=14.):
    """the same, but stopping gently at end"""
    def g(t):
        x=sf(t)-SA-end;return SA+end+(x if x<-r else -r*math.exp(-(x+r)/r))
    return g
_gap=K((380,-13),(412,-6),(424,-2.5),(436,2.5),(455,8.5),(500,17),(545,25),(585,20),(630,11.5),(668,8),(746,10.5),(860,11),(1000,11.5),(1050,13),(1085,12),(1105,9),(1125,3),(1145,-8),(1160,-18),(1300,-150))
def hero_s(t):c=CS(t);return SA+c+float(_gap(np.clip(c,300,1300)))
_ha=Kl((400,0),(600,0),(650,2.0),(746,2.4),(1000,2.5),(1060,1.8),(1090,0));_hd=K((380,3.0),(424,2.75),(445,2.4),(470,1.2),(520,1.4),(600,2.2),(668,4.4),(746,2.4),(860,3.6),(968,3.2),(1040,.5),(1080,-6),(1110,-10.),(1145,-12),(1300,-12))
def hero_d(t):c=CS(t);return float(_hd(c))+float(_ha(c))*math.sin(2*math.pi*t/3.5+.6)
def dress(o):
    BL=PAL[8];T=lambda base,amp,per,ph:(lambda t:base+amp*math.sin(2*math.pi*t/per+ph));H=lambda s:o.head(SA+s);near=o.near_
    BD=dict(w=.26,c=.38,arm=.5,side=1)
    # ---- top: Kikilo
    if near(-40,30,90):
        h=H(-43);x,y=at(SA-41,26);kikilo((float(x),float(y)),h,o.gz(SA-41,15)-.15)
        q=kiosk();q.location=o.pl(SA-28,-14.5,-.1);q.rotation_euler=(0,0,-h+.12)
        def place(u,v):x,y=at(SA-22+u,-9.5-v);return (float(x),float(y),o.gz(SA-22+u,-9.5-v))
        q=terrace(place);q.location=o.pl(SA-21,-8.6);q.rotation_euler=(0,0,-h+.25)
        q=snowmobile();q.location=o.pl(SA-13,13);q.rotation_euler=(0,0,-h+.8)
        fence([o.pl(SA-30+i*.2,-10.6-i*1.3) for i in range(4)],'#c02a35',.8)
        o.ropeway('Kikilo',[0,60,160,260,360,470,580,700,820,940,1060,1180,1290],[5.5]+[10.5]*11+[6],2.9,3.,24,None,260,near=np.array(at(SA-40,40)))
    if near(14):h=H(-43);q=cabin_blue();q.location=o.pl(SA+14,21,-.1);q.rotation_euler=(0,0,-h-.15)
    h=H(-43)
    for i,(s,d,y,c) in enumerate(((-8,5.2,h+.5,PAL[2]|dict(pants=lin('#d8b21c'))),(3,3.2,h-1.,PAL[3]),(-30,9.5,h+2.2,None),(-29,11,h-.8,None),(-26.5,12,h+3,None),(-19,-10.5,h+1.4,None),(-10,-12.5,h-2,None),(-12,-11.3,h+.6,None))):o.stand(i,s,d,y,c)
    # ---- the cat track: poles, almost nobody
    r=np.random.default_rng(31)
    for i,s in enumerate(np.arange(38,650,41.)):
        s+=r.uniform(-5,5);f=r.uniform(1.6,2.5);le=r.normal(0,.03)
        if near(s):w=float(wl(np.array(SA+s)))+f;pole(*o.pl(SA+s,-w),2.1,le)
    if near(590):q=kiosk();q.location=o.pl(SA+590,52,-.3)
    # ---- lifts
    L=1235;tw=[0,22,95,180,265,350,435,555,640,725,815,905,1000,1100,1190,L];c0=o.q['s'][0]
    if c0>250:
        o.ropeway('New Goodaura',tw,[6.2,9]+[11.]*12+[8,6],3.0,4.6,21,None,560)
        o.ropeway('Soliko',[tuple(p) for p in lift('Soliko')],[6]+[11.]*(len(lift('Soliko'))-2)+[6],3.0,4.6,30,None,800,occ=(0,4))
        o.ropeway('Goodaura',[tuple(p) for p in lift('Goodaura')],[6]+[12.5]*(len(lift('Goodaura'))-2)+[6],3.3,5.,50,cabin('#7c2026'),900,True)
    if c0>560:village((-330,-620),470)
    # ---- moving
    o.rider(9,HERO,'ski',hero_s,hero_d,True,.0135,dict(c=.26,w=.125,arm=.31,reach=.33,fwd=.21)) if 330<o.q['s'][1] and o.q['s'][0]<1200 else None
    pk=dict(PAL[0],pack=lin('#23262c'))
    R=((11,BL,'board',(-60,44,4.,None),(4.6,.8,4,0),.03,BD),(12,PAL[4],'ski',(120,95,9.2,None),(5.4,1.,5,1),.028,None),(13,PAL[9],'ski',(300,150,10.2,None),(4.2,1.6,5,2),.03,None),
     (14,BL,'board',(575,42,3.4,None),(12.5,1.4,5,1),.03,BD|dict(side=-1)),(15,PAL[4],'ski',(590,36,3.,None),(10.,1.,4,2),.03,None),
     (16,pk,'ski',(690,19,12.5,None),(9.8,2.2,3.9,2.),.02,None),(17,PAL[10],'ski',(700,42,9.6,None),(15,2.5,4.2,1.),.026,None),(18,BL,'board',(705,60,7.4,None),(-6.5,2.5,5,.5),.03,BD),
     (19,PAL[1],'ski',(730,85,9.4,None),(8,3,5,2),.032,None),(20,PAL[7],'ski',(860,55,8.2,None),(-9,3,5,0),.03,None),(21,PAL[3],'ski',(985,38,10,None),(-9,2.6,4,1),.028,None),
     (22,PAL[0],'ski',(1000,58,9.4,None),(-13,2.6,4.4,2.5),.03,None),(23,PAL[5],'ski',(1010,70,7.6,None),(11,3,5,0),.03,None),(24,PAL[6],'ski',(1080,60,9.,None),(9,2.5,4.6,1),.03,None),
     (25,BL,'ski',(1250,30,9.6,None),(-7,2.2,4.4,1),.026,None),(26,PAL[2],'ski',(1262,58,8.4,None),(8.5,2.2,5,2),.028,None),(27,PAL[7],'board',(1290,60,6.6,None),(12,2,5,0),.03,BD),
     (28,PAL[10],'ski',(1170,70,10.4,None),(4,2.4,5,3),.03,None),(29,PAL[4],'board',(820,-30,15.2,None),(17,2,5,3),.028,BD),
     (30,PAL[1],'board',(1405,46,6.2,1470),(3.8,1.,5,.4),.02,dict(w=.27,c=.35,arm=.5,side=1)),(31,PAL[2]|dict(pants=lin('#15171d')),'ski',(1395,20,8.4,1466),(-8.5,.8,4,0),.022,None),(32,PAL[9],'ski',(1405,28,7.4,1468),(-12,.8,4,1),.026,None))
    if os.path.exists(HERE+'tune.npy'):   # found by plan(): small shifts that keep everyone apart
        Q=np.load(HERE+'tune.npy');R=tuple((n,c,kd,(m_[0],m_[1]+q[0],m_[2],m_[3]),(t_[0]+q[1],t_[1],t_[2],t_[3]+q[2]),hh,b) for (n,c,kd,m_,t_,hh,b),q in zip(R,Q))
    o.table=R;R=tuple((n,c,kd,met(*m_[:3]) if m_[3] is None else upto(met(*m_[:3]),m_[3]),T(*t_),hh,b) for n,c,kd,m_,t_,hh,b in R)
    for n,c,kd,sf,df,hh,b in R:o.rider(n,c,kd,sf,(lambda t,n=n,sf=sf,df=df:float(lane(n,sf(t),df(t)))),False,hh,b)
    # ---- standing
    S_=[(640,12,1.),(641.5,13,2.4),(700,-11,.3),(701.6,-11.7,2.),(703.2,-12.4,4.),(704.8,-13.1,5.5),(598,-13,1.),(600,-14.2,3.),(815,17,2.),(817,18.4,.5),(940,-19,1.),(1112,18,2.),(1113.5,19,5.),(1205,-17,1.5),(1366,-9,2.),(1367,-10.4,.4),(1372,9.5,1.)]+[(1385+i*3.,-8.5-i*1.7%7,i) for i in range(7)]
    for i,(s,d,y) in enumerate(S_):o.stand(40+i,s,d,y)
    # ---- the village end
    fence([o.pl(SA+1322+i*4,-11.5-.1*i) for i in range(14)],'#2f6fb0',1.3) if near(1340) else None
    if near(1480,0,330):
        a,b=lift('New Goodaura');u=(b-a)/np.hypot(*(b-a));p=a-u*2;q=base_station();s_,d_=sd(p[:1],p[1:]);q.location=(*p,o.gz(s_[0],d_[0]-6)-.2);q.rotation_euler=(0,0,math.atan2(u[1],u[0]))
    if near(1464):
        h=H(1450);B=Build();pm=M('flag',lin('#d8587c'),r=.7);B.tube([(0,0,0),(0,0,4.6)],.03,GREY());yy=np.linspace(0,1,8);v=np.array([(x_*.95+.03,.10*math.sin(x_*5+z_*1.3),1.0+z_) for z_ in np.linspace(0,3.5,12) for x_ in yy]);B.add(v,grid_faces(12,8),pm);q=B.obj('flag',True);q.location=o.pl(SA+1462,9.5);q.rotation_euler=(0,0,-h)
        fence([o.pl(SA+1404+i*4,12.5+.35*i) for i in range(9)],'#2f86c8',1.4)
    rr=np.random.default_rng(12)
    for i in range(52):s=1474+22*rr.random()**1.3;d=rr.normal(6,4.2) if i%3 else rr.uniform(-16,12);o.stand(100+i,s,d,rr.uniform(0,6.28),kind='ski' if rr.random()<.8 else 'board',h=.028)
    for i,(s,d) in enumerate(((1452,-10.),(1453.2,-11.),(1454,-9.6),(1466,-13),(1467,-12),(1460,8.2),(1461,7))):o.stand(200+i,s,d,rr.uniform(0,6.28),h=.026)
    return R
def lane(n,s,d):
    """keep inside the groomed width; those of the open slope come in from the hillside on the right after the cat track"""
    s=np.asarray(s,float);d=np.asarray(d,float);lim=np.where(d<0,wl(s),wr(s))-1.;e=d/(1+np.abs(d/lim)**6)**(1/6)
    if 16<=n<=29:u=ss(600+(n*37%60),735+(n*37%60),s-SA);e=e*u+(46+n*23%40)*(1-u)
    return e
def tune(R):
    t=np.arange(0,DUR,.1);cs=np.interp(t,_tt,_sm);C=np.c_[cs,[cd(x) for x in t]];Hh=np.c_[[hero_s(x)-SA for x in t],[hero_d(x) for x in t]];r=np.random.default_rng(2);done=[C,Hh];Q=[]
    for n,c,kd,m,b,hh,bb in R:
        best=None
        for tr in range(1500):
            g,dd,ph=(0,0,0) if tr==0 else (r.uniform(-14,14),r.uniform(-2.2,2.2),r.uniform(0,6.3))
            x=m[0]+m[1]+g+m[2]*(t-TS(m[0]));
            if m[3]:e=x-m[3];x=m[3]+np.where(e<-14,e,-14*np.exp(-(np.maximum(e,-14)+14)/14))
            X=np.c_[x,lane(n,SA+x,b[0]+dd+b[1]*np.sin(2*np.pi*t/b[2]+b[3]+ph))];w=(x-cs<240)&(x-cs>-15);q=min([np.where(w,np.hypot(*(X-Y).T),99).min()-(.8 if k==0 else 0) for k,Y in enumerate(done)])-.02*abs(g)-.1*abs(dd)
            q=min(q,2.9)
            if best is None or q>best[0]:best=(q,(g,dd,ph),X)
        print(n,np.round(best[0],2),np.round(best[1],1));Q.append(best[1]);done.append(best[2])
    np.save(HERE+'tune.npy',np.array(Q));print('saved')
def plan():
    """nobody may run through the camera, the leading skier or one another"""
    class D:pass
    o=D();got=[];o.near_=lambda *a:False;o.head=lambda s:0;o.q=dict(s=(0,900));o.pl=lambda *a:(0,0,0);o.rider=lambda n,look,kind,sf,df,hero=False,h=0,base=None:got.append((n,sf,df,hero));o.stand=lambda *a,**k:None;o.ropeway=lambda *a,**k:None
    global village;v0=village;village=lambda *a:None;dress(o);village=v0
    if len(sys.argv)>2:tune(o.table)
    t=np.arange(0,DUR,.08);P={n:np.array([[sf(x)-SA,df(x)] for x in t]) for n,sf,df,_ in got};P[0]=np.array([[CS(x),cd(x)] for x in t]);k=list(P)
    for i,a in enumerate(k):
        for b in k[i+1:]:
            q=np.hypot(*(P[a]-P[b]).T);ok=(P[a][:,0]-P[0][:,0]<230)&(P[a][:,0]-P[0][:,0]>-15);q=np.where(ok,q,99);j=q.argmin()
            if q[j]<2.3:print('CLOSE',a,b,round(q[j],2),'camera at',round(P[0][j,0]))
    for a in k:
        g=P[a][:,0]-P[0][:,0];w=(g>-3)&(g<220);acc=np.abs(np.diff(P[a],2,axis=0)/.0064)[w[1:-1]].max(0) if w.any() else 0.
        if a:print(a,'seen',round(float(P[0][w,0].min())) if w.any() else None,round(float(P[0][w,0].max())) if w.any() else None,'speed',np.round([np.diff(P[a][:,0]).min()/.08,np.diff(P[a][:,0]).max()/.08],1),'acc',np.round(acc,1))
    for i,(a,b) in enumerate(pieces()):print(i,a,b,max(0,int(TS(a)*FPS)),min(N,int(TS(b)*FPS)+OV))
    print('seconds',round(DUR,1),'frames',N,'to render',N+OV*(len(pieces())-1))
if __name__=='__main__':
    if sys.argv[1]=='plan':plan();sys.exit()
    i,fr,W,spp,out=int(sys.argv[1]),sys.argv[2],int(sys.argv[3]),int(sys.argv[4]),sys.argv[5];os.makedirs(out,exist_ok=True);t0=time.time()
    sc=reset();world(sc,np.load(S+'w/sky.npy'));sun(sc);o=Full(i);dress(o);m=(o.a+o.b)/2+20
    x,y=at(m);polar(x,y,[snowfar()],o.hole,yaw=math.degrees(o.head(m)));cam=camera(sc,100,W,W*9//16)
    for n_ in('strip','terrain'):bpy.data.objects[n_].pass_index=2
    cy=sc.cycles;cy.samples=spp;cy.use_denoising=True;cy.denoiser='OPENIMAGEDENOISE';cy.denoising_prefilter='FAST';cy.max_bounces=3;cy.diffuse_bounces=2;cy.glossy_bounces=2;cy.transparent_max_bounces=6;cy.use_adaptive_sampling=False;cy.caustics_reflective=False;cy.caustics_refractive=False;cy.sample_clamp_indirect=4
    sc.render.use_persistent_data=True;sc.render.use_simplify=False
    vl=sc.view_layers[0];vl.use_pass_z=True;vl.use_pass_object_index=True;sc.render.image_settings.media_type='MULTI_LAYER_IMAGE';sc.render.image_settings.file_format='OPEN_EXR_MULTILAYER';sc.render.image_settings.color_depth='16';sc.render.image_settings.exr_codec='ZIP'
    fs=range(o.f0,o.f1) if fr=='all' else [int(q) for q in fr.split(',')]
    print('built',round(time.time()-t0,1),'frames',o.f0,o.f1,'people',len(o.mv),flush=True)
    for f in fs:
        p=f'{out}/p{i:02d}_{f:05d}'
        if os.path.exists(p+'.exr') and os.path.exists(p+'.npy'):continue
        t=time.time();o.update(f)
        for m_ in o.mv:m_['ob'].pass_index=1
        e,yw,pi,ro,s,d=o.cam(f/FPS);look(cam,e,yw,pi,ro);cy.seed=f*7+3
        e2=o.cam((f+.25)/FPS)[:4]
        sc.render.filepath=p+'.tmp.exr';bpy.ops.render.render(write_still=True);np.save(p+'.npy',np.array([*e,yw,pi,ro,*e2[0],*e2[1:],math.radians(100)]));os.replace(p+'.tmp.exr',p+'.exr')
        print('frame',i,f,round(time.time()-t,1),flush=True)
