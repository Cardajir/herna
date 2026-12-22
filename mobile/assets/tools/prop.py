import bpy,sys,os
from mathutils import Matrix
def go(n,out,tris,res,only=None,q=75):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'/tmp/ph/{n}/{n}.gltf')
    ob=[o for o in bpy.data.objects if o.type=='MESH']; print(n,[(o.name,len(o.data.polygons),[round(x,2) for x in o.dimensions]) for o in ob][:8])
    if only is not None: ob=[o for o in ob if (only[1:] not in o.name if only[0]=='!' else only in o.name)]
    for o in ob: W=o.matrix_world.copy(); o.data=o.data.copy(); o.parent=None; o.matrix_world=Matrix.Identity(4); o.data.transform(W)
    for o in list(bpy.data.objects):
        if o not in ob: bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active=ob[0]
    if len(ob)>1: bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active; f=len(o.data.polygons)
    if f>tris: m=o.modifiers.new('d','DECIMATE'); m.ratio=tris/f; bpy.ops.object.modifier_apply(modifier='d')
    c=[v.co for v in o.data.vertices]; mx=(min(v.x for v in c)+max(v.x for v in c))/2; my=(min(v.y for v in c)+max(v.y for v in c))/2; o.data.transform(Matrix.Translation((-mx,-my,-min(v.z for v in c))))
    for im in bpy.data.images:
        if im.size[0]>res: im.scale(res,res)
    bpy.ops.export_scene.gltf(filepath=f'/tmp/out/props/{out}.glb',export_format='GLB',export_image_format='WEBP',export_image_quality=q,export_animations=False); print('->',out,len(o.data.polygons),[round(x,2) for x in o.dimensions],os.path.getsize(f'/tmp/out/props/{out}.glb')//1024,'KB')
os.makedirs('/tmp/out/props',exist_ok=True)
for a in sys.argv[1:]:
    p=a.split(':'); go(p[0],p[1],int(p[2]),int(p[3]),p[4] if len(p)>4 else None)
