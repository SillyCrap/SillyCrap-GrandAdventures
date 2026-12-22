"""Seamless noise, for painting textures and shaping land. Every function returns an n x n array that tiles."""
import numpy as np


def perlin(n, cells, seed=0, cells_v=None):
    """Smooth lumps, [cells] across ([cells_v] down). About -0.7..0.7."""
    cv = cells_v or cells
    rng = np.random.default_rng(seed)
    a = rng.random((cv, cells)) * 2 * np.pi
    gx, gy = np.cos(a), np.sin(a)
    x = np.arange(n) * cells / n; y = np.arange(n) * cv / n
    xi = x.astype(int); yi = y.astype(int)
    xf = (x - xi)[None, :]; yf = (y - yi)[:, None]
    u = xf ** 3 * (xf * (xf * 6 - 15) + 10); v = yf ** 3 * (yf * (yf * 6 - 15) + 10)
    def dot(ix, iy, dx, dy):
        i = np.ix_(iy % cv, ix % cells)
        return gx[i] * dx + gy[i] * dy
    top = dot(xi, yi, xf, yf) * (1 - u) + dot(xi + 1, yi, xf - 1, yf) * u
    low = dot(xi, yi + 1, xf, yf - 1) * (1 - u) + dot(xi + 1, yi + 1, xf - 1, yf - 1) * u
    return top * (1 - v) + low * v


def fbm(n, cells, octaves=5, seed=0, gain=0.5, cells_v=None):
    """Lumps on lumps, 0..1 (stretched to fill it)."""
    out = np.zeros((n, n)); amp = 1.0; cv = cells_v or cells
    for o in range(octaves):
        if cells * 2 ** o > n // 2 or cv * 2 ** o > n // 2:
            break
        out += amp * perlin(n, cells * 2 ** o, seed + o * 17, cv * 2 ** o)
        amp *= gain
    return level(out)


def ridged(n, cells, octaves=5, seed=0, gain=0.55):
    """Sharp crests, 0..1."""
    out = np.zeros((n, n)); amp = 1.0
    for o in range(octaves):
        if cells * 2 ** o > n // 2:
            break
        out += amp * (1 - np.abs(perlin(n, cells * 2 ** o, seed + o * 31)) * 2.0) ** 2
        amp *= gain
    return level(out)


def level(a, low=0.5, high=99.5):
    lo, hi = np.percentile(a, [low, high])
    return np.clip((a - lo) / max(hi - lo, 1e-9), 0, 1)


def warp(a, dx, dy):
    """Push [a] about by [dx], [dy] pixels (arrays), still tiling."""
    n = a.shape[0]
    y, x = np.mgrid[0:n, 0:n].astype(float)
    return sample(a, x + dx, y + dy)


def sample(a, x, y):
    """[a] looked up at any x, y (pixels), wrapping round."""
    n, m = a.shape[:2]
    x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int)
    fx = x - x0; fy = y - y0
    if a.ndim == 3:
        fx = fx[..., None]; fy = fy[..., None]
    g = lambda yy, xx: a[yy % n, xx % m]
    return (g(y0, x0) * (1 - fx) + g(y0, x0 + 1) * fx) * (1 - fy) + (g(y0 + 1, x0) * (1 - fx) + g(y0 + 1, x0 + 1) * fx) * fy


def cells(n, count, seed=0, squash=1.0, jitter=1.0, px=None, py=None):
    """Broken into pieces. Returns (distance to the nearest edge, which piece) with distances as a share of a piece's
    width. [px], [py]: where to look (pixels), to bend the edges. [squash] > 1 makes the pieces lie down."""
    rng = np.random.default_rng(seed)
    cx = count; cy = max(1, int(round(count * squash)))
    ox = 0.5 + (rng.random((cy, cx)) - 0.5) * jitter; oy = 0.5 + (rng.random((cy, cx)) - 0.5) * jitter
    if px is None:
        py, px = np.mgrid[0:n, 0:n].astype(float)
    u = px * cx / n; v = py * cy / n
    iu = np.floor(u).astype(int); iv = np.floor(v).astype(int)
    f1 = np.full(px.shape, 1e9); f2 = np.full(px.shape, 1e9); who = np.zeros(px.shape, int)
    near = [None, None]
    pts = []
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            a = (iu + dx) % cx; b = (iv + dy) % cy
            qx = iu + dx + ox[b, a] - u; qy = iv + dy + oy[b, a] - v
            pts.append((qx, qy, b * cx + a))
    bx = np.zeros(px.shape); by = np.zeros(px.shape)
    for qx, qy, k in pts:
        d = qx * qx + qy * qy; hit = d < f1
        f1 = np.where(hit, d, f1); who = np.where(hit, k, who); bx = np.where(hit, qx, bx); by = np.where(hit, qy, by)
    edge = np.full(px.shape, 1e9)
    for qx, qy, k in pts:                                # the true distance to the line between two pieces
        ex = qx - bx; ey = qy - by; long = np.sqrt(ex * ex + ey * ey)
        ok = long > 1e-6
        d = np.where(ok, ((qx + bx) * 0.5 * ex + (qy + by) * 0.5 * ey) / np.where(ok, long, 1), 1e9)
        edge = np.minimum(edge, d)
    return edge, who


def blur(a, r):
    """Soften by about [r] pixels (tiling)."""
    n, m = a.shape[:2]
    fy = np.fft.fftfreq(n)[:, None]; fx = np.fft.rfftfreq(m)[None, :]
    k = np.exp(-2 * (np.pi * r) ** 2 * (fx * fx + fy * fy))
    if a.ndim == 3:
        return np.stack([np.fft.irfft2(np.fft.rfft2(a[..., i]) * k, (n, m)) for i in range(a.shape[2])], -1)
    return np.fft.irfft2(np.fft.rfft2(a) * k, (n, m))


def slope(h, metres, deep):
    """Normals from heights (0..1, [deep] metres from low to high, over [metres] across), OpenGL +Y, as 0..1 colours."""
    n = h.shape[0]; k = deep * n / metres * 0.5
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    inv = 1 / np.sqrt(dx * dx + dy * dy + 1)
    return np.stack([-dx * inv, dy * inv, inv], -1) * 0.5 + 0.5


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)
