from world import *
from bl import *
def snowfar():
    m=bpy.data.materials.new('mountain');t=NT(m);g=t.n('ShaderNodeNewGeometry')
    rk=t.attr('rock').outputs['Fac']
    P_=g.outputs['Position'];N_=lambda sc,de,ro,**k:t.n('ShaderNodeTexNoise',{'Scale':sc,'Detail':de,'Roughness':ro,'Vector':t.n('ShaderNodeMapping',{'Vector':P_,**k}).outputs[0]}).outputs[0]
    # ledges: noise squeezed in height gives broken bands, a second one gives the snow that sticks between them
    nz=N_(.012,12.,.74,Scale=(1.,1.,2.4));fi=N_(.045,8.,.72,Scale=(1.,1.,3.2))
    q=t.m('ADD',rk,t.m('ADD',t.m('MULTIPLY',t.m('SUBTRACT',nz,.5),2.1),t.m('MULTIPLY',t.m('SUBTRACT',fi,.5),2.3)))
    f=t.ramp(q,[(.60,0.),(.80,.80),(1.,.93)])
    n2=N_(.09,9.,.7,Scale=(1.,1.,2.5))
    rock=t.mix(t.ramp(n2,[(.36,0.),(.64,1.)]),(.050,.044,.040),(.27,.235,.205))
    c=t.mix(f,(.86,.88,.90),rock)
    bp=t.n('ShaderNodeBump',{'Height':t.n('ShaderNodeTexNoise',{'Scale':.05,'Detail':10.,'Roughness':.62,'Vector':g.outputs['Position']}).outputs[0],'Distance':t.attr('bmp').outputs['Fac']})
    H=np.load(S+'w/wild.npy');im=bpy.data.images.new('wild',H.shape[1],H.shape[0],float_buffer=True,alpha=False);im.colorspace_settings.name='Non-Color';im.pixels.foreach_set(np.repeat(H[...,None],4,2).ravel());im.pack()
    uv=t.n('ShaderNodeMapping',{'Vector':g.outputs['Position'],'Location':(900/1600,560/1320,0.),'Scale':(1/1600,1/1320,0.)}).outputs[0]
    wl_=t.n('ShaderNodeTexImage',{'Vector':uv},image=im,extension='CLIP').outputs[0]
    wd=t.n('ShaderNodeTexNoise',{'Scale':.55,'Detail':8.,'Roughness':.66,'Distortion':.7,'Vector':t.n('ShaderNodeMapping',{'Vector':g.outputs['Position'],'Scale':(1.,.4,1.),'Rotation':(0.,0.,.6)}).outputs[0]}).outputs[0]
    b2=t.n('ShaderNodeBump',{'Height':t.m('ADD',t.m('MULTIPLY',wd,.30),t.m('MULTIPLY',wl_,1.5)),'Distance':1.,'Normal':bp.outputs[0]})
    b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':c,'Roughness':.75,'Specular IOR Level':.15,'Normal':b2.outputs[0]});t.out(b.outputs[0]);return m
_FL=None
def flutes(x,y):
    global _FL
    if _FL is None:_FL=np.load(S+'w/flute.npy')
    q=[(np.asarray(y)+10500)/8.,(np.asarray(x)+10500)/8.];return [map_coordinates(f,q,order=1,mode='nearest') for f in _FL]
def macro(x,y,s=None,d=None):
    """shaped ground plus what the 30 m elevation data cannot hold: gullies on steep faces, small wind relief close by"""
    r=np.hypot(x,y);z=shaped(x,y,s,d)
    e=12.;gx=(ground(x+e,y)-ground(x-e,y))/(2*e);gy=(ground(x,y+e)-ground(x,y-e))/(2*e);sl=np.hypot(gx,gy)
    if s is None:s,d=sd(x,y)
    off=ss(0,40,np.maximum(-d-wl(s),d-wr(s)))
    far=ss(700,2200,r)
    fa,fb=flutes(x,y);st_=np.clip(sl-.28,0,.7)
    gu=(fa*15+fb*5.5)*st_*far*(1-ss(8500,10300,np.maximum(abs(x),abs(y))))+fbm(x/90,y/90,47,4)*6*np.clip(sl,0,.7)*far
    sm=(fbm(x/38,y/38,11,3)*.9+fbm(x/9,y/9,15,3)*.12)*off*(.5+1.6*np.clip(sl,0,.8))*(1-far*.5)
    return z+gu+sm,sl+.16*np.clip(fa,-1,1)*st_*far
def polar(cx,cy,mat,hole=None,yaw=225.,r0=1.2,r1=70000,name='terrain'):
    r=np.r_[r0*(300/r0)**np.linspace(0,1,230,endpoint=False),300*(1500/300)**np.linspace(0,1,190,endpoint=False),np.arange(1500,9000,15.),9000*(r1/9000)**np.linspace(0,1,130)]
    # finer where the camera looks (compass 120..330), coarse behind it
    q=np.radians(np.r_[np.linspace(yaw-85,yaw+85,2300,endpoint=False),np.linspace(yaw+85,yaw+275,420,endpoint=False)]);a=q;nr,na=len(r),len(a)
    R,A=np.meshgrid(r,a,indexing='ij');x=cx+R*np.sin(A);y=cy+R*np.cos(A)
    s,d=sd(x,y);z,sl=macro(x,y,s,d)
    z=z-np.where(R>5000,R*R/(2*6371000*1.15),0)
    if hole is not None:z=z-hole(x,y)
    rock=ss(.62,1.25,sl)*.9*ss(500,1500,np.hypot(x,y))+.0
    rock=np.where(z<1950,np.maximum(rock,ss(.50,.95,sl)*.8),rock)
    v=np.c_[x.ravel(),y.ravel(),z.ravel()]
    return mesh(name,v,grid_faces(nr,na,True)[:,::-1],mat,{'rock':rock.ravel(),'bmp':(np.clip(np.hypot(x,y)/900,.03,9.)*np.clip(sl*1.6,.15,1)).ravel()})
