"""Seamless wood textures for the realistic look, made from scratch (our own work, no sources).

python3 assets/textures/gen_wood.py assets/textures

wood_grain.png  - pale, nearly neutral maple. Tinted in Godot (stained wood) for blocks and boards.
wood_planks.png - a tabletop of four planks with dark seams, also tinted in Godot per board theme.

The grain is the classic procedural wood: growth rings as stripes, bent by low-frequency noise,
plus fine pores stretched along the fibres. All noise is built in the frequency domain, so every
texture tiles perfectly.
"""
import sys
import numpy as np
from PIL import Image

N = 512


def periodic_noise(rng, fx, fy, n=N):
    """Tileable noise with energy only at low frequencies: fx cycles across, fy cycles down."""
    spec = np.zeros((n, n), dtype=complex)
    for ky in range(-fy, fy + 1):
        for kx in range(-fx, fx + 1):
            if kx == 0 and ky == 0:
                continue
            amp = 1.0 / (1.0 + (kx / max(fx, 1)) ** 2 + (ky / max(fy, 1)) ** 2)
            spec[ky % n, kx % n] = amp * np.exp(2j * np.pi * rng.random())
    img = np.real(np.fft.ifft2(spec))
    img -= img.min()
    return img / img.max()


def grain(rng, rings=9, warp=1.6, n=N):
    """0..1 wood figure: fibres run along x (u), rings stack along y (v)."""
    y = np.arange(n)[:, None] / n
    w1 = periodic_noise(rng, 2, 3, n)
    w2 = periodic_noise(rng, 5, 8, n)
    t = y * rings + (w1 - 0.5) * warp + (w2 - 0.5) * 0.35
    f = t - np.floor(t)
    # late wood: a narrow dark band with a soft edge, early wood light and wide
    s = np.clip((f - 0.62) / 0.3, 0, 1)
    ring = 0.18 * f + 0.82 * s * s * (3 - 2 * s) * np.clip((1.0 - f) / 0.08, 0, 1)
    # rings fade in and out along their length, like real flat-sawn figure
    ring *= 0.55 + 0.45 * periodic_noise(rng, 4, 6, n)
    pores = periodic_noise(rng, 10, 160, n)
    pores = np.clip((pores - 0.5) * 3.0, 0, 1) * (0.6 + 0.4 * periodic_noise(rng, 3, 3, n))
    tone = periodic_noise(rng, 2, 2, n)
    return ring, pores, tone


def wood(rng, base, dark, rings, warp):
    ring, pores, tone = grain(rng, rings, warp)
    b = np.array(base)[None, None, :]
    d = np.array(dark)[None, None, :]
    k = (0.75 * ring + 0.25 * pores)[..., None]
    c = b * (1 - k) + d * k
    c *= (0.9 + 0.1 * tone)[..., None]
    return c


def save(c, path):
    Image.fromarray(np.clip(c * 255, 0, 255).astype(np.uint8), "RGB").save(path, optimize=True)


def main(out):
    rng = np.random.default_rng(19122026)
    # pale maple, slightly warm so a coloured stain stays clean
    save(wood(rng, (0.97, 0.94, 0.88), (0.70, 0.60, 0.48), 16, 1.6), f"{out}/wood_grain.png")
    # planks: four boards across v, each with its own figure and shade, dark seams between
    planks = np.zeros((N, N, 3))
    h = N // 4
    for i in range(4):
        w = wood(rng, (0.95, 0.9, 0.83), (0.58, 0.48, 0.38), 22, 2.4)
        shift = rng.integers(0, N)
        w = np.roll(w, shift, axis=1)
        w *= 0.9 + 0.1 * rng.random()
        planks[i * h:(i + 1) * h] = w[i * h:(i + 1) * h]
    seam = np.ones(N)
    for i in range(4):
        y0 = i * h
        for dy, v in ((0, 0.35), (1, 0.55), (2, 0.85), (h - 1, 0.8)):
            seam[(y0 + dy) % N] = min(seam[(y0 + dy) % N], v)
    planks *= seam[:, None, None]
    save(planks, f"{out}/wood_planks.png")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
