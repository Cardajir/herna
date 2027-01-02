import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from rb import *
OUT='/tmp/out/people/'; os.makedirs(OUT,exist_ok=True)
XY='all_animations_max_motextr_xy/'; ST='all_animations_max_motextr_static/'
def carry(m,par,t):  # placeholder pose: carry_front.py then puts the hands on the crate in front
    for s,x in (('R',-1),('L',1)):
        aim(m,par,f'Bip01 {s} UpperArm',f'Bip01 {s} Forearm',(x*.28,.35,-.9)); aim(m,par,f'Bip01 {s} Forearm',f'Bip01 {s} Hand',(x*-.10,.75,-.45))
def cheer(m,par,t):
    s=math.sin(t*4*math.pi)*.25
    for sd,x in (('R',-1),('L',1)):
        aim(m,par,f'Bip01 {sd} UpperArm',f'Bip01 {sd} Forearm',(x*.5,-.1,.75)); aim(m,par,f'Bip01 {sd} Forearm',f'Bip01 {sd} Hand',(x*(.15+s*x),-.1,1))
    for k in KEEP: m[k]=Matrix.Translation((0,0,abs(math.sin(t*4*math.pi))*.16))@m[k]
def person(name,path,sex,tris=9999,hat=False,half=512):
    acts={}
    for a,src in (('idle',ST+f'{sex}_idle_neutral_01.max.fbx'),('walk',XY+f'{sex}_walk_neutral_01.max.fbx'),('run',XY+f'{sex}_run_slow_01.max.fbx')): acts[a]=anim(src)
    td=path+'/Textures'; ob,rest,par=avatar(f'{path}/Export/{path.split("/")[-1]}.fbx',td,tris)
    has=[m.name for m in ob.data.materials]; drop=() if sex=='f' else ('opacity',)
    slots=[m for m in ['body','head','helmet','opacity','equipment'] if m in [h.split('_')[-1] for h in has] and m not in drop]
    A=atlas(ob,td,drop,half); A.save(OUT+name+'_raw.png'); ao=bake_ao(ob,A.size); ao.save(OUT+name+'_ao.png'); A=shade(A,ao); A.save(OUT+name+'.png')
    sheet(slots,td,'normal',half//2,(128,128,255)).save(OUT+name+'_n.png'); n=decimate(ob,tris)
    if hat:
        px=A.load()
        for y in range(8):
            for x in range(8): px[x,y]=(196,160,98,255); px[half*2-8+x,y]=(120,60,34,255)
        A.save(OUT+name+'.png')
        # straw hat: a lathe over the head bone
        H=rest['Bip01 Head'].translation; co=np.array([v.co[:] for v in ob.data.vertices]); top=co[:,2].max(); hd=co[co[:,2]>top-.18]; c=(hd.max(0)+hd.min(0))/2
        pr=[(.0,.075),(.06,.072),(.095,.045),(.112,-.045),(.125,-.05),(.235,-.075),(.232,-.082),(.11,-.062)]; N=18; V=[];F=[]
        for r,z in pr:
            for i in range(N): V.append((c[0]+math.cos(i/N*6.2832)*r,c[1]+math.sin(i/N*6.2832)*r*1.1,top-.03+z))
        for j in range(len(pr)-1):
            for i in range(N): F.append((j*N+i,(j+1)*N+i,(j+1)*N+(i+1)%N,j*N+(i+1)%N))
        me=bpy.data.meshes.new('hat'); me.from_pydata(V,[],F); l=me.uv_layers.new(name=ob.data.uv_layers[0].name)
        for p in me.polygons:
            band=p.index//N==3
            for li in p.loop_indices: l.data[li].uv=((1-4/(2*half)) if band else 4/(2*half),1-4/A.height)
            p.use_smooth=True
        me.update(); h=bpy.data.objects.new('hat',me); bpy.context.collection.objects.link(h); g=h.vertex_groups.new(name='Bip01 Head'); g.add(list(range(len(V))),1,'REPLACE')
        bpy.ops.object.select_all(action='DESELECT'); h.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.join()
    mat=bpy.data.materials.new(name); mat.use_nodes=True; nt=mat.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(OUT+name+'.png')
    bs=[x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'][0]; nt.links.new(t.outputs[0],bs.inputs['Base Color']); bs.inputs['Roughness'].default_value=.8
    tn=nt.nodes.new('ShaderNodeTexImage'); tn.image=bpy.data.images.load(OUT+name+'_n.png'); tn.image.colorspace_settings.name='Non-Color'
    nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs[0],nm.inputs['Color']); nt.links.new(nm.outputs[0],bs.inputs['Normal'])
    if sex=='f':
        mth=nt.nodes.new('ShaderNodeMath'); mth.operation='GREATER_THAN'; mth.inputs[1].default_value=.4; nt.links.new(t.outputs[1],mth.inputs[0]); nt.links.new(mth.outputs[0],bs.inputs['Alpha'])
    ob.data.materials.append(mat)
    for x in list(bpy.data.objects):
        if x!=ob: bpy.data.objects.remove(x)
    ad=bpy.data.armatures.new('rig'); ar=bpy.data.objects.new('rig',ad); bpy.context.collection.objects.link(ar)
    bpy.context.view_layer.objects.active=ar; bpy.ops.object.mode_set(mode='EDIT'); kp={}
    for b in KEEP:
        e=ad.edit_bones.new(b); e.head=(0,0,0); e.tail=(0,.08,0); e.matrix=rest[b]; p=par[b]
        while p and p not in KEEP: p=par[p]
        kp[b]=p
        if p: e.parent=ad.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT')
    RL={b:ad.bones[b].matrix_local.copy() for b in KEEP}
    ob.parent=ar; mo=ob.modifiers.new('a','ARMATURE'); mo.object=ar
    ar.animation_data_create()
    for b in KEEP: ar.pose.bones[b].rotation_mode='QUATERNION'
    def write(an,frames,dt,pose):
        ac=bpy.data.actions.new(an); ar.animation_data.action=ac; prev={}
        for i,M in enumerate(frames):
            m={k:v.copy() for k,v in M.items()}
            if pose: pose(m,par,i/max(1,len(frames)-1))
            for b in KEEP:
                p=kp[b]; loc=(m[p].inverted()@m[b]) if p else m[b]; rl=(RL[p].inverted()@RL[b]) if p else RL[b]
                B=rl.inverted()@loc; q=B.to_quaternion()
                if b in prev and prev[b].dot(q)<0: q.negate()
                prev[b]=q; pb=ar.pose.bones[b]; pb.rotation_quaternion=q; pb.keyframe_insert('rotation_quaternion',frame=1+i*dt)
                if not p: pb.location=B.translation; pb.keyframe_insert('location',frame=1+i*dt)
        tr=ar.animation_data.nla_tracks.new(); tr.name=an; st=tr.strips.new(an,1,ac); ar.animation_data.action=None
    for a,s in acts.items():
        M=retarget(s,rest,par,a!='idle')
        if a=='idle': fr=M[0:49:8]; fr=fr+fr[-2::-1]; dt=8
        else: fr=M[0:len(M)-1:3]+[M[0]]; dt=3
        write(a,fr,dt,None); write(a+'_carry',fr,dt,carry)
        if a=='idle': write('cheer',(fr+fr)[:17],3,cheer)
    bpy.context.scene.render.fps=30
    bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',export_format='GLB',export_image_format='WEBP',export_image_quality=80,export_animation_mode='NLA_TRACKS',export_force_sampling=False,export_optimize_animation_size=True)
    print(name,'tris',n,os.path.getsize(OUT+name+'.glb')//1024,'KB')
P='Avatars/Professions/';D='Avatars/Adults/'
J={'farmer':(P+'Wood_Male_01','m',9999,True),'gardener':(P+'Gardener_Male_01','m'),'farm_clerk':(D+'Female_Adult_04','f'),'grocer':(D+'Male_Adult_08','m'),'clerk':(D+'Female_Adult_13','f'),'chef':(P+'Chef_Female_01','f'),'waiter':(D+'Male_Adult_11','m'),
'cust0':(D+'Male_Adult_01','m'),'cust1':(D+'Female_Adult_01','f'),'cust2':(D+'Male_Adult_06','m'),'cust3':(D+'Female_Adult_17','f'),'cust4':(D+'Male_Adult_14','m'),'cust5':(D+'Female_Adult_08','f')}
if __name__=='__main__':
    for k in sys.argv[1:] or J: person(k,*J[k])
