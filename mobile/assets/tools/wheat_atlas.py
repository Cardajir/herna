"""Paints a handful of ripe wheat into the free cell 14 of the leaf atlas. Usage: wheat_atlas.py assets/textures/farm_leaves.png"""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
R = random.Random(3); K = 6; S = 256 * K
im = Image.new('RGBA', (S, S), (150, 108, 44, 0)); d = ImageDraw.Draw(im)
def col(k, a=(205, 158, 74)): return tuple(int(min(255, c * k)) for c in a) + (255,)
def bez(a, b, c, t): return tuple((1 - t) ** 2 * p + 2 * t * (1 - t) * q + t * t * r for p, q, r in zip(a, b, c))
stalks = []
for i in range(17):
    x0 = S * (.5 + R.uniform(-.13, .13)); lean = (i / 16 - .5) * .82 + R.uniform(-.05, .05); top = S * R.uniform(.08, .32)
    stalks.append((top, x0, lean, R.uniform(.72, 1.08)))
for top, x0, lean, k in sorted(stalks):   # the far ones first
    a, b, c = (x0, S * .995), (x0 + lean * S * .12, S * .55), (x0 + lean * S * .5, top + S * .2)
    pts = [bez(a, b, c, t / 24) for t in range(25)]
    d.line(pts, fill=col(k * .82, (196, 160, 84)), width=int(1.7 * K), joint='curve')
    if R.random() < .7:   # a dry leaf
        p = pts[R.randint(8, 15)]; e = R.choice((-1, 1)); q = [bez(p, (p[0] + e * S * .07, p[1] - S * .08), (p[0] + e * S * .13, p[1] + S * .02), t / 10) for t in range(11)]
        for j in range(10): d.line(q[j:j + 2], fill=col(k * .8, (186, 146, 72)), width=max(1, int((2.6 - .22 * j) * K)))
    ang = math.atan2(pts[-1][1] - pts[-3][1], pts[-1][0] - pts[-3][0]); ln = S * R.uniform(.17, .21); bend = lean * .5
    x, y = pts[-1]; n = 11; spine = []
    for j in range(n + 1): spine.append((x, y, ang)); x += math.cos(ang) * ln / n; y += math.sin(ang) * ln / n; ang += bend / n
    for j in range(n + 1):   # awns
        x, y, g = spine[j]
        for e in (-1, 1): h = g + e * R.uniform(.12, .3); L = S * R.uniform(.09, .13); d.line([(x, y), (x + math.cos(h) * L, y + math.sin(h) * L)], fill=col(k * 1.02, (222, 182, 100)), width=max(2, int(.75 * K)))
    for j in range(n + 1):   # grains in two rows
        x, y, g = spine[j]; w = S * .0125 * (1 - .45 * abs(j / n - .4)); L = S * .026
        for e in (-1, 1):
            cx, cy = x + math.cos(g + e * 1.571) * w * .85, y + math.sin(g + e * 1.571) * w * .85; h = g + e * .32; u = (math.cos(h), math.sin(h)); v = (-u[1], u[0])
            for s, kk in ((1, .72), (.74, 1.0), (.36, 1.2)): d.polygon([(cx + u[0] * L * math.cos(t) * .62 * s + v[0] * w * math.sin(t) * s, cy + u[1] * L * math.cos(t) * .62 * s + v[1] * w * math.sin(t) * s) for t in [q * .5236 for q in range(12)]], fill=col(k * kk * (1.06 if e < 0 else .9)))
al = im.getchannel('A'); rgb = Image.new('RGB', im.size, (176, 132, 60)); rgb.paste(im.convert('RGB'), mask=al)
cell = Image.merge('RGB', [c.point(lambda v, k=k: int(v * k)) for c, k in zip(rgb.resize((256, 256), Image.LANCZOS).split(), (.92, .78, .62))]); a = al.resize((256, 256), Image.BOX).point(lambda v: min(255, int(v * 1.7))); cell.putalpha(a)
atlas = Image.open(sys.argv[1]).convert('RGBA'); atlas.paste(cell, (512, 768)); atlas.save(sys.argv[1]); cell.save('/tmp/wheat.png')
