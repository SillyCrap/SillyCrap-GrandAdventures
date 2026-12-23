#!/usr/bin/env python3
"""Draws who lives in the Stump House, in crayon, the way it is on the owner's picture (docs/refs/stiffles-and-larry-hidden-home.webp).
   python3 tools/art/crayon_sign.py            -> assets/textures/world/crayon_sign.png (see-through: the boards are the building maker's)
Everything's a line or a patch, in the units of a 1200 x 1100 tracing; board() straightens those out onto the board."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 1536, 1088; K = 2; rng = np.random.default_rng(4)
FROM = [(70, 330), (1090, 268), (1148, 930), (78, 1078)]          # the board's corners in the tracing: top left, top right, bottom right, bottom left


def straighten():
    a = []; b = []
    for (x, y), (u, v) in zip(FROM, [(0, 0), (W, 0), (W, H), (0, H)]):
        a += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]; b += [u, v]
    return np.append(np.linalg.solve(np.array(a, float), np.array(b, float)), 1).reshape(3, 3)


M = straighten()
def board(p): q = M @ np.array([p[0], p[1], 1.0]); return (q[0] / q[2] * K, q[1] / q[2] * K)


def noise(size, seed):
    r = np.random.default_rng(seed); im = Image.fromarray((r.random((max(2, H * K // size), max(2, W * K // size))) * 255).astype("uint8"))
    return np.asarray(im.resize((W * K, H * K), Image.BICUBIC), float) / 255


# wax catches on the ridges of the wood: long thin gaps along the grain, and speckle
r0 = np.random.default_rng(9)
ridge = np.asarray(Image.fromarray((r0.random((H * K // 5, W * K // 90)) * 255).astype("uint8")).resize((W * K, H * K), Image.BICUBIC), float) / 255
GRAIN = 0.55 * ridge + 0.45 * noise(4, 11)
page = np.zeros((H * K, W * K, 4), float)


def lay(draw, pts, wide, soft, color, press, hatch=False):
    """Rub it on in [color], only where it is: [draw] puts it on a mask. The harder it's pressed the fewer gaps."""
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]; x0 = max(0, int(min(xs) - wide - 8)); y0 = max(0, int(min(ys) - wide - 8)); x1 = min(W * K, int(max(xs) + wide + 8)); y1 = min(H * K, int(max(ys) + wide + 8))
    if x1 <= x0 or y1 <= y0: return
    im = Image.new("L", (x1 - x0, y1 - y0)); draw(ImageDraw.Draw(im), x0, y0); m = np.asarray(im.filter(ImageFilter.GaussianBlur(soft)), float) / 255; g = GRAIN[y0:y1, x0:x1]
    if hatch:                                       # (coloured in, back and forth)
        y, x = np.mgrid[y0:y1, x0:x1]; m = m * (0.80 + 0.20 * np.sin((x * 0.55 + y) * 0.16 + 3 * g))
    m = m * np.clip((g - (1.0 - press) * 0.95) * 5.0 + 0.55, 0.0, 1.0); c = np.array([int(color[i:i + 2], 16) for i in (0, 2, 4)], float)
    a = m[..., None]; q = page[y0:y1, x0:x1]; old = q[..., 3:4].copy(); q[..., :3] = np.where(a + old > 0, (c * a + q[..., :3] * old * (1 - a)) / np.maximum(a + old * (1 - a), 1e-6), 0); q[..., 3:4] = a + old * (1 - a)


def curve(pts, close=False, step=14):
    """A smooth line through the points."""
    p = [np.array(q, float) for q in pts]; n = len(p); out = []
    for i in range(n if close else n - 1):
        a, b, c, d = (p[(i + k - 1) % n] if close else p[min(max(i + k - 1, 0), n - 1)] for k in range(4))
        for t in np.linspace(0, 1, step, endpoint=False): out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [p[0] if close else p[-1]]


def line(pts, wide, color="3a2a26", press=0.86, close=False, straight=False):
    q = [np.array(p, float) for p in pts] if straight else curve(pts, close)
    if straight and close: q.append(q[0])
    dense = []; dots = []; last = None; far = 0.0
    for a, b in zip(q[:-1], q[1:]):
        n = max(1, int(np.hypot(*(b - a)) / 2)); dense += [a + (b - a) * k / n for k in range(n)]
    for p in dense + [q[-1]]:
        if last is not None: far += np.hypot(*(p - last))
        last = p; dots.append((*board(p + 0.9 * np.array([math.sin(far * 0.05 + wide), math.cos(far * 0.043)])), wide * K * 0.68 * (1 + 0.10 * math.sin(far * 0.11 + wide))))
    def draw(d, x0, y0):
        for x, y, r in dots: d.ellipse([x - r - x0, y - r - y0, x + r - x0, y + r - y0], fill=255)
    lay(draw, dots, wide * K, 1.2, color, press)


def patch(pts, color, press=0.60, straight=False, hatch=True):
    q = [board(p) for p in (pts if straight else curve(pts, True))]
    lay(lambda d, x0, y0: d.polygon([(x - x0, y - y0) for x, y in q], fill=255), q, 4, 2, color, press, hatch)


def text(word, at, high, color_of, wide, tilt=0.0, gap=1.0):
    """Capitals made of strokes; [at] is the foot of the first letter."""
    S = {"S": [[(.92, .86), (.62, 1.0), (.22, .92), (.12, .70), (.40, .52), (.80, .38), (.88, .16), (.55, 0), (.05, .10)]], "T": [[(0, 1), (1, .98)], [(.5, 1), (.52, 0)]], "i": [[(.5, .68), (.5, 0)], [(.5, .97), (.51, .96)]],
         "F": [[(.12, 1), (.10, 0)], [(.12, .98), (.90, 1)], [(.12, .52), (.72, .54)]], "L": [[(.10, 1), (.12, .03)], [(.12, .03), (.90, .05)]], "E": [[(.12, 1), (.10, 0)], [(.12, .97), (.86, 1)], [(.12, .50), (.70, .52)], [(.10, .02), (.90, .03)]],
         "A": [[(0, 0), (.48, 1), (.98, 0)], [(.20, .36), (.80, .37)]], "N": [[(.08, 0), (.10, 1), (.86, .03), (.90, 1)]], "D": [[(.10, 1), (.10, 0)], [(.10, .98), (.62, .90), (.92, .50), (.62, .08), (.10, .02)]],
         "R": [[(.10, 1), (.10, 0)], [(.10, .97), (.62, 1.0), (.88, .76), (.60, .52), (.12, .50)], [(.42, .50), (.95, 0)]], "Y": [[(.04, 1), (.48, .50)], [(.98, 1), (.42, 0)]]}
    WIDE = {"i": .34, "T": .78, "F": .62, "L": .60, "E": .62, "A": .74, "N": .74, "D": .72, "R": .70, "S": .72, "Y": .74}
    x, y = at
    for k, ch in enumerate(word):
        h = high * (1.0 + 0.07 * math.sin(k * 2.3 + 1)); w = WIDE[ch] * h * 0.66; c = color_of[k % len(color_of)]; dy = 0.03 * high * math.sin(k * 1.7)
        for st in S[ch]:
            pts = [(x + u * w + tilt * v * h, y - (x + u * w - at[0]) * 0.062 - v * h + dy) for u, v in st]
            line(pts, wide * (1.35 if ch == "i" and st[0][1] > .9 else 1), c, 0.90, straight=ch not in "SDR" or len(st) == 2)
        x += w + high * 0.17 * gap


RED, BLUE, YEL, GRN, MAR, PUR = "c93a34", "3a6db4", "d8a42a", "3f9a48", "9a3340", "6b3d96"
text("STiFFLES", (200, 545), 150, [RED, BLUE, YEL, GRN, RED, GRN, BLUE, RED], 11.5, gap=0.62)
text("AND", (532, 672), 98, [MAR], 8.2, gap=0.75)
text("LARRY", (500, 878), 142, [PUR, GRN, RED, YEL, BLUE], 11, gap=0.50)

INK = "33241f"
# ---- Stiffles: big curled horn, hat, one eye much bigger than the other, beard, pack on his back
patch([(243, 868), (300, 850), (372, 900), (384, 970), (300, 985), (222, 985), (228, 900)], "e6cfa8"); patch([(300, 770), (380, 790), (372, 900), (300, 880)], "ecd9b8")
patch([(165, 900), (196, 868), (240, 872), (236, 965), (180, 962), (160, 940)], "a5693a", 0.72); patch([(186, 800), (240, 792), (296, 800), (290, 850), (236, 868), (190, 858)], "94582f", 0.72)
line([(165, 900), (196, 868), (240, 872), (236, 965), (180, 962), (160, 940)], 3.6, INK, close=True); line([(182, 832), (212, 800), (246, 826), (218, 866), (186, 852)], 3.6, INK, close=True); line([(204, 834), (216, 824), (226, 838), (212, 846)], 3, INK, close=True); line([(214, 796), (292, 800), (296, 838), (244, 858)], 3.6, INK); line([(176, 906), (206, 914), (232, 898)], 3, INK)
patch([(176, 762), (148, 706), (160, 640), (216, 606), (286, 616), (322, 664), (300, 688), (262, 656), (212, 662), (184, 706)], "b99a68", 0.74)
line([(176, 764), (148, 706), (160, 640), (216, 606), (286, 616), (322, 660)], 4, INK); line([(176, 764), (184, 706), (212, 664), (262, 656), (296, 684)], 4, INK)
for a, b in [((152, 690), (186, 700)), ((160, 652), (196, 682)), ((184, 622), (212, 662)), ((222, 606), (236, 656)), ((258, 608), (262, 654)), ((292, 622), (282, 664))]: line([a, b], 2.6, INK)
patch([(300, 700), (360, 672), (424, 684), (452, 744), (466, 780), (460, 806), (420, 846), (360, 832), (306, 800), (292, 748)], "f0dfc2", 0.7)
patch([(204, 742), (262, 722), (306, 706), (306, 742), (258, 768), (214, 766)], "dba888", 0.7); patch([(422, 680), (486, 676), (470, 706), (436, 712)], "dba888", 0.7)
line([(306, 706), (262, 722), (204, 742), (214, 766), (258, 768), (304, 744)], 3.8, INK); line([(422, 682), (486, 676), (470, 706), (436, 714)], 3.8, INK); line([(206, 688), (254, 700), (272, 716)], 3.4, INK); line([(206, 688), (238, 722)], 3.4, INK)
patch([(272, 706), (300, 668), (300, 616), (338, 626), (356, 588), (386, 616), (388, 656), (446, 626), (438, 664), (360, 690)], "b9702f", 0.82, straight=False)
line([(272, 706), (306, 674), (300, 616), (338, 628), (356, 588), (386, 618), (390, 656), (446, 626), (438, 664), (360, 690), (272, 706)], 4.2, INK); line([(306, 676), (350, 668), (390, 654)], 5.5, "7a431c"); line([(372, 586), (398, 582), (406, 612), (392, 644)], 3.4, INK)
line([(300, 744), (294, 780), (306, 806), (312, 850)], 3.8, INK); line([(424, 690), (446, 738), (466, 776), (460, 804)], 3.8, INK)
patch([(312, 734), (342, 698), (374, 730), (346, 768)], "fbf7ee", 0.98, hatch=False); line([(312, 734), (342, 697), (375, 730), (346, 769)], 4, INK, close=True); patch([(332, 734), (343, 723), (355, 734), (343, 746)], "8b2f3a", 0.95, hatch=False); line([(343, 734), (344, 735)], 5, "221815")
patch([(396, 716), (411, 697), (428, 714), (412, 733)], "fbf7ee", 0.98, hatch=False); line([(396, 716), (411, 696), (429, 714), (412, 734)], 3.6, INK, close=True); line([(413, 716), (414, 717)], 4.6, "221815")
patch([(372, 784), (402, 806), (446, 808), (440, 838), (408, 842), (384, 820)], "b23530", 0.85); line([(368, 782), (402, 806), (446, 808), (440, 838), (408, 843), (384, 820), (372, 786)], 3.8, INK); line([(394, 828), (420, 826), (436, 832)], 4.6, "e58a80")
line([(416, 766), (432, 778), (450, 770)], 3.4, INK); line([(440, 768), (444, 790)], 3.2, INK)
patch([(378, 838), (412, 850), (436, 848), (434, 902), (410, 890), (396, 878)], "d8d2c6", 0.75); line([(380, 836), (396, 876), (412, 880), (418, 896), (432, 906), (434, 850)], 3.4, INK); line([(404, 850), (416, 884)], 2.4, INK); line([(420, 850), (428, 888)], 2.4, INK)
patch([(286, 856), (326, 912), (344, 944), (382, 906), (370, 888), (330, 896), (300, 850)], "c98a34", 0.85); line([(286, 856), (330, 908), (342, 944), (354, 932), (384, 904)], 3.6, INK); line([(384, 906), (380, 968)], 3.4, INK); line([(236, 962), (228, 984)], 3.4, INK); line([(296, 876), (290, 968)], 3.2, INK); line([(322, 930), (318, 976)], 2.6, INK)
patch([(306, 760), (330, 764), (330, 786), (308, 784)], "e79a86", 0.55)
# ---- Larry: ears up, goggles, tongue out, neck and all, scarf
patch([(912, 470), (990, 470), (1016, 540), (1022, 700), (1010, 900), (912, 905), (918, 700), (936, 610), (900, 560)], "e5bd92", 0.66); patch([(846, 500), (900, 470), (975, 500), (972, 580), (930, 608), (860, 600), (820, 588), (822, 556)], "efd0ab", 0.72)
for e in [[(852, 432), (838, 384), (862, 330), (888, 372), (890, 424)], [(964, 420), (966, 362), (978, 322), (1016, 358), (1006, 420), (986, 446)]]: patch(e, "efd0ab", 0.7); line(e, 4, INK)
patch([(860, 420), (852, 386), (864, 352), (878, 384), (880, 418)], "e68f98", 0.8); patch([(976, 412), (976, 366), (986, 344), (1002, 368), (994, 412)], "e68f98", 0.8)
line([(1006, 440), (1024, 486), (1010, 492), (1026, 530), (1012, 536), (1030, 580), (1014, 586), (1028, 640), (1014, 660), (1024, 690)], 3.8, INK, straight=True); line([(860, 480), (832, 526), (820, 556), (816, 582), (838, 600)], 3.8, INK)
patch([(842, 448), (872, 422), (908, 440), (906, 474), (870, 484), (846, 472)], "5a4636", 0.9); patch([(918, 446), (950, 418), (1000, 432), (1002, 470), (956, 490), (924, 474)], "5a4636", 0.9)
for c in [[(856, 454), (876, 438), (896, 450), (890, 470), (866, 472)], [(934, 452), (958, 434), (988, 444), (984, 468), (956, 476), (938, 470)]]: patch(c, "d9c765", 0.95, hatch=False); line(c, 3, INK, close=True)
line([(842, 448), (872, 422), (908, 440), (906, 474), (870, 484), (846, 472)], 4, INK, close=True); line([(918, 446), (950, 418), (1000, 432), (1002, 470), (956, 490), (924, 474)], 4, INK, close=True); line([(904, 446), (922, 446)], 6, INK); line([(1000, 440), (1016, 424)], 5, INK)
patch([(922, 516), (948, 488), (978, 512), (952, 544)], "fbf7ee", 0.98, hatch=False); line([(922, 516), (948, 487), (979, 512), (952, 545)], 3.8, INK, close=True); patch([(938, 516), (950, 505), (963, 516), (950, 528)], "4f93a8", 0.95, hatch=False); line([(950, 516), (951, 517)], 4.6, "1c1c20")
line([(830, 534), (848, 556), (872, 544), (874, 530)], 3.6, INK); line([(848, 556), (846, 590)], 3.2, INK)
patch([(836, 598), (880, 598), (924, 566), (914, 606), (880, 632), (850, 628)], "b23530", 0.88); line([(832, 596), (880, 598), (926, 564), (914, 606), (880, 634), (850, 628), (836, 598)], 3.8, INK); line([(858, 620), (884, 616)], 5, "e58a80")
patch([(840, 628), (870, 634), (884, 650), (870, 668), (846, 660)], "9cc7e2", 0.9); line([(840, 626), (838, 646), (852, 666), (874, 666), (886, 648)], 3.2, "4a7ea6"); patch([(910, 612), (930, 636), (926, 664), (908, 668), (902, 644)], "9cc7e2", 0.9); line([(910, 612), (932, 638), (926, 666), (906, 666), (902, 640), (910, 612)], 3.2, "4a7ea6")
line([(944, 602), (966, 592), (978, 574)], 3, INK); patch([(960, 556), (986, 552), (988, 574), (964, 580)], "e79a86", 0.55)
line([(908, 664), (916, 700), (906, 728)], 3.8, INK); line([(904, 800), (914, 840), (900, 846), (914, 880), (902, 890), (910, 916)], 3.8, INK, straight=True)
patch([(904, 734), (960, 738), (1030, 700), (1046, 740), (1010, 780), (940, 804), (904, 790)], "c8402f", 0.9); patch([(1040, 706), (1118, 668), (1126, 706), (1052, 738)], "c8402f", 0.9); patch([(1050, 736), (1090, 746), (1132, 780), (1090, 792), (1052, 760)], "b5672a", 0.88); patch([(1004, 784), (1046, 760), (1080, 846), (1022, 866)], "c8402f", 0.9)
line([(904, 734), (960, 738), (1030, 698), (1046, 740), (1010, 780), (940, 804), (904, 792), (898, 760), (904, 734)], 4, INK); line([(1040, 706), (1118, 668), (1126, 706), (1052, 736)], 4, INK); line([(1050, 742), (1090, 746), (1132, 780), (1090, 792), (1050, 760)], 4, INK); line([(1004, 784), (1022, 866), (1080, 846), (1044, 762)], 4, INK); line([(912, 764), (970, 766), (1026, 734)], 3, "7d2219")
for k in range(5): line([(1024 + k * 13, 866 - k * 5), (1020 + k * 15, 890 - k * 4)], 2.8, INK)
for k in range(26): x = 930 + rng.random() * 70; y = 620 + rng.random() * 76; line([(x, y), (x + 4, y + 16)], 1.8, "b07c52", 0.6)
for k in range(18): x = 926 + rng.random() * 66; y = 812 + rng.random() * 84; line([(x, y), (x + 3, y + 16)], 1.8, "b07c52", 0.6)

out = Image.fromarray(np.dstack([page[..., :3], page[..., 3] * 245]).clip(0, 255).astype("uint8"), "RGBA").resize((W, H), Image.LANCZOS)
to = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "../../assets/textures/world/crayon_sign.png"); os.makedirs(os.path.dirname(to), exist_ok=True); out.save(to, optimize=True)
