"""Assemble ready-made house fronts from Poly Haven's modular facades: 6 m or 9 m wide, 3-4 floors, one mesh per texture set."""
import bpy,sys,os,re
from mathutils import Matrix,Vector
def build(kit,name,floors,cols,crown,tris,res=512):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f'/tmp/ph/{kit}/{kit}.gltf')
    src={o.name.replace(kit+'_','').replace(kit,'').lstrip('_'):o for o in bpy.data.objects if o.type=='MESH'}
    if len(sys.argv)>1 and sys.argv[1]=='ls': print(list(src)[:20]); return
    parts=[]
    def put(n,x,z,lod):
        o=src[n]; c=o.copy(); c.data=o.data.copy(); bpy.context.collection.objects.link(c); c.parent=None
        c.matrix_world=Matrix.Translation((x,0,z))@o.matrix_world.to_3x3().to_4x4(); 
        bpy.context.view_layer.objects.active=c
        if lod<1:
            m=c.modifiers.new('d','DECIMATE'); m.ratio=lod; bpy.ops.object.modifier_apply(modifier='d')
        parts.append(c)
    W=3.0
    for f,row in enumerate(floors):
        for i in range(cols):
            for n in (row[i%len(row)]): put(n,(i-(cols-1)/2)*W,f*W+0.0,.0+LOD(n))
    for i in range(cols):
        for n,z in crown: put(n,(i-(cols-1)/2)*W,z,LOD(n))
    for o in list(bpy.data.objects):
        if o not in parts: bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active=parts[0]; bpy.ops.object.join(); o=bpy.context.view_layer.objects.active
    o.name=name; o.data.name=name
    o.data.transform(o.matrix_world); o.matrix_world=Matrix.Identity(4)
    for im in bpy.data.images:
        if im.size[0]>res: im.scale(res,res)
    print(name,len(o.data.polygons),[m.name for m in o.data.materials],[round(x,1) for x in o.dimensions])
    bpy.ops.export_scene.gltf(filepath=f'/tmp/out/city/{name}.glb',export_format='GLB',export_image_format='WEBP',export_image_quality=75,export_animations=False)
    print(os.path.getsize(f'/tmp/out/city/{name}.glb')//1024,'KB')
def LOD(n): return .1 if n.startswith('wall') else (.35 if n.startswith(('window','door')) else (.3 if n.startswith('crown') else .6))
U='modular_urban_apartments_facade';F='modular_factory_facade'
def wd(k,i): return [f'wall_window_{k}_{i:02d}',f'window_{k}_{i:02d}']
if __name__=='__main__':
    build(U,'house_a',[[['wall_door_centered_large_01','door_centered_large_01','cornice_standard_standard_01'],['wall_door_centered_small_01','door_centered_small_01','cornice_standard_standard_01']],[wd('centered_large',1),wd('centered_small',1)],[wd('centered_large',2),wd('centered_small',2)],[wd('centered_large',3),wd('centered_small',3)]],2,[('crown_standard_standard_01',12.0)],0)
    build(U,'house_b',[[['wall_door_centered_small_02','door_centered_small_02','cornice_standard_standard_01'],['wall_door_centered_large_01','door_centered_large_01','cornice_standard_standard_01'],['wall_door_centered_small_01','door_centered_small_01','cornice_standard_standard_01']],[wd('centered_double',1)],[wd('centered_double',2)]],3,[('crown_standard_standard_01',9.0)],0)
    build(F,'house_c',[[['wall_door_centered_large_01','door_centered_large_01','cornice01_standard_standard_01'],['wall_door_recessed_large_01','door_recessed_large_01']],[wd('centered_large',1),wd('centered_double',1)],[wd('centered_large',2),wd('centered_double',2)],[wd('centered_large',3),wd('centered_double',3)]],2,[('crown_standard_standard_01',12.0)],0)
