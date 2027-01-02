"""Models of the deli market and the burger diner of Farm Rush, made with the tools of farm_models.py.
Usage: town_models.py outdir [name ...]   (Blender's bpy module). Signs and lettering: town_signs.py"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import farm_models as F
from farm_models import Model, R, ball, beam, build, crate, crown, limb
from work_models import loft, rope
from mathutils import Euler, Matrix, Vector

F.CELLS['palm'] = 15
F.GLOW.update({'glow_warm': 1.0, 'neon_red': 2.2, 'neon_teal': 1.8, 'glow_ember': 2.0, 'shop_inside': .22, 'diner_inside': .5, 'glow_bulb': 1.6})
F.MATS.update({
    # surfaces with a photo texture (Look.SURFACES)
    'town_brick': ((.34, .17, .12), .9, 0), 'town_brick_dark': ((.24, .13, .10), .9, 0), 'plaster_cream': ((.66, .56, .40), .9, 0), 'plaster_rose': ((.56, .33, .24), .9, 0),
    'cut_stone': ((.52, .48, .41), .9, 0), 'slate_roof': ((.15, .165, .185), .8, 0), 'shop_green': ((.022, .10, .06), .5, 0), 'shop_blue': ((.025, .07, .15), .5, 0), 'shop_red': ((.20, .022, .02), .5, 0),
    'shop_white': ((.66, .64, .58), .5, 0), 'terracotta_pot': ((.40, .17, .09), .9, 0), 'oak_top': ((.46, .28, .13), .6, 0), 'marble_top': ((.68, .66, .62), .3, 0), 'concrete_slab': ((.38, .36, .33), .9, 0),
    'retro_red': ((.42, .025, .02), .35, 0), 'retro_teal': ((.06, .30, .29), .35, 0), 'retro_cream': ((.68, .62, .48), .4, 0), 'canvas_yellow': ((.68, .42, .05), .9, 0), 'oven_wall': ((.38, .17, .11), .9, 0),
    # plain ones
    'chrome': ((.62, .63, .65), .28, 1), 'steel_sheet': ((.48, .49, .51), .42, 1), 'black_steel': ((.022, .022, .024), .42, 0), 'enamel': ((.70, .69, .66), .25, 0), 'window': ((.05, .07, .09), .06, 0), 'curtain': ((.52, .48, .40), .95, 0),
    'shop_inside': ((.34, .19, .08), 1, 0), 'diner_inside': ((.80, .46, .19), 1, 0), 'glow_warm': ((1.0, .66, .30), .5, 0), 'glow_bulb': ((1.0, .80, .5), .5, 0), 'neon_red': ((1.0, .06, .05), .4, 0), 'neon_teal': ((.08, .75, .68), .4, 0), 'glow_ember': ((1.0, .22, .03), .9, 0),
    'case_glass': ((.7, .8, .82), .05, 0), 'pool_water': ((.03, .12, .13), .05, 0), 'foam': ((.72, .80, .82), .4, 0), 'tyre': ((.025, .025, .027), .9, 0),
    'meat_red': ((.36, .035, .03), .35, 0), 'meat_fat': ((.74, .56, .46), .4, 0), 'ham_skin': ((.42, .15, .065), .38, 0), 'ham_rind': ((.26, .085, .035), .4, 0), 'bone': ((.70, .64, .50), .6, 0), 'twine': ((.60, .48, .30), .95, 0),
    'butcher_paper': ((.62, .50, .36), .8, 0), 'cheese_yellow': ((.76, .46, .07), .45, 0), 'cheese_pale': ((.78, .64, .32), .5, 0), 'cheese_wax': ((.44, .04, .03), .35, 0), 'cheese_rind': ((.56, .38, .17), .7, 0),
    'bun': ((.56, .28, .085), .42, 0), 'bun_cut': ((.76, .58, .32), .8, 0), 'sesame': ((.80, .68, .46), .6, 0), 'patty': ((.13, .055, .028), .6, 0), 'char': ((.03, .016, .012), .7, 0), 'fries': ((.78, .50, .12), .55, 0),
    'plate_white': ((.74, .73, .70), .2, 0), 'bowl_blue': ((.05, .14, .24), .2, 0), 'stew_gravy': ((.27, .095, .025), .2, 0), 'mash': ((.76, .66, .42), .7, 0), 'pea': ((.14, .32, .05), .4, 0), 'ketchup': ((.52, .02, .015), .2, 0), 'mustard': ((.72, .42, .02), .3, 0),
    'cactus_skin': ((.10, .20, .075), .7, 0), 'cactus_spine': ((.58, .50, .34), .9, 0), 'cactus_bloom': ((.78, .70, .62), .8, 0), 'palm_trunk': ((.29, .22, .155), .95, 0), 'dry_grass': ((.50, .38, .19), 1, 0), 'apple_red': ((.44, .03, .025), .25, 0), 'apple_green': ((.28, .42, .06), .3, 0), 'orange_fruit': ((.80, .30, .02), .45, 0), 'pebble_tan': ((.40, .32, .24), .95, 0),
    'decal_town': ((1, 1, 1), .6, 0), 'decal_bill': ((1, 1, 1), .8, 0), 'note_paper': ((.36, .44, .30), .9, 0), 'decal_diner': ((1, 1, 1), .5, 0)})
Q = (math.pi / 2, 0, 0)

# Every material is a draw call, and a house needs twenty colours. So paints of the same kind share one material and
# the colour goes into the vertices next to the ambient occlusion: v_* materials (Look knows them by name).
SHARED = {'v_paint': ('shop_green', 'shop_blue', 'shop_red', 'shop_white', 'paint_green', 'paint_yellow'), 'v_canvas': ('canvas_red', 'canvas_white', 'canvas_blue', 'canvas_green', 'canvas_yellow'),
    'v_brick': ('town_brick', 'town_brick_dark'), 'v_plaster': ('plaster_cream', 'plaster_rose'), 'v_stone': ('cut_stone', 'concrete_slab', 'terracotta_pot'), 'v_board': ('new_board', 'old_board')}
SHARED = {m: k for k, l in SHARED.items() for m in l}
OWN = ('leaf', 'window', 'case_glass', 'pool_water', 'slate_roof', 'oak_top', 'marble_top', 'straw', 'soil_bed', 'tree_bark', 'palm_trunk', 'log_wood', 'oven_wall')
F.MATS.update({k: ((1, 1, 1), .8, 0) for k in ('v_paint', 'v_canvas', 'v_brick', 'v_plaster', 'v_stone', 'v_board', 'v_matte')}); F.MATS.update(v_gloss=((1, 1, 1), .3, 0), v_metal=((1, 1, 1), .3, 1))
def srgb(c): return 12.92 * c if c < .0031308 else 1.055 * c ** (1 / 2.4) - .055
def save_shared(s, name, _save=F.Model.save, **k):
    s.tint = []
    for i, m in enumerate(s.m):
        if m in OWN or m in F.GLOW or m.startswith('decal_'): s.tint.append((1, 1, 1)); continue
        c, rough, metal = F.MATS[m]; s.tint.append(tuple(srgb(x) for x in c)); s.m[i] = SHARED.get(m) or ('v_metal' if metal else 'v_gloss' if rough < .48 else 'v_matte')
    _save(s, name, **k)
F.Model.save = save_shared

# ------------------------------------------------------------------ parts
def panel(m, o, u, v, w, h, mat, holes=(), step=.9, tone=1, flip=False):
    """A flat wall as a grid of quads with UVs in metres, so that the ambient occlusion has corners to sit on. holes: (x0, x1, y0, y1)."""
    o, u, v = Vector(o), Vector(u), Vector(v)
    def cuts(L, hs):
        c = sorted({0.0, L, *[min(max(x, 0), L) for x in hs]}); out = [c[0]]
        for a, b in zip(c, c[1:]):
            n = max(1, round((b - a) / step)); out += [a + (b - a) * (i + 1) / n for i in range(n)]
        return out
    X, Y = cuts(w, [a for q in holes for a in q[:2]]), cuts(h, [a for q in holes for a in q[2:]])
    off = R.random() * 3
    for x0, x1 in zip(X, X[1:]):
        for y0, y1 in zip(Y, Y[1:]):
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            if x1 - x0 < 1e-4 or y1 - y0 < 1e-4 or any(a < cx < b and c < cy < d for a, b, c, d in holes): continue
            q = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
            if flip: q.reverse()
            m.flat[len(m.f)] = .84; m.add([o + u * a + v * b for a, b in q], [(0, 1, 2, 3)], [[(a + off, b) for a, b in q]], mat, tone=tone)

def decal(m, mat, cell, at, w, h, face=(0, -1, 0), tone=1):
    """A sign cut out of a picture; cell = (u0, v0, u1, v1) from the top left."""
    n = Vector(face); u = Vector((0, 0, 1)).cross(n).normalized(); v = n.cross(u); at = Vector(at); u0, v0, u1, v1 = cell
    m.add([at - u * w / 2 - v * h / 2, at + u * w / 2 - v * h / 2, at + u * w / 2 + v * h / 2, at - u * w / 2 + v * h / 2], [(0, 1, 2, 3)], [[(u0, 1 - v1), (u1, 1 - v1), (u1, 1 - v0), (u0, 1 - v0)]], mat, tone=tone)

def tube(m, pts, rad, mat, seg=8, lobes=0, depth=0, tone=1, vs=1):
    """A round skin along a path; rad is a number or one radius per point."""
    pts = [Vector(p) for p in pts]; rad = rad if isinstance(rad, (list, tuple)) else [rad] * len(pts); rings = []; x = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        x = (x - d * x.dot(d)).normalized() if x is not None else d.orthogonal().normalized()
        y = d.cross(x); ring = []
        for j in range(seg + 1):
            t = 2 * math.pi * j / seg; k = rad[i] * (1 - depth * (.5 + .5 * math.cos(lobes * t))) if lobes else rad[i]; ring.append(p + (x * math.cos(t) + y * math.sin(t)) * k)
        rings.append(ring)
    loft(m, rings, mat, tone, vs=vs)

def sweep(m, hx, hy, r, prof, mat, seg=5, tone=1, arc=None):
    """A moulding round a rectangle with round corners. prof: (outwards, z) from the bottom up."""
    path = []
    for cx, cy, a0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        for i in range(seg + 1): a = math.radians(a0 + 90 * i / seg); path.append((cx * (hx - r), cy * (hy - r), math.cos(a), math.sin(a)))
    path.append(path[0]); W = len(path); vs, ns, us, fs = [], [], [], []; L = [0]
    for p, q in zip(path, path[1:]): L.append(L[-1] + math.hypot(p[0] + p[2] * r - q[0] - q[2] * r, p[1] + p[3] * r - q[1] - q[3] * r))
    run = 0
    for (o0, z0), (o1, z1) in zip(prof, prof[1:]):
        b = len(vs); d = math.hypot(o1 - o0, z1 - z0) or 1; nz, nr = -(o1 - o0) / d, (z1 - z0) / d
        for o, z, t in ((o0, z0, run), (o1, z1, run + d)):
            for (x, y, c, s), l in zip(path, L): vs.append((x + c * (r + o), y + s * (r + o), z)); ns.append((c * nr, s * nr, nz)); us.append((l, t))
        run += d
        for j in range(W - 1):
            f = (b + j, b + j + 1, b + W + j + 1, b + W + j); fs.append(f)
    m.add(vs, fs, [[us[i] for i in f] for f in fs], mat, ns, tone)
    return path

def cap(m, hx, hy, r, z, mat, seg=5, tone=1, rise=0):
    """A flat (or slightly domed) lid for sweep()."""
    pts = []
    for cx, cy, a0 in ((1, -1, -90), (1, 1, 0), (-1, 1, 90), (-1, -1, 180)):
        for i in range(seg + 1): a = math.radians(a0 + 90 * i / seg); pts.append((cx * (hx - r) + r * math.cos(a), cy * (hy - r) + r * math.sin(a)))
    n = len(pts); K = (1, .82, .5, 0.001); vs = [(x * k, y * k, z + rise * (1 - k * k)) for k in K for x, y in pts]; fs = []
    for i in range(len(K) - 1):
        for j in range(n): fs.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    m.add(vs, fs, [[(vs[i][0], vs[i][1]) for i in f] for f in fs], mat, [(x * rise * .6, y * rise * .6, 1) for x, y, _ in vs], tone)

def awning(m, x0, x1, y0, y1, z0, z1, mats, n, side=-1, drop=.16, sag=.04):
    """Striped canvas from the wall (y0, z0) out to (y1, z1), with a scalloped valance; seen from above and below."""
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n; rows = []
        for t in (0, .33, .66, 1): rows.append([(x, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t - sag * math.sin(math.pi * t) * (1 + .3 * math.sin(x * 9))) for x in (a, (a + b) / 2, b)])
        val = [(a + (b - a) * k / 4, y1 + side * .01, z1 - drop * (.72 + .28 * math.sin(math.pi * k / 4))) for k in range(5)]
        for fl in (False, True):
            loft(m, rows, mats[i % len(mats)], .62 if fl == (side > 0) else 1, flip=fl, vs=0)
            top = [(a + (b - a) * k / 4, y1, z1) for k in range(5)]; loft(m, [top, val], mats[i % len(mats)], .95, flip=fl, vs=1)

def sash(m, x, z, w, h, y, trim='shop_white', box=False, sill='cut_stone', lintel=True):
    """A sash window set back in a wall that faces -y at y; (x, z) is the middle of its sill."""
    d = .13; o = [(x - w / 2, z), (x + w / 2, z), (x + w / 2, z + h), (x - w / 2, z + h)]
    for (ax, az), (bx, bz) in zip(o, o[1:] + o[:1]): m.add([(ax, y, az), (ax, y + d, az), (bx, y + d, bz), (bx, y, bz)], [(3, 2, 1, 0)], [[(0, 0), (d, 0), (d, 1), (0, 1)]], sill, tone=.8)
    m.add([(px, y + d, pz) for px, pz in o], [(0, 1, 2, 3)], [[(0, 0), (1, 0), (1, 1), (0, 1)]], 'window')
    for e in (-1, 1):
        m.board((.06, .05, h), (x + e * (w / 2 - .03), y + d - .02, z + h / 2), trim, bevel=0, tone=1); m.board((w * .2, .012, h * .94), (x + e * w * .34, y + d - .008, z + h * .5), 'curtain', bevel=0, tone=.85)
    for k in (.03, h * .5, h - .03): m.board((w, .05, .055), (x, y + d - .022, z + k), trim, bevel=0, tone=1)
    m.board((.03, .03, h), (x, y + d - .012, z + h / 2), trim, bevel=0, tone=1)
    m.board((w + .24, .16, .09), (x, y - .03, z - .045), sill, bevel=.012, tone=1.05)
    if lintel: m.board((w + .28, .09, .2), (x, y - .015, z + h + .1), sill, bevel=.012, tone=1.02); m.board((.15, .13, .24), (x, y - .025, z + h + .11), sill, bevel=.012, tone=1.1)
    if box:
        m.board((w + .1, .2, .17), (x, y - .15, z + .07), 'shop_green', bevel=.01, tone=1)
        for i in range(7): m.card('twig3' if i % 2 else 'twig', (x + (i / 6 - .5) * w, y - .17 + R.uniform(-.03, .03), z + .2), .27, (R.uniform(-.3, .3), -.7, .9), R.random() * 6, (x, y + .3, z - .3), .7)
        for i in range(6): m.card('pink', (x + (i / 5 - .5) * w * .95, y - .23 + R.uniform(-.03, .04), z + .26 + R.uniform(-.06, .04)), .1, (R.uniform(-.3, .3), -.8, .8), R.random() * 6, (x, y + 1, z - 1), 1.1)

def turned(m, prof, mat, seg=9, tone=1):
    """Like lathe, but the texture runs along the profile, so flat rims do not smear; prof: (radius, z)."""
    r = prof[0][0]; sweep(m, r, r, r, [(a - r, z) for a, z in prof], mat, seg, tone)

# ------------------------------------------------------------------ the street
def house(name, wall, paint, stripes, sign, sillm='cut_stone', box=True, dormer=True, shut=None):
    """A town house with a shop: recessed sash windows, stone dressings, a lit shop window with goods, slate roof."""
    m = Model(); W, D, E = 2.1, 1.6, 5.35; top = 7.0; gz = 2.72
    wins = [(-1.05, 3.25), (1.05, 3.25)] if name != 'townhouse_c' else [(-1.3, 3.25), (0, 3.25), (1.3, 3.25)]
    ww, wh = (.86, 1.45) if len(wins) == 2 else (.66, 1.45)
    panel(m, (-W, -D, gz), (1, 0, 0), (0, 0, 1), 2 * W, E - gz, wall, [(x - ww / 2 + W, x + ww / 2 + W, z - gz, z + wh - gz) for x, z in wins])
    for s in (-1, 1):   # side walls up to the gable, and the back
        panel(m, (s * W, -D if s > 0 else D, 0), (0, s, 0), (0, 0, 1), 2 * D, E, wall, step=1.3)
        m.add([(s * W, -s * D, E), (s * W, s * D, E), (s * W, 0, top)], [(0, 1, 2)], [[(0, E), (2 * D, E), (D, top)]], wall, tone=1)
    panel(m, (W, D, 0), (-1, 0, 0), (0, 0, 1), 2 * W, E, wall, step=2)
    for i, (x, z) in enumerate(wins):
        sash(m, x, z, ww, wh, -D, box=box, sill=sillm)
        if shut:
            for e in (-1, 1):
                m.board((.34, .05, wh), (x + e * (ww / 2 + .2), -D - .035, z + wh / 2), shut, bevel=.01, tone=1)
                for k in range(7): m.board((.25, .02, .1), (x + e * (ww / 2 + .2), -D - .065, z + .17 + k * .185), shut, rot=(.5, 0, 0), bevel=0, tone=.85)
    # string course, cornice, quoins
    m.board((2 * W + .1, .12, .14), (0, -D - .02, gz + .1), sillm, bevel=.02, tone=1.05)
    for k, (o, h, z) in enumerate(((.06, .1, E - .24), (.14, .1, E - .14), (.24, .12, E - .03))): m.board((2 * W + 2 * o * .4, .2 + o, h), (0, -D - o / 2 + .1, z), sillm, bevel=.015, tone=1.05)
    for i in range(14): m.board((.09, .13, .1), (-W + .2 + i * (2 * W - .4) / 13, -D - .1, E - .28), sillm, bevel=0, tone=1)
    if wall.startswith('town_brick'):
        for e in (-1, 1):
            for i in range(6): w = .36 if i % 2 else .24; m.board((w, .05, .36), (e * (W - w / 2 + .005), -D - .012, gz + .4 + i * .4), sillm, bevel=.012, tone=R.uniform(.92, 1.08))
    # slate roof with ridge, lead gutter, chimneys, dormers
    y1 = D + .3; ze = E + .02; sl = math.hypot(y1, top + .12 - ze); k = (top + .12 - ze) / y1
    for s in (-1, 1):
        u = (1, 0, 0) if s < 0 else (-1, 0, 0); panel(m, (-W - .06 if s < 0 else W + .06, s * y1, ze), u, Vector((0, -s * y1, top + .12 - ze)).normalized(), 2 * W + .12, sl, 'slate_roof', step=1.1)
        m.board((2 * W + .14, .1, .09), (0, s * (y1 + .02), ze - .03), 'black_steel', bevel=.02, tone=1.6)
    for s in (-1, 1):   # the roof's edge seen from the side
        for e in (-1, 1): beam(m, (s * (W + .05), e * y1, ze - .05), (s * (W + .05), 0, top + .06), .09, sillm, .9)
    m.board((2 * W + .16, .2, .09), (0, 0, top + .12), 'slate_roof', bevel=.03, tone=.75)
    for x in ((-1.55,) if name == 'townhouse_b' else (1.6,)):
        m.board((.62, .5, 1.5), (x, .35, top - .1), 'town_brick_dark', bevel=0, tone=1); m.board((.74, .62, .1), (x, .35, top + .64), sillm, bevel=.015)
        for e in (-.15, .15): m.lathe([(.1, 0), (.085, .26), (.11, .28), (.11, .33), (.07, .34)], (x + e, .35, top + .68), 'terracotta_pot', seg=10)
    if dormer:
        for x in (-.95, .95) if name == 'townhouse' else (.1,):
            y = -1.12; zb = ze + k * (y1 + y) ; h = .78; yb = -y1 + (zb + h - ze) / k
            m.board((.72, .06, h), (x, y, zb + h / 2), 'shop_white', bevel=0, tone=1); m.board((.5, .03, h - .22), (x, y - .035, zb + h / 2), 'window', bevel=0)
            for z in (zb + h / 2,): m.board((.5, .04, .04), (x, y - .05, z), 'shop_white', bevel=0, tone=1)
            m.board((.035, .04, h - .2), (x, y - .05, zb + h / 2), 'shop_white', bevel=0, tone=1)
            for e in (-1, 1): m.add([(x + e * .36, y, zb), (x + e * .36, y, zb + h), (x + e * .36, yb, zb + h)], [(0, 1, 2) if e > 0 else (2, 1, 0)], [[(0, 0), (0, h), (1, h)]], 'slate_roof', tone=.8)
            for e in (-1, 1): m.board((.56, yb - y + .22, .05), (x + e * .22, (y + yb) / 2 - .05, zb + h + .13), 'slate_roof', rot=(0, e * .62, 0), bevel=0, tone=.85)
            m.add([(x - .4, y - .02, zb + h - .02), (x + .4, y - .02, zb + h - .02), (x, y - .02, zb + h + .27)], [(0, 1, 2)], [[(0, 0), (1, 0), (.5, .3)]], 'shop_white')
    # the shop: painted timber front, recessed lit window with goods, door, fascia with its name, awning
    sx0, sx1 = -W + .22, .72; dx0, dx1 = .92, W - .22; f = -D
    panel(m, (-W, f, 0), (1, 0, 0), (0, 0, 1), 2 * W, gz, paint, [(sx0 + W, sx1 + W, .62, 2.0), (dx0 + W, dx1 + W, .05, 2.05)], step=1.2)
    for x in (-W + .09, .82, W - .09): m.board((.18, .1, 2.15), (x, f - .05, 1.07), paint, bevel=.02, tone=1.1); m.board((.22, .14, .16), (x, f - .06, .1), paint, bevel=.015, tone=1); m.board((.22, .14, .12), (x, f - .06, 2.1), paint, bevel=.015, tone=1.15)
    m.board((sx1 - sx0 - .1, .04, .4), ((sx0 + sx1) / 2, f - .02, .35), paint, bevel=.015, tone=1.2); m.board((sx1 - sx0 + .1, .2, .07), ((sx0 + sx1) / 2, f - .06, .62), paint, bevel=.015, tone=1.2)
    m.add([(sx0, f + .55, .62), (sx1, f + .55, .62), (sx1, f + .55, 2.0), (sx0, f + .55, 2.0)], [(0, 1, 2, 3)], [[(0, 0), (1, 0), (1, 1), (0, 1)]], 'shop_inside')
    for x, n in ((sx0, 1), (sx1, -1)): q = [(x, f, .62), (x, f + .55, .62), (x, f + .55, 2.0), (x, f, 2.0)]; m.add(q if n > 0 else q[::-1], [(0, 1, 2, 3)], [[(0, 0), (1, 0), (1, 1), (0, 1)]], 'shop_inside', tone=.7)
    for z, dep in ((.64, .5), (1.28, .28)): m.board((sx1 - sx0, dep, .04), ((sx0 + sx1) / 2, f + .55 - dep / 2, z), 'oak_top', bevel=0, tone=1.1)
    goods(m, sign, sx0, sx1, f)
    for i in range(1, 3): m.board((.045, .05, 1.38), (sx0 + (sx1 - sx0) * i / 3, f + .03, 1.31), paint, bevel=0, tone=1.2)
    m.board((sx1 - sx0, .05, .05), ((sx0 + sx1) / 2, f + .03, 1.72), paint, bevel=0, tone=1.2)
    m.board((dx1 - dx0, .06, 2.0), ((dx0 + dx1) / 2, f + .2, 1.05), paint, bevel=0, tone=.95); m.board((.62, .05, 1.05), ((dx0 + dx1) / 2, f + .17, 1.35), 'window', bevel=0); m.board((.03, .06, 1.05), ((dx0 + dx1) / 2, f + .15, 1.35), paint, bevel=0, tone=1.2)
    m.lathe(ball(.035, 5), (dx0 + .1, f + .13, 1.0), 'brass', seg=8); m.board((1.1, .5, .12), ((dx0 + dx1) / 2, f - .1, .05), sillm, bevel=.02)
    m.board((2 * W - .02, .12, .44), (0, f - .07, 2.42), paint, bevel=.02, tone=1.1); decal(m, 'decal_town', (0, sign / 4, 1, (sign + 1) / 4), (0, f - .134, 2.42), 3.3, .4125)
    awning(m, -W + .05, W - .05, f - .05, f - .78, 2.2, 1.9, stripes, 9, drop=.2)
    for e in (-1, 1): beam(m, (e * (W - .1), f, 1.75), (e * (W - .1), f - .76, 1.88), .03, 'black_steel')
    m.save(name, reach=.9, ao=.75, floor=.38)

def goods(m, sign, x0, x1, f):
    """What lies in the shop window: meat, bread, cheese or fruit."""
    n = 6; w = (x1 - x0) / n
    for z, y, k in ((.66, f + .2, 1), (1.3, f + .4, .85)):
        for i in range(n):
            x = x0 + (i + .5) * w
            if sign == 0: ham(m, (x, y, z + .08), .3 * k, (0, 1.57, R.uniform(-.4, .4)), seg=7)
            elif sign == 1: m.lathe(ball(.13 * k, 5, 1.0), (x, y, z + .07), 'bun' if i % 2 else 'bread', seg=8, scale=(1.25, .8, .7))
            elif sign == 2: wheel(m, (x, y, z), .15 * k, .1, ('cheese_yellow', 'cheese_wax', 'cheese_rind')[i % 3], seg=10)
            else: [m.lathe(ball(.065, 4), (x + a, y + b, z + .05 + c), ('apple_red', 'orange_fruit', 'apple_green')[i % 3], seg=6) for a, b, c in ((-.07, -.05, 0), (.07, -.05, 0), (0, .06, 0), (0, 0, .09))]
    if sign == 0:
        for i in range(5): ham(m, (x0 + .25 + i * .5, f + .12, 1.62), .26, (0, 0, R.random() * 6), seg=7)

def fountain():
    """A stone town fountain: moulded basin, two carved bowls and falling water."""
    m = Model(); S = 'cut_stone'
    turned(m, [(1.78, 0), (1.78, .1), (1.66, .12), (1.66, .16), (1.56, .2), (1.52, .42), (1.6, .47), (1.62, .56), (1.58, .6), (1.36, .6), (1.33, .57), (1.33, .2), (.01, .2)], S)
    for i in range(12): a = i * math.pi / 6; M = Matrix.Rotation(a, 4, 'Z'); m.board((.16, .1, .34), M @ Vector((0, -1.57, .34)), S, rot=M, bevel=.02, tone=1.05)
    m.lathe([(1.335, 0), (.3, .004)], (0, 0, .47), 'pool_water', seg=36)
    turned(m, [(.42, .2), (.42, .5), (.34, .54), (.2, .62), (.16, .8), (.22, .95), (.15, 1.08), (.24, 1.17), (.5, 1.24), (.74, 1.34), (.79, 1.4), (.78, 1.44), (.72, 1.44), (.66, 1.39), (.01, 1.36)], S, 6)
    m.lathe([(.7, 0), (.1, .002)], (0, 0, 1.415), 'pool_water', seg=24)
    turned(m, [(.13, 1.36), (.1, 1.5), (.13, 1.62), (.09, 1.72), (.2, 1.8), (.37, 1.87), (.4, 1.92), (.37, 1.94), (.01, 1.9)], S, 5); m.lathe([(.35, 0), (.02, .002)], (0, 0, 1.93), 'pool_water', seg=18)
    m.lathe([(.07, 1.9), (.05, 1.98), (.1, 2.06), (.09, 2.14), (.03, 2.2), (.001, 2.26)], (0, 0, 0), S, seg=12)
    for r0, z0, r1, z1, n in ((.78, 1.43, .96, .48, 14), (.39, 1.93, .5, 1.42, 9)):   # thin curving jets
        for i in range(n):
            a = 2 * math.pi * (i + .5) / n; u = Vector((math.cos(a), math.sin(a), 0)); tube(m, [u * (r0 + (r1 - r0) * t ** .5) + Vector((0, 0, z0 + .02 - (z0 - z1) * t * t)) for t in (0, .3, .6, .85, 1)], [.012, .014, .012, .014, .02], 'foam', 5)
            m.lathe([(.075, 0), (.03, .012), (.001, .014)], u * r1 + Vector((0, 0, z1)), 'foam', seg=7)
    m.save('fountain', reach=.6, ao=.8, floor=.35)

def market_tent():
    """A market stall: timber frame, striped canvas roof with a valance, sloping crates of fruit and vegetables."""
    m = Model(); X, Y = 1.2, .72
    for x in (-X, X):
        for y, h in ((-Y, 2.12), (Y, 2.12)): m.board((.07, .07, h), (x, y, h / 2), 'new_board', bevel=.008, cuts=2)
        m.board((.06, 2 * Y, .07), (x, 0, 2.1), 'new_board'); beam(m, (x, -Y, 2.1), (x, 0, 2.62), .06, 'new_board'); beam(m, (x, Y, 2.1), (x, 0, 2.62), .06, 'new_board')
    for y, z in ((-Y, 2.1), (Y, 2.1), (0, 2.62)): m.board((2 * X, .06, .07), (0, y, z), 'new_board')
    for s in (-1, 1): awning(m, -X - .1, X + .1, 0, s * (Y + .2), 2.7, 2.1, ('canvas_blue', 'canvas_white'), 9, side=s, drop=.2, sag=.05)
    m.board((2 * X, .9, .05), (0, .18, .62), 'old_board', cuts=2); m.board((2 * X, .05, .55), (0, -.28, .36), 'canvas_blue', bevel=0, cuts=3)
    kinds = ['apple_red', 'apple_green', 'orange_fruit', 'fruit_potato', 'leaf', 'fruit_tomato', 'fruit_carrot', 'apple_red']
    for j in range(2):
        for i in range(4):
            M = Matrix.Translation((-.9 + i * .6, -.12 + j * .5, .78 + j * .26)) @ Matrix.Rotation(.38, 4, 'X'); k = kinds[j * 4 + i]; r3 = M.to_3x3().to_4x4()
            m.board((.56, .46, .02), M @ Vector((0, 0, -.06)), 'old_board', rot=r3, bevel=0)
            for a in (-1, 1): m.board((.56, .018, .13), M @ Vector((0, a * .23, 0)), 'new_board', rot=r3, bevel=0); m.board((.018, .46, .13), M @ Vector((a * .28, 0, 0)), 'new_board', rot=r3, bevel=0)
            if k == 'leaf':
                for q in range(6): c = M @ Vector((-.17 + (q % 3) * .17, -.1 + (q // 3) * .2, .05)); [m.leaf('dock', c, a * 1.25 + q, .7, .17, .15, bend=.5, up=c - Vector((0, 0, .1)), tone=1.1) for a in range(5)]
            else:
                for q in range(20): m.lathe(ball(R.uniform(.056, .066), 3), M @ Vector((-.21 + (q % 5) * .105, -.16 + (q // 5) * .105, .025 + R.uniform(0, .03))), k, seg=6, tone=R.uniform(.85, 1.1))
    for i in range(4): m.board((.16, .01, .1), (-.9 + i * .6, -.4, .9), 'plate_white', rot=(-.2, 0, 0), bevel=0)
    m.save('market_tent', reach=.5, ao=.75, floor=.35)

def fence_deli():
    """A stone trough with a clipped hedge and flowers."""
    m = Model(); m.board((1.4, .42, .3), (0, 0, .15), 'cut_stone', bevel=.02, tone=.95); m.board((1.44, .5, .07), (0, 0, .33), 'cut_stone', bevel=.015, tone=1.08); m.board((1.3, .32, .34), (0, 0, .52), 'hedge_core', bevel=.1)
    for i in range(44):
        a = R.choice(((0, -1), (0, 1), (1, 0), (1, 0))); x = R.uniform(-.66, .66)
        if a[0]: p, n = (x, R.uniform(-.15, .15), .72), (0, 0, 1)
        else: p, n = (x, a[1] * .2, R.uniform(.42, .68)), (0, a[1], .35)
        m.card('twig3' if i % 3 else 'twig', p, R.uniform(.24, .32), (n[0] + R.uniform(-.35, .35), n[1] + R.uniform(-.3, .3), n[2] + .2), R.random() * 6, (x * .6, 0, .3), tone=.48 + .42 * (p[2] - .4) / .32 + R.uniform(-.07, .1))
    for i in range(5): m.card('pink' if i % 2 else 'yellow', (R.uniform(-.6, .6), R.uniform(-.2, .15), .79), .1, (R.uniform(-.4, .4), -.4, 1), R.random() * 6, (0, 0, -3), 1.1)
    m.save('fence_deli', reach=.3, ao=.7)

def planter_tree():
    """A clipped street tree in an oak tub with steel bands."""
    m = Model(); m.lathe([(.4, 0), (.46, .5), (.47, .56), (.42, .56), (.41, .48), (.001, .48)], (0, 0, 0), 'oak_top', seg=18, tone=.85)
    for z in (.1, .42): m.lathe([(.415 + z * .11, z), (.43 + z * .11, z + .01), (.43 + z * .11, z + .05), (.415 + z * .11, z + .06)], (0, 0, 0), 'black_steel', seg=18)
    m.lathe([(.41, .49), (.001, .5)], (0, 0, 0), 'soil_bed', seg=12)
    limb(m, (0, 0, .45), (.03, .01, 1.75), .06, .045, 8)
    for i in range(5): a = i * 1.257; limb(m, (.02, 0, 1.5), (.45 * math.cos(a), .45 * math.sin(a), 2.15 + .2 * (i % 2)), .035, .012, 5)
    for x, y, z, r, n in ((0, 0, 2.3, .72, 120), (.3, -.2, 2.05, .48, 46), (-.34, .1, 2.1, .5, 46), (.05, .1, 2.72, .46, 46)): b = len(m.v); crown(m, (x, y, z), r, n, 'twig3', .3, .9); m.tone[b:] = [t * .88 for t in m.tone[b:]]
    for i in range(8): a = i * .8; m.card('twig', (.27 * math.cos(a), .27 * math.sin(a), .58), .26, (math.cos(a) * .5, math.sin(a) * .5, 1), R.random() * 6, (0, 0, 0), .7)
    m.save('planter_tree', reach=.6)

# ------------------------------------------------------------------ deli: counter, machines, goods
def wheel(m, at, r, h, mat, cut=None, seg=18, a0=0):
    """A wheel of cheese; cut = angle of the missing wedge."""
    x, y, z = at; b = h * .22
    if not cut: m.lathe([(r * .9, 0), (r, b), (r, h - b), (r * .9, h), (.001, h)], at, mat, seg=seg); return
    n = seg; A = [a0 + cut + (2 * math.pi - cut) * i / n for i in range(n + 1)]
    for p0, p1, mt in (((r * .9, 0), (r, b), mat), ((r, b), (r, h - b), mat), ((r, h - b), (r * .9, h), mat), ((r * .9, h), (.001, h), mat)):
        v = [(x + p[0] * math.cos(a), y + p[0] * math.sin(a), z + p[1]) for p in (p0, p1) for a in A]; f = [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)]
        m.add(v, f, [[(0, 0), (.1, 0), (.1, .1), (0, .1)]] * n, mt, [(math.cos(a) * (p1[1] - p0[1]), math.sin(a) * (p1[1] - p0[1]), p0[0] - p1[0]) for _ in (0, 1) for a in A])
    for a, s in ((A[0], 1), (A[-1], -1)):
        q = [(x, y, z), (x + r * .97 * math.cos(a), y + r * .97 * math.sin(a), z), (x + r * .97 * math.cos(a), y + r * .97 * math.sin(a), z + h * .97), (x, y, z + h * .97)]; m.add(q if s < 0 else q[::-1], [(0, 1, 2, 3)], [[(0, 0), (.1, 0), (.1, .1), (0, .1)]], 'cheese_pale' if mat != 'cheese_yellow' else 'cheese_slice')

def wedge(m, at, r, h, a, da, mat='cheese_yellow', rind='cheese_rind'):
    x, y, z = at; n = 4; A = [a + da * i / n for i in range(n + 1)]; P = [(x + r * math.cos(t), y + r * math.sin(t)) for t in A]
    top = [(x, y, z + h)] + [(px, py, z + h) for px, py in P]; m.add(top, [tuple(range(n + 2))], [[(0, 0)] * (n + 2)], mat)
    for (px, py), s in ((P[0], 1), (P[-1], -1)): q = [(x, y, z), (px, py, z), (px, py, z + h), (x, y, z + h)]; m.add(q if s > 0 else q[::-1], [(0, 1, 2, 3)], [[(0, 0)] * 4], mat)
    for p, q in zip(P, P[1:]): m.add([(*p, z), (*q, z), (*q, z + h), (*p, z + h)], [(0, 1, 2, 3)], [[(0, 0)] * 4], rind)

def ham(m, at, ln, rot=(0, 0, 0), seg=12, net=False):
    """A smoked ham on the bone; hangs along z, the shank on top."""
    M = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4(); r = ln * .36; prof = [(.001, -.5), (.4, -.47), (.78, -.34), (1, -.14), (.97, .04), (.72, .22), (.42, .34), (.3, .4), (.001, .41)]
    b = len(m.v); m.lathe([(a * r, z * ln) for a, z in prof], (0, 0, 0), 'ham_skin', seg=seg, scale=(1, .8, 1), noise=.03)
    m.lathe([(.07 * ln, .38 * ln), (.055 * ln, .47 * ln), (.075 * ln, .5 * ln), (.001, .53 * ln)], (0, 0, 0), 'bone', seg=6)
    if net:
        for z, k in ((-.3, .88), (-.12, 1.03), (.08, .95)): m.lathe([(k * r, z * ln - .006), (k * r + .008, z * ln), (k * r, z * ln + .006)], (0, 0, 0), 'twine', seg=seg, scale=(1, .8, 1))
    for i in range(b, len(m.v)):
        m.v[i] = M @ m.v[i]
        if i in m.n: m.n[i] = M.to_3x3() @ m.n[i]

def steak(m, at, s, a=0, cooked=False, h=.2):
    """A rib steak with a rim of fat and marbling, or grilled with char marks."""
    o = [(-.5, -.12), (-.42, -.34), (-.15, -.42), (.18, -.34), (.42, -.16), (.5, .08), (.36, .3), (.08, .32), (-.1, .24), (-.3, .28), (-.48, .14)]; M = Matrix.Translation(at) @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Scale(s, 4); n = len(o)
    body, rim = ('patty', 'ham_rind') if cooked else ('meat_red', 'meat_fat')
    R0 = [[M @ Vector((x * k, y * k, z)) for x, y in o + o[:1]] for k, z in ((.94, 0), (1, h * .4), (.95, h))]; loft(m, R0, rim, 1)
    c = M @ Vector((0, 0, h * 1.06)); ring = R0[2][:-1]; inner = [c.lerp(p, .88) + Vector((0, 0, h * s * .05)) for p in ring]
    m.add(ring + inner, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], [[(0, 0)] * 4] * n, rim); m.add(inner + [c], [(i, (i + 1) % n, n) for i in range(n)], [[(0, 0)] * 3] * n, body, [(0, 0, 1)] * (n + 1))
    if cooked:
        for i in range(4): m.board((.62 * s, .05 * s, .012 * s), M @ Vector((-.02, -.2 + i * .135, h * 1.1)), 'char', rot=(0, 0, a + .5), bevel=0, tone=1)
    else:
        for i in range(5): m.board((R.uniform(.12, .3) * s, .022 * s, .008 * s), M @ Vector((R.uniform(-.25, .25), R.uniform(-.2, .15), h * 1.1)), 'meat_fat', rot=(0, 0, a + R.uniform(-.8, .8)), bevel=0)

def f_cheese(m, W, D):
    m.board((2 * W - .05, 2 * D - .05, .02), (0, 0, .17), 'straw', bevel=0, tone=1)
    wheel(m, (-.17, .02, .18), .17, .12, 'cheese_yellow', .9, a0=-1.9); wheel(m, (.18, .1, .18), .14, .11, 'cheese_wax'); wheel(m, (-.16, .03, .3), .13, .09, 'cheese_rind', .8, a0=-2.2)
    wedge(m, (.06, -.2, .18), .24, .1, -.1, .75); wedge(m, (.3, .0, .29), .24, .09, 2.4, .7, 'cheese_pale', 'cheese_wax')
def f_ham(m, W, D):
    m.board((2 * W - .05, 2 * D - .05, .02), (0, 0, .17), 'butcher_paper', bevel=0, tone=1)
    for i in range(3): ham(m, (-.21 + i * .21, R.uniform(-.02, .02), .29), .46, (1.57 * (1 if i % 2 else -1), 0, R.uniform(-.1, .1)), net=True, seg=10)
    ham(m, (.02, 0, .44), .42, (1.5, 0, 1.3), net=True, seg=10)
def crate_steak():
    m = Model(); m.board((.74, .54, .03), (0, 0, .02), 'oak_top', bevel=.01); m.board((.66, .47, .006), (0, 0, .039), 'butcher_paper', rot=(0, 0, .04), bevel=0, tone=1.1)
    for i, (x, y, a) in enumerate(((-.19, -.1, .2), (.17, -.11, 2.9), (-.15, .13, 3.3), (.2, .12, -.2))): steak(m, (x, y, .042), .33, a, h=.19)
    for i in range(6): m.leaf('frond', (-.32 + i * .13, .22, .05), R.random() * 6, .5, .13, .07, tone=1.1)
    m.save('crate_steak', reach=.2, ao=.6, floor=.5)

def counter_deli():
    """A glazed deli counter: painted timber, brass rail, marble top, cheeses and hams on show; +y is the customers' side."""
    m = Model(); X, Y = 1.58, .52
    m.board((2 * X, 2 * Y - .06, .12), (0, 0, .06), 'black_steel', bevel=0, tone=1); m.board((2 * X + .04, 2 * Y, .36), (0, 0, .3), 'shop_green', bevel=.015, tone=1)
    for i in range(5): m.board((.56, .03, .26), (-1.26 + i * .63, Y + .012, .3), 'shop_green', bevel=.012, tone=1.25)
    m.board((2 * X, .5, .5), (0, -.27, .73), 'shop_green', bevel=0, tone=1); m.board((2 * X, .03, .5), (0, .0, .73), 'enamel', bevel=0, tone=1)
    m.board((2 * X, .52, .02), (0, .25, .49), 'enamel', bevel=0, tone=1); m.board((2 * X - .04, .2, .015), (0, .13, .76), 'case_glass', bevel=0)
    for x in (-X, 0, X): m.board((.04, .5, .54), (x, .27, .75), 'brass', bevel=.005, tone=1)
    for z in (.5, .99): m.board((2 * X, .03, .035), (0, Y, z), 'brass', bevel=.005, tone=1)
    for i in range(9):
        x = -1.4 + i * .35
        if i % 3 == 0: wheel(m, (x, .3, .5), .14, .12, 'cheese_yellow', .9, a0=.9, seg=12)
        elif i % 3 == 1: ham(m, (x, .3, .6), .34, (1.57, 0, 1.57 + R.uniform(-.2, .2)), seg=9)
        else: wheel(m, (x, .32, .5), .13, .1, 'cheese_wax', seg=12); wedge(m, (x - .07, .22, .6), .2, .08, .2, .7)
    m.add([(X, Y - .005, .5), (-X, Y - .005, .5), (-X, Y - .005, .98), (X, Y - .005, .98)], [(0, 1, 2, 3)], [[(0, 0), (1, 0), (1, 1), (0, 1)]], 'case_glass')
    m.board((2 * X + .14, 2 * Y + .12, .07), (0, 0, 1.055), 'marble_top', bevel=.02, tone=1.05, cuts=3)
    for x in (-1.54, 1.54):
        m.lathe([(.05, 1.09), (.035, 1.14), (.032, 2.3), (.05, 2.32), (.001, 2.38)], (x, .6, 0), 'black_steel', seg=8); m.lathe([(.06, 0), (.04, .06), (.035, 1.1)], (x, .6, 0), 'black_steel', seg=8); beam(m, (x, .6, 2.28), (x, 1.76, 1.96), .04, 'black_steel')
    awning(m, -1.66, 1.66, .5, 1.8, 2.36, 1.96, ('canvas_green', 'canvas_white'), 9, side=1, drop=.2, sag=.06)
    m.save('counter_deli', reach=.5, ao=.7, floor=.38)

def fridge():
    """An upright glazed dairy cabinet, lit inside, full of cheese."""
    m = Model(); W, D = .72, .42; P = 'shop_green'
    m.board((2 * W, 2 * D, .3), (0, 0, .16), P, bevel=.02, tone=1); m.board((2 * W - .2, .02, .12), (0, -D - .005, .15), 'black_steel', bevel=0)
    for x in (-W + .035, W - .035): m.board((.07, 2 * D, 1.75), (x, 0, 1.17), P, bevel=.012, tone=1)
    m.board((2 * W, .05, 1.75), (0, D - .03, 1.17), 'shop_inside', bevel=0, tone=1); m.board((2 * W + .06, 2 * D + .06, .1), (0, 0, 2.08), P, bevel=.02, tone=1.1)
    m.board((2 * W - .1, .1, .3), (0, -D + .05, 2.27), P, bevel=.03, tone=1); decal(m, 'decal_town', (0, .5, 1, .75), (0, -D - .003, 2.27), 1.3, .1625)
    m.board((2 * W - .16, .06, .03), (0, -D + .1, 2.0), 'glow_warm', bevel=0)
    for k in range(4):
        z = .33 + k * .43; dp = .74 - k * .1; m.board((2 * W - .14, dp, .025), (0, D - .05 - dp / 2, z), 'steel_sheet', bevel=0, tone=1.1)
        for i in range(4):
            x = -.5 + i * .333; y = D - .05 - dp + .19; q = (i + k) % 4
            if q == 0: wheel(m, (x, y, z + .013), .145, .15, 'cheese_yellow', .9, a0=-2.0, seg=14)
            elif q == 1: wheel(m, (x, y, z + .013), .14, .1, 'cheese_wax', seg=14); wheel(m, (x, y, z + .113), .13, .1, 'cheese_wax', seg=14)
            elif q == 2: wheel(m, (x, y, z + .013), .145, .17, 'cheese_rind', .8, a0=-2.1, seg=14)
            else: [wedge(m, (x - .12, y + .06 - j * .1, z + .013 + j * .002), .26, .12, -.4, .6, *(('cheese_pale', 'cheese_wax'), ('cheese_yellow', 'cheese_rind'))[j]) for j in range(2)]
    for x in (-W + .1, 0, W - .1): m.board((.05, .03, 1.68), (x, -D + .02, 1.15), 'brass', bevel=.005, tone=1)
    for x in (-.06, .06): m.board((.025, .04, .4), (x, -D - .02, 1.15), 'chrome', bevel=.005)
    m.save('fridge', reach=.35, ao=.7, floor=.4)

def smoker():
    """An offset smoker of black steel, the lid open on rows of hams over the grate."""
    m = Model(); r = .4; z = .98; L = .62
    def half(x0, x1, a0, a1, rr, mat, tone=1):
        A = [a0 + (a1 - a0) * i / 10 for i in range(11)]
        for fl, k in ((False, 1), (True, .965)): loft(m, [[(x, rr * k * math.cos(a), z + rr * k * math.sin(a)) for a in A] for x in (x0, x1)], mat, tone if not fl else .7, flip=fl)
    half(-L, L, math.pi, 2 * math.pi, r, 'black_steel')
    for s in (-1, 1): m.lathe([(r, -.01), (r, .01), (.001, .012)], (s * L, 0, z), 'black_steel', seg=22, rot=(0, s * 1.571, 0))
    half(-L, L, .35, 1.75, r + .02, 'black_steel', 1.3)   # the lid, pushed to the back
    m.board((2 * L - .04, 2 * r - .06, .015), (0, 0, z), 'black_steel', bevel=0, tone=2)
    for i in range(11): m.board((.012, 2 * r - .06, .02), (-.55 + i * .11, 0, z + .012), 'steel_sheet', bevel=0)
    for i in range(4): ham(m, (-.42 + i * .28, -.06, z + .1), .42, (1.35, 0, R.uniform(-.1, .1)), net=True, seg=10)
    m.board((.5, .56, .44), (L + .22, 0, .66), 'black_steel', bevel=.03, tone=1); m.board((.03, .36, .26), (L + .48, 0, .64), 'glow_ember', bevel=0)
    for k in range(3): m.board((.035, .38, .03), (L + .49, 0, .56 + k * .09), 'black_steel', bevel=0, tone=2)
    tube(m, [(-L - .02, .1, z), (-L - .16, .1, z + .08), (-L - .18, .1, z + .3), (-L - .18, .1, z + 1.05)], .075, 'black_steel', 12); m.lathe([(.09, 0), (.13, .05), (.001, .1)], (-L - .18, .1, z + 1.08), 'black_steel', seg=12)
    for x in (-.5, .5):
        for y in (-.3, .3): beam(m, (x, y * .8, z - .28), (x, y, 0), .05, 'black_steel', 1)
    m.board((1.24, .3, .035), (0, -.52, z - .06), 'oak_top', bevel=.008); m.board((1.1, .5, .03), (0, 0, .28), 'black_steel', bevel=0, tone=1)
    for i in range(7): tube(m, [(-.45 + (i % 4) * .27 + .08 * (i // 4), -.22, .34 + .1 * (i // 4)), (-.43 + (i % 4) * .27 + .08 * (i // 4), .22, .34 + .1 * (i // 4))], .055, 'log_wood', 8); 
    m.lathe([(.05, -.01), (.05, .01), (.001, .012)], (.3, -.335, z + .3), 'plate_white', seg=12, rot=Q)
    m.save('smoker', reach=.5, ao=.65, floor=.4)

def butcher_block():
    """A butcher's block of end-grain oak with steaks, a cleaver and hams on a steel rail."""
    m = Model(); X, Y = .66, .42
    for x in (-X + .08, X - .08):
        for y in (-Y + .08, Y - .08): m.board((.13, .13, .6), (x, y, .3), 'oak_top', bevel=.012, tone=.8)
    m.board((2 * X - .1, 2 * Y - .1, .04), (0, 0, .2), 'oak_top', cuts=2, tone=.75)
    for i in range(8):
        for j in range(5): m.board((2 * X / 8, 2 * Y / 5, .3), (-X + (i + .5) * 2 * X / 8, -Y + (j + .5) * 2 * Y / 5, .72 + R.uniform(-.003, .003)), 'oak_top', bevel=.004, tone=R.uniform(.82, 1.15))
    steak(m, (-.34, -.1, .875), .44, .3, h=.16); steak(m, (-.02, -.18, .875), .34, 2.6, h=.16); m.board((.5, .36, .005), (.36, .1, .874), 'butcher_paper', rot=(0, 0, .15), bevel=0)
    for i in range(4): m.lathe([(.05, 0), (.055, .03), (.045, .055), (.001, .058)], (.22 + i * .09, .13 - i * .015, .877), 'meat_red', seg=10)
    m.board((.2, .012, .12), (.33, -.25, .935), 'steel_sheet', rot=(0, 0, .35), bevel=0, tone=1.2); m.board((.16, .03, .035), (.5, -.19, .965), 'dark', rot=(0, 0, .35), bevel=.008, tone=2)
    for x in (-X + .02, X - .02): tube(m, [(x, Y + .02, .5), (x, Y + .02, 1.9), (x, Y - .05, 1.96), (x, .05, 1.96)], .022, 'chrome', 8)
    for y in (.06, .3): tube(m, [(-X, y, 1.96), (X, y, 1.96)], .018, 'chrome', 8)
    for i in range(5):
        x = -.5 + i * .25; tube(m, [(x, .06, 1.97), (x + .02, .04, 1.9), (x, .06, 1.84)], .007, 'chrome', 5)
        if i % 2: [m.lathe(ball(.045, 5, 1.5), (x, .06, 1.77 - k * .125), 'ham_rind', seg=8) for k in range(4)]
        else: ham(m, (x, .06, 1.6), .42, (0, 0, R.random() * 3), net=True, seg=10)
    m.save('butcher_block', reach=.4, ao=.7, floor=.42)

def griddle():
    """A professional steel grill: hot plate with burgers, knobs, splash back and a hood with a warm lamp."""
    m = Model(); X, Y = .74, .42
    for x in (-X + .06, X - .06):
        for y in (-Y + .06, Y - .06): m.lathe([(.035, 0), (.03, .03), (.03, .2)], (x, y, 0), 'chrome', seg=8)
    m.board((2 * X, 2 * Y, .62), (0, 0, .5), 'steel_sheet', bevel=.015, tone=1)
    for e in (-1, 1): m.board((.66, .02, .4), (e * .35, -Y - .008, .42), 'steel_sheet', bevel=.01, tone=1.2); m.board((.4, .03, .03), (e * .35, -Y - .04, .56), 'chrome', bevel=.008)
    m.board((2 * X, .03, .14), (0, -Y - .01, .74), 'black_steel', bevel=.005, tone=1)
    for i in range(6): m.lathe([(.04, 0), (.035, .035), (.001, .04)], (-.58 + i * .232, -Y - .025, .74), 'retro_red' if i in (0, 5) else 'chrome', seg=10, rot=Q)
    m.board((2 * X + .02, 2 * Y + .02, .05), (0, 0, .835), 'steel_sheet', bevel=.01, tone=1.15); m.board((2 * X - .12, 2 * Y - .16, .02), (0, -.02, .865), 'black_steel', bevel=0, tone=1.3)
    for x in (-X + .02, X - .02): m.board((.02, 2 * Y - .05, .12), (x, 0, .9), 'steel_sheet', bevel=0)
    for i in range(8): x, y = -.5 + (i % 4) * .25, -.17 + (i // 4) * .27; m.lathe([(.088, 0), (.096, .015), (.09, .035), (.001, .04)], (x, y, .876), 'patty', seg=12, noise=.03); i % 3 == 0 and m.board((.15, .15, .008), (x, y, .92), 'cheese_slice', rot=(0, 0, R.random()), bevel=0)
    for i in range(3): m.lathe([(.085, 0), (.09, .02), (.085, .03), (.001, .03)], (.52, -.2 + i * .2, .876), 'bun_cut', seg=12)
    m.board((2 * X, .03, 1.05), (0, Y - .015, 1.36), 'steel_sheet', bevel=0, tone=1)
    for x in (-X + .03, X - .03): m.board((.04, .04, 1.05), (x, Y - .04, 1.36), 'chrome', bevel=0)
    w = [(-X - .04, Y), (X + .04, Y)]; lo, hi = 1.78, 2.14   # hood
    F0 = [(-X - .04, -Y + .1, lo), (X + .04, -Y + .1, lo), (X + .04, Y, lo), (-X - .04, Y, lo)]; F1 = [(-X + .3, .12, hi), (X - .3, .12, hi), (X - .3, Y, hi), (-X + .3, Y, hi)]
    for i in range(4): j = (i + 1) % 4; m.add([F0[i], F0[j], F1[j], F1[i]], [(0, 1, 2, 3)], [[(0, 0), (1, 0), (.8, .5), (.2, .5)]], 'steel_sheet', tone=1.1)
    m.add(F1, [(0, 1, 2, 3)], [[(0, 0)] * 4], 'steel_sheet'); m.add(F0, [(3, 2, 1, 0)], [[(0, 0)] * 4], 'black_steel'); m.board((2 * X + .1, .03, .09), (0, -Y + .1, lo), 'chrome', bevel=.008); m.board((.9, .1, .02), (0, .1, lo - .01), 'glow_warm', bevel=0)
    m.board((.36, .24, .2), (0, .28, hi + .08), 'steel_sheet', bevel=.01)
    m.save('griddle', reach=.4, ao=.6, floor=.45)

def bill():
    """A bundle of banknotes with a paper band."""
    m = Model()
    for i in range(3): m.board((.61, .31, .017), (R.uniform(-.006, .006), R.uniform(-.006, .006), .0095 + i * .0185), 'note_paper', rot=(0, 0, R.uniform(-.025, .025)), bevel=0, tone=(.75, .9, 1)[i])
    v = [(-.305, -.155, .057), (.305, -.155, .057), (.305, .155, .057), (-.305, .155, .057)]; m.add(v, [(0, 1, 2, 3)], [[(0, 0), (1, 0), (1, 1), (0, 1)]], 'decal_bill'); m.board((.085, .318, .062), (0, 0, .0305), 'plate_white', bevel=0, tone=1)
    m.save('bill', reach=.1, ao=.3, floor=.7)

# ------------------------------------------------------------------ diner: food
def plate(m, r=.31, mat='plate_white'):
    m.lathe([(r * .55, 0), (r * .6, .012), (r * .95, .035), (r, .042), (r * .98, .047), (r * .7, .027), (r * .62, .018), (.001, .018)], (0, 0, 0), mat, seg=28)
def burger(m, x, y, z, s=1.0, seg=18):
    L = lambda p, mat, **k: m.lathe([(a * s, b * s) for a, b in p], (x, y, z), mat, seg=seg, **k)
    L([(.12, 0), (.143, .012), (.146, .035), (.138, .045), (.001, .045)], 'bun')
    for i in range(9): a = i * .698; m.leaf('dock', (x + .08 * s * math.cos(a), y + .08 * s * math.sin(a), z + .05 * s), a, .1, .1 * s, .11 * s, bend=.7, tone=1.25)
    L([(.14, .05), (.152, .065), (.148, .09), (.001, .092)], 'patty', noise=.03); m.board((.25 * s, .25 * s, .009), (x, y, z + .098 * s), 'cheese_slice', rot=(0, 0, .5), bevel=0, tone=1.05)
    for i in range(3): a = i * 2.1 + .4; m.lathe([(.06 * s, 0), (.06 * s, .012 * s), (.001, .013 * s)], (x + .075 * s * math.cos(a), y + .075 * s * math.sin(a), z + .103 * s), 'fruit_tomato', seg=10)
    L([(.135, .118), (.152, .13), (.15, .155), (.128, .195), (.085, .222), (.035, .234), (.001, .236)], 'bun')
    for i in range(22):
        a = i * 2.4; r = .115 * math.sqrt((i + .5) / 22); h = .236 - 3.2 * r * r; m.board((.016 * s, .009 * s, .006 * s), (x + r * s * math.cos(a), y + r * s * math.sin(a), z + h * s), 'sesame', rot=(-r * 5 * math.sin(a), r * 5 * math.cos(a), a), bevel=0, tone=1)
def fries(m, x, y, z, n=14, r=.07):
    for i in range(n): a = R.random() * 6.28; q = r * math.sqrt(R.random()); m.board((.019, .019, R.uniform(.11, .16)), (x + q * math.cos(a), y + q * math.sin(a), z + R.uniform(.015, .06)), 'fries', rot=(R.uniform(.9, 1.6), 0, R.random() * 6.28), bevel=0, tone=R.uniform(.85, 1.15))

def plate_burger():
    m = Model(); plate(m); burger(m, -.07, .04, .018, 1.05); fries(m, .17, -.08, .03, 20, .085); m.lathe([(.05, 0), (.055, .03), (.048, .03), (.001, .026)], (-.02, -.2, .025), 'ketchup', seg=12); m.save('plate_burger', reach=.15, ao=.6, floor=.5)
def bowl_stew():
    m = Model(); m.lathe([(.13, 0), (.14, .015), (.22, .05), (.285, .13), (.3, .19), (.29, .2), (.275, .19), (.262, .155), (.001, .155)], (0, 0, 0), 'bowl_blue', seg=28); m.lathe([(.268, .158), (.2, .166), (.001, .168)], (0, 0, 0), 'stew_gravy', seg=20)
    for i in range(20):
        a = i * 2.4; r = .22 * math.sqrt((i + .5) / 20); p = (r * math.cos(a), r * math.sin(a), .168); k = i % 4
        if k == 0: m.board((.075, .06, .05), p, 'patty', rot=(R.random(), R.random(), R.random() * 3), bevel=.012, tone=1.6)
        elif k == 1: m.lathe([(.032, 0), (.034, .012), (.028, .022), (.001, .024)], p, 'fruit_carrot', seg=9, rot=(R.uniform(-.4, .4), .2, 0))
        elif k == 2: m.board((.065, .06, .05), p, 'fruit_potato', rot=(R.random(), R.random(), R.random() * 3), bevel=.014, tone=1.4)
        else: [m.lathe(ball(.016, 4), (p[0] + e * .025, p[1] + (e % 2) * .02, .175), 'pea', seg=6) for e in (-1, 0, 1)]
    for i in range(4): m.leaf('frond', (.02 * i, .02, .185), i * 1.6, .35, .11, .06, tone=1.3)
    m.board((.035, .2, .012), (.25, -.1, .23), 'chrome', rot=(.5, 0, -1.1), bevel=.004); m.save('bowl_stew', reach=.15, ao=.5, floor=.55)
def plate_dinner():
    m = Model(); plate(m, .33); steak(m, (-.06, -.05, .022), .36, .3, True, h=.15)
    m.lathe([(.085, 0), (.09, .025), (.07, .055), (.03, .07), (.001, .07)], (.17, .1, .022), 'mash', seg=14, noise=.06); m.lathe([(.03, 0), (.001, .006)], (.17, .1, .088), 'stew_gravy', seg=8)
    for i in range(24): a = i * 2.4; r = .075 * math.sqrt(i / 24); m.lathe(ball(.017, 4), (-.08 + r * math.cos(a) * 1.3, .2 + r * math.sin(a) * .8, .038 + .012 * (i < 8)), 'pea', seg=6)
    m.board((.05, .05, .018), (-.05, -.04, .09), 'cheese_slice', rot=(0, 0, .4), bevel=.005, tone=1.1); m.leaf('frond', (.02, .0, .08), 1, .4, .13, .07, tone=1.3); m.save('plate_dinner', reach=.15, ao=.5, floor=.55)

# ------------------------------------------------------------------ diner: furniture and machines
def stool(m, x, y):
    m.lathe([(.17, 0), (.17, .02), (.05, .05), (.035, .08), (.035, .6), (.09, .64)], (x, y, 0), 'chrome', seg=14); m.lathe([(.19, .64), (.2, .65), (.2, .7), (.185, .7)], (x, y, 0), 'chrome', seg=18); m.lathe([(.19, .69), (.2, .72), (.18, .765), (.12, .78), (.001, .785)], (x, y, 0), 'retro_red', seg=18)
    m.lathe([(.13, 0), (.14, .012), (.13, .024)], (x, y, .24), 'chrome', seg=14)

def counter_diner():
    """A fifties lunch counter: ribbed chrome, red band, cream top, stools and a lit menu board; +y is the customers' side."""
    m = Model(); X, Y = 1.56, .48; r = .2
    sweep(m, X - .03, Y - .03, r, [(0, 0), (0, .12)], 'black_steel')
    rib = []; z = .12
    while z < .62: rib += [(0, z), (.018, z + .02), (.018, z + .04), (0, z + .06)]; z += .0625
    sweep(m, X, Y, r, rib, 'chrome', tone=1); sweep(m, X, Y, r, [(0, .62), (.005, .63), (.005, .92), (0, .93)], 'retro_red'); sweep(m, X, Y, r, [(.005, .7), (.014, .71), (.014, .73), (.005, .74)], 'chrome'); sweep(m, X, Y, r, [(.005, .81), (.014, .82), (.014, .84), (.005, .85)], 'chrome')
    sweep(m, X + .06, Y + .06, r + .06, [(-.06, .97), (.0, .97), (.012, .985), (0, 1.0), (.012, 1.015), (0, 1.03), (.012, 1.045), (0, 1.06), (.008, 1.075), (-.012, 1.09)], 'chrome'); cap(m, X + .048, Y + .048, r + .05, 1.09, 'retro_cream', tone=1)
    for i in range(4): stool(m, -1.2 + i * .8, Y + .42)
    for x in (-1.45, 1.45): tube(m, [(x, .5, 1.08), (x, .5, 2.45)], .03, 'chrome', 10)
    m.board((3.1, .1, .5), (0, .5, 2.28), 'retro_red', bevel=.03, tone=1); decal(m, 'decal_diner', (0, 0, 1, .2), (0, .555, 2.28), 2.5, .4, (0, 1, 0))
    for z in (2.02, 2.54): tube(m, [(-1.55, .56, z), (1.55, .56, z)], .016, 'neon_teal', 6)
    m.save('counter_diner', reach=.45, ao=.65, floor=.42)

def fence_diner():
    m = Model()
    for x in (-.7,): m.lathe([(.07, 0), (.07, .02), (.035, .05), (.032, .9), (.05, .92), (.055, .95), (.04, .985), (.001, 1.0)], (x, 0, 0), 'chrome', seg=12)
    for z, mat, r in ((.8, 'retro_red', .035), (.55, 'retro_cream', .028), (.3, 'retro_cream', .028)): tube(m, [(-.71, 0, z), (.71, 0, z)], r, mat, 8)
    m.save('fence_diner', reach=.3, ao=.5, floor=.5)

def stove_pot():
    """A cream enamel range with an oven window and a big copper stock pot of stew."""
    m = Model(); X, Y = .6, .38
    m.board((2 * X - .06, 2 * Y - .06, .1), (0, 0, .05), 'black_steel', bevel=0); m.board((2 * X, 2 * Y, .74), (0, 0, .47), 'retro_cream', bevel=.03, tone=1); m.board((2 * X + .03, 2 * Y + .03, .05), (0, 0, .86), 'chrome', bevel=.012)
    m.board((.72, .03, .4), (-.18, -Y - .01, .38), 'retro_cream', bevel=.015, tone=1.1); m.board((.48, .02, .2), (-.18, -Y - .026, .4), 'window', bevel=0); tube(m, [(-.48, -Y - .06, .63), (.12, -Y - .06, .63)], .014, 'chrome', 7)
    m.board((.3, .03, .4), (.4, -Y - .01, .38), 'retro_cream', bevel=.015, tone=1.1); tube(m, [(.3, -Y - .05, .63), (.5, -Y - .05, .63)], .012, 'chrome', 7); m.board((2 * X, .02, .1), (0, -Y - .006, .74), 'black_steel', bevel=0, tone=1.2)
    for i in range(5): m.lathe([(.035, 0), (.03, .035), (.001, .04)], (-.46 + i * .23, -Y - .015, .74), 'chrome', seg=10, rot=Q)
    for x in (-.3, .32):
        m.lathe([(.2, 0), (.2, .012), (.001, .013)], (x, 0, .885), 'black_steel', seg=16)
        for k in range(4): m.board((.4, .016, .02), (x, 0, .905), 'black_steel', rot=(0, 0, k * .785), bevel=0, tone=2)
    m.lathe([(.245, 0), (.26, .02), (.262, .36), (.275, .375), (.268, .385), (.25, .37), (.248, .3), (.001, .3)], (-.3, 0, .915), 'copper_pot', seg=24); m.lathe([(.248, .31), (.15, .318), (.001, .32)], (-.3, 0, .915), 'stew_gravy', seg=20)
    for i in range(10): a = i * 2.4; r = .2 * math.sqrt(i / 10); m.board((.06, .05, .04), (-.3 + r * math.cos(a), r * math.sin(a), 1.236), ('fruit_carrot', 'fruit_potato', 'patty')[i % 3], rot=(R.random(), R.random(), R.random()), bevel=.01, tone=1.3)
    for e in (-1, 1): tube(m, [(-.3 + e * .255, -.06, 1.17), (-.3 + e * .32, -.05, 1.18), (-.3 + e * .32, .05, 1.18), (-.3 + e * .255, .06, 1.17)], .012, 'brass', 6)
    tube(m, [(-.26, .05, 1.2), (-.14, .14, 1.55)], .012, 'chrome', 6)
    m.lathe([(.14, 0), (.15, .02), (.15, .16), (.155, .17), (.14, .17), (.135, .1), (.001, .1)], (.32, 0, .915), 'retro_red', seg=18); tube(m, [(.32, -.15, 1.05), (.34, -.42, 1.08)], .014, 'black_steel', 7)
    m.board((2 * X, .05, .5), (0, Y - .03, 1.12), 'retro_cream', bevel=.015, tone=1); m.board((2 * X, .22, .035), (0, Y - .1, 1.38), 'chrome', bevel=.01)
    for i, c in enumerate(('retro_red', 'mustard', 'retro_teal', 'plate_white')): m.lathe([(.05, 0), (.05, .12), (.035, .14), (.001, .145)], (-.4 + i * .26, Y - .1, 1.397), c, seg=10)
    m.save('stove_pot', reach=.35, ao=.6, floor=.45)

def oven():
    """A domed wood-fired brick oven with a stone mouth and glowing embers."""
    m = Model(); X, Y = .66, .5
    panel(m, (-X, -Y, 0), (1, 0, 0), (0, 0, 1), 2 * X, .84, 'oven_wall', [(.34, .98, .1, .6)], .4)
    for s in (-1, 1): panel(m, (s * X, -s * Y, 0), (0, s, 0), (0, 0, 1), 2 * Y, .84, 'oven_wall', step=.5)
    panel(m, (X, Y, 0), (-1, 0, 0), (0, 0, 1), 2 * X, .84, 'oven_wall', step=.8); m.board((.66, .03, .52), (0, -Y + .3, .35), 'dark', bevel=0)
    for i in range(7): tube(m, [(-.22 + (i % 4) * .145 + .07 * (i // 4), -Y + .03, .17 + .12 * (i // 4)), (-.22 + (i % 4) * .145 + .07 * (i // 4), -Y + .3, .17 + .12 * (i // 4))], .06, 'log_wood', 7)
    m.board((2 * X + .16, 2 * Y + .2, .09), (0, -.03, .88), 'cut_stone', bevel=.02, tone=1.05)
    prof = [(.64 * math.cos(a), .72 * math.sin(a)) for a in [i * math.pi / 2 / 8 for i in range(9)]]; prof[-1] = (.001, .72); m.lathe(prof, (0, .06, .92), 'plaster_cream', seg=26, tone=1, scale=(1, .86, 1))
    A = [i * math.pi / 8 for i in range(9)]   # the arch
    for a, b in zip(A, A[1:]): c = (a + b) / 2; m.board((.13, .22, .15), (.33 * math.cos(c), -.45, 1.02 + .33 * math.sin(c)), 'oven_wall', rot=(0, -c, 0), bevel=.01, tone=R.uniform(.85, 1.15))
    for e in (-1, 1): m.board((.15, .22, .12), (e * .33, -.45, .97), 'oven_wall', bevel=.01)
    v = [(0, -.5, .94)] + [(.28 * math.cos(a), -.5, 1.0 + .28 * math.sin(a)) for a in A]; m.add(v + [(.28, -.5, .93), (-.28, -.5, .93)], [(0, i, i + 1) for i in range(1, 9)] + [(0, 10, 1), (0, 9, 11), (0, 11, 10)], [[(0, 0)] * 3] * 11, 'dark')
    m.board((.44, .03, .1), (0, -.515, .98), 'glow_ember', bevel=0); m.board((.3, .025, .08), (.03, -.52, 1.06), 'glow_warm', bevel=0)
    for i in range(3): m.lathe([(.06, 0), (.055, .03), (.001, .035)], (-.42 + i * .42, -.52, .925), 'bun', seg=10)
    m.lathe([(.11, 1.55), (.1, 2.25), (.13, 2.26), (.13, 2.3), (.001, 2.4)], (.18, .2, 0), 'black_steel', seg=14, tone=1.3)
    m.save('oven', reach=.4, ao=.65, floor=.4)

def parasol_table():
    """A round table under a striped parasol, four chairs, a meal half eaten."""
    m = Model(); m.lathe([(.28, 0), (.28, .05), (.05, .08), (.035, .1), (.035, .7)], (0, 0, 0), 'black_steel', seg=14); m.lathe([(.52, .72), (.55, .73), (.55, .76), (.52, .775), (.001, .776)], (0, 0, 0), 'retro_cream', seg=26); m.lathe([(.553, .725), (.562, .745), (.553, .765)], (0, 0, 0), 'chrome', seg=26)
    tube(m, [(0, 0, .7), (0, 0, 2.62)], .024, 'new_board', 8); m.lathe(ball(.045, 5), (0, 0, 2.68), 'retro_red', seg=8)
    n = 8; rr = 1.28; zt, ze = 2.6, 2.06; P = lambda a, t: (rr * t * math.cos(a), rr * t * math.sin(a), zt - (zt - ze) * t ** 1.35)
    for i in range(n):
        a0, a1 = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n; am = (a0 + a1) / 2; mat = 'canvas_red' if i % 2 else 'canvas_white'; rows = []
        for t in (.001, .35, .7, 1): q = P(am, t); rows.append([P(a0, t), (q[0] * (1 - .035 * t), q[1] * (1 - .035 * t), q[2] - .02 * t), P(a1, t)])
        for fl in (False, True):
            loft(m, rows, mat, 1 if not fl else .6, flip=not fl, vs=0); e = rows[-1]; loft(m, [e, [(x, y, z - (.13 if k != 1 else .17)) for k, (x, y, z) in enumerate(e)]], mat, .95, flip=not fl)
        beam(m, (0, 0, 2.3), (*P(a0, .6)[:2], P(a0, .6)[2] - .02), .014, 'new_board')
    for i in range(4):
        a = i * math.pi / 2 + .4; M = Matrix.Rotation(a, 4, 'Z') @ Matrix.Translation((0, -.86, 0)); r3 = M.to_3x3().to_4x4(); c = 'retro_teal'
        m.board((.4, .4, .05), M @ Vector((0, 0, .45)), c, rot=r3, bevel=.02, tone=1); m.board((.38, .04, .24), M @ Vector((0, -.2, .78)), c, rot=r3 @ Matrix.Rotation(.12, 4, 'X'), bevel=.018, tone=1)
        for e in (-1, 1): tube(m, [M @ Vector((e * .17, .17, 0)), M @ Vector((e * .18, .17, .43)), M @ Vector((e * .18, -.17, .43)), M @ Vector((e * .17, -.21, 0))], .012, 'chrome', 5); tube(m, [M @ Vector((e * .17, -.18, .44)), M @ Vector((e * .17, -.21, .88))], .011, 'chrome', 5)
    for a in (.4, 3.5): x, y = .3 * math.sin(a), -.3 * math.cos(a); m.lathe([(.08, 0), (.13, .012), (.135, .018), (.001, .012)], (x, y, .777), 'plate_white', seg=14); burger(m, x, y, .79, .5, 8)
    for x, c in ((.12, 'ketchup'), (.19, 'mustard')): m.lathe([(.028, 0), (.028, .11), (.01, .14), (.001, .17)], (x, .12, .777), c, seg=8)
    m.save('parasol_table', reach=.45, ao=.65, floor=.42)

def gas_pump():
    """Two restored fifties petrol pumps with glass globes on a concrete island."""
    m = Model(); m.board((1.7, .9, .16), (0, 0, .08), 'concrete_slab', bevel=.03, tone=1.05)
    for x in (-.4, .4):
        m.board((.5, .4, .1), (x, 0, .2), 'black_steel', bevel=.01); m.board((.48, .36, 1.15), (x, 0, .8), 'retro_red', bevel=.05, tone=1); m.board((.44, .33, .2), (x, 0, 1.45), 'retro_red', bevel=.07, tone=1.1)
        for s in (-1, 1):
            m.board((.38, .02, .3), (x, s * .185, 1.15), 'chrome', bevel=.01); m.board((.33, .02, .24), (x, s * .192, 1.15), 'plate_white', bevel=0); decal(m, 'decal_diner', (0, .78, .28, 1), (x, s * .205, 1.15), .3, .2, (0, s, 0))
            for z in (.45, .55, .65): m.board((.4, .02, .03), (x, s * .183, z), 'chrome', bevel=.005)
        m.lathe([(.08, 1.54), (.08, 1.58), (.11, 1.6)], (x, 0, 0), 'chrome', seg=12); m.lathe(ball(.16, 8), (x, 0, 1.75), 'glow_bulb', seg=14, scale=(1, .55, 1)); m.lathe([(.158, -.05), (.17, 0), (.158, .05)], (x, 0, 1.75), 'retro_red', seg=18, rot=Q)
        e = 1 if x > 0 else -1; tube(m, [(x + e * .25, 0, 1.2), (x + e * .36, .02, 1.0), (x + e * .37, .03, .6), (x + e * .31, .02, .42), (x + e * .29, 0, .7), (x + e * .27, 0, .92)], .016, 'tyre', 7); m.board((.04, .05, .2), (x + e * .27, 0, .98), 'chrome', rot=(0, e * .3, 0), bevel=.01)
    m.save('gas_pump', reach=.4, ao=.65, floor=.42)

def cactus():
    """A saguaro with deep ribs, three arms and white blossom on top."""
    m = Model()
    def arm(pts, rad, lb=13):
        P = [Vector(p) for p in pts]; tube(m, P, rad, 'cactus_skin', lb * 3, lb, .2, vs=1)
        for i in range(len(P) - 1):   # bright spines along the ribs, as thin crosses
            for k in range(0, lb):
                for t in (.25, .75):
                    c = P[i].lerp(P[i + 1], t); d = (P[i + 1] - P[i]).normalized(); x = d.orthogonal().normalized(); y = d.cross(x); r = (rad[i] + (rad[i + 1] - rad[i]) * t); th = (k + .5) * 2 * math.pi / lb; u = x * math.cos(th) + y * math.sin(th)
                    if r > .05: b = c + u * r * .99; w = d.cross(u) * .03; m.add([b - w, b + w, b + u * .03 + d * .03, b + u * .03 - d * .03], [(0, 1, 2), (1, 0, 3)], [[(0, 0)] * 3] * 2, 'cactus_spine', [u] * 4)
    arm([(0, 0, -.05), (0, 0, .4), (.01, 0, .9), (0, .01, 1.5), (0, 0, 2.05), (0, 0, 2.25), (0, 0, 2.34), (0, 0, 2.37)], [.17, .19, .2, .2, .18, .13, .07, .005])
    for e, z, h, r in ((-1, .85, 1.72, .115), (1, 1.1, 1.95, .11)): arm([(e * .12, 0, z), (e * .34, 0, z + .03), (e * .46, 0, z + .16), (e * .48, 0, z + .4), (e * .47, 0, h - .1), (e * .47, 0, h - .02), (e * .47, 0, h + .02)], [r * .8, r * .95, r, r, r * .85, r * .5, .005], 10)
    for p in ((0, 0, 2.37), (.09, .02, 2.33), (-.08, .05, 2.33), (-.47, 0, 1.74), (.47, 0, 1.97)): m.lathe([(.015, 0), (.03, .05), (.065, .07), (.03, .062), (.001, .06)], p, 'cactus_bloom', seg=8)
    m.save('cactus', reach=.4, ao=.5, floor=.5)

def tree_palm():
    """A desert fan of feather palms: ringed leaning trunk, a skirt of dry leaves and long arching fronds."""
    m = Model(); N = 11; P = []
    for i in range(N + 1): t = i / N; P.append((.55 * t * t, .05 * math.sin(t * 3), 3.7 * t - .05))
    pts, rad = [], []
    for i in range(N):
        a, b = Vector(P[i]), Vector(P[i + 1]); r = .19 - .07 * i / N + (.07 if i == 0 else 0); pts += [a, a.lerp(b, .82)]; rad += [r * .88, r * 1.08]
    pts.append(Vector(P[-1])); rad.append(.11); tube(m, pts, rad, 'palm_trunk', 10, tone=1); c = Vector(P[-1])
    for i in range(14): a = i * 2.4; m.leaf('palm', c + Vector((.06 * math.cos(a), .06 * math.sin(a), -.1)), a, -.9, R.uniform(.9, 1.2), .5, bend=.5, seg=3, tone=.55)
    for i in range(26):
        t = i / 26; a = i * 2.4; p = 1.25 - 1.35 * t; ln = R.uniform(1.75, 2.15) * (1 - .12 * (1 - t))
        for s in (-1, 1): m.leaf('palm', c + Vector((.05 * math.cos(a), .05 * math.sin(a), .06)), a, p, ln, .74, bend=1.0 + .3 * t, seg=5, up=c - Vector((0, 0, .9)), tone=R.uniform(.8, 1.05), roll=s * .45)
    for i in range(7): a = i * .9; m.lathe(ball(.07, 5), c + Vector((.14 * math.cos(a), .14 * math.sin(a), -.1 - .05 * (i % 2))), 'palm_trunk', seg=7, tone=.7)
    m.save('tree_palm', reach=.5, ao=.5, floor=.5)

def dry_tuft():
    m = Model()
    for i in range(20):
        a = R.random() * 6.28; ln = R.uniform(.12, .26); d = Vector((math.cos(a), math.sin(a), 0)); e = Vector((-d.y, d.x, 0)) * .008; o = d * R.uniform(0, .05); k = R.uniform(.3, .9); md = o + d * ln * k * .5 + Vector((0, 0, ln * .6)); t = o + d * ln * k + Vector((0, 0, ln * (1 - .4 * k)))
        for s in (1, -1): m.add([o - e * s, o + e * s, md + e * .7 * s, md - e * .7 * s, t], [(0, 1, 2, 3), (3, 2, 4)], [[(0, 0)] * 4, [(0, 0)] * 3], 'dry_grass', [Vector((0, 0, 1))] * 5, R.uniform(.7, 1.15))
    m.save('dry_tuft', ao=0)
def pebbles():
    m = Model()
    for i in range(7): a = R.random() * 6.28; r = R.uniform(0, .24); s = R.uniform(.025, .075); m.lathe(ball(s, 4, .6), (r * math.cos(a), r * math.sin(a), s * .3), 'pebble_tan', seg=6, noise=.15, tone=R.uniform(.7, 1.15), scale=(1.3, 1, 1), rot=(0, 0, a))
    m.save('pebbles', reach=.1, ao=.5)

def glyphs(text, size, depth):
    """Solid letters as (verts, faces), standing in the x/z plane and facing -y, centred."""
    bpy.ops.wm.read_factory_settings(use_empty=True); c = bpy.data.curves.new('t', 'FONT'); c.body = text; c.size = size; c.extrude = depth / 2; c.align_x = 'CENTER'; c.align_y = 'CENTER'; c.resolution_u = 3
    c.font = bpy.data.fonts.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../fonts/Rubik-ExtraBold.ttf')); o = bpy.data.objects.new('t', c); bpy.context.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); return [Vector((v.co.x, -v.co.z, v.co.y)) for v in me.vertices], [(tuple(p.vertices), p.normal.copy()) for p in me.polygons]
def letters(m, text, size, depth, at, front, side):
    v, f = glyphs(text, size, depth); at = Vector(at)
    for p, n in f: mat = front if n.z > .5 else side; m.add([v[i] + at for i in p], [tuple(range(len(p)))], [[(0, 0)] * len(p)], mat)

def diner_building():
    """A stainless steel dining car of the fifties: ribbed skirt, red band, lit ribbon windows, neon and a roof sign."""
    m = Model(); X, Y, r = 4.5, 1.85, .75; S = 7
    sweep(m, X + .1, Y + .1, r, [(0, 0), (0, .18), (-.1, .2)], 'concrete_slab', S)
    rib = []; z = .2
    while z < .92: rib += [(0, z), (.03, z + .03), (.03, z + .07), (0, z + .1)]; z += .105
    sweep(m, X, Y, r, rib, 'chrome', S); sweep(m, X, Y, r, [(0, .94), (.02, .95), (.02, 1.28), (0, 1.3)], 'retro_red', S)
    for z in (.94, 1.29): sweep(m, X, Y, r, [(.02, z - .02), (.05, z), (.02, z + .02)], 'chrome', S)
    path = sweep(m, X, Y, r, [(-.1, 1.3), (-.1, 2.35)], 'diner_inside', S); sweep(m, X, Y, r, [(.02, 1.3), (-.1, 1.34)], 'chrome', S)
    # heads, lamps and booths as dark shapes against the lit room
    for i in range(7):
        x = -3.6 + i * 1.02
        if abs(x - .9) > .8:
            m.board((.5, .02, .42), (x, -Y + .08, 1.5), 'retro_red', bevel=.01, tone=.8); m.lathe([(.14, 0), (.05, .1), (.012, .12), (.012, .4)], (x + .5, -Y + .07, 1.95), 'black_steel', seg=10); m.lathe([(.13, 0), (.001, .005)], (x + .5, -Y + .07, 1.945), 'glow_bulb', seg=10, rot=(math.pi, 0, 0))
    def post(x, y, nx, ny, w=.07): a = math.atan2(ny, nx) + math.pi / 2; m.board((w, .1, 1.06), (x - nx * .03, y - ny * .03, 1.83), 'chrome', rot=(0, 0, a), bevel=.01)
    for i in range(9):
        x = -3.7 + i * .925
        if not .2 < x < 1.6: post(x, -Y, 0, -1)
        post(x, Y, 0, 1)
    for e in (-1, 1):
        for y in (-.9, 0, .9): post(e * X, y, e, 0)
        for a in (30, 60):
            for s in (-1, 1): c, q = math.cos(math.radians(a)), math.sin(math.radians(a)); post(e * (X - r + r * c), s * (Y - r + r * q), e * c, s * q, .05)
    sweep(m, X, Y, r, [(-.1, 2.33), (.0, 2.35), (.0, 2.5)], 'chrome', S); rib = []; z = 2.5
    while z < 2.95: rib += [(.04, z), (.07, z + .03), (.07, z + .07), (.04, z + .1)]; z += .105
    sweep(m, X, Y, r, [(0, 2.5), (.04, 2.5)], 'chrome', S); sweep(m, X, Y, r, rib, 'retro_cream', S); sweep(m, X, Y, r, [(.04, 2.51), (.085, 2.53), (.04, 2.56)], 'neon_red', S); sweep(m, X, Y, r, [(.04, 2.93), (.14, 2.95), (.16, 3.0), (.14, 3.05), (0, 3.06)], 'chrome', S)
    cap(m, X + .06, Y + .06, r + .03, 3.05, 'retro_cream', S, .95, .34)
    # door bay with steps, canopy
    dx = .9; m.board((1.3, .7, .22), (dx, -Y - .3, .11), 'concrete_slab', bevel=.02); m.board((1.34, .3, .12), (dx, -Y - .78, .06), 'concrete_slab', bevel=.02); m.board((1.2, .5, 2.25), (dx, -Y - .1, 1.33), 'chrome', bevel=.06, tone=1)
    for e in (-1, 1): m.board((.46, .03, 1.75), (dx + e * .255, -Y - .36, 1.18), 'retro_red', bevel=.01); m.board((.34, .03, 1.1), (dx + e * .255, -Y - .375, 1.42), 'diner_inside', bevel=0); m.board((.03, .05, .5), (dx + e * .05, -Y - .41, 1.2), 'chrome', bevel=.008)
    m.board((1.7, 1.0, .12), (dx, -Y - .4, 2.5), 'retro_red', bevel=.05); tube(m, [(dx - .85, -Y - .91, 2.5), (dx + .85, -Y - .91, 2.5)], .025, 'neon_teal', 6)
    for e in (-1, 1): tube(m, [(dx + e * .75, -Y - .8, 0), (dx + e * .75, -Y - .8, 2.45)], .03, 'chrome', 8)
    # roof: sign on a frame, vents, air conditioner
    zs = 4.15
    for x in (-3.1, -1.7, -.3, 1.1): beam(m, (x - .5, -.9, 3.2), (x - .5, -.9, 3.7), .06, 'black_steel'); beam(m, (x - .5, -.9, 3.65), (x - .5, 0, 3.3), .05, 'black_steel')
    m.board((5.4, .2, 1.15), (-1.2, -.9, zs), 'retro_teal', bevel=.08, tone=.8)
    sweep_box = [(-1.2 - 2.72, zs - .6), (-1.2 + 2.72, zs - .6), (-1.2 + 2.72, zs + .6), (-1.2 - 2.72, zs + .6)]
    for a, b in zip(sweep_box, sweep_box[1:] + sweep_box[:1]): tube(m, [(a[0], -1.0, a[1]), (b[0], -1.0, b[1])], .03, 'neon_red', 6)
    letters(m, 'DINER', 1.15, .16, (-1.2, -1.08, zs), 'glow_bulb', 'retro_red')
    m.board((.9, .8, .5), (2.9, .5, 3.5), 'steel_sheet', bevel=.03); m.lathe([(.3, 0), (.3, .03), (.001, .035)], (2.9, .5, 3.76), 'black_steel', seg=16)
    for x in (.9, -3.6): m.lathe([(.12, 0), (.12, .35), (.2, .36), (.18, .48), (.001, .5)], (x, .9, 3.2), 'steel_sheet', seg=12)
    m.save('diner_building', reach=.7, ao=.55, floor=.45)

def billboard():
    """A roadside hoarding: steel legs, catwalk, lamps and a printed poster."""
    m = Model()
    for x in (-1.4, 1.4): m.board((.16, .16, 2.3), (x, 0, 1.15), 'black_steel', bevel=.01, tone=2); m.board((.42, .42, .14), (x, 0, .07), 'concrete_slab', bevel=.02); beam(m, (x, .1, 2.2), (x, .55, 0), .07, 'black_steel', 2)
    m.board((4.5, .16, 2.35), (0, 0, 3.4), 'retro_red', bevel=.03, tone=1); decal(m, 'decal_diner', (0, .2, 1, .78), (0, -.085, 3.4), 4.25, 2.1)
    m.board((4.5, .5, .05), (0, -.32, 2.18), 'steel_sheet', bevel=0)
    for i in range(4): x = -1.65 + i * 1.1; tube(m, [(x, -.08, 4.55), (x, -.3, 4.72), (x, -.5, 4.68)], .02, 'black_steel', 6); m.lathe([(.05, 0), (.13, -.1)], (x, -.52, 4.7), 'black_steel', seg=10, rot=(-.5, 0, 0)); m.lathe([(.11, 0), (.001, -.01)], (x, -.56, 4.62), 'glow_bulb', seg=10, rot=(-.5, 0, 0))
    m.save('billboard', reach=.5, ao=.5, floor=.5)

def road_sign():
    m = Model(); tube(m, [(0, .03, 0), (0, .03, 2.9)], .04, 'steel_sheet', 8); m.board((1.0, .04, .62), (0, -.02, 2.55), 'steel_sheet', bevel=.015); decal(m, 'decal_diner', (.3, .78, .64, 1), (0, -.045, 2.55), .96, .58); m.board((.92, .04, .3), (0, -.02, 2.02), 'steel_sheet', bevel=.015); decal(m, 'decal_diner', (.66, .78, 1, .89), (0, -.045, 2.02), .88, .27)
    m.save('road_sign', reach=.3, ao=.4, floor=.55)

def food_truck():
    """A step van turned kitchen: teal and cream paint, serving hatch with a striped awning, menu, bottles; the nose points to +x."""
    m = Model(); X0, X1, Y = -2.5, 1.25, .95
    for e in (-1, 1):
        panel(m, (X0 if e < 0 else X1, e * Y, .5), (1, 0, 0) if e < 0 else (-1, 0, 0), (0, 0, 1), X1 - X0, .78, 'retro_teal', step=.8)
        panel(m, (X0 if e < 0 else X1, e * Y, 1.28), (1, 0, 0) if e < 0 else (-1, 0, 0), (0, 0, 1), X1 - X0, 1.27, 'retro_cream', [(.5, 2.7, .1, .95)] if e < 0 else (), step=.8)
        m.board((X1 - X0, .03, .07), ((X0 + X1) / 2, e * (Y + .01), 1.28), 'chrome', bevel=.008)
    panel(m, (X0, Y, .5), (0, -1, 0), (0, 0, 1), 2 * Y, 2.05, 'retro_teal', step=.9)
    m.board((X1 - X0 + .06, 2 * Y + .06, .1), ((X0 + X1) / 2, 0, 2.58), 'retro_cream', bevel=.05, tone=1)
    # nose
    prof = [(1.25, .5), (2.3, .5), (2.36, .62), (2.34, 1.15), (2.22, 1.3), (1.8, 1.42), (1.52, 2.4), (1.25, 2.55)]
    for (a, b), (c, d) in zip(prof, prof[1:]): mt = 'window' if (a, b) == (1.8, 1.42) else 'retro_teal' if d <= 1.45 else 'retro_cream'; m.add([(a, -Y + .05, b), (a, Y - .05, b), (c, Y - .05, d), (c, -Y + .05, d)], [(0, 1, 2, 3)], [[(0, 0), (1.8, 0), (1.8, .5), (0, .5)]], mt, tone=1)
    for e in (-1, 1): v = [(x, e * (Y - .05), z) for x, z in prof]; m.add(v, [tuple(range(8)) if e < 0 else tuple(reversed(range(8)))], [[(x, z) for x, z in prof][::1 if e < 0 else -1]], 'retro_teal'); m.add([(x, e * (Y - .04), z) for x, z in ((1.28, 1.45), (1.7, 1.45), (1.47, 2.25), (1.28, 2.25))], [(0, 1, 2, 3) if e < 0 else (3, 2, 1, 0)], [[(0, 0)] * 4], 'window')
    for e in (-1, 1): m.lathe([(.13, 0), (.13, .03), (.001, .05)], (2.35, e * .62, .9), 'glow_bulb', seg=12, rot=(0, 1.571, 0)); m.lathe([(.13, 0), (.15, .03), (.13, .05)], (2.35, e * .62, .9), 'chrome', seg=12, rot=(0, 1.571, 0))
    for k in range(4): m.board((.03, .8, .035), (2.365, 0, .72 + k * .09), 'chrome', bevel=.005)
    m.board((.12, 1.95, .16), (2.42, 0, .5), 'chrome', bevel=.03); m.board((.1, 1.9, .14), (X0 - .05, 0, .5), 'chrome', bevel=.03)
    for x in (-1.7, 1.55):
        for e in (-1, 1): m.lathe([(.2, -.1), (.36, -.1), (.4, -.07), (.4, .07), (.36, .1), (.22, .1)], (x, e * .88, .4), 'tyre', seg=20, rot=(-e * 1.571, 0, 0)); m.lathe([(.23, .09), (.2, .05), (.08, .09), (.001, .1)], (x, e * .88, .4), 'chrome', seg=14, rot=(-e * 1.571, 0, 0)); m.lathe([(.47, .0), (.47, .1), (.41, .1)], (x, e * .87, .42), 'black_steel', seg=20, rot=(-e * 1.571, 0, 0))
    # hatch: lit kitchen, shelf, goods, awning
    hx0, hx1 = X0 + .5, X0 + 2.7; f = -Y; m.add([(hx0, f + .5, 1.38), (hx1, f + .5, 1.38), (hx1, f + .5, 2.23), (hx0, f + .5, 2.23)], [(0, 1, 2, 3)], [[(0, 0)] * 4], 'diner_inside')
    for x, s in ((hx0, 1), (hx1, -1)): q = [(x, f, 1.38), (x, f + .5, 1.38), (x, f + .5, 2.23), (x, f, 2.23)]; m.add(q if s > 0 else q[::-1], [(0, 1, 2, 3)], [[(0, 0)] * 4], 'diner_inside', tone=.7)
    m.board((2.3, .75, .05), ((hx0 + hx1) / 2, f + .05, 1.37), 'steel_sheet', bevel=.01, tone=1.1); m.board((2.0, .2, .03), ((hx0 + hx1) / 2, f + .4, 1.85), 'steel_sheet', bevel=0)
    for i in range(6): m.lathe([(.05, 0), (.05, .13), (.02, .17), (.001, .18)], (hx0 + .25 + i * .33, f + .4, 1.87), ('ketchup', 'mustard', 'plate_white')[i % 3], seg=8)
    for i in range(3): burger(m, hx0 + .4 + i * .65, f - .08, 1.4, .8, 10)
    awning(m, hx0 - .1, hx1 + .1, f - .01, f - .85, 2.42, 2.14, ('canvas_yellow', 'canvas_white'), 9, drop=.15)
    decal(m, 'decal_diner', (0, 0, 1, .2), (-.9, f - .012, .9), 2.4, .384); m.lathe([(.16, 0), (.16, .25), (.24, .27), (.2, .36), (.001, .38)], (-1.6, .3, 2.6), 'steel_sheet', seg=14); m.board((.7, .6, .22), (-.3, .1, 2.72), 'steel_sheet', bevel=.03)
    m.save('food_truck', reach=.6, ao=.6, floor=.42)

# ------------------------------------------------------------------ Car Out: the way out of the car park
def gate_booth():
    """An attendant's cabin with glass all round on a kerb, and the housing of the barrier."""
    m = Model(); X = .62; P = 'shop_white'
    m.board((1.9, 1.9, .16), (0, 0, .08), 'concrete_slab', bevel=.03); m.board((2 * X, 2 * X, .95), (0, 0, .62), 'shop_blue', bevel=.02, tone=1.6); m.board((2 * X + .05, 2 * X + .05, .1), (0, 0, 1.1), P, bevel=.02)
    m.board((2 * X - .1, 2 * X - .1, .95), (0, 0, 1.6), 'window', bevel=0)
    for x in (-X + .03, X - .03):
        for y in (-X + .03, X - .03): m.board((.09, .09, 1.0), (x, y, 1.6), P, bevel=.01)
    for s in (-1, 1): m.board((.04, .04, .95), (0, s * (X - .05), 1.6), P, bevel=0); m.board((.04, .04, .95), (s * (X - .05), 0, 1.6), P, bevel=0)
    m.board((1.75, 1.75, .14), (0, 0, 2.17), P, bevel=.04, tone=1.05); m.board((1.5, 1.5, .05), (0, 0, 2.26), 'steel_sheet', bevel=.01); m.board((1.78, 1.78, .05), (0, 0, 2.13), 'retro_red', bevel=0, tone=1)
    m.board((.5, .4, .25), (.3, .3, 2.38), 'steel_sheet', bevel=.02); m.lathe([(.05, 2.28), (.02, 2.34), (.012, 3.0), (.001, 3.01)], (-.55, .5, 0), 'black_steel', seg=6)
    m.board((.5, .25, .03), (0, -X - .08, 1.12), 'steel_sheet', bevel=.005)
    m.save('gate_booth', reach=.5, ao=.6, floor=.45)
def gate_arm():
    """The arm of the barrier; it turns around the origin and points to -x."""
    m = Model()
    for i in range(10): m.board((.33, .07, .11), (-.3 - i * .33, 0, 0), 'retro_red' if i % 2 else 'plate_white', bevel=0, tone=1)
    m.board((.5, .09, .14), (.08, 0, 0), 'black_steel', bevel=.02, tone=1.5); m.lathe([(.11, -.1), (.11, .1), (.001, .102)], (0, 0, 0), 'steel_sheet', seg=14, rot=Q); m.lathe([(.07, 0), (.07, .02), (.001, .03)], (-3.3, -.05, 0), 'neon_red', seg=10, rot=Q)
    m.save('gate_arm', ground=False, ao=0)
def gate_post():
    m = Model(); m.board((.42, .42, .08), (0, 0, .04), 'concrete_slab'); m.board((.3, .3, 1.15), (0, .28, .58), 'mustard', bevel=.03, tone=1)
    for z in (.3, .5): m.board((.305, .305, .07), (0, .28, z), 'black_steel', bevel=0, tone=1)
    m.lathe([(.06, 0), (.06, .08), (.03, .11), (.001, .12)], (0, .28, 1.15), 'float_orange', seg=10); m.save('gate_post', reach=.3)

F.MATS.update({'brass': ((.62, .42, .14), .32, 1), 'hedge_core': ((.035, .06, .018), 1, 0), 'log_wood': ((.30, .20, .12), .95, 0), 'copper_pot': ((.66, .29, .15), .3, 1)})
G, W_ = ('canvas_green', 'canvas_white'), 'canvas_white'
BUILD = dict(gate_booth=gate_booth, gate_arm=gate_arm, gate_post=gate_post, bill=bill, townhouse=lambda: house('townhouse', 'town_brick', 'shop_green', G, 0), townhouse_b=lambda: house('townhouse_b', 'plaster_cream', 'shop_blue', ('canvas_blue', W_), 1, shut='shop_blue'),
    townhouse_c=lambda: house('townhouse_c', 'plaster_rose', 'shop_red', ('canvas_red', W_), 3, box=False), townhouse_d=lambda: house('townhouse_d', 'town_brick_dark', 'shop_red', ('canvas_yellow', W_), 2, dormer=False),
    fountain=fountain, market_tent=market_tent, fence_deli=fence_deli, planter_tree=planter_tree, counter_deli=counter_deli, fridge=fridge, smoker=smoker, butcher_block=butcher_block, griddle=griddle,
    crate_cheese=lambda: crate('crate_cheese', f_cheese), crate_ham=lambda: crate('crate_ham', f_ham), crate_steak=crate_steak, plate_burger=plate_burger, bowl_stew=bowl_stew, plate_dinner=plate_dinner,
    counter_diner=counter_diner, fence_diner=fence_diner, stove_pot=stove_pot, oven=oven, parasol_table=parasol_table, gas_pump=gas_pump, cactus=cactus, tree_palm=tree_palm, dry_tuft=dry_tuft, pebbles=pebbles,
    diner_building=diner_building, billboard=billboard, road_sign=road_sign, food_truck=food_truck)
if __name__ == '__main__': build(BUILD)
