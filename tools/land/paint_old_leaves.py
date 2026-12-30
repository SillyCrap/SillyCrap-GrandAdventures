"""Paints the leaves of the old trees (tools/land/sculpt_old_tree.py): eight sprays on one sheet, the same way paint_plants.py does it. All from nothing.

    python3 tools/land/paint_old_leaves.py                writes assets/textures/land/old_leaves.webp
    python3 tools/land/paint_old_leaves.py --look a.png   the sheet, on grey

0 ginkgo, gold   1 ginkgo, the greener ones inside   2 big green leaves   3 the same in the shade   4 red   5 dark red   6 moss that hangs down (by its top edge)   7 gold that's come down"""
import sys, os
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import paint_plants as P

GOLD = [[.40, .25, .055], [.62, .41, .08], [.82, .58, .12], [.95, .74, .20], [1.0, .88, .42]]
LIME = [[.20, .21, .07], [.36, .36, .10], [.56, .52, .14], [.76, .67, .20], [.90, .82, .36]]
GREEN = [[.075, .115, .055], [.13, .20, .08], [.21, .31, .115], [.33, .44, .16], [.50, .60, .26]]
SHADE = [[.055, .085, .06], [.09, .145, .085], [.145, .22, .115], [.22, .31, .15], [.33, .42, .21]]
WINE = [[.24, .06, .05], [.45, .12, .07], [.67, .22, .09], [.84, .38, .13], [.95, .58, .22]]
DARK = [[.16, .045, .05], [.32, .08, .06], [.50, .15, .075], [.66, .26, .10], [.80, .42, .16]]
BEARD = [[.17, .20, .15], [.27, .32, .22], [.38, .44, .30], [.52, .57, .41]]


def fan(s, at, ang, size, col, rib, dark):
    """A ginkgo's leaf: a stalk, and a fan on it with a nick in the middle and a rim that's never even."""
    r = s.r; stalk = (at[0] + np.sin(ang) * size * 0.42, at[1] - np.cos(ang) * size * 0.42); s.d.line([at, stalk], fill=dark, width=5); a = np.linspace(-1, 1, 19); half = r.uniform(0.82, 1.08); nick = r.uniform(0.10, 0.34); off = r.normal(0, 0.08)
    far = size * (0.80 + 0.045 * np.sin(a * 9 + r.uniform(0, 6)) + 0.03 * np.sin(a * 21 + r.uniform(0, 6)) - nick * np.exp(-((a - off) / 0.07) ** 2) - 0.10 * a ** 4); pt = lambda k, f=1.0: (stalk[0] + np.sin(ang + a[k] * half) * far[k] * f, stalk[1] - np.cos(ang + a[k] * half) * far[k] * f)
    s.d.polygon([stalk] + [pt(k) for k in range(19)], fill=col); s.d.polygon([stalk] + [pt(k) for k in range(9 + int(r.integers(-2, 3)), 19)], fill=rib)
    for k in range(1, 18, 2): s.d.line([pt(k, 0.18), pt(k, r.uniform(0.75, 0.95))], fill=dark if k % 4 == 1 else col, width=2)


def ginkgo(s, cols, many, size):
    r = s.r; ends = []
    for _ in range(12):
        a = r.uniform(-0.95, 0.95); p = s.curve((512, 1018), a, r.uniform(520, 900), -a * 0.55, 14, 0.07); s.stem(p, 11, 4, s.tint(0.45, P.WOOD)); ends += p[4:]
    for k in range(many):
        t = k / many; e = ends[r.integers(len(ends))]; at = (np.clip(e[0] + r.normal(0, 85), 150, 874), np.clip(e[1] + r.normal(0, 75), 150, 900)); b = np.arctan2(at[0] - 512, 820 - at[1]) + r.normal(0, 0.8); g = 0.02 + 0.62 * t + 0.30 * (500 - at[1]) / 500
        s_ = size * r.uniform(0.72, 1.15); s.leaf(at, 0, 0.1, 0.1, (0, 0, 0, 0)); fan(s, at, b, s_, s.tint(g, cols), s.tint(g + 0.13, cols), s.tint(g - 0.22, cols))


def broad(s, cols, many, long, wide):
    """Big leaves in bunches at the ends of their twigs, each bunch fanned out: light on the ones on top, holes between the bunches."""
    r = s.r; bunches = []
    for _ in range(15):
        a = r.uniform(-1.05, 1.05); p = s.curve((512, 1018), a, r.uniform(430, 930), -a * 0.6, 12, 0.06); s.stem(p, 12, 4, s.tint(0.4, P.WOOD)); bunches += [p[-1], p[7], p[9]]
    bunches = [q for q in bunches if q[1] < 900]; r.shuffle(bunches)
    for layer in range(3):
        for i, q in enumerate(bunches):
            n = many + int(r.integers(0, 3)); a0 = r.uniform(0, 6.28); lift = (520 - q[1]) / 520
            for k in range(n):
                b = a0 + k * 6.28 / n + r.normal(0, 0.25); g = 0.04 + 0.24 * layer + 0.20 * lift + 0.12 * np.cos(b) + 0.10 * (i % 3); long_ = long * r.uniform(0.75, 1.15) * (1.12 - 0.16 * layer); at = (np.clip(q[0] + r.normal(0, 16), 205, 819), np.clip(q[1] + r.normal(0, 16), 205, 900))
                s.leaf(at, b, long_, wide * r.uniform(0.85, 1.15), s.tint(g, cols), s.tint(g + 0.13, cols), r.normal(0, 0.35), 0.42)


def beard(s):
    r = s.r
    for _ in range(46):
        x = r.uniform(50, 974); far = r.uniform(240, 940) * (1 - 0.55 * abs(x - 512) / 512); p = s.curve((x, 1022), r.normal(0, 0.05), far, r.normal(0, 0.12), 22, 0.05); s.stem(p, 7, 2, s.tint(0.25, BEARD))
        for k in range(1, 22):
            for _ in range(4): s.leaf(p[k], r.choice([-1, 1]) * r.uniform(0.15, 0.9), r.uniform(26, 70) * (1.15 - 0.035 * k), 7, s.tint(r.uniform(0.1, 0.75) + 0.012 * k, BEARD), None, r.normal(0, 0.6), 0.3)
    s.im = s.im.transpose(Image.FLIP_TOP_BOTTOM)


def fallen(s):
    r = s.r
    for k in range(95): a = r.uniform(0, 6.28); q = r.random() ** 0.62 * 430; g = r.random(); fan(s, (512 + np.cos(a) * q, 512 + np.sin(a) * q), r.uniform(0, 6.28), r.uniform(52, 82), s.tint(0.15 + 0.7 * g, GOLD), s.tint(0.25 + 0.7 * g, GOLD), s.tint(0.05 + 0.4 * g, GOLD))


SPRAYS = [lambda s: ginkgo(s, GOLD, 250, 108), lambda s: ginkgo(s, LIME, 250, 100), lambda s: broad(s, GREEN, 6, 170, 74), lambda s: broad(s, SHADE, 6, 158, 72), lambda s: broad(s, WINE, 6, 150, 70), lambda s: broad(s, DARK, 6, 158, 72), beard, fallen]


def one(i): P.SPRAYS = SPRAYS; return P.one(i)


if __name__ == "__main__":
    from multiprocessing import Pool
    with Pool(4) as pool: made = pool.map(one, range(8), 1)
    sheet = np.vstack([np.hstack(made[r * 4:r * 4 + 4]) for r in range(2)]); a = sys.argv[1:]
    if "--look" in a: k = sheet[..., 3:] / 255.0; Image.fromarray((sheet[..., :3] * k + 170 * (1 - k)).astype(np.uint8)).resize((1600, 800), Image.LANCZOS).save(a[a.index("--look") + 1])
    else: Image.fromarray(sheet, "RGBA").save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/land/old_leaves.webp"), quality=88, exact=True, method=5)
