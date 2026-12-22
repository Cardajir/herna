import bpy,math,os,re
from mathutils import Matrix,Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/home/user/khronosgroup/gltf-sample-assets/Models/CarConcept/glTF/CarConcept.gltf')
drop=re.compile(r'Emblem|License|Logo|Pedal|Wiper|Handle|Mechan|Engine|Axles|Steering|Floormat|InteriorFloor|HoodInterior|HoodUnder|InteriorRear|InteriorDoor|Brake(Pad|Disc)|^Interior|Seats',re.I)
obs=[o for o in bpy.data.objects if o.type=='MESH']
for o in obs: print(o.name,len(o.data.polygons),[m.name if m else None for m in o.data.materials])
M={}
def mat(n,c,r=.5,m=0,e=None,a=1):
    x=bpy.data.materials.new(n); x.use_nodes=True; b=[k for k in x.node_tree.nodes if k.type=='BSDF_PRINCIPLED'][0]
    b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m
    if e: b.inputs['Emission Color'].default_value=(*e,1); b.inputs['Emission Strength'].default_value=1
    M[n]=x
mat('body',(.6,0,0),.2); mat('roof',(.03,.03,.035),.2); mat('glass',(.02,.025,.03),.05); mat('trim',(.03,.03,.033),.6); mat('rim',(.55,.56,.58),.3,1); mat('head',(.9,.92,.95),.2,0,(.9,.95,1)); mat('tail',(.6,.01,.01),.3,0,(.6,0,0)); mat('seat',(.12,.07,.05),.7)
def cls(o,m):
    n=(m or '')+' '+o.name
    if 'Headlight' in n: return 'head'
    if re.search('Brakelight|Taillight',n) and 'Panels' not in o.name: return 'tail'
    if 'Signal' in n or 'Turnsig' in n: return 'tail'
    if 'Glass' in n or 'Window' in o.name and 'Gasket' not in o.name or 'Windshield'==o.name[-10:]: return 'glass'
    if 'Paint 1' in n: return 'body'
    if 'Paint 2' in n: return 'roof'
    if 'Rim1' in n or 'Rim2' in n: return 'rim'
    if 'Seats' in o.name: return 'seat'
    return 'trim'
keep=[];TN={}
for o in obs:
    if drop.search(o.name): continue
    o.data=o.data.copy(); names=[m.name if m else '' for m in o.data.materials]
    W=o.matrix_world.copy(); k=[cls(o,n) for n in names]; TN[o]=names
    keep.append((o,W,k))
for o,W,k in keep:
    o.parent=None; o.matrix_world=Matrix.Identity(4); o.data.transform(W); o.animation_data_clear()
    if o.data.shape_keys: o.shape_key_clear()
    o.data.materials.clear()
    for c in k: o.data.materials.append(M[c])
for o in list(bpy.data.objects):
    if o not in [x[0] for x in keep]: bpy.data.objects.remove(o)
RAT={'rim':.022,'body':.07,'roof':.07,'glass':.10,'trim':.10,'seat':.1,'head':.5,'tail':.35}
tot=0
for o,W,k in keep:
    while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
    for a in list(o.data.color_attributes): o.data.color_attributes.remove(a)
    bpy.context.view_layer.objects.active=o
    m=o.modifiers.new('w','WELD'); m.merge_threshold=.002; bpy.ops.object.modifier_apply(modifier='w')
    r=RAT[k[0]]*(4 if 'ire' in ' '.join(TN[o]) else 1); n=len(o.data.polygons)
    if n*r<12: r=min(1,12/max(n,1))
    m=o.modifiers.new('d','DECIMATE'); m.ratio=r; bpy.ops.object.modifier_apply(modifier='d')
    try: o.data.normals_split_custom_set([(0,0,0)]*0)
    except: pass
    if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
for im in list(bpy.data.images): bpy.data.images.remove(im)
bpy.ops.object.select_all(action='SELECT'); bpy.context.view_layer.objects.active=keep[0][0]; bpy.ops.object.join(); o=bpy.context.view_layer.objects.active
o.name='car'; o.data.name='car'
co=[v.co for v in o.data.vertices]; mn=Vector((min(c[i] for c in co) for i in range(3))); mx=Vector((max(c[i] for c in co) for i in range(3))); print('dims',mx-mn)
L=max(mx-mn); s=3.56/L; ax=0 if (mx-mn).x>(mx-mn).y else 1
hz=[p.center for p in o.data.polygons if o.data.materials[p.material_index].name=='head']; h=sum((p[ax] for p in hz))/len(hz); print('headlight side',ax,h)
c=(mn+mx)/2; ang={(0,True):math.pi,(0,False):0,(1,True):math.pi/2,(1,False):-math.pi/2}[(ax,h>c[ax])]
o.data.transform(Matrix.Rotation(ang,4,'Z')@Matrix.Diagonal((s*.93,s,s*1.1,1))@Matrix.Translation(-Vector((c.x,c.y,mn.z))))
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38)) if hasattr(bpy.ops.object,'shade_smooth_by_angle') else None
import collections; print(collections.Counter(M and o.data.materials[p.material_index].name for p in o.data.polygons),len(o.data.polygons))
bpy.ops.export_scene.gltf(filepath='/tmp/out/car/coupe.glb',export_format='GLB',export_animations=False,export_apply=True)
print(os.path.getsize('/tmp/out/car/coupe.glb')//1024,'KB')
