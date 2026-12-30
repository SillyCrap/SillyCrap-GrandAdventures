#!/usr/bin/env python3
"""Shapes the land between and round the lower places, with the high mountain's own tools (sculpt_mountain.py): what's built, walked on or
met at an edge stays exactly as high as it was, and in between there are ridges, gullies, walls with ledges, scree and snow.

  python3 sculpt_lower.py <survey folder (survey_lower.gd)> <out.npz> [map.png]
"""
import os
import sys
import numpy as np
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sculpt_mountain as M
from sculpt_mountain import fbm, noise, ridged, smooth

STEP = 2.0
X0, X1, Z0, Z1 = -320, 340, -240, 210
W, D = int((X1 - X0) / STEP) + 1, int((Z1 - Z0) / STEP) + 1
X, Z = np.meshgrid(np.arange(X0, X1 + 1, STEP), np.arange(Z0, Z1 + 1, STEP))
FOOT = -74.0                                       # how far down it goes, into the mist
for n, v in dict(X0=X0, X1=X1, Z0=Z0, Z1=Z1, W=W, D=D, X=X, Z=Z, FOOT=FOOT).items(): setattr(M, n, v)

M.HORNS = [   # peaks: where, how high, how far they reach (x, z), which way they lean, how many ribs
    # south of the bog and Jade Valley: the ridge between them and the open country
    (-186, 34, 92, 30, 26, 0.2, 4), (-146, 52, 78, 24, 28, -0.2, 3), (-112, 26, 104, 28, 24, 0.1, 4), (-74, 46, 70, 22, 24, 0.2, 3), (-206, 82, 84, 24, 22, 0.0, 3), (-124, 84, 82, 24, 22, 0.0, 3), (-164, 92, 70, 20, 20, 0.1, 3),
    # north of them, over the Queen's cave
    (-196, -196, 88, 24, 26, 0.1, 3), (-150, -206, 96, 26, 26, -0.1, 4), (-104, -200, 84, 22, 28, 0.2, 3), (-74, -178, 66, 18, 22, 0.0, 3),
    # west of the climb
    (-44, -92, 66, 16, 20, 0.0, 3), (-46, -140, 74, 18, 22, 0.1, 3), (-44, -196, 72, 18, 24, -0.1, 3), (-34, -62, 52, 12, 14, 0.0, 3),
    # east of it
    (44, -150, 78, 18, 24, 0.1, 3), (86, -168, 104, 28, 28, -0.2, 4), (130, -150, 94, 26, 22, 0.2, 4), (60, -210, 84, 20, 18, 0.0, 3), (118, -212, 110, 26, 26, 0.1, 4),
    # the sunny side
    (146, 10, 86, 22, 24, 0.1, 4), (139, -20, 98, 15, 17, -0.2, 5), (128, 46, 66, 22, 20, -0.2, 3), (184, -20, 58, 24, 26, 0.0, 3), (168, 52, 52, 26, 24, 0.1, 3), (104, 74, 40, 20, 18, 0.0, 3), (72, 88, 14, 18, 18, 0.0, 3), (-70, 92, 22, 18, 18, 0.0, 3),
]
MOORED = [(206, 34.6, -99.4), (297, 37.3, -108.4)]                         # where its dolphins lie (scripts/world/sky_harbour.gd: FREIGHT, SADDLE)
WINDBRIDGE = [(147.1, 33.3, -72.1), (181.4, 34.6, -60.6)]                  # and the rope bridge to it from the shore (ASHORE): the crest has a gap for it
# The gorge Cloud Dock hangs over: on from the canyon's chasm (scripts/world/canyon_land.gd), and from under its stream, out east to the sea of clouds. How it runs (x, z), how high
# its bed is, how wide that is to either side.
GORGE = [[(44, -119, -36.5, 9), (54, -119, -37.5, 8), (70, -121, -40, 9), (100, -127, -45, 12), (135, -126, -50, 17), (165, -120, -56, 26), (215, -118, -64, 44)], [(45, -94, -5, 3), (49, -99, -19, 4), (55, -107, -30, 6), (62, -116, -36, 7)], [(52, -162, -17.4, 5), (52, -150, -22.4, 5), (53.5, -138, -28.4, 6), (56.5, -127, -35, 7), (58, -120, -38.5, 8)]]
# The rivers' own beds in the bottom of them (chasm_river.gd lays the water): [[(x, z, how high), ...], half as wide, how steep its banks are]. The second is Cloud Dock's stream, on its way down to the first over three ledges; the third's the river itself, on its way from Two Falls Camp (falls_land.gd, RUN).
RUNS = [[[(x, z, y - 1.5) for x, z, y, _ in GORGE[0]], 2.6, 0.55, 0.9], [[(52.0, -96.8, -20.2), (52.6, -100.4, -20.5), (52.8, -101.6, -25.6), (53.4, -105.4, -25.9), (53.8, -106.6, -31.0), (55.0, -110.6, -31.4), (55.4, -111.8, -36.2), (57.5, -118.5, -39.2)], 1.3, 0.8, 1.5], [[(52.0, -158.0, -19.6), (52.0, -150.0, -23.4), (53.5, -138.0, -29.4), (56.5, -127.0, -36.0), (58.0, -120.5, -39.4)], 2.2, 0.55, 0.9]]
STACKS = [(101, -139, 27, 6.0), (128, -113, 15, 4.6), (143, -139, 41, 7.5), (116, -106, -6, 5.0), (162, -103, 9, 5.5)]      # and what the weather left standing in it: x, z, how high, how thick


def lerp(a, b, t): return a + (b - a) * t


def load(at, name, n=1): a = np.fromfile(at + '/' + name, np.float32); return a.reshape(D, W).astype(float) if n == 1 else a.reshape(-1, n)


def lie(old, who, join):
    """How it lies seen from far off: as it did, softer, and beyond the old land's edges down in buttresses into the mist."""
    inside = who > 0; near = ndi.distance_transform_edt(~inside, return_indices=True)[1]; full = old[near[0], near[1]]; calm = ndi.gaussian_filter(full, 7)
    ribs = 26 * fbm(X * 0.4, Z, 80, 301, 2) + 30 * (ridged(X * 0.45, Z * 0.8, 62, 311, 2) - 0.45) + 10 * fbm(X, Z, 30, 321, 2)
    # the crest runs along the ridge south of the valleys and round the sunny side; from there it falls away south and east
    south = Z - np.interp(X, [-320, -220, -150, -60, -42, 42, 60, 110, 160, 340], [84, 84, 82, 66, 62, 62, 62, 76, 56, 30]) - ribs * 0.7; east = X - np.interp(Z, [-240, -120, -60, 0, 60, 210], [160, 160, 162, 176, 150, 110]) - ribs * 0.8
    west = (-224 - X - ribs * 0.5) * smooth(-100, -116, Z); off = np.sqrt(np.maximum(south, 0) ** 2 + np.maximum(east, 0) ** 2 + np.maximum(west, 0) ** 2); high = np.interp(Z, [-150, -60], [76, 52]); start = np.where(Z > 40, ndi.gaussian_filter(np.interp(X, [-320, -220, -150, -90, -44, 44, 70, 120, 160, 340], [62, 68, 66, 52, -14, -14, 14, 48, 56, 44]), 3), high)
    fall = 0.86 * off * smooth(0, 30, off) + 0.25 * np.maximum(off - 40, 0); falls = start - fall
    rim = np.minimum(np.minimum(X - X0, X1 - X), Z1 - Z) + 9 * fbm(X, Z, 36, 351, 2); falls = FOOT + 12 + np.logaddexp((falls - FOOT - 12) / 10, 0) * 10; falls = FOOT + (falls - FOOT) * smooth(0, 60, rim)
    mid = 1 - smooth(-24, 10, np.maximum(np.maximum(south, east), np.where(west > 0, west, -99))); return calm * mid + falls * (1 - mid), off


def gorge():
    """How high it may be at most, for the gorge's sake; and the pillars in it."""
    river = np.full((D, W), 1e9); foot = river.copy(); split = ridged(X * 0.92 + Z * 0.39, (Z * 0.92 - X * 0.39) * 0.75, 28, 171, 3); chip = ridged(X, Z, 12, 181, 2); x, z = X + 5 * fbm(X, Z, 30, 501, 2), Z + 5 * fbm(X, Z, 30, 511, 2); top = np.full((D, W), 1e9)
    for line in GORGE:
        for (x0, z0, y0, w0), (x1, z1, y1, w1) in zip(line[:-1], line[1:]):
            t = np.clip(((x - x0) * (x1 - x0) + (z - z0) * (z1 - z0)) / ((x1 - x0) ** 2 + (z1 - z0) ** 2), 0, 1); far = np.maximum(np.hypot(x - x0 - t * (x1 - x0), z - z0 - t * (z1 - z0)) - lerp(w0, w1, t), 0)
            rise = (1.5 + 1.7 * split + 0.9 * chip) * (1 + 2.4 * smooth(66, 46, X)); ledge = 13 * smooth(16, 26, far) * smooth(-0.1, 0.35, fbm(X, Z, 40, 521, 2)); top = np.minimum(top, lerp(y0, y1, t) + far * rise + 0.018 * far ** 2 - ledge)
    wx, wz = X + 2.2 * fbm(X, Z, 26, 503, 2), Z + 2.2 * fbm(X, Z, 26, 513, 2)
    for line, half, bank, up in RUNS:
        for (x0, z0, y0), (x1, z1, y1) in zip(line[:-1], line[1:]):
            t = np.clip(((X - x0) * (x1 - x0) + (Z - z0) * (z1 - z0)) / ((x1 - x0) ** 2 + (z1 - z0) ** 2), 0, 1); run = np.hypot(wx - x0 - t * (x1 - x0), wz - z0 - t * (z1 - z0)) + 2.6 - half
            foot = np.minimum(foot, run); river = np.minimum(river, lerp(y0, y1, t) + bank * np.maximum(run - 2.6, 0) + up * np.maximum(run - 5.0, 0))      # (nothing stands in it)
    stack = np.full((D, W), -1e9)
    for x0, z0, y, r in STACKS:
        a = np.arctan2(Z - z0, X - x0); far = np.hypot(X - x0, Z - z0) - r * (1 + 0.24 * np.sin(3 * a + x0) + 0.16 * np.sin(5 * a + z0)); stack = np.maximum(stack, y - np.where(far > 0, 1.2 + 4.0 * np.minimum(far, 1.5) + 11 * np.maximum(far - 1.5, 0), -1.4 * np.clip(-far / r, 0, 1)) + 1.5 * chip)
    return np.minimum(top, river), np.where(foot < 9.0, np.minimum(stack, river + 7.0 * np.maximum(foot - 6.0, 0)), stack), foot      # (past the feet of the pillars it's cut a way as well)


def shape(at, say=print):
    here, old, who, ink = (load(at, n) for n in ('h.bin', 'old.bin', 'who.bin', 'ink.bin')); few = load(at, 'few.bin', 6); tris = np.fromfile(at + '/tris.bin', np.float32).reshape(-1, 3, 3); bores = load(at, 'bores.bin', 3); ways = load(at, 'ways.bin', 4)
    floors = [[float(v) for v in l.split()] for l in open(at + '/floors.txt') if l.strip()]; join = np.fromfile(at + '/join.bin', np.float32)
    mine = who == 1; inside = (who >= 1) & (who <= 7); beside = (who == 8) & (Z > Z0); out = (who == 0) | beside      # (beside: the high mountain's there too, further down: ours comes down to it)
    base = np.where(inside, old, np.where(who == 9, here, 0)); base[0] = np.where(join > -900, join, base[0])                          # (the first row is the high mountain's last one)
    saddle = np.interp(Z, [-138, -126, -114, -102, -92], [-99, 50, 44, 52, -99]) + 3 * fbm(X, Z, 14, 47, 2) - 6 * (X > -217); base = np.where(inside & (X <= -215), np.maximum(base, saddle), base)      # (there was a slit here, one step wide, between the crest over the hidden wood and the high mountain)
    # Where the pieces next door end up on top of a cliff they come up to whatever's here (their `old` is this land), so the skyline needn't be
    # as level as it was. Only where they end low, by a path or a river, is the edge fixed. What's further in than anybody asks doesn't count.
    town = (who >= 2) & (who <= 5); deep_in = ndi.distance_transform_edt(town) * STEP; rim = town & (deep_in <= 2.1); near = ndi.distance_transform_edt(~rim, return_indices=True)[1]; at_rim = base[near[0], near[1]]; rim_at = near; sill = np.interp(who[near[0], near[1]], [2, 3, 4, 5], [4, -12, 20, 999])
    lends = town & (at_rim > sill); base = np.where(lends & (deep_in > 4), at_rim, base); wood = (X <= -218) & (X >= -220) & (Z < 96) & (Z > -30) & (base > 30)
    target, off = lie(base, np.where(out, 0, 1), join); base = np.where(out, target, base)

    # From the valleys' edges the mountain leans back: a low cliff behind the houses, then ribs and ledges up to the crest, with room for snow
    # and trees. (Not where the hidden wood is behind it.)
    w = town * np.exp(-(np.hypot(*np.gradient(here, STEP)) / 0.5) ** 2) + 1e-6; lie_of = lambda a: ndi.gaussian_filter(a, 5); ground = np.where(lends[near[0], near[1]], (lie_of(here * w) / lie_of(w))[near[0], near[1]], at_rim); away = ndi.distance_transform_edt(~town) * STEP
    rise = (1.18 + 0.5 * fbm(X, Z, 70, 401, 2) + 0.5 * (ridged(X, Z, 46, 411, 2) - 0.45)) * (1 + 0.9 * smooth(-70, -56, X) * smooth(-44, -54, Z)); sills = np.clip(20 + 20 * fbm(X, Z, 44, 421, 2), 9, 38); lean = ndi.gaussian_filter(ground, 2) + sills + away * np.clip(rise, 0.75, 2.6) + 0.004 * away ** 2
    leans = smooth(-208, -186, X) * (away < 120) * (who <= 5) * (X < 60); trail = ndi.distance_transform_edt(ink < 0.1) * STEP
    # What stays: floors, trails, everything somebody put there; the edges of the pieces next door and of what's still the old land.
    touch = np.zeros((D, W), np.uint8); over = np.full((D, W), 1e9); under = np.full((D, W), -1e9); foot = np.full((D, W), 1e9)
    boxes = np.concatenate([few, np.concatenate([tris.min(1), tris.max(1)], 1)]).astype(np.float64); sky = np.full((D, W), 1e9)
    # The floating harbour off Cloud Dock hangs in the open air: the crest between it and the dock has a gap for its bridge, and a bay for the
    # islands and the dolphins at their moorings (they hang 20 m down). Without this whatever's lower than the crest counted as buried in it.
    for x0, y0, z0, x1, y1, z1 in np.concatenate([boxes[((boxes[:, 0] + boxes[:, 3]) / 2 > 152) & ((boxes[:, 2] + boxes[:, 5]) / 2 < 4) & (boxes[:, 2] > -122) & (boxes[:, 1] > -40)], np.array([[x - 17, y - 25, z - 17, x + 17, y, z + 17] for x, y, z in MOORED] + [[x - 5.5, y, z - 5.5, x + 5.5, 39.0, z + 5.5] for x, y, z in [(WINDBRIDGE[0][0] + (WINDBRIDGE[1][0] - WINDBRIDGE[0][0]) * k, 4.0 - 26.0 * k, WINDBRIDGE[0][2] + (WINDBRIDGE[1][2] - WINDBRIDGE[0][2]) * k) for k in np.linspace(0.16, 1, 9)]], float)]):
        s = np.s_[max(int((z0 - 3 - Z0) / STEP), 0):int((z1 + 3 - Z0) / STEP) + 2, max(int((x0 - 3 - X0) / STEP), 0):int((x1 + 3 - X0) / STEP) + 2]; sky[s] = np.minimum(sky[s], y0 - 5)
    cap = np.where(sky < 1e8, -sky, -1e9); lean_back = 1.3 + 1.5 * ridged(X * 0.92 + Z * 0.39, (Z * 0.92 - X * 0.39) * 0.75, 28, 171, 3) + 0.9 * ridged(X, Z, 12, 181, 2); gap = out | (mine & (X > 118) & (Z < -34) & (Z > -126)); M.cone(cap, gap & (cap < -1e8), lean_back * np.where(mine, 1.9, 1.0) * STEP, W, D, 8); cap = np.where(gap, -cap, 1e9)
    stays = np.where((who >= 6) & (who <= 7) & (X > 146), base, -1e9); M.cone(stays, out, np.full((D, W), 4.6 * STEP) * (0.75 + 0.5 * ridged(X, Z, 12, 181, 2)), W, D, 3); tight = sky < 1e8; cap = np.where(out & ~tight & (cap < 1e8), np.maximum(cap, stays), cap)      # (no sheer sheet where the old land ends: it comes down as a cliff)
    cut, stack, by = gorge(); open_air = (mine | out) & (X > 14); cap = np.where(open_air, np.minimum(cap, np.maximum(cut, np.minimum(stack, sky))), cap); stack = np.where(open_air & (stack > cut - 4), stack, -1e9)
    wrote = base.copy(); base = np.minimum(base, cap); target = np.minimum(target, cap); M.stand(boxes, base, W, D, float(X0), float(Z0), STEP, touch, over, under, foot)
    over = np.where(out, np.minimum(over, foot - 4), over); touch &= mine.astype(np.uint8)
    floor = np.zeros((D, W), bool); edge = np.full((D, W), 1e9); level = np.zeros((D, W))
    for x0, z0, x1, z1, y in floors:
        r = np.hypot(np.maximum(np.maximum(x0 - X, X - x1), 0), np.maximum(np.maximum(z0 - Z, Z - z1), 0)); level = np.where(r < edge, y, level); edge = np.minimum(edge, r); floor |= r < 0.1
    ring = (leans > 0.3) & (away < 14) & (away < edge) & (trail > 12) & ~town & mine; edge = np.where(ring, away, edge); level = np.where(ring, ground, level)
    held = (touch > 0) | (ink > 0.12); held = ndi.binary_dilation(held, iterations=1); held |= ndi.binary_dilation(floor, iterations=1); held &= mine
    met = (who >= 2) & ~lends; held |= met; held |= ndi.binary_dilation(met, iterations=1) & (mine | out); held[0] |= join > -900; held |= (X <= -218) & (Z < 96) & mine; held |= mine & (X <= -196) & (Z >= -62) & (Z <= -12) & (base < 12); held &= ~wood | (touch > 0)
    pockets, n = ndi.label(~held); deep = ndi.maximum(ndi.distance_transform_edt(~held), pockets, range(1, n + 1)); held |= np.concatenate([[False], np.array(deep) * STEP < 5])[pockets] & inside
    # (the last of those is the crack that leads to the hidden wood, and the hollow it opens into: nobody builds a mountain over the way home)
    say('held %.0f%% of what is ours' % (100 * held[mine].mean()))
    base = np.where(held, base, base); far = ndi.distance_transform_edt(~held) * STEP; free = ~held; climb = np.clip(1 - np.maximum(edge - 1, 0) / 14, 0, 1) * ((Z < -46) & (np.abs(X) < 34) | ring)
    split = ridged(X * 0.92 + Z * 0.39, (Z * 0.92 - X * 0.39) * 0.75, 28, 171, 3); chip = ridged(X, Z, 12, 181, 2); ribs = 0.25 + 1.25 * split + 0.55 * (chip - 0.4); easy = smooth(6, 34, far)
    steepest = 0.24 + (2.0 * smooth(0, 10, far) + 2.4 * easy * (0.6 + 0.4 * fbm(X, Z, 60, 7, 2))) * np.clip(ribs, 0.20 + 0.42 * easy, 1.7); steepest = np.maximum(steepest, climb * (2.0 + 2.6 * split + 1.2 * chip))
    down = np.maximum(steepest, 0.24 + (1.5 * smooth(0, 11, far) + 2.2 * smooth(6, 40, far)) * np.clip(ribs, 0.55, 1.5))
    lo = np.where(held, base, -1e9); hi = np.where(held, -base, -1e9); M.cone(lo, free, down * STEP, W, D, 8); M.cone(hi, free, steepest * STEP * 0.9, W, D, 8); hi = -hi
    # between something high and something low right beside it there's no room for a slope like that: there it's as steep as it was before
    torn = smooth(0, 9, lo - hi) * free * inside; hi = np.maximum(hi, lo); tame = 1.5 + 2.5 * np.clip(split, 0, 1); was = lerp(base, np.minimum(base, lean + 10 * (split - 0.4)), leans); lo = lerp(lo, was - tame - 9 * leans, torn); hi = lerp(hi, was + tame + 14 * leans, torn)
    wall = level - 1.2 + np.interp(edge, [0, 1, 3, 6, 10], [0, 1.5, 6.5, 10, 12]) * (0.8 + 0.5 * chip); lo = np.where(free & (climb > 0) & (edge < 10) & ~((np.abs(X) < 60) & (Z > -126) & (Z < -111)), np.maximum(lo, wall), lo)      # (nobody walks out of the climb, or up out of the valleys: the walls start as walls)
    lo = np.minimum(lo, cap - 1); hi = np.minimum(hi, cap); lo = np.where(free & (stack > -1e8), np.maximum(lo, np.minimum(stack - 2.5, hi - 0.01)), lo)
    soft = lo.copy()
    lo = np.where(wood, np.maximum(lo, base - 3), lo); hi = np.where(wood, np.minimum(hi, base + 16), hi); lo = np.where(lends, np.maximum(lo, np.minimum(base - 7, lerp(base, lean, leans) - 7)), lo)      # (nobody may look over the top at what's hidden behind the bog)
    lo = np.maximum(lo, np.where(free, under, lo)); hi = np.minimum(hi, np.where(free, over, hi))
    for a, b in zip(bores[:-1], bores[1:]):
        l = np.linalg.norm(b - a); i, j = int((a[0] - X0) / STEP), int((a[2] - Z0) / STEP)
        if l > 20 or l < 1e-3 or i < 5 or j < 5 or i >= W - 6 or j >= D - 6: continue
        s = np.s_[j - 5:j + 6, i - 5:i + 6]; near = (np.hypot(X[s] - a[0], Z[s] - a[2]) < 8.5) & (base[s] > a[1] + 7) & free[s]; lo[s] = np.where(near, np.maximum(lo[s], a[1] + 9.5), lo[s])
    need = np.where(lo > soft + 0.01, lo, -1e9)                                # (what has to stay covered)
    fly = np.full((D, W), 1e9)
    for x, y, z, r in ways:
        i0, i1, j0, j1 = int((x - r - X0) / STEP), int((x + r - X0) / STEP) + 2, int((z - r - Z0) / STEP), int((z + r - Z0) / STEP) + 2
        if i1 <= 0 or j1 <= 0 or i0 >= W or j0 >= D: continue
        s = np.s_[max(j0, 0):j1, max(i0, 0):i1]; fly[s] = np.where(np.hypot(X[s] - x, Z[s] - z) < r, np.minimum(fly[s], y), fly[s])
    hi = np.minimum(hi, np.where(free, np.maximum(fly, np.where(inside, np.minimum(base, 60), -1e9)), hi)); hi = np.maximum(hi, lo + 0.01)

    city = np.hypot(np.maximum(np.abs(X) - 92, 0), np.maximum(120 - Z, 0)); hi = np.where(out, np.minimum(hi, np.maximum(-46 + 1.3 * city * (1 + 0.3 * chip), -46)), hi); lo = np.where(out, np.minimum(lo, hi - 0.01), lo); hi = np.maximum(hi, lo + 0.01)      # (the city in the valley starts at z 127)

    goal = M.membrane(target, held, base, 26 + 10 * smooth(0, 60, off)); room = smooth(5, 30, far); up = M.horns(X, Z); k = 6.0; goal = goal + (np.logaddexp(goal / k, up / k) * k - goal) * room
    warp = (X + 16 * fbm(X, Z, 50, 21, 3), Z + 16 * fbm(X, Z, 50, 22, 3)); spurs = ridged(*warp, 64, 33, 3) - 0.42
    goal = goal + spurs * (15 + 14 * smooth(5, 70, off)) * smooth(5, 34, far) + fbm(X, Z, 26, 55, 3) * 3.2 * smooth(4, 20, far)
    crest = 92 + 26 * fbm(X, Z, 84, 431, 3) + 16 * (ridged(X, Z, 52, 441, 2) - 0.45) - 0.95 * np.maximum(Z - 66 - 14 * fbm(X, Z, 60, 451, 2), 0) - 1.5 * np.maximum(X + 62, 0) * (Z > -44); goal = lerp(goal, np.logaddexp(goal / 8, crest / 8) * 8, leans * (X < -40) * (Z > -34))      # (the ridge south of the valleys)
    goal = np.where(leans > 0, lerp(goal, -np.logaddexp(-goal / 7, -(lean + spurs * 11 * smooth(4, 30, away)) / 7) * 7, leans), goal)
    # the canyon's chasm doesn't stop where its land does: in the west it's a cleft that winds on into the mountain, and closes
    a = -X; bend = np.interp(a, [44, 50, 62], [-123.5, -121.5, -127]); wide = np.interp(a, [44, 52, 62], [2.6, 2.0, 0.0]) + 0.8 * fbm(X, Z, 9, 71, 2); bed = np.interp(a, [44, 50, 62], [-13, -6, 40]); cleft = bed + np.maximum(np.abs(Z - bend) - wide, 0) * 3.4
    slot = (a > 43) & (a < 62) & (np.abs(Z - bend) < 24); goal = np.where(slot, np.minimum(goal, cleft), goal); lo = np.where(slot & free, np.minimum(lo, cleft - 1), lo); hi = np.maximum(hi, lo + 0.01)
    goal = np.where(free, np.maximum(goal, stack), goal)
    peak = smooth(-4, 26, up - goal + 20) * smooth(45, 90, up); bench = smooth(8, 36, far) * (1 - 0.55 * peak); goal = M.benches(goal, 0.8 * bench)
    hard = 0.6 + 0.8 * (0.5 + 0.5 * fbm(X * 0.8 + Z * 0.6, (Z * 0.8 - X * 0.6) * 2.2, 70, 61, 3)); rock = 0.5 + 0.62 * fbm(X * 0.9 + Z * 0.44, (Z * 0.9 - X * 0.44) * 1.5, 56, 77, 3)
    sound = np.maximum(smooth(0.42, 0.66, rock + 0.10 * smooth(60, 110, goal) + 0.30 * smooth(-6, 14, up - goal)), np.maximum(climb, slot * 1.0)); most = 0.62 + 0.14 * fbm(X, Z, 24, 83, 2) + sound * (1.6 + 1.5 * split + 0.9 * chip); most = np.maximum(np.maximum(most, (climb > 0.1) * 3.4), (stack > goal - 40) * 13.0)
    hard *= 1 - 0.90 * leans * smooth(-30, -50, X)
    h = np.where(held, base, np.clip(goal, lo, hi)); jit = np.random.default_rng(5).random(W * D); loose = np.zeros((D, W))
    for k, rounds in ((0.030, 26), (0.034, 22), (0.030, 14)):
        area = M.rain(h, goal, lo, hi, free, hard, W, D, STEP, rounds, k, 0.48, 0.045, jit, 1); was = h; h = M.stands(h, most, lo, hi, free); loose += np.clip(h - was, 0, 3)
    h = np.where(free, np.clip(M.benches(h, 0.6 * bench), lo, hi), h)
    gx, gz = np.gradient(h, STEP, axis=1), np.gradient(h, STEP, axis=0); steep = ndi.gaussian_filter(np.hypot(gx, gz), 1.3)
    bed = 13.0 + 5.0 * fbm(X, Z, 90, 88, 2); lift = 0.24 * X - 0.17 * Z + 22 * fbm(X, Z, 46, 99, 3); t = (h + lift) / bed; part = t - np.floor(t); stepped = (np.floor(t) + smooth(0.30, 0.94, part)) * bed - lift
    share = smooth(1.2, 2.0, steep) * smooth(2, 12, far) * free * (0.25 + 0.7 * smooth(-0.2, 0.3, fbm(X, Z, 34, 161, 3))); h = np.where(free, np.clip(h + (stepped - h) * share, lo, hi), h)
    joint = ridged(X * 0.94 + Z * 0.34, (Z * 0.94 - X * 0.34) * 0.8, 22, 131, 3) - 0.42; small = ridged(X * 0.80 - Z * 0.60, Z * 0.80 + X * 0.60, 10, 141, 2) - 0.42
    h = np.where(free, np.clip(h + (joint * 4.2 * smooth(3, 16, far) + small * 2.0 * smooth(1, 7, far) + fbm(X, Z, 7, 151, 2) * 0.5) * np.clip(steep, 0, 2.6) * smooth(0.55, 1.3, steep), lo, hi), h)
    was = h; h = M.stands(h, np.maximum(most, 0.66), lo, hi, free); loose += np.clip(h - was, 0, 3)
    gx, gz = np.gradient(h, STEP, axis=1), np.gradient(h, STEP, axis=0); steep = np.hypot(gx, gz); sm = ndi.gaussian_filter(h, 1.3); h = np.where(free, np.clip(h + (sm - h) * (1 - smooth(0.75, 1.15, steep)), lo, hi), h); h = np.where(held, base, h)
    # No teeth: nothing that stands up (or drops) on its own, one point wide. A point like that is a paper cone, not a rock.
    mild = held & (touch == 0) & (ndi.maximum_filter(ink, 3) < 0.1) & ~floor & ~ndi.binary_dilation(met) & mine & (np.abs(X) > 26) & (Z > -232); loosened = (free | mild) & ~slot
    for _ in range(3):
        flat = ndi.grey_opening(h, (3, 3)); h = np.where(loosened & (h > flat + 1.5), np.maximum(flat + 1.5, np.minimum(need, h)), h); full = ndi.grey_closing(h, (3, 3)); h = np.where(loosened & (h < full - 2.0), np.minimum(full - 2.0, np.maximum(over, h)), h)
        q = ndi.convolve(h, np.array([[1, 2, 1], [2, 0, 2], [1, 2, 1]]) / 12.0); tooth = np.abs(h - q) > 3.0; h = np.where(loosened & tooth, np.clip(q + np.clip(h - q, -3.0, 3.0), np.minimum(need, h), np.maximum(over, h)), h)

    # What isn't ours is open; along the edges it goes on under the neighbours a little, and just below them.
    h = np.where(town & ~lends, base, h); h = np.where(town & (deep_in > 2.1), h[rim_at[0], rim_at[1]], h)
    apart = np.max([np.where(town & (who != k), smooth(16, 9, ndi.distance_transform_edt(who != k) * STEP), 0) for k in (2, 3, 4, 5)], 0); h = np.where(town, lerp(h, old, apart * smooth(3, 9, deep_in)), h)      # (where two of them meet each other there's no rim of ours: both come to the old valley floor there)
    ours = mine | out; near_ours = ndi.binary_dilation(ours, iterations=2); inner = ndi.distance_transform_edt(~ours) * STEP; next_door = (who >= 6) & (who <= 7) & near_ours; h = np.where(next_door, base - np.clip(0.45 * inner, 0, 1.6), h)
    under = np.interp(Z, [106, 108, 110, 116], [0, 0.7, 2.5, 9.0]); edge = h[int((106 - Z0) / STEP)]; h = np.where((Z > 107) & (np.abs(X) < 142), np.minimum(h, edge - under), h)      # (from there on it's the valley city's hill: ours goes in under it)
    keep = ours | next_door; keep[0] |= join > -900; sq = keep[:-1, :-1] & keep[:-1, 1:] & keep[1:, :-1] & keep[1:, 1:]
    wide_ = ndi.binary_dilation(ours, np.ones((3, 3))); sq |= (wide_[:-1, :-1] & wide_[:-1, 1:] & wide_[1:, :-1] & wide_[1:, 1:]) & ((who[:-1, :-1] >= 2) & (who[:-1, :-1] <= 5) | (who[1:, 1:] >= 2) & (who[1:, 1:] <= 5) | ours[:-1, :-1] | ours[1:, 1:] | ours[:-1, 1:] | ours[1:, :-1])
    lip = (who == 4) & (deep_in <= 2.1) & (Z < 98) & (np.abs(h - here) < 1.2) & (np.hypot(*np.gradient(h, STEP)) < 0.8); say('goes in under Lantern Town at %d spots' % lip.sum()); h = np.where(lip, np.minimum(here, h) - 0.4, h)      # (on ground you can walk on it mustn't stick out over theirs, which has bumps of its own)
    # Jade Valley's own ground stops a metre and a half short of its box on the east side (its squares don't come out even): there ours goes one square further in, half a metre down.
    more = ndi.binary_dilation(wide_, np.ones((3, 3))) & (who == 3) & ~wide_; h = np.where(more, np.minimum(here, h) - 0.5, h); both = wide_ | more; sq |= both[:-1, :-1] & both[:-1, 1:] & both[1:, :-1] & both[1:, 1:] & (more[:-1, :-1] | more[1:, 1:] | more[:-1, 1:] | more[1:, :-1])
    cx, cz = X[:-1, :-1] + 1, Z[:-1, :-1] + 1; sq &= ~((cx < -220) & (cz > -112) & (cz < 90)); sunk = beside & (h < here - 3); sq &= ~(sunk[:-1, :-1] & sunk[:-1, 1:] & sunk[1:, :-1] & sunk[1:, 1:]); open_ = np.full((D, W), 3, np.uint8); open_[:-1, :-1] = np.where(sq, 0, 3)
    kept = np.maximum(np.maximum(1 - smooth(1, 6, far), 1 - smooth(3, 8, away)), 1.0 * ndi.binary_dilation((over - h < 9) & free, iterations=1)); d = np.abs(h - base)
    walk = ndi.distance_transform_edt(~((ink > 0.1) | floor | (who >= 2) & (who <= 7))) * STEP
    say('next to what stays, it changes by %.1f m at most' % (d * inside * (far < 3)).max())
    return dict(by=by, h=h, base=np.where(mine & (gap | open_air), wrote, base), held=held, far=far, road=np.where(mine, ink, 0), wet0=np.zeros((D, W)), ash=np.zeros((D, W)), area=area, loose=loose, inside=inside, open=open_, kept=kept, lo=lo, hi=hi, who=who, climb=climb, grain=1 + 1.4 * smooth(8, 30, walk) + 2.0 * smooth(30, 90, walk))


def told(name):
    """One of climate.gd's numbers. They're only written down there."""
    import os, re
    m = re.search(r'const %s := (.+?)(?:  +#.*)?$' % name, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../scripts/land/climate.gd')).read(), re.M); return eval(m.group(1), {'__builtins__': {}})


PATCHY = told('PATCHY')


def climate(x, z, y):
    """How cold it is there, 0 to 1: scripts/land/climate.gd's cold()."""
    v, s, u, band = told('VALLEY'), told('SUN'), told('SOUTH'), told('BAND')
    warm = np.maximum(np.maximum(v[0] * smooth(v[1], v[2], x) * smooth(v[3], v[4], z), s[0] * smooth(s[1], s[2], x) * smooth(s[3], s[4], z)), u[0] * smooth(u[1], u[2], z)); return smooth(band[0], band[1], y - warm)


def layers(q):
    """What lies on it. Down here it's only just cold enough: snow high up and on the shady side, green low down, in the west and on the sunny side."""
    h = q['h']; gx, gz = np.gradient(h, STEP, axis=1), np.gradient(h, STEP, axis=0); steep = np.hypot(gx, gz); hidden = M.sky(h, W, D, STEP, 34.0); bowl = ndi.gaussian_filter(h, 4) - h; lee = np.clip((gx * 0.75 + gz * 0.66) / np.sqrt(1 + steep ** 2), -1, 1); some = fbm(X, Z, 34, 211, 4)
    line = climate(X, Z, h + PATCHY * (3.4 * some + 0.8 * np.clip(bowl, -1, 1) + 0.7 * np.clip(gz, -1, 1)))      # (as in works.gd, settle)
    fl = np.pad(h, 1, mode='edge'); one = [np.abs(h - q_) / STEP for q_ in (fl[1:-1, :-2], fl[1:-1, 2:], fl[:-2, 1:-1], fl[2:, 1:-1])]; flat = np.hypot(np.minimum(one[0], one[1]), np.minimum(one[2], one[3])); rest = np.minimum(steep, 0.35 * steep + 0.65 * flat)
    snow = 1.10 - 0.62 * smooth(0.66, 1.45, rest - 0.12 * bowl) - 0.5 * smooth(1.3, 2.2, rest) + 0.05 * np.clip(bowl, -4, 4) + 0.10 * lee + 0.16 * some; snow = np.clip(snow * line, 0, 1)
    foot = ndi.maximum_filter(np.where(steep > 1.3, 1.0, 0.0), 5); scree = np.clip(smooth(0.6, 3.5, q['loose']) * 0.8 + 0.5 * foot * smooth(1.1, 0.7, steep), 0, 1) * (1 - q['road']); flow = smooth(6.2, 8.4, np.log(np.maximum(q['area'], 1))); wet = np.clip(flow * 0.55, 0, 1) * (1 - 0.6 * line)
    late = smooth(0.38, 1.0, line); green = np.clip((1.10 - 0.98 * late) * smooth(1.25, 0.6, steep) + 0.3 * (1 - 0.8 * line) * smooth(0.0, 0.4, some) * smooth(1.0, 0.5, steep), 0, 1) * (1 - 0.75 * snow)
    by = q['by']; wet = np.maximum(wet, smooth(4.8, 2.8, by)); scree = np.maximum(scree, 0.85 * smooth(6.4, 3.4, by)); green = green * smooth(3.0, 5.6, by)      # (gravel along the river under Cloud Dock)
    return dict(snow=snow, scree=scree, wet=wet, green=green, hidden=np.clip((hidden - 0.18) * 1.5, 0, 1), steep=steep)


if __name__ == '__main__':
    import time
    t0 = time.time(); q = shape(sys.argv[1]); print('shaped %.0f s' % (time.time() - t0)); q.update(layers(q)); np.savez_compressed(sys.argv[2], **q)
    with open(sys.argv[2].replace('.npz', '.bin'), 'wb') as f:                      # for bake_lower.gd: width, depth, from where, then these, each point by point
        np.array([W, D, X0, Z0], np.int32).tofile(f)
        for n in ('h', 'base', 'road', 'snow', 'green', 'scree', 'wet', 'ash', 'hidden', 'kept', 'grain', 'open'): q[n].astype(np.float32).tofile(f)
    if len(sys.argv) > 3:
        from PIL import Image
        s = q['snow'][..., None]; rock = np.array([0.40, 0.42, 0.48]); white = np.array([0.95, 0.97, 1.0]); c = M.shade(q['h'])[..., None] * (1 - 0.6 * q['hidden'][..., None]) * (rock + (white - rock) * smooth(0.40, 0.55, s)); g = (q['green'] * smooth(0.3, 0.6, q['green']))[..., None]; c = c * (1 - 0.6 * g) + 0.6 * g * np.array([.30, .42, .2]) * M.shade(q['h'])[..., None]
        c[q['road'] > 0.3] *= [1.0, 0.75, 0.5]; c[q['open'] > 0] = c[q['open'] > 0] * 0.5 + [0.1, 0.0, 0.2]; Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).resize((W * 4, D * 4)).save(sys.argv[3])
    print('done %.0f s' % (time.time() - t0))
