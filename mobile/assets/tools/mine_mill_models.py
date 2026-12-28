"""Models of the gold mine and the mill bakery of Farm Rush, made with the tools of farm_models.py and work_models.py.
Usage: mine_mill_models.py outdir [name ...]   (Blender's bpy module)"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import farm_models as F
from farm_models import Model, R, ball, beam, boards_wall, build, crate, limb, stall_farm
from work_models import Q, log, rope, sag, pile_of, loft
from mathutils import Euler, Matrix, Vector, noise

F.MATS.update({
    'gold': ((.80, .40, .035), .26, 0), 'gold_ore': ((.85, .45, .04), .3, 0), 'rock_red': ((.21, .088, .042), .95, 0), 'rock_ore': ((.13, .085, .06), .95, 0),
    'brick_red': ((.42, .17, .10), .9, 0), 'ember': ((1.0, .34, .04), .9, 0), 'melt': ((1.0, .62, .12), .5, 0), 'velvet': ((.30, .015, .03), .95, 0),
    'gem_red': ((.60, .01, .03), .08, 0), 'gem_blue': ((.02, .10, .60), .08, 0), 'gem_green': ((.01, .38, .12), .08, 0),
    'canvas_ochre': ((.55, .33, .07), .9, 0), 'canvas_brown': ((.23, .12, .06), .9, 0), 'plaster': ((.72, .67, .56), .95, 0), 'roof_tile': ((.40, .13, .07), .9, 0),
    'millstone': ((.50, .47, .42), .95, 0), 'sack_cloth': ((.44, .33, .19), .95, 0), 'flour': ((.80, .77, .70), 1, 0), 'crust': ((.52, .25, .07), .7, 0), 'crust_pale': ((.76, .52, .26), .8, 0),
    'cream': ((.80, .74, .63), .45, 0), 'choc': ((.13, .05, .022), .4, 0), 'straw_hat': ((.70, .52, .24), .9, 0), 'window': ((.05, .06, .07), .1, 0)})
F.GLOW.update({'gold': .16, 'gold_ore': .22, 'ember': 1.6, 'melt': 1.3})

# ------------------------------------------------------------------ parts
def _ico(sub):
    t = (1 + 5 ** .5) / 2
    v = [Vector(p).normalized() for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(sub):
        mid, g = {}, []
        def m(a, b):
            k = (min(a, b), max(a, b))
            if k not in mid: mid[k] = len(v); v.append((v[a] + v[b]).normalized())
            return mid[k]
        for a, b, c in f:
            x, y, z = m(a, b), m(b, c), m(c, a); g += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        f = g
    return v, f

def rock(m, at, size, mat='rock_red', sub=2, rough=.28, tone=1.0, vein=None):
    """A broken boulder: a sphere cut by a few planes and roughed up. vein: material of a gold vein running over it."""
    v, f = _ico(sub); o = Vector((R.uniform(-50, 50), R.uniform(-50, 50), R.uniform(-50, 50))); size = Vector(size)
    cuts = [(Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, .8))).normalized(), R.uniform(.62, .86)) for _ in range(7)]
    p = []
    for q in v:
        r = 1 + rough * noise.noise(q * 1.5 + o) + rough * .4 * noise.noise(q * 4 + o); w = q * r
        for n, d in cuts:
            e = w.dot(n) - d
            if e > 0: w -= n * e * .92
        p.append(Vector((w.x * size.x, w.y * size.y, w.z * size.z)))
    a = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, .5))).normalized(); at = Vector(at); lo = min(q.z for q in p)
    soft = [Vector() for _ in p]   # rounded shading on the larger rocks; the facets only shine through
    for t in f:
        n = (p[t[1]] - p[t[0]]).cross(p[t[2]] - p[t[0]])
        for i in t: soft[i] += n
    for t in f:
        x = [p[i] for i in t]; n = (x[1] - x[0]).cross(x[2] - x[0]); c = (x[0] + x[1] + x[2]) / 3; k = max(range(3), key=lambda i: abs(n[i])); u = [(q[(k + 1) % 3], q[(k + 2) % 3]) for q in x]
        qn = (v[t[0]] + v[t[1]] + v[t[2]]).normalized(); gold = vein and abs(qn.dot(a) + .25 * noise.noise(qn * 2.5 + o)) < .13
        m.add([q + at for q in x], [(0, 1, 2)], [u], vein if gold else mat, [soft[i].normalized() + n.normalized() * .45 for i in t] if sub > 1 else None, tone * (R.uniform(.95, 1.04) if sub > 1 else R.uniform(.86, 1.1)) * (.72 + .3 * (c.z - lo) / (size.z * 1.6)))

def nugget(m, at, s): rock(m, at, (s, s * .8, s * .7), 'gold_ore', 0, .3, R.uniform(.9, 1.1))

def ingot(m, at, a=0, s=1.0):
    M = Matrix.Translation(at) @ Matrix.Rotation(a, 4, 'Z'); L, W, H = .15 * s, .062 * s, .075 * s
    v = [M @ Vector((x * L * k, y * W * k2, z)) for z, k, k2 in ((0, 1, 1), (H, .84, .7)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    f = [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    m.add(v, f, [[(0, 0), (.1, 0), (.1, .1), (0, .1)]] * 5, 'gold', tone=R.uniform(.88, 1.08))
    m.board((.13 * s, .035 * s, .004), M @ Vector((0, 0, H)), 'gold', rot=(0, 0, a), bevel=0, tone=.7)

def crown_parts(m, at, s=1.0, gems=True):
    x, y, z = at; n = 8
    m.lathe([(.185 * s, 0), (.2 * s, .015 * s), (.2 * s, .035 * s), (.187 * s, .045 * s), (.19 * s, .13 * s)], at, 'gold', seg=16); m.lathe([(.186 * s, .13 * s), (.18 * s, 0)], at, 'gold', seg=16, tone=.7)
    for i in range(n):
        a = 6.2832 * i / n; b = 6.2832 / n / 2; P = lambda t, h, r=.192: Vector((x + r * s * math.cos(t), y + r * s * math.sin(t), z + h * s))
        tip = P(a, .30 if i % 2 == 0 else .25, .215); q = [P(a - b, .125), P(a, .125), P(a + b, .125), tip]
        for f in ((0, 1, 3), (1, 2, 3), (3, 1, 0), (3, 2, 1)): m.add(q, [f], [[(0, 0), (.1, 0), (.05, .1)]], 'gold', tone=1.05)
        m.lathe(ball(.022 * s, 3), tip, 'gold', seg=5)
        if gems: m.lathe(ball(.024 * s, 3), P(a, .088, .2), ('gem_red', 'gem_blue', 'gem_green', 'gem_blue')[i % 4], seg=6)

def coins(m, at, r, n):
    for i in range(n):
        a = R.random() * 6.283; q = r * math.sqrt(R.random()); h = .02 + .55 * (r - q) * .8
        m.lathe([(.034, 0), (.034, .008), (.001, .0085)], (at[0] + q * math.cos(a), at[1] + q * math.sin(a), at[2] + h * R.uniform(.7, 1)), 'gold', seg=7, rot=(R.uniform(-.5, .5), R.uniform(-.5, .5), 0), tone=R.uniform(.8, 1.1))

def bricks(m, x0, x1, y, z0, z1, axis=0, hole=None, t=.12):
    """A wall face laid as one slab; the texture carries the bricks. hole: arch (centre, half width, spring height)."""
    n = 14 if hole else 1; w = (x1 - x0) / n
    for i in range(n):
        c = x0 + (i + .5) * w; lo = z0
        if hole and abs(c - hole[0]) < hole[1]: lo = hole[2] + math.sqrt(max(0, hole[1] ** 2 - (c - hole[0]) ** 2))
        if z1 - lo > .01: m.board((w, t, z1 - lo) if axis == 0 else (t, w, z1 - lo), (c, y, (lo + z1) / 2) if axis == 0 else (y, c, (lo + z1) / 2), 'brick_red', bevel=0, tone=1)

def loaf(m, at, ln=.2, w=.085, a=0, mat='crust'):
    M = Matrix.Translation(at) @ Matrix.Rotation(a, 4, 'Z')
    prof = [(w * math.sin(math.pi * i / 7) ** .6 if 0 < i < 7 else .001, ln * (i / 7 - .5)) for i in range(8)]
    m.lathe(prof, at, mat, seg=10, rot=(math.pi / 2, 0, a), scale=(1, .82, 1), tone=R.uniform(.88, 1.12))
    for k in (-1, 0, 1): m.board((w * 1.15, .022, .012), M @ Vector((0, k * ln * .24, w * .8 * (.96 if k == 0 else .9))), 'crust_pale', rot=(0, 0, a + .5), bevel=.003, tone=1)

def sack(m, at, s=1.0, a=0, lying=False, open_=False):
    x, y, z = at; q = 'flour' if open_ else 'sack_cloth'
    prof = [(.001, 0), (.15, .005), (.185, .06), (.19, .2), (.175, .33), (.12, .41)] + ([(.13, .44), (.115, .43), (.10, .40), (.001, .42)] if open_ else [(.05, .44), (.045, .46), (.085, .52), (.001, .515)])
    if open_: m.lathe([(r * s, h * s) for r, h in prof[:7]], at, 'sack_cloth', seg=14, scale=(1.1, .85, 1), noise=.03); m.lathe([(.12 * s, .40 * s), (.07 * s, .445 * s), (.001, .455 * s)], at, 'flour', seg=12, scale=(1.1, .85, 1))
    elif lying: m.lathe([(r * s, (h - .25) * s) for r, h in prof], (x, y, z + .125 * s), 'sack_cloth', seg=14, rot=(math.pi / 2, 0, a), scale=(1.15, .72, 1), noise=.03, tone=R.uniform(.9, 1.1))
    else: m.lathe([(r * s, h * s) for r, h in prof], at, 'sack_cloth', seg=14, rot=(0, 0, a), scale=(1.1, .85, 1), noise=.03, tone=R.uniform(.9, 1.1)); m.lathe([(.055 * s, .44 * s), (.062 * s, .45 * s), (.055 * s, .46 * s)], at, 'rope', seg=10)

def ears(m, at, n, r, h, lean=.25, up=None):
    """Wheat as cards of the atlas, each one a handful of stalks."""
    for i in range(n):
        a = 6.2832 * i / n + R.uniform(-.3, .3); q = r * math.sqrt(R.random())
        m.leaf('wheat', (at[0] + q * math.cos(a), at[1] + q * math.sin(a), at[2]), a, 1.5708 - lean * R.uniform(.2, 1), h * R.uniform(.88, 1.1), h * .62, .12, seg=2, tone=R.uniform(.85, 1.12), up=up, roll=0)

F.CELLS['wheat'] = 14

# ------------------------------------------------------------------ gold mine: goods
def f_ore(m, W, D):
    m.board((2 * W - .05, 2 * D - .05, .02), (0, 0, .16), 'dark', bevel=0, tone=1)
    for i in range(3):
        for j in range(2): rock(m, (-.22 + i * .22 + R.uniform(-.02, .02), -.12 + j * .24, .23), (.13, .13, .11), 'rock_ore', 1, .3, 1.05, 'gold_ore')
    rock(m, (.03, 0, .33), (.13, .12, .1), 'rock_ore', 1, .3, 1.1, 'gold_ore')
    for i in range(7): nugget(m, (R.uniform(-.28, .28), R.uniform(-.18, .18), .3), .035)

def gold_bars():
    m = Model()
    for y in (-.2, .2): m.board((.72, .07, .05), (0, y, .03), 'old_board')
    for i in range(5): m.board((.135, .5, .022), (-.29 + i * .145, 0, .066), 'new_board', bevel=.003)
    for k, (nx, ny) in enumerate(((2, 3), (2, 2), (1, 2))):
        for i in range(nx):
            for j in range(ny): ingot(m, ((i - (nx - 1) / 2) * .32, (j - (ny - 1) / 2) * .145, .078 + k * .078), R.uniform(-.03, .03), 1.0)
    m.save('gold_bars', reach=.15, ao=.7, floor=.45)

def crown():
    m = Model(); c = [(.001, 0), (.24, .005), (.285, .05), (.27, .105), (.2, .13), (.001, .115)]
    m.lathe(c, (0, 0, 0), 'velvet', seg=16, scale=(1.05, .95, 1), lobes=4, depth=-.14)
    for i in range(4): a = .785 + i * 1.571; m.lathe(ball(.03, 5), (.315 * math.cos(a), .29 * math.sin(a), .055), 'gold', seg=8)
    crown_parts(m, (0, 0, .115), 1.12); m.save('crown', reach=.15, ao=.5, floor=.55)

# ------------------------------------------------------------------ gold mine: work and machines
def ore_rock():
    m = Model(); rock(m, (0, 0, .34), (.56, .5, .52), 'rock_red', 2, .32, 1.0, 'gold_ore'); rock(m, (.36, -.2, .13), (.24, .22, .2), 'rock_red', 1, .3, .95, 'gold_ore'); rock(m, (-.36, .16, .1), (.2, .2, .17), 'rock_red', 1)
    for i in range(6): a = R.random() * 6.28; nugget(m, (.42 * math.cos(a), .4 * math.sin(a), .05), .045)
    m.save('ore_rock', reach=.4, ao=.6)

def rubble():
    m = Model()
    for i in range(7): a = i * .9; q = R.uniform(.08, .36); s = R.uniform(.07, .15); rock(m, (q * math.cos(a), q * math.sin(a), s * .4), (s, s * .9, s * .8), 'rock_red', 1 if s > .11 else 0, .3, .9)
    m.save('rubble', reach=.25, ao=.5)

def pick():
    """Pickaxe along +z, grip at the origin."""
    m = Model(); m.board((.032, .042, .86), (0, 0, .22), 'new_board', bevel=.01, cuts=2); m.board((.055, .085, .075), (0, 0, .62), 'iron_dark', bevel=.01, tone=1.4)
    for e in (-1, 1):
        rows = []
        for i in range(5):
            t = i / 4; w = .03 * (1 - .75 * t); c = Vector((0, e * (.03 + .27 * t), .62 - .085 * t * t)); rows.append([c + Vector(q) for q in ((-w, 0, -w), (w, 0, -w), (w, 0, w), (-w, 0, w), (-w, 0, -w))])
        loft(m, rows, 'steel', 1, flip=e < 0)
    m.save('pick', ground=False, ao=0)

def smelter():
    """A brick furnace: a glowing mouth, a crucible that pours into a mould, a tall chimney."""
    m = Model(); W, D = .85, .6
    m.board((2 * W + .3, 2 * D + .35, .14), (0, 0, .07), 'field_stone', bevel=.02)
    bricks(m, -W, W, -D, .14, 1.35, hole=(-.1, .42, .55)); bricks(m, -W, W, D, .14, 1.35)
    for x in (-W, W): bricks(m, -D - .06, D + .06, x, .14, 1.35, axis=1)
    m.board((2 * W + .2, 2 * D + .2, .1), (0, 0, 1.4), 'field_stone', bevel=.02)
    for k, (w, z) in enumerate(((.62, 1.6), (.52, 1.9), (.44, 2.2), (.4, 2.6), (.4, 3.0))): m.board((w, w, .42), (.3, .15, z), 'brick_red', bevel=0, tone=1 - .05 * k)
    m.board((.52, .52, .08), (.3, .15, 3.22), 'field_stone', bevel=.02)
    m.board((.84, .8, .05), (-.1, 0, .25), 'ember', bevel=0, tone=1); m.board((.86, .03, .9), (-.1, .1, .6), 'ember', bevel=0, tone=.75)
    for i in range(9): rock(m, (-.42 + i * .08, -.36 + .16 * (i % 3), .31), (.08, .08, .06), 'dark' if i % 3 else 'ember', 0)
    m.lathe([(.001, 0), (.13, .01), (.17, .1), (.185, .24), (.165, .24), (.15, .2), (.001, .2)], (-.1, -.42, .36), 'iron_dark', seg=16, tone=1.5); m.lathe([(.155, 0), (.001, .004)], (-.1, -.42, .575), 'melt', seg=14)
    for x in (-.62, -.62 + .0): beam(m, (x, -D - .12, .1), (x, -D - .12, 1.25), .05, 'iron_dark')
    beam(m, (-.62, -D - .12, 1.2), (.45, -D - .12, 1.2), .05, 'iron_dark')
    m.board((.9, .34, .08), (.1, -1.02, .2), 'iron_dark', bevel=.01, tone=1.4); m.board((.9, .34, .15), (.1, -1.02, .08), 'field_stone')
    for i in range(3): m.board((.2, .24, .012), (-.18 + i * .28, -1.02, .243), 'melt', bevel=0, tone=1)
    for i in range(3): ingot(m, (.98, -.5 + i * .19, .01), 1.571); 
    ingot(m, (.98, -.41, .085), 1.571); ingot(m, (.98, -.22, .085), 1.571)
    m.board((.05, .55, .05), (-1.0, -.45, .55), 'old_board', rot=(1.1, 0, 0)); m.lathe([(.05, 0), (.13, .06), (.13, .08)], (-1.0, -.2, .15), 'iron_dark', seg=10)
    for i in range(7): a = i * .9; rock(m, (-1.2 + .2 * math.cos(a), .3 + .2 * math.sin(a), .07), (.12, .11, .1), 'rock_ore', 1, .3, 1, 'gold_ore' if i % 2 else None)
    m.save('smelter', reach=.6)

def jewel_bench():
    m = Model()
    for x in (-.95, .95):
        for y in (-.32, .32): m.board((.11, .11, .8), (x, y, .4), 'old_board')
    m.board((1.9, .5, .05), (0, 0, .24), 'old_board', cuts=2)
    for i in range(4): m.board((2.35, .21, .08), (0, -.32 + i * .213, .84), 'new_board', cuts=2)
    m.lathe([(.001, 0), (.2, .005), (.22, .04), (.2, .08), (.001, .09)], (-.65, .02, .88), 'velvet', seg=16); crown_parts(m, (-.65, .02, .96), .95)
    m.lathe([(.001, 0), (.2, .005), (.22, .04), (.2, .08), (.001, .09)], (-.1, .18, .88), 'velvet', seg=16); crown_parts(m, (-.1, .18, .96), .8)
    m.board((.16, .16, .1), (.35, -.1, .93), 'iron_dark', bevel=.01, tone=1.4); m.board((.36, .1, .07), (.38, -.1, 1.01), 'steel', bevel=.02); m.board((.24, .03, .03), (.36, -.13, 1.07), 'old_board', rot=(0, 0, .4)); m.board((.05, .11, .05), (.26, -.18, 1.075), 'steel', rot=(0, 0, .4))
    for i, g in enumerate(('gem_red', 'gem_blue', 'gem_green')):
        x, y = .72 + (i % 2) * .22, -.18 + i * .15; m.lathe([(.001, 0), (.06, .003), (.095, .05), (.088, .052), (.05, .015), (.001, .013)], (x, y, .88), 'old_board', seg=12)
        for k in range(6): m.lathe(ball(.024, 4), (x + R.uniform(-.045, .045), y + R.uniform(-.045, .045), .925), g, seg=6)
    for i in range(3): ingot(m, (-.2 + i * .14, -.24, .88), 1.4, .7)
    for x in (-1.1, 1.1): beam(m, (x, .46, 0), (x, .46, 1.95), .08, 'old_board')
    m.board((2.3, .04, .5), (0, .47, 1.62), 'grey_board'); beam(m, (-1.1, .46, 1.95), (1.1, .46, 1.95), .08, 'old_board')
    for i in range(6): x = -.85 + i * .34; m.board((.03, .02, .24), (x, .43, 1.55), 'old_board'); m.board((.1 if i % 2 else .03, .03, .05 if i % 2 else .14), (x, .425, 1.7), 'steel')
    m.save('jewel_bench', reach=.5)

def chest_bench():
    """Where treasure chests are packed: a strong table with a heap of gold, scales and a strongbox."""
    m = Model()
    for x in (-.85, .85):
        for y in (-.3, .3): m.board((.12, .12, .74), (x, y, .37), 'old_board')
    for i in range(3): m.board((2.1, .27, .07), (0, -.28 + i * .28, .77), 'new_board', cuts=2)
    m.lathe([(.36, 0), (.24, .1), (.1, .19), (.001, .21)], (-.45, 0, .8), 'gold', seg=16, noise=.1, tone=.7); coins(m, (-.45, 0, .81), .36, 70)
    m.board((.16, .12, .03), (.3, .05, .82), 'gold', tone=.8); beam(m, (.3, .05, .82), (.3, .05, 1.22), .025, 'gold'); beam(m, (.08, .05, 1.2), (.52, .05, 1.2), .02, 'gold')
    for x in (.08, .52):
        m.lathe([(.001, 0), (.07, .01), (.09, .03)], (x, .05, .93), 'gold', seg=12); m.lathe([(.09, .03), (.001, .008)], (x, .05, .93), 'gold', seg=12, tone=.8)
        for e in (-1, 1): beam(m, (x + e * .08, .05, .96), (x, .05, 1.2), .008, 'iron_dark')
    for k in range(2):
        for i in range(3 - k): ingot(m, (.86, -.17 + i * .14 + k * .07, .805 + k * .075), 0, .85)
    m.board((.62, .5, .5), (1.5, .05, .27), 'iron_dark', bevel=.03, tone=1.3)
    for z in (.1, .44): m.board((.65, .53, .05), (1.5, .05, z), 'steel', tone=.8)
    m.lathe([(.08, 0), (.08, .03), (.02, .035), (.02, .06)], (1.5, -.21, .28), 'gold', seg=14, rot=Q)
    m.save('chest_bench', reach=.4)

# ------------------------------------------------------------------ gold mine: scenery
def rails(m, x, y0, y1, z=0):
    n = max(2, round((y1 - y0) / .55))
    for i in range(n): m.board((1.0, .16, .08), (x + R.uniform(-.02, .02), y0 + (i + .5) * (y1 - y0) / n, z + .03), 'old_board', rot=(0, 0, R.uniform(-.04, .04)))
    for e in (-1, 1): m.board((.05, y1 - y0, .08), (x + e * .32, (y0 + y1) / 2, z + .1), 'iron_dark', bevel=.01, tone=1.5)

def cart_parts(m, x, y, z=.14, ore=True):
    for e in (-1, 1):
        for q in (-.26, .26): m.lathe([(.001, -.03), (.12, -.03), (.12, 0), (.14, .0), (.14, .025), (.001, .03)], (x + e * .32, y + q, z + .13), 'iron_dark', seg=14, rot=(0, e * 1.571, 0), tone=1.4)
    m.board((.5, .95, .08), (x, y, z + .22), 'old_board')
    P = lambda w, l, h: [Vector((x + a * w, y + b * l, z + h)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]
    loft(m, [P(.3, .42, .27), P(.42, .56, .78)], 'tin_red', .9); loft(m, [P(.29, .41, .3), P(.4, .54, .78)], 'iron_dark', 1, flip=True); 
    for a, b in ((0, 1), (1, 2), (2, 3), (3, 0)): q = P(.42, .56, .78); beam(m, q[a], q[b], .045, 'iron_dark', 1.6)
    if ore:
        for i in range(9): rock(m, (x - .2 + (i % 3) * .2, y - .34 + (i // 3) * .34, z + .74 + (.08 if i == 4 else 0)), (.16, .19, .14), 'rock_ore', 1, .3, 1, 'gold_ore' if i % 2 == 0 else None)

def mine_cart():
    m = Model(); rails(m, 0, -1.2, 1.2); cart_parts(m, 0, 0); m.save('mine_cart', reach=.5)

def mine_portal():
    """The mouth of the mine: timber frames in a hill of red rock, rails and a cart coming out."""
    m = Model()
    for x, y, z, a, b, c in ((-2.3, .5, .7, 1.5, 1.5, 1.7), (2.3, .5, .8, 1.5, 1.5, 1.9), (0, 1.0, 3.0, 2.3, 1.5, 1.0), (-1.5, .9, 2.3, 1.3, 1.3, 1.3), (1.6, 1.0, 2.4, 1.3, 1.3, 1.4), (-3.3, 1.2, .3, 1.1, 1.2, 1.0), (3.3, 1.0, .3, 1.1, 1.1, 1.1), (0, 2.2, 2.0, 2.8, 1.2, 2.0)): rock(m, (x, y, z), (a, b, c), 'rock_red', 2, .3, R.uniform(.92, 1.05))
    for i in range(12): rock(m, (R.choice((-1, 1)) * R.uniform(1.2, 3.4), R.uniform(-1.2, -.5), .08), [R.uniform(.12, .32)] * 3, 'rock_red', 1)
    m.board((1.9, .05, 2.2), (0, .55, 1.1), 'dark', bevel=0, tone=.5)
    for y, k in ((-.75, 1), (.2, .55)):
        for e in (-1, 1): log(m, (e * 1.05, y, 0), (e * .92, y, 2.2), .13, 10)
        log(m, (-1.35, y, 2.32), (1.35, y, 2.32), .15, 10)
    for i in range(7): m.board((.3, 1.1, .06), (-1.0 + i * .335, -.3, 2.5), 'old_board')
    m.board((1.5, .06, .42), (0, -.93, 2.75), 'new_board', bevel=.02); m.lathe([(.001, 0), (.13, .005), (.15, .03), (.001, .06)], (0, -.97, 2.75), 'gold', seg=6, rot=Q)
    for e in (-1, 1): m.board((.05, .05, .25), (e * .85, -.95, 1.95), 'iron_dark'); m.lathe([(.05, 0), (.07, .02), (.07, .14), (.03, .18), (.001, .19)], (e * .85, -.98, 1.68), 'melt', seg=10)
    rails(m, 0, -3.0, .4); cart_parts(m, 0, -1.7); m.save('mine_portal', reach=1.0)

def headframe():
    """The winding tower over the shaft."""
    m = Model(); H = 5.2
    for sx in (-1, 1):
        for sy in (-1, 1): beam(m, (sx * 1.15, sy * .95, 0), (sx * .5, sy * .5, H), .17, 'old_board')
    for k in range(4):
        z0, z1 = H * k / 4 + .05, H * (k + 1) / 4; L = lambda z: (1.15 - .65 * z / H, .95 - .45 * z / H); (a, b), (c, d) = L(z0), L(z1)
        for sy in (-1, 1): beam(m, (-c, sy * d, z1), (c, sy * d, z1), .12, 'old_board'); beam(m, (-a if k % 2 else a, sy * b, z0), (c if k % 2 else -c, sy * d, z1), .08, 'grey_board')
        for sx in (-1, 1): beam(m, (sx * c, -d, z1), (sx * c, d, z1), .12, 'old_board'); beam(m, (sx * a, -b if k % 2 else b, z0), (sx * c, d if k % 2 else -d, z1), .08, 'grey_board')
    for i in range(5): m.board((1.5, .27, .06), (0, -.58 + i * .29, H + .06), 'grey_board')
    for e in (-1, 1): beam(m, (e * .16, -.35, H + .1), (e * .16, 0, H + .85), .09, 'old_board'); beam(m, (e * .16, .35, H + .1), (e * .16, 0, H + .85), .09, 'old_board')
    m.lathe([(.62, -.05), (.7, -.06), (.66, 0), (.7, .06), (.62, .05), (.62, -.05)], (0, 0, H + .85), 'iron_dark', seg=24, rot=(0, 1.571, 0), tone=1.5)
    for i in range(4): a = i * .785; beam(m, (0, .64 * math.cos(a), H + .85 + .64 * math.sin(a)), (0, -.64 * math.cos(a), H + .85 - .64 * math.sin(a)), .045, 'iron_dark', 1.5)
    beam(m, (0, -.67, H + .85), (0, -.67, .5), .025, 'iron_dark'); beam(m, (0, .55, H + 1.2), (0, 2.6, .6), .025, 'iron_dark')
    m.board((.7, .6, .75), (0, -.6, .75), 'tin_red', bevel=.02); m.board((2.0, 1.7, .22), (0, 0, .1), 'old_board'); m.board((1.2, .9, .03), (0, 0, .23), 'dark', bevel=0)
    for e in (-1, 1): m.lathe([(.32, -.04), (.32, .04), (.12, .05), (.12, .4 * -e)], (e * .4, 2.6, .5), 'old_board', seg=16, rot=(0, 1.571, 0))
    m.lathe([(.2, -.38), (.2, .38)], (0, 2.6, .5), 'rope', seg=12, rot=(0, 1.571, 0)); m.board((1.2, .5, .2), (0, 2.6, .1), 'old_board')
    m.save('headframe', reach=.7, ao=.6)

def water_tower():
    m = Model(); H = 2.5
    for sx in (-1, 1):
        for sy in (-1, 1): beam(m, (sx * .85, sy * .85, 0), (sx * .65, sy * .65, H), .15, 'old_board')
        beam(m, (sx * .84, -.84, .2), (sx * .67, .67, H - .1), .07, 'grey_board'); beam(m, (-.84, sx * .84, .2), (.67, sx * .67, H - .1), .07, 'grey_board')
    m.board((1.9, 1.9, .12), (0, 0, H + .05), 'old_board'); n = 22
    for i in range(n): a = 6.2832 * i / n; m.board((.262, .06, 1.6), (.92 * math.cos(a), .92 * math.sin(a), H + .9), 'grey_board', rot=(0, 0, a + 1.571), bevel=.008)
    for z in (.3, .9, 1.5): m.lathe([(.955, 0), (.972, .02), (.955, .05)], (0, 0, H + z), 'iron_dark', seg=22, tone=1.4)
    m.lathe([(1.1, 0), (.55, .38), (.001, .72)], (0, 0, H + 1.7), 'tin_roof', seg=16, smooth=False, tone=.8); beam(m, (.3, -.85, H + .3), (.3, -1.5, H - .35), .09, 'iron_dark', 1.5)
    m.save('water_tower', reach=.8)

def ore_heap():
    m = Model()
    for i in range(16): a = i * 2.4; q = .95 * math.sqrt(i / 16); s = R.uniform(.24, .38) * (1.15 - .4 * q); rock(m, (q * math.cos(a), q * math.sin(a), .52 * (1 - q) + .05), (s, s * .9, s * .8), 'rock_ore', 1, .3, 1, 'gold_ore' if i % 3 == 0 else None)
    m.board((.05, .05, 1.3), (.5, -.75, .62), 'old_board', rot=(.45, .2, 0)); m.save('ore_heap', reach=.5)

def fence_mine():
    m = Model(); log(m, (-.7, 0, -.02), (-.7, 0, 1.08), .075, 8, 2)
    for z in (.42, .86): beam(m, (-.72, -.06, z + R.uniform(-.04, .04)), (.72, -.06, z + R.uniform(-.04, .04)), .085, 'old_board')
    m.lathe([(.085, .0), (.098, .012), (.098, .07), (.085, .08)], (-.7, 0, .8), 'rope', seg=8); m.save('fence_mine', reach=.4, ao=.7)

def hat_lamp():
    m = Model(); m.lathe([(.112, -.055), (.138, -.064), (.14, -.056), (.122, -.05), (.118, 0), (.095, .05), (.05, .08), (.001, .085)], (0, 0, 0), 'hard_orange', seg=18, scale=(.95, 1.14, 1))
    m.lathe([(.038, 0), (.045, .02), (.045, .05), (.001, .052)], (0, -.115, .005), 'steel', seg=12, rot=Q); m.save('hat_lamp', ground=False, ao=0)

# ------------------------------------------------------------------ mill bakery: goods
def wheat_sheaf():
    m = Model(); rot = (math.pi / 2, 0, 0)
    for e, x in ((0, -.16), (1, .16)):
        m.lathe([(.001, -.33), (.13, -.325), (.115, -.15), (.095, .0), (.12, .14)], (x, 0, .12), 'straw', seg=12, rot=rot, noise=.05, tone=1.25); m.lathe([(.1, -.03), (.112, 0), (.1, .03)], (x, 0, .12), 'rope', seg=12, rot=rot)
        for i in range(9): a = i * .7; m.leaf('wheat', (x + .05 * math.cos(a), .02, .12 + .05 * math.sin(a)), -1.571 + .32 * math.cos(a), .1 + .35 * math.sin(a), .42, .24, .1, seg=1, tone=R.uniform(.9, 1.15), roll=a)
    m.save('wheat_sheaf', reach=.2, ao=.6, floor=.5)

def sacks_flour():
    m = Model(); sack(m, (-.17, 0, 0), 1.15, 0, True); sack(m, (.17, .02, 0), 1.15, math.pi, True); sack(m, (0, 0, .19), 1.1, .1, True)
    m.save('sacks_flour', reach=.2, ao=.7, floor=.45)

def f_bread(m, W, D):
    m.board((2 * W - .05, 2 * D - .05, .02), (0, 0, .16), 'canvas_white', bevel=0, tone=1)
    for i in range(4): loaf(m, (-.255 + i * .17, R.uniform(-.02, .02), .235), .43, .085, R.uniform(-.06, .06))
    for i in range(2): m.lathe([(.001, 0), (.11, .005), (.135, .045), (.11, .095), (.05, .115), (.001, .118)], (-.14 + i * .29, .02, .295), 'crust', seg=14, tone=1.1); [m.board((.16, .016, .01), (-.14 + i * .29, .02, .412), 'crust_pale', rot=(0, 0, k * 1.571 + .4), bevel=0) for k in (0, 1)]

# ------------------------------------------------------------------ mill bakery: work and machines
def wheat_patch():
    m = Model(); ears(m, (0, 0, 0), 12, .27, .98, .16, up=(0, 0, -1.2)); m.save('wheat_patch', ground=False, ao=0)

def wheat_field():
    """Cheaper and wider, for the fields around."""
    m = Model(); ears(m, (0, 0, 0), 9, .45, .95, .16, up=(0, 0, -1.2)); m.save('wheat_field', ground=False, ao=0)

def stubble():
    m = Model()
    for i in range(16): a = R.random() * 6.28; q = .3 * math.sqrt(R.random()); beam(m, (q * math.cos(a), q * math.sin(a), 0), (q * math.cos(a) + R.uniform(-.02, .02), q * math.sin(a), R.uniform(.08, .15)), .012, 'straw', 1.2)
    m.save('stubble', ao=0)

def scythe():
    """Scythe along +z, grip at the origin; the blade sweeps at the far end."""
    m = Model(); limb(m, (0, 0, -.45), (0, 0, 1.02), .019, .016, 7); m.board((.03, .13, .03), (0, -.07, -.05), 'new_board'); m.board((.03, .13, .03), (0, -.07, .32), 'new_board')
    rows = []
    for i in range(8):
        t = i / 7; w = .055 * (1 - t ** 2.2) + .004; c = Vector((-.72 * t, -.02 + .0 * t, 1.0 - .2 * t * t)); rows.append([c + Vector((0, 0, -w)), c + Vector((0, .008, 0)), c + Vector((0, 0, w * .4))])
    loft(m, rows, 'steel'); loft(m, rows, 'steel', flip=True); m.save('scythe', ground=False, ao=0)

def millstones():
    """Millstones in a timber frame, a hopper above and a spout that fills a sack. The upper stone is its own model."""
    m = Model()
    for x in (-.8, .8):
        for y in (-.62, .62): m.board((.16, .16, 2.25), (x, y, 1.12), 'old_board', cuts=2)
        m.board((.14, 1.4, .16), (x, 0, 2.2), 'old_board')
    for y in (-.62, .62): m.board((1.9, .14, .16), (0, y, .42), 'old_board'); m.board((1.9, .14, .14), (0, y, 2.2), 'old_board')
    for i in range(6): m.board((.29, 1.4, .06), (-.73 + i * .292, 0, .53), 'new_board')
    m.lathe([(.001, .0), (.72, 0), (.74, .03), (.74, .22), (.7, .25), (.001, .25)], (0, 0, .56), 'millstone', seg=26, tone=1); m.lathe([(.745, .1), (.755, .11), (.755, .15), (.745, .16)], (0, 0, .56), 'iron_dark', seg=26)
    P = lambda w, z: [Vector((a * w, b * w, z)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]
    loft(m, [P(.12, 1.5), P(.5, 2.15)], 'new_board', 1); loft(m, [P(.1, 1.5), P(.47, 2.15)], 'old_board', .8, flip=True); m.board((.8, .8, .03), (0, 0, 2.05), 'straw', bevel=0, tone=1.35)
    for i in range(4): a, b = P(.5, 2.15)[i:i + 2]; beam(m, a, b, .06, 'old_board')
    m.lathe([(.04, 0), (.04, .5)], (0, 0, 1.08), 'iron_dark', seg=8); beam(m, (.35, -.62, .7), (.35, -1.0, .42), .16, 'new_board'); m.board((.13, .3, .02), (.35, -.84, .64), 'flour', rot=(.63, 0, 0), bevel=0)
    sack(m, (.35, -1.12, 0), 1.0, 0, open_=True); sack(m, (-.45, -1.0, 0), 1.1); sack(m, (-.85, -.95, 0), 1.0, .5); pile_of(m, .75, -1.05, .24, .09, 'flour', 14)
    m.save('millstones', reach=.6)

def mill_runner():
    m = Model(); m.lathe([(.68, 0), (.7, .02), (.7, .2), (.66, .23), (.16, .23), (.14, .18), (.001, .18)], (0, 0, 0), 'millstone', seg=24, tone=1.12)
    for i in range(4): a = i * 1.571 + .4; m.board((.5, .035, .012), (.4 * math.cos(a), .4 * math.sin(a), .232), 'dark', rot=(0, 0, a), bevel=0)
    m.board((.5, .09, .04), (0, 0, .24), 'iron_dark', tone=1.5); m.save('mill_runner', ground=False, ao=.3)

def bread_oven():
    """A brick bread oven with a fire inside, loaves in front of it and on a peel."""
    m = Model(); W, D = .95, .8
    bricks(m, -W, W, -D, 0, .85, hole=(0, .3, .25)); bricks(m, -W, W, D, 0, .85)
    for x in (-W, W): bricks(m, -D - .06, D + .06, x, 0, .85, axis=1)
    m.board((.7, .5, .6), (0, -.45, .3), 'dark', bevel=0, tone=.6)
    for i in range(6): log(m, (-.2 + (i % 3) * .19, -.78, .1 + .17 * (i // 3)), (-.2 + (i % 3) * .19, -.3, .1 + .17 * (i // 3)), .08, 8, 2)
    m.board((2 * W + .2, 2 * D + .45, .09), (0, -.08, .89), 'field_stone', bevel=.02)
    dome = [(.9 * math.cos(t * 1.571 / 7) + .001, .98 * math.sin(t * 1.571 / 7)) for t in range(8)]
    m.lathe(dome, (0, .1, .93), 'plaster', seg=22, scale=(1, .8, 1), tone=.95, noise=.012)
    bricks(m, -.5, .5, -.68, .93, 1.72, hole=(0, .32, 1.12), t=.24)
    m.board((.66, .04, .52), (0, -.52, 1.2), 'ember', bevel=0, tone=.9); m.board((.62, .3, .03), (0, -.62, .955), 'ember', bevel=0, tone=.7)
    m.board((.36, .36, 1.1), (0, .1, 2.2), 'brick_red', bevel=0, tone=1); m.board((.46, .46, .08), (0, .1, 2.76), 'field_stone', bevel=.02)
    for x, a in ((-.72, .2), (-.48, -.1), (.55, .1), (.78, -.15)): loaf(m, (x, -.86, 1.0), .28, .075, a)
    beam(m, (.62, -1.02, .02), (1.12, -.86, 1.75), .04, 'new_board'); m.board((.3, .025, .4), (1.16, -.84, 1.9), 'new_board', rot=(-.1, .29, 0))
    for k in range(3): m.board((.62, .05, .03), (-1.35, -.35, .3 + k * .35), 'old_board'); [loaf(m, (-1.53 + i * .18, -.12, .4 + k * .35), .3, .075, 0) for i in range(3)]; m.board((.6, .55, .03), (-1.35, -.1, .32 + k * .35), 'new_board')
    for x in (-1.64, -1.06):
        for y in (-.36, .16): m.board((.05, .05, 1.35), (x, y, .67), 'old_board')
    m.save('bread_oven', reach=.6)

def tiny_cake(m, at, s, a, b):
    m.lathe([(.001, 0), (.16 * s, 0), (.165 * s, .01), (.165 * s, .13 * s), (.15 * s, .15 * s), (.001, .152 * s)], at, a, seg=20)
    for i in range(8): t = i * .785; m.lathe(ball(.026 * s, 5), (at[0] + .115 * s * math.cos(t), at[1] + .115 * s * math.sin(t), at[2] + .165 * s), b, seg=6)

def cake_table():
    m = Model()
    for x in (-.9, .9):
        for y in (-.32, .32): m.board((.1, .1, .76), (x, y, .38), 'trim_board')
    for i in range(3): m.board((2.15, .3, .06), (0, -.3 + i * .3, .79), 'new_board', cuts=2)
    for x, y, h, s, a, b in ((-.7, .08, .16, 1.25, 'cream', 'gem_red'), (-.15, .16, .1, 1.1, 'choc', 'cream'), (.85, .14, .2, 1.1, 'cream', 'choc')):
        m.lathe([(.001, 0), (.1, .005), (.03, .02), (.025, h - .02), (.21 * s, h), (.21 * s, h + .012), (.001, h + .012)], (x, y, .82), 'plaster', seg=20, tone=1.2); tiny_cake(m, (x, y, .832 + h), s, a, b)
    m.lathe([(.001, 0), (.09, .003), (.17, .1), (.165, .105), (.08, .02), (.001, .018)], (.38, .1, .82), 'can_paper', seg=18, tone=1.1); m.lathe([(.14, 0), (.06, .03), (.001, .035)], (.38, .1, .895), 'flour', seg=14)
    m.lathe([(.001, -.3), (.018, -.29), (.02, -.19), (.042, -.18), (.042, .18), (.02, .19), (.018, .29), (.001, .3)], (.3, -.26, .865), 'new_board', seg=10, rot=(0, 1.571, .2)); m.lathe([(.18, 0), (.15, .02), (.001, .022)], (-.35, -.25, .82), 'crust_pale', seg=16)
    pile_of(m, -.02, -.3, .1, .02, 'flour', 12); sack(m, (1.35, -.05, 0), 1.1); sack(m, (-1.35, .1, 0), 1.0, 0, open_=True)
    m.save('cake_table', reach=.4)

# ------------------------------------------------------------------ mill bakery: scenery
def tower_mill():
    """A white tower mill with a wooden cap. The sails are their own model so that they can turn."""
    m = Model(); H = 4.7; rad = lambda z: 1.55 - .6 * z / H
    m.lathe([(1.72, 0), (1.7, .35), (1.6, .37)], (0, 0, 0), 'field_stone', seg=28); m.lathe([(rad(z), z) for z in (.3, 1.4, 2.5, 3.6, H)], (0, 0, 0), 'plaster', seg=28, tone=1.05, noise=.004)
    m.lathe([(1.0, 0), (1.12, .06), (1.12, .16), (1.0, .2)], (0, 0, H - .05), 'old_board', seg=28); n = 20
    prof = [(1.06, 0), (1.02, .35), (.8, .75), (.45, 1.05), (.001, 1.18)]
    m.lathe(prof, (0, 0, H + .13), 'roof_tile', seg=n, smooth=False, tone=.8)
    m.board((.85, .12, 1.65), (0, -1.56, .85), 'trim_board', rot=(-.12, 0, 0)); m.board((.68, .14, 1.5), (0, -1.585, .8), 'old_board', rot=(-.12, 0, 0))
    for a, z in ((0, 2.7), (.9, 3.6), (-1.0, 1.9)):
        x, y = rad(z) * math.sin(a), -rad(z) * math.cos(a); m.board((.5, .1, .62), (x, y, z), 'trim_board', rot=(-.12, 0, a)); m.board((.36, .13, .48), (x, y, z), 'window', rot=(-.12, 0, a), bevel=0); m.board((.03, .15, .48), (x, y, z), 'trim_board', rot=(-.12, 0, a), bevel=0)
    m.lathe([(.11, 0), (.11, 1.0)], (0, -.5, H + .55), 'old_board', seg=10, rot=Q)
    for i in range(3): m.board((1.2 - .0 * i, .32, .13), (0, -2.35 + i * .3, .06 + .11 * i), 'field_stone')
    sack(m, (.95, -1.75, 0), 1.2); sack(m, (1.35, -1.55, 0), 1.1, .5); m.save('tower_mill', reach=1.0)

def mill_sails():
    m = Model()
    for k in range(4):
        M = Matrix.Rotation(k * 1.5708 + .35, 4, 'Y')
        def b(size, p, mat, rot=(0, 0, 0), **q): m.board(size, M @ Vector(p), mat, rot=M @ Euler(rot).to_matrix().to_4x4(), **q)
        b((.1, .1, 3.0), (0, 0, 1.5), 'old_board', cuts=2)
        for i in range(8): b((.72, .03, .035), (.3, -.03, .62 + i * .33), 'old_board', bevel=0)
        for x in (.2, .44, .66): b((.03, .03, 2.45), (x, -.03, 1.77), 'old_board', bevel=0)
        b((.42, .012, 2.3), (.42, -.055, 1.76), 'canvas_white', bevel=0, tone=1.05); b((.42, .012, 2.3), (.42, -.04, 1.76), 'canvas_white', bevel=0, tone=.8)
    m.lathe([(.001, -.2), (.16, -.16), (.18, .1), (.001, .12)], (0, 0, 0), 'iron_dark', seg=12, rot=Q, tone=1.4); m.save('mill_sails', ground=False, ao=.2)

def bakery_house():
    """A half-timbered bakery with a tiled roof, a shop window and a striped awning."""
    m = Model(); W, D, E = 2.1, 1.5, 2.3; g = lambda x: E + 1.75 * (1 - abs(x) / W); T = 'old_board'
    m.board((2 * W + .2, 2 * D + .2, .3), (0, 0, .15), 'field_stone', bevel=.03)
    for y in (-D, D):
        m.add([(-W, y, .3), (W, y, .3), (W, y, E), (0, y, E + 1.75), (-W, y, E)], [(0, 1, 2, 3, 4) if y < 0 else (4, 3, 2, 1, 0)], [[(x, z) for x, z in ((-W, .3), (W, .3), (W, E), (0, E + 1.75), (-W, E))][::1 if y < 0 else -1]], 'plaster', tone=1)
        s = -1 if y < 0 else 1; yy = y + s * .02
        for x in (-W + .06, W - .06): m.board((.15, .1, E - .3), (x, yy, (E + .3) / 2), T)
        for z in (.38, E): m.board((2 * W, .1, .15), (0, yy, z), T, cuts=2)
        for x in (-.7, .7): m.board((.12, .09, g(.7) - E), (x, yy, (g(.7) + E) / 2), T)
        m.board((2 * W * .5, .09, .12), (0, yy, E + .85), T)
        for e in (-1, 1): beam(m, (e * W, yy, E), (0, yy, E + 1.72), .13, T)
    for x in (-W, W):
        s = 1 if x > 0 else -1; m.board((.06, 2 * D, E - .3), (x, 0, (E + .3) / 2), 'plaster', bevel=0, tone=1)
        for y in (-D + .06, 0, D - .06): m.board((.1, .14, E - .3), (x + s * .03, y, (E + .3) / 2), T)
        for z in (.38, 1.3, E): m.board((.1, 2 * D, .13), (x + s * .03, 0, z), T)
    m.board((1.5, .1, 1.05), (-.75, -D - .02, 1.4), 'trim_board'); m.board((1.34, .12, .9), (-.75, -D - .03, 1.4), 'window', bevel=0)
    for x in (-.33, -.75, -1.17): m.board((.04, .14, .9), (x, -D - .03, 1.4), 'trim_board', bevel=0)
    m.board((1.6, .4, .06), (-.75, -D - .2, .86), 'new_board')
    for i in range(6): loaf(m, (-1.4 + i * .26, -D - .22, .95), .26, .07, R.uniform(-.2, .2))
    m.board((.95, .1, 1.95), (1.05, -D - .02, 1.27), 'trim_board'); m.board((.78, .13, 1.8), (1.05, -D - .02, 1.22), 'paint_green', tone=1); m.board((.5, .15, .55), (1.05, -D - .02, 1.7), 'window', bevel=0); m.board((1.1, .5, .16), (1.05, -D - .3, .2), 'field_stone')
    for i in range(7): x = -1.55 + (i + .5) * 1.6 / 7; [m.board((1.6 / 7, .75, .02), (x, -D - .4, 2.12 - .01 * k), 'canvas_ochre' if i % 2 == 0 else 'canvas_white', rot=(.42, 0, 0), bevel=0, tone=1 - .3 * k) for k in (0, 1)]
    m.board((.05, .6, .06), (.35, -D - .3, 2.55), 'iron_dark'); m.lathe([(.12, -.02), (.2, -.02), (.2, .02), (.12, .02), (.12, -.02)], (.35, -D - .5, 2.25), 'crust', seg=14, rot=(0, 1.571, 0))
    ln = math.hypot(W + .35, 1.75 * (W + .35) / W); a = math.atan2(1.75, W); n = 7
    for e in (-1, 1):
        for i in range(n): m.board((ln / n + .06, 2 * D + .8, .05), (e * (W + .35) * (i + .5) / n, 0, E + 1.9 - 1.75 / W * (W + .35) * (i + .5) / n), 'roof_tile', rot=(0, e * (a - .06), 0), bevel=.01, tone=R.uniform(.85, 1.08))
    m.board((.26, 2 * D + .84, .1), (0, 0, E + 1.93), 'roof_tile', tone=.8); m.board((.55, .55, 1.4), (1.1, .55, E + 1.5), 'brick_red', bevel=0, tone=1); m.board((.66, .66, .1), (1.1, .55, E + 2.2), 'field_stone')
    m.save('bakery_house', reach=1.0, ao=.6, floor=.72)   # big flat panels have few corners, all of them tucked behind beams

def round_bale():
    m = Model(); m.lathe([(.001, -.5), (.2, -.51), (.4, -.49), (.56, -.5), (.6, -.46), (.61, 0), (.6, .46), (.56, .5), (.4, .49), (.2, .51), (.001, .5)], (0, 0, .6), 'straw', seg=20, rot=(0, 1.571, 0), noise=.012, tone=1.15)
    for x in (-.25, .25): m.lathe([(.612, -.012), (.618, 0), (.612, .012)], (x, 0, .6), 'rope', seg=20, rot=(0, 1.571, 0))
    m.save('round_bale', reach=.5)

def flour_stack():
    m = Model(); m.board((1.3, .9, .1), (0, 0, .06), 'old_board')
    for i in range(3): sack(m, (-.42 + i * .42, -.2, .11), 1.1, 0, True); sack(m, (-.42 + i * .42, .28, .11), 1.1, math.pi, True)
    for i in range(2): sack(m, (-.21 + i * .42, .03, .31), 1.1, .1, True)
    m.save('flour_stack', reach=.4)

def hat_straw():
    m = Model(); b = len(m.v)
    m.lathe([(.118, -.05), (.2, -.062), (.245, -.05), (.247, -.044), (.2, -.052), (.122, -.038), (.116, .02), (.095, .062), (.05, .075), (.001, .07)], (0, 0, 0), 'straw_hat', seg=22, scale=(.95, 1.12, 1)); m.save('hat_straw', ground=False, ao=0)

BUILD = dict(crate_ore=lambda: crate('crate_ore', f_ore), gold_bars=gold_bars, crown=crown, ore_rock=ore_rock, rubble=rubble, pick=pick, smelter=smelter, jewel_bench=jewel_bench, chest_bench=chest_bench,
    mine_cart=mine_cart, mine_portal=mine_portal, headframe=headframe, water_tower=water_tower, ore_heap=ore_heap, fence_mine=fence_mine, hat_lamp=hat_lamp,
    stall_mine=lambda: stall_farm('stall_mine', ('canvas_brown', 'canvas_white')), stall_mill=lambda: stall_farm('stall_mill', ('canvas_ochre', 'canvas_white')),
    wheat_sheaf=wheat_sheaf, sacks_flour=sacks_flour, crate_bread=lambda: crate('crate_bread', f_bread), wheat_patch=wheat_patch, wheat_field=wheat_field, stubble=stubble, scythe=scythe,
    millstones=millstones, mill_runner=mill_runner, bread_oven=bread_oven, cake_table=cake_table, tower_mill=tower_mill, mill_sails=mill_sails, bakery_house=bakery_house, round_bale=round_bale, flour_stack=flour_stack, hat_straw=hat_straw)
if __name__ == '__main__': build(BUILD)
