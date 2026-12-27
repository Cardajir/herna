"""Models of the fishing harbour and the sawmill of Farm Rush, made with the tools of farm_models.py.
Usage: work_models.py outdir [name ...]   (Blender's bpy module)"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import farm_models as F
from farm_models import Model, R, ball, beam, boards_wall, build, crate, limb, stall_farm
from mathutils import Euler, Matrix, Vector

F.MATS.update({
    'canvas_blue': ((.05, .16, .34), .9, 0), 'canvas_green': ((.05, .2, .09), .9, 0), 'canvas_sail': ((.62, .55, .42), .9, 0),
    'fish_skin': ((.52, .57, .62), .28, 0), 'fish_fin': ((.20, .25, .30), .4, 0), 'fish_eye': ((.02, .02, .02), .2, 0), 'fish_smoked': ((.52, .24, .055), .38, 0),
    'salmon': ((.78, .27, .15), .4, 0), 'salmon_fat': ((.86, .55, .42), .4, 0), 'ice': ((.72, .80, .86), .18, 0), 'lemon': ((.80, .62, .06), .5, 0), 'steel': ((.50, .52, .55), .3, 0),
    'can_metal': ((.60, .61, .62), .28, 0), 'can_blue': ((.03, .17, .38), .45, 0), 'can_red': ((.50, .05, .04), .45, 0), 'can_paper': ((.72, .68, .58), .6, 0),
    'hull_white': ((.66, .68, .68), .4, 0), 'hull_blue': ((.03, .13, .26), .4, 0), 'hull_red': ((.36, .05, .03), .5, 0), 'pier_pole': ((.24, .19, .14), .95, 0), 'pier_wet': ((.07, .065, .05), .5, 0),
    'net': ((.10, .22, .20), .95, 0), 'float_orange': ((.75, .22, .03), .5, 0), 'light_glass': ((.9, .8, .45), .2, 0), 'coat_yellow': ((.72, .46, .03), .4, 0), 'hard_orange': ((.75, .24, .02), .3, 0),
    'log_bark': ((.27, .19, .13), .95, 0), 'log_end': ((.66, .47, .27), .9, 0), 'plank_new': ((.70, .50, .29), .85, 0), 'sawdust': ((.68, .48, .26), 1, 0),
    'bird_red': ((.50, .06, .04), .6, 0), 'bird_blue': ((.06, .22, .40), .6, 0), 'bird_green': ((.10, .28, .08), .6, 0), 'machine_green': ((.05, .19, .12), .45, 0), 'smoke_black': ((.025, .02, .018), 1, 0)})
Q = (math.pi / 2, 0, 0)

# ------------------------------------------------------------------ parts
def fish(m, at, ln, rot=(0, 0, 0), smoked=False, seg=10):
    """A fish swimming towards -y; dark back, silver belly. rot turns it around its middle."""
    M = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4(); skin = 'fish_smoked' if smoked else 'fish_skin'; fin = 'fish_smoked' if smoked else 'fish_fin'
    prof = [(.001, -.5), (.045, -.46), (.085, -.38), (.112, -.24), (.115, -.08), (.095, .08), (.06, .22), (.028, .33), (.022, .37)]
    b = len(m.v); m.lathe([(r * ln, z * ln) for r, z in prof], (0, 0, 0), skin, seg=seg, rot=(-math.pi / 2, 0, 0), scale=(.62, 1.05, 1))
    for i in range(b, len(m.v)):
        h = m.v[i].z / (.115 * ln); m.tone[i] = (.95 - .35 * h) if smoked else (1.12 if h < .05 else 1.0 - .72 * min(1, h * 1.4))
        m.v[i] = M @ m.v[i]
        if i in m.n: m.n[i] = M.to_3x3() @ m.n[i]
    def tri(pts, k=.8):
        v = [M @ Vector((x * ln, y * ln, z * ln)) for x, y, z in pts]; n = len(v)
        for f in (tuple(range(n)), tuple(reversed(range(n)))): m.add(v, [f], [[(p[1], p[2]) for p in [pts[i] for i in f]]], fin, tone=k)
    tri([(0, .34, .02), (0, .52, .15), (0, .46, .0), (0, .52, -.14), (0, .34, -.02)]); tri([(0, -.12, .11), (0, .02, .19), (0, .12, .08)]); tri([(0, .1, -.08), (0, .2, -.13), (0, .22, -.05)])
    for e in (-1, 1):
        tri([(e * .06, -.2, -.03), (e * .13, -.08, -.08), (e * .06, -.12, -.06)])
        m.lathe(ball(.019 * ln, 4), M @ Vector((e * .042 * ln, -.4 * ln, .028 * ln)), 'fish_eye', seg=6)

def log(m, a, b, r, seg=11, rings=5):
    a, b = Vector(a), Vector(b); d = b - a; q = d.to_track_quat('Z', 'Y').to_euler(); L = d.length
    m.lathe([(r, 0), (r * 1.02, L * .33), (r * .98, L * .66), (r, L)], a, 'log_bark', seg=seg, rot=q, noise=.05, tone=R.uniform(.85, 1.15))
    u = d.normalized(); cut = [1.0, .84, .62, .4, .2, .001] if rings == 5 else [1.0, .8, .001]
    for p, s in ((a, -1), (b, 1)):   # cut faces with year rings
        qe = (u * s).to_track_quat('Z', 'Y').to_euler()
        for k in range(len(cut) - 1): m.lathe([(r * cut[k], .003), (r * cut[k + 1], .004)], p, 'log_end', seg=seg, rot=qe, tone=(.55, .98, .84, 1.02, .8)[k])

def rope(m, pts, r=.02, mat='rope'):
    for a, b in zip(pts, pts[1:]): beam(m, a, b, r * 1.8, mat, 1)

def sag(a, b, drop, n=5):
    a, b = Vector(a), Vector(b); return [a.lerp(b, i / n) - Vector((0, 0, drop * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]

def pile_of(m, x, y, r, h, mat='sawdust', seg=18):
    m.lathe([(r, 0), (r * .8, h * .3), (r * .45, h * .72), (r * .15, h * .96), (.001, h)], (x, y, 0), mat, seg=seg, noise=.09)

def loft(m, rings, mat, tone=1, flip=False, vs=1):
    """Smooth skin over rings of points (all the same length)."""
    n = len(rings[0]); v = [Vector(p) for r in rings for p in r]; f = []
    for i in range(len(rings) - 1):
        for j in range(n - 1):
            q = (i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j); f.append(q[::-1] if flip else q)
    ns = [Vector() for _ in v]
    for q in f:
        k = (v[q[2]] - v[q[0]]).cross(v[q[3]] - v[q[1]])
        for i in q: ns[i] += k
    m.add(v, f, [[(v[i].y, v[i].z * vs + v[i].x) for i in q] for q in f], mat, [k if k.length > 1e-9 else Vector((0, 0, 1)) for k in ns], tone)

# ------------------------------------------------------------------ goods
def f_fish(m, W, D):
    m.board((2 * W - .05, 2 * D - .05, .02), (0, 0, .19), 'ice', bevel=0, tone=1)
    for i in range(16): s = R.uniform(.04, .07); m.board((s, s, s), (R.uniform(-.31, .31), R.uniform(-.21, .21), .205), 'ice', rot=(R.random() * 3, R.random() * 3, 0), bevel=0, tone=R.uniform(.85, 1.1))
    for i in range(5): fish(m, (-.26 + i * .13, R.uniform(-.02, .02), .27), .52, (R.uniform(-.06, .06), 1.35 + R.uniform(-.1, .1), R.uniform(-.1, .1) + (math.pi if i % 2 else 0)), seg=7)
    fish(m, (.02, -.03, .345), .5, (0, 1.4, 1.1), seg=7)

def tray_fillet():
    m = Model(); m.board((.74, .54, .03), (0, 0, .02), 'can_paper', bevel=.01, tone=1.15)
    for y in (-.265, .265): m.board((.74, .025, .09), (0, y, .055), 'can_paper', tone=1.15)
    for x in (-.365, .365): m.board((.025, .54, .09), (x, 0, .055), 'can_paper', tone=1.15)
    for i in range(12): s = R.uniform(.04, .06); m.board((s, s, s), (R.uniform(-.32, .32), R.uniform(-.22, .22), .05), 'ice', rot=(R.random() * 3, R.random() * 3, 0), bevel=0)
    for i in range(6):
        x, y, z = (-.235 + (i % 3) * .235, -.12 + (i // 3) * .24, .1); a = R.uniform(-.12, .12); M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(a, 4, 'Z')
        rows = []
        for t in range(7):   # thick at the head end, thin at the tail
            u = t / 6; w = .098 * (1 - .45 * u * u); h = .075 * (1 - .6 * u); yy = -.11 + .22 * u
            rows.append([M @ Vector((w * c, yy, h * s)) for c, s in ((-1, -.35), (-.92, .45), (-.45, .95), (0, 1.0), (.45, .9), (.92, .4), (1, -.35))])
        for t in range(6): loft(m, rows[t:t + 2], 'salmon', 1.0)
        for e, r_ in ((0, rows[0]), (1, rows[-1])): m.add(r_, [tuple(range(7)) if e else tuple(reversed(range(7)))], [[(0, 0)] * 7], 'salmon', tone=.9)
        for t in range(5):
            u = (t + .7) / 6; w = .08 * (1 - .4 * u * u); h = .078 * (1 - .6 * u)
            for e in (-1, 1): m.board((w * .95, .009, .008), M @ Vector((e * w * .5, -.11 + .22 * u + .012, h * .98 - .004)), 'salmon_fat', rot=(0, e * .25, a + e * .45), bevel=0)
    m.save('tray_fillet', reach=.15, ao=.6, floor=.5)

def board_smoked():
    m = Model(); m.board((.72, .54, .035), (0, 0, .02), 'old_board', bevel=.012, tone=1.1)
    for i in range(4): fish(m, (-.24 + i * .16, R.uniform(-.015, .015), .092), .56, (0, 1.45, R.uniform(-.05, .05)), smoked=True)
    for i in range(3): m.lathe([(.001, .0), (.05, .004), (.055, .012), (.05, .02), (.001, .022)], (-.16 + i * .16, -.03 + i * .04, .15), 'lemon', seg=12, rot=(.3, .2, 0))
    for i in range(7): m.leaf('frond', (-.3 + i * .1, .1, .1), R.random() * 6, .4, .15, .08, tone=1.05)
    m.save('board_smoked', reach=.2, ao=.7, floor=.45)

def tin(m, x, y, z, mat, a=0):
    s = (1.45, 1, 1)
    m.lathe([(.001, 0), (.118, 0), (.124, .008), (.118, .016)], (x, y, z), 'can_metal', seg=12, rot=(0, 0, a), scale=s)
    m.lathe([(.118, .012), (.118, .078)], (x, y, z), mat, seg=12, rot=(0, 0, a), scale=s); m.lathe([(.118, .076), (.125, .084), (.12, .092), (.108, .086), (.001, .086)], (x, y, z), 'can_metal', seg=12, rot=(0, 0, a), scale=s)
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(a, 4, 'Z'); m.board((.17, .1, .004), M @ Vector((0, 0, .09)), 'can_paper', rot=(0, 0, a), bevel=0, tone=1); fish(m, M @ Vector((0, 0, .096)), .13, (0, 1.571, a + 1.571), seg=5)

def tins():
    m = Model()
    for i, (x, y, z) in enumerate(((-.18, -.13, 0), (.18, -.13, 0), (-.18, .13, 0), (.18, .13, 0), (-.17, -.12, .094), (.18, .12, .094), (0, 0, .188))): tin(m, x, y, z, ('can_blue', 'can_red')[i % 2], R.uniform(-.12, .12))
    m.save('tins', reach=.2, ao=.6, floor=.5)

def bundle_logs():
    m = Model()
    for x, z in ((-.17, .1), (.17, .1), (0, .28)): log(m, (x, -.33 + R.uniform(-.02, .02), z), (x + R.uniform(-.02, .02), .33, z), .115, 9)
    for y in (-.17, .17):
        ring = [(-.29, y, .08), (-.24, y, .2), (-.08, y, .4), (.08, y, .4), (.24, y, .2), (.29, y, .08)]; rope(m, ring, .014)
    m.save('bundle_logs', reach=.2, ao=.7, floor=.4)

def stack_planks():
    m = Model()
    for k in range(3):
        for i in range(4): m.board((.135, .74 + R.uniform(-.02, .02), .05), (-.21 + i * .14 + R.uniform(-.004, .004), R.uniform(-.01, .01), .035 + k * .085), 'plank_new', bevel=.006, tone=R.uniform(.85, 1.12))
        if k < 2:
            for y in (-.25, .25): m.board((.56, .04, .03), (0, y, .077 + k * .085), 'old_board', bevel=0)
    for y in (-.13, .13): rope(m, [(-.29, y, .01), (-.29, y, .24), (.29, y, .24), (.29, y, .01)], .01)
    m.save('stack_planks', reach=.2, ao=.7, floor=.4)

def chair_parts(m, at=(0, 0, 0), a=0):
    M = Matrix.Translation(at) @ Matrix.Rotation(a, 4, 'Z')
    def b(size, p, mat='plank_new', rot=(0, 0, 0), **k): m.board(size, (M @ Vector(p)), mat, rot=M.to_3x3().to_4x4() @ Euler(rot).to_matrix().to_4x4(), **k)
    for x in (-.22, .22): b((.06, .06, .34), (x, -.2, .17)); b((.06, .06, .72), (x, .22, .36), rot=(-.06, 0, 0))
    for i in range(4): b((.125, .5, .035), (-.195 + i * .13, 0, .36))
    for z in (.5, .63): b((.46, .03, .09), (0, .235 + (z - .5) * .06, z), 'bird_green')
    for y in (-.2, .2): b((.42, .03, .05), (0, y, .15))

def chair():
    m = Model(); chair_parts(m); m.save('chair', reach=.25, ao=.7, floor=.4)

def birdhouse_parts(m, at, a, roof, s=1.0):
    M = Matrix.Translation(at) @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Scale(s, 4)
    def b(size, p, mat, rot=(0, 0, 0), **k): m.board([q * s for q in size], (M @ Vector(p)), mat, rot=Matrix.Rotation(a, 4, 'Z') @ Euler(rot).to_matrix().to_4x4(), **k)
    b((.42, .36, .03), (0, 0, .02), 'old_board'); g = lambda x: .3 + .2 - abs(x) * .95
    for y in (-.14, .14):
        for i in range(5): x = -.13 + i * .065; h = g(x); b((.063, .025, h), (x, y, .03 + h / 2), 'plank_new', bevel=.003)
    for x in (-.155, .155): b((.025, .28, .32), (x, 0, .19), 'plank_new')
    for e in (-1, 1): b((.31, .42, .03), (e * .115, 0, .455), roof, (0, e * .76, 0))
    m.lathe([(.05 * s, 0), (.001, .002)], M @ Vector((0, -.156, .3)), 'dark', seg=14, rot=(1.571, 0, a)); q = M @ Vector((0, -.19, .19)); m.lathe([(.012 * s, 0), (.012 * s, .08 * s)], q, 'old_board', seg=6, rot=(-1.571, 0, a))

def birdhouse():
    m = Model(); birdhouse_parts(m, (0, 0, 0), 0, 'bird_red'); m.save('birdhouse', reach=.2, ao=.6, floor=.45)

# ------------------------------------------------------------------ harbour
def fence_harbor():
    m = Model()
    for x in (-.7,):
        m.lathe([(.1, -1.3), (.1, -.12), (.075, -.1), (.075, .92), (.085, .93), (.085, .97), (.06, 1.0), (.001, 1.01)], (x, 0, 0), 'pier_pole', seg=9, noise=.03); m.lathe([(.082, .8), (.095, .815), (.095, .865), (.082, .88)], (x, 0, 0), 'rope', seg=9)
        m.lathe([(.08, .44), (.092, .455), (.092, .495), (.08, .51)], (x, 0, 0), 'rope', seg=9)
    m.lathe([(.108, -1.3), (.112, -.4), (.09, -.37)], (-.7, 0, 0), 'pier_wet', seg=9, noise=.04); m.board((1.42, .1, .24), (0, 0, -.13), 'pier_pole', cuts=2)
    rope(m, sag((-.7, -.0, .84), (.7, 0, .84), .13), .022); rope(m, sag((-.7, 0, .47), (.7, 0, .47), .1), .022)
    m.save('fence_harbor', ground=False, reach=.3, ao=.6)

def pier_pole():
    m = Model(); m.lathe([(.13, -1.2), (.135, -.36), (.13, -.34), (.13, .36), (.12, .4), (.001, .42)], (0, 0, 0), 'pier_pole', seg=11, noise=.04)
    m.lathe([(.142, -1.2), (.146, -.42), (.12, -.38)], (0, 0, 0), 'pier_wet', seg=11, noise=.05)
    for z in (.12, .165, .21): m.lathe([(.13, 0), (.158, .02), (.13, .04)], (0, 0, z), 'rope', seg=11)
    m.save('pier_pole', ground=False, ao=.4)

def pen_edge():
    m = Model(); m.board((3.62, .24, .07), (0, -.06, .03), 'grey_board', cuts=4, bevel=.015, tone=1); m.board((3.4, .09, .5), (0, .06, -.28), 'pier_pole', cuts=3)
    m.save('pen_edge', ground=False, ao=0)

def hull(m, L, B, H, mat, inner, wl=.35, stripe=None):
    """Open hull, bow towards -x, keel at z=0."""
    N = 12; out = []; inn = []
    for i in range(N + 1):
        t = i / N; x = -L / 2 + L * t; w = B / 2 * (math.sin(math.pi * min(1, .06 + t * .62) ** .8) ** .75 if t < .75 else 1 - .16 * ((t - .75) / .25) ** 2)
        w = B / 2 * max(.02, min(1, 1.55 * t ** .62)) * (1 - .22 * max(0, (t - .6) / .4) ** 2); top = H * (1 + .32 * (1 - t) ** 2.4 + .06 * t); k = H * .5 * (1 - t) ** 5
        prof = [(0, k), (.45, k + .04 * H), (.78, k + .22 * H), (.94, .55 * H + k * .4), (1.0, top)]
        out.append([(x - .12 * L * (1 - t) ** 3 * (z / H), -w * q, z) for q, z in reversed(prof)] + [(x - .12 * L * (1 - t) ** 3 * (z / H), w * q, z) for q, z in prof[1:]])
        w2 = max(.01, w - .05); inn.append([(x - .12 * L * (1 - t) ** 3 * (z / H) * .9, s * w2 * q, max(z, wl * H)) for s, q, z in [(-1, *p) for p in reversed(prof)] + [(1, *p) for p in prof[1:]]])
    loft(m, out, mat); loft(m, inn, inner, .8, flip=True)
    for s in (0, -1): rope(m, [Vector(r[s]) + Vector((0, 0, .015)) for r in out], .04, 'old_board')
    if stripe:
        for s in (1, -2): rope(m, [Vector(r[s]).lerp(Vector(r[s - 1 if s > 0 else s + 1]), .55) + Vector((0, (-1 if s > 0 else 1) * .012, 0)) for r in out], .035, stripe)
    tr = out[-1]; m.add(tr, [tuple(reversed(range(len(tr))))], [[(p[1], p[2]) for p in reversed(tr)]], mat, tone=.95); it = inn[-1]; m.add(it, [tuple(range(len(it)))], [[(p[1], p[2]) for p in it]], inner, tone=.7)
    return out

def rowboat():
    m = Model(); hull(m, 2.9, 1.2, .5, 'hull_blue', 'old_board', .22, 'hull_white')
    for x in (-.5, .25, .95): m.board((.22, 1.02, .04), (x, 0, .36), 'new_board')
    for e in (-1, 1): beam(m, (-.6, e * .3, .42), (1.25, e * .42, .47), .045, 'new_board'); m.board((.4, .13, .025), (-.75, e * .29, .42), 'new_board')
    for k in range(3): m.lathe([(.12 + k * .012, 0), (.15 + k * .01, .02), (.12, .04)], (-.95, 0, .2 + k * .035), 'rope', seg=14)
    m.save('rowboat', ground=False, reach=.5)

def fishing_boat():
    m = Model(); hull(m, 6.0, 2.1, .95, 'hull_white', 'old_board', .45, 'hull_blue')
    # wheelhouse
    x0, w, h = .9, 1.25, 1.35; z0 = .43
    for e in (-1, 1): m.board((1.4, .05, .7), (x0, e * w / 2, z0 + .35), 'hull_white', tone=1); m.board((1.4, .05, .16), (x0, e * w / 2, z0 + h - .02), 'hull_white', tone=1); m.board((1.2, .03, .46), (x0, e * w / 2, z0 + .95), 'dark', tone=1.5)
    for s in (-1, 1): m.board((.05, w, .7), (x0 + s * .7, 0, z0 + .35), 'hull_white', tone=1); m.board((.05, w, .16), (x0 + s * .7, 0, z0 + h - .02), 'hull_white', tone=1); m.board((.03, w - .1, .46), (x0 + s * .7, 0, z0 + .95), 'dark', tone=1.5)
    for s in (-1, 1):
        for e in (-1, 1): m.board((.09, .09, h), (x0 + s * .69, e * (w / 2 - .01), z0 + h / 2), 'hull_white', tone=1)
        m.board((.06, .07, .5), (x0 + s * .7, 0, z0 + .95), 'hull_white')
    m.board((1.75, w + .3, .07), (x0, 0, z0 + h + .1), 'hull_blue', bevel=.03, tone=1); m.board((.3, .3, .16), (x0 + .2, 0, z0 + h + .2), 'hull_white')
    # mast, boom, lights, net drum, crates, floats
    beam(m, (-.35, 0, .4), (-.35, 0, 3.6), .09, 'old_board'); beam(m, (-.35, 0, 1.5), (-2.1, 0, 2.6), .06, 'old_board')
    rope(m, [(-.35, 0, 3.5), (-2.1, 0, 2.6), (-3.2, 0, 1.35)], .01); rope(m, [(-.35, 0, 3.5), (2.7, 0, 1.0)], .01)
    for e in (-1, 1): rope(m, [(-.35, 0, 3.3), (-.1, e * .95, 1.0)], .01)
    m.lathe([(.3, -.45), (.12, -.43), (.12, .43), (.3, .45)], (2.1, 0, .85), 'steel', seg=16, rot=Q); m.lathe([(.12, -.42), (.25, -.36), (.27, 0), (.25, .36), (.12, .42)], (2.1, 0, .85), 'net', seg=16, rot=Q, noise=.05)
    for i, (x, y) in enumerate(((-1.2, .35), (-1.2, -.35), (-1.75, .1))): m.board((.5, .4, .28), (x, y, .57), ('bird_blue', 'float_orange', 'bird_blue')[i], bevel=.02); m.board((.44, .34, .03), (x, y, .71), 'ice')
    for e in (-1, 1):
        for x in (-1.6, -.2, 1.4): m.lathe(ball(.12, 6, 1.35), (x, e * 1.09, .72), 'float_orange', seg=10)
    m.save('fishing_boat', ground=False, reach=.7)

def boathouse():
    m = Model(); W, D = 1.75, 1.5; g = lambda x: 3.55 - .82 * abs(x)
    m.board((2 * W + .5, 2 * D + .9, .14), (0, -.2, .1), 'grey_board', tone=1)
    for y in (-D, D): boards_wall(m, -W, W, g, y, 'barn_board', .2, holes=[(-.62, .62, .2, 2.05)] if y < 0 else (), z0=.18)
    for x in (-W, W):
        for i in range(15): y = -D + (i + .5) * 2 * D / 15; m.board((.05, 2 * D / 15 - .01, 1.92), (x, y, 1.14), 'barn_board', bevel=.008, cuts=2)
    m.board((1.3, .04, 1.95), (0, -D + .1, 1.12), 'dark', tone=1, bevel=0)
    for e in (-1, 1):   # doors standing open
        M = Matrix.Translation((e * .64, -D - .04, 0)) @ Matrix.Rotation(e * -.55, 4, 'Z')
        for i in range(3): m.board((.2, .045, 1.85), M @ Vector((e * (.11 + i * .2), 0, 1.13)), 'barn_board', rot=M.to_3x3().to_4x4(), tone=.8)
        for z in (.4, 1.85): m.board((.6, .04, .1), M @ Vector((e * .31, -.035, z)), 'trim_board', rot=M.to_3x3().to_4x4())
        m.board((.12, .1, 1.95), (e * W, -D - .02, 1.12), 'trim_board'); m.board((.12, .1, 1.95), (e * W, D, 1.12), 'trim_board'); m.board((.11, .08, 2.0), (e * .68, -D - .04, 1.15), 'trim_board')
        ln = 2.62; a = math.atan(.82)
        for i in range(6): m.board((ln, .62, .045), (e * .98, -D - .22 + i * .69, 2.82), 'tin_roof', rot=(0, e * a, 0), bevel=.005, tone=R.uniform(.55, .7))
        for y in (-D - .5, D + .5): m.board((ln, .06, .17), (e * .98, y, 2.76), 'trim_board', rot=(0, e * a, 0))
    m.board((1.48, .08, .12), (0, -D - .04, 2.18), 'trim_board'); m.board((.3, 2 * D + 1.1, .05), (0, 0, 3.66), 'tin_roof', tone=.6)
    m.lathe([(.2, 0), (.27, .05), (.34, 0), (.27, -.05), (.2, 0)], (0, -D - .09, 2.72), 'float_orange', seg=18, rot=Q)
    for x in (-1.35, 1.3): m.lathe(ball(.13, 6, 1.2), (x, -D - .12, 1.5 + x * .1), ('float_orange', 'hull_white')[x > 0], seg=10); rope(m, [(x, -D - .1, 1.6), (x, -D - .06, 2.0)], .01)
    m.save('boathouse', reach=1.0)

def lighthouse():
    m = Model()
    for i in range(16): a = i * 2.4; r = .5 + 1.5 * math.sqrt(i / 16); m.lathe(ball(R.uniform(.5, .95), 6, .7), (r * math.cos(a), r * math.sin(a), .05), 'field_stone', seg=8, noise=.14, rot=(R.random(), R.random(), 0), tone=R.uniform(.45, .75))
    H = 6.2; rad = lambda z: 1.0 - .42 * z / H; n = 5
    for i in range(n): z0, z1 = .5 + H * i / n, .5 + H * (i + 1) / n; m.lathe([(rad(z0 - .5), z0), (rad(z1 - .5), z1)], (0, 0, 0), 'hull_red' if i % 2 else 'hull_white', seg=24, tone=1.2 if i % 2 else 1.05)
    m.lathe([(.58, 0), (.9, .12), (.92, .2), (.001, .21)], (0, 0, .5 + H), 'hull_white', seg=24)
    for i in range(14): a = i * 6.2832 / 14; beam(m, (.88 * math.cos(a), .88 * math.sin(a), H + .7), (.88 * math.cos(a), .88 * math.sin(a), H + 1.15), .03, 'iron_dark')
    m.lathe([(.88, 0), (.91, .02), (.88, .04)], (0, 0, H + 1.13), 'iron_dark', seg=24); m.lathe([(.42, 0), (.42, .85)], (0, 0, H + .7), 'light_glass', seg=12)
    for i in range(6): a = i * 1.0472; beam(m, (.45 * math.cos(a), .45 * math.sin(a), H + .7), (.45 * math.cos(a), .45 * math.sin(a), H + 1.6), .04, 'iron_dark')
    m.lathe([(.62, 0), (.5, .12), (.2, .42), (.06, .5), (.06, .62), (.001, .64)], (0, 0, H + 1.55), 'hull_red', seg=20, tone=1.2)
    for z in (1.6, 3.4, 5.2): m.board((.26, .1, .42), (0, -rad(z - .5) + .02, z), 'dark', tone=1)
    m.board((.6, .14, 1.2), (0, -.98, 1.05), 'old_board')
    m.save('lighthouse', ground=False, reach=.8)

def net_rack():
    m = Model()
    for x in (-1.2, 1.2): log(m, (x, 0, 0), (x, 0, 1.75), .06, 8)
    log(m, (-1.35, 0, 1.7), (1.35, 0, 1.7), .045, 8)
    n = 15; P = lambda i, j: Vector((-1.1 + 2.2 * i / n, -.06 - .07 * math.sin(i * 1.7) * j / 7 - .12 * j / 7, 1.68 - (1.2 + .16 * math.sin(i * .9)) * j / 7))
    for j in range(7):
        for i in range(n):
            if (i + j) % 2 == 0:
                if i < n: beam(m, P(i, j), P(min(n, i + 1), j + 1), .013, 'net', 1.3)
            else: beam(m, P(min(n, i + 1), j), P(i, j + 1), .013, 'net', 1.3)
    for i in range(0, n + 1, 3): m.lathe(ball(.065, 5), P(i, 0) + Vector((0, -.03, .03)), 'float_orange', seg=8)
    for i in range(3): m.lathe(ball(.14, 6), (-.5 + i * .27, -.3 + .06 * i, .13), ('float_orange', 'hull_white', 'bird_blue')[i], seg=10)
    m.save('net_rack', reach=.4, ao=.5)

def lobster_pot():
    m = Model()
    def pot(M):
        m.board((.8, .5, .03), M @ Vector((0, 0, .02)), 'old_board', rot=M.to_3x3().to_4x4())
        for x in (-.38, 0, .38):
            pts = [M @ Vector((x, .24 * math.cos(math.pi * k / 7), .03 + .4 * math.sin(math.pi * k / 7))) for k in range(8)]; rope(m, pts, .016, 'new_board')
        for k in range(8): a = math.pi * k / 7; m.board((.82, .045, .014), M @ Vector((0, .25 * math.cos(a), .03 + .415 * math.sin(a))), 'old_board', rot=M.to_3x3().to_4x4() @ Matrix.Rotation(a - math.pi / 2, 4, 'X'), bevel=0)
        for x in (-.37, .37):
            for k in range(5): m.board((.01, .012, .36), M @ Vector((x, -.16 + k * .08, .2)), 'net', rot=M.to_3x3().to_4x4(), bevel=0)
    pot(Matrix.Translation((-.1, .25, 0))); pot(Matrix.Translation((.05, -.32, 0)) @ Matrix.Rotation(.2, 4, 'Z')); pot(Matrix.Translation((0, 0, .43)) @ Matrix.Rotation(-.12, 4, 'Z'))
    m.lathe(ball(.12, 6, 1.3), (.6, -.3, .14), 'float_orange', seg=10)
    m.save('lobster_pot', reach=.4)

def fillet_table():
    """Cleaning bench: steel top with a tub of ice and fish, a cutting board, a knife and a tap; a blue canvas roof."""
    m = Model()
    for x in (-1.05, 1.05):
        for y in (-.38, .38): m.board((.09, .09, .82), (x, y, .41), 'old_board')
    m.board((2.1, .75, .05), (0, 0, .22), 'old_board', cuts=2); m.board((2.35, .95, .07), (0, 0, .86), 'steel', bevel=.015, tone=1.1); m.board((2.35, .05, .24), (0, .46, .98), 'steel', tone=1.05)
    m.board((.72, .6, .2), (-.68, 0, .98), 'bird_blue', bevel=.03); m.board((.62, .5, .03), (-.68, 0, 1.08), 'ice')
    for i in range(4): fish(m, (-.86 + i * .12, R.uniform(-.03, .03), 1.14), .5, (0, 1.4, R.uniform(-.2, .2)))
    m.board((.8, .52, .04), (.12, -.05, .915), 'plank_new'); fish(m, (.02, -.05, .99), .55, (0, 1.5, 1.45))
    for i in range(2): m.board((.3, .11, .04), (.78, -.18 + i * .24, .92), 'salmon', bevel=.015); m.board((.3, .02, .043), (.78, -.18 + i * .24, .922), 'salmon_fat', bevel=0)
    m.board((.26, .035, .006), (.3, -.24, .945), 'steel', rot=(0, 0, .4)); m.board((.13, .035, .025), (.48, -.165, .95), 'dark', rot=(0, 0, .4), tone=2)
    for x in (-1.12, 1.12): beam(m, (x, .5, 0), (x, .5, 2.35), .08, 'old_board'); beam(m, (x, .5, 2.1), (x, -.45, 2.05), .06, 'old_board')
    S = 7
    for i in range(S):
        x = -1.2 + (i + .5) * 2.4 / S; M = Matrix.Rotation(-.12, 4, 'X')
        for k, tn in ((0, 1), (1, .9)): m.board((2.4 / S, .55, .025), (x, .3 - k * .54, 2.3 - k * .085 - .02 * k), 'canvas_blue' if i % 2 == 0 else 'canvas_white', rot=(.16 + .08 * k, 0, 0), bevel=0, tone=tn)
    m.board((.5, .38, .3), (.7, 0, .4), 'new_board', bevel=.01)
    m.save('fillet_table', reach=.5)

def smokehouse():
    """A tall narrow smoking hut, front open, with rows of golden fish over the embers."""
    m = Model(); W, D = .8, .6; g = lambda x: 2.65 - .7 * abs(x)
    m.board((2 * W + .25, 2 * D + .3, .16), (0, 0, .08), 'field_stone', bevel=.03)
    boards_wall(m, -W, W, g, D, 'old_board', .16, z0=.15)
    for x in (-W, W):
        for i in range(7): m.board((.05, 2 * D / 7 - .008, 1.9), (x, -D + (i + .5) * 2 * D / 7, 1.1), 'old_board', bevel=.006, cuts=2)
    for i in range(10):
        x = -W + (i + .5) * .16; h = g(x) - 2.0
        if h > .02: m.board((.15, .05, h), (x, -D, 2.0 + h / 2), 'old_board')
    m.board((2 * W, .07, .12), (0, -D - .02, 2.02), 'new_board'); m.board((2 * W - .06, .03, 1.85), (0, D - .06, 1.08), 'smoke_black', bevel=0, tone=1)
    for z in (1.1, 1.78):
        for y in (-.32, .05): m.lathe([(.016, -W), (.016, W)], (0, y, z), 'iron_dark', seg=6, rot=(0, 1.571, 0))
        for i in range(6): fish(m, (-.6 + i * .24, -.32, z - .29), .5, (-1.571, 0, 1.571 + R.uniform(-.2, .2)), smoked=True)
    m.board((1.3, .7, .12), (0, 0, .22), 'iron_dark')
    for i in range(18): m.board((R.uniform(.12, .3), .07, .07), (R.uniform(-.5, .5), R.uniform(-.28, .2), .32), 'smoke_black' if i % 3 else 'float_orange', rot=(0, R.uniform(-.3, .3), R.random() * 3), tone=1.2)
    for e in (-1, 1):
        for i in range(3): m.board((1.15, .55, .04), (e * .49, -.55 + i * .55, 2.45), 'tin_red', rot=(0, e * .611, 0), bevel=.004)
    m.board((.2, 1.66, .05), (0, 0, 2.8), 'tin_red'); m.lathe([(.12, 0), (.12, .75), (.18, .77), (.18, .8), (.05, .9), (.001, .91)], (.32, .15, 2.45), 'iron_dark', seg=12)
    for i in range(6): log(m, (W + .22 + (i % 3) * .001, -.45 + .19 * (i % 4) + .09 * (i // 4), .1 + .17 * (i // 4)), (W + .62, -.45 + .19 * (i % 4) + .09 * (i // 4), .1 + .17 * (i // 4)), .085, 8)
    m.save('smokehouse', reach=.6)

def cannery():
    """A canning press with a short roller belt full of tins."""
    m = Model()
    for x in (-.95, .95):
        for y in (-.24, .24): m.board((.07, .07, .62), (x, y, .31), 'machine_green')
    for y in (-.3, .3): m.board((2.2, .05, .13), (0, y, .64), 'machine_green', tone=1)
    for i in range(13): m.lathe([(.045, -.28), (.045, .28)], (-1.0 + i * .167, 0, .65), 'steel', seg=8, rot=Q)
    for i in range(5): tin(m, -.92 + i * .46 - (.1 if i > 2 else 0), 0, .7, ('can_blue', 'can_red')[i % 2])
    for y in (-.36, .36): m.board((.16, .1, 1.7), (.05, y, .85), 'machine_green', tone=1)
    m.board((.5, .9, .34), (.05, 0, 1.75), 'machine_green', bevel=.05, tone=1.05); m.lathe([(.06, 0), (.06, .42)], (.05, 0, 1.2), 'steel', seg=10); m.lathe([(.17, 0), (.17, .07)], (.05, 0, 1.14), 'steel', seg=16)
    m.lathe([(.27, -.03), (.31, 0), (.27, .03), (.24, 0), (.27, -.03)], (.05, -.52, 1.75), 'can_red', seg=20, rot=Q)
    for k in range(2): m.board((.54, .03, .04), (.05, -.52, 1.75), 'can_red', rot=(0, k * 1.571 + .5, 0))
    m.board((.55, .5, .36), (-1.35, .1, .18), 'new_board', bevel=.01)
    m.save('cannery', reach=.4)

def fish_one():
    m = Model(); fish(m, (0, 0, 0), .5, seg=9); m.save('fish_one', ground=False, ao=0)

def rod():
    """Fishing rod along +z (Blender), grip at the origin."""
    m = Model(); m.lathe([(.001, -.32), (.02, -.31), (.018, .22), (.012, .24)], (0, 0, 0), 'old_board', seg=7, tone=.7); m.lathe([(.011, .22), (.008, 1.2), (.004, 2.2), (.001, 2.21)], (0, 0, 0), 'iron_dark', seg=6)
    m.lathe([(.05, -.025), (.05, .025), (.001, .026)], (0, -.055, .12), 'steel', seg=12, rot=(0, 1.571, 0)); m.board((.05, .01, .01), (.05, -.055, .15), 'iron_dark')
    m.save('rod', ground=False, ao=0)

def axe():
    """Felling axe along +z, grip at the origin, the edge towards -y."""
    m = Model(); m.board((.03, .042, .85), (0, 0, .22), 'new_board', bevel=.01, cuts=2)
    pts = [(.06, -.055), (-.045, -.05), (-.17, -.1), (-.17, .085), (-.045, .05), (.06, .05)]
    v = [Vector((s * (.022 if y > -.1 else .003), y, .6 + z)) for s in (-1, 1) for y, z in pts]
    m.add(v, [(0, 1, 2, 3, 4, 5), (11, 10, 9, 8, 7, 6)] + [(i, 6 + i, 6 + (i + 1) % 6, (i + 1) % 6) for i in range(6)], [[(0, 0)] * 6] * 2 + [[(0, 0)] * 4] * 6, 'steel')
    m.board((.05, .1, .13), (0, .0, .6), 'can_red', bevel=.01)
    m.save('axe', ground=False, ao=0)

def hat_sou():
    """Sou'wester: origin at the crown of the head, front towards -y."""
    m = Model(); prof = [(.115, -.065), (.172, -.092), (.175, -.085), (.122, -.055), (.118, -.03), (.1, .035), (.06, .068), (.001, .075)]
    b = len(m.v); m.lathe(prof, (0, 0, 0), 'coat_yellow', seg=20, scale=(.94, 1.12, 1))
    for i in range(b, len(m.v)):
        p = m.v[i]
        if p.z < -.06 and p.y > 0: p.y *= 1.32; p.z -= .05 * p.y / .2
    m.save('hat_sou', ground=False, ao=0)

def hat_hard():
    m = Model(); m.lathe([(.112, -.055), (.138, -.064), (.14, -.056), (.122, -.05), (.118, 0), (.095, .05), (.05, .08), (.001, .085)], (0, 0, 0), 'hard_orange', seg=20, scale=(.95, 1.14, 1))
    m.board((.03, .23, .02), (0, 0, .08), 'hard_orange', bevel=.008, tone=1.1); m.board((.16, .07, .012), (0, -.155, -.058), 'hard_orange', bevel=.004)
    m.save('hat_hard', ground=False, ao=0)

# ------------------------------------------------------------------ sawmill
def spruce(name, h, rad, whorls, per, card, trunk=.13, start=.12):
    m = Model(); limb(m, (0, 0, -.05), (0, 0, h * .93), trunk, .015, 9)
    if trunk > .1:
        for i in range(5): a = i * 1.257; limb(m, (trunk * .5 * math.cos(a), trunk * .5 * math.sin(a), .22), (trunk * 2 * math.cos(a), trunk * 2 * math.sin(a), -.05), trunk * .5, trunk * .2, 5)
    for i in range(whorls):
        t = i / (whorls - 1); z = h * (start + (.9 - start) * t); r = rad * (1 - t) ** .85 + .12 * rad; n = max(4, round(per * (1 - .45 * t)))
        for k in range(n):
            a = 6.2832 * (k + .5 * (i % 2)) / n + R.uniform(-.18, .18); L = r * R.uniform(.88, 1.12)
            m.leaf('fir' if (i + k) % 2 else 'fir2', (.02 * math.cos(a), .02 * math.sin(a), z), a, .18 + .75 * t * t, L, L * card, bend=.42 - .2 * t, seg=2, up=(0, 0, z - rad * .9), tone=.5 + .6 * t + R.uniform(-.06, .1), roll=R.uniform(-.25, .25))
    for k in range(3): m.leaf('fir', (0, 0, h * .84), k * 2.1, 1.35, h * .17, h * .09, bend=.05, seg=1, up=(0, 0, h * .7), tone=1.15)
    m.save(name, reach=.5, ao=.5)

def stump():
    m = Model(); m.lathe([(.17, -.02), (.13, .06), (.115, .2)], (0, 0, 0), 'log_bark', seg=11, noise=.07)
    for k, (a, b) in enumerate(((.117, .1), (.1, .07), (.07, .04), (.04, .001))): m.lathe([(a, .2), (b, .203)], (0, 0, 0), 'log_end', seg=11, tone=(.6, 1, .85, 1.05)[k])
    for i in range(4): a = i * 1.7; limb(m, (.08 * math.cos(a), .08 * math.sin(a), .07), (.27 * math.cos(a), .27 * math.sin(a), -.03), .05, .02, 5)
    m.save('stump', reach=.2, ao=.5)

def fence_lumber():
    m = Model(); log(m, (-.7, 0, -.02), (-.7, 0, 1.02), .085, 9)
    for z, y in ((.38, -.06), (.78, .05)): log(m, (-.78, y, z), (.78, y * .4, z + R.uniform(-.03, .03)), .055, 8)
    m.save('fence_lumber', reach=.4, ao=.7)

def log_pile():
    m = Model(); r = .24
    for row in range(4):
        for i in range(5 - row): log(m, (-1.0 + i * .5 + row * .25 + R.uniform(-.01, .01), -1.5 + R.uniform(-.1, .1), r + row * .42), (-1.0 + i * .5 + row * .25, 1.5 + R.uniform(-.1, .1), r + row * .42), r * R.uniform(.92, 1.04), 10, 2 if 0 < i < 4 - row and row < 3 else 5)
    for x in (-1.32, 1.32):
        for y in (-.9, .9): m.board((.1, .1, 1.1), (x, y, .5), 'old_board')
    m.save('log_pile', reach=.6)

def lumber_stack():
    m = Model()
    for k in range(8):
        for i in range(5): m.board((.25, 2.6 + R.uniform(-.05, .05), .07), (-.54 + i * .27 + R.uniform(-.012, .012), R.uniform(-.03, .03), .17 + k * .12), 'plank_new', cuts=2, tone=R.uniform(.8, 1.12))
        for y in (-.9, 0, .9): m.board((1.4, .07, .05), (0, y, .11 + k * .12), 'old_board', bevel=0)
    m.save('lumber_stack', reach=.4)

def log_cabin():
    m = Model(); W, D, r = 2.1, 1.6, .13
    m.board((2 * W + .3, 2 * D + .3, .2), (0, 0, .08), 'field_stone', bevel=.03)
    n = 9
    for i in range(n):
        z = .28 + i * 2 * r * .95
        for y in (-D, D):
            if y < 0 and i < 8:
                log(m, (-W - .22, y, z), (-.5, y, z), r, 8, 2)
                if 3 <= i <= 6: log(m, (.5, y, z), (.8, y, z), r, 8, 2); log(m, (1.6, y, z), (W + .22, y, z), r, 8, 2)
                else: log(m, (.5, y, z), (W + .22, y, z), r, 8, 2)
            else: log(m, (-W - .22, y, z), (W + .22, y, z), r, 8, 2)
        for x in (-W, W): log(m, (x, -D - .22, z + r), (x, D + .22, z + r), r, 8, 2)
    m.board((1.0, .05, 1.95), (0, -D + .02, 1.2), 'old_board', tone=.8)
    for i in range(4): m.board((.23, .05, 1.85), (-.36 + i * .24, -D - .05, 1.15), 'new_board')
    for z in (.5, 1.8): m.board((.92, .04, .09), (0, -D - .09, z), 'iron_dark')
    m.board((.82, .04, .95), (1.2, -D + .02, 1.4), 'dark', tone=1.6)
    for x in (.8, 1.2, 1.6): m.board((.06, .1, 1.0), (x, -D - .06, 1.4), 'trim_board')
    for z in (.92, 1.4, 1.88): m.board((.86, .1, .06), (1.2, -D - .06, z), 'trim_board')
    top = 2.72; pk = 4.1; a = math.atan2(pk - top, W + .1)
    for y in (-D, D):
        for i in range(5): z = top + .06 + i * .25; w = (W) * (1 - (z - top) / (pk - top)); 
        for i in range(5):
            z = top + .06 + i * .25; w = W * (1 - (z - top + .1) / (pk - top))
            if w > .15: log(m, (-w, y, z), (w, y, z), r, 8, 2)
    ln = math.hypot(W + .5, (pk - top) * (W + .5) / W) + .05
    for e in (-1, 1):
        for i in range(8): m.board((ln, .5, .05), (e * (W + .5) / 2, -D - .42 + (i + .5) * .505, (pk + pk - (pk - top) * (W + .5) / W) / 2 + .16), 'tin_roof', rot=(0, e * math.atan2(pk - top, W), 0), bevel=.005, tone=R.uniform(.62, .8))
    m.board((.35, 2 * D + .9, .06), (0, 0, pk + .2), 'tin_roof', tone=.7)
    for i in range(6): m.board((.5, .5, .3), (-1.25, .5, 3.1 + i * .3), 'field_stone', bevel=.04, tone=R.uniform(.7, 1))
    m.save('log_cabin', reach=1.0)

def saw_bench():
    """Circular saw mill: a log on the carriage, the blade is its own model so that it can turn."""
    m = Model()
    for x in (-1.2, 0, 1.2):
        for y in (-.4, .4): m.board((.12, .12, .62), (x, y, .31), 'old_board')
    for y in (-.4, .4): m.board((2.7, .12, .14), (0, y, .66), 'old_board', cuts=3)
    for i in range(9): m.board((.29, .9, .045), (-1.2 + i * .3, 0, .755), 'new_board')
    m.board((.75, .035, .015), (.1, -.12, .785), 'dark', bevel=0)
    for y in (-.05, .3): m.board((2.6, .03, .03), (0, y, .795), 'steel', bevel=0)
    # half a log, already squared on the front
    log(m, (-1.25, .17, 1.0), (.55, .17, 1.0), .2, 14); m.board((1.8, .02, .33), (-.35, -.03, 1.0), 'log_end', bevel=0)
    for x in (-1.1, .3): m.board((.1, .42, .1), (x, .2, .84), 'iron_dark'); m.board((.08, .08, .5), (x, .42, 1.0), 'iron_dark')
    m.board((.55, .4, .42), (.1, .66, .3), 'machine_green', bevel=.05, tone=1.1); m.lathe([(.16, -.05), (.16, .05), (.001, .06)], (.1, .42, .42), 'iron_dark', seg=16, rot=Q); m.lathe([(.04, 0), (.04, .5), (.055, .52), (.001, .53)], (.3, .75, .5), 'iron_dark', seg=8)
    for k in range(3): m.board((1.5, .2, .04), (.95, -.62, .05 + k * .045), 'plank_new', rot=(0, 0, R.uniform(-.05, .05)))
    pile_of(m, .15, -.75, .42, .3); pile_of(m, -.5, -.7, .25, .14)
    m.save('saw_bench', reach=.5)

def saw_blade():
    m = Model(); n = 30; r = .4; v = [(0, -.006, 0), (0, .006, 0)]; f = []; u = []
    for i in range(n):
        a = 6.2832 * i / n; b = 6.2832 * (i + .75) / n
        for q, rr in ((a, r), (b, r * .9)):
            for y in (-.004, .004): v.append((rr * math.cos(q), y, rr * math.sin(q)))
    for i in range(2 * n):
        p = 2 + 2 * i; q = 2 + 2 * ((i + 1) % (2 * n)); f += [(0, p, q), (1, q + 1, p + 1)]
    m.add(v, f, [[(0, 0)] * 3] * len(f), 'steel', [(0, -1 if i % 2 == 0 else 1, 0) for i in range(len(v))])
    for i in range(len(v)): m.tone[i] = 1.1 if i < 2 else .8 + .25 * (i // 2 % 3 == 0)
    for i in range(5): a = i * 1.2566; m.lathe([(.035, 0), (.001, .001)], (.24 * math.cos(a), -.007, .24 * math.sin(a)), 'dark', seg=8, rot=Q)
    m.lathe([(.001, -.04), (.07, -.035), (.07, .035), (.001, .04)], (0, 0, 0), 'iron_dark', seg=12, rot=Q)
    m.save('saw_blade', ground=False, ao=0)

def carpenter_bench():
    m = Model()
    for x in (-1.0, 1.0):
        for y in (-.32, .32): m.board((.13, .13, .8), (x, y, .4), 'old_board')
        m.board((.1, .6, .1), (x, 0, .16), 'old_board')
    m.board((2.0, .5, .05), (0, 0, .22), 'old_board', cuts=2)
    for i in range(4): m.board((2.5, .21, .09), (0, -.32 + i * .213, .85), 'plank_new', cuts=3, bevel=.012)
    m.board((.3, .1, .22), (-.95, -.5, .8), 'new_board'); m.lathe([(.02, 0), (.02, .16)], (-.95, -.55, .8), 'steel', seg=8, rot=Q); m.board((.22, .02, .02), (-.95, -.7, .8), 'old_board')
    chair_parts(m, (-.15, .02, .9), .35)
    for x, y, a in ((.55, .1, .2), (.75, -.15, -.3), (.62, -.05, 1.2)): m.board((.055, .5, .05), (x, y, .925), 'plank_new', rot=(0, 0, a))
    m.board((.32, .1, .1), (.95, .2, .95), 'new_board', bevel=.02); m.board((.1, .11, .1), (.88, .2, 1.02), 'old_board', bevel=.03)     # plane
    m.board((.5, .09, .01), (-.85, .15, .905), 'steel', rot=(0, 0, .3)); m.board((.14, .1, .03), (-.56, .245, .91), 'old_board', rot=(0, 0, .3))   # saw
    for x in (-1.15, 1.15): beam(m, (x, .5, 0), (x, .5, 1.9), .08, 'old_board')
    m.board((2.4, .04, .75), (0, .52, 1.5), 'grey_board')
    for i in range(3): m.board((2.38, .05, .02), (0, .49, 1.22 + i * .28), 'old_board', bevel=0)
    for i in range(7): x = -.95 + i * .32; m.board((.03, .02, .26), (x, .47, 1.55), 'old_board'); m.board((.12 if i % 2 else .05, .025, .06 if i % 2 else .16), (x, .465, 1.7), 'steel')
    chair_parts(m, (1.6, -.15, 0), -.5); pile_of(m, .3, -.75, .3, .1)
    for i in range(14): m.board((R.uniform(.05, .1), .025, .006), (R.uniform(-.9, .9), R.uniform(-1.0, -.45), .01 + .01 * i % 3 * .01), 'plank_new', rot=(R.uniform(-.4, .4), R.uniform(-.4, .4), R.random() * 6), bevel=0)
    m.save('carpenter_bench', reach=.5)

def birdhouse_bench():
    m = Model()
    for x in (-.85, .85):
        for y in (-.28, .28): m.board((.1, .1, .74), (x, y, .37), 'old_board', rot=(0, 0, 0))
    for i in range(3): m.board((2.1, .25, .06), (0, -.26 + i * .26, .77), 'plank_new', cuts=2)
    birdhouse_parts(m, (-.6, .05, .8), .15, 'bird_red'); birdhouse_parts(m, (.05, .1, .8), -.2, 'bird_blue'); 
    for i, c in enumerate(('bird_red', 'bird_blue', 'bird_green')):
        x, y = .5 + i * .19, -.1 + .16 * (i % 2); m.lathe([(.075, 0), (.08, .15), (.07, .15), (.068, .12), (.001, .12)], (x, y, .8), 'can_metal', seg=12); m.lathe([(.068, 0), (.001, .002)], (x, y, .925), c, seg=12)
    m.board((.02, .2, .02), (.3, -.25, .82), 'old_board', rot=(0, 0, .6)); m.board((.05, .07, .02), (.23, -.17, .82), 'bird_blue', rot=(0, 0, .6))
    log(m, (1.45, .1, 0), (1.45, .1, 1.5), .05, 8); birdhouse_parts(m, (1.45, .1, 1.5), -.3, 'bird_green')
    m.save('birdhouse_bench', reach=.4)

def sawdust_pile():
    m = Model(); pile_of(m, 0, 0, .7, .5, seg=24); pile_of(m, .5, .3, .4, .25)
    m.board((.05, .05, 1.2), (.25, -.2, .8), 'old_board', rot=(.35, .3, 0)); m.save('sawdust_pile', reach=.4, ao=.5)

BUILD = dict(crate_fish=lambda: crate('crate_fish', f_fish), tray_fillet=tray_fillet, board_smoked=board_smoked, tins=tins, bundle_logs=bundle_logs, stack_planks=stack_planks, chair=chair, birdhouse=birdhouse,
    stall_harbor=lambda: stall_farm('stall_harbor', ('canvas_blue', 'canvas_white')), stall_lumber=lambda: stall_farm('stall_lumber', ('canvas_green', 'canvas_white')),
    fence_harbor=fence_harbor, pier_pole=pier_pole, pen_edge=pen_edge, rowboat=rowboat, fishing_boat=fishing_boat, boathouse=boathouse, lighthouse=lighthouse, net_rack=net_rack, lobster_pot=lobster_pot,
    fillet_table=fillet_table, smokehouse=smokehouse, cannery=cannery, fish_one=fish_one, rod=rod, axe=axe, hat_sou=hat_sou, hat_hard=hat_hard,
    spruce=lambda: spruce('spruce', 5.6, 1.45, 15, 9, .8), spruce_young=lambda: spruce('spruce_young', 2.7, .55, 9, 6, .95, .06, .16), stump=stump, fence_lumber=fence_lumber,
    log_pile=log_pile, lumber_stack=lumber_stack, log_cabin=log_cabin, saw_bench=saw_bench, saw_blade=saw_blade, carpenter_bench=carpenter_bench, birdhouse_bench=birdhouse_bench, sawdust_pile=sawdust_pile)
if __name__ == '__main__': build(BUILD)
