"""Farm Rush models: barn, silo, stall, fence, hay, coop, sign, crates, crops, trees and bushes.
Boards, metal and straw are modelled piece by piece with UVs in metres; the photo textures themselves are assigned in the
game by material name (Look.SURFACES), so all models share them. Leaves ("leaf") use the atlas of leaf_atlas.py. Ambient occlusion is
baked into vertex colours. Usage: farm_models.py outdir [name ...]   (Blender's bpy module)"""
import math, os, random, sys
import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

OUT, ONLY = sys.argv[1], sys.argv[2:]
R = random.Random(7)
CELLS = dict(nettle=0, dock=1, grass=2, grass2=3, frond=4, twig=5, twig2=6, pink=7, yellow=8, tomato=9, grass3=10, twig3=11, fir=12, fir2=13)
MATS = {  # name: colour, roughness, metal
    'barn_board': ((.50, .075, .05), .8, 0), 'trim_board': ((.78, .75, .68), .8, 0), 'old_board': ((.36, .27, .19), .9, 0),
    'new_board': ((.55, .38, .22), .85, 0), 'grey_board': ((.42, .38, .33), .9, 0), 'tin_roof': ((.36, .38, .39), .5, 0),
    'tin_red': ((.33, .12, .09), .6, 0), 'tin_silo': ((.36, .375, .39), .5, 0), 'soil_bed': ((.105, .06, .034), 1, 0), 'straw': ((.50, .33, .12), .95, 0),
    'paint_green': ((.035, .13, .03), .5, 0), 'paint_yellow': ((.62, .36, .02), .5, 0), 'tyre_rubber': ((.03, .03, .032), .9, 0), 'plaid': ((.33, .05, .04), .95, 0),
    'dark': ((.03, .025, .02), 1, 0), 'rope': ((.55, .42, .24), .95, 0), 'canvas_red': ((.42, .03, .025), .9, 0),
    'canvas_white': ((.66, .62, .54), .9, 0), 'field_stone': ((.45, .42, .38), .95, 0), 'tree_bark': ((.23, .16, .11), .95, 0),
    'fruit_tomato': ((.62, .035, .02), .22, 0), 'fruit_carrot': ((.78, .24, .03), .5, 0), 'fruit_potato': ((.50, .34, .18), .85, 0),
    'fruit_stem': ((.12, .24, .05), .7, 0), 'fruit_pumpkin': ((.55, .15, .012), .5, 0), 'iron_dark': ((.05, .05, .055), .5, 0),
    'milk': ((.80, .78, .72), .18, 0), 'bread': ((.60, .33, .11), .8, 0), 'bread_cut': ((.74, .60, .38), .9, 0), 'lettuce': ((.16, .34, .05), .6, 0),
    'cheese_slice': ((.78, .45, .05), .5, 0), 'ham_slice': ((.62, .22, .19), .5, 0), 'carton_red': ((.55, .05, .04), .7, 0), 'carton_white': ((.76, .73, .66), .7, 0),
    'crow_black': ((.022, .022, .028), .45, 0), 'crow_beak': ((.05, .048, .045), .4, 0)}

GLOW = {}   # name: strength, for materials that shine by themselves

class Model:
    def __init__(s):
        s.v, s.f, s.uv, s.m, s.n, s.tone = [], [], [], [], {}, []
        s.tint = None   # one colour per face, when several materials share one (town_models.py)
        s.flat = {}   # face: least light, for big wall panels whose few corners are tucked behind trim

    def add(s, verts, faces, uvs, mat, normals=None, tone=1.0):
        b = len(s.v)
        s.v += [Vector(v) for v in verts]
        s.tone += [tone] * len(verts)
        if normals:
            for i, n in enumerate(normals):
                s.n[b + i] = Vector(n).normalized()
        for f, u in zip(faces, uvs):
            s.f.append([b + i for i in f]); s.uv.append(u); s.m.append(mat)

    def board(s, size, at, mat, rot=(0, 0, 0), bevel=.012, tone=None, cuts=1):
        """A board or beam: chamfered box, grain along its longest side, its own patch of the texture."""
        h = [max(x / 2, .002) for x in size]
        b = min(bevel, min(h) * .45)
        M = Matrix.Translation(at) @ (rot if isinstance(rot, Matrix) else Euler(rot).to_matrix().to_4x4())
        long = max(range(3), key=lambda i: size[i])
        off = (R.random(), R.random())
        tone = tone if tone is not None else R.uniform(.82, 1.12)
        for ax in range(3):
            u, w = [(1, 2), (2, 0), (0, 1)][ax]
            for sg in (-1, 1):
                k = cuts if long in (u, w) else 1
                for c in range(k):
                    q = []
                    for a, d in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                        p = [0, 0, 0]
                        p[ax] = sg * h[ax]; p[u] = a * (h[u] - b); p[w] = d * (h[w] - b)
                        for z in (u, w):
                            if z == long and k > 1:
                                full = 2 * (h[z] - b)
                                p[z] = -(h[z] - b) + full * (c + (1 if p[z] > 0 else 0)) / k
                        q.append(p)
                    if sg < 0: q.reverse()
                    lu = [((p[long] + off[1] * 3) if long in (u, w) else p[u] + off[0], (p[w] if long == u else p[u]) + off[0] * 3) for p in q]
                    s.add([M @ Vector(p) for p in q], [(0, 1, 2, 3)], [[(y, x) for x, y in lu]], mat, tone=tone)
        if b > .004:   # the chamfers catch the light
            for ax in range(3):
                u, w = [(1, 2), (2, 0), (0, 1)][ax]
                for a in (-1, 1):
                    for d in (-1, 1):
                        q = []
                        for e, (x, y) in ((-1, (h[u], h[w] - b)), (1, (h[u], h[w] - b)), (1, (h[u] - b, h[w])), (-1, (h[u] - b, h[w]))):
                            p = [0, 0, 0]; p[ax] = e * (h[ax] - b); p[u] = a * x; p[w] = d * y; q.append(p)
                        if a * d < 0: q.reverse()
                        s.add([M @ Vector(p) for p in q], [(0, 1, 2, 3)], [[(p[u] + off[0], p[ax] + off[1]) for p in q]], mat, tone=tone * 1.12)

    def lathe(s, prof, at, mat, seg=16, lobes=0, depth=0, rot=(0, 0, 0), scale=(1, 1, 1), smooth=True, tone=1.0, noise=0, vscale=1):
        """prof: list of (radius, z). lobes: ribs like on a tomato or a pumpkin."""
        M = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*scale, 1))
        vs, fs, us = [], [], []
        ph = R.random() * 6
        for i, (r, z) in enumerate(prof):
            for j in range(seg + 1):
                t = 2 * math.pi * j / seg
                k = 1 - depth * abs(math.cos(lobes * t / 2)) ** 3 if lobes else 1
                if noise: k *= 1 + noise * math.sin(3 * t + ph + z * 9) + noise * .6 * math.sin(5 * t + ph * 2)
                vs.append(M @ Vector((r * k * math.cos(t), r * k * math.sin(t), z)))
        W = seg + 1
        rm = max(p[0] for p in prof)
        for i in range(len(prof) - 1):
            for j in range(seg):
                fs.append((i * W + j, i * W + j + 1, (i + 1) * W + j + 1, (i + 1) * W + j))
                us.append([(6.283 * rm * jj / seg, prof[ii][1] * vscale) for ii, jj in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))])
        ns = None
        if smooth:
            ns = [Vector() for _ in vs]
            for f in fs:
                n = (vs[f[2]] - vs[f[0]]).cross(vs[f[3]] - vs[f[1]])
                for i in f: ns[i] += n
            for i in range(len(prof)):
                a, b = i * W, i * W + seg
                ns[a] = ns[b] = ns[a] + ns[b]
            ns = [n if n.length > 1e-9 else Vector((0, 0, 1)) for n in ns]
        s.add(vs, fs, us, mat, ns, tone)

    def leaf(s, cell, base, yaw, pitch, length, width, bend=.5, seg=2, up=None, tone=1.0, roll=0):
        """A bent leaf card starting at base. up: centre the shading normals point away from (soft foliage)."""
        c = CELLS[cell]; u0, v0 = c % 4 / 4, 1 - (c // 4 + 1) / 4
        d = Vector((math.cos(yaw), math.sin(yaw), 0)); side = Vector((-d.y, d.x, 0))
        side = (side * math.cos(roll) + Vector((0, 0, 1)) * math.sin(roll))
        p = Vector(base); a = pitch; vs, us = [], []
        for i in range(seg + 1):
            t = i / seg
            for e in (-1, 1):
                vs.append(p + side * e * width / 2); us.append((u0 + (.004 + .242 * (e + 1) / 2), v0 + .004 + .242 * t))
            p = p + (d * math.cos(a) + Vector((0, 0, 1)) * math.sin(a)) * length / seg
            a -= bend * 2 / seg
        fs = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(seg)]
        n = [(v - Vector(up)).normalized() for v in vs] if up is not None else [Vector((d.x * .25, d.y * .25, 1))] * len(vs)
        s.add(vs, fs, [[us[i] for i in f] for f in fs], 'leaf', n, tone)

    def blades(s, n, spread, lo, hi, at=(0, 0, 0)):
        """Real blades of grass, bent outwards: from above they read as a tuft where crossed cards show their edges."""
        for i in range(n):
            a = R.random() * 6.283; q = spread * math.sqrt(R.random()); ln = R.uniform(lo, hi) * (1.15 - .5 * q / spread)
            o = Vector(at) + Vector((q * math.cos(a), q * math.sin(a), 0)); a += R.uniform(-.7, .7)
            d = Vector((math.cos(a), math.sin(a), 0)); e = Vector((-d.y, d.x, 0)) * R.uniform(.011, .018)
            out = .25 + .5 * q / spread + R.uniform(0, .25)
            m = o + d * ln * .3 * out + Vector((0, 0, ln * .62)); t = o + d * ln * out + Vector((0, 0, ln * (1 - .35 * out)))
            u, v = .25 + R.uniform(.09, .14), 1 - R.uniform(.09, .15); k = R.uniform(.75, 1.15)
            b = len(s.v)
            s.add([o - e, o + e, m + e * .8, m - e * .8, t], [(0, 1, 2, 3), (3, 2, 4)], [[(u, v), (u + .01, v), (u + .01, v + .02), (u, v + .02)], [(u, v + .02), (u + .01, v + .02), (u, v + .04)]], 'leaf',
                  [d * .35 + Vector((0, 0, 1))] * 5)
            for j, f in enumerate((.45, .45, .95, .95, 1.25)): s.tone[b + j] = f * k

    def card(s, cell, at, size, normal, spin, away, tone=1.0):
        """A flat twig card facing normal, shaded as part of a round crown around away."""
        c = CELLS[cell]; u0, v0 = c % 4 / 4, 1 - (c // 4 + 1) / 4
        n = Vector(normal).normalized(); a = n.orthogonal().normalized(); a = Matrix.Rotation(spin, 3, n) @ a; b = n.cross(a)
        q = [Vector(at) + (a * x + b * y) * size / 2 for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        s.add(q, [(0, 1, 2, 3)], [[(u0 + .004 + .242 * x, v0 + .004 + .242 * y) for x, y in ((0, 0), (1, 0), (1, 1), (0, 1))]], 'leaf',
              [(v - Vector(away)) for v in q], tone)

    def save(s, name, ao=.9, reach=.9, ground=True, floor=.32):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f); me.update()
        ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
        used = sorted(set(s.m))
        for m in used:
            x = bpy.data.materials.new(m); x.use_nodes = True
            b = [k for k in x.node_tree.nodes if k.type == 'BSDF_PRINCIPLED'][0]
            if m == 'leaf':
                b.inputs['Roughness'].default_value = .7
            else:
                c, r, mt = MATS[m]
                b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; b.inputs['Metallic'].default_value = mt
                if m in GLOW: b.inputs['Emission Color'].default_value = (*c, 1); b.inputs['Emission Strength'].default_value = GLOW[m]
            me.materials.append(x)
        for p, m in zip(me.polygons, s.m): p.material_index = used.index(m); p.use_smooth = True
        uv = me.uv_layers.new(name='UV')
        for p, u in zip(me.polygons, s.uv):
            for l, q in zip(p.loop_indices, u): uv.data[l].uv = q
        ln = []
        for p in me.polygons:
            for l in p.loop_indices:
                ln.append(s.n.get(me.loops[l].vertex_index, p.normal))
        me.normals_split_custom_set([tuple(n) for n in ln])
        # ambient occlusion per face corner; leaves only darken with depth inside the plant
        solid = [f for f, m in zip(s.f, s.m) if m != 'leaf']
        vs = list(s.v)
        if ground:
            b = len(vs); vs += [Vector((x, y, -.002)) for x, y in ((-20, -20), (20, -20), (20, 20), (-20, 20))]; solid = solid + [(b, b + 1, b + 2, b + 3)]
        tree = BVHTree.FromPolygons(vs, solid) if solid else None
        dirs = []
        for i in range(20):
            z = (i + .5) / 20; t = i * 2.39996; r = math.sqrt(1 - z * z); dirs.append(Vector((r * math.cos(t), r * math.sin(t), z)))
        col = me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
        for pi, p in enumerate(me.polygons):
            for l in p.loop_indices:
                vi = me.loops[l].vertex_index; n = s.n.get(vi, p.normal); q = s.v[vi].lerp(p.center, .06) + n * .012
                o = 1.0
                if s.m[pi] not in ('leaf', 'tin_roof') and tree:
                    M = n.to_track_quat('Z', 'X' if abs(n.y) > .9 else 'Y').to_matrix(); w = h = 0
                    for d in dirs:
                        hit = tree.ray_cast(q, M @ d, reach); w += d.z
                        if hit[0] is not None: h += d.z * (1 - hit[3] / reach)
                    o = max(floor, s.flat.get(pi, 0), 1 - ao * h / w)
                c = o * s.tone[vi]; col.data[l].color_srgb = (*(min(1.0, c * k) for k in (s.tint[pi] if s.tint else (1, 1, 1))), 1)
        me.color_attributes.active_color = col
        me.color_attributes.render_color_index = 0
        f = os.path.join(OUT, name + '.glb')
        bpy.ops.export_scene.gltf(filepath=f, export_format='GLB', export_image_format='NONE',
            export_vertex_color='ACTIVE', export_animations=False, export_normals=True)
        tris = sum(len(x) - 2 for x in s.f)
        print(f'{name}: {tris} tris, {os.path.getsize(f) // 1024} KB, {used}', flush=True)

def ball(r, n=6, squash=1.0):
    return [(r * math.sin(math.pi * i / n) + (1e-4 if i in (0, n) else 0), -r * squash * math.cos(math.pi * i / n)) for i in range(n + 1)]

# ------------------------------------------------------------------ buildings (Blender axes: z up, front is -y)
def boards_wall(m, x0, x1, top, y, mat, w=.24, nrm=1, holes=(), z0=.25):
    """Vertical siding, each board cut to the gable by top(x)."""
    n = round((x1 - x0) / w); w = (x1 - x0) / n
    for i in range(n):
        x = x0 + (i + .5) * w
        h = min(top(x - w / 2), top(x + w / 2)) - z0
        spans = [(z0, z0 + h)]
        for hx0, hx1, hz0, hz1 in holes:
            if hx0 < x < hx1:
                spans = [(z0, hz0), (hz1, z0 + h)]
        for a, b in spans:
            if b - a > .05:
                m.board((w - .012, .05, b - a), (x, y + R.uniform(-.008, .008), (a + b) / 2), mat, bevel=.008, cuts=max(1, int((b - a) / 1.1)))

def barn():
    m = Model(); W, D = 3.0, 2.2; knee, eave, top = 1.95, 2.75, 4.95   # half sizes, gambrel roof
    kz = 4.05
    def gable(x):
        a = abs(x)
        return top - (top - kz) * a / knee if a < knee else kz - (kz - eave) * (a - knee) / (W - knee)
    for y in (-D, D):
        boards_wall(m, -W, W, gable, y, 'barn_board', .25, holes=[(-.55, .55, 3.0, 3.95)] if y < 0 else ())
    for x in (-W, W):
        n = 18
        for i in range(n):
            y = -D + (i + .5) * 2 * D / n
            m.board((.05, 2 * D / n - .012, eave - .25), (x + R.uniform(-.008, .008), y, (eave + .25) / 2), 'barn_board', bevel=.008, cuts=2)
    m.board((2 * W + .16, 2 * D + .16, .3), (0, 0, .12), 'field_stone', bevel=.03, tone=1)
    # dark loft with straw, white frames
    m.board((1.1, .05, .95), (0, -D + .22, 3.47), 'dark', tone=1, bevel=0)
    m.blades(26, .35, .2, .4, (0, -D + .05, 3.0))
    for x in (-.6, .6): m.board((.12, .09, 1.15), (x, -D - .05, 3.47), 'trim_board')
    for z in (2.95, 4.0): m.board((1.32, .09, .12), (0, -D - .05, z), 'trim_board')
    # double door with cross braces
    for sx in (-1, 1):
        cx = sx * .72
        for i in range(6): m.board((.22, .05, 2.25), (cx - .575 + i * .23, -D - .06, 1.4), 'barn_board', tone=R.uniform(.7, .85), bevel=.008, cuts=2)
        for z in (.36, 1.4, 2.46): m.board((1.38, .05, .14), (cx, -D - .11, z), 'trim_board')
        for x in (-.63, .63): m.board((.13, .05, 2.2), (cx + x, -D - .11, 1.4), 'trim_board')
        for z in (.88, 1.93):
            for k in (-1, 1): m.board((1.5, .035, .11), (cx, -D - .1, z), 'trim_board', rot=(0, k * math.atan2(.95, 1.14), 0))
    m.board((3.4, .1, .1), (0, -D - .09, 2.66), 'iron_dark', tone=1)
    for x in (-W, W):
        for y in (-D, D): m.board((.16, .16, eave - .25), (x, y, (eave + .25) / 2), 'trim_board', cuts=2)
    # tin roof with an overhang, on rafters, with white barge boards
    L = 2 * D + .8
    for sx in (-1, 1):
        for (xa, za), (xb, zb) in (((0, top + .06), (knee + .03, kz + .08)), ((knee, kz + .08), (W + .3, eave - .28))):
            ln = math.hypot(xb - xa, zb - za); a = math.atan2(za - zb, xb - xa)
            c = ((xa + xb) / 2 * sx, 0, (za + zb) / 2)
            n = 5
            for i in range(n):
                m.board((ln + .05, L / n + .015, .04), (c[0], -L / 2 + (i + .5) * L / n, c[2] + R.uniform(0, .012)), 'tin_roof', rot=(0, a * sx, 0), bevel=.004, tone=R.uniform(.88, 1.08))
            for y in (-L / 2 + .03, L / 2 - .03): m.board((ln + .04, .07, .2), (c[0], y, c[2] - .1), 'trim_board', rot=(0, a * sx, 0))
    m.board((.34, L, .06), (0, 0, top + .1), 'tin_roof', tone=.9)
    # cupola with louvres and a weather vane
    m.board((.75, .75, .8), (0, .3, top + .42), 'trim_board', tone=1)
    for z in range(4):
        m.board((.5, .8, .07), (0, .3, top + .25 + z * .15), 'grey_board', rot=(0, 0, 0)); m.board((.8, .5, .07), (0, .3, top + .25 + z * .15), 'grey_board')
    m.lathe([(.62, 0), (.05, .42), (.001, .44)], (0, .3, top + .82), 'tin_roof', seg=4, rot=(0, 0, .785), smooth=False)
    m.board((.03, .03, .6), (0, .3, top + 1.5), 'iron_dark'); m.board((.5, .02, .05), (0, .3, top + 1.6), 'iron_dark'); m.board((.16, .02, .16), (-.25, .3, top + 1.6), 'iron_dark', rot=(0, .785, 0))
    m.save('barn', reach=1.3)

def silo():
    m = Model()
    prof = [(1.02, .2 + i * .43) for i in range(11)]
    m.lathe(prof, (0, 0, 0), 'tin_silo', seg=28)
    for i in range(1, 11): m.lathe([(1.02, -.02), (1.05, 0), (1.02, .02)], (0, 0, .2 + i * .43), 'tin_silo', seg=28, tone=.8)
    m.lathe([(1.1, 0), (1.02, .16), (.8, .42), (.45, .66), (.16, .78), (.16, .9), (.001, .95)], (0, 0, 4.5), 'tin_silo', seg=28, tone=.95)
    m.lathe([(1.2, 0), (1.18, .22), (1.0, .24)], (0, 0, 0), 'field_stone', seg=28)
    for x in (-.17, .17): m.board((.035, .035, 4.7), (x, -1.13, 2.5), 'iron_dark', cuts=3)
    for i in range(17): m.board((.34, .025, .025), (0, -1.13, .4 + i * .27), 'iron_dark', bevel=0)
    m.board((.5, .06, .7), (.72, -.78, .75), 'grey_board', rot=(0, 0, .75))
    m.save('silo', reach=1.1)

def stall_farm(name='stall_farm', stripes=('canvas_red', 'canvas_white')):
    m = Model()
    # counter: planked front and sides, thick worn top. The clerk stands behind it (-y is the customers' side in the file, +y after the turn)
    n = 14
    for i in range(n): m.board((3.0 / n - .008, .05, .92), (-1.5 + (i + .5) * 3 / n, -.52, .5), 'old_board', bevel=.008)
    for i in range(n): m.board((3.0 / n - .008, .05, .92), (-1.5 + (i + .5) * 3 / n, .5, .5), 'old_board', bevel=.008, tone=R.uniform(.7, .95))
    for x in (-1.5, 1.5):
        for i in range(5): m.board((.05, .2, .92), (x, -.42 + i * .21, .5), 'old_board', bevel=.008)
    for z in (.24, .8): m.board((3.08, .05, .1), (0, -.57, z), 'new_board')
    for i in range(6): m.board((3.24, .215, .075), (R.uniform(-.015, .015), -.545 + i * .218, 1.04), 'new_board', bevel=.012, cuts=3)
    # posts, rafters, sagging striped canvas with a scalloped edge towards the customers
    for x in (-1.54, 1.54):
        m.board((.11, .11, 2.3), (x, .6, 1.15), 'old_board', cuts=2); beam(m, (x, .6, 2.22), (x, 1.76, 1.93), .08, 'old_board'); beam(m, (x, .62, 1.6), (x, 1.25, 2.0), .07, 'old_board')
    for y, z in ((1.0, 2.1), (1.72, 1.9)): m.board((3.3, .07, .07), (0, y, z), 'old_board', cuts=2)
    S, K = 8, 5
    for i in range(S):
        mat = stripes[i % 2]
        vs, fs, us = [], [], []
        for j in range(K + 2):
            t = min(j, K) / K
            for e in range(4):
                x = -1.6 + (i + e / 3) * 3.2 / S; q = (x + 1.6) / 3.2
                y = .95 + .85 * t; z = 2.3 - .3 * t - .07 * math.sin(math.pi * t) * (1 + .5 * math.sin(q * 25)) - .025 * math.sin(q * math.pi * 4) ** 2
                if j == K + 1: y += .02; z -= .13 + .06 * math.sin(math.pi * e / 3)
                vs.append((x, y, z)); us.append((x, y))
        for j in range(K + 1):
            for e in range(3): fs.append((j * 4 + e, j * 4 + e + 1, j * 4 + e + 5, j * 4 + e + 4))
        m.add(vs, fs, [[us[k] for k in f] for f in fs], mat, tone=1)
        m.add(vs, [f[::-1] for f in fs], [[us[k] for k in f[::-1]] for f in fs], mat, tone=.62)
    m.save(name, reach=.8)

def fence_farm():
    m = Model()
    for x in (-.7, .7):
        m.board((.12, .12, 1.12), (x, 0, .5), 'grey_board', rot=(R.uniform(-.03, .03), R.uniform(-.03, .03), R.uniform(-.2, .2)), bevel=.02, cuts=2)
    for z, r in ((.36, .02), (.64, -.012), (.9, .008)): m.board((1.5, .045, .13), (0, -.07, z), 'grey_board', rot=(0, r, 0), bevel=.012, cuts=2)
    m.save('fence_farm', reach=.5)

def hay():
    m = Model(); W, D, H = .65, .4, .38
    n = 6; vs = []; idx = {}
    def P(a, b, c):
        k = (round(a, 3), round(b, 3), round(c, 3))
        if k not in idx:
            pinch = 1 - .05 * math.exp(-((abs(a) - .42) / .09) ** 2)
            rr = lambda: R.uniform(-.018, .018)
            soft = 1 - .06 * (abs(a) > .95) - .05 * (abs(b) > .95) * (abs(c) > .95)
            idx[k] = len(vs); vs.append(Vector((a * W * (1 - .03 * (abs(b) > .95)) + rr(), (b * D * pinch + rr()) * soft, H + (c * H * pinch + rr()) * soft)))
        return idx[k]
    fs, us = [], []
    G = [-1 + 2 * i / n for i in range(n + 1)]; Q = [-1, -.35, .35, 1]
    for ax in range(3):
        A, B = ((Q, Q), (G, Q), (G, Q))[ax]
        for sg in (-1, 1):
            for i in range(len(A) - 1):
                for j in range(len(B) - 1):
                    q = [(A[i], B[j]), (A[i + 1], B[j]), (A[i + 1], B[j + 1]), (A[i], B[j + 1])]
                    p = [((sg, a, b) if ax == 0 else (a, sg, b) if ax == 1 else (a, b, sg)) for a, b in q]
                    f = [P(*x) for x in p]
                    if (sg > 0) == (ax == 1): f.reverse(); q.reverse()
                    fs.append(f); us.append([(b * .4 + ax * .3, a * .6 + sg * .2) for a, b in q])
    m.add(vs, fs, us, 'straw')
    for x in (-.27, .27):
        for y in (-D * .955, D * .955): m.board((.018, .012, 2 * H * .96), (x, y, H), 'rope', bevel=0)
        m.board((.018, 2 * D * .95, .012), (x, 0, 2 * H * .962), 'rope', bevel=0)
    for i in range(16):
        a = R.uniform(0, 6.28); m.leaf('grass3', (R.uniform(-.6, .6), R.choice((-1, 1)) * .4, .02), a, .2, .2, .3, tone=1)
    m.save('hay', reach=.5)

def chicken_coop():
    m = Model(); W, D = .9, .7
    for y in (-D, D): boards_wall(m, -W, W, lambda x: 1.85 - .72 * abs(x), y, 'new_board', .18, holes=[(-.27, .27, .5, 1.05)] if y < 0 else (), z0=.45)
    for x in (-W, W):
        for i in range(8): m.board((.045, .168, .78), (x, -D + (i + .5) * .175, .84), 'new_board', bevel=.008)
    m.board((2 * W, 2 * D, .06), (0, 0, .45), 'old_board'); m.board((.5, .04, .6), (0, -D + .12, .77), 'dark', tone=1, bevel=0)
    for x in (-W + .05, W - .05):
        for y in (-D + .05, D - .05): m.board((.09, .09, .5), (x, y, .22), 'old_board')
    for sx in (-1, 1):
        for i in range(3): m.board((1.32, .55, .035), (sx * .53, -.55 + i * .55, 1.5), 'tin_red', rot=(0, sx * .625, 0), bevel=.004)
    m.board((.2, 1.7, .04), (0, 0, 1.9), 'tin_red')
    for x in (-.3, .3): m.board((.06, .05, .62), (x, -D - .04, .77), 'trim_board')
    m.board((.66, .05, .06), (0, -D - .04, 1.09), 'trim_board')
    m.board((.34, 1.0, .03), (0, -D - .42, .24), 'old_board', rot=(.5, 0, 0))
    for i in range(6): m.board((.34, .025, .025), (0, -D - .06 - i * .15, .43 - i * .082), 'new_board', bevel=0)
    m.save('chicken_coop', reach=.7)

def sign_board():
    m = Model()
    for x in (-1.9, 1.9): m.board((.16, .16, 2.6), (x, .03, 1.3), 'old_board', cuts=3, bevel=.02)
    for i in range(4): m.board((4.3 + R.uniform(-.06, .06), .06, .27), (0, -.05, 1.64 + i * .275), 'new_board', rot=(0, R.uniform(-.006, .006), 0), cuts=4)
    for x in (-1.9, 1.9):
        for i in range(4): m.lathe([(.022, 0), (.018, .012), (.001, .016)], (x, -.08, 1.64 + i * .275), 'iron_dark', seg=6, rot=(1.57, 0, 0))
    m.save('sign_board', reach=.6)

def well():
    m = Model()
    for r in range(5):
        n = 13
        for i in range(n):
            a = 2 * math.pi * (i + .5 * (r % 2)) / n
            m.board((.31 * R.uniform(.88, .97), .2, .155), (.64 * math.cos(a), .64 * math.sin(a), .09 + r * .165), 'field_stone', rot=(0, 0, a + 1.571), bevel=.035, tone=R.uniform(.7, 1.15))
    m.lathe([(.55, 0), (.001, .001)], (0, 0, .55), 'dark', seg=16)
    for x in (-.66, .66): m.board((.11, .11, 2.1), (x, 0, 1.05), 'old_board', cuts=2)
    m.lathe([(.07, -.6), (.07, .6)], (0, 0, 1.45), 'old_board', seg=10, rot=(0, 1.571, 0)); m.lathe([(.09, -.18), (.09, .18)], (0, 0, 1.45), 'rope', seg=10, rot=(0, 1.571, 0))
    m.board((.015, .015, .4), (0, -.08, 1.25), 'rope'); m.lathe([(.001, 0), (.11, 0), (.14, .24), (.12, .24), (.1, .03)], (0, -.08, .85), 'new_board', seg=12)
    for sx in (-1, 1):
        for i in range(5): m.board((1.02, .235, .035), (sx * .43, -.48 + i * .24, 2.22), 'old_board', rot=(0, sx * .6, 0))
    m.board((.14, 1.25, .06), (0, 0, 2.5), 'old_board')
    m.save('well', reach=.16, ao=.45, floor=.6)

def beam(m, a, b, w, mat, tone=None):
    a, b = Vector(a), Vector(b); d = b - a
    m.board((w, w, d.length), (a + b) / 2, mat, rot=d.to_track_quat('Z', 'Y').to_matrix().to_4x4(), bevel=0, tone=tone)

def windmill():
    """An American wind pump: a steel lattice tower. The wheel is its own model so that it can turn."""
    m = Model(); H = 5.0; a, b = .85, .16
    for sx in (-1, 1):
        for sy in (-1, 1): beam(m, (sx * a, sy * a, 0), (sx * b, sy * b, H), .075, 'tin_silo', .8); m.board((.3, .3, .16), (sx * a, sy * a, .05), 'field_stone')
    N = 5; lv = [a + (b - a) * (i / N) for i in range(N + 1)]
    for i in range(N):
        z0, z1 = H * i / N, H * (i + 1) / N; p, q = lv[i], lv[i + 1]
        for k in range(4):
            c0 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][k]; c1 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][(k + 1) % 4]
            beam(m, (c0[0] * p, c0[1] * p, z0 + .02), (c1[0] * q, c1[1] * q, z1), .035, 'tin_silo', .7); beam(m, (c1[0] * p, c1[1] * p, z0 + .02), (c0[0] * q, c0[1] * q, z1), .035, 'tin_silo', .7)
            beam(m, (c0[0] * q, c0[1] * q, z1), (c1[0] * q, c1[1] * q, z1), .05, 'tin_silo', .75)
    m.board((.75, .75, .05), (0, 0, H * .86), 'old_board')
    m.lathe([(.05, 0), (.05, H)], (0, 0, 0), 'iron_dark', seg=8)
    m.board((.2, .5, .2), (0, .05, H + .12), 'iron_dark', tone=1)
    beam(m, (0, .2, H + .12), (0, 1.35, H + .16), .05, 'iron_dark')
    m.board((.025, .75, .62), (0, 1.55, H + .18), 'tin_red', tone=1.1)
    # the water tank it fills
    m.lathe([(.62, 0), (.62, .55), (.65, .57), (.6, .57), (.58, .42), (.001, .42)], (1.35, -.3, 0), 'tin_silo', seg=22, tone=.85)
    m.save('windmill', reach=.5, ao=.6)

def windmill_wheel():
    m = Model(); n = 18
    for i in range(n):
        a = 6.2832 * i / n; M = Matrix.Rotation(a, 4, 'Y') @ Matrix.Translation((0, 0, .82)) @ Matrix.Rotation(.55, 4, 'Z')
        m.board((.24, .015, .78), M.to_translation(), 'tin_silo', rot=M.to_3x3().to_4x4(), bevel=0, tone=R.uniform(.8, 1.1))
        for q in (.5, 1.14):
            b = 6.2832 * (i + 1) / n; beam(m, (q * math.sin(a), .03, q * math.cos(a)), (q * math.sin(b), .03, q * math.cos(b)), .03, 'iron_dark')
    for i in range(6):
        a = 6.2832 * i / 6; beam(m, (0, .04, 0), (1.14 * math.sin(a), .04, 1.14 * math.cos(a)), .035, 'iron_dark')
    m.lathe([(.001, -.12), (.12, -.1), (.12, .1), (.001, .12)], (0, 0, 0), 'iron_dark', seg=12, rot=(1.571, 0, 0))
    m.save('windmill_wheel', ground=False, ao=.2)

def tractor():
    """An old open tractor facing -x."""
    m = Model(); q = (1.571, 0, 0)
    def wheel(x, y, r, w, lugs):
        i = r * .62
        m.lathe([(i, -w / 2), (r * .9, -w / 2), (r * .97, -w * .4), (r * .97, w * .4), (r * .9, w / 2), (i, w / 2), (i, -w / 2)], (x, y, r), 'tyre_rubber', seg=26, rot=q, smooth=False)
        for k in range(lugs):
            a = 6.2832 * k / lugs
            for e in (-1, 1):
                b = a + (0 if e > 0 else 3.1416 / lugs); M = Matrix.Translation((x, y + e * w * .24, r)) @ Matrix.Rotation(b, 4, 'Y') @ Matrix.Translation((0, 0, r * .985)) @ Matrix.Rotation(e * .6, 4, 'Z')
                m.board((r * .09, w * .56, r * .07), M.to_translation(), 'tyre_rubber', rot=M.to_3x3().to_4x4(), bevel=0, tone=1.2)
        for e in (-1, 1): m.lathe([(i, 0), (i * .92, .035), (i * .8, -.03), (i * .35, -.03), (i * .3, .05), (.001, .055)], (x, y + e * w * .38, r), 'paint_yellow', seg=20, rot=(-e * 1.571, 0, 0))
    for e in (-1, 1): wheel(.62, e * .62, .66, .34, 16); wheel(-.95, e * .5, .36, .2, 12)
    m.lathe([(.07, -.55), (.07, .55)], (.62, 0, .66), 'iron_dark', seg=8, rot=q); m.lathe([(.05, -.45), (.05, .45)], (-.95, 0, .36), 'iron_dark', seg=8, rot=q)
    m.board((1.9, .32, .34), (-.2, 0, .66), 'iron_dark', bevel=.04, tone=1)          # gearbox and engine block
    m.board((1.12, .46, .4), (-.68, 0, 1.03), 'paint_green', bevel=.09, tone=1); m.board((1.06, .3, .12), (-.66, 0, 1.24), 'paint_green', bevel=.05, tone=1)
    m.board((.05, .4, .5), (-1.26, 0, .98), 'iron_dark', bevel=.02, tone=1.3)
    for i in range(6): m.board((.03, .34, .025), (-1.295, 0, .8 + i * .07), 'paint_green')
    for e in (-1, 1):
        m.board((1.05, .012, .06), (-.68, e * .238, 1.08), 'paint_yellow', bevel=0, tone=1)
        m.lathe([(.001, 0), (.075, .01), (.085, .08), (.04, .13), (.001, .14)], (-1.18, e * .3, 1.1), 'iron_dark', seg=12, rot=(0, 1.571, 0)); m.lathe([(.07, 0), (.001, .02)], (-1.18, e * .3, 1.1), 'canvas_white', seg=12, rot=(0, -1.571, 0))
        # fenders over the back wheels
        for k in range(9):
            a = -1.25 + k * .29; b = a + .15
            m.board((.225, .4, .03), (.62 + .76 * math.sin(b), e * .6, .66 + .76 * math.cos(b)), 'paint_green', rot=(0, b, 0), bevel=.008, tone=1)
        m.board((.7, .2, .04), (.15, e * .3, .62), 'iron_dark', tone=1.2)
    m.lathe([(.035, 0), (.035, .5), (.05, .52), (.05, .62), (.03, .63)], (-.62, .1, 1.28), 'iron_dark', seg=10)
    m.board((.42, .44, .07), (.62, 0, 1.12), 'dark', bevel=.03, tone=3); m.board((.07, .44, .34), (.84, 0, 1.3), 'dark', bevel=.03, tone=3, rot=(0, .15, 0)); m.board((.1, .1, .3), (.62, 0, .95), 'iron_dark')
    beam(m, (-.12, 0, 1.15), (.22, 0, 1.4), .035, 'iron_dark')
    M = Matrix.Translation((.23, 0, 1.41)) @ Matrix.Rotation(.93, 4, 'Y')
    for k in range(14):
        a, b = 6.2832 * k / 14, 6.2832 * (k + 1) / 14; beam(m, M @ Vector((.19 * math.cos(a), .19 * math.sin(a), 0)), M @ Vector((.19 * math.cos(b), .19 * math.sin(b), 0)), .03, 'iron_dark')
    for k in range(3): a = 2.094 * k; beam(m, M @ Vector((0, 0, 0)), M @ Vector((.19 * math.cos(a), .19 * math.sin(a), 0)), .022, 'iron_dark')
    m.save('tractor', reach=.5, ao=.7)

def scarecrow():
    m = Model(); m.board((.08, .08, 1.9), (0, .06, .95), 'old_board', cuts=2); m.board((1.7, .06, .06), (0, .06, 1.42), 'old_board')
    m.lathe([(.001, .78), (.2, .8), (.23, .95), (.2, 1.2), (.24, 1.42), (.13, 1.56), (.001, 1.57)], (0, 0, 0), 'plaid', seg=14, scale=(1.1, .75, 1), noise=.05)
    for e in (-1, 1):
        m.lathe([(.001, 0), (.11, .01), (.09, .3), (.12, .55), (.001, .56)], (e * .18, 0, 1.43), 'plaid', seg=10, rot=(0, e * 1.68, 0), noise=.07)
        for i in range(9): beam(m, (e * .7, R.uniform(-.03, .03), 1.37), (e * R.uniform(.86, .98), R.uniform(-.12, .12), 1.33 + R.uniform(-.13, .08)), .014, 'straw')
        m.lathe([(.12, 0), (.1, .35), (.09, .62)], (e * .1, 0, .2), 'rope', seg=9, noise=.05); 
    for i in range(16): a = R.random() * 6.28; beam(m, (.16 * math.cos(a), .12 * math.sin(a), .85), (.25 * math.cos(a), .2 * math.sin(a), .66 + R.uniform(0, .1)), .014, 'straw')
    m.lathe([(.001, 0), (.09, .02), (.16, .14), (.155, .26), (.08, .35), (.001, .36)], (0, 0, 1.56), 'rope', seg=12, noise=.04, tone=1)
    for e in (-1, 1): m.lathe([(.022, 0), (.001, .012)], (e * .055, -.152, 1.75), 'dark', seg=8, rot=(1.571, 0, 0))
    m.lathe([(.36, 0), (.33, .012), (.17, .03), (.15, .18), (.09, .22), (.001, .225)], (0, 0, 1.84), 'straw', seg=18, rot=(.08, .06, 0), noise=.04); m.lathe([(.36, -.004), (.001, -.002)], (0, 0, 1.84), 'straw', seg=18, rot=(.08, .06, 0), tone=.5)
    m.lathe([(.172, .03), (.162, .08)], (0, 0, 1.84), 'canvas_red', seg=18, rot=(.08, .06, 0))
    m.save('scarecrow', reach=.3)

# ------------------------------------------------------------------ goods
def tomato(m, at, r, rot=None, seg=9, tone=1.0):
    rot = rot or (R.uniform(-.5, .5), R.uniform(-.5, .5), R.random() * 6)
    p = ball(r, 6, .82); p[-1] = (1e-4, r * .66); p[-2] = (r * .5, r * .78)
    m.lathe(p, at, 'fruit_tomato', seg=seg, lobes=5, depth=.06, rot=rot, tone=tone)
    M = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
    for i in range(5):
        a = i * 1.2566; w = r * .16
        q = [M @ Vector(v) for v in ((math.cos(a + 1.57) * w, math.sin(a + 1.57) * w, r * .72), (math.cos(a) * r * .62, math.sin(a) * r * .62, r * .82), (-math.cos(a + 1.57) * w, -math.sin(a + 1.57) * w, r * .72))]
        m.add(q[::-1], [(0, 1, 2)], [[(0, 0), (1, 0), (1, 1)]], 'fruit_stem', [M.to_3x3() @ Vector((0, 0, 1))] * 3)

def carrot(m, at, ln, r, rot, green=True, seg=7):
    pr = [(1e-4, 0), (r * .1, ln * .03), (r * .38, ln * .3), (r * .7, ln * .62), (r, ln * .9), (r * .8, ln * .98), (1e-4, ln)]
    m.lathe(pr, at, 'fruit_carrot', seg=seg, rot=rot, noise=.05, tone=R.uniform(.85, 1.1))
    if green:
        M = Euler(rot).to_matrix(); tip = Vector(at) + M @ Vector((0, 0, ln)); d = M @ Vector((0, 0, 1))
        for k in range(2): m.leaf('frond', tip, math.atan2(d.y, d.x) + R.uniform(-.5, .5), .25 + .3 * k, .2, .1, bend=.3, seg=1)

def crate(name, fill):
    m = Model(); W, D, H = .36, .26, .27
    for x in (-W + .02, W - .02):
        for y in (-D + .02, D - .02): m.board((.035, .035, H), (x, y, H / 2 + .01), 'new_board', bevel=0)
    for z in (.065, .165, .255):
        for y in (-D, D): m.board((2 * W, .016, .075), (0, y, z), 'new_board', bevel=.003)
        for x in (-W, W): m.board((.016, 2 * D, .075), (x, 0, z), 'new_board', bevel=.003)
    m.board((2 * W - .02, 2 * D - .02, .02), (0, 0, .02), 'old_board', bevel=0)
    fill(m, W, D); m.save(name, reach=.22, ao=.8, floor=.4)

def f_tomato(m, W, D):
    m.board((2 * W - .05, 2 * D - .05, .02), (0, 0, .16), 'dark', bevel=0, tone=1)
    for i in range(4):
        for j in range(3): tomato(m, (-.255 + i * .17 + R.uniform(-.012, .012), -.165 + j * .165 + R.uniform(-.01, .01), .235 + R.uniform(0, .025)), R.uniform(.078, .09), seg=8, tone=R.uniform(.88, 1.1))
    for i in range(3): tomato(m, (-.17 + i * .17, R.uniform(-.06, .06), .345), .08, seg=8)

def f_carrot(m, W, D):
    m.board((2 * W - .05, 2 * D - .05, .02), (0, 0, .15), 'dark', bevel=0, tone=1)
    for i in range(15):
        z = .2 + .05 * (i // 6); y = -.2 + (i % 6) * .08 + (.04 if i >= 6 else 0)
        s = 1 if i % 2 else -1
        carrot(m, (-s * .26, y, z + R.uniform(-.01, .01)), R.uniform(.4, .47), .04, (0, s * (1.571 + R.uniform(-.06, .06)), R.uniform(-.1, .1)), green=i >= 3, seg=6)

def f_potato(m, W, D):
    m.board((2 * W - .05, 2 * D - .05, .02), (0, 0, .15), 'dark', bevel=0, tone=1)
    for i in range(17):
        a, b = i % 4, i // 4
        p = (-.25 + a * .165 + R.uniform(-.02, .02), -.16 + b * .16 + R.uniform(-.02, .02), .22 + R.uniform(0, .03)) if i < 12 else (-.2 + (i - 12) * .1, R.uniform(-.1, .1), .32)
        m.lathe(ball(R.uniform(.07, .085), 5), p, 'fruit_potato', seg=7, rot=(R.uniform(-.5, .5), R.uniform(-.5, .5), R.random() * 6), scale=(1.35, 1, .85), noise=.06, tone=R.uniform(.8, 1.15))

# ------------------------------------------------------------------ crops
def plant_tomato():
    m = Model(); m.board((.025, .025, .95), (0, 0, .46), 'new_board', bevel=0)
    for i in range(13):
        t = i / 12; a = i * 2.4; z = .1 + .72 * t; r = .02
        m.leaf('tomato', (r * math.cos(a), r * math.sin(a), z), a, .55 + .4 * t, .36 - .12 * t, .31 - .1 * t, bend=.75, up=(0, 0, z - .3), tone=.68 + .42 * t)
    for i in range(6):
        a = i * 2.1 + .6; z = .2 + .085 * i; tomato(m, (.13 * math.cos(a), .13 * math.sin(a), z), .05 - .003 * i, rot=(.1, .1, a), seg=7)
    m.save('plant_tomato', reach=.2, ao=.4)

def plant_carrot():
    m = Model(); m.lathe([(.034, -.02), (.036, .03), (.02, .05), (1e-4, .052)], (0, 0, .02), 'fruit_carrot', seg=8)
    for i in range(11):
        a = i * 2.4; k = i / 10
        m.leaf('frond', (0, 0, .05), a, .75 + .6 * k, .36 + .08 * R.random(), .2, bend=.55 - .2 * k, up=(0, 0, -.25), tone=.75 + .4 * k)
    m.save('plant_carrot', reach=.2, ao=.4)

def plant_potato():
    m = Model()
    for i in range(17):
        k = i / 16; a = i * 2.4; r = .1 * (1 - k)
        m.leaf('dock' if i % 3 else 'tomato', (r * math.cos(a), r * math.sin(a), .05 + .17 * k), a, .35 + .75 * k, .26 - .05 * k, .15 if i % 3 else .22, bend=.6, up=(0, 0, -.2), tone=.62 + .45 * k)
    for i in range(3): a = i * 2.1; m.leaf('pink', (.05 * math.cos(a), .05 * math.sin(a), .3), a, .5, .08, .08, bend=0, seg=1)
    m.save('plant_potato')

def money_tray():
    """A low pallet the money is dropped on."""
    m = Model()
    for y in (-.5, 0, .5): m.board((1.5, .12, .08), (0, y, .04), 'old_board', cuts=2)
    for i in range(8): m.board((.165, 1.22, .03), (-.665 + i * .19, 0, .095), 'new_board', tone=R.uniform(.7, .95), rot=(0, 0, R.uniform(-.012, .012)))
    m.save('money_tray')

def soil_bed():
    """A 3.6 m bed with six hilled rows (0.56 m apart), its edges crumbling into the yard."""
    m = Model(); N, M_ = 72, 26; vs = []
    for i in range(N + 1):
        for j in range(M_ + 1):
            y = -1.85 + 3.7 * i / N; x = -1.85 + 3.7 * j / M_
            e = min(1, max(0, (1.85 - abs(x)) / .3 + .16 * math.sin(y * 5) - .1)) * min(1, max(0, (1.85 - abs(y)) / .22 + .16 * math.sin(x * 4 + 1) - .1))
            row = .5 + .5 * math.cos((y - .0) / .56 * 2 * math.pi + math.pi)
            z = (.05 + .16 * row ** 1.4 + .014 * math.sin(x * 9 + i) + R.uniform(-.014, .014)) * e - .12 * (1 - e)
            vs.append((x + R.uniform(-.02, .02) * e, y, z))
    W = M_ + 1; fs = [(i * W + j, i * W + j + 1, (i + 1) * W + j + 1, (i + 1) * W + j) for i in range(N) for j in range(M_)]
    ns = [Vector() for _ in vs]
    for f in fs:
        n = (Vector(vs[f[2]]) - Vector(vs[f[0]])).cross(Vector(vs[f[3]]) - Vector(vs[f[1]]))
        for i in f: ns[i] += n
    m.add(vs, fs, [[vs[i][:2] for i in f] for f in fs], 'soil_bed', ns)
    for v in range(len(vs)): m.tone[v] = .55 + 2.4 * max(0, vs[v][2])
    m.save('soil_bed', ground=False, reach=.2, ao=.5)

# ------------------------------------------------------------------ trees, bushes, grass
def crown(m, c, rad, n, cell, size, squash=.8):
    c = Vector(c)
    for i in range(n):
        z = 1 - 2 * (i + .5) / n
        if z < -.55: continue
        a = i * 2.39996; r = math.sqrt(1 - z * z)
        d = Vector((r * math.cos(a), r * math.sin(a), z * squash))
        lump = .84 + .16 * math.sin(3 * a + c.x * 5) * math.sin(4 * z + c.y * 7)
        k = R.uniform(.72, 1.0) * lump
        nn = d + Vector((R.uniform(-.7, .7), R.uniform(-.7, .7), R.uniform(-.2, .8)))
        m.card(cell, c + d * rad * k, size * R.uniform(.8, 1.2), nn, R.random() * 6, c - Vector((0, 0, rad * .3)), tone=min(1.15, (.42 + .4 * (z + 1) / 2 + .3 * k)))

def limb(m, a, b, r0, r1, seg=7):
    a, b = Vector(a), Vector(b); d = b - a
    m.lathe([(r0, 0), ((r0 + r1) / 2, d.length / 2), (r1, d.length)], a, 'tree_bark', seg=seg, rot=d.to_track_quat('Z', 'Y').to_euler(), noise=.08)

def tree(name, h, blobs, cell, size, n, r=.17):
    m = Model(); limb(m, (0, 0, -.05), (.05, .02, h), r * 1.25, r * .75, 9)
    for i in range(5): a = i * 1.257; limb(m, (r * .5 * math.cos(a), r * .5 * math.sin(a), .28), (r * 2.1 * math.cos(a), r * 2.1 * math.sin(a), -.06), r * .5, r * .22, 5)
    for x, y, z, rad in blobs:
        limb(m, (.05, .02, h - .1), (x * .8, y * .8, z), r * .55, r * .18, 6)
        crown(m, (x, y, z), rad, n, cell, size)
    m.save(name, reach=.8)

def bush():
    m = Model()
    for x, y, z, r in ((0, 0, .34, .42), (.36, .1, .25, .3), (-.3, .16, .26, .32), (.05, -.3, .22, .28)): crown(m, (x, y, z), r, 34, 'twig3', .4, .85)
    m.save('bush')

def grass_tuft():
    m = Model(); m.blades(26, .16, .16, .36); m.save('grass_tuft')

def flowers():
    m = Model(); m.blades(18, .24, .12, .24)
    for i in range(9):
        a = R.random() * 6.28; r = .28 * math.sqrt(R.random()); z = R.uniform(.14, .26)
        m.card('yellow' if i % 3 else 'pink', (r * math.cos(a), r * math.sin(a), z), .1, (R.uniform(-.4, .4), R.uniform(-.5, .2), 1), R.random() * 6, (0, 0, -3), 1.0)
    m.save('flowers')

def pumpkins():
    m = Model()
    for x, y, r in ((0, 0, .34), (.5, -.12, .24), (-.36, .24, .22)):
        p = ball(r, 9, .78); p[-1] = (1e-4, r * .58); p[-2] = (r * .3, r * .7)
        m.lathe(p, (x, y, r * .74), 'fruit_pumpkin', seg=30, lobes=10, depth=.13, rot=(R.uniform(-.1, .1), R.uniform(-.1, .1), 0))
        m.lathe([(.045, 0), (.03, .07), (.035, .13), (1e-4, .135)], (x, y, r * 1.28), 'fruit_stem', seg=6, rot=(.25, .2, 0))
        for i in range(3): m.leaf('dock', (x + r * .9 * math.cos(i * 2 + x), y + r * .9 * math.sin(i * 2 + x), .02), i * 2 + x, .5, .3, .24, bend=.7)
    m.save('pumpkins', reach=.4)

def f_milk(m, W, D):
    """Glass bottles full of milk, with red foil caps."""
    for i in range(4):
        for j in range(3):
            x, y = -.25 + i * .167, -.165 + j * .165
            m.lathe([(1e-4, 0), (.062, .004), (.066, .03), (.066, .2), (.05, .255), (.03, .29), (.03, .325)], (x, y, .035), 'milk', seg=10, tone=R.uniform(.95, 1.05))
            m.lathe([(.034, 0), (.036, .03), (1e-4, .034)], (x, y, .35), 'carton_red', seg=10)

def plate_sandwich():
    """Four toasted sandwiches, cut corner to corner, on a wooden board."""
    m = Model(); m.board((.66, .56, .035), (0, 0, .02), 'new_board', bevel=.012)
    def wedge(x, y, a, z0):
        M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(a, 4, 'Z')
        z = z0
        for mat, h, k in (('bread', .04, 1), ('lettuce', .012, 1.1), ('cheese_slice', .016, 1.05), ('ham_slice', .022, 1.04), ('bread', .04, 1)):
            r = .125 * k; q = [(-r, -r), (r, -r), (-r, r)]
            v = [M @ Vector((x_, y_, zz)) for zz in (z, z + h) for x_, y_ in q]
            m.add(v, [(3, 4, 5), (2, 1, 0), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], [[(0, 0), (.1, 0), (.1, .1)]] * 2 + [[(0, 0), (.1, 0), (.1, .1), (0, .1)]] * 3, mat, tone=R.uniform(.92, 1.08))
            if mat == 'bread':   # the crumb shows on the cut side
                a_, b_ = q[1], q[2]; o = .002
                m.add([M @ Vector((a_[0] * .9 + o + .005, a_[1] * .9 + o + .005, z + .006)), M @ Vector((b_[0] * .9 + o + .005, b_[1] * .9 + o + .005, z + .006)), M @ Vector((b_[0] * .9 + o + .005, b_[1] * .9 + o + .005, z + h - .006)), M @ Vector((a_[0] * .9 + o + .005, a_[1] * .9 + o + .005, z + h - .006))],
                      [(0, 1, 2, 3)], [[(0, 0), (.1, 0), (.1, .1), (0, .1)]], 'bread_cut')
            z += h
    for i, (x, y) in enumerate(((-.15, -.12), (.15, -.12), (-.15, .13), (.15, .13))):
        wedge(x - .012, y - .012, i * .3, .04); wedge(x + .02, y + .02, math.pi + i * .3, .04)
    m.save('plate_sandwich', reach=.2, ao=.7, floor=.45)

def lunch_box():
    """A striped takeaway carton with a folded top and a handle."""
    m = Model()
    for i in range(8):
        x = -.245 + i * .07; mat = 'carton_red' if i % 2 else 'carton_white'
        m.board((.07, .42, .3), (x, 0, .16), mat, bevel=0, tone=1)
    for y in (-1, 1): m.board((.56, .235, .012), (0, y * .105, .345), 'carton_white', rot=(-y * .42, 0, 0), bevel=0, tone=1)
    m.board((.3, .02, .1), (0, 0, .43), 'carton_red', bevel=.004, tone=1); m.board((.16, .024, .035), (0, 0, .435), 'dark', bevel=0, tone=1)
    m.lathe([(.075, 0), (.07, .003), (1e-4, .004)], (0, -.211, .17), 'cheese_slice', seg=16, rot=(1.571, 0, 0))
    m.save('lunch_box', reach=.2, ao=.6, floor=.5)

def trough():
    """A feeding trough of rough boards on trestles, half full of greens."""
    m = Model(); L = 1.9
    for e in (-1, 1):
        for k in range(2): m.board((L, .03, .17), (0, e * (.17 + k * .055), .42 + k * .15), 'old_board', rot=(-e * .35, 0, 0), cuts=3)
        m.board((.04, .52, .34), (e * (L / 2 - .02), 0, .47), 'old_board')
        for y in (-1, 1): m.board((.08, .08, .62), (e * .7, y * .22, .3), 'old_board', rot=(y * .22, 0, 0))
        m.board((.07, .6, .07), (e * .7, 0, .2), 'old_board')
    m.board((L, .3, .03), (0, 0, .34), 'old_board', cuts=2)
    m.board((L - .08, .4, .05), (0, 0, .47), 'straw', bevel=.02)
    for i in range(46):
        x, y = R.uniform(-.85, .85), R.uniform(-.15, .15)
        m.leaf(('dock', 'frond', 'nettle')[i % 3], (x, y, .48), R.random() * 6.28, R.uniform(.2, .9), .22, .16, bend=.7, up=(x, y, 0), tone=R.uniform(.7, 1.1))
    m.save('trough', reach=.4, ao=.8)

def cart():
    """A two-wheeled farm trailer; the drawbar points to -x, the load goes on the bed at 0.72 m."""
    m = Model(); q = (1.571, 0, 0); L, B, H = 2.3, 1.36, .66
    for i in range(8): m.board((L, B / 8 - .008, .04), (0, -B / 2 + B / 8 * (i + .5), H), 'old_board', cuts=3)
    for y in (-.4, .4): m.board((L, .09, .11), (0, y, H - .08), 'iron_dark', bevel=.01, tone=1)
    for e in (-1, 1):
        for k in range(2): m.board((L, .03, .13), (0, e * B / 2, H + .1 + k * .15), 'paint_green', cuts=3, tone=R.uniform(.9, 1.1)); m.board((.03, B, .13), (e * L / 2, 0, H + .1 + k * .15), 'paint_green', tone=R.uniform(.9, 1.1))
        for x in (-1.08, 0, 1.08): m.board((.06, .035, .34), (x, e * (B / 2 + .03), H + .15), 'iron_dark', tone=1.2)
        r, w = .4, .2; y = e * .78
        m.lathe([(r * .6, -w / 2), (r * .92, -w / 2), (r, -w * .35), (r, w * .35), (r * .92, w / 2), (r * .6, w / 2), (r * .6, -w / 2)], (.25, y, r), 'tyre_rubber', seg=24, rot=q, smooth=False)
        for s_ in (-1, 1): m.lathe([(r * .6, 0), (r * .5, -.02), (r * .2, -.02), (1e-4, .03)], (.25, y + s_ * w * .38, r), 'paint_yellow', seg=18, rot=(-s_ * 1.571, 0, 0))
        beam(m, (-1.12, e * .36, H - .08), (-1.95, 0, .56), .07, 'iron_dark')
    m.lathe([(.045, -.78), (.045, .78)], (.25, 0, .4), 'iron_dark', seg=8, rot=q)
    m.save('cart', reach=.5, ao=.8)

def crow(name, spread):
    """A carrion crow facing -y, on the ground or with open wings."""
    m = Model(); b = 'crow_black'
    m.lathe([(1e-4, -.2), (.045, -.17), (.085, -.07), (.09, .03), (.065, .12), (.03, .17), (1e-4, .18)], (0, .02, .17), b, seg=12, rot=(1.571 - .25, 0, 0), scale=(.95, .95, 1), tone=1.1)
    m.lathe(ball(.055, 7), (0, -.17, .245), b, seg=12, tone=1.2)
    m.lathe([(.024, 0), (.016, .035), (1e-4, .075)], (0, -.212, .242), 'crow_beak', seg=7, rot=(1.571 + .12, 0, 0))
    for e in (-1, 1):
        m.lathe(ball(.008, 4), (e * .043, -.2, .262), 'milk', seg=6)
        m.board((.012, .012, .1), (e * .035, .02, .05), 'crow_beak', bevel=0); m.board((.045, .07, .008), (e * .035, .0, .005), 'crow_beak', bevel=0)
        if spread:
            for k in range(6):   # flight feathers fan out from the shoulder
                a = -.35 + k * .22; ln = .44 - .035 * k
                M = Matrix.Translation((e * .06, -.03, .22)) @ Matrix.Rotation(e * -.12, 4, 'Y') @ Matrix.Rotation(e * a, 4, 'Z')
                m.board((ln, .075, .008), M @ Vector((e * ln / 2, 0, 0)), b, rot=M.to_3x3().to_4x4(), bevel=0, tone=R.uniform(.9, 1.3))
        else:
            m.lathe([(1e-4, -.17), (.05, -.1), (.055, .02), (.03, .13), (1e-4, .16)], (e * .07, .03, .185), b, seg=8, rot=(1.571 + .18, 0, 0), scale=(.35, 1, 1), tone=1.35)
    for k in range(-2, 3): m.board((.035, .2, .008), (k * .02, .26, .13), b, rot=(-.2, 0, -k * .09), bevel=0, tone=1.1)
    m.save(name, ground=False, ao=.4, reach=.1)

BUILD = dict(crate_milk=lambda: crate('crate_milk', f_milk), plate_sandwich=plate_sandwich, lunch_box=lunch_box, trough=trough, cart=cart,
    crow=lambda: crow('crow', False), crow_fly=lambda: crow('crow_fly', True),
    barn=barn, silo=silo, stall_farm=stall_farm, fence_farm=fence_farm, hay=hay, chicken_coop=chicken_coop, windmill=windmill, windmill_wheel=windmill_wheel, tractor=tractor, scarecrow=scarecrow, sign_board=sign_board, well=well,
    crate_tomato=lambda: crate('crate_tomato', f_tomato), crate_carrot=lambda: crate('crate_carrot', f_carrot), crate_potato=lambda: crate('crate_potato', f_potato),
    plant_tomato=plant_tomato, plant_carrot=plant_carrot, plant_potato=plant_potato, soil_bed=soil_bed, money_tray=money_tray, bush=bush, grass_tuft=grass_tuft, flowers=flowers, pumpkins=pumpkins,
    tree_round=lambda: tree('tree_round', 1.75, ((0, 0, 3.05, 1.05), (.75, .2, 2.5, .72), (-.7, .3, 2.55, .75), (.05, -.7, 2.45, .72)), 'twig', .56, 135),
    tree_pine=lambda: tree('tree_pine', 2.3, ((0, 0, 3.9, .95), (.55, -.3, 3.1, .8), (-.55, -.1, 3.2, .8), (.1, .6, 3.0, .75)), 'twig2', .54, 125))

def build(models):
    os.makedirs(OUT, exist_ok=True)
    for k, f in models.items():
        if not ONLY or k in ONLY: R.seed(k); f()

if __name__ == '__main__': build(BUILD)
