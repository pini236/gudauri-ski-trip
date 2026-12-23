"""Thin Blender layer."""
import bpy,math,numpy as np
from mathutils import Matrix,Vector
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.device='CPU';s.render.threads_mode='AUTO'
    return s
def mesh(name,v,f,mat=None,attrs=None,uv=None,smooth=True,mi=None,coll=True):
    fs=f if isinstance(f,list) else [f]
    fs=[np.asarray(q,np.int32) for q in fs if len(q)]
    me=bpy.data.meshes.new(name);v=np.asarray(v,np.float32)
    me.vertices.add(len(v));me.vertices.foreach_set('co',v.ravel())
    lo=np.concatenate([q.ravel() for q in fs]);ct=np.concatenate([np.full(len(q),q.shape[1],np.int32) for q in fs])
    me.loops.add(len(lo));me.loops.foreach_set('vertex_index',lo)
    me.polygons.add(len(ct));me.polygons.foreach_set('loop_start',np.r_[0,np.cumsum(ct)[:-1]].astype(np.int32))
    me.update(calc_edges=True)
    me.polygons.foreach_set('use_smooth',np.full(len(ct),bool(smooth)))
    for m in (mat if isinstance(mat,(list,tuple)) else [mat]):
        if m:me.materials.append(m)
    if mi is not None:me.polygons.foreach_set('material_index',np.asarray(mi,np.int32))
    for k,a in (attrs or {}).items():
        a=np.asarray(a,np.float32)
        if a.ndim==1:me.attributes.new(k,'FLOAT','POINT').data.foreach_set('value',a)
        else:me.attributes.new(k,'FLOAT_COLOR','POINT').data.foreach_set('color',np.c_[a,np.ones(len(a))].astype(np.float32).ravel() if a.shape[1]==3 else a.ravel())
    if uv is not None:
        l=me.uv_layers.new(name='uv');l.data.foreach_set('uv',np.asarray(uv,np.float32)[lo].ravel())
    o=bpy.data.objects.new(name,me)
    if coll:bpy.context.scene.collection.objects.link(o)
    return o
def grid_faces(n,m,wrap=False):
    i=np.arange(n*m).reshape(n,m)
    if wrap:i=np.c_[i,i[:,:1]]
    return np.stack([i[:-1,:-1],i[:-1,1:],i[1:,1:],i[1:,:-1]],-1).reshape(-1,4)
class NT:
    """tiny node helper"""
    def __init__(s,m):
        m.use_nodes=True;s.t=m.node_tree;s.t.nodes.clear()
    def n(s,typ,inp=None,**k):
        q=s.t.nodes.new(typ)
        for a,b in k.items():setattr(q,a,b)
        for a,b in (inp or {}).items():
            i=q.inputs[a]
            if isinstance(b,bpy.types.NodeSocket):s.t.links.new(b,i)
            else:i.default_value=b
        return q
    def m(s,op,*a,clamp=False):
        q=s.t.nodes.new('ShaderNodeMath');q.operation=op;q.use_clamp=clamp
        for i,b in enumerate(a):
            if isinstance(b,bpy.types.NodeSocket):s.t.links.new(b,q.inputs[i])
            else:q.inputs[i].default_value=b
        return q.outputs[0]
    def attr(s,name):return s.n('ShaderNodeAttribute',attribute_name=name)
    def mix(s,f,a,b):
        q=s.t.nodes.new('ShaderNodeMix');q.data_type='RGBA'
        for i,b_ in ((0,f),(6,a),(7,b)):
            if isinstance(b_,bpy.types.NodeSocket):s.t.links.new(b_,q.inputs[i])
            else:q.inputs[i].default_value=b_ if i==0 else (*b_,1)[:4]
        return q.outputs[2]
    def ramp(s,f,stops):
        q=s.n('ShaderNodeValToRGB');e=q.color_ramp.elements
        while len(e)<len(stops):e.new(.5)
        for i,(p,c) in enumerate(stops):e[i].position=p;e[i].color=(c,c,c,1) if np.isscalar(c) else (*c,1)
        s.t.links.new(f,q.inputs[0]);return q.outputs[0]
    def out(s,sh,d=None):
        o=s.n('ShaderNodeOutputMaterial');s.t.links.new(sh,o.inputs[0])
def flat(name,c,r=.6,spec=.3,metal=0.,emit=0.,noise=0.,alpha=None,bump=None):
    m=bpy.data.materials.new(name);t=NT(m);col=(*c,1)
    if noise:
        g=t.n('ShaderNodeNewGeometry');nz=t.n('ShaderNodeTexNoise',{'Scale':noise,'Detail':5.,'Vector':g.outputs['Position']})
        col=t.mix(nz.outputs[0],tuple(np.array(c)*.6),tuple(np.minimum(np.array(c)*1.35,1)))
    b=t.n('ShaderNodeBsdfPrincipled',{'Base Color':col,'Roughness':r,'Metallic':metal,'Specular IOR Level':spec})
    if alpha is not None:b.inputs['Alpha'].default_value=alpha
    if bump:
        g=t.n('ShaderNodeNewGeometry');nz=t.n('ShaderNodeTexNoise',{'Scale':bump[0],'Detail':4.,'Vector':g.outputs['Position']})
        bp=t.n('ShaderNodeBump',{'Height':nz.outputs[0],'Distance':bump[1]});t.t.links.new(bp.outputs[0],b.inputs['Normal'])
    t.out(b.outputs[0]);return m
def look(cam,eye,yaw,pitch,roll=0.):
    """yaw: compass heading in radians, pitch up positive"""
    f=Vector((math.sin(yaw)*math.cos(pitch),math.cos(yaw)*math.cos(pitch),math.sin(pitch)))
    r=Vector((math.cos(yaw),-math.sin(yaw),0));u=r.cross(f)
    c,s=math.cos(roll),math.sin(roll);r2=r*c+u*s;u2=u*c-r*s
    M=Matrix((( r2.x,u2.x,-f.x,eye[0]),(r2.y,u2.y,-f.y,eye[1]),(r2.z,u2.z,-f.z,eye[2]),(0,0,0,1)))
    cam.matrix_world=M
