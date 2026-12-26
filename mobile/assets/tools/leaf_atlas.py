"""Leaf atlas for the farm plants: cuts single leaves, flowers and grass tufts out of Poly Haven plant scans (CC0) and
composes leaf clusters for trees and bushes. Needs the downloads of phget.py in /tmp/ph. Usage: leaf_atlas.py out.png
Cells (4 x 4, 256 px, stem at the bottom centre): see CELLS in farm_models.py."""
import glob, os, sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

PH = '/tmp/ph/'
FERN = os.path.join(os.path.dirname(__file__), '../models/real/')
S = 1024 / 600.0
rng = np.random.default_rng(4)

def scan(name, box, keep=1, thr=24):
    im = Image.open(glob.glob(f'{PH}{name}/textures/*diff*')[0]).convert('RGB')
    a = np.asarray(im.crop([int(v * S) for v in box]))
    m = a.max(axis=2) > thr
    m = ndimage.binary_opening(m, iterations=1)
    lab, n = ndimage.label(m)
    if n > 1 and keep:
        size = ndimage.sum(m, lab, range(1, n + 1))
        m = np.isin(lab, np.argsort(size)[::-1][:keep] + 1)
    m = ndimage.binary_fill_holes(m) if keep else m
    alpha = Image.fromarray((m * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8))
    return bleed(a, alpha)

def bleed(a, alpha):
    """Fill the transparent part with the nearest leaf colour, so mipmaps do not darken the edges."""
    solid = np.asarray(alpha) > 200
    idx = ndimage.distance_transform_edt(~solid, return_distances=False, return_indices=True)
    out = Image.fromarray(a[idx[0], idx[1]])
    out.putalpha(alpha)
    return out

def fit(im, size=248):
    im = im.crop(im.getchannel('A').getbbox())
    k = size / max(im.size)
    im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
    o = Image.new('RGBA', (256, 256), (60, 90, 30, 0))
    o.paste(im, ((256 - im.width) // 2, 252 - im.height), im)
    return o

def lift(im, gain, warm=(1, 1, 1)):
    a = np.asarray(im).astype(np.float32)
    a[..., :3] = 255 * (a[..., :3] / 255) ** 0.85 * gain * np.array(warm, np.float32)
    return Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')

def turn(im, deg):
    return im.rotate(deg, expand=True, resample=Image.BICUBIC)

def cluster(leaves, n, lo, hi, spread=92):
    """Leaves fanned out around the middle, dark ones first, so the card reads as a leafy twig."""
    o = Image.new('RGBA', (256, 256), (50, 80, 25, 0))
    for i in range(n):
        t = i / n
        l = leaves[rng.integers(len(leaves))]
        k = rng.uniform(lo, hi) / max(l.size)
        l = l.resize((max(2, int(l.width * k)), max(2, int(l.height * k))), Image.LANCZOS)
        ang = rng.uniform(0, 2 * np.pi)
        r = spread * np.sqrt(rng.uniform(0, 1)) * (1 - 0.35 * t)
        l = turn(l, -np.degrees(ang) + rng.uniform(-40, 40))
        l = lift(l, 0.5 + 0.62 * t)
        o.alpha_composite(l, (int(np.clip(128 + r * np.sin(ang) - l.width / 2, 0, 255 - l.width)), int(np.clip(128 - r * np.cos(ang) - l.height / 2, 0, 255 - l.height))))
    a = np.asarray(o)
    return bleed(a[..., :3].copy(), o.getchannel('A'))

nettle = scan('nettle_plant', (222, 372, 352, 520))
dock = turn(scan('weed_plant_02', (84, 292, 402, 470)), -90)
peri = [turn(scan('periwinkle_plant', (188, 476, 368, 582)), 55), turn(scan('periwinkle_plant', (362, 476, 528, 582)), 55)]
im = Image.open(glob.glob(FERN + 'jacaranda_tree*leaves_diff*.webp')[0]).convert('RGB')
k = im.width / 300
f = np.asarray(im.crop([int(v * k) for v in (48, 4, 296, 140)]))
lab, n = ndimage.label(ndimage.binary_dilation(f.max(axis=2) > 40, iterations=2))
big = 1 + int(np.argmax(ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))))
frond = turn(bleed(f, Image.fromarray(((lab == big) & (f.max(axis=2) > 40)).astype('uint8') * 255)), 90)
grass = [scan('grass_medium_01', b, 0, 40) for b in ((120, 455, 290, 530), (355, 455, 470, 512), (145, 535, 290, 590))]
pink = scan('periwinkle_plant', (172, 145, 318, 295))
yellow = scan('celandine_01', (168, 445, 246, 522))

# a tomato leaf is compound: one big leaflet and two pairs along the stem
comp = Image.new('RGBA', (256, 256), (50, 80, 30, 0))
for x, y, s, d in ((78, 196, 92, 62), (178, 196, 92, -62), (72, 128, 112, 48), (184, 128, 112, -48), (128, 78, 140, 0)):
    l = nettle.resize((int(nettle.width * s / nettle.height), s), Image.LANCZOS)
    l = turn(l, d)
    comp.alpha_composite(l, (int(np.clip(x - l.width / 2, 0, 255 - l.width)), int(np.clip(y - l.height / 2, 0, 255 - l.height))))
comp = bleed(np.asarray(comp)[..., :3].copy(), comp.getchannel('A'))

g = 1.0  # sunlit leaves end up around 0.2 to 0.35, like real foliage
cells = [lift(fit(nettle), 1.25, (.8, 1, .75)), lift(fit(dock), 1.3, (.85, 1, .8)), lift(fit(grass[0]), 1.35, (1, 1.06, .8)), lift(fit(grass[1]), 1.35, (1, 1.06, .8)),
         lift(fit(frond), .95, (.8, 1, .7)), lift(cluster(peri, 60, 46, 74), g, (.86, .95, .9)), lift(cluster([nettle] * 3 + peri, 56, 46, 74), g, (.9, 1, .8)), lift(fit(pink), 1.1),
         lift(fit(yellow), 1.1), lift(comp, 1.2, (.8, 1, .7)), lift(fit(grass[2]), 1.35, (1, 1.06, .8)), lift(cluster(peri, 80, 34, 54, 104), g * .95, (.95, 1, .8))]
at = Image.new('RGBA', (1024, 1024), (60, 90, 30, 0))
for i, c in enumerate(cells):
    at.paste(c, (i % 4 * 256, i // 4 * 256))
at.save(sys.argv[1])
