import sys; sys.path.insert(0,'/tmp/tools')
from rb import *
O='/tmp/out/animals/'; os.makedirs(O,exist_ok=True)
for k,n,t in (('chicken','Bird_Chicken_White_01',700),('hen','Bird_Chicken_Brown_01',700),('cow','Cow_Brown_01',1800),('pig','Pig_Pink_01',1300)):
    p=f'Animals/{n}'; ob,rest,par=None,None,None
    clr(); bpy.ops.import_scene.fbx(filepath=R+f'{p}/Export/{n}.fbx')
    bpy.context.view_layer.update()
    obs=[o for o in bpy.data.objects if o.type=='MESH']; ob=max(obs,key=lambda o:len(o.data.polygons))
    W=ob.matrix_world.copy(); ob.parent=None; ob.modifiers.clear(); ob.matrix_world=Matrix.Identity(4); ob.data.transform(W); ob.vertex_groups.clear()
    im=tex(p+'/Textures','color').convert('RGB').resize((512,512) if k in('cow','pig') else (256,256),Image.LANCZOS); im.save(O+k+'.png')
    for x in list(bpy.data.objects):
        if x!=ob: bpy.data.objects.remove(x)
    decimate(ob,t); ob.data.materials.clear(); mat=bpy.data.materials.new(k); mat.use_nodes=True; nt=mat.node_tree; q=nt.nodes.new('ShaderNodeTexImage'); q.image=bpy.data.images.load(O+k+'.png')
    bs=[x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'][0]; nt.links.new(q.outputs[0],bs.inputs['Base Color']); bs.inputs['Roughness'].default_value=.85; ob.data.materials.append(mat)
    for f in ob.data.polygons: f.material_index=0
    bpy.ops.export_scene.gltf(filepath=O+k+'.glb',export_format='GLB',export_image_format='WEBP',export_image_quality=80,export_animations=False); print(k,len(ob.data.polygons),[round(x,2) for x in ob.dimensions],os.path.getsize(O+k+'.glb')//1024,'KB')
