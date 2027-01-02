import bpy,numpy as np,math,os,sys
from mathutils import Matrix,Vector
from PIL import Image
R=os.environ.get('ROCKETBOX','/tmp/rbx').rstrip('/')+'/'  # the Assets folder of Microsoft-Rocketbox (textures may be shrunk to .png)
def clr(): bpy.ops.wm.read_factory_settings(use_empty=True)
def nrm(M):  # strip scale
    q=M.to_quaternion(); return Matrix.Translation(M.to_translation())@q.to_matrix().to_4x4()
KEEP=['Pelvis','Spine','Spine1','Spine2','Neck','Head']+[s+' '+b for s in 'LR' for b in ['Clavicle','UpperArm','Forearm','Hand','Thigh','Calf','Foot','Toe0']]
KEEP=['Bip01 '+k for k in KEEP]
_anim={}
def anim(path):
    """world matrices per frame of the kept bones"""
    if path in _anim: return _anim[path]
    clr(); bpy.ops.import_scene.fbx(filepath=R+'Animations/'+path)
    arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; sc=bpy.context.scene
    end=max(int(a.frame_range[1]) for a in bpy.data.actions)
    out=[]
    for f in range(1,end+1):
        sc.frame_set(f); W=arm.matrix_world
        out.append({b:nrm(W@arm.pose.bones[b].matrix) for b in KEEP})
    _anim[path]=out; return out
def avatar(path,texdir,tris,overrides=None):
    """returns dict: verts, normals, uvs per loop..., rest world matrices, weights, object (triangulated, decimated, in metres, rest pose)"""
    clr(); bpy.ops.import_scene.fbx(filepath=R+path)
    arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
    ob=[o for o in bpy.data.objects if o.type=='MESH'][0]
    arm.animation_data_clear()
    bpy.context.view_layer.update()
    rest={b.name:nrm(arm.matrix_world@b.matrix_local) for b in arm.data.bones}
    par={b.name:(b.parent.name if b.parent else None) for b in arm.data.bones}
    W=ob.matrix_world.copy(); ob.parent=None; ob.modifiers.clear(); ob.matrix_world=Matrix.Identity(4); ob.data.transform(W)
    if W.determinant()<0: ob.data.flip_normals()
    # merge weights of dropped bones into the nearest kept ancestor
    def up(n):
        while n not in KEEP: n=par[n] if par.get(n) else 'Bip01 Pelvis'
        return n
    names=[g.name for g in ob.vertex_groups]; nv=len(ob.data.vertices)
    w=np.zeros((nv,len(KEEP)))
    for v in ob.data.vertices:
        for g in v.groups:
            n=names[g.group]
            w[v.index,KEEP.index(up(n) if n in par else 'Bip01 Pelvis')]+=g.weight
    ob.vertex_groups.clear()
    gs=[ob.vertex_groups.new(name=k) for k in KEEP]
    for i in range(nv):
        for j in np.nonzero(w[i]>1e-4)[0]: gs[j].add([i],float(w[i,j]),'REPLACE')
    return ob,rest,par
def tex(texdir,key,kind='color'):
    d=R+texdir
    for f in sorted(os.listdir(d)):
        if key in f and kind in f and f.endswith(('.tga','.png')): return Image.open(d+'/'+f)
CELL={0:(0,0),1:(1,0),2:(0,1),3:(1,1)}
def atlas(ob,texdir,drop=(),half=512,paint=None):
    """pack all materials into one 2x2 atlas, remap UVs; returns PIL RGBA"""
    me=ob.data; mats=[m.name.split('_')[-1] for m in me.materials]
    import bmesh
    if drop:
        bm=bmesh.new(); bm.from_mesh(me)
        bmesh.ops.delete(bm,geom=[f for f in bm.faces if any(d in mats[f.material_index] for d in drop)],context='FACES'); bm.to_mesh(me); bm.free()
    order=[m for m in ['body','head','helmet','opacity','equipment'] if m in mats and not any(d in m for d in drop)]
    rows=1 if len(order)<3 else 2  # body and head alone need only half a square
    A=Image.new('RGBA',(half*2,half*rows),(128,128,128,255)); slot={}
    for i,m in enumerate(order[:4]):
        im=tex(texdir,m); im=im.convert('RGBA') if m=='opacity' else im.convert('RGB').convert('RGBA')
        im=im.resize((half,half),Image.LANCZOS)
        if paint: im=paint(m,im)
        A.paste(im,(CELL[i][0]*half,CELL[i][1]*half)); slot[m]=i
    uv=me.uv_layers[0].data; pad=1.5/half
    for p in me.polygons:
        m=mats[p.material_index]; i=slot[m]; ls=list(p.loop_indices)
        u=np.array([uv[l].uv[:] for l in ls]); u-=np.floor(u.mean(0)); u=np.clip(u,pad,1-pad)
        for l,q in zip(ls,u): uv[l].uv=((q[0]+CELL[i][0])/2,(q[1]+rows-1-CELL[i][1])/rows)
    for p in me.polygons: p.material_index=0
    me.materials.clear()
    while len(me.uv_layers)>1: me.uv_layers.remove(me.uv_layers[-1])
    return A
def sheet(slots,texdir,kind,half,blank):
    """a second sheet (normal, specular) laid out like the atlas; slots: material names in atlas order"""
    A=Image.new('RGB',(half*2,half*(1 if len(slots)<3 else 2)),blank)
    for i,m in enumerate(slots[:4]):
        im=tex(texdir,m,kind) if m!='opacity' else None
        if im: A.paste(im.convert('RGB').resize((half,half),Image.LANCZOS),(CELL[i][0]*half,CELL[i][1]*half))
    return A
def bake_ao(ob,size,samples=48,dist=.35):
    """soft shadows of the body on itself (under the chin, arms, jacket hems), as a grey image over the atlas"""
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=samples; sc.cycles.use_denoising=False
    if not sc.world: sc.world=bpy.data.worlds.new('w')
    sc.world.light_settings.distance=dist
    im=bpy.data.images.new('ao',*size); im.generated_color=(1,1,1,1)
    mt=bpy.data.materials.new('ao'); mt.use_nodes=True; n=mt.node_tree.nodes.new('ShaderNodeTexImage'); n.image=im; mt.node_tree.nodes.active=n
    ob.data.materials.clear(); ob.data.materials.append(mt)
    if not ob.users_collection: bpy.context.collection.objects.link(ob)
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active=ob
    bpy.ops.object.bake(type='AO',margin=6,use_clear=False)
    a=np.array(im.pixels[:],np.float32).reshape(size[1],size[0],4)[::-1,:,0]; ob.data.materials.clear()
    from PIL import ImageFilter
    return Image.fromarray((a.clip(0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.5*size[0]/1024))
def shade(A,ao,k=.65):
    """darkens the colour atlas by the baked shadows"""
    c=np.asarray(A.convert('RGBA'),np.float32).copy(); s=np.asarray(ao.resize(A.size,Image.LANCZOS),np.float32)[...,None]/255
    c[...,:3]*=1-k*(1-s); return Image.fromarray(c.clip(0,255).astype('uint8')).copy()
def decimate(ob,tris):
    bpy.context.view_layer.objects.active=ob; ob.select_set(True)
    n=len(ob.data.polygons)
    if n>tris:
        m=ob.modifiers.new('d','DECIMATE'); m.ratio=tris/n; m.use_collapse_triangulate=True
        bpy.ops.object.modifier_apply(modifier='d')
    if hasattr(ob.data,'polygons'):
        for p in ob.data.polygons: p.use_smooth=True
    return len(ob.data.polygons)
def retarget(src,rest,par,drift=True):
    """target world matrices per frame"""
    F=len(src); hs=rest['Bip01 Pelvis'].translation.z
    P=np.array([s['Bip01 Pelvis'].translation[:] for s in src])
    hz=P[:,2].max(); k=min(1.1,max(.9,hs/max(hz,.1)))
    d=(P[-1]-P[0])/(F-1) if drift else np.zeros(3)
    out=[]
    for f,s in enumerate(src):
        M={}
        for b in KEEP:
            r=s[b].to_quaternion()
            if b=='Bip01 Pelvis':
                p=P[f]-P[0]-d*f; pos=Vector((p[0]*k,p[1]*k,P[f][2]*k))
            else:
                pb=par[b]
                while pb not in KEEP: pb=par[pb]
                off=(rest[pb].inverted()@rest[b]).translation; pos=M[pb]@off
            M[b]=Matrix.Translation(pos)@r.to_matrix().to_4x4()
        out.append(M)
    return out
def kids(b,par): return [k for k in KEEP if k!=b and _anc(k,b,par)]
def _anc(k,b,par):
    while par.get(k):
        k=par[k]
        if k==b: return True
    return False
def aim(M,par,b,child,dirv,mix=1.0):
    """swing bone b so that child sits along dirv (world), carrying its descendants"""
    p=M[b].translation.copy(); cur=(M[child].translation-p).normalized(); q=cur.rotation_difference(Vector(dirv).normalized())
    from mathutils import Quaternion
    q=Quaternion().slerp(q,mix); T=Matrix.Translation(p)@q.to_matrix().to_4x4()@Matrix.Translation(-p)
    for k in [b]+kids(b,par): M[k]=T@M[k]
def skin(co,w,rest,M):
    n=len(co); h=np.c_[co,np.ones(n)]; out=np.zeros((n,3))
    for j,b in enumerate(KEEP):
        T=np.array(M[b]@rest[b].inverted()); out+=w[:,j:j+1]*(h@T.T)[:,:3]
    return out
def weights(ob):
    w=np.zeros((len(ob.data.vertices),len(KEEP)))
    for v in ob.data.vertices:
        for g in v.groups: w[v.index,g.group]=g.weight
    s=w.sum(1,keepdims=True); return w/np.where(s>0,s,1)
