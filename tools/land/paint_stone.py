"""Paints stone as you see it with your nose against it: a metre of it to a picture, for rocks, cliffs and what grows on them.

    python3 tools/land/paint_stone.py             writes assets/textures/land/close.webp and close_n.webp
    python3 tools/land/paint_stone.py --look a.png    a picture of them, two tiles across

2 x 2 pictures: broken stone, stone a river's rolled, moss, lichen. close.webp: colour (for the two stones it's how much lighter or darker than
the rock it goes on, half being the same) and in alpha how high it stands. close_n.webp: which way it faces (red, green), how rough (blue), how much
light gets in (alpha). Everything meets itself at the edges."""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import paint_ground as P
from paint_ground import noise, step, chips, blur, norm, mix, warped, N


def ridge(cells, seed, octaves=4):
    return 1 - np.abs(noise(cells, seed, octaves, 0.55)) * 2.4


def grains(n, seed, soft=0.5):
    """Crystals: each its own shade."""
    h, edge, who = chips(n, seed, 0.6, 1.0, 0.01); r = np.random.default_rng(seed + 9).uniform(-1, 1, who.max() + 1)[who]; return blur(r, soft), edge


def cracks(count, seed, wide=0.05, warp=0.05):
    _, edge, who = chips(count, seed, 0.4, 0.8, warp); _, e2, _ = chips(count * 5, seed + 4, 0.4, 1.2, warp * 0.6); gone = step(-0.25, 0.25, noise(4, seed + 7, 3)); deep = (1 - step(0.0, wide, edge)) * gone; fine = (1 - step(0.0, wide * 1.3, e2)) * step(0.05, 0.4, noise(5, seed + 8, 2)) * 0.55; return np.maximum(deep, fine)


def broken():
    big, e, who = chips(26, 11, 0.75, 0.8, 0.045); mid, e2, _ = chips(170, 12, 0.6, 1.0, 0.03); r = np.random.default_rng(5).uniform(-1, 1, who.max() + 1)[who]
    h = 0.42 * norm(big) + 0.20 * norm(mid) + 0.24 * norm(noise(9, 13, 6, 0.58)) + 0.14 * norm(ridge(6, 14, 5)); pits = step(0.42, 0.7, noise(46, 15, 2)) * step(-0.1, 0.35, noise(5, 16, 2)); crack = cracks(16, 17, 0.035); h = norm(h) - 0.12 * pits - 0.42 * crack
    g, _ = grains(26000, 18, 0.7); tone = 0.50 + 0.075 * r + 0.12 * noise(5, 19, 5, 0.6) + 0.06 * g + 0.16 * (norm(h) - 0.5) - 0.20 * crack - 0.08 * pits; warm = noise(4, 20, 4, 0.55); stain = step(0.12, 0.5, noise(3, 21, 4, 0.6)); streak = step(0.25, 0.6, noise(7, 22, 3, 0.5, (2.2, 0.35))) * 0.07
    c = np.stack([tone * (1 + 0.07 * warm + 0.12 * stain), tone * (1 + 0.02 * warm + 0.01 * stain), tone * (1 - 0.06 * warm - 0.14 * stain)], -1) - streak[..., None]; return c, h, 0.86 - 0.10 * g * 0.5 + 0.08 * crack, 1.5


def rolled():
    g, e = grains(15000, 31, 0.8); g2, _ = grains(2600, 32, 1.2); h = 0.5 * norm(noise(4, 33, 5, 0.45)) + 0.03 * noise(70, 41, 2) + 0.004 * g; pits = step(0.50, 0.72, noise(60, 34, 2)); nick = cracks(7, 35, 0.02, 0.12) * step(0.1, 0.4, noise(3, 36, 2)); h = h - 0.10 * pits - 0.22 * nick
    v = np.abs(noise(2, 37, 4, 0.5, (1, 1.8)) + 0.12); vein = (1 - step(0.0, 0.022, v)) * step(-0.1, 0.25, noise(3, 38, 2)); dark = step(0.55, 0.9, g) ; light = step(0.6, 0.95, g2)
    tone = 0.50 + 0.09 * noise(4, 39, 5, 0.55) + 0.05 * g + 0.05 * g2 - 0.10 * dark + 0.09 * light - 0.10 * pits - 0.14 * nick; warm = noise(3, 40, 4); c = np.stack([tone * (1 + 0.06 * warm), tone * (1 + 0.01 * warm), tone * (1 - 0.05 * warm)], -1); c = mix(c, np.array([0.80, 0.79, 0.76]), vein * 0.75); return c, h, 0.70 - 0.14 * light + 0.12 * pits, 0.8


def moss():
    """Cushions, each made of a lot of little stars standing up."""
    r = np.random.default_rng(51); cush, e, who = chips(60, 52, 0.25, 1.0, 0.06); round_ = np.clip(blur(np.clip(e * 1.5, 0, 1) ** 0.6, 7) + 0.25 * noise(9, 56, 3), 0, 1); soft = norm(noise(7, 53, 4)); h = 0.38 * round_ + 0.34 * soft; tip = np.zeros((N, N), np.float32); shade = np.zeros((N, N), np.float32)
    for size, many in ((7, 5200), (5, 9000), (4, 9000)):                      # stars
        for _ in range(many):
            cx, cy = r.integers(0, N, 2); m = size + 1; arms = r.integers(5, 8); a0 = r.uniform(0, 6.28); ys, xs = np.mgrid[-m:m + 1, -m:m + 1]; d = np.hypot(xs, ys) / size; a = np.arctan2(ys, xs); s = np.clip(1 - d, 0, 1) * (0.55 + 0.45 * np.cos(a * arms + a0)); iy, ix = (ys + cy) % N, (xs + cx) % N; up = r.uniform(0.35, 1.0); z = s * up; hit = z > tip[iy, ix]; tip[iy, ix] = np.where(hit, z, tip[iy, ix]); shade[iy, ix] = np.where(hit, r.uniform(-1, 1), shade[iy, ix])
    h = h + 0.34 * tip; t = np.clip(0.10 + 0.50 * norm(h) + 0.55 * tip * (0.6 + 0.4 * round_) + 0.06 * shade, 0, 1); dry = step(0.05, 0.5, noise(4, 55, 4, 0.55))
    c = P.ramp(t, (0.045, 0.060, 0.028), (0.135, 0.175, 0.060), (0.280, 0.335, 0.115), (0.500, 0.540, 0.240)); c = mix(c, c * np.array([1.30, 1.04, 0.80]), dry * 0.7); return c, h, 0.95 - 0.1 * tip, 1.7


def lichen():
    """Crusty rounds, one over the other. Alpha is how much of it there is, so a rock can have as much as it likes."""
    r = np.random.default_rng(71); wob = noise(9, 72, 6, 0.72) * 34; wob2 = noise(9, 73, 6, 0.72) * 34; have = np.zeros((N, N), np.float32); c = np.ones((N, N, 3), np.float32) * np.array([0.52, 0.53, 0.47]); y, x = np.mgrid[0:N, 0:N].astype(np.float32); x += wob; y += wob2
    cols = [(0.58, 0.60, 0.51), (0.65, 0.66, 0.62), (0.50, 0.54, 0.40), (0.60, 0.47, 0.25), (0.33, 0.34, 0.31)]
    for i in range(420):
        cx, cy = r.uniform(0, N, 2); rad = N * (0.007 + 0.050 * r.uniform() ** 3.0); dx = (x - cx + N / 2) % N - N / 2; dy = (y - cy + N / 2) % N - N / 2; d = np.hypot(dx, dy) / rad; w = 1 - step(0.86, 1.0, d); rank = r.uniform(0.15, 1.0); col = np.array(cols[r.choice(5, p=[0.36, 0.26, 0.20, 0.08, 0.10])]); ring = 0.84 + 0.20 * step(0.55, 0.95, d); hit = (w > 0.5) & (rank > have); have = np.where(hit, rank, have); c = np.where(hit[..., None], col * ring[..., None], c)
    crumb = noise(110, 74, 2); c = c * (1 + 0.20 * crumb + 0.10 * noise(30, 75, 2))[..., None]; bite = step(-0.05, 0.45, noise(44, 76, 4, 0.65)); have = have * (1 - 0.8 * bite); return c, have, 0.93 + 0 * have, 0.22


LAYERS = [broken, rolled, moss, lichen]


def one(i):
    c, h, rough, deep = LAYERS[i](); h = h.astype(np.float32); hh = h if LAYERS[i] is lichen else norm(h); k = blur(hh, 0.6); gx = (np.roll(k, -1, 1) - np.roll(k, 1, 1)); gy = (np.roll(k, -1, 0) - np.roll(k, 1, 0)); s = deep * 9.0; nx, ny = -gx * s, gy * s; l = np.sqrt(nx * nx + ny * ny + 1); nx, ny = nx / l, ny / l
    ao = np.clip(1 + 2.6 * np.minimum(hh - blur(hh, 5), 0) + 1.6 * np.minimum(hh - blur(hh, 18), 0), 0.15, 1); return np.concatenate([np.clip(c, 0, 1), hh[..., None]], -1), np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, np.clip(rough + 0 * hh, 0, 1), ao], -1)


def main():
    from multiprocessing import Pool
    with Pool(4) as p: got = p.map(one, range(4))
    sheet = lambda k: np.concatenate([np.concatenate([got[0][k], got[1][k]], 1), np.concatenate([got[2][k], got[3][k]], 1)], 0)
    a, b = [Image.fromarray((sheet(k) * 255 + 0.5).astype(np.uint8), 'RGBA') for k in (0, 1)]
    if '--look' in sys.argv:
        light = np.array([-0.45, 0.55, 0.70]); s = sheet(0); n = sheet(1); nx, ny = n[..., 0] * 2 - 1, n[..., 1] * 2 - 1; nz = np.sqrt(np.clip(1 - nx * nx - ny * ny, 0, 1)); lit = np.clip(nx * light[0] + ny * light[1] + nz * light[2], 0, 1) * 1.05 + 0.25; pic = s[..., :3] * (lit * (0.4 + 0.6 * n[..., 3]))[..., None]; Image.fromarray((np.clip(pic, 0, 1) * 255).astype(np.uint8)).save(sys.argv[sys.argv.index('--look') + 1]); return
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'textures', 'land'); a.save(os.path.join(root, 'close.webp'), lossless=False, quality=93, exact=True); b.save(os.path.join(root, 'close_n.webp'), lossless=False, quality=95, exact=True)


if __name__ == '__main__': main()
