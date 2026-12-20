"""Seamless ground textures for Farm Rush, made from scratch (our own work, no sources).

python3 assets/textures/gen_ground.py assets/textures

grass.png - a lawn seen from above: thousands of short blades in several greens, dry straw-coloured
            blades and dark gaps between tufts. Alpha = height (tufts high, gaps low).
soil.png  - dry farm soil: clods, crumbs and small pebbles. Alpha = height (pebbles and clods high).
sand.png  - desert sand with wind ripples and a few grains. Alpha = height.
macro.png - large, soft grey noise (R, G and B are three independent fields). The ground shader uses
            it to break up tiling and to place patches of the second layer.

Heights in alpha drive height-based blending in ground.gdshader: where grass meets soil, soil shows
first in the gaps between tufts, like real worn lawn (Andrey Mishkinis, "Advanced Terrain Texture
Splatting"). All noise is periodic (built in the frequency domain), so every texture tiles.
"""
import sys
import numpy as np
from PIL import Image

N = 512


def periodic_noise(rng, f, n=N, falloff=1.0):
    """Tileable noise with energy up to frequency f (cycles per tile)."""
    spec = np.zeros((n, n), dtype=complex)
    for ky in range(-f, f + 1):
        for kx in range(-f, f + 1):
            if kx == 0 and ky == 0:
                continue
            r2 = (kx * kx + ky * ky) / (f * f)
            if r2 > 1.0:
                continue
            amp = 1.0 / (1.0 + falloff * r2 * 4)
            spec[ky % n, kx % n] = amp * np.exp(2j * np.pi * rng.random())
    img = np.real(np.fft.ifft2(spec))
    img -= img.min()
    return img / img.max()


def fine_noise(rng, n=N, sigma=1.0):
    """Tileable white noise smoothed by a periodic gaussian (sigma in pixels)."""
    w = rng.random((n, n))
    k = np.fft.fftfreq(n)
    g = np.exp(-2 * (np.pi * sigma) ** 2 * (k[:, None] ** 2 + k[None, :] ** 2))
    img = np.real(np.fft.ifft2(np.fft.fft2(w) * g))
    img -= img.min()
    return img / img.max()


def stamp(canvas, hmap, x, y, sprite, height, col):
    """Paints a small RGBA-like sprite (mask) with colour col, wrapping around the edges."""
    h, w = sprite.shape
    ys = (np.arange(h) + y) % canvas.shape[0]
    xs = (np.arange(w) + x) % canvas.shape[1]
    sub = canvas[np.ix_(ys, xs)]
    m = sprite[..., None]
    canvas[np.ix_(ys, xs)] = sub * (1 - m) + np.array(col)[None, None, :] * m
    hsub = hmap[np.ix_(ys, xs)]
    hmap[np.ix_(ys, xs)] = np.maximum(hsub, sprite * height)


def blade(rng, length):
    """A short grass blade seen from above at an angle: a tapered, slightly curved stroke."""
    size = int(length) + 4
    spr = np.zeros((size, size))
    ang = rng.uniform(0, 2 * np.pi)
    bend = rng.uniform(-0.25, 0.25)
    cx = cy = size / 2
    steps = int(length * 2)
    for i in range(steps):
        t = i / steps
        a = ang + bend * t
        px = cx + np.cos(a) * (t - 0.5) * length
        py = cy + np.sin(a) * (t - 0.5) * length
        wdt = 1.1 * (1 - t) + 0.3
        x0, y0 = int(px), int(py)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                xx, yy = x0 + dx, y0 + dy
                if 0 <= xx < size and 0 <= yy < size:
                    d = np.hypot(xx + 0.5 - px, yy + 0.5 - py)
                    spr[yy, xx] = max(spr[yy, xx], np.clip(wdt - d + 0.5, 0, 1))
    return spr


def grass(rng):
    tuft = periodic_noise(rng, 24)          # clumps
    meadow = periodic_noise(rng, 5)         # lighter and darker parts of the lawn
    base = np.zeros((N, N, 3))
    # dark ground between the blades: shadowed green-brown thatch
    dark = np.array([0.10, 0.14, 0.05])
    thatch = np.array([0.20, 0.20, 0.09])
    f = fine_noise(rng, sigma=1.2)[..., None]
    base[:] = dark * (1 - f) + thatch * f
    hmap = 0.15 * fine_noise(rng, sigma=2.0)
    greens = [
        (0.20, 0.34, 0.09), (0.25, 0.40, 0.11), (0.30, 0.45, 0.13), (0.22, 0.36, 0.12),
        (0.35, 0.48, 0.16), (0.27, 0.38, 0.10),
    ]
    straw = [(0.52, 0.48, 0.26), (0.45, 0.42, 0.22), (0.38, 0.36, 0.17)]
    sprites = [blade(rng, L) for L in rng.uniform(6, 14, 40)]
    count = 16000
    xs = rng.integers(0, N, count)
    ys = rng.integers(0, N, count)
    # paint low (dark) blades first, light tips on top
    order = np.argsort(rng.random(count))
    for i in order:
        x, y = xs[i], ys[i]
        if rng.random() > 0.35 + 0.65 * tuft[y, x]:
            continue
        spr = sprites[rng.integers(0, len(sprites))]
        if rng.random() < 0.06:
            col = np.array(straw[rng.integers(0, 3)])
        else:
            col = np.array(greens[rng.integers(0, len(greens))])
        lift = 0.75 + 0.5 * tuft[y, x] + rng.uniform(-0.1, 0.1)
        col = col * lift * (0.85 + 0.3 * meadow[y, x])
        stamp(base, hmap, x - spr.shape[1] // 2, y - spr.shape[0] // 2, spr, 0.4 + 0.6 * tuft[y, x], col)
    return base, np.clip(hmap, 0, 1)


def soil(rng):
    clods = periodic_noise(rng, 40)
    big = periodic_noise(rng, 8)
    fine = fine_noise(rng, sigma=0.8)
    # warm brown farm soil, darker in the low spots (moisture, shadow)
    lo = np.array([0.24, 0.16, 0.10])
    hi = np.array([0.44, 0.32, 0.21])
    h = 0.55 * clods + 0.25 * big + 0.2 * fine
    base = lo[None, None] * (1 - h[..., None]) + hi[None, None] * h[..., None]
    # crumbs: a fine speckle of lighter dry grains and darker damp ones, so the soil reads as loose earth
    crumb = fine_noise(rng, sigma=0.7)
    light = np.clip((crumb - 0.62) * 6, 0, 1)
    darkc = np.clip((0.38 - crumb) * 6, 0, 1)
    base = base * (1 + 0.28 * light[..., None]) * (1 - 0.35 * darkc[..., None])
    h = h + 0.15 * light - 0.15 * darkc
    hmap = h.copy()
    # pebbles: light grey-brown stones with a darker rim (contact shadow)
    for _ in range(260):
        rad = rng.uniform(1.0, 3.6) if rng.random() < 0.85 else rng.uniform(3.6, 6.0)
        size = int(rad * 2 + 4)
        yy, xx = np.mgrid[0:size, 0:size] - size / 2 + 0.5
        sx, sy = rng.uniform(0.7, 1.3), rng.uniform(0.7, 1.3)
        d = np.hypot(xx / sx, yy / sy) / rad
        body = np.clip((1 - d) * 3, 0, 1)
        rim = np.clip((1.35 - d) * 3, 0, 1) - body
        x, y = rng.integers(0, N), rng.integers(0, N)
        ys = (np.arange(size) + y) % N
        xs = (np.arange(size) + x) % N
        sub = base[np.ix_(ys, xs)]
        sub = sub * (1 - 0.35 * rim[..., None])
        tone = rng.uniform(0.32, 0.55)
        col = np.array([tone, tone * 0.93, tone * 0.85])
        # a lit top and a darker lower edge
        shade = (0.85 + 0.25 * np.clip(-yy / (rad + 1e-3), -1, 1))[..., None]
        sub = sub * (1 - body[..., None]) + (col * shade) * body[..., None]
        base[np.ix_(ys, xs)] = sub
        hmap[np.ix_(ys, xs)] = np.maximum(hmap[np.ix_(ys, xs)], 0.6 + 0.4 * body)
    return base, np.clip(hmap, 0, 1)


def sand(rng):
    y = np.arange(N)[:, None] / N
    x = np.arange(N)[None, :] / N
    warp = periodic_noise(rng, 4)
    t = y * 14 + x * 3 + (warp - 0.5) * 1.8
    f = t - np.floor(t)
    ripple = np.where(f < 0.7, f / 0.7, (1 - f) / 0.3)   # gentle windward, steep lee side
    big = periodic_noise(rng, 6)
    fine = fine_noise(rng, sigma=0.6)
    h = 0.45 * ripple + 0.3 * big + 0.25 * fine
    lo = np.array([0.55, 0.42, 0.28])
    hi = np.array([0.80, 0.66, 0.47])
    base = lo[None, None] * (1 - h[..., None]) + hi[None, None] * h[..., None]
    grains = (fine_noise(rng, sigma=0.4) > 0.8)[..., None]
    base = base * (1 - 0.12 * grains)
    return base, h


def macro(rng):
    return np.stack([periodic_noise(rng, 3), periodic_noise(rng, 4), periodic_noise(rng, 6)], -1)


def save(c, a, path, size=N):
    rgb = np.clip(c * 255, 0, 255).astype(np.uint8)
    if a is None:
        img = Image.fromarray(rgb, "RGB")
    else:
        alpha = np.clip(a * 255, 0, 255).astype(np.uint8)
        img = Image.fromarray(np.dstack([rgb, alpha]), "RGBA")
    if size != img.width:
        img = img.resize((size, size), Image.LANCZOS)
    img.save(path, optimize=True)


def main(out):
    rng = np.random.default_rng(20122026)
    c, h = grass(rng)
    save(c, h, f"{out}/grass.png")
    c, h = soil(rng)
    save(c, h, f"{out}/soil.png")
    c, h = sand(rng)
    save(c, h, f"{out}/sand.png")
    save(macro(rng), None, f"{out}/macro.png", 256)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
