import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from rb import *
from PIL import ImageFilter
import json
OUT='/tmp/out/crowd/'; os.makedirs(OUT,exist_ok=True)
S='all_animations_max_motextr_xy/'
rng=np.random.default_rng(4)
def noise(n,cells,seed=0):
    r=np.random.default_rng(seed); a=(r.random((cells,cells))*255).astype(np.uint8)
    return np.asarray(Image.fromarray(a).resize((n,n),Image.BICUBIC),np.float32)/255
def zombie(m,im,seed=1):
    a=np.asarray(im,np.float32)/255; rgb=a[...,:3]; n=rgb.shape[0]
    r,g,b=rgb[...,0],rgb[...,1],rgb[...,2]; l=rgb@np.array([.3,.59,.11],np.float32)
    mx=rgb.max(-1);mn=rgb.min(-1);sat=(mx-mn)/(mx+1e-4)
    skin=np.clip((r-b)*6-.35,0,1)*(r>g)*(g>b*.95)*np.clip((mx-.25)*5,0,1)*(sat<.72)
    if m=='head': skin=np.clip(np.maximum(skin,(mx>.28)*.8),0,1)
    N=noise(n,14,seed);N2=noise(n,60,seed+1)
    dead=np.stack([l*.80,l*.84,l*.68],-1)*(1.02-.45*N[...,None]*N2[...,None])
    cloth=(l[...,None]*.45+rgb*.55)*(.92-.5*np.clip(N-.35,0,1)[...,None])*np.array([.93,.9,.82])
    out=dead*skin[...,None]+cloth*(1-skin[...,None])
    bl=np.clip((noise(n,9,seed+2)*.7+N2*.45-(.80 if m!='head' else .73))*7,0,1)*.88
    blood=np.array([.20,.025,.02])*(.7+.6*N2[...,None])
    out=out*(1-bl[...,None])+blood*bl[...,None]
    return Image.fromarray((np.clip(np.dstack([out,a[...,3]]),0,1)*255).astype(np.uint8))
def mil(m,im):
    # the pale ACU grey reads as nothing on asphalt: push it to a deeper olive
    if m=='head': return im
    a=np.asarray(im,np.float32)/255; l=(a[...,:3]@np.array([.3,.59,.11],np.float32))[...,None]
    t={'body':[.86,.84,.64],'helmet':[.70,.72,.50],'equipment':[.58,.55,.40]}.get(m,[1,1,1])
    c=np.clip((l-.45)*1.25+.40,0,1)*np.array(t,np.float32)
    return Image.fromarray((np.clip(np.dstack([c,a[...,3]]),0,1)*255).astype(np.uint8))
def rifle(tris=380):
    bpy.ops.import_scene.gltf(filepath='/tmp/ph/bolt_action_rifle_7_62/bolt_action_rifle_7_62.gltf')
    obs=[o for o in bpy.context.selected_objects if o.type=='MESH']
    V=[];F=[]
    for o in obs:
        d=len(V); o.data.transform(o.matrix_world); o.matrix_world=Matrix.Identity(4)
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]
    if len(obs)>1: bpy.ops.object.join()
    o=obs[0]; decimate(o,tris); o.data.calc_loop_triangles()
    co=np.array([v.co[:] for v in o.data.vertices]); tr=np.array([t.vertices[:] for t in o.data.loop_triangles])
    for x in list(bpy.data.objects):
        if x.name!=MAIN: bpy.data.objects.remove(x)
    us=np.unique(tr); mp=np.zeros(len(co),int); mp[us]=np.arange(len(us)); co=co[us]; tr=mp[tr]
    return co-(co.max(0)+co.min(0))/2,tr
def bake(name,path,tris,src,step,drop,paint,pose,half,gun=False,extra=None):
    global MAIN
    s=anim(src); fr=list(range(0,len(s)-1,step))
    td=path+'/Textures'; ob,rest,par=avatar(f'{path}/Export/{path.split("/")[-1]}.fbx',td,tris); MAIN=ob.name
    has=[m.name.split('_')[-1] for m in ob.data.materials]; slots=[m for m in ['body','head','helmet','opacity','equipment'] if m in has and m not in drop]
    A=atlas(ob,td,drop,half,paint); A=shade(A,bake_ao(ob,A.size),.75); sheet(slots,td,'normal',half//2,(128,128,255)).save(f'/tmp/out/crowd/{name}_n.png')
    decimate(ob,tris); ob.data.calc_loop_triangles()
    co=np.array([v.co[:] for v in ob.data.vertices]); w=weights(ob); M=retarget(s,rest,par)
    tri=np.array([t.vertices[:] for t in ob.data.loop_triangles]); lp=np.array([t.loops[:] for t in ob.data.loop_triangles])
    uvl=np.array([u.uv[:] for u in ob.data.uv_layers[0].data]); uv=uvl[lp]
    if gun:
        gc,gt=rifle()
        px=A.load()
        for y in range(10):
            for x in range(10): px[x,y]=(38,38,40,255); px[x+half*2-10,y]=(74,50,32,255)
        gu=np.where((gc[gt].mean(1)[:,1:2]>1e9),0,0)
    if extra: M=extra(M)
    mats=bpy.data.materials.new(name); mats.use_nodes=True
    A.save(f'/tmp/out/crowd/{name}.png'); img=bpy.data.images.load(f'/tmp/out/crowd/{name}.png')
    nt=mats.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=img
    bs=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0]; nt.links.new(t.outputs[0],bs.inputs['Base Color']); bs.inputs['Roughness'].default_value=.85
    if name=='zombie_boss':  # the small ones are many: folds only as baked shadows, no normal map to pay for
      tn=nt.nodes.new('ShaderNodeTexImage'); tn.image=bpy.data.images.load(f'/tmp/out/crowd/{name}_n.png'); tn.image.colorspace_settings.name='Non-Color'
      nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs[0],nm.inputs['Color']); nt.links.new(nm.outputs[0],bs.inputs['Normal'])
    made=[]
    for i,f in enumerate(fr):
        m={k:v.copy() for k,v in M[f].items()}
        pose(m,par,f/len(s)); v=skin(co,w,rest,m); T=tri; U=uv
        if gun:
            rh=np.array(m['Bip01 R Hand'].translation); lh=np.array(m['Bip01 L Hand'].translation)
            ax=(lh-rh)*np.array([.35,1,.3])+np.array([0,-.25,0]); ax/=np.linalg.norm(ax); L=int(np.argmax(np.ptp(gc,0))); u=int(np.argmin(np.ptp(gc,0))); q=3-L-u
            sg=GSIGN; fwd=ax; side=np.cross(fwd,[0,0,1]); side/=np.linalg.norm(side); upv=np.cross(side,fwd)
            c=np.outer(gc[:,L]*sg,fwd)+np.outer(gc[:,q],upv)*np.sign(GUP)+np.outer(gc[:,u],side)
            gv=c*1.05+(rh*.45+lh*.55)+np.array([0,0,.03])
            T=np.r_[tri,gt+len(v)]; v=np.r_[v,gv]
            wood=(gc[gt].mean(1)[:,L]*sg<.1); gU=np.zeros((len(gt),3,2)); gU[...]= [5/(half*2),1-5/A.height]; gU[wood]=[1-5/(half*2),1-5/A.height]
            U=np.r_[uv,gU]
        me=bpy.data.meshes.new(f'f{i:02d}'); me.from_pydata(v.tolist(),[],T.tolist()); lay=me.uv_layers.new(name='uv')
        lay.data.foreach_set('uv',U.reshape(-1)); me.materials.append(mats)
        me.polygons.foreach_set('use_smooth',[True]*len(T)); me.update()
        o=bpy.data.objects.new(f'f{i:02d}',me); bpy.context.collection.objects.link(o); made.append(o)
    bpy.data.objects.remove(ob)
    for x in list(bpy.data.objects):
        if x not in made: bpy.data.objects.remove(x)
    bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',export_format='GLB',export_image_format='WEBP',export_image_quality=82,export_animations=False)
    print(name,'tris',len(T),'frames',len(fr),'verts',len(v),os.path.getsize(OUT+name+'.glb')//1024,'KB')
GSIGN=-1;GUP=1
def p_aim(m,par,t):
    aim(m,par,'Bip01 R UpperArm','Bip01 R Forearm',(-.45,.25,-.85)); aim(m,par,'Bip01 R Forearm','Bip01 R Hand',(.30,-.80,.35))
    aim(m,par,'Bip01 L UpperArm','Bip01 L Forearm',(.15,-.62,-.62)); aim(m,par,'Bip01 L Forearm','Bip01 L Hand',(-.30,-.92,.18))
def z_reach(a,b):
    def f(m,par,t):
        s=math.sin(t*2*math.pi)*.12
        aim(m,par,'Bip01 R UpperArm','Bip01 R Forearm',(-.25,-.9,-.35+a+s)); aim(m,par,'Bip01 R Forearm','Bip01 R Hand',(-.05,-.95,-.05+a-s))
        aim(m,par,'Bip01 L UpperArm','Bip01 L Forearm',(.25,-.8,-.65+b-s)); aim(m,par,'Bip01 L Forearm','Bip01 L Hand',(.1,-.95,.0+b+s))
    return f
AV='Avatars/'
if __name__=='__main__':
    want=sys.argv[1:]
    J={'soldier':lambda:bake('soldier',AV+'Professions/Military_Male_01',1150,S+'m_run_slow_01.max.fbx',2,('knife',),mil,p_aim,512,True),
    'zombie_a':lambda:bake('zombie_a',AV+'Adults/Male_Adult_09',900,S+'m_walk_drunk.max.fbx',4,('opacity',),lambda m,i:zombie(m,i,1),z_reach(.15,-.1),512),
    'zombie_b':lambda:bake('zombie_b',AV+'Adults/Male_Adult_08',900,S+'m_walk_bruised.max.fbx',3,('opacity',),lambda m,i:zombie(m,i,11),z_reach(-.05,.2),512),
    'zombie_c':lambda:bake('zombie_c',AV+'Adults/Male_Adult_06',900,S+'m_walk_drunk.max.fbx',4,('opacity',),lambda m,i:zombie(m,i,21),z_reach(.3,.25),512),
    'zombie_boss':lambda:bake('zombie_boss',AV+'Adults/Male_Adult_11',4500,S+'m_walk_drunk.max.fbx',3,('opacity',),lambda m,i:zombie(m,i,33),z_reach(.1,.1),512)}
    for k in want or J: J[k]()
