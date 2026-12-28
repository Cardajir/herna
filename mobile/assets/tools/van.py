"""The delivery van of Farm Rush: a modern panel van in real metres, front at -x. The body is one lofted surface; windows, lights,
door gaps and lettering are laid onto it by ray casting, so they follow every curve. Materials are named by part and get
their look in the game (Look.car_mat). The four wheels are separate so that they can turn.
Usage: van.py out.glb decal_dir   (Blender's bpy module, Pillow)"""
import math, os, sys
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from PIL import Image, ImageDraw, ImageFont

OUT, DECALS = sys.argv[1], sys.argv[2]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
L, HW, R_WHEEL, AXLES = 5.4, .99, .36, (1.0, 4.3)
COL = dict(body=(.8, .8, .78), livery=(.05, .25, .15), glass=(.01, .012, .015), trim=(.02, .02, .022), gap=(.02, .02, .022), rim=(.6, .6, .62),
           head=(.9, .92, .95), tail=(.6, .01, .01), amber=(.8, .3, .02), decal=(1, 1, 1), plate=(.85, .85, .8), tyre=(.03, .03, .03))
bpy.ops.wm.read_factory_settings(use_empty=True)
M = {}
for n, c in COL.items():
    M[n] = bpy.data.materials.new(n); M[n].use_nodes = True
    [k for k in M[n].node_tree.nodes if k.type == 'BSDF_PRINCIPLED'][0].inputs['Base Color'].default_value = (*c, 1)

def lerp(keys, x):
    for (a, p), (b, q) in zip(keys, keys[1:]):
        if x <= b: return p + (q - p) * max(0, (x - a) / (b - a))
    return keys[-1][1]

TOP = [(0, .86), (.05, .97), (.14, 1.03), (.8, 1.22), (.86, 1.25), (1.62, 2.08), (1.82, 2.25), (2.15, 2.34), (2.6, 2.37), (5.0, 2.36), (5.28, 2.31), (5.4, 2.2)]
def top(x):   # smoothed silhouette
    s = min(.09, x + .005, L - x + .005)
    return sum(w * lerp(TOP, x + d * s) for d, w in ((-1, .15), (-.5, .22), (0, .26), (.5, .22), (1, .15)))
def half(x, z):   # half width: rounded corners in plan, sides leaning in above the belt line
    w = HW
    for d, r in ((x, .30), (L - x, .10)):
        if d < r: w -= r - math.sqrt(max(0, r * r - (r - d) ** 2))
    return w - .10 * max(0, (z - 1.05) / 1.3) ** 1.7 - .035 * max(0, (.7 - z) / .4) ** 2
def section(x):
    t = top(x); b = .30; r = min(.17, .1 + .07 * max(0, (t - 1.2))); pts = []
    for i in range(10): z = b + (t - r - b) * i / 9; pts.append((half(x, z), z))
    y0 = half(x, t - r)
    for i in range(1, 7): a = math.pi / 2 * i / 7; pts.append((y0 - r + r * math.cos(a), t - r + r * math.sin(a) - .02))
    yr = y0 - r
    for i in range(0, 7): y = yr * (1 - i / 6); pts.append((y, t - .02 * (y / yr) ** 2 - (.03 if .9 < x < 1.7 else .015) * (y / yr) ** 4))
    return pts

def mesh(name, v, f, mat):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(p) for p in v], [], f); me.update(); me.materials.append(M[mat])
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    for p in me.polygons: p.use_smooth = True
    return o

xs = sorted(set([0, .004, .015, .035, .06, .09, .13, .18, .24, .3] + [.3 + .12 * i for i in range(1, 40)] + [L - d for d in (.3, .2, .14, .1, .07, .045, .025, .01, .003, 0)]))
xs = [x for x in xs if x <= L]
V, F = [], []
for x in xs:
    s = section(x); ring = [(x, -y, z) for y, z in s] + [(x, y, z) for y, z in reversed(s[:-1])]
    V += ring
N = len(V) // len(xs)
for i in range(len(xs) - 1):
    for j in range(N - 1): F.append((i * N + j, i * N + j + 1, (i + 1) * N + j + 1, (i + 1) * N + j))
F.append(tuple(reversed(range(N)))); F.append(tuple((len(xs) - 1) * N + j for j in range(N)))
F += [((i + 1) * N, (i + 1) * N + N - 1, i * N + N - 1, i * N) for i in range(len(xs) - 1)]   # floor
body = mesh('body', V, F, 'body')
bpy.context.view_layer.objects.active = body; body.select_set(True)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
TREE = BVHTree.FromPolygons([v.co.copy() for v in body.data.vertices], [tuple(p.vertices) for p in body.data.polygons])
parts = []
DIR = {'side': lambda s: Vector((0, -s, 0)), 'front': lambda s: Vector((1, 0, 0)), 'rear': lambda s: Vector((-1, 0, 0)), 'top': lambda s: Vector((0, 0, -1))}
def on(face, a, b, s=1, lift=.006):
    """A point of the body: side = (x, z), front and rear = (y, z), top = (x, y)."""
    o = {'side': (a, s * 3, b), 'front': (-2, a, b), 'rear': (8, a, b), 'top': (a, b, 5)}[face]; d = DIR[face](s)
    h = TREE.ray_cast(Vector(o), d)
    if h[0] is None: raise SystemExit(f'{face} {a:.2f} {b:.2f} misses the body')
    n = h[1] if h[1].dot(d) < 0 else -h[1]
    return h[0] + n * lift
def rounded(p, k=2, w=.1):
    for _ in range(k):
        q = []
        for i in range(len(p)):
            a, b = Vector(p[i]), Vector(p[(i + 1) % len(p)]); q += [a.lerp(b, w), a.lerp(b, 1 - w)]
        p = q
    return [tuple(v) for v in p]
def dense(p, step=.15):
    q = []
    for i in range(len(p)):
        a, b = Vector(p[i]), Vector(p[(i + 1) % len(p)]); n = max(1, int((b - a).length / step)); q += [tuple(a.lerp(b, j / n)) for j in range(n)]
    return q
def patch(face, poly, mat, s=1, lift=.008, soft=True, rings=3):
    p = dense(rounded(poly) if soft else poly); c = sum((Vector(q) for q in p), Vector((0, 0))) / len(p); v = []; n = len(p)
    v += [on(face, *q, s, -.004) for q in p]
    for r in range(rings): k = (1 - .004) * (1 - r / rings); v += [on(face, *(c + (Vector(q) - c) * k), s, lift) for q in p]
    v.append(on(face, *c, s, lift)); f = []
    for r in range(rings): f += [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i) for i in range(n)]
    f += [(rings * n + i, rings * n + (i + 1) % n, len(v) - 1) for i in range(n)]
    a, b, d = v[n], v[n + n // 3], v[n + 2 * n // 3]
    if (b - a).cross(d - a).dot(DIR[face](s)) > 0: f = [tuple(reversed(q)) for q in f]
    o = mesh(mat, v, f, mat); parts.append(o); return o
def strip(face, line, w, mat, s=1, closed=False, lift=.007):
    p = dense(line, .1)
    if not closed: p = p[:[i for i, q in enumerate(p) if (Vector(q) - Vector(line[-1])).length < 1e-6][0] + 1]
    n = len(p); v, f = [], []
    for i in range(n):
        a, b = Vector(p[i - 1] if i or closed else p[0]), Vector(p[(i + 1) % n] if i < n - 1 or closed else p[-1]); t = (b - a).normalized(); m = Vector((-t.y, t.x)) * w / 2
        v += [on(face, *(Vector(p[i]) + m), s, lift), on(face, *(Vector(p[i]) - m), s, lift)]
    for i in range(n if closed else n - 1): j = (i + 1) % n; f.append((2 * i, 2 * i + 1, 2 * j + 1, 2 * j))
    if (v[1] - v[0]).cross(v[2] - v[0]).dot(DIR[face](s)) > 0: f = [tuple(reversed(q)) for q in f]
    parts.append(mesh(mat, v, f, mat))
def box(c, size, mat, bevel=.03, seg=2):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c); o = bpy.context.object; o.scale = size; bpy.ops.object.transform_apply(scale=True)
    m = o.modifiers.new('b', 'BEVEL'); m.width = bevel; m.segments = seg; bpy.ops.object.modifier_apply(modifier='b')
    o.data.materials.append(M[mat]); parts.append(o); return o

for s in (-1, 1):
    patch('side', [(1.27, 1.31), (2.08, 1.31), (2.08, 1.96), (1.80, 1.96), (1.27, 1.42)], 'glass', s)
    strip('side', rounded([(1.10, 1.23), (1.40, .52), (2.17, .47), (2.17, 2.06), (1.77, 2.06)], 2, .1), .02, 'gap', s, True)
    strip('side', [(2.27, .47), (2.27, 2.08), (3.48, 2.08), (3.48, .47)], .02, 'gap', s)
    strip('side', [(3.5, 1.24), (5.12, 1.24)], .045, 'trim', s)
    strip('side', [(1.46, .55), (3.84, .55)], .15, 'trim', s, lift=.022)           # rubbing strip
    patch('side', [(2.72, .87), (5.32, .87), (5.32, 1.16), (2.95, 1.16)], 'livery', s, soft=False)
    patch('side', [(2.52, .87), (2.62, .87), (2.85, 1.16), (2.75, 1.16)], 'livery', s, soft=False)
    for x in (1.98, 2.42): p = on('side', x, 1.17, s, .02); box(p, (.2, .035, .045), 'trim', .012)
    o = patch('side', [(2.5, 1.36), (5.2, 1.36), (5.2, 2.04), (2.5, 2.04)], 'decal', s, lift=.01, soft=False)
    uv = o.data.uv_layers.new(name='UV')
    for l in o.data.loops:
        q = o.data.vertices[l.vertex_index].co; u = (q.x - 2.5) / 2.7; uv.data[l.index].uv = (u if s < 0 else 1 - u, (q.z - 1.36) / .68)
    # lights
    patch('front', [(s * .52, .84), (s * .86, .80), (s * .93, .98), (s * .60, .96)] [::s], 'head', lift=.012)
    patch('front', [(s * .60, .36), (s * .80, .36), (s * .80, .45), (s * .60, .45)][::s], 'head', lift=.03)
    patch('rear', [(s * .82, .92), (s * .945, .92), (s * .93, 1.5), (s * .82, 1.5)][::s], 'tail', lift=.012)
    patch('rear', [(s * .83, 1.18), (s * .93, 1.18), (s * .925, 1.28), (s * .83, 1.28)][::s], 'amber', lift=.018)
    patch('rear', [(s * .12, 1.38), (s * .74, 1.38), (s * .70, 1.98), (s * .12, 1.98)][::s], 'glass')
    strip('rear', [(s * .79, .56), (s * .79, 2.1), (s * .02, 2.1)], .02, 'gap')
    # mirrors
    p = on('side', 1.36, 1.36, s, .0); box(p + Vector((-.04, s * .09, -.02)), (.07, .2, .05), 'trim', .02); box(p + Vector((-.05, s * .21, .08)), (.12, .17, .32), 'trim', .045, 4)
patch('top', [(1.0, -.80), (1.0, .80), (1.66, .69), (1.66, -.69)], 'glass', rings=7)
strip('top', [(.80, -.85), (.80, .85)], .02, 'gap')
for y in (-.3, .18): strip('top', [(1.03, y), (1.12, y + .5)], .02, 'trim', lift=.022)       # wipers
patch('front', [(-.48, .64), (.48, .64), (.46, .92), (-.46, .92)], 'trim', lift=.01)
for z in (.72, .80): strip('front', [(-.46, z), (.46, z)], .018, 'rim', lift=.02)
strip('front', [(-.78, .47), (.78, .47)], .24, 'trim', lift=.014); patch('front', [(-.26, .5), (.26, .5), (.26, .6), (-.26, .6)], 'plate', lift=.03, soft=False)
strip('rear', [(0, .56), (0, 2.1)], .024, 'gap'); box((L + .03, 0, .44), (.14, 1.84, .17), 'trim', .04); patch('rear', [(-.6, .8), (-.12, .8), (-.12, .91), (-.6, .91)], 'plate', lift=.015, soft=False)
box((L + .02, .08, 1.12), (.05, .04, .22), 'trim', .012)
for y in (-.62, -.31, 0, .31, .62): z = on('top', 4, y)[2]; box((4.05, y, z), (2.1, .055, .024), 'body', .011, 2)     # ribs pressed into the roof
z = on('top', 2.62, 0)[2]; box((2.62, 0, z + .09), (.74, 1.1, .24), 'body', .07, 4); box((2.62, 0, z + .215), (.46, .8, .02), 'trim', .009, 1)   # cooling unit
for i in range(6): box((2.44 + i * .072, 0, z + .23), (.022, .76, .014), 'rim', .004, 1)
box((2.7, 0, .33), (4.9, 1.7, .14), 'trim', .03)

# wheel arches
for x in AXLES:
    for s in (-1, 1):
        bpy.ops.mesh.primitive_cylinder_add(radius=.445, depth=.5, vertices=40, location=(x, s * .86, R_WHEEL + .03), rotation=(math.pi / 2, 0, 0)); c = bpy.context.object
        c.data.materials.append(M['trim']); bpy.context.view_layer.objects.active = body
        m = body.modifiers.new('c', 'BOOLEAN'); m.object = c; m.operation = 'DIFFERENCE'; m.solver = 'EXACT'; bpy.ops.object.modifier_apply(modifier='c'); bpy.data.objects.remove(c)
        # a black lip around the arch
        a0 = [(x + .455 * math.cos(math.radians(a)), R_WHEEL + .03 + .455 * math.sin(math.radians(a))) for a in range(-8, 189, 7)]
        strip('side', a0, .055, 'trim', s, lift=.02)

def wheel(x, s):
    v, f, mi = [], [], []
    def lathe(prof, mat, seg=28):
        b = len(v)
        for r, d in prof:
            for j in range(seg): a = 2 * math.pi * j / seg; v.append((r * math.cos(a), s * d, r * math.sin(a)))
        for i in range(len(prof) - 1):
            for j in range(seg): q = (b + i * seg + j, b + i * seg + (j + 1) % seg, b + (i + 1) * seg + (j + 1) % seg, b + (i + 1) * seg + j); f.append(q if s > 0 else q[::-1]); mi.append(mat)
    R = R_WHEEL
    lathe([(.22, -.12), (.34, -.12), (R, -.09), (R, .09), (.335, .12), (.235, .125)], 0)
    lathe([(.24, .125), (.23, .10), (.215, .06), (.08, .075), (.07, .10), (.001, .105)], 1)
    for k in range(6):   # dark openings between the spokes
        a = 2 * math.pi * k / 6; b = len(v)
        for r, t in ((.10, -.22), (.195, -.30), (.195, .30), (.10, .22)):
            v.append((r * math.cos(a + t), s * (.082 if r < .15 else .069), r * math.sin(a + t)))
        q = (b, b + 1, b + 2, b + 3); f.append(q[::-1] if s > 0 else q); mi.append(0)
    me = bpy.data.meshes.new('wheel'); me.from_pydata(v, [], f); me.update(); me.materials.append(M['tyre']); me.materials.append(M['rim'])
    o = bpy.data.objects.new(f'wheel_{x:.0f}_{"l" if s < 0 else "r"}', me); bpy.context.collection.objects.link(o)
    for p, m in zip(me.polygons, mi): p.material_index = m; p.use_smooth = True
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    for p in me.polygons:   # the rim is an open dish with flat dark openings, all of it has to face outwards
        if (p.material_index == 1 or len(set(round(me.vertices[v].co.y, 3) for v in p.vertices)) == 2 and p.center.xz.length < .19) and p.normal.y * s < 0 and abs(p.normal.y) > .05: p.flip()
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35)); o.location = (x - L / 2, s * .85, R); return o
bpy.ops.object.select_all(action='DESELECT')
for o in parts + [body]:   # one UV layer in all, or the lettering ends up in the second one
    if not o.name.startswith('decal'):
        while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
body.data.uv_layers.new(name='UV')
for o in parts + [body]: o.select_set(True)
bpy.context.view_layer.objects.active = body; bpy.ops.object.join(); body = bpy.context.object
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(32)); body.data.transform(__import__('mathutils').Matrix.Translation((-L / 2, 0, 0)))
for x in AXLES:
    for s in (-1, 1): wheel(x, s)
print('tris', sum(len(p.vertices) - 2 for o in bpy.data.objects for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_animations=False, export_apply=True)

# lettering for the businesses that use the van
for name, a, b, col, icon in (('harbor', 'FISH HARBOUR', 'Caught this morning', (23, 69, 107), 'fish'), ('deli', 'DELI MARKET', 'Fresh from the counter', (31, 92, 64), 'cheese'), ('diner', 'BURGER DINER', 'Hot off the grill', (250, 240, 220), 'burger'),
    ('mine', 'GOLD MINE', 'Handle with care', (226, 170, 62), 'crown'), ('mill', 'MILL BAKERY', 'Baked this morning', (104, 52, 22), 'bread')):
    im = Image.new('RGBA', (1080, 272), (*col, 0)); d = ImageDraw.Draw(im); F1 = ImageFont.truetype(f'{ROOT}/fonts/Rubik-ExtraBold.ttf', 104); F2 = ImageFont.truetype(f'{ROOT}/fonts/Rubik-SemiBold.ttf', 50)
    d.text((262, 132), a, font=F1, fill=(*col, 255), anchor='ls'); d.text((266, 212), b, font=F2, fill=(*col, 255), anchor='ls')
    ic = Image.open(f'{ROOT}/icons/{icon}.png').convert('RGBA'); k = 236 / ic.width; ic = ic.resize((236, int(ic.height * k)), Image.LANCZOS); im.alpha_composite(ic, (10, (272 - ic.height) // 2))
    im.resize((720, 181), Image.LANCZOS).save(os.path.join(DECALS, f'van_{name}.png'))
