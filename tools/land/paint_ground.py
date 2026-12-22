"""Paints what the ground is made of: rock, cobbles, earth, loose stones, grass, mud, snow and ash. All from nothing (numpy), all in
the game's own painted look, and each one meets itself at the edges.

    python3 tools/land/paint_ground.py            writes assets/textures/land/ground.webp and ground_n.webp
    python3 tools/land/paint_ground.py --look a.png   a picture of them all, two tiles across, to judge them by
    python3 tools/land/paint_ground.py --size 512     smaller ones

ground.webp is 4 x 2 pictures: colour, and in alpha how high it stands. ground_n.webp: which way it faces (red, green), how rough it
is (blue) and how much light gets in (alpha). Godot cuts them up into texture arrays (see the .import files). To add a material, write a
function that returns (colour, height, roughness), add it to LAYERS and give the shader a number for it (shaders/land.gdshader)."""
import sys
import numpy as np
from PIL import Image

N = 1024


def fade(t):
    return t * t * t * (t * (t * 6 - 15) + 10)


def noise(cells, seed, octaves=1, gain=0.5, stretch=(1, 1)):
    """Gradient noise that repeats; about -1..1. `cells` lumps to a side."""
    out = np.zeros((N, N), np.float32); size = 1.0; total = 0.0
    for o in range(octaves):
        r = np.random.default_rng(seed * 131 + o); cx, cy = max(1, int(cells * stretch[0] * 2 ** o)), max(1, int(cells * stretch[1] * 2 ** o))
        if max(cx, cy) > N // 3: break
        a = r.uniform(0, 2 * np.pi, (cy, cx)); gx, gy = np.cos(a), np.sin(a)
        x, y = np.arange(N) * cx / N, np.arange(N) * cy / N; xi, yi = x.astype(int), y.astype(int); xf, yf = (x - xi)[None, :], (y - yi)[:, None]
        def dot(dx, dy):
            iy, ix = np.ix_((yi + dy) % cy, (xi + dx) % cx); return gx[iy, ix] * (xf - dx) + gy[iy, ix] * (yf - dy)
        u, v = fade(xf), fade(yf); out += size * ((dot(0, 0) * (1 - u) + dot(1, 0) * u) * (1 - v) + (dot(0, 1) * (1 - u) + dot(1, 1) * u) * v) * 1.5; total += size; size *= gain
    return out / total


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def warped(img, dx, dy):
    """[img] looked up a little to one side (in pixels), wrapping round."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32); x = (x + dx) % N; y = (y + dy) % N; x0, y0 = x.astype(int) % N, y.astype(int) % N; x1, y1 = (x0 + 1) % N, (y0 + 1) % N; fx, fy = x - np.floor(x), y - np.floor(y)
    if img.ndim == 3: fx, fy = fx[..., None], fy[..., None]
    return (img[y0, x0] * (1 - fx) + img[y0, x1] * fx) * (1 - fy) + (img[y1, x0] * (1 - fx) + img[y1, x1] * fx) * fy


def chips(count, seed, tilt=1.0, squash=1.0, warp=0.0):
    """Broken faces: the plane is split into cells, and each cell is a flat facet leaning its own way. Returns height, edge (0 at the crack), id."""
    r = np.random.default_rng(seed); g = max(2, int(round(count ** 0.5))); gy = max(2, int(round(g * squash))); pts = (np.stack(np.meshgrid(np.arange(g), np.arange(gy)), -1).reshape(-1, 2) + r.uniform(0.05, 0.95, (g * gy, 2))) / [g, gy]; lean = r.normal(0, tilt, (g * gy, 2)); up = r.uniform(0, 1, g * gy)
    y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N
    if warp: x = x + warp * noise(5, seed + 1, 3); y = y + warp * noise(5, seed + 2, 3)
    x, y = x % 1.0, y % 1.0; best = np.full((N, N), 9.0, np.float32); two = best.copy(); h = np.zeros((N, N), np.float32); who = np.zeros((N, N), np.int32); cx, cy = (x * g).astype(int), (y * gy).astype(int)
    for oy in (-1, 0, 1, 2, -2):
        for ox in (-1, 0, 1, 2, -2):
            if abs(ox) == 2 and abs(oy) == 2: continue
            ix, iy = cx + ox, cy + oy; k = (iy % gy) * g + ix % g; dx = (x - (pts[k, 0] + np.floor_divide(ix, g))) * g; dy = (y - (pts[k, 1] + np.floor_divide(iy, gy))) * gy; d = dx * dx + dy * dy; near = d < best
            two = np.where(near, best, np.minimum(two, d)); h = np.where(near, up[k] + lean[k, 0] * dx + lean[k, 1] * dy, h); who = np.where(near, k, who); best = np.where(near, d, best)
    return h, np.sqrt(two) - np.sqrt(best), who


def stones(sizes, seed, flat=0.45, base=None, sink=0.35):
    """A heap of stones, the biggest first: each an uneven many-sided lump. Returns height, id (-1: none), how far in from its edge."""
    r = np.random.default_rng(seed); h = np.zeros((N, N), np.float32) if base is None else base.copy(); who = np.full((N, N), -1, np.int32); inn = np.zeros((N, N), np.float32); n = 0
    for size, many in sizes:
        for _ in range(many):
            rad = size * N * r.uniform(0.75, 1.25); c = r.uniform(0, N, 2); a = r.uniform(0, np.pi); long = r.uniform(1.0, 1.55); m = int(rad * long * 1.35) + 2; ys, xs = np.arange(-m, m + 1), np.arange(-m, m + 1); X, Y = np.meshgrid(xs, ys); u = (X * np.cos(a) + Y * np.sin(a)) / (rad * long); v = (-X * np.sin(a) + Y * np.cos(a)) / rad
            sides = r.integers(6, 10); ang = np.sort(r.uniform(0, 2 * np.pi, sides)); reach = r.uniform(0.80, 1.05, sides); d = np.max([(u * np.cos(q) + v * np.sin(q)) / w for q, w in zip(ang, reach)], axis=0); d = np.maximum(d, np.hypot(u, v) * 0.92)
            top = np.clip(1 - np.clip(d, 0, 1) ** 3.2, 0, 1) ** 0.62; tip = r.normal(0, 0.16, 2); top = top * (1 + tip[0] * u + tip[1] * v)
            iy, ix = np.ix_((ys + int(c[1])) % N, (xs + int(c[0])) % N); ground = h[int(c[1]) % N, int(c[0]) % N]; z = ground * sink + top * rad / N * flat * 10; hit = (d < 1) & (z > h[iy, ix]); h[iy, ix] = np.where(hit, z, h[iy, ix]); who[iy, ix] = np.where(hit, n, who[iy, ix]); inn[iy, ix] = np.where(hit, 1 - d, inn[iy, ix]); n += 1
    return h, who, inn


def strokes(seed, many=2600, long=0.05, wide=0.008, angle=None, bend=0.6):
    """Dabs of a brush, -1..1: what makes it look painted, not photographed."""
    r = np.random.default_rng(seed); out = np.zeros((N, N), np.float32); turn = noise(3, seed + 3, 2) * np.pi * bend
    for _ in range(many):
        c = r.integers(0, N, 2); a = (angle if angle is not None else 0.6) + turn[c[1], c[0]] + r.normal(0, 0.25); L, W = long * N * r.uniform(0.5, 1.3), wide * N * r.uniform(0.6, 1.5); m = int(L) + 2; ys = xs = np.arange(-m, m + 1); X, Y = np.meshgrid(xs, ys); u = (X * np.cos(a) + Y * np.sin(a)) / L; v = (-X * np.sin(a) + Y * np.cos(a)) / W + 0.8 * u * u; k = np.clip(1.4 * (1 - np.sqrt(np.maximum(u * u + v * v * (1 + 0.8 * np.clip(u, -1, 1)), 0))), 0, 1); iy, ix = np.ix_((ys + c[1]) % N, (xs + c[0]) % N); out[iy, ix] = out[iy, ix] * (1 - k * 0.85) + k * 0.85 * r.uniform(-1, 1)
    return out


def blur(a, r):
    f = np.fft.fftfreq(N); g = np.exp(-2 * (np.pi * r) ** 2 * (f[None, :] ** 2 + f[:, None] ** 2)); return np.real(np.fft.ifft2(np.fft.fft2(a) * g)).astype(np.float32)


def mix(a, b, t):
    return np.asarray(a, np.float32) * (1 - t[..., None]) + np.asarray(b, np.float32) * t[..., None]


def norm(h):
    a, b = np.percentile(h, [0.5, 99.5]); return np.clip((h - a) / (b - a), 0, 1)


def ramp(t, *cols):
    """A colour from a row of them, 0 the first and 1 the last."""
    t = np.clip(t, 0, 1) * (len(cols) - 1); i = np.minimum(t.astype(int), len(cols) - 2); c = np.asarray(cols, np.float32); f = (t - i)[..., None]; return c[i] * (1 - f) + c[i + 1] * f


def shade(col, h, seed, light=0.30, hollow=0.45, dab=0.07):
    """Light from the top left, dark in the cracks, and brush marks: the light's painted in, softly, as it is on the poster."""
    k = N / 1024; g = blur(h, 1.2 * k); lit = (np.roll(g, 3, 1) - np.roll(g, -3, 1)) + (np.roll(g, 3, 0) - np.roll(g, -3, 0)); lit = np.tanh(-lit * 6.0 * k); deep = np.clip((blur(h, 14 * k) - h) * 2.6, 0, 1); edge = np.clip((h - blur(h, 5 * k)) * 5.0, 0, 1); b = strokes(seed)
    return np.clip(col * (1 + light * 0.55 * lit + dab * b)[..., None] * (1 - hollow * deep)[..., None] + (edge * 0.10)[..., None] * [1.0, 0.98, 0.92], 0, 1)


def blocks(across, down, seed, warp=0.03, lean=0.5):
    """Rock that has split downwards: columns of uneven width, each broken off at heights of its own, every block set further out or in
    than its neighbours and leaning its own way. Returns height, how far from the nearest split (in shares of the picture), id."""
    r = np.random.default_rng(seed); y, x = np.mgrid[0:N, 0:N].astype(np.float32) / N; x = (x + warp * noise(4, seed + 1, 4) + 0.35 * warp * noise(14, seed + 3, 2)) % 1.0; y = (y + warp * 1.4 * noise(5, seed + 2, 3)) % 1.0
    wide = r.uniform(0.45, 1.6, across); edge = np.concatenate([[0], np.cumsum(wide) / wide.sum()]); c = np.clip(np.searchsorted(edge, x, side="right") - 1, 0, across - 1); left, right = x - edge[c], edge[c + 1] - x
    tall = r.uniform(0.35, 1.8, (across, down)); cut = np.cumsum(tall, 1) / tall.sum(1, keepdims=True); off = r.uniform(0, 1, across); yy = (y + off[c] + (left - right) * r.normal(0, 0.5, across)[c]) % 1.0      # (the breaks slope)
    b = np.zeros((N, N), np.int32); up = yy.copy(); low = np.full((N, N), 1.0, np.float32)
    for k in range(down): over = yy >= cut[c, k]; b += over; up = np.where(over, yy - cut[c, k], up); low = np.where(~over & (low == 1.0), cut[c, k] - yy, low)
    b = np.minimum(b, down - 1); who = c * down + b; out = r.uniform(0, 1, across * down); tip = r.normal(0, lean, (across * down, 2)); u = (left - right) * across * 0.5; v = (up - low) * down * 0.5
    return (out[who] + tip[who, 0] * u + (tip[who, 1] + 0.25) * v).astype(np.float32), np.minimum(np.minimum(left, right), np.minimum(up, low) * 0.8).astype(np.float32), who


def rock():
    big, e1, id1 = blocks(5, 3, 11, 0.045, 0.35); mid, e2, id2 = blocks(13, 6, 12, 0.028, 0.45); fine, e3, id3 = blocks(37, 15, 13, 0.014, 0.5); lump = noise(4, 14, 5); grit = noise(26, 16, 4)
    h = norm(1.0 * big + 0.55 * mid + 0.17 * fine + 0.40 * lump + 0.09 * grit); some = step(-0.15, 0.35, noise(5, 15, 3))      # (a split shows here and there, not all round every block)
    crack = np.maximum((1 - step(0.0, 0.0065, e1)) * (0.35 + 0.65 * some), 0.55 * (1 - step(0.0, 0.0035, e2)) * some); h = np.clip(h - 0.20 * crack, 0, 1); dice = lambda q, who: np.random.default_rng(q).uniform(0, 1, 4096)[who]
    tone = 0.34 * h + 0.26 * dice(5, id1) + 0.24 * dice(6, id2) + 0.10 * dice(7, id3) + 0.16 * (noise(6, 17, 4) + 0.3) + 0.07 * strokes(18, 2600, 0.05, 0.007, 1.5)
    col = ramp(tone, [.27, .29, .325], [.375, .39, .42], [.48, .487, .50], [.60, .597, .59]); warm = np.clip(step(-0.1, 0.5, noise(4, 20, 4)) * 0.8 + 0.25 * (dice(8, id2) - 0.5), 0, 1); col = mix(col, col * [1.10, 1.01, 0.90], warm)
    ledge = np.clip(blur(h, 1.5) - np.roll(blur(h, 1.5), 6 * N // 1024, 0), 0, 0.12) / 0.12; col = mix(col, np.clip(col * 1.16 + 0.03, 0, 1), 0.6 * ledge)      # light along the top of whatever sticks out
    col = mix(col, col * 0.52, 0.75 * blur(crack, 0.7)); return shade(col, h, 19, 0.30, 0.34), h, np.full((N, N), 0.86, np.float32) - 0.1 * h


def cobbles():
    base = norm(noise(9, 21, 4)) * 0.05; h, e, who = chips(90, 22, 0.10, 1.0, 0.02); r = np.random.default_rng(23); t = r.uniform(0, 1, 4096)[who]; top = step(0.02, 0.30, e) ** 0.7; h = norm(top * (0.75 + 0.18 * t + 0.10 * h) + base + 0.05 * noise(16, 24, 4)); worn = noise(10, 25, 4)
    col = ramp(0.2 + 0.6 * t + 0.25 * worn, [.36, .36, .39], [.48, .47, .47], [.60, .57, .53], [.66, .62, .56]); joint = 1 - step(0.02, 0.17, e); col = mix(col, ramp(norm(noise(24, 26, 3)), [.30, .27, .22], [.42, .37, .29], [.36, .39, .25]), joint); return shade(col, h, 27, 0.36, 0.55), h, 0.80 - 0.18 * top


def earth():
    lump = noise(5, 31, 5); pack = noise(18, 32, 4); h0 = 0.10 + 0.13 * norm(lump) + 0.06 * norm(pack); h, who, inn = stones([(0.014, 10), (0.009, 110), (0.0055, 700)], 33, 0.30, h0.astype(np.float32), 0.75); r = np.random.default_rng(34); t = r.uniform(0, 1, 4096)
    col = ramp(0.5 + 0.55 * lump + 0.3 * pack, [.33, .265, .21], [.43, .35, .275], [.52, .44, .345], [.60, .52, .415]); s = who >= 0; st = ramp(t[np.maximum(who, 0)], [.40, .36, .32], [.50, .45, .38], [.60, .55, .47]); col = np.where(s[..., None], st, col); _, e, _ = chips(60, 35, 0.2, 1.0, 0.05); crack = (1 - step(0, 0.035, e)) * step(0.05, 0.35, noise(4, 36, 2)) * ~s; col = col * (1 - 0.35 * crack)[..., None]; h = norm(h) - 0.12 * crack; h = np.clip(h, 0, 1)
    return shade(col, h, 37, 0.30, 0.40, 0.09), h, np.full((N, N), 0.92, np.float32)


def loose():
    h, who, inn = stones([(0.075, 26), (0.05, 70), (0.032, 220), (0.02, 700), (0.011, 1500)], 41, 0.42, (0.02 * norm(noise(12, 42, 3))).astype(np.float32), 0.45); r = np.random.default_rng(43); t = r.uniform(0, 1, 8192)[np.maximum(who, 0)]; h = norm(h); warm = r.uniform(0, 1, 8192)[np.maximum(who, 0)]
    col = ramp(0.75 * t + 0.25 * norm(noise(14, 44, 4)), [.31, .33, .38], [.43, .44, .47], [.55, .54, .53], [.67, .64, .59]); col = mix(col, col * [1.10, 0.98, 0.84], step(0.6, 0.9, warm)); col = np.where((who < 0)[..., None], np.asarray([.27, .25, .23], np.float32), col); return shade(col, h, 45, 0.40, 0.60), h, np.full((N, N), 0.84, np.float32)


def grass():
    soil = norm(noise(8, 51, 4)); r = np.random.default_rng(52); h = 0.15 * soil; h = h.astype(np.float32); t = np.zeros((N, N), np.float32); lean = noise(3, 53, 2) * 2.4
    for _ in range(9000):                                                     # blades and little leaves, laid over each other
        c = r.integers(0, N, 2); a = lean[c[1], c[0]] + r.normal(0, 0.55) - 1.2; L = N * r.uniform(0.012, 0.032); W = N * r.uniform(0.0022, 0.0042); m = int(L) + 2; ys = xs = np.arange(-m, m + 1); X, Y = np.meshgrid(xs, ys); u = (X * np.cos(a) + Y * np.sin(a)) / L; v = (-X * np.sin(a) + Y * np.cos(a)) / W + 1.6 * u * u; k = (np.abs(u) < 1) & (np.abs(v) < 1 - 0.8 * np.clip(u, 0, 1)); z = r.uniform(0.25, 0.9) + 0.12 * u; iy, ix = np.ix_((ys + c[1]) % N, (xs + c[0]) % N); hit = k & (z > h[iy, ix]); h[iy, ix] = np.where(hit, z, h[iy, ix]); t[iy, ix] = np.where(hit, np.clip(z * 0.75 + r.uniform(-0.15, 0.25) + 0.2 * u, 0, 1), t[iy, ix])
    col = ramp(t + 0.18 * noise(5, 54, 3), [.12, .15, .10], [.18, .24, .14], [.27, .33, .18], [.38, .42, .24], [.51, .51, .32]); return shade(col, h, 55, 0.16, 0.35, 0.05), norm(h), np.full((N, N), 0.93, np.float32)


def mud():
    big = noise(5, 61, 4); lump, e, _ = chips(120, 62, 0.35, 1.0, 0.06); h = norm(0.9 * big + 0.28 * lump * step(0, 0.3, e) + 0.35 * noise(16, 63, 4)); h = blur(h, 2.5 * N / 1024); r = np.random.default_rng(64)
    for _ in range(5):                                                        # (an old print or two; fresh ones are made while you walk)
        c = r.integers(0, N, 2); a = r.uniform(0, 6.28); s = N * r.uniform(0.026, 0.040); m = int(s * 1.8); ys = xs = np.arange(-m, m + 1); X, Y = np.meshgrid(xs, ys); u = (X * np.cos(a) + Y * np.sin(a)) / s; v = (-X * np.sin(a) + Y * np.cos(a)) / s; d = np.minimum(np.hypot((u - 0.36) / 0.42, v / 0.95), np.hypot((u + 0.36) / 0.42, v / 0.95)); iy, ix = np.ix_((ys + c[1]) % N, (xs + c[0]) % N); h[iy, ix] += -0.30 * (1 - step(0.7, 1.05, d)) + 0.16 * step(0.85, 1.15, d) * (1 - step(1.2, 1.8, d))
    h = norm(h); col = ramp(0.85 * h + 0.2 * noise(20, 65, 3), [.14, .10, .075], [.22, .16, .115], [.31, .235, .165], [.40, .31, .22]); return shade(col, h, 66, 0.42, 0.30, 0.08), h, 0.22 + 0.45 * step(0.25, 0.7, h)


def snow():
    drift = noise(3, 71, 3, 0.45, (1, 2)); rip = noise(6, 72, 3, 0.5, (1, 3)); h = norm(1.0 * drift + 0.35 * warped(rip, 30 * drift, 40 * drift) + 0.06 * noise(60, 73, 2)); crust, e, _ = chips(70, 74, 0.25, 1.0, 0.08); h = norm(h + 0.05 * crust * step(0.1, 0.4, noise(4, 75, 2)))
    col = ramp(0.9 * h + 0.12 * strokes(76, 1800, 0.07, 0.013, 0.2), [.74, .81, .91], [.85, .90, .96], [.94, .96, .985], [.99, .99, 1.0]); return shade(col, h, 77, 0.10, 0.12, 0.02), h, np.full((N, N), 0.70, np.float32)


def ash():
    big = noise(5, 81, 5); h, who, inn = stones([(0.03, 30), (0.016, 160), (0.008, 600)], 82, 0.30, (0.10 + 0.14 * norm(big)).astype(np.float32), 0.6); t = np.random.default_rng(83).uniform(0, 1, 4096)[np.maximum(who, 0)]; h = norm(h); col = ramp(norm(big + 0.4 * noise(20, 84, 3)), [.17, .16, .17], [.27, .25, .25], [.38, .36, .35]); col = np.where((who >= 0)[..., None], ramp(t, [.12, .11, .12], [.24, .20, .19], [.36, .28, .24]), col); return shade(col, h, 85, 0.30, 0.5), h, np.full((N, N), 0.93, np.float32)


LAYERS = [rock, cobbles, earth, loose, grass, mud, snow, ash]      # numbers 0..7 in the shader
BUMP = [7.0, 6.0, 4.5, 7.0, 3.0, 6.0, 5.0, 5.0]


def one(i):
    col, h, rough = LAYERS[i](); g = blur(h, 0.8 * N / 1024); dx = (np.roll(g, -1, 1) - np.roll(g, 1, 1)) * BUMP[i] * N / 256; dy = (np.roll(g, -1, 0) - np.roll(g, 1, 0)) * BUMP[i] * N / 256; k = 1 / np.sqrt(dx * dx + dy * dy + 1); open_ = 1 - np.clip((blur(h, 10 * N / 1024) - h) * 2.2, 0, 0.8)
    put = lambda *q: (np.clip(np.dstack(q), 0, 1) * 255 + 0.5).astype(np.uint8)
    return put(col, h), put(0.5 - dx * k * 0.5, 0.5 + dy * k * 0.5, np.broadcast_to(rough, (N, N)), open_)


if __name__ == "__main__":
    from multiprocessing import Pool
    a = sys.argv[1:]
    if "--size" in a: N = int(a[a.index("--size") + 1])
    with Pool(4) as pool: made = pool.map(one, range(len(LAYERS)), 1)
    sheet = lambda k: np.vstack([np.hstack([made[r * 4 + c][k] for c in range(4)]) for r in range(2)])
    if "--look" in a:
        s = sheet(0)[..., :3]; Image.fromarray(np.vstack([np.hstack([np.tile(made[r * 4 + c][0][..., :3], (2, 2, 1)) for c in range(4)]) for r in range(2)])).resize((2000, 1000), Image.LANCZOS).save(a[a.index("--look") + 1])
    else:
        import os
        to = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/land"); os.makedirs(to, exist_ok=True)
        for k, name in enumerate(["ground", "ground_n"]): Image.fromarray(sheet(k), "RGBA").save(f"{to}/{name}.webp", quality=90, exact=True, method=5)
