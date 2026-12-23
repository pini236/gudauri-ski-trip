from terr import *;import sky,time,sys,os
t0=time.time();sc=reset()
def world(sc,c):
    W=bpy.data.worlds.new('w');sc.world=W;W.use_nodes=True;n=W.node_tree;n.nodes.clear()
    L=n.links.new;N=n.nodes.new;tc=N('ShaderNodeTexCoord');sep=N('ShaderNodeSeparateXYZ');L(tc.outputs['Generated'],sep.inputs[0])
    at=N('ShaderNodeMath');at.operation='ARCTAN2';L(sep.outputs[0],at.inputs[0]);L(sep.outputs[1],at.inputs[1])
    mu=N('ShaderNodeMath');mu.operation='DIVIDE';L(at.outputs[0],mu.inputs[0]);mu.inputs[1].default_value=2*math.pi
    aa=N('ShaderNodeMath');aa.operation='ARCSINE';L(sep.outputs[2],aa.inputs[0])
    m2=N('ShaderNodeMath');m2.operation='MULTIPLY_ADD';L(aa.outputs[0],m2.inputs[0]);m2.inputs[1].default_value=1/math.pi;m2.inputs[2].default_value=.5
    cb=N('ShaderNodeCombineXYZ');L(mu.outputs[0],cb.inputs[0]);L(m2.outputs[0],cb.inputs[1]);B=[]
    for a in(c,np.load(S+'w/skyv.npy')):       # the light, then what the camera sees
        h,w=a.shape[:2];im=bpy.data.images.new('sky',w,h,float_buffer=True,alpha=False);im.colorspace_settings.name='Non-Color'
        im.pixels.foreach_set(np.dstack([a,np.ones((h,w),np.float32)]).ravel());im.pack()
        tx=N('ShaderNodeTexImage');tx.image=im;tx.extension='REPEAT';L(cb.outputs[0],tx.inputs[0]);bg=N('ShaderNodeBackground');L(tx.outputs[0],bg.inputs[0]);B.append(bg)
    lp=N('ShaderNodeLightPath');mx=N('ShaderNodeMixShader');L(lp.outputs['Is Camera Ray'],mx.inputs[0]);L(B[0].outputs[0],mx.inputs[1]);L(B[1].outputs[0],mx.inputs[2]);o=N('ShaderNodeOutputWorld');L(mx.outputs[0],o.inputs[0])
    W.cycles.sampling_method='NONE'
def sun(sc,strength=4.3):
    l=bpy.data.lights.new('sun','SUN');l.energy=strength;l.color=(1,.945,.86);l.angle=math.radians(.6)
    o=bpy.data.objects.new('sun',l);sc.collection.objects.link(o)
    d=Vector(sky.sundir());o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
def camera(sc,fov,w=1280,h=720):
    c=bpy.data.cameras.new('c');c.angle=math.radians(fov);c.clip_end=200000;c.clip_start=.05;o=bpy.data.objects.new('c',c);sc.collection.objects.link(o);sc.camera=o
    sc.render.resolution_x=w;sc.render.resolution_y=h;return o
if __name__=='__main__':
    world(sc,np.load('sky.npy'));sun(sc)
    polar(-100,100,snowfar());print('built',time.time()-t0)
    cam=camera(sc,100,640,360);cy=sc.cycles;cy.samples=8;cy.use_denoising=True;cy.max_bounces=2;cy.diffuse_bounces=1
    sc.view_settings.view_transform='Standard';sc.view_settings.exposure=-1.0;sc.render.image_settings.file_format='PNG'
    for n,(s,yaw,p) in enumerate([(SA+40,None,-7),(SA+250,None,-7),(SA+540,None,-7),(SA+640,None,-7),(SA+760,235,-7),(SA+860,232,-7),(SA+1060,None,-7),(SA+1190,185,-7),(SA+1290,None,-7)]):
        x,y=at(s);z=np.interp(s,RS,RZ)+1.75
        yw=math.atan2(np.interp(s+30,RS,TX),np.interp(s+30,RS,TY)) if yaw is None else math.radians(yaw)
        look(cam,(x,y,z),yw,math.radians(p));sc.render.filepath=S+f'w/cal{n}.png';bpy.ops.render.render(write_still=True)
    print('done',time.time()-t0)
