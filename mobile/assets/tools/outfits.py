"""Work clothes for the harbour and the sawmill: recolours the left half (clothes) of the gardener's and the waiter's texture.
Usage: outfits.py /tmp/out/people assets/textures   (after people.py, which leaves the plain colours and the baked shadows there)"""
import os, sys
import numpy as np
from PIL import Image

SRC, OUT = sys.argv[1:3]

def load(n): return np.asarray(Image.open(os.path.join(SRC, f'{n}_raw.png')).convert('RGB')).astype(np.float32) / 255
def save(a, n, src):
    ao = np.asarray(Image.open(os.path.join(SRC, src + '_ao.png')).resize((W, H)), np.float32)[..., None] / 255
    a = a * (1 - .65 * (1 - ao))
    Image.fromarray((a.clip(0, 1) * 255).astype('uint8')).save(os.path.join(OUT, n + '.jpg'), quality=88)
def paint(a, mask, colour, gain):
    """Keeps the folds of the cloth (its brightness) and swaps the colour. colour: one colour or one per pixel."""
    l = a.mean(2); ref = np.median(l[mask]); k = (l / ref) ** gain
    a[mask] = (np.broadcast_to(np.asarray(colour, np.float32), a.shape) * k[..., None])[mask]
H, W = 512, 1024
y, x = np.mgrid[0:H, 0:W]
def plaid(c, dark, n=44):
    u, v = (x % n) < n / 2, (y % n) < n / 2
    t = np.where(u & v, 1.0, np.where(u | v, .5, 0.0))[..., None]
    p = np.asarray(dark, np.float32) * (1 - t) + np.asarray(c, np.float32) * t
    p[((x % n) == n // 4) | ((y % n) == n // 4)] *= 1.35
    return p.astype(np.float32)
stripes = np.where(((y % 20) < 9)[..., None], np.float32((.74, .73, .68)), np.float32((.045, .08, .16)))

g = load('gardener'); r, gg, b = g[..., 0], g[..., 1], g[..., 2]; l = g.mean(2); half = x < 512
yellow = half & (r > .45) & (b < .45 * r); brown = half & ~yellow & (r > gg * 1.12) & (r > b * 1.25) & (l > .03) & (y < 414)

legs = brown & (y < 205) & ((x < 156) | (x > 356))
a = g.copy(); paint(a, brown & ~legs, (.78, .50, .045), .75); paint(a, legs, (.09, .13, .2), .8); paint(a, yellow, (.10, .15, .10), .8); save(a, 'skin_fisher', 'gardener')
a = g.copy(); paint(a, brown & ~legs, plaid((.55, .06, .05), (.05, .035, .035)), .7); paint(a, legs, (.16, .25, .40), .8); paint(a, yellow, (.30, .17, .08), .8); save(a, 'skin_lumber', 'gardener')
w = load('waiter'); r, gg, b = w[..., 0], w[..., 1], w[..., 2]; l = w.mean(2)
shirt = half & (l > .03) & (l < .42) & (np.abs(r - b) < .09) & (b < r * 1.02) & (((x > 160) & (x < 352)) | ((y > 224) & (y < 312)))
a = w.copy(); paint(a, shirt, stripes, .5); save(a, 'skin_deckhand', 'waiter')
a = w.copy(); paint(a, shirt, plaid((.10, .30, .12), (.03, .045, .05)), .5); save(a, 'skin_sawyer', 'waiter')
# the gold mine and the mill
a = g.copy(); paint(a, brown & ~legs, (.42, .30, .19), .85); paint(a, legs, (.13, .15, .19), .8); paint(a, yellow, (.10, .07, .05), .8); save(a, 'skin_miner', 'gardener')
a = g.copy(); paint(a, brown & ~legs, (.74, .69, .58), .75); paint(a, legs, (.20, .28, .38), .8); paint(a, yellow, (.36, .22, .10), .8); save(a, 'skin_miller', 'gardener')
a = w.copy(); paint(a, shirt, (.45, .12, .07), .5); save(a, 'skin_digger', 'waiter')
