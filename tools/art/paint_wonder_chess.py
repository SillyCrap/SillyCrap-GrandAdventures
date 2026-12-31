#!/usr/bin/env python3
"""What hangs in the dragon's chess hall in Wonderland (scripts/world/wonder_chess.gd): the tapestry everybody's afraid of, what's behind it, and his gold cloud.

    python3 -B tools/art/paint_wonder_chess.py [tapestry drawing cloud]        -> assets/textures/wonderland/

The tapestry's embroidered: every shape is stitched in its own direction and stands up a little at the edges. The drawing's wax crayon. The cloud's how far you are from its line (red), and which way along it (green)."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage as ni

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/textures/wonderland/')
rng = np.random.default_rng(7)


def soft(points, closed=True, many=14):
    """A smooth line through all of them."""
    p = np.array(points, float); n = len(p); out = []
    for i in range(n if closed else n - 1):
        q = [p[(i + k) % n] if closed else p[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2)]
        for t in np.linspace(0, 1, many, endpoint=False):
            out.append(.5 * (2 * q[1] + (q[2] - q[0]) * t + (2 * q[0] - 5 * q[1] + 4 * q[2] - q[3]) * t * t + (3 * q[1] - q[0] - 3 * q[2] + q[3]) * t ** 3))
    if not closed: out.append(p[-1])
    return np.array(out)


def noise(h, w, size, seed=0):
    r = np.random.default_rng(seed); a = r.random((max(h // size, 2) + 3, max(w // size, 2) + 3)); return np.clip(ni.zoom(a, (h / (a.shape[0] - 2), w / (a.shape[1] - 2)), order=3)[:h, :w], 0, 1)


class Cloth:
    def __init__(self, w, h, ground):
        self.w, self.h = w, h; self.y, self.x = np.mgrid[0:h, 0:w].astype(float); self.c = np.ones((h, w, 3)) * np.array(ground) / 255.; self.fleck = None

    def mask(self, draw, mirror=True):
        k = 2; im = Image.new('L', (self.w * k, self.h * k)); d = ImageDraw.Draw(im); draw(d, k); m = np.asarray(im.reduce(k), np.float32) / 255.
        return np.maximum(m, m[:, ::-1]) if mirror else m

    def stitch(self, m, colour, way=0., puff=9., light=.22, edge=None, fine=5.):
        """Fill it with thread that runs [way] degrees round, standing up by [puff] pixels' worth of edge."""
        ys, xs = np.nonzero(m > .004)
        if not len(ys): return
        z = (slice(max(ys.min() - 8, 0), ys.max() + 9), slice(max(xs.min() - 8, 0), xs.max() + 9)); m, x, y = m[z], self.x[z], self.y[z]              # (only where it is)
        if self.fleck is None: self.fleck = noise(self.h, self.w, 40, 3) - .5
        a = np.radians(way); far = x if abs(m - m[:, ::-1]).max() > .02 else np.maximum(x, self.w - x); run = far * np.cos(a) + y * np.sin(a); over = -far * np.sin(a) + y * np.cos(a)
        thread = .5 + .5 * np.sin(over * 2 * np.pi / fine + 1.6 * np.sin(run * .035)); d = ni.distance_transform_edt(np.pad(m > .5, 1))[1:-1, 1:-1]; lump = np.clip(d / puff, 0, 1) ** .6
        gy, gx = np.gradient(ni.gaussian_filter(lump, 1.4)); lit = np.clip((-gx * .5 - gy * .9) * puff, -1, 1); q = self.c[z]
        c = np.array(colour) / 255. * (.74 + .26 * thread + light * lit + .10 * self.fleck[z])[..., None]; q = q * (1 - m[..., None]) + c * m[..., None]
        if edge is not None: r = np.clip(1 - np.abs(d - 1.5) / 2.2, 0, 1) * (m > .3); g = np.array(edge) / 255. * (.7 + .5 * (.5 + .5 * np.sin((x + y) * 1.1)))[..., None]; q = q * (1 - r[..., None]) + g * r[..., None]
        self.c[z] = q

    def poly(self, pts, colour, way=0., smooth=True, mirror=True, **k):
        q = soft(pts) if smooth else np.array(pts, float); self.stitch(self.mask(lambda d, s: d.polygon([tuple(p * s) for p in q], fill=255), mirror), colour, way, **k)

    def rope(self, pts, wide, colour, way=0., mirror=True, **k):
        q = soft(pts, False, 22); w = np.interp(np.linspace(0, 1, len(q)), np.linspace(0, 1, len(wide)), wide)
        self.stitch(self.mask(lambda d, s: [d.ellipse([(p[0] - r) * s, (p[1] - r) * s, (p[0] + r) * s, (p[1] + r) * s], fill=255) for p, r in zip(q, w)], mirror), colour, way, **k)


def tapestry():
    w, h = 1024, 1280; t = Cloth(w, h, (24, 20, 40)); c = w / 2; t.stitch(np.ones((h, w)), (27, 23, 46), 90, light=0, fine=4)
    gold, red, deep = (196, 142, 52), (164, 28, 24), (96, 12, 18)
    for k, (x, y, r) in enumerate([(150, 250, 60), (95, 520, 46), (190, 760, 52), (120, 980, 64), (330, 150, 44)]):       # flames, where you'd have put clouds
        for j in range(4): a = -1.9 + j * .55; t.poly([(x, y), (x + r * np.cos(a - .5), y + r * np.sin(a - .5)), (x + 2.1 * r * np.cos(a), y + 2.1 * r * np.sin(a)), (x + r * .9 * np.cos(a + .4), y + r * .9 * np.sin(a + .4))], [(120, 40, 22), (150, 66, 24), (104, 30, 30), (134, 52, 20)][j], 70 + 20 * j, puff=6, edge=(70, 26, 20))
    for side, out in ((0, 0), (1, 1)): pass
    # wings, torn
    t.poly([(c - 150, 640), (c - 290, 470), (c - 430, 430), (c - 380, 540), (c - 455, 610), (c - 372, 650), (c - 432, 760), (c - 330, 740), (c - 350, 860), (c - 240, 800), (c - 170, 860)], (88, 24, 26), 35, smooth=False, edge=(120, 62, 30)); [t.rope([(c - 150, 660), (c - 280, 560), q], [13, 9, 3], (60, 12, 16), 40) for q in [(c - 425, 436), (c - 448, 610), (c - 425, 755), (c - 345, 852)]]
    # antlers
    horn = (142, 104, 62); main = [(c - 88, 420), (c - 170, 350), (c - 262, 300), (c - 312, 205), (c - 300, 110)]
    for q, r in ((main, [26, 24, 20, 15, 4]), ([(c - 175, 352), (c - 205, 270), (c - 180, 180), (c - 205, 105)], [18, 15, 11, 3]), ([(c - 262, 300), (c - 350, 290), (c - 408, 225), (c - 420, 160)], [16, 14, 10, 3]), ([(c - 196, 240), (c - 140, 190), (c - 128, 128)], [11, 8, 3]), ([(c - 306, 215), (c - 362, 170), (c - 366, 104)], [11, 8, 3]), ([(c - 365, 282), (c - 440, 300), (c - 462, 262)], [10, 8, 3])): t.rope(q, r, horn, 60, puff=7, edge=(70, 46, 28))
    # mane, face, brows
    for k in range(13): a = np.radians(118 + k * 12.5); r0, r1 = 215, 330 + 36 * (k % 2); m = np.array([c, 640]); t.poly([m + [np.cos(a - .10) * r0, np.sin(a - .10) * r0 * 1.05], m + [np.cos(a - .03) * r1, np.sin(a - .03) * r1], m + [np.cos(a + .10) * r0, np.sin(a + .10) * r0 * 1.05]], [(178, 96, 34), (146, 66, 26)][k % 2], np.degrees(a), smooth=False, puff=8, edge=(90, 36, 18))
    t.poly([(c, 392), (c - 120, 402), (c - 215, 480), (c - 246, 600), (c - 222, 720), (c - 236, 830), (c - 180, 950), (c - 70, 1000), (c, 1008), (c + 70, 1000), (c + 180, 950), (c + 236, 830), (c + 222, 720), (c + 246, 600), (c + 215, 480), (c + 120, 402)], red, 20, puff=34, light=.34, edge=(74, 8, 14))
    for y in range(4):                                                                                                      # scales
        for x in range(5 - y): t.poly([(c - 30 - x * 0 + (x - (4 - y) / 2) * 44 - 22 + 30, 430 + y * 34), (c + (x - (4 - y) / 2) * 44, 418 + y * 34), (c + (x - (4 - y) / 2) * 44 + 22, 430 + y * 34), (c + (x - (4 - y) / 2) * 44, 462 + y * 34)], [(188, 46, 30), (142, 20, 22)][(x + y) % 2], 90, mirror=False, puff=6, edge=(84, 10, 14))
    t.poly([(c - 36, 560), (c - 120, 520), (c - 236, 470), (c - 262, 500), (c - 205, 545), (c - 110, 580), (c - 40, 606)], (206, 128, 44), 15, puff=9, edge=(104, 42, 16))
    # the eyes: nobody who made this had got near enough to look
    t.poly([(c - 46, 636), (c - 100, 590), (c - 190, 566), (c - 212, 590), (c - 176, 634), (c - 104, 656)], (12, 6, 8), 0, puff=5); t.poly([(c - 58, 634), (c - 104, 602), (c - 184, 580), (c - 198, 594), (c - 168, 624), (c - 104, 645)], (242, 190, 40), 90, puff=10, light=.3, edge=(255, 236, 130)); t.poly([(c - 128, 594), (c - 119, 614), (c - 128, 642), (c - 137, 614)], (8, 4, 6), 90, puff=3)
    # nose, and all of that mouth
    t.poly([(c, 640), (c - 60, 670), (c - 96, 724), (c - 60, 756), (c, 748), (c + 60, 756), (c + 96, 724), (c + 60, 670)], (190, 50, 34), 90, puff=22, light=.4, edge=(84, 10, 14)); t.poly([(c - 30, 716), (c - 58, 704), (c - 74, 722), (c - 50, 738)], (20, 4, 8), 0, puff=4)
    t.poly([(c, 772), (c - 120, 786), (c - 214, 738), (c - 226, 800), (c - 168, 916), (c - 70, 966), (c, 974), (c + 70, 966), (c + 168, 916), (c + 226, 800), (c + 214, 738), (c + 120, 786)], (18, 4, 10), 0, puff=8, edge=(214, 150, 60)); t.poly([(c, 846), (c - 54, 872), (c - 82, 932), (c, 958), (c + 82, 932), (c + 54, 872)], (150, 34, 48), 90, puff=16)
    tooth = (226, 208, 164)
    for k in range(7): x = 18 + k * 31; y = 774 + (k * 2.4 if k < 4 else 9.6 - (k - 3) * 12); long = [44, 58, 40, 84, 46, 58, 34][k]; t.poly([(c - x - 14, y), (c - x + 14, y), (c - x - 3, y + long)], tooth, 90, smooth=False, puff=6, edge=(120, 88, 50))
    for k in range(6): x = 16 + k * 30; y = 970 - (k * 1.6) ** 2 * .62; long = [34, 46, 62, 40, 52, 34][k]; t.poly([(c - x - 13, y), (c - x + 13, y + 3), (c - x + 3, y - long)], tooth, 90, smooth=False, puff=6, edge=(120, 88, 50))
    t.rope([(c - 88, 736), (c - 210, 700), (c - 330, 760), (c - 400, 900), (c - 330, 1000), (c - 372, 1080)], [11, 9, 8, 7, 5, 2], (212, 134, 50), 45, puff=5, edge=(110, 50, 20))
    # and claws, holding on to the edge of it
    for x in (150, 250):
        t.poly([(x - 46, 1190), (x - 40, 1120), (x, 1092), (x + 40, 1120), (x + 46, 1190)], red, 90, puff=16, light=.3, edge=(74, 8, 14))
        for k in (-32, 0, 32): t.poly([(x + k - 13, 1150), (x + k + 13, 1150), (x + k + 2, 1226)], tooth, 90, smooth=False, puff=6, edge=(110, 76, 40))
    for x, s in ((c - 84, 1.), (c - 20, .8), (c + 46, 1.1), (c + 108, .85)):                                              # who it was sent to eat
        t.poly([(x - 20 * s, 1186), (x - 14 * s, 1176), (x - 7 * s, 1130), (x - 13 * s, 1122), (x + 13 * s, 1122), (x + 7 * s, 1130), (x + 14 * s, 1176), (x + 20 * s, 1186)], (208, 196, 164), 90, smooth=False, mirror=False, puff=5); t.stitch(t.mask(lambda d, k: d.ellipse([(x - 14 * s) * k, (1098 - 6 * s) * k, (x + 14 * s) * k, (1098 + 24 * s) * k], fill=255), False), (208, 196, 164), 0, puff=5)
    # the border
    for a, b, col in ((0, 46, (70, 26, 20)), (8, 38, gold), (12, 34, (52, 16, 22))):
        m = np.zeros((h, w)); m[a:h - a, a:w - a] = 1; m[b:h - b, b:w - b] = 0; t.stitch(m, col, 45, puff=5, light=.2)
    for i in range(14, w - 40, 36): [t.poly([(i, y), (i + 24, y), (i + 24, y + 16), (i + 8, y + 16), (i + 8, y + 8), (i + 16, y + 8), (i + 16, y + 11), (i + 12, y + 11), (i + 12, y + 13), (i + 21, y + 13), (i + 21, y + 3), (i, y + 3)], gold, 0, smooth=False, mirror=False, puff=2) for y in (15, h - 31)]
    for i in range(50, h - 60, 36): t.poly([(15, i), (31, i), (31, i + 24), (23, i + 24), (23, i + 8), (15, i + 8)], gold, 0, smooth=False, puff=2)
    f = ImageFont.load_default(size=62); im = Image.new('L', (w, h)); d = ImageDraw.Draw(im); d.text((c, 76), 'BEWARE', font=f, fill=255, anchor='mm', stroke_width=2); t.stitch(np.asarray(im, float)[:, ::-1] / 255., (222, 176, 80), 0, puff=4, light=.1)
    # weave, moth, soot and age
    weave = .90 + .10 * np.sin(t.x * np.pi / 2) * np.sin(t.y * np.pi / 2); age = 1.12 + .60 * noise(h, w, 160, 5); soot = np.clip(1.25 - 1.1 * noise(h, w, 210, 8) * (.4 + t.y / h), 0, 1)
    col = t.c * weave[..., None] * age[..., None] * (1 - .35 * soot[..., None]); alpha = np.ones((h, w))
    burn = noise(h, w, 90, 12) + .35 * noise(h, w, 24, 13); foot = np.clip((t.y - h * .955) / (h * .045), 0, 1) + np.clip(1 - np.minimum(t.x, w - t.x) / 26., 0, 1) * .25; low = np.clip((t.y - h * .86) / (h * .14), 0, 1) + np.clip(1 - np.minimum(t.x, w - t.x) / 40., 0, 1) * .55; hole = burn + .42 - .72 * low; moth = noise(h, w, 30, 21) * noise(h, w, 120, 22) - .22 * np.exp(-(((t.x - c) / 270.) ** 2 + ((t.y - 660) / 330.) ** 2) ** 2)
    edge = np.minimum(hole - .24, (.74 - moth) * 1.2); alpha = (edge > 0).astype(float); char = np.clip(edge / .10, 0, 1); col *= (.18 + .82 * char)[..., None]; ember = np.clip(1 - np.abs(edge - .012) / .012, 0, 1); col += ember[..., None] * np.array([.30, .09, .02])
    save(np.dstack([np.clip(col, 0, 1), ni.gaussian_filter(alpha, .7)]), 'jabberwock_tapestry')


def drawing():
    """Him, by him. And who's going to come."""
    w, h = 1024, 768; paper = np.ones((h, w, 3)) * np.array([.80, .72, .55]); grain = noise(h, w, 3, 31) * .6 + noise(h, w, 7, 32) * .4; paper *= (.86 + .2 * noise(h, w, 180, 33))[..., None]

    def crayon(pts, colour, wide=7, closed=False, wob=2.2, much=.92):
        nonlocal paper
        q = soft(pts, closed, 26); q = q + np.cumsum(rng.normal(0, .32, q.shape), 0) * .25 + rng.normal(0, wob * .3, q.shape); im = Image.new('L', (w, h)); d = ImageDraw.Draw(im)
        for i, p in enumerate(q): r = wide * (.42 + .12 * np.sin(i * .21) + .08 * rng.random()); d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=255)
        m = np.asarray(im, float) / 255. * np.clip((grain - .30) * 3.4, 0, 1) * much; paper = paper * (1 - m[..., None]) + np.array(colour) / 255. * m[..., None]

    def scribble(x, y, rx, ry, colour, way=.6, gap=9, wide=8):
        for k in np.arange(-1, 1, gap / max(rx, ry)):
            s = np.sqrt(max(1 - k * k, 0)); a = np.array([np.cos(way), np.sin(way)]); b = np.array([-a[1], a[0]]); f = lambda t: np.array([x, y]) + (a * t * s + b * k) * [rx, ry]; crayon([f(-1), f(0) + rng.normal(0, 2, 2), f(1)], colour, wide, much=.72)
    red, gold, blue, black = (176, 34, 28), (214, 160, 40), (46, 66, 140), (34, 26, 28)
    scribble(170, 120, 58, 58, gold, 1.0); [crayon([(170 + 76 * np.cos(a), 120 + 76 * np.sin(a)), (170 + 112 * np.cos(a), 120 + 112 * np.sin(a))], gold) for a in np.arange(0, 6.2, .7)]
    crayon([(40, 640), (300, 628), (640, 644), (990, 630)], (70, 110, 52), 10); [crayon([(x, 640), (x + 6, 618), (x + 12, 638)], (70, 110, 52), 6) for x in range(60, 980, 58)]
    # him, in the middle
    scribble(520, 500, 92, 78, red); crayon([(520 + 98 * np.cos(a), 500 + 84 * np.sin(a)) for a in np.arange(0, 6.2, .5)], black, 6, True); scribble(520, 344, 84, 72, red, .4); crayon([(520 + 90 * np.cos(a), 344 + 78 * np.sin(a)) for a in np.arange(0, 6.2, .5)], black, 6, True); scribble(520, 512, 44, 52, gold, 1.4)
    for s in (-1, 1):
        crayon([(520 + s * 44, 276), (520 + s * 70, 220), (520 + s * 108, 170)], (120, 80, 46), 11); crayon([(520 + s * 70, 220), (520 + s * 54, 176)], (120, 80, 46), 9); crayon([(520 + s * 92, 190), (520 + s * 132, 196)], (120, 80, 46), 9)
        crayon([(520 + s * 32 + 20 * np.cos(a), 330 + 22 * np.sin(a)) for a in np.arange(0, 6.2, .8)], black, 5, True); scribble(520 + s * 32, 334, 8, 9, black, 0, 5, 6); crayon([(520 + s * 60, 560), (520 + s * 66, 634)], red, 17); crayon([(520 + s * 92, 470), (520 + s * 150, 410), (520 + s * 176, 452), (520 + s * 118, 500)], red, 9); crayon([(520 + s * 84, 372), (520 + s * 134, 356), (520 + s * 150, 390)], gold, 5)
    crayon([(470, 380), (520, 404), (570, 380)], black, 7); [crayon([(x, 390 + 8 * (1 - abs(x - 520) / 50)), (x + 5, 404 + 8 * (1 - abs(x - 520) / 50))], (240, 236, 220), 5) for x in (490, 508, 526, 544)]
    # a grey one with horns and a hat; a white one with a long neck
    grey, cream = (120, 116, 122), (232, 222, 196)
    scribble(270, 540, 62, 44, grey); crayon([(270 + 68 * np.cos(a), 540 + 50 * np.sin(a)) for a in np.arange(0, 6.2, .6)], black, 5, True); scribble(244, 450, 40, 40, grey, .3); crayon([(244 + 45 * np.cos(a), 450 + 45 * np.sin(a)) for a in np.arange(0, 6.2, .6)], black, 5, True); [crayon([(244 + s * 22, 412), (244 + s * 50, 372), (244 + s * 78, 392)], (150, 120, 70), 9) for s in (-1, 1)]
    crayon([(204, 408), (244, 398), (286, 408)], (60, 80, 50), 10); crayon([(222, 396), (228, 372), (262, 372), (268, 396)], (60, 80, 50), 9); [crayon([(x, 584), (x, 634)], black, 8) for x in (232, 252, 292, 312)]; crayon([(330, 520), (378, 500), (424, 486)], grey, 10)
    scribble(772, 548, 74, 48, cream); crayon([(772 + 80 * np.cos(a), 548 + 54 * np.sin(a)) for a in np.arange(0, 6.2, .6)], black, 5, True); crayon([(812, 506), (822, 430), (818, 372)], cream, 34); crayon([(796, 500), (804, 430), (798, 380)], black, 5); crayon([(832, 504), (842, 430), (838, 380)], black, 5); scribble(824, 344, 42, 32, cream, .3); crayon([(824 + 47 * np.cos(a), 344 + 37 * np.sin(a)) for a in np.arange(0, 6.2, .6)], black, 5, True)
    [crayon([(808 + k * 28, 312), (806 + k * 32, 278), (820 + k * 24, 310)], black, 5) for k in (0, 1)]; [crayon([(x, 596), (x, 636)], black, 8) for x in (724, 746, 800, 822)]; crayon([(700, 530), (662, 504), (618, 488)], cream, 12)
    for x, y in ((232, 446), (258, 446), (812, 340), (838, 340)): scribble(x, y, 5, 6, black, 0, 4, 5)
    crayon([(226, 470), (244, 480), (262, 470)], black, 4); crayon([(808, 360), (826, 370), (844, 360)], black, 4)
    f = ImageFont.load_default(size=54); im = Image.new('L', (w, h)); d = ImageDraw.Draw(im); [d.text((214 + i * 31 + rng.normal(0, 2), 700 + rng.normal(0, 5)), ch, font=f, fill=255, anchor='mm', stroke_width=2) for i, ch in enumerate('THEY WILL COME TO PLAY')]; m = np.asarray(im, float) / 255. * np.clip((grain - .24) * 3.2, 0, 1); paper = paper * (1 - m[..., None]) + np.array([46, 66, 140]) / 255. * m[..., None]
    fold = np.minimum(np.abs(np.arange(w) - w / 2)[None, :], np.abs(np.arange(h) - h / 2)[:, None]); paper *= (1 - .16 * np.exp(-fold / 2.5))[..., None]; y, x = np.mgrid[0:h, 0:w]; rim = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)); paper *= (.72 + .28 * np.clip(rim / 60., 0, 1))[..., None]
    alpha = (rim + 14 * noise(h, w, 26, 40) > 9).astype(float); save(np.dstack([np.clip(paper, 0, 1), alpha]), 'dragon_drawing')


def cloud():
    """The gold on his skin, one square of it. What it lights is where you can stand."""
    n = 512; lines = []
    def curl(x, y, r, turn, way, at=0.): t = np.linspace(0, turn, 90); a = at + way * t; rr = r * (1 - t / (turn * 1.12)); lines.append(np.stack([x + rr * np.cos(a), y + rr * np.sin(a)], 1))
    curl(256, 262, 92, 9.2, -1, 2.6); curl(150, 300, 62, 8.0, 1, .5); curl(366, 296, 66, 8.2, -1, 2.7); curl(196, 176, 50, 7.4, 1, 1.0); curl(324, 170, 54, 7.6, -1, 2.0)
    lines.append(soft([(96, 330), (150, 372), (232, 356), (300, 380), (384, 362), (424, 318)], False, 30)); lines.append(soft([(300, 380), (360, 412), (424, 404), (470, 432)], False, 30)); lines.append(soft([(150, 372), (110, 402), (60, 396)], False, 30)); lines.append(soft([(150, 238), (146, 188), (176, 128), (236, 116), (262, 134), (300, 108), (352, 114), (378, 160), (372, 222)], False, 24))
    im = Image.new('L', (n * 2, n * 2)); d = ImageDraw.Draw(im); far = np.zeros((n, n))
    for q in lines: d.line([tuple(p * 2) for p in q], fill=255, width=4, joint='curve')
    m = np.asarray(im) > 90; dist = ni.distance_transform_edt(~m)[::2, ::2] / 2.; y, x = np.mgrid[0:n, 0:n]; a = (np.arctan2(y - 256, x - 256) / (2 * np.pi)) % 1.
    save(np.dstack([np.clip(1 - dist / 40., 0, 1), a, np.clip(1 - dist / 40., 0, 1)]), 'cloud_scroll')


def save(a, name): os.makedirs(OUT, exist_ok=True); Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(OUT + name + '.png', optimize=True); print(name, a.shape)


for q in sys.argv[1:] or ['tapestry', 'drawing', 'cloud']: globals()[q]()
