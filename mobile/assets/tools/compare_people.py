"""Scores game characters against the full-detail avatar they were made from: renders both from four sides (Cycles) and compares with OpenCV.
python3 assets/tools/compare_people.py <folder with .glb> [name ...]   (needs bpy, opencv-python-headless and ROCKETBOX, see rb.py)
Prints the overlap of the outlines (1 = same) and the similarity of the picture (SSIM, 1 = same) for the whole body and the head."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rb import *
import cv2
import people
SIZE = 420; TMP = '/tmp/compare/'; os.makedirs(TMP, exist_ok=True)

def stage():
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = False; sc.cycles.seed = 1
    sc.render.resolution_x = sc.render.resolution_y = SIZE; sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'
    sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True; sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.6, .65, .75, 1)
    l = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); l.data.energy = 2.5; l.data.angle = .05; l.rotation_euler = (.7, .3, .5); sc.collection.objects.link(l)
    c = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); c.data.type = 'ORTHO'; sc.collection.objects.link(c); sc.camera = c; return c
def shots(tag, top):
    cam = stage(); out = []
    for part, z, size in (('body', top / 2, top * 1.1), ('head', top - .16, .46)):
        cam.data.ortho_scale = size
        for i in range(4):
            a = i * math.pi / 2 + .35; cam.location = (math.sin(a) * 5, -math.cos(a) * 5, z); cam.rotation_euler = (math.pi / 2, 0, a)
            f = f'{TMP}{tag}_{part}{i}.png'; bpy.context.scene.render.filepath = f; bpy.ops.render.render(write_still=True)
            out.append((part, cv2.imread(f, cv2.IMREAD_UNCHANGED)))
    return out
def original(name):
    path, sex = people.J[name][:2]; ob, rest, par = avatar(f'{path}/Export/{path.split("/")[-1]}.fbx', path + '/Textures', 0)
    td = path + '/Textures'; drop = () if sex == 'f' else ('opacity',)
    if drop:
        import bmesh
        bad = [i for i, m in enumerate(ob.data.materials) if m.name.endswith(drop)]; bm = bmesh.new(); bm.from_mesh(ob.data)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in bad], context='FACES'); bm.to_mesh(ob.data); bm.free()
    for i, m in enumerate(list(ob.data.materials)):
        k = m.name.split('_')[-1]; n = bpy.data.materials.new(k); n.use_nodes = True; nt = n.node_tree; bs = nt.nodes['Principled BSDF']; bs.inputs['Roughness'].default_value = .8
        for kind in ('color', 'normal'):
            im = tex(td, k, kind)
            if im is None: continue
            f = f'{TMP}{name}_{k}_{kind}.png'; im.save(f); t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f)
            if kind == 'color':
                nt.links.new(t.outputs[0], bs.inputs['Base Color'])
                if k == 'opacity': nt.links.new(t.outputs[1], bs.inputs['Alpha'])
            else:
                t.image.colorspace_settings.name = 'Non-Color'; q = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t.outputs[0], q.inputs['Color']); nt.links.new(q.outputs[0], bs.inputs['Normal'])
        ob.data.materials[i] = n
    if not ob.users_collection: bpy.context.collection.objects.link(ob)
    for o in list(bpy.data.objects):
        if o != ob: bpy.data.objects.remove(o)
    return max(v.co.z for v in ob.data.vertices)
def game(f):
    clr(); bpy.ops.import_scene.gltf(filepath=f)
    for o in bpy.data.objects:
        if o.type == 'ARMATURE': o.data.pose_position = 'REST'
def ssim(a, b, mask):
    a, b = (cv2.cvtColor(x[..., :3], cv2.COLOR_BGR2GRAY).astype(np.float64) for x in (a, b)); g = lambda x: cv2.GaussianBlur(x, (11, 11), 1.5)
    ma, mb = g(a), g(b); va, vb, c = g(a * a) - ma ** 2, g(b * b) - mb ** 2, g(a * b) - ma * mb
    return (((2 * ma * mb + 6.5) * (2 * c + 58.5)) / ((ma ** 2 + mb ** 2 + 6.5) * (va + vb + 58.5)))[mask].mean()

for n in sys.argv[2:] or people.J:
    clr(); top = original(n); A = shots(n + '_orig', top); game(os.path.join(sys.argv[1], n + '.glb')); B = shots(n + '_game', top); r = {}
    for (p, a), (_, b) in zip(A, B):
        x, y = a[..., 3] > 127, b[..., 3] > 127; r.setdefault(p, []).append(((x & y).sum() / (x | y).sum(), ssim(a, b, x | y)))
    print('SCORE', n, *(f'{p}: outline {np.mean([q[0] for q in v]):.3f} picture {np.mean([q[1] for q in v]):.3f}' for p, v in r.items()))
