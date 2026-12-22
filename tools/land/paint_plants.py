"""Paints the leaves everything that grows is made of: sixteen sprays on one sheet, cut out, and a piece of bark. All from nothing.

    python3 tools/land/paint_plants.py                writes assets/textures/land/plants.webp and bark.webp
    python3 tools/land/paint_plants.py --look a.png   the sheet, on grey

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
    main = s.curve((512, 1020), 0.0, 960, droop, 24, 0.02); r = s.r
    for layer in range(3):
        for k in range(2, 24):
            for side in (-1, 1):
                if r.random() < gaps + 0.12 * layer: continue
                t = k / 24; far = (1 - t) ** 0.75 * 400 * r.uniform(0.72, 1.12) + 46; twig = s.curve(main[k], side * r.uniform(0.75, 1.10), far, side * -0.35, 9, 0.03)
                if layer == 0: s.stem(twig, 7, 3, s.tint(0.4, WOOD))
                for i in range(1, 10):
                    a = np.arctan2(twig[i][0] - twig[i - 1][0], twig[i - 1][1] - twig[i][1])
                    for q in range(7):
                        f = r.random(); at = (twig[i - 1][0] * (1 - f) + twig[i][0] * f, twig[i - 1][1] * (1 - f) + twig[i][1] * f); out = r.choice([-1, 1]) * r.uniform(0.25, 0.95); s.leaf(at, a + out, r.uniform(34, 62), 7.0, s.tint(0.12 + 0.26 * layer + 0.30 * i / 9 + 0.1 * t, cols), fat=0.3)
    s.stem(main, 13, 4, s.tint(0.5, WOOD))
    for k in range(3, 24):
        for q in range(9): a = r.uniform(-0.8, 0.8); s.leaf(main[k], a, r.uniform(34, 60), 7.0, s.tint(0.62 + 0.2 * k / 24, cols), fat=0.3)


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


def bark():
    import paint_ground as g
    g.N = 512; h, e, who = g.blocks(9, 5, 91, 0.05, 0.4); fine, e2, _ = g.blocks(26, 9, 92, 0.03, 0.4); h = g.norm(h * 0.7 + 0.35 * fine + 0.4 * g.noise(8, 93, 4, 0.5, (3, 1))) * (0.35 + 0.65 * g.step(0.0, 0.02, e)); t = np.random.default_rng(3).uniform(0, 1, 512)[who]
    return (g.shade(g.ramp(0.62 * h + 0.25 * t + 0.1 * g.noise(5, 94, 3), [.12, .095, .08], [.23, .18, .15], [.36, .29, .24], [.50, .425, .36]), h, 95, 0.40, 0.4) * 255).astype(np.uint8)


if __name__ == "__main__":
    from multiprocessing import Pool
    import os
    with Pool(4) as pool: made = pool.map(one, range(16), 1)
    sheet = np.vstack([np.hstack(made[r * 4:r * 4 + 4]) for r in range(4)]); a = sys.argv[1:]
    if "--look" in a:
        k = sheet[..., 3:] / 255.0; Image.fromarray((sheet[..., :3] * k + 170 * (1 - k)).astype(np.uint8)).resize((1400, 1400), Image.LANCZOS).save(a[a.index("--look") + 1])
    else:
        to = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/land"); Image.fromarray(sheet, "RGBA").save(f"{to}/plants.webp", quality=88, exact=True, method=5); Image.fromarray(bark()).save(f"{to}/bark.webp", quality=88, method=5)
