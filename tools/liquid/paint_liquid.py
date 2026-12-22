#!/usr/bin/env python3
"""Makes what water needs to look like water: assets/textures/liquid/{waves,foam}.png

waves  32 moments of a patch of rippled water, 8 across and 4 down, that loops and tiles. It's a real sea: hundreds of ripples of every length, each
       going at the speed that length goes at (gravity for the long ones, surface tension for the short), added up. r, g: which way it slopes;
       b: how high; a: the light it throws on the bottom, worked out by bending a few million rays through it.
foam   r: lace, in order, so that anywhere below [share] is foam gives just that share of it; g: the bubbles in it; b: where it gathers.

    python3 tools/liquid/paint_liquid.py            (then: godot --headless --path . --import)
"""
import numpy as np, sys, os
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
OUT = os.path.join(os.path.dirname(__file__), "../../assets/textures/liquid"); N, FRAMES, TILE, LOOP = 128, 32, 2.4, 3.2
rng = np.random.default_rng(7)

def waves():
    k = np.fft.fftfreq(N, 1.0 / N) * 2 * np.pi / TILE; kx, kz = np.meshgrid(k, k); q = np.hypot(kx, kz); q[0, 0] = 1e-6; way = np.arctan2(kz, kx)
    size = q ** -2.9 * np.exp(-(3.2 / q) ** 2) * np.exp(-(q / 95.0) ** 2) * (0.35 + 0.65 * np.cos(way / 2.0 - 0.8) ** 2); size[0, 0] = 0
    h0 = size * (rng.normal(size=(N, N)) + 1j * rng.normal(size=(N, N))); h1 = np.conj(np.roll(np.flip(h0), 1, (0, 1)))
    speed = np.sqrt(9.8 * q + 7.4e-5 * q ** 3); speed = np.maximum(np.round(speed / (2 * np.pi / LOOP)), 1) * 2 * np.pi / LOOP; fr = []
    for i in range(FRAMES):
        t = i * LOOP / FRAMES; h = h0 * np.exp(1j * speed * t) + h1 * np.exp(-1j * speed * t); fr.append([np.fft.ifft2(h).real, np.fft.ifft2(1j * kx * h).real, np.fft.ifft2(1j * kz * h).real])
    fr = np.array(fr); steep = np.sqrt((fr[:, 1:] ** 2).mean()); fr *= 0.16 / steep; print("slope: usual 0.16, most %.2f; height: most %.3f m" % (np.abs(fr[:, 1:]).max(), np.abs(fr[:, 0]).max()))
    up = 6; M = N * up; g = (np.arange(M) + 0.5) / up - 0.5; gz, gx = np.meshgrid(g, g, indexing="ij"); sheet = Image.new("RGBA", (N * 8, N * 4))
    for i, (h, sx, sz) in enumerate(fr):
        bend = lambda s: map_coordinates(gaussian_filter(s, 0.8, mode="wrap"), [gz, gx], order=1, mode="grid-wrap") * 0.25 * 1.15 / TILE * N        # (over 1.15 m of water)
        x = (gx - bend(sx)) % N; z = (gz - bend(sz)) % N; light = np.histogram2d(z.ravel(), x.ravel(), N, [[0, N], [0, N]])[0] / up ** 2; light = gaussian_filter(light, 0.55, mode="wrap")
        a = np.dstack([sx / 0.7 * 0.5 + 0.5, sz / 0.7 * 0.5 + 0.5, h / 0.12 * 0.5 + 0.5, light / 4.0]); sheet.paste(Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA"), ((i % 8) * N, (i // 8) * N))
    sheet.save(os.path.join(OUT, "waves.png")); return sheet

def spots(n, m): p = rng.random((n, 2)); return p, cKDTree(p, boxsize=1.0)

def foam():
    M = 512; g = (np.arange(M) + 0.5) / M; z, x = np.meshgrid(g, g, indexing="ij")
    def soft(cut): f = np.fft.fft2(rng.normal(size=(M, M))); k = np.hypot(*np.meshgrid(np.fft.fftfreq(M, 1 / M), np.fft.fftfreq(M, 1 / M))); r = np.fft.ifft2(f * np.exp(-(k / cut) ** 2)).real; return r / r.std()
    wx, wz = soft(5) * 0.022 + soft(14) * 0.006, soft(5) * 0.022 + soft(14) * 0.006; lace = np.zeros((M, M))
    for n, much in [(34, 1.0), (150, 0.74), (700, 0.50), (3200, 0.30)]:
        t = spots(n, 0)[1]; d = t.query(np.stack([(z + wz) % 1, (x + wx) % 1], -1).reshape(-1, 2), k=2)[0]; e = ((d[:, 1] - d[:, 0]) * np.sqrt(n)).reshape(M, M); lace = np.maximum(lace, much * np.exp(-e / 0.16) + 0.10 * much * np.exp(-e / 0.5))
    lace += 0.16 * soft(6) + 0.05 * soft(60); order = np.argsort(np.argsort(-lace.ravel())).reshape(M, M) / (M * M - 1.0)
    bub = np.zeros((M, M))
    for n, r in [(900, 0.013), (3600, 0.0068), (12000, 0.0036)]:
        d, i = spots(n, 0)[1].query(np.stack([z, x], -1).reshape(-1, 2)); d = (d / r).reshape(M, M); bub = np.maximum(bub, np.where(d < 1, 0.35 + 0.65 * d ** 3, 0) * 0.9)
    gather = soft(4); gather = (gather - gather.min()) / np.ptp(gather); Image.fromarray((np.dstack([order, bub, gather]) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(OUT, "foam.png"))

def ice():
    """Lake ice, 4 m of it: r where it's cracked, g air frozen in, b how cloudy, a scuffs and blown snow (which way the wind went)."""
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "land")); import paint_ground as P; n = P.N
    def split(count, seed, wide, warp, some):                                  # sharp on one side, feathered on the other, like a real one
        h, e, who = P.chips(count, seed, 0.3, 1.0, warp); here = P.step(some, some + 0.3, P.noise(3, seed + 5, 3)); line = np.exp(-(e / wide) ** 1.2); lean = np.random.default_rng(seed).uniform(0.0, 1.0, who.max() + 1)[who]; veil = np.exp(-e / (0.05 + 0.22 * lean)) * 0.34 * lean; return np.maximum(line, veil * P.step(-0.4, 0.5, P.noise(24, seed + 6, 3))) * here
    crack = np.maximum.reduce([split(9, 81, 0.012, 0.10, -0.5), split(40, 82, 0.020, 0.07, -0.15) * 0.75, split(210, 83, 0.035, 0.04, 0.05) * 0.5])
    r = np.random.default_rng(84); air = np.zeros((n, n), np.float32); y, x = np.mgrid[-16:17, -16:17]; where = np.argwhere(P.noise(4, 85, 3) + 0.35 * P.noise(11, 86, 2) > 0.22)
    for _ in range(2400):
        c = where[r.integers(len(where))] + r.integers(-6, 7, 2); rad = 1.4 + 11 * r.uniform() ** 5; d = np.hypot(x, y) / rad; disc = np.clip((1.05 - d) * rad, 0, 1) * (0.42 + 0.5 * np.clip(d, 0, 1) ** 4) * r.uniform(0.5, 1.0); iy, ix = np.ix_((y[:, 0] + c[0]) % n, (x[0] + c[1]) % n); air[iy, ix] = np.maximum(air[iy, ix], disc)
    cloud = P.noise(3, 87, 6, 0.58); cloud = np.argsort(np.argsort(cloud.ravel())).reshape(n, n) / (n * n - 1.0); scuff = P.norm(P.noise(5, 88, 5, 0.6, (0.6, 3.0)) + 0.5 * P.noise(4, 89, 4)); Image.fromarray((np.clip(np.dstack([crack, air, cloud, scuff]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, "ice.png"))


os.makedirs(OUT, exist_ok=True)
if "ice" in sys.argv[1:]: ice()                                                # (just the ice)
else: waves(); foam(); ice()
