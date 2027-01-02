"""The gun drone and the jet of Zombie Squad: python3 assets/tools/squad_props.py assets/models/world"""
import bpy,sys,math
from mathutils import Matrix,Vector
O=sys.argv[1]
def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(n,c,rough=.5,metal=0.,em=None):
    m=bpy.data.materials.get(n)
    if m: return m
    m=bpy.data.materials.new(n);m.use_nodes=True;b=[x for x in m.node_tree.nodes if x.type=='BSDF_PRINCIPLED'][0];b.inputs['Base Color'].default_value=(*c,1);b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal
    if em: b.inputs['Emission Color'].default_value=(*em,1);b.inputs['Emission Strength'].default_value=3
    return m
def put(o,m,bev=0):
    o.data.materials.append(m)
    if bev:
        b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=2;b.limit_method='ANGLE'
    for p in o.data.polygons: p.use_smooth=False
    return o
def box(s,at,m,bev=.01,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=at,rotation=rot);o=bpy.context.object;o.scale=s;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return put(o,m,bev)
def cyl(r,h,at,m,rot=(0,0,0),v=14,r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=v,radius1=r,radius2=r if r2 is None else r2,depth=h,location=at,rotation=rot);o=put(bpy.context.object,m)
    for p in o.data.polygons: p.use_smooth=len(p.vertices)==4
    return o
def poly(pts,z0,z1,m):
    n=len(pts);me=bpy.data.meshes.new('p');me.from_pydata([(x,y,z0) for x,y in pts]+[(x,y,z1) for x,y in pts],[],[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]);o=bpy.data.objects.new('p',me);bpy.context.collection.objects.link(o);return put(o,m)
def save(n):
    bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=bpy.context.selected_objects[0];bpy.ops.object.convert(target='MESH');bpy.ops.object.join()
    bpy.ops.export_scene.gltf(filepath=f'{O}/{n}.glb',export_format='GLB',export_apply=True);print(n,len(bpy.context.object.data.polygons))
H=math.pi/2
start();D=mat('drone_body',(.05,.055,.05),.45,.3);G=mat('drone_olive',(.12,.14,.075),.6);R=mat('drone_light',(1,.1,.05),.4,0,(1,.08,.03));K=mat('drone_rotor',(.02,.02,.022),.7)
box((.34,.52,.13),(0,0,0),G,.04);box((.22,.3,.09),(0,.03,.09),D,.03);cyl(.055,.07,(0,-.27,-.03),D,(H,0,0));cyl(.032,.08,(0,-.285,-.03),R,(H,0,0))
for sx in(-1,1):
    for sy in(-1,1):
        box((.42,.045,.035),(sx*.3,sy*.27,.02),D,.008,(0,0,sx*sy*.55));cyl(.05,.11,(sx*.48,sy*.38,.04),D);box((.5,.045,.008),(sx*.48,sy*.38,.105),K,0,(0,0,sx*.7+sy));cyl(.012,.13,(sx*.48,sy*.38,.07),D)
    cyl(.05,.34,(sx*.17,-.05,-.11),D,(H,0,0));cyl(.036,.1,(sx*.17,-.27,-.11),G,(H,0,0),12,.005)
save('gun_drone')
start();M=mat('jet_body',(.17,.19,.21),.5,.4);C=mat('jet_glass',(.02,.03,.04),.1);F=mat('jet_fire',(1,.5,.15),.4,0,(1,.45,.12))
cyl(.55,7,(0,.6,0),M,(H,0,0),16,.5);cyl(.55,3.4,(0,-4.6,0),M,(H,0,0),16,.03);box((1.9,5,.55),(0,1.3,-.05),M,.15);box((.5,2,.5),(0,-2.6,.42),C,.22)
poly([(-.8,-1.6),(-4.6,2.6),(-4.6,3.4),(-.8,3.2)],-.06,.06,M);poly([(.8,-1.6),(.8,3.2),(4.6,3.4),(4.6,2.6)],-.06,.06,M)
poly([(-.7,3.2),(-2.3,4.7),(-2.3,5.3),(-.7,4.9)],-.05,.05,M);poly([(.7,3.2),(.7,4.9),(2.3,5.3),(2.3,4.7)],-.05,.05,M)
for sx in(-1,1):
    o=poly([(0,2.4),(1.6,4.3),(1.6,5),(0,4.4)],-.05,.05,M);o.matrix_world=Matrix.Translation((sx*.75,0,.2))@Matrix.Rotation(-H+sx*.25,4,'Y')
    cyl(.42,.5,(sx*.48,4.2,0),M,(H,0,0),14);cyl(.33,.1,(sx*.48,4.46,0),F,(H,0,0),14)
    for k in(1.6,2.7): cyl(.14,1.5,(sx*k,1.9,-.28),M,(H,0,0),8)
save('jet')
