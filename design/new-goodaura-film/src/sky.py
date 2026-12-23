import bpy,numpy as np,math,cv2,os
os.environ['OPENCV_IO_ENABLE_OPENEXR']='1'
from bake import vn,B
import numba as nb
SAZ,SEL=152.,20.6     # 10 January, about 11:15 local
@nb.njit(parallel=True,fastmath=True)
def cirrus(W,H):
    A=np.zeros((H,W),np.float32)
    for j in nb.prange(H):
        el=(.5-(j+.5)/H)*np.pi
        if el<.004: continue
        for i in range(W):
            az=(i+.5)/W*2*np.pi; r=1/(np.tan(el)+.035); x=np.sin(az)*r; y=np.cos(az)*r
            a=.60; u=x*np.cos(a)+y*np.sin(a); v=y*np.cos(a)-x*np.sin(a)
            wx=.7*vn(u*.5,v*.5,1)+.25*vn(u*1.7,v*1.7,2); f=0.; am=.5; p=1.
            for k in range(7): f+=am*vn((u*.42+wx)*p,(v*1.5+wx*.8)*p,10+k); am*=.55; p*=2.05
            g=0.; am=.5; p=1.
            for k in range(6): g+=am*vn((u*.16+3)*p,(v*.42+wx*.3)*p,30+k); am*=.5; p*=2.1
            c=max(0.,g*1.5+.14)*(.55+.9*max(0.,f+.32)); c+=.35*max(0.,f-.12)*max(0.,g+.45)
            A[j,i]=min(1.,c)*min(1.,el/.03)
    return A
@nb.njit(parallel=True,fastmath=True)
def cirrus_v(W,H):
    A=np.zeros((H,W),np.float32)
    for j in nb.prange(H):
        el=np.radians(44-(j+.5)*.05)
        for i in range(W):
            if el<.002: A[j,i]=0; continue
            az=np.radians(130+(i+.5)*.05); r=1/(np.tan(el)+.06); x=np.sin(az)*r; y=np.cos(az)*r
            a=2.45; u=x*np.cos(a)+y*np.sin(a); v=y*np.cos(a)-x*np.sin(a)
            wx=.8*vn(u*.35,v*.5,1)+.3*vn(u*1.3,v*1.5,2); f=0.; am=.5; p=1.
            for k in range(8): f+=am*vn((u*.34+wx*.5)*p+k*3.1,(v*1.25+wx*.6)*p+k*1.7,10+k); am*=.56; p*=1.95
            g=0.; am=.5; p=1.
            for k in range(6): g+=am*vn((u*.13+3.3)*p+k*1.3,(v*.30+wx*.25+.6)*p+k*2.1,30+k); am*=.5; p*=2.05
            c=max(0.,g*1.7+.42)*(.45+1.1*max(0.,f+.30))
            A[j,i]=1-np.exp(-1.25*c)
    return A
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.engine='CYCLES'; w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; nt=w.node_tree
    t=nt.nodes.new('ShaderNodeTexSky'); print([e.identifier for e in t.bl_rna.properties['sky_type'].enum_items]); t.sky_type='MULTIPLE_SCATTERING'; t.sun_disc=False; t.sun_elevation=math.radians(SEL); t.sun_rotation=math.radians(SAZ); t.altitude=2300
    for k,v in dict(air_density=1.,aerosol_density=.6,ozone_density=1.).items():
        if hasattr(t,k): setattr(t,k,v)
    nt.links.new(t.outputs[0],nt.nodes['Background'].inputs[0])
    c=bpy.data.cameras.new('c'); c.type='PANO'; c.panorama_type='EQUIRECTANGULAR'; o=bpy.data.objects.new('c',c); o.rotation_euler=(math.pi/2,0,0); sc.collection.objects.link(o); sc.camera=o
    r=sc.render; r.resolution_x=2048; r.resolution_y=1024; sc.cycles.samples=1; r.image_settings.file_format='OPEN_EXR'; r.filepath=B+'sky0.exr'; sc.view_settings.view_transform='Raw'; bpy.ops.render.render(write_still=True)
    import OpenEXR; e=OpenEXR.File(B+'sky0.exr').channels(); a=e['RGB'].pixels if 'RGB' in e else e['RGBA'].pixels[...,:3]; a=np.asarray(a,np.float32)
    # camera looks at +Y (north) in the middle; shift so column 0 = north, x -> azimuth clockwise
    a=np.roll(a,1024,1); W,H=4096,2048; a=cv2.resize(a,(W,H),interpolation=cv2.INTER_LINEAR)
    el=(.5-(np.arange(H)+.5)/H)*np.pi; az=(np.arange(W)+.5)/W*2*np.pi; ce=np.clip(np.sin(el),0,1)[:,None]*np.cos(el)[:,None]*(np.pi/H)*(2*np.pi/W)
    E=(a*ce[...,None]).sum((0,1)); print('sky irradiance',E); a/=E.mean()
    k=np.argmax(a.mean(-1)[H//2-300]); print('brightest azimuth',np.degrees(az[k]),'zenith',a[5,0],'horizon N/W',a[H//2-20,0],a[H//2-20,W*3//4])
    g=a.mean(-1,keepdims=True); a=np.minimum(a*.45+g*.55,40); a[H//2:]=np.array([.60,.64,.70]); E=(a*ce[...,None]).sum((0,1)); a/=E.mean(); print('light',E/E.mean()); np.save(B+'sky.npy',a.astype(np.float32))
    # what the camera sees: azimuth 130..350, elevation -1..44, 0.05 degree
    W,H=4400,900; C=cirrus_v(W,H); np.save(B+'cirrus.npy',C)
