#!/usr/bin/env python3
"""Paint the billows that smoke is made of (scripts/props/smoke_plume.gd). Tiles in both directions.

    python3 tools/paint_smoke.py [assets/textures/weather/smoke_billow.png]

red: how thick, round lumps on round lumps. green, blue: which way that slopes (0.5 is flat), so light can roll over it.
"""
import sys
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(7)
yy, xx = np.mgrid[0:N, 0:N] / N


def lumps(cells):
    """Domes round scattered points: like cauliflower."""
    pts = (np.stack(np.meshgrid(np.arange(cells), np.arange(cells)), -1).reshape(-1, 2) + rng.random((cells * cells, 2))) / cells
    near = np.full((N, N), 9.0)
    for px, py in pts:
        dx = np.abs(xx - px); dy = np.abs(yy - py)
        dx = np.minimum(dx, 1 - dx); dy = np.minimum(dy, 1 - dy)
        near = np.minimum(near, (dx * dx + dy * dy) * cells * cells)
    return np.sqrt(np.clip(1.0 - near / 1.15, 0, 1))


def soft(power, seed):
    """Drifts of thick and thin, from filtered noise."""
    f = np.fft.fft2(np.random.default_rng(seed).normal(size=(N, N)))
    k = np.hypot(*np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N)); k[0, 0] = 1e9
    v = np.real(np.fft.ifft2(f / k ** power)); v -= v.min()
    return v / v.max()


h = 0.42 * lumps(4) + 0.26 * lumps(8) + 0.14 * lumps(16) + 0.30 * soft(1.9, 3)
h = (h - np.percentile(h, 1)) / (np.percentile(h, 99) - np.percentile(h, 1)); h = np.clip(h, 0, 1)
k = np.exp(-0.5 * (np.fft.fftfreq(N)[:, None] ** 2 + np.fft.fftfreq(N)[None, :] ** 2) * (2 * np.pi * 1.6) ** 2)
s = np.real(np.fft.ifft2(np.fft.fft2(h) * k))
gx = (np.roll(s, 1, 1) - np.roll(s, -1, 1)) * 5.5; gy = (np.roll(s, -1, 0) - np.roll(s, 1, 0)) * 5.5      # up is up
rgb = np.stack([h, np.clip(gx * 0.5 + 0.5, 0, 1), np.clip(gy * 0.5 + 0.5, 0, 1)], -1)
Image.fromarray((rgb * 255 + 0.5).astype(np.uint8)).save(sys.argv[1] if len(sys.argv) > 1 else "assets/textures/weather/smoke_billow.png", optimize=True)
