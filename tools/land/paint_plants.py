"""Paints the leaves everything that grows is made of: sixteen sprays on one sheet, cut out, and a piece of bark. All from nothing.

    python3 tools/land/paint_plants.py                writes assets/textures/land/plants.webp, bark.webp and bark_n.webp
    python3 tools/land/paint_plants.py --look a.png   the sheet, on grey

The fifth row is photographs of the pines themselves, for far away: after changing how a pine is built, take them again with
    godot --path . --script res://tools/land/bake_trees.gd      (it needs a screen), and then run this once more.

Every spray grows from the bottom middle of its square to the top. To add one (or do one better), change its function in SPRAYS; the
numbers 0..15 are what plants.gd and the "leaf" of a plant in dress.gd ask for."""
import sys
import numpy as np
from PIL import Image, ImageDraw

BIG, SIZE = 1024, 512                     # drawn at twice the size


class Spray:
    def __init__(self, seed): self.r = np.random.default_rng(seed); self.im = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0)); self.d = ImageDraw.Draw(self.im)

    def tint(self, t, cols, jit=0.05):
        t = float(np.clip(t + self.r.normal(0, jit), 0, 1)) * (len(cols) - 1); i = min(int(t), len(cols) - 2); c = np.array(cols[i]) * (1 - t + i) + np.array(cols[i + 1]) * (t - i); return tuple(int(255 * v) for v in np.clip(c, 0, 1)) + (255,)

    def leaf(self, at, ang, long, wide, col, vein=None, bend=0.0, fat=0.45):
        """A pointed leaf from [at] going [ang] (0 is up), widest [fat] of the way along."""
        n = 7; t = np.linspace(0, 1, n); a = ang + bend * t; x = np.concatenate([[0], np.cumsum(np.sin(a[:-1]) * long / (n - 1))]); y = np.concatenate([[0], np.cumsum(-np.cos(a[:-1]) * long / (n - 1))])
        w = wide * np.where(t < fat, np.sin(t / fat * np.pi / 2), np.clip(np.cos((t - fat) / (1 - fat) * np.pi / 2), 0, 1) ** 0.9) * 0.5; nx, ny = np.cos(a), np.sin(a)
        p = [(at[0] + x[i] + nx[i] * w[i], at[1] + y[i] + ny[i] * w[i]) for i in range(n)] + [(at[0] + x[i] - nx[i] * w[i], at[1] + y[i] - ny[i] * w[i]) for i in range(n - 1, -1, -1)]; self.d.polygon(p, fill=col)
        if vein:                                                              # one half catches the light, and there's a rib down the middle
            self.d.polygon([(at[0] + x[i] + nx[i] * w[i], at[1] + y[i] + ny[i] * w[i]) for i in range(n)] + [(at[0] + x[i], at[1] + y[i]) for i in range(n - 1, -1, -1)], fill=vein); self.d.line([(at[0] + x[i], at[1] + y[i]) for i in range(n)], fill=col, width=2)
        return at[0] + x[-1], at[1] + y[-1]

    def stem(self, pts, w0, w1, col):
        for i in range(len(pts) - 1): t = i / max(len(pts) - 2, 1); self.d.line([pts[i], pts[i + 1]], fill=col, width=max(2, int(w0 + (w1 - w0) * t)))

    def curve(self, at, ang, long, bend=0.0, n=12, wob=0.0):
        p = [at]; a = ang
        for i in range(n): p.append((p[-1][0] + np.sin(a) * long / n, p[-1][1] - np.cos(a) * long / n)); a += bend / n + self.r.normal(0, wob)
        return p


NEEDLE = [[.075, .125, .115], [.115, .185, .155], [.17, .26, .195], [.26, .36, .245], [.38, .46, .31]]
OLIVE = [[.105, .135, .095], [.165, .205, .125], [.235, .28, .16], [.33, .37, .21], [.45, .475, .29]]
TEAL = [[.09, .14, .125], [.14, .215, .175], [.205, .30, .22], [.30, .40, .27], [.42, .50, .34]]
WOOD = [[.16, .125, .10], [.27, .21, .165], [.38, .31, .25]]


def bough(s, droop=0.0, cols=NEEDLE, gaps=0.0):
    """One twig of a bough: a stem you can see, side twigs with air between them, and needles all round each, dark inside and light at the ends."""
    main = s.curve((512, 1020), 0.0, 930, droop, 24, 0.02); r = s.r; twigs = []
    for k in range(3, 23):
        for side in (-1, 1):
            if r.random() < gaps + 0.06: continue
            t = (k + r.uniform(-0.3, 0.3)) / 24; far = (np.sin(np.pi * min(t * 1.25 + 0.16, 1.0)) ** 0.8 * 0.55 + 0.45 * (1 - t)) * 430 * r.uniform(0.70, 1.12) + 30
            twigs.append((t, s.curve(main[k], side * r.uniform(0.62, 0.98), far, side * -0.30, 10, 0.045)))
    def needles(line, many, lo, hi, long, wide, fan):
        n = len(line) - 1
        for i in range(1, n + 1):
            a = np.arctan2(line[i][0] - line[i - 1][0], line[i - 1][1] - line[i][1])
            for _ in range(many): f = r.random(); at = (line[i - 1][0] * (1 - f) + line[i][0] * f, line[i - 1][1] * (1 - f) + line[i][1] * f); out = r.choice([-1, 1]) * r.uniform(*fan); s.leaf(at, a + out, r.uniform(0.7, 1.15) * long, wide, s.tint(lo + (hi - lo) * i / n, cols, 0.07), fat=0.3)
        a = np.arctan2(line[-1][0] - line[-2][0], line[-2][1] - line[-1][1])
        for _ in range(many + 3): s.leaf(line[-1], a + r.uniform(-0.6, 0.6), r.uniform(0.6, 1.0) * long, wide, s.tint(hi, cols, 0.07), fat=0.3)
    for t, w in twigs: needles(w, 9, 0.02, 0.30, 58, 8.0, (0.35, 1.05))
    for t, w in twigs: s.stem(w, 9, 3, s.tint(0.45, WOOD))
    for t, w in twigs: needles(w, 6, 0.24, 0.72, 50, 7.0, (0.25, 0.85))
    s.stem(main, 17, 5, s.tint(0.55, WOOD))
    for t, w in twigs: needles(w[3:], 4, 0.46, 0.96, 42, 6.0, (0.1, 0.6))
    needles(main[6:], 7, 0.35, 0.9, 50, 7.0, (0.2, 0.8))


def pad(s):
    """A flat-topped cloud of pine tufts: the pines that lean out over a drop."""
    r = s.r
    for layer in range(4):
        for _ in range(26):
            x = r.normal(0, 0.25); y = r.uniform(0, 1); at = (512 + 460 * np.clip(x * 1.5, -0.95, 0.95) * (1 - 0.35 * y), 960 - 760 * y * (1 - 0.7 * abs(x)))
            if layer == 0: s.stem([(512, 1015), ((at[0] + 512) / 2, at[1] * 0.4 + 610), at], 11, 4, s.tint(0.4, WOOD))
            for q in range(34): a = r.uniform(-1.75, 1.75); s.leaf(at, a, r.uniform(70, 125) * (1 - 0.15 * abs(a)), 7.5, s.tint(0.05 + 0.2 * layer + 0.25 * y + 0.14 * np.cos(a), NEEDLE), fat=0.3)


def leaves(s, cols, long, wide, many, vein=True, spread=0.42, hang=0.0):
    r = s.r
    for _ in range(13): a = r.uniform(-0.9, 0.9); s.stem(s.curve((512, 1018), a, r.uniform(420, 820), -a * 0.5, 10, 0.05), 10, 3, s.tint(0.4, WOOD))
    for k in range(many):
        t = k / many; a = r.uniform(0, 2 * np.pi); q = r.random() ** 0.55 * spread * BIG * (1 - 0.12 * t); at = (512 + np.cos(a) * q, 500 + np.sin(a) * q * 0.98); up = (500 - at[1]) / 500; b = np.arctan2(at[0] - 512, 760 - at[1]) + r.normal(0, 0.6) + hang * r.choice([-1, 1]); g = 0.10 + 0.52 * t + 0.20 * up
        s.leaf(at, b, long * r.uniform(0.7, 1.2), wide * r.uniform(0.8, 1.15), s.tint(g, cols), s.tint(g + 0.12, cols) if vein else None, r.normal(0, 0.3))


def bamboo(s):
    r = s.r
    for layer in range(3):
        for _ in range(9):
            a = r.uniform(-0.45, 0.45); stem = s.curve((512, 1018), a, r.uniform(480, 850), a * 0.6, 14, 0.03); s.stem(stem, 7, 3, s.tint(0.5, [[.25, .30, .14], [.48, .50, .26]]))
            for k in range(4, 15, 2):
                for q in range(r.integers(2, 5)): b = r.normal(np.arctan2(stem[k][0] - stem[k - 1][0], stem[k - 1][1] - stem[k][1]), 0.85); g = 0.15 + 0.25 * layer + r.uniform(0, 0.25); s.leaf(stem[k], b, r.uniform(110, 185), r.uniform(18, 28), s.tint(g, OLIVE), s.tint(g + 0.12, OLIVE), (1 if b > 0 else -1) * r.uniform(0.2, 0.9), 0.3)


def fern(s):
    r = s.r; main = s.curve((512, 1020), 0.0, 990, 0.12, 40, 0.004)
    for k in range(4, 40):
        t = k / 40; far = 360 * min(1.0, (t + 0.05) * 3.2) * (1 - t) ** 0.8 + 16
        for side in (-1, 1):
            twig = s.curve(main[k], side * 1.15, far, -side * 0.5, 12, 0.01); s.stem(twig, 4, 2, s.tint(0.4, TEAL))
            for i in range(1, 12):
                for e in (-1, 1): a = np.arctan2(twig[i][0] - twig[i - 1][0], twig[i - 1][1] - twig[i][1]) + e * 0.95; g = 0.28 + 0.35 * t + 0.2 * i / 12 + 0.1 * (e * side < 0); s.leaf(twig[i], a, 40 * (1 - i / 13) + 11, 15, s.tint(g, TEAL))
    s.stem(main, 9, 3, s.tint(0.6, OLIVE))


def twigs(s, blossom=False):
    r = s.r; ends = []
    def grow(at, a, long, w, deep):
        p = s.curve(at, a, long, r.normal(0, 0.5), 8, 0.07); s.stem(p, w, w * 0.6, s.tint(0.15 + 0.14 * deep, WOOD)); ends.extend(p[3:] if deep > 1 else [])
        if deep < 5:
            for _ in range(2 if deep else 5): grow(p[r.integers(4, 9)], a + r.normal(0, 0.55), long * r.uniform(0.6, 0.8), w * 0.62, deep + 1)
    grow((512, 1018), 0.0, 290, 20, 0)
    if blossom:
        for k in range(330):
            at = ends[r.integers(len(ends))]; at = (at[0] + r.normal(0, 14), at[1] + r.normal(0, 14)); g = r.random(); R = r.uniform(15, 25); a0 = r.uniform(0, 6)
            for q in range(5): a = a0 + q * 1.2566; s.d.ellipse([at[0] + np.cos(a) * R * 0.62 - R * 0.52, at[1] + np.sin(a) * R * 0.62 - R * 0.52, at[0] + np.cos(a) * R * 0.62 + R * 0.52, at[1] + np.sin(a) * R * 0.62 + R * 0.52], fill=s.tint(0.25 + 0.6 * g + 0.05 * q, [[.62, .30, .38], [.84, .50, .57], [.94, .72, .76], [.985, .90, .90]]))
            s.d.ellipse([at[0] - 4, at[1] - 4, at[0] + 4, at[1] + 4], fill=(150, 60, 60, 255))


def meadow(s):
    r = s.r; kinds = [[[.80, .62, .16], [.96, .84, .36]], [[.78, .78, .82], [.97, .97, .95]], [[.36, .30, .55], [.62, .54, .80]], [[.66, .24, .22], [.88, .42, .34]]]
    for _ in range(38): a = r.normal(0, 0.45); s.leaf((512 + r.normal(0, 60), 1018), a, r.uniform(240, 520), 17, s.tint(r.uniform(0.2, 0.75), OLIVE), None, a * 1.2, 0.2)
    for k in range(15):
        a = r.normal(0, 0.34); p = s.curve((512 + r.normal(0, 60), 1018), a, r.uniform(430, 880), a * 0.7, 10, 0.03); s.stem(p, 6, 4, s.tint(0.5, OLIVE)); c = kinds[k % 4]; R = r.uniform(26, 44); at = p[-1]; n = 9 if k % 4 < 2 else 6
        for q in range(n): b = q * 2 * np.pi / n + r.normal(0, 0.1); s.leaf(at, b, R * 1.25, R * 0.62, s.tint(0.35 + 0.4 * np.cos(b), c, 0.08), None, 0, 0.6)
        s.d.ellipse([at[0] - R * 0.3, at[1] - R * 0.3, at[0] + R * 0.3, at[1] + R * 0.3], fill=(178, 120, 40, 255))


def plumes(s):
    r = s.r; STRAW = [[.34, .28, .17], [.52, .44, .27], [.68, .59, .39], [.83, .76, .57]]
    for _ in range(46): a = r.normal(0, 0.42); s.leaf((512 + r.normal(0, 50), 1018), a, r.uniform(380, 760), 14, s.tint(r.uniform(0.1, 0.7), STRAW), None, a * 1.5, 0.15)
    for _ in range(13):
        a = r.normal(0, 0.26); p = s.curve((512 + r.normal(0, 40), 1018), a, r.uniform(640, 930), a * 1.2 + 0.1, 16, 0.01); s.stem(p, 6, 3, s.tint(0.5, STRAW))
        for k in range(9, 17):
            for q in range(14): s.leaf(p[k], np.arctan2(p[k][0] - p[k - 1][0], p[k - 1][1] - p[k][1]) + r.normal(0, 0.5), r.uniform(30, 64) * (1.2 - 0.05 * k + 0.2), 8, s.tint(r.uniform(0.45, 1.0), STRAW))


def hanging(s):
    r = s.r                                                                  # (this one's hung up by its top edge: turned over at the end)
    for _ in range(30):
        x = r.uniform(60, 964); p = s.curve((x, 1022), r.normal(0, 0.05), r.uniform(260, 960) * (1 - 0.35 * abs(x - 512) / 512), 0, 20, 0.05); s.stem(p, 5, 2, s.tint(0.3, OLIVE))
        for k in range(1, 21):
            for e in (-1, 1): s.leaf(p[k], e * r.uniform(0.7, 1.7), r.uniform(28, 50) * (1.1 - 0.03 * k), 24, s.tint(r.uniform(0.15, 0.8), TEAL), None, 0, 0.5)
    s.im = s.im.transpose(Image.FLIP_TOP_BOTTOM)


def lily(s):
    r = s.r
    for c, R, a0 in [((350, 640), 300, 0.5), ((740, 330), 225, 2.6), ((770, 790), 180, 4.0)]:
        p = [c] + [(c[0] + np.cos(a0 + a) * R * (1 + 0.02 * np.sin(a * 9)), c[1] + np.sin(a0 + a) * R * (1 + 0.02 * np.cos(a * 7))) for a in np.linspace(0.16, 2 * np.pi - 0.16, 60)]; s.d.polygon(p, fill=s.tint(0.42, TEAL))
        for a in np.linspace(0.25, 2 * np.pi - 0.25, 15): s.leaf(c, a0 + a + np.pi / 2, R * 0.95, R * 0.20, s.tint(0.52 + 0.1 * np.sin(a), TEAL))
    for ring, n in ((92, 12), (66, 9), (40, 6)):
        for q in range(n): s.leaf((560, 520), q * 2 * np.pi / n + ring, ring * 1.15, ring * 0.46, s.tint(1.0 - ring / 130, [[.80, .46, .56], [.95, .76, .80], [1, .95, .93]]), None, 0, 0.6)
    s.d.ellipse([540, 500, 580, 540], fill=(222, 170, 60, 255))


def litter(s):
    r = s.r
    for k in range(120): a = r.uniform(0, 6.28); q = r.random() ** 0.7 * 440; s.leaf((512 + np.cos(a) * q, 512 + np.sin(a) * q), r.uniform(0, 6.28), r.uniform(50, 95), r.uniform(24, 40), s.tint(r.random(), [[.24, .17, .11], [.42, .28, .15], [.58, .40, .19], [.62, .50, .28]]), None, r.normal(0, 0.8))


RUST = [[.15, .10, .075], [.27, .18, .115], [.41, .28, .165], [.54, .40, .24]]
SPRAYS = [bough, lambda s: bough(s, 0.25, NEEDLE, 0.18), pad, lambda s: leaves(s, OLIVE, 128, 66, 300), bamboo, fern, twigs, lambda s: leaves(s, TEAL, 74, 44, 720), lambda s: twigs(s, True), meadow, plumes, hanging, lily, litter,
    lambda s: bough(s, 0.1, RUST, 0.45), lambda s: leaves(s, [[.32, .12, .08], [.52, .20, .10], [.72, .34, .13], [.85, .52, .20]], 120, 74, 300)]


def one(i):
    s = Spray({8: 131}.get(i, 100 + i)); SPRAYS[i](s); a = np.asarray(s.im, np.float32) / 255; rgb, al = a[..., :3], a[..., 3:]
    b = Image.fromarray((np.clip(np.random.default_rng(i).normal(0.5, 0.35, (128, 128)), 0, 1) * 255).astype(np.uint8)).resize((BIG, BIG), Image.BICUBIC); rgb = rgb * (0.90 + 0.20 * np.asarray(b, np.float32)[..., None] / 255)
    p = np.concatenate([rgb * al, al], 2); im = p.reshape(SIZE, 2, SIZE, 2, 4).mean((1, 3)); col, w = im[..., :3].copy(), im[..., 3:].copy()      # (and the colour carries on past the edge, so nothing gets a pale rim)
    for r in (2, 6, 18, 60):
        q = lambda c: blur(c, r); ww = q(w[..., 0])[..., None]; cc = np.dstack([q(col[..., k]) for k in range(3)]); hole = np.clip(1 - w, 0, 1); col = col + cc * hole; w = w + ww * hole
    return (np.clip(np.concatenate([col / np.maximum(w, 1e-4), im[..., 3:]], 2), 0, 1) * 255 + 0.5).astype(np.uint8)


def blur(a, r):
    k = np.exp(-0.5 * (np.arange(-2 * r, 2 * r + 1) / r) ** 2); k /= k.sum(); a = np.apply_along_axis(lambda v: np.convolve(v, k, "same"), 0, a); return np.apply_along_axis(lambda v: np.convolve(v, k, "same"), 1, a)


def cells(nx, ny, seed, size, wob):
    """Plates that repeat: how far each spot is from the crack round its plate, and which plate."""
    r = np.random.default_rng(seed); y, x = np.mgrid[0:size, 0:size] / size; pts = (np.stack(np.meshgrid(np.arange(nx), np.arange(ny)), -1).reshape(-1, 2) + r.uniform(0.12, 0.88, (nx * ny, 2))); pts[:, 0] += 0.5 * (np.floor(pts[:, 1]).astype(int) % 2)
    px, py = (x + wob[0]) * nx, (y + wob[1]) * ny; one_ = np.full(x.shape, 9e9); two = one_.copy(); who = np.zeros(x.shape, int)
    for i, (a, b) in enumerate(pts):
        dx = np.abs(px - a) % nx; dx = np.minimum(dx, nx - dx); dy = np.abs(py - b) % ny; dy = np.minimum(dy, ny - dy); d = np.sqrt(dx * dx + (dy * 0.8) ** 2); near = d < one_; two = np.where(near, one_, np.minimum(two, d)); one_ = np.where(near, d, one_); who = np.where(near, i, who)
    return two - one_, who


def cloud(f, seed, size, octaves=4):
    out = np.zeros((size, size)); w = 1.0; r = np.random.default_rng(seed); y, x = np.mgrid[0:size, 0:size] / size
    for _ in range(octaves):
        fx, fy = (f, f) if np.isscalar(f) else f; g = r.uniform(0, 1, (fy, fx)); a, b = x * fx, y * fy; i, j = a.astype(int), b.astype(int); u, v = a - i, b - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); i1, j1 = (i + 1) % fx, (j + 1) % fy
        out += w * ((g[j, i] * (1 - u) + g[j, i1] * u) * (1 - v) + (g[j1, i] * (1 - u) + g[j1, i1] * u) * v); w *= 0.5; f = (fx * 2, fy * 2)
    return (out - out.min()) / (out.max() - out.min())


def bark(size=1024):
    """Old pine bark: long thick plates that have cracked apart as the tree grew, each made of thin flakes, with dark deep cracks between. Goes round
    and round without a seam. Gives the colours, and the lie of it (a normal map)."""
    wob = (0.05 * (cloud((5, 4), 1, size) - 0.5) + 0.012 * (cloud((24, 14), 2, size, 3) - 0.5), 0.05 * (cloud((6, 3), 3, size) - 0.5) + 0.012 * (cloud((20, 16), 4, size, 3) - 0.5))
    e, who = cells(8, 3, 11, size, wob); e2, who2 = cells(23, 9, 12, size, (wob[0] * 1.6, wob[1] * 1.6)); r = np.random.default_rng(5); step = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
    q = blur2(e, 3.0); gx, gy = np.roll(q, -4, 1) - np.roll(q, 4, 1), np.roll(q, -4, 0) - np.roll(q, 4, 0); upright = blur2(np.abs(gx) / (np.hypot(gx, gy) + 1e-6), 5.0); wide = 0.05 + 0.17 * step(0.55, 0.95, upright) * (0.6 + 0.8 * cloud((5, 7), 13, size))      # (it splits up and down; across it only crazes)
    crack = step(0.0, 1.0, (e + 0.07 * (cloud((40, 14), 6, size, 3) - 0.5)) / wide); crack = 1 - (1 - crack) * (0.45 + 0.55 * step(0.4, 0.9, upright)); fine = step(0.0, 0.09, e2); flake = r.uniform(0, 1, 23 * 9)[who2]; grain = cloud((70, 14), 7, size, 3)
    h = crack * (0.62 + 0.20 * flake + 0.14 * r.uniform(0, 1, 24)[who]) + 0.10 * crack * fine + 0.10 * (grain - 0.5) * crack
    t = np.clip(0.06 + 0.62 * h + 0.22 * (flake - 0.5) * crack + 0.16 * (grain - 0.5) + 0.10 * (cloud(4, 8, size) - 0.5), 0, 1); ramp = np.array([[.082, .068, .062], [.165, .136, .120], [.262, .218, .190], [.372, .316, .275], [.50, .440, .390]]); k = t * 4; i = np.minimum(k.astype(int), 3); f = (k - i)[..., None]; col = ramp[i] * (1 - f) + ramp[i + 1] * f
    red = (step(0.45, 0.8, cloud((4, 3), 9, size)) * 0.42 * crack)[..., None]; col = col * (1 - red) + col * np.array([1.16, 0.95, 0.84]) * red                      # (rust where a flake's come away)
    moss = (step(0.60, 0.80, cloud((7, 6), 10, size) + 0.16 * (grain - 0.5)) * crack * 0.30)[..., None]; col = col * (1 - moss) + np.array([.30, .33, .25]) * (0.5 + 0.9 * t[..., None]) * moss      # (and grey-green where it's old)
    s = np.dstack([blur2(h, 1.0)])[..., 0]; gx = (np.roll(s, -1, 1) - np.roll(s, 1, 1)) * 9.0; gy = (np.roll(s, -1, 0) - np.roll(s, 1, 0)) * 9.0; n = np.dstack([-gx, gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return (np.clip(col, 0, 1) * 255 + 0.5).astype(np.uint8), ((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)


def blur2(a, r):
    f = np.fft.fftfreq(a.shape[0]); g = np.exp(-2 * (np.pi * r) ** 2 * (f[:, None] ** 2 + f[None, :] ** 2)); return np.real(np.fft.ifft2(np.fft.fft2(a) * g))


if __name__ == "__main__":
    from multiprocessing import Pool
    import os
    with Pool(4) as pool: made = pool.map(one, range(16), 1)
    here = os.path.dirname(os.path.abspath(__file__)); far = os.path.join(here, "trees_far.png")                       # the fifth row: whole trees, photographed by bake_trees.gd
    made += [np.asarray(Image.open(far).convert("RGBA").crop((SIZE * i, 0, SIZE * i + SIZE, SIZE))) for i in range(4)] if os.path.exists(far) else [np.zeros((SIZE, SIZE, 4), np.uint8)] * 4
    sheet = np.vstack([np.hstack(made[r * 4:r * 4 + 4]) for r in range(5)]); a = sys.argv[1:]
    if "--look" in a:
        k = sheet[..., 3:] / 255.0; Image.fromarray((sheet[..., :3] * k + 170 * (1 - k)).astype(np.uint8)).resize((1400, 1750), Image.LANCZOS).save(a[a.index("--look") + 1])
    else:
        to = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/land"); Image.fromarray(sheet, "RGBA").save(f"{to}/plants.webp", quality=88, exact=True, method=5); col, lie = bark(); Image.fromarray(col).save(f"{to}/bark.webp", quality=86, method=5); Image.fromarray(lie).save(f"{to}/bark_n.webp", quality=90, method=5)
