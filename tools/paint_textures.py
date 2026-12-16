"""Hand-painted textures for the game, in the poster's style: chunky, warm, a bit storybook.
Each one starts as a height field (planks, stones, tiles, rock); the colour is then painted over it the way
a texture artist would: base tones per piece, soft light from the top left in a few posterised steps, bright
worn edges, dark crevices, and loose brush strokes on top. Every map tiles.
Writes, for each: <name>.png (colour), <name>_h.png (height, for bump/parallax), <name>_n.png (normal map).
usage: python3 tools/paint_textures.py  (writes assets/textures/painted/)
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

N = 512
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures", "painted")
os.makedirs(OUT, exist_ok=True)
Y, X = np.mgrid[0:N, 0:N].astype(float)


def pnoise(scale, seed, octaves=4):
    """Tileable fractal noise, 0..1 ([scale] = features across the tile)."""
    rng = np.random.default_rng(seed)
    out = np.zeros((N, N)); amp = 1.0; tot = 0.0
    fy = np.fft.fftfreq(N)[:, None]; fx = np.fft.fftfreq(N)[None, :]
    r = np.sqrt(fx ** 2 + fy ** 2)
    for o in range(octaves):
        f0 = scale * (2 ** o) / N
        filt = np.exp(-(r / f0) ** 2)
        w = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(N, N))) * filt))
        w = (w - w.min()) / (w.max() - w.min() + 1e-9)
        out += w * amp; tot += amp; amp *= 0.5
    return out / tot


def roll_grad(h):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
    return gx, gy


def normals(h, strength):
    gx, gy = roll_grad(h)
    n = np.dstack([-gx * strength, gy * strength, np.ones_like(h)])   # (OpenGL-style: green up)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n


def paint(base, h, strength=6.0, steps=4, edge=0.35, cavity=0.5, strokes_seed=0, stroke_amt=0.08):
    """Paint [base] (N,N,3 colour) over height [h]: posterised light, worn edges, dark cavities, strokes."""
    n = normals(h, strength)
    light = np.array([-0.55, 0.6, 0.58]); light /= np.linalg.norm(light)
    lam = np.clip((n * light).sum(2), 0, 1)
    lam = np.round(lam * steps) / steps * 0.7 + lam * 0.3                # (painted steps, softened)
    lap = ndimage.laplace(ndimage.gaussian_filter(h, 1.2, mode="wrap"), mode="wrap")
    convex = np.clip(-lap * 60.0, 0, 1)                                  # worn, catching the light
    concave = np.clip(lap * 40.0, 0, 1)                                  # dirt and shadow in the cracks
    ao = ndimage.gaussian_filter(h, 6, mode="wrap")
    occl = np.clip((ao - h) * 3.0, 0, 1)
    col = base * (0.62 + 0.55 * lam[..., None])
    col = col + edge * convex[..., None] * (1.0 - col) * 0.8
    col = col * (1.0 - cavity * np.clip(concave + occl, 0, 1)[..., None])
    if stroke_amt > 0:                                                   # loose brush strokes
        s = pnoise(40, strokes_seed + 99, 2)
        dirn = ndimage.gaussian_filter(np.random.default_rng(strokes_seed).normal(size=(N, N)), (2.5, 4.0), mode="wrap")
        dirn = np.round(dirn / (dirn.std() + 1e-9) * 1.5) / 1.5                # (dabs of flat colour)
        dirn = (dirn - dirn.mean()) / (dirn.std() + 1e-9)
        col = col * (1.0 + stroke_amt * (dirn * 0.6 + (s - 0.5) * 1.2))[..., None]
    return np.clip(col, 0, 1)


def save(name, col, h, strength=6.0):
    Image.fromarray((col * 255).astype(np.uint8), "RGB").save(os.path.join(OUT, name + ".png"))
    hh = (h - h.min()) / (h.max() - h.min() + 1e-9)
    Image.fromarray((hh * 255).astype(np.uint8), "L").save(os.path.join(OUT, name + "_h.png"))
    n = normals(hh, strength)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8), "RGB").save(os.path.join(OUT, name + "_n.png"))
    print("painted", name)


def cells(count, seed):
    """Tileable Voronoi: distance to the nearest and second-nearest point, and which cell."""
    rng = np.random.default_rng(seed)
    pts = rng.uniform(0, N, (count, 2))
    d1 = np.full((N, N), 1e9); d2 = np.full((N, N), 1e9); idx = np.zeros((N, N), int)
    for i, (px, py) in enumerate(pts):
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                d = np.hypot(X - px - ox, Y - py - oy)
                closer = d < d1
                d2 = np.where(closer, d1, np.minimum(d2, d))
                idx = np.where(closer, i, idx)
                d1 = np.where(closer, d, d1)
    return d1, d2, idx


def rand_per(idx, seed, k=1):
    r = np.random.default_rng(seed).uniform(0, 1, (idx.max() + 1, k))
    return r[idx]


# ---------------------------------------------------------------- timber boards (house walls)
def timber():
    boards = 8; bw = N // boards
    b = (X // bw).astype(int)
    u = (X % bw) / bw
    beam = Y < N * 0.08
    grain = pnoise(6, 3, 3)
    grain = ndimage.zoom(grain, 1, mode="wrap")
    streak = pnoise(3, 4, 4)
    g2 = (np.sin((X * 0.45 + streak * 40.0) * 0.5) * 0.5 + 0.5) ** 2      # (long grain lines up each board)
    h = 1.0 - (2 * u - 1) ** 6                                           # rounded board
    h = h * 0.88 + g2 * 0.05 + grain * 0.07
    h = np.where(beam, 0.95 + grain * 0.05, h)
    h = np.where(np.abs(Y - N * 0.08) < 3, 0.0, h)
    tone = rand_per(b, 5)[..., 0]
    warm = np.array([0.62, 0.38, 0.2]); deep = np.array([0.42, 0.24, 0.13])
    base = warm * (1 - tone[..., None] * 0.5) + deep * (tone[..., None] * 0.5)
    base = base * (0.92 + 0.12 * g2[..., None])
    base = np.where(beam[..., None], np.array([0.34, 0.18, 0.1]) * (0.9 + 0.2 * grain[..., None]), base)
    for ny in (0.3, 0.75):                                               # nails
        for bx in range(boards):
            cx, cy = bx * bw + bw * 0.5, ny * N
            m = np.hypot(X - cx, Y - cy) < 4
            h = np.where(m, 1.0, h); base = np.where(m[..., None], np.array([0.2, 0.18, 0.18]), base)
    col = paint(base, h, 7.0, 4, 0.4, 0.55, 11, 0.1)
    save("timber", col, h, 7.0)


# ---------------------------------------------------------------- wood planks (props, floors, crates)
def planks():
    rows = 6; rh = N // rows
    r = (Y // rh).astype(int)
    off = rand_per(r, 8)[..., 0] * N
    xs = (X + off) % N
    seg = (xs // (N / 2)).astype(int) + r * 2
    v = (Y % rh) / rh
    streak = pnoise(4, 9, 4)
    g = (np.sin((Y * 0.5 + streak * 45.0) * 0.5) * 0.5 + 0.5) ** 2
    h = (1.0 - (2 * v - 1) ** 6) * 0.9 + g * 0.05
    h = np.where((xs % (N / 2)) < 3, 0.0, h)
    tone = rand_per(seg, 12)[..., 0]
    base = np.array([0.66, 0.45, 0.26]) * (0.75 + 0.35 * tone[..., None]) * (0.92 + 0.12 * g[..., None])
    col = paint(base, h, 7.0, 4, 0.4, 0.55, 13, 0.1)
    save("planks", col, h, 7.0)


# ---------------------------------------------------------------- cobbles (paths, plinths, walls)
def cobbles():
    d1, d2, idx = cells(70, 21)
    edge = d2 - d1
    h = np.clip(edge / 18.0, 0, 1) ** 0.6                                # rounded stones, sunk joints
    h = h * (0.85 + 0.15 * pnoise(20, 22, 3))
    t = rand_per(idx, 23, 3)
    stones = [np.array([0.62, 0.58, 0.55]), np.array([0.55, 0.52, 0.52]), np.array([0.66, 0.6, 0.52]), np.array([0.5, 0.5, 0.56])]
    base = np.zeros((N, N, 3))
    k = (t[..., 0] * len(stones)).astype(int)
    for i, c in enumerate(stones):
        base += (k == i)[..., None] * c
    base = base * (0.85 + 0.3 * t[..., 1:2])
    joint = edge < 3.5
    base = np.where(joint[..., None], np.array([0.25, 0.24, 0.26]), base)
    col = paint(base, h, 9.0, 4, 0.45, 0.5, 24, 0.07)
    save("cobbles", col, h, 9.0)


# ---------------------------------------------------------------- roof tiles (tinted per roof)
def tiles():
    cols_ = 6; rows = 5
    cw = N / cols_; rh = N / rows
    rr = (Y // rh).astype(int)
    u = (X % cw) / cw; v = (Y % rh) / rh
    barrel = np.sqrt(np.clip(1 - (2 * u - 1) ** 2, 0, 1))                # a round-backed tile in each column
    trough = 1.0 - np.sqrt(np.clip(1 - (2 * ((u + 0.5) % 1.0) - 1) ** 2, 0, 1))
    h = np.maximum(barrel * 0.9, trough * 0.25) * (0.6 + 0.4 * v)        # rising down to the lip
    h = np.where(v > 0.9, h * (1.0 - (v - 0.9) * 8), h)                  # the shadow under each lip
    h = h + pnoise(30, 31, 2) * 0.04
    t = rand_per(((X // cw).astype(int) + rr * cols_), 32)[..., 0]
    base = np.array([0.62, 0.64, 0.68]) * (0.85 + 0.25 * t[..., None])
    col = paint(base, h, 6.0, 4, 0.55, 0.5, 33, 0.06)
    save("tiles", col, h, 6.0)


# ---------------------------------------------------------------- rock (cliffs, crags, boulders)
def rock():
    strata = pnoise(3, 41, 3)
    yy = Y + strata * 110.0                                             # layers, warped
    band = np.sin(yy * 2 * np.pi * 6 / N) * 0.5 + 0.5
    fine = np.sin(yy * 2 * np.pi * 19 / N + pnoise(8, 47, 2) * 6.0) * 0.5 + 0.5
    ledge = np.clip(band * 1.8 - 0.5, 0, 1)                             # flat-topped ledges, steps between
    joints = np.abs(np.sin((X + pnoise(4, 48, 3) * 80.0) * 2 * np.pi * 5 / N))
    joints = np.clip((joints - 0.94) * 12.0, 0, 1) * (pnoise(6, 49, 2) > 0.45)   # a few vertical cracks
    h = ledge * 0.45 + fine * 0.12 + pnoise(14, 43, 4) * 0.35 - joints * 0.25
    tone = pnoise(4, 44, 3)
    base = np.array([0.55, 0.53, 0.57]) * (0.82 + 0.28 * tone[..., None])
    base = base * (0.9 + 0.18 * band[..., None])
    base = base + np.array([0.07, 0.035, 0.0]) * pnoise(5, 45, 2)[..., None]   # (warm stains)
    col = paint(base, h, 8.0, 4, 0.45, 0.55, 46, 0.1)
    save("rock", col, h, 8.0)


# ---------------------------------------------------------------- snow (soft, blue in the dips, sparkly)
def snow():
    h = pnoise(6, 51, 4) * 0.7 + pnoise(30, 52, 2) * 0.3
    base = np.ones((N, N, 3)) * np.array([0.93, 0.95, 1.0])
    col = paint(base, h, 4.0, 3, 0.2, 0.25, 53, 0.04)
    col = col * np.array([0.97, 0.98, 1.0]) + np.array([-0.06, -0.02, 0.03]) * (1 - h)[..., None]   # blue shadows
    rng = np.random.default_rng(54)
    sp = rng.uniform(size=(N, N)) > 0.9985
    col[sp] = 1.0                                                        # sparkle
    save("snow", np.clip(col, 0, 1), h, 4.0)


if __name__ == "__main__":
    timber(); planks(); cobbles(); tiles(); rock(); snow()
