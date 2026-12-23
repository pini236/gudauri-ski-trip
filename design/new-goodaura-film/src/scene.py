import bpy,numpy as np,math,sys,os,time
import snow; from snow import B; from path import G
from sky import SAZ,SEL
O=np.array([250.,-3500.,2300.]); FOV=math.radians(88); FPS=30; SUB=4; SHUT=.16
def mesh(name,V,F,mats,smooth=True,mi=None,attrs=None):
    me=bpy.data.meshes.new(name); V=np.asarray(V,np.float32); F=np.asarray(F,np.int32); me.vertices.add(len(V)); me.vertices.foreach_set('co',V.ravel()); k=F.shape[1]
    me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(len(F),dtype=np.int32)*k)
    if mi is not None: me.polygons.foreach_set('material_index',np.asarray(mi,np.int32))
    me.update(); me.polygons.foreach_set('use_smooth',np.full(len(F),bool(smooth)))
    for m in mats: me.materials.append(m)
    for n,a in (attrs or {}).items():
        a=np.asarray(a,np.float32)
        if a.ndim==1: q=me.attributes.new(n,'FLOAT','POINT'); q.data.foreach_set('value',a)
        else: q=me.attributes.new(n,'FLOAT_COLOR','POINT'); q.data.foreach_set('color',np.c_[a,np.ones(len(a))].astype(np.float32).ravel())
    return me
def obj(name,me,loc=(0,0,0)): o=bpy.data.objects.new(name,me); o.location=loc; bpy.context.scene.collection.objects.link(o); return o
def grid(n,m): i=(np.arange(n-1)[:,None]*m+np.arange(m-1)[None]).ravel(); return np.stack([i,i+1,i+m+1,i+m],-1).astype(np.int32)
def mat(name,color=(.8,.8,.8),rough=.5,metal=0.,spec=.5,trans=0.,attr=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*color,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Specular IOR Level'].default_value=spec
    if trans: b.inputs['Alpha'].default_value=1-trans
    if attr: a=m.node_tree.nodes.new('ShaderNodeAttribute'); a.attribute_name=attr; m.node_tree.links.new(a.outputs['Color'],b.inputs['Base Color'])
    return m
def snowmat():
    m=bpy.data.materials.new('snow'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); N=nt.nodes.new; L=nt.links.new
    a=N('ShaderNodeAttribute'); a.attribute_name='tone'; c=N('ShaderNodeMix'); c.data_type='RGBA'; c.blend_type='MULTIPLY'; c.inputs[0].default_value=1; c.inputs[6].default_value=(.905,.918,.93,1); L(a.outputs['Fac'],c.inputs[7])
    d=N('ShaderNodeBsdfDiffuse'); L(c.outputs[2],d.inputs[0]); g=N('ShaderNodeBsdfAnisotropic') if hasattr(bpy.types,'ShaderNodeBsdfAnisotropic') else N('ShaderNodeBsdfGlossy'); g.inputs['Roughness'].default_value=.5
    x=N('ShaderNodeMixShader'); fr=N('ShaderNodeLayerWeight'); fr.inputs[0].default_value=.12; mm=N('ShaderNodeMath'); mm.operation='MULTIPLY'; mm.inputs[1].default_value=.13; L(fr.outputs['Fresnel'],mm.inputs[0]); L(mm.outputs[0],x.inputs[0]); L(d.outputs[0],x.inputs[1]); L(g.outputs[0],x.inputs[2])
    o=N('ShaderNodeOutputMaterial'); L(x.outputs[0],o.inputs[0]); return m
def farmat():
    m=bpy.data.materials.new('far'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); N=nt.nodes.new; L=nt.links.new
    a=N('ShaderNodeAttribute'); a.attribute_name='col'; d=N('ShaderNodeBsdfDiffuse'); L(a.outputs['Color'],d.inputs[0]); o=N('ShaderNodeOutputMaterial'); L(d.outputs[0],o.inputs[0]); return m
class Film:
    def __init__(s,W,H,spp,threads=4,objects=True):
        bpy.ops.wm.read_factory_settings(use_empty=True); sc=s.sc=bpy.context.scene; sc.render.engine='CYCLES'; s.w=snow.load(); s.R=np.load(B+'ride.npz'); s.W,s.H=W,H
        r=sc.render; r.resolution_x=W; r.resolution_y=H; r.threads_mode='FIXED'; r.threads=threads; r.fps=FPS; r.use_motion_blur=True; r.motion_blur_shutter=SHUT; r.film_transparent=True; r.use_persistent_data=os.environ.get('PD','0')=='1'; r.filter_size=1.35
        c=sc.cycles; c.device='CPU'; c.samples=spp; c.use_adaptive_sampling=False; c.use_denoising=False; c.max_bounces=4; c.diffuse_bounces=1; c.glossy_bounces=2; c.transmission_bounces=3; c.transparent_max_bounces=6; c.use_light_tree=False; c.caustics_reflective=c.caustics_refractive=False; c.sample_clamp_indirect=4; c.sample_clamp_direct=12
        sc.view_layers[0].use_pass_z=True; sc.view_layers[0].use_pass_normal=True; im=r.image_settings; 
        try: im.media_type='MULTI_LAYER_IMAGE'
        except Exception: pass
        im.file_format='OPEN_EXR_MULTILAYER'; im.color_depth='16'; im.exr_codec='ZIPS' if 0 else 'DWAA'
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; nt=w.node_tree; a=np.load(B+'sky.npy')[::4,::4]; a=np.roll(a,a.shape[1]//4,1)
        # blender equirect: centre column looks to +Y? u=.5 -> -Y.. solved in light test
        img=bpy.data.images.new('sky',a.shape[1],a.shape[0],float_buffer=True,is_data=True); q=np.ones((*a.shape[:2],4),np.float32); q[...,:3]=s.equi(np.load(B+'sky.npy')[::4,::4])[::-1]; img.pixels.foreach_set(q.ravel()); img.pack()
        t=nt.nodes.new('ShaderNodeTexEnvironment'); t.image=img; nt.links.new(t.outputs[0],nt.nodes['Background'].inputs[0]); w.cycles.sampling_method='NONE'
        L=bpy.data.lights.new('sun','SUN'); L.energy=6.6; L.color=(1,.945,.87); L.angle=math.radians(.9); o=s.sun=bpy.data.objects.new('sun',L); az,el=math.radians(SAZ),math.radians(SEL); o.rotation_euler=(math.pi/2-el,0,math.pi-az); sc.collection.objects.link(o)
        cam=s.cam=bpy.data.cameras.new('c'); cam.angle=FOV; cam.clip_end=60000; cam.clip_start=.05; co=s.co=bpy.data.objects.new('c',cam); co.rotation_mode='QUATERNION'; sc.collection.objects.link(co); sc.camera=co; s.keycam()
        s.sm=snowmat(); s.fm=farmat(); s.terrain=obj('snow',mesh('snow',np.zeros((4,3)),[[0,1,2,3]],[s.sm])); s.far(); s.th=None
        if objects:
            import things; s.T=things.Things(s)
        else: s.T=None
    def equi(s,a):
        # a: column = azimuth clockwise from north. Blender env: direction (x,y): u=-atan2(y,x)/2pi+.5
        n=a.shape[1]; u=(np.arange(n)+.5)/n; th=-(u-.5)*2*np.pi; az=(np.pi/2-th)%(2*np.pi); return a[:,(az/(2*np.pi)*n).astype(int)%n]
    def pose(s,i):
        from mathutils import Matrix
        R=s.R; y,p,r=R['yaw'][i],R['pitch'][i],R['roll'][i]
        M=Matrix.Rotation(-y,3,'Z')@Matrix.Rotation(math.pi/2+p,3,'X')@Matrix.Rotation(-r,3,'Z'); return (R['ex'][i]-O[0],R['ey'][i]-O[1],R['ez'][i]-O[2]),M
    def keycam(s):
        n=len(s.R['t']); 
        for f in range(-1,(n-8*SUB)//SUB+2):
            for h in (0,2):
                i=min(max(4*SUB+f*SUB+h,0),n-1); l,M=s.pose(i); s.co.location=l; s.co.rotation_quaternion=M.to_quaternion(); s.co.keyframe_insert('location',frame=f+h/SUB); s.co.keyframe_insert('rotation_quaternion',frame=f+h/SUB)
        for fc in s.curves(s.co):
            for k in fc.keyframe_points: k.interpolation='LINEAR'
    @staticmethod
    def curves(o):
        a=o.animation_data.action
        try: return list(a.fcurves)
        except Exception: return [f for l in a.layers for st in l.strips for b in st.channelbags for f in b.fcurves]
    def sharp(s,h,al,sec):
        # the wall across the valley, 5 m: rock breaks through the snow in thin crisp streaks along the fall line
        from scipy import ndimage as ni; import cv2
        x0,x1,y0,y1=-5500,1200,-9200,-2400; i0,i1=int((16000-y1)/10),int((16000-y0)/10); j0,j1=int((x0+16000)/10),int((x1+16000)/10)
        z=np.array(h[i0:i1,j0:j1],np.float32); c=np.array(al[i0:i1,j0:j1],np.float32); sn=np.load(G+'snow10.npy')[i0:i1,j0:j1]; n,m=z.shape; Z=cv2.resize(z,(m*2,n*2),interpolation=cv2.INTER_CUBIC); C=cv2.resize(c,(m*2,n*2),interpolation=cv2.INTER_CUBIC); Sn=cv2.resize(sn,(m*2,n*2),interpolation=cv2.INTER_CUBIC)
        yy,xx=np.mgrid[0:n*2,0:m*2].astype(np.float32); X=j0*10-16000+(xx+.5)*5; Y=16000-i0*10-(yy+.5)*5; g=ni.gaussian_filter(Z,3); gx=np.gradient(g,5,axis=1); gy=np.gradient(g,5,axis=0); sl=np.hypot(gx,gy)+1e-3
        w=ni.gaussian_filter(np.random.default_rng(21).standard_normal(Z.shape).astype(np.float32),.6); L=w.copy()
        for sg in(-1,1):
            px,py=xx.copy(),yy.copy()
            for k in range(9):
                a=np.clip(py+.5,0,2*n-1).astype(int),np.clip(px+.5,0,2*m-1).astype(int); px+=sg*gx[a]/sl[a]; py+=sg*gy[a]/sl[a]; L+=w[np.clip(py+.5,0,2*n-1).astype(int),np.clip(px+.5,0,2*m-1).astype(int)]*(1-k/10)
        L/=L.std(); q=ni.gaussian_filter(np.random.default_rng(22).standard_normal(Z.shape).astype(np.float32),2.2); q/=q.std()
        e=np.clip(Sn,0,1)-.5+.30*L+.16*q; k=np.clip(e/.22+.5,0,1); k=np.where(Sn>.93,1,k)[...,None]; rk=np.array([.105,.092,.082])*(1+.30*q+.22*L)[...,None].clip(.35,1.9); far=np.minimum(C,.95); snc=np.maximum(far,.80)*np.array([.99,1,1.012]); col=(rk*(1-k)+snc*k).astype(np.float32)
        Z=Z+np.clip((sl-.4)/.4,0,1)*(.75*L)+(1-k[...,0])*1.1*q
        dx,dy=X-O[0],Y-O[1]; r=np.hypot(dx,dy); az=np.degrees(np.arctan2(dx,dy))%360; V=np.stack([dx,dy,Z-r*r*.87/(2*6371000.)-O[2]],-1).reshape(-1,3); F=grid(2*n,2*m)[:,::-1]; ok=sec(r,az).ravel(); F=F[ok[F].all(1)]; u=np.unique(F); mp=np.full(len(V),-1); mp[u]=np.arange(len(u)); print('wall verts',len(u)); s.fS=obj('wall',mesh('wall',V[u],mp[F],[s.fm],attrs={'col':col.reshape(-1,3)[u]}))
    def far(s):
        h=np.load(G+'h10.npy',mmap_mode='r'); al=np.load(G+'alb10.npy',mmap_mode='r'); ox,oy=O[0],O[1]
        def patch(x0,x1,y0,y1,st,test):
            i0,i1=int((16000-y1)/10),int((16000-y0)/10); j0,j1=int((x0+16000)/10),int((x1+16000)/10); i0,j0=max(i0,0),max(j0,0); i1,j1=min(i1,3200),min(j1,3200)
            z=np.array(h[i0:i1:st,j0:j1:st]); c=np.array(al[i0:i1:st,j0:j1:st]); yy,xx=np.mgrid[i0:i1:st,j0:j1:st]; X=(xx+.5)*10-16000; Y=16000-(yy+.5)*10; dx,dy=X-ox,Y-oy; r2=dx*dx+dy*dy
            Z=z-r2*.87/(2*6371000.); V=np.stack([X-ox,Y-oy,Z-O[2]],-1).reshape(-1,3); F=grid(*z.shape)[:,::-1]; k=test(X,Y,np.sqrt(r2),np.degrees(np.arctan2(dx,dy))%360).ravel(); F=F[k[F].all(1)]; u=np.unique(F); mp=np.full(len(V),-1); mp[u]=np.arange(len(u)); return V[u],mp[F],c.reshape(-1,3)[u]
        inn=lambda X,Y:(X>-700)&(X<1000)&(Y>-4600)&(Y<-2850)
        sec=lambda r,az:(r>1720)&(r<5600)&(az>196)&(az<276)
        s.sharp(h,al,sec)
        a=patch(-7500,6500,-10500,3000,1,lambda X,Y,r,az:~inn(X,Y)&((r<1700)|((r<6500)&(az>140)&(az<330)))&~((r>1745)&(r<5575)&(az>196.4)&(az<275.6))); s.fA=obj('farA',mesh('farA',a[0],a[1],[s.fm],attrs={'col':a[2]}))
        b=patch(-16000,16000,-16000,16000,2,lambda X,Y,r,az:(r>6440)&(az>140)&(az<330)); s.fB=obj('farB',mesh('farB',b[0],b[1],[s.fm],attrs={'col':b[2]}))
        c=patch(-6000,6000,-9500,3000,4,lambda X,Y,r,az:(r>1650)&(r<6000)&((az<=141)|(az>=329))); s.fC=obj('farC',mesh('farC',c[0],c[1],[s.fm],attrs={'col':c[2]}))
        # the bench around the run, 5 m, sinks under the detailed fan
        x=np.arange(-712,1013,4.); y=np.arange(-4612,-2837,4.); X,Y=np.meshgrid(x,y); Z=snow.z_at(s.w,X.ravel(),Y.ravel(),4.); s.mx,s.my,s.mz=X.ravel(),Y.ravel(),Z
        jj=np.clip(((s.mx+16000)/10).astype(int),0,3199); ii=np.clip(((16000-s.my)/10).astype(int),0,3199); col=np.array(al)[ii,jj]*.0+np.array([.89,.905,.92]); sn=np.load(G+'snow10.npy')[ii,jj][:,None]; vill=(s.my<-4180)[:,None]; col=np.where(vill,np.array(al)[ii,jj],col)
        s.mid=obj('mid',mesh('mid',np.stack([s.mx-ox,s.my-oy,Z-O[2]],-1),grid(*X.shape),[s.fm],attrs={'col':col}))
    def frame(s,f):
        i=4*SUB+f*SUB; R=s.R; x,y=R['ex'][i],R['ey'][i]; h=max(1.0,R['ez'][i]-R['zg'][i]); pix=FOV/s.W; Rm=360.
        D,DR=snow.rings(1.72,pix*1.35,Rm); yaw=R['yaw'][i]; hw=FOV/2+.16
        # equal steps on the picture plane; the grid never changes size, so only heights are sent each frame
        q=np.linspace(-math.tan(hw),math.tan(hw),int(2*math.tan(hw)/(2*math.tan(FOV/2)/s.W)/1.42)); az=yaw+np.arctan(q); P,T=snow.fan(*snow.A(s.w),x,y,az,D,DR,pix); n,m=T.shape; P[...,2]-=O[2]
        if s.th is None: old=s.terrain.data; s.terrain.data=mesh('snow',P.reshape(-1,3),grid(n,m)[:,::-1],[s.sm],attrs={'tone':T.ravel()}); bpy.data.meshes.remove(old); s.th=1
        else: me=s.terrain.data; me.vertices.foreach_set('co',P.ravel()); me.attributes['tone'].data.foreach_set('value',T.ravel()); me.update()
        s.terrain.location=(x-O[0],y-O[1],0)
        # coarse skirt keeps sun shadows and the ground behind the camera
        d=np.hypot(s.mx-x,s.my-y); da=np.abs((np.arctan2(s.mx-x,s.my-y)-yaw+np.pi)%(2*np.pi)-np.pi); sink=2.5*np.clip((Rm+2-d)/25,0,1)*np.clip((hw+.10-da)/.06,0,1)
        co=np.stack([s.mx-O[0],s.my-O[1],s.mz-O[2]-sink-.02],-1).astype(np.float32); s.mid.data.vertices.foreach_set('co',co.ravel()); s.mid.data.update()
        t1=time.time()
        if s.T: s.T.frame(f,i)
        t2=time.time(); s.sc.frame_set(f); print('things %.1f set %.1f'%(t2-t1,time.time()-t2),n,m,end=' ')
    def camd(s,f):
        l,M=s.pose(4*SUB+f*SUB); return dict(fov=FOV,R=np.array(M))
    def render(s,f,path):
        t=time.time(); s.frame(f); print('prep %.1f'%(time.time()-t),end=' '); s.sc.render.filepath=path; bpy.ops.render.render(write_still=True)
if __name__=='__main__':
    # scene.py OUTDIR frames|a-b:step W H SPP threads [noobj]
    out=sys.argv[1]; os.makedirs(out,exist_ok=True); a=sys.argv[2]; W,H,spp,th=map(int,sys.argv[3:7]); import finish
    if '-' in a: q,st=(a.split(':')+['1'])[:2]; x,y=map(int,q.split('-')); fr=list(range(x,y,int(st)))
    else: fr=[int(v) for v in a.split(',')]
    t=time.time(); F=Film(W,H,spp,th,'noobj' not in sys.argv); print('SETUP %.1f'%(time.time()-t),flush=True); full='final' in sys.argv
    for f in fr:
        png=f'{out}/p{f:04d}.png'
        if os.path.exists(png) and full: continue
        t=time.time(); e=f'{out}/e{f:04d}.exr'; F.render(f,e); t1=time.time(); finish.finish(e,png+'.t.png',f,F.camd(f),scale=1. if full else .5); os.replace(png+'.t.png',png)
        if full: os.remove(e)
        print('FRAME %d render %.1f finish %.1f'%(f,t1-t,time.time()-t1),flush=True)
