#!/usr/bin/env python3
"""Sculpts the Queen Bee's cave: the way down from the honey cave's mouth, and the hall at the bottom of it, old and broken.

    pip install numpy scipy scikit-image fast-simplification
    python3 tools/land/sculpt_hive.py OUT.bin [PICTURE.png]          # then tools/land/sculpt_hive.gd makes the .res files of it

Everything's in metres from the middle of the hall's floor (bee_cave_passage.gd CHAMBER), x east, y up, z south. Heights are over the honey.
Angles go round the hall from east (0) by south (90, where you come in), west (180) and north (270). Change the numbers at the top and run it again.
"""
import sys, struct, time
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import map_coordinates, zoom
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import fast_simplification

STEP = 0.32
LOW, HIGH = np.array([-52.0, -2.6, -48.0]), np.array([50.0, 46.0, 68.0])
MID = np.array([0.0, -6.0])                                   # the hall's middle: x, z
# how far it is to the wall, going round
WALL = [(0, 42), (18, 46), (36, 41), (55, 38), (75, 36), (90, 36), (105, 36), (120, 38), (140, 41), (160, 43), (178, 49), (194, 43), (212, 40), (228, 36.5), (242, 30.8), (256, 35), (270, 39), (288, 41), (308, 43), (330, 42), (345, 42)]
# the ledge round it: how far out its edge is, how high it lies (0.5 is the beach; -2 where there's none)
EDGE = [(0, 32.5), (18, 33.5), (36, 30.5), (55, 28.0), (70, 24), (90, 22.5), (108, 24), (122, 31), (140, 34.5), (165, 36), (190, 36), (208, 33.5), (222, 27), (236, 18.5), (252, 18.5), (262, 24), (268, 40), (300, 46), (308, 40), (316, 32), (335, 32)]
RISE = [(0, 8.7), (36, 9.0), (70, 9.0), (110, 9.0), (166, 0.5), (190, 0.5), (236, 8.34), (262, 8.34), (268, 8.34), (300, 8.4), (330, 8.4)]
NOWHERE = (266, 304)                                          # between these there's no ledge, only honey up to the wall
BEACH = (116, 238, 19.5)                                      # from where to where, and how far out it starts
BED = -1.15
# the way down: x, floor, z (bee_cave_passage.gd ROUTE is the same points, in the world)
DOWN = np.array([(0.0, 28.40, 69.75), (0.0, 28.41, 66.0), (0.0, 26.75, 61.85), (0.3, 24.2, 56.8), (4.6, 20.4, 49.0), (3.4, 16.2, 41.2), (-1.6, 12.4, 34.4), (-0.6, 9.0, 27.5), (0.0, 9.0, 22.0)])
SHAFT = (0.55, 55.6, 2.15)                                    # the crack in the tunnel's roof you see daylight through
SKY = (9.0, -15.0, 3.6)                                       # and the hole in the hall's: x, z, how wide
COLUMNS = [(18.5, 15.0, 2.5), (-25.0, -17.5, 2.7), (3.5, -34.0, 3.1), (26.5, -24.5, 2.5), (-19.5, 17.0, 1.9)]
GATE, GATE_TURN = np.array([-13.94, 8.34, -32.68]), np.pi / 8  # the sealed gate stands here, looking back at the hall
ISLES = [(10.8, 6.6, 3.1, 0.42), (-6.0, 11.5, 1.5, 0.35), (17.5, -7.5, 2.0, 0.6), (13.0, -27.0, 2.6, 0.9), (-5.0, -30.0, 1.8, 0.5)]      # x, z, how wide, how high: the first's under the turtle's chin
# the mouth's own outline, where the two meet (bee_cave_passage.gd MOUTH_SECTION)
SECTION = [(-3.28, -2.0), (-3.42, 1.86), (-3.64, 2.64), (-3.20, 3.08), (-2.78, 3.26), (-2.28, 3.92), (-1.42, 4.02), (-0.58, 4.71), (0.36, 5.61), (1.28, 5.19), (2.06, 4.50), (2.72, 4.40), (3.26, 3.03), (3.52, 1.82), (3.28, -2.0)]

rng = np.random.default_rng(23)
_lat = rng.random((64, 64, 64)).astype(np.float32)


def noise(p, freq, octaves=3, seed=0.0):
    """-1..1"""
    out = np.zeros(p.shape[0], np.float32); amp = 1.0; total = 0.0
    for o in range(octaves):
        q = (p * freq + seed + o * 17.3) % 64.0
        out += amp * map_coordinates(_lat, q.T, order=1, mode='grid-wrap'); total += amp; amp *= 0.5; freq *= 2.03
    return (out / total - 0.5) * 2.0


def blocks(p, size, seed):
    """The rock's broken into blocks. For every point: how far its block sticks out (-1..1, and it's tilted), how near a crack it is, three numbers of its own."""
    q = p / np.array(size); r = np.random.default_rng(seed); lo = np.floor(q.min(0)) - 1; hi = np.ceil(q.max(0)) + 1; n = (hi - lo).astype(int)
    seeds = lo + np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing='ij'), -1).reshape(-1, 3) + r.random((n.prod(), 3)) * 0.92
    d, i = cKDTree(seeds).query(q, k=2, workers=-1); own = r.random((len(seeds), 3)) * 2 - 1; tilt = r.normal(size=(len(seeds), 3)) * 0.55
    k = i[:, 0]; return (own[k, 0] + ((q - seeds[k]) * tilt[k]).sum(1)).astype(np.float32), (d[:, 1] - d[:, 0]).astype(np.float32), own[k].astype(np.float32)


def stone(p, big=1.0, seed=0.0):
    """Granite, broken in upright blocks: how far each sticks out, with the cracks between them."""
    q = p + seed * 13.0; shake = 0.6 * big * np.stack([noise(q, 0.13, 2, 3.0), 0.5 * noise(q, 0.13, 2, 23.0), noise(q, 0.13, 2, 43.0)], 1); a, c, own = blocks(q + shake, (2.9 * big, 6.0 * big, 2.9 * big), 5); b, d, _ = blocks(q + 50, (1.25 * big, 2.3 * big, 1.25 * big), 6)
    return 0.62 * big * a + 0.26 * big * b + 0.06 * noise(q, 1.6, 2, 40.0) + 0.40 * big * np.exp(-(c / 0.05) ** 2) + 0.14 * big * np.exp(-(d / 0.07) ** 2), own


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def round_(table):
    a = np.array([t[0] for t in table], float); v = np.array([t[1] for t in table], float)
    return PchipInterpolator(np.concatenate([a - 360, a, a + 360]), np.tile(v, 3))


wall, edge, rise = round_(WALL), round_(EDGE), round_(RISE)


def spin(x, z):
    dx, dz = x - MID[0], z - MID[1]; return np.degrees(np.arctan2(dz, dx)) % 360.0, np.hypot(dx, dz)


def at(angle, far, y=0.0):
    a = np.radians(angle); return np.array([MID[0] + np.cos(a) * far, y, MID[1] + np.sin(a) * far])


def curve():
    """The way down as a smooth line, a point every so often: x, floor, z, with z always going down."""
    t = np.linspace(0, len(DOWN) - 1, 400); k = np.arange(len(DOWN)); return np.stack([PchipInterpolator(k, DOWN[:, j])(t) for j in range(3)], 1)


LINE = curve()


def ground(x, z):
    """The floor's height, without its roughness."""
    a, far = spin(x, z); g = np.full(len(x), BED); inside = smooth(BEACH[0], BEACH[0] + 8, a) * smooth(BEACH[1], BEACH[1] - 6, a)
    out = far - BEACH[2]; g = np.maximum(g, BED + (0.5 - BED) * smooth(-4.5, 1.8, out) * inside)
    ring = rise(a) - 5.0 * np.maximum(edge(a) - far, 0); none = (a > NOWHERE[0]) & (a < NOWHERE[1]); g = np.where(none, g, np.maximum(g, ring))
    for (ix, iz, wide, high) in ISLES: g = np.maximum(g, high - 0.9 * np.maximum(np.hypot(x - ix, z - iz) - wide, 0) ** 1.5)
    return g


WAYS = {}
def ways():
    """Where feet go: these stay clear and even. Angle, how far out."""
    def arc(points): return np.array([at(a, f) for a, f in points])
    w = {'overlook_west': arc([(90, 28), (100, 29), (112, 31), (124, 34.4), (138, 37.2), (152, 39.0), (166, 39.0), (176, 33), (184, 27)]),
         'gate_west': arc([(180, 33), (190, 38.5), (202, 38.2), (214, 35.6), (224, 31.0), (234, 25.5), (242, 25.0)]),
         'pantry': arc([(90, 28), (76, 29), (62, 31.5), (48, 33.6), (34, 35.2), (20, 38.0), (8, 36.6), (356, 35.6), (344, 34.7), (332, 34.6), (322, 34.8)]),
         'beach': arc([(184, 27), (170, 26), (156, 26), (140, 26.5), (128, 26)]), 'beach_north': arc([(184, 27), (200, 25.0), (214, 23.5)])}
    for k, v in w.items(): v[:, 1] = ground(v[:, 0], v[:, 2]); WAYS[k] = v
    WAYS['down'] = DOWN[:-1].copy()
ways()


def off_way(x, z, most=6.0):
    """How far it is to the nearest way (not further than most)."""
    best = np.full(len(x), most, np.float32); p = np.stack([x, z], 1)
    for v in WAYS.values():
        for i in range(len(v) - 1):
            a, b = v[i, [0, 2]], v[i + 1, [0, 2]]; e = b - a; t = np.clip(((p - a) @ e) / (e @ e), 0, 1); best = np.minimum(best, np.hypot(*(p - a - t[:, None] * e).T))
    return best


def roof(x, z):
    a, far = spin(x, z); s = np.clip(far / wall(a), 0, 1.2); return 33.0 - 13.5 * s ** 2.3


def spikes():
    """Stalactites (hanging from the roof: x, top, z, how long, how thick) and what's grown up under them."""
    r = np.random.default_rng(41); down, up = [], []
    for _ in range(900):
        if len(down) >= 105: break
        a, s = r.uniform(0, 360), np.sqrt(r.uniform(0.02, 0.93)); far = wall(a) * s; q = at(a, far); x, z = q[0], q[2]
        if np.hypot(x - SKY[0], z - SKY[1]) < SKY[2] + 1.8 or (abs(x) < 7 and z > 20): continue
        crowd = noise(np.array([[x, 0, z]]), 0.09, 1, 5.0)[0]
        if crowd < r.uniform(-0.6, 0.35): continue
        top = roof(np.array([x]), np.array([z]))[0]; room = top - max(ground(np.array([x]), np.array([z]))[0], 0) - 6.5; long = min(r.uniform(1.6, 5.5) if r.random() < 0.7 else r.uniform(5.5, 13.0), room)
        if long < 1.2 or any(np.hypot(x - d[0], z - d[2]) < 1.1 for d in down): continue
        down.append((x, top + 1.6, z, long + 1.6, 0.26 + 0.115 * long * r.uniform(0.7, 1.35), r.uniform(0, 0.16) * (r.random() < 0.4), r.uniform(-0.05, 0.05), r.uniform(-0.05, 0.05)))
        for _k in range(r.integers(0, 4)):                       # (they come in bunches, the small ones round a big one)
            t = r.uniform(0, 6.28); o = 0.6 + 0.16 * long + r.uniform(0, 0.9); l2 = long * r.uniform(0.25, 0.6); down.append((x + np.cos(t) * o, top + 1.4, z + np.sin(t) * o, l2 + 1.4, 0.18 + 0.10 * l2, 0.0, 0.0, 0.0))
        if r.random() < 0.6 and off_way(np.array([x]), np.array([z]))[0] > 3.2 and np.hypot(x + 2, z + 6) > 17: up.append((x, ground(np.array([x]), np.array([z]))[0] - 0.4, z, r.uniform(0.7, 3.4) + 0.4, r.uniform(0.3, 0.85)))
    return down, up


DOWNWARD, UPWARD = spikes()


def rubble():
    """What's come off the roof and the walls: x, y, z, half its size three ways, how it lies."""
    r = np.random.default_rng(77); out = []
    for _ in range(4000):
        if len(out) >= 210: break
        a = r.uniform(0, 360); near = r.random() < 0.62; far = wall(a) - r.uniform(0.2, 2.6) if near else r.uniform(14, 33); q = at(a, far); x, z = np.array([q[0]]), np.array([q[2]]); g = ground(x, z)[0]
        big = r.uniform(0.25, 0.75) if r.random() < 0.72 else r.uniform(0.8, 2.3)
        if off_way(x, z)[0] < 2.3 + big * 1.3 or np.hypot(q[0] + 2, q[2] + 6) < 14.5 + big or (abs(q[0]) < 6 and q[2] > 15) or np.hypot(q[0] - GATE[0], q[2] - GATE[2]) < 5.5: continue
        if not near and g < BED + 0.2 and big < 1.3: continue
        m = np.linalg.qr(r.normal(size=(3, 3)))[0]; m = m if r.random() < 0.35 or big < 0.8 else np.linalg.qr(np.eye(3) + 0.35 * r.normal(size=(3, 3)))[0]
        out.append((q[0], g + big * r.uniform(-0.1, 0.35), q[2], big * r.uniform(0.7, 1.5), big * r.uniform(0.45, 0.9), big * r.uniform(0.7, 1.3), m))
    return out


RUBBLE = rubble()


def air(p):
    """How far into the open a point is (metres, near enough); less than nothing in the rock."""
    x, y, z = p.T; big, crack, own = blocks(p + 1.6 * np.stack([noise(p, 0.07, 2, 3.0), noise(p, 0.07, 2, 23.0), noise(p, 0.07, 2, 43.0)], 1), (6.2, 7.6, 6.2), 5)
    mid_, crack2, own2 = blocks(p + 50, (2.3, 2.9, 2.3), 6); small, crack3, _ = blocks(p + 90, (0.85, 1.0, 0.85), 7); fine = noise(p, 0.8, 3, 40.0)
    jag = 1.75 * big + 0.62 * mid_ + 0.17 * small + 0.10 * fine
    gaps = 1.1 * np.exp(-(crack / 0.045) ** 2) + 0.34 * np.exp(-(crack2 / 0.06) ** 2) + 0.09 * np.exp(-(crack3 / 0.08) ** 2)
    beds = np.abs(((y + x * 0.13 - z * 0.08 + 1.2 * noise(p, 0.05, 2, 9.0)) / 3.3) % 1.0 - 0.5); jag = jag + gaps + 0.55 * smooth(0.09, 0.0, beds)
    # the hall: walls that lean in and out, the roof, the floor
    a, far = spin(x, z); R = wall(a); lean = 1.6 * np.sin((y - 3) * 0.23 + np.radians(a) * 3.0) - 0.05 * np.maximum(y - 14, 0)
    w = R + lean - far + jag; top = roof(x, z) - y + jag * 1.25
    chimney = SKY[2] + 0.10 * (y - 30) - np.hypot(x - SKY[0] - 0.25 * (y - 30), z - SKY[1]) + 0.35 * jag; top = np.maximum(top, np.where(y > 22, chimney, -9.0))
    # Cliffs are jagged because where you ask for the floor's height is shaken about, block by block; where it's flat that changes nothing.
    calm = smooth(1.5, 3.4, off_way(x, z)); sx, sz = x + calm * (1.15 * own[:, 1] + 0.45 * own2[:, 1] + 0.15 * fine), z + calm * (1.15 * own[:, 2] + 0.45 * own2[:, 2] + 0.15 * fine)
    g = ground(sx, sz); rough = calm * (0.16 * own2[:, 0] + 0.07 * small + 0.05 * fine) + 0.035 * fine; floor_ = (y - g - rough)
    slope = np.maximum(np.abs(ground(sx + 0.3, sz) - g), np.abs(ground(sx, sz + 0.3) - g)) / 0.3; floor_ = floor_ / np.sqrt(1 + np.minimum(slope, 5.0) ** 2) + smooth(1.2, 3.0, slope) * (0.45 * gaps + 0.25 * smooth(0.09, 0.0, beds))
    hall = np.minimum(np.minimum(w, top), floor_)
    # the way down
    t = np.interp(-z, -LINE[:, 2], np.arange(len(LINE))); k = np.arange(len(LINE)); cx = np.interp(t, k, LINE[:, 0]); fy = np.interp(t, k, LINE[:, 1]); run = -(z - 69.75)
    bend = np.gradient(LINE[:, 0]) / np.minimum(np.gradient(LINE[:, 2]), -1e-3); square = np.cos(np.arctan(np.interp(t, k, bend)))
    u = (x - cx) * square; h = y - fy; hw = 3.75 + 0.55 * np.sin(z * 0.31) + 0.9 * smooth(38, 28, z); hh = 5.9 + 0.8 * np.sin(z * 0.21 + 1.0) + 1.6 * smooth(40, 29, z)
    hw = hw - 0.75 * smooth(52.0, 56.0, z); s = ((np.abs(u) / hw) ** 2.6 + (np.maximum(h, 0) / hh) ** 2.2 + 1e-9) ** (1 / 2.4); tj = 0.55 * big + 0.42 * mid_ + 0.14 * small + 0.06 * fine + 0.30 * gaps
    wide = (1.0 - s) * np.minimum(hw, hh) + tj * smooth(0.2, 1.6, h + 0.6 * smooth(2.0, 3.0, np.abs(u))) * smooth(65.5, 62.0, z); shaft = np.where(h > 2.0, SHAFT[2] - np.hypot(x - SHAFT[0], z - SHAFT[1]) + 0.12 * tj, -9.0)
    tunnel = np.minimum(np.maximum(wide, shaft), (h - 0.05 * fine * smooth(66, 63, z) - 0.10 * small * smooth(1.6, 3.0, np.abs(u)) * smooth(65, 62, z)) * 0.92)
    lip = z > 62.0
    if lip.any():                                                                # at the lip it's the mouth's own outline
        q0, q1 = u[lip], h[lip]; d2 = np.full(len(q0), 1e9); ins = np.zeros(len(q0), bool)
        for i in range(len(SECTION)):
            a_, b_ = np.array(SECTION[i]), np.array(SECTION[(i + 1) % len(SECTION)]); e = b_ - a_; m = np.clip(((q0 - a_[0]) * e[0] + (q1 - a_[1]) * e[1]) / (e @ e), 0, 1)
            d2 = np.minimum(d2, (q0 - a_[0] - e[0] * m) ** 2 + (q1 - a_[1] - e[1] * m) ** 2); cr = (a_[1] > q1) != (b_[1] > q1); ins ^= cr & (q0 < a_[0] + (q1 - a_[1]) * e[0] / (e[1] if abs(e[1]) > 1e-9 else 1e-9))
        exact = np.minimum(np.where(ins, 1, -1) * np.sqrt(d2), h[lip]); mix = smooth(62.0, 65.0, z[lip]); tunnel[lip] = tunnel[lip] * (1 - mix) + exact * mix
    out = np.maximum(hall, np.where(z > 18, tunnel, -9.0))
    # the room the sealed gate stands in, and the stair behind it
    c, s_ = np.cos(GATE_TURN), np.sin(GATE_TURN); dx, dz = x - GATE[0], z - GATE[2]; gx, gz = dx * c - dz * s_, dx * s_ + dz * c; gy = y - GATE[1]
    room = np.minimum(np.minimum(3.9 - np.abs(gx) + 0.25 * mid_, 6.6 - gy + 0.4 * mid_ - 0.07 * gx * gx), np.minimum(gy, 5.0 - gz)); out = np.maximum(out, np.where(gz > -9.0, room, -9.0))
    # what stands and hangs in it
    for (px, pz, r0) in COLUMNS:
        near = np.hypot(x - px, z - pz) < 9.0
        if not near.any(): continue
        yy = y[near]; top_ = roof(np.array([px]), np.array([pz]))[0]; foot_ = ground(np.array([px]), np.array([pz]))[0]; m = np.clip((yy - foot_) / (top_ - foot_), 0, 1)
        r_ = r0 * (0.72 + 1.15 * np.abs(m - 0.45) ** 1.6 * 2.0) + 0.42 * big[near] + 0.40 * mid_[near] + 0.14 * small[near]; d = np.hypot(x[near] - px - 0.7 * np.sin(yy * 0.21 + px), z[near] - pz - 0.6 * np.cos(yy * 0.17 + pz)) - r_ + 0.5 * gaps[near]
        out[near] = np.minimum(out[near], d)
    tips = cKDTree([(q[0], q[2]) for q in DOWNWARD])
    for q in DOWNWARD:
        near = (np.abs(x - q[0]) < 2.6) & (np.abs(z - q[2]) < 2.6) & (y > q[1] - q[3] - 0.5)
        if not near.any(): continue
        t_ = (q[1] - y[near]) / q[3]; r_ = q[4] * np.clip(1 - t_, 0, 1.4) ** 0.8 * (1 + 0.22 * np.sin(y[near] * 5.1 + q[0] * 3) * (t_ > 0.1)) * (t_ < 1 - q[5]); ang = np.arctan2(z[near] - q[2], x[near] - q[0])
        d = np.hypot(x[near] - q[0] - q[6] * (q[1] - y[near]), z[near] - q[2] - q[7] * (q[1] - y[near])) - r_ * (1 + 0.16 * np.sin(ang * 4 + q[2]) + 0.10 * small[near]); out[near] = np.minimum(out[near], np.where(t_ < 1.0 - q[5], d * 0.93, np.maximum(d, (t_ - 1 + q[5]) * q[3])))
    for q in UPWARD:
        near = (np.abs(x - q[0]) < 2.4) & (np.abs(z - q[2]) < 2.4) & (y < q[1] + q[3] + 0.6)
        if not near.any(): continue
        t_ = (y[near] - q[1]) / q[3]; r_ = q[4] * np.clip(1 - t_, 0, 1.3) ** 0.65 * (1 + 0.16 * np.sin(y[near] * 6.0 + q[0])); out[near] = np.minimum(out[near], np.where(t_ < 1, (np.hypot(x[near] - q[0], z[near] - q[2]) - r_) * 0.9, np.hypot(np.hypot(x[near] - q[0], z[near] - q[2]), (t_ - 1) * q[3])))
    for (px, py, pz, ha, hb, hc, m) in RUBBLE:
        reach = max(ha, hb, hc) * 1.8 + 0.6; near = (np.abs(x - px) < reach) & (np.abs(z - pz) < reach) & (np.abs(y - py) < reach)
        if not near.any(): continue
        l = np.abs((p[near] - [px, py, pz]) @ m); e = l - [ha, hb, hc]; d = np.linalg.norm(np.maximum(e, 0), axis=1) + np.minimum(e.max(1), 0); d = np.maximum(d, (l.sum(1) - 0.78 * (ha + hb + hc)) * 0.58)      # (corners knocked off)
        out[near] = np.minimum(out[near], d + 0.10 * small[near] + 0.05 * fine[near])
    return out.astype(np.float32)


def volume():
    n = np.round((HIGH - LOW) / STEP).astype(int) + 1; C = 4; axes = [LOW[k] + np.arange(n[k]) * STEP for k in range(3)]; ca = [LOW[k] + np.arange(0, n[k] + C, C) * STEP for k in range(3)]
    rough = np.concatenate([air(q) for q in np.array_split(np.stack(np.meshgrid(*ca, indexing='ij'), -1).reshape(-1, 3), 4)]).reshape([len(k) for k in ca])
    full = zoom(rough, [((len(ca[k]) - 1) * C + 1) / len(ca[k]) for k in range(3)], order=1, grid_mode=False)[:n[0], :n[1], :n[2]]; full = np.clip(full, -4, 4); near = np.flatnonzero(np.abs(full) < 2.3)
    print('looking closely at', len(near), 'of', full.size, flush=True); flat = full.reshape(-1); i, j, k = np.unravel_index(near, full.shape); p = np.stack([axes[0][i], axes[1][j], axes[2][k]], 1)
    done = np.concatenate([air(q) for q in np.array_split(p, max(1, len(p) // 900000))]); flat[near] = np.clip(done, -4, 4); vol = flat.reshape(full.shape)
    vol[0], vol[-1], vol[:, 0], vol[:, -1], vol[:, :, 0] = -4, -4, -4, -4, -4; return vol                                  # (open at the mouth's end)


def lone(f, m, least):
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]]]); _, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(m, m)), directed=False); many = np.bincount(lab[f[:, 0]]); return f[many[lab[f[:, 0]]] > least]


def tidy(v, f):
    used = np.unique(f); to = np.zeros(len(v), int); to[used] = np.arange(len(used)); return v[used], to[f]


def normals(v, f):
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; n = np.cross(b - a, c - a); out = np.zeros_like(v)
    for k in range(3): out[:, k] = np.bincount(f.reshape(-1), np.repeat(n[:, k], 3), len(v))
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)


def look(vol, p, fill=-4.0): return map_coordinates(vol, ((p - LOW) / STEP).T, order=1, mode='constant', cval=fill)


def openness(v, n, vol):
    """How much room there is in front of a point, 0..1."""
    seen = np.zeros(len(v)); w = 0; r = np.random.default_rng(1); ways_ = r.normal(size=(36, 3)); ways_ /= np.linalg.norm(ways_, axis=1, keepdims=True)
    for d in ways_:
        face = np.clip(n @ d, 0, 1); clear = np.ones(len(v))
        for t in (0.5, 1.0, 1.9, 3.2, 5.0, 7.5): clear = np.minimum(clear, np.clip(0.5 + look(vol, v + n * 0.30 + d * t, 3.0) / 0.5, 0, 1))
        seen += face * clear; w = w + face
    return np.clip(seen / np.maximum(w, 1e-6), 0, 1)


def daylight(v, n):
    """How much of the light from the hole in the roof gets to a point, near enough: moss grows by it."""
    d = np.array([SKY[0] + 2.5, 38.0, SKY[1]]) - v; far = np.linalg.norm(d, axis=1); return np.clip((n * d).sum(1) / far, 0, 1) * smooth(48, 22, far)


def put(o, *arrays):
    for a in arrays: b = np.ascontiguousarray(a).tobytes(); o.write(struct.pack('<I', len(b))); o.write(b)


def floor_under(vol, x, z, top=20.0):
    y = np.arange(top, LOW[1] + 0.3, -0.12); q = np.stack([np.full(len(y), x), y, np.full(len(y), z)], 1); d = look(vol, q); k = np.flatnonzero((d[:-1] > 0) & (d[1:] <= 0)); return y[k[0]] if len(k) else None


def trickles(vol):
    """Where honey runs down the walls: from up there down to the lake or the beach, as points lying on the rock, each with its way out."""
    out = []
    for (a, high, wide) in [(q, h, w) for q, w in ((272, 2.6), (281, 1.3), (292, 3.4), (300, 1.4), (308, 2.2), (264.5, 1.2), (148, 1.5), (186, 2.0), (200, 1.2), (28, 1.8), (344, 2.0), (62, 1.0), (4, 1.4), (170, 1.2), (222, 1.0), (330, 1.2), (125, 1.2)) for h in (22, 17)]:
        face = -np.array([np.cos(np.radians(a)), 0, np.sin(np.radians(a))]); line = []; last = None
        for y in np.arange(high, -1.4, -0.45):
            mid = at(a, 12.0, y); reach = np.arange(0, 42, 0.12); q = mid - face * reach[:, None]; d = look(vol, q); hit = np.flatnonzero((d[:-1] > 0) & (d[1:] <= 0)); hit = hit[reach[hit] > 6]
            if len(hit) == 0: break
            far = reach[hit[0]]
            if last is not None and far > last + 1.6: break                        # (nothing behind it any more: it drips off there)
            if last is not None and far < last - 1.6: line.append(q[int((last) / 0.12) - 1] * [1, 0, 1] + [0, y + 0.25, 0]); break      # (it's come down on something)
            last = far; line.append(q[hit[0]])
        if len(line) > 9 and not any(np.linalg.norm(q[0][-1] - line[-1]) < 2.5 for q in out): out.append((np.array(line, np.float32), face.astype(np.float32), wide))
    return out


def lake(vol):
    """The honey: a sheet a metre to the square, a little way into the rock all round. How deep it is everywhere, how near the shore."""
    from scipy.ndimage import distance_transform_edt, binary_dilation, gaussian_filter
    xs, zs = np.arange(LOW[0] + 2, HIGH[0] - 1), np.arange(LOW[2] + 2, 24.0); X, Z = np.meshgrid(xs, zs, indexing='ij'); deep = np.zeros(X.shape)
    for y in np.arange(0.0, -1.6, -0.1): open_ = look(vol, np.stack([X.ravel(), np.full(X.size, y), Z.ravel()], 1)).reshape(X.shape) > 0; deep = np.where(open_ & (deep >= -y - 0.11), -y + 0.05, deep)
    wet = deep > 0.0; far = distance_transform_edt(wet); show = binary_dilation(wet, iterations=2); at_ = -np.ones(X.shape, int); at_[show] = np.arange(show.sum()); a = gaussian_filter(np.clip(deep / 1.0, 0, 1), 0.7); a = np.where(wet, np.maximum(a, 0.12), 0.05)
    v = np.stack([X[show], np.zeros(show.sum()), Z[show]], 1); c = np.stack([np.zeros(len(v)), np.zeros(len(v)), np.clip(1 - far[show] / 2.5, 0, 1), a[show]], 1); q = np.argwhere(show[:-1, :-1] & show[1:, :-1] & show[:-1, 1:] & show[1:, 1:]); i, j = q.T
    f = np.concatenate([np.stack([at_[i, j], at_[i + 1, j], at_[i, j + 1]], 1), np.stack([at_[i + 1, j], at_[i + 1, j + 1], at_[i, j + 1]], 1)]); return xs[0], zs[0], v, c, f, deep


def main():
    t = time.time(); vol = volume(); print('worked out', round(time.time() - t, 1), 's', flush=True); v, f, _, _ = marching_cubes(vol, 0.0, spacing=(STEP,) * 3); v = v + LOW
    f = lone(f, len(v), 1500); c = v[f].mean(1); gc, gs = np.cos(GATE_TURN), np.sin(GATE_TURN); dx, dz = c[:, 0] - GATE[0], c[:, 2] - GATE[2]; gx, gz = dx * gc - dz * gs, dx * gs + dz * gc
    keep = ~((np.abs(gx) < 4.4) & (gz < -7.6) & (gz > -12)) & (c[:, 2] < 67.9) & ~((np.hypot(c[:, 0] - SHAFT[0], c[:, 2] - SHAFT[1]) < 3.2) & (c[:, 1] > 33.2)) & (c[:, 1] < 44.5)
    v, f = tidy(v, f[keep]); print('sculpted', len(f), 'triangles', round(time.time() - t, 1), 's', flush=True); o = open(sys.argv[1], 'wb')
    for many, agg in ((165000, 6.0), (52000, 7.0), (42000, 8.0)):                       # near, for phones, to bump into
        a, b = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=many, agg=agg); n = normals(a, b); outward = look(vol, a + n * 0.4).mean() > look(vol, a - n * 0.4).mean()
        if not outward: n = -n
        else: b = b[:, [0, 2, 1]]
        seen = openness(a, n, vol); sun = daylight(a, n); w = noise(a, 0.35, 2, 9.0); up = n[:, 1]
        w2 = noise(a, 1.1, 2, 19.0); green = 0.80 * smooth(0.45, 0.8, up) * smooth(0.22, 0.60, sun + 0.30 * w + 0.22 * w2 - 0.10) * smooth(0.3, 0.8, a[:, 1]) + 0.35 * smooth(0.3, 0.8, up) * smooth(0.30, 0.6, w + 0.4 * w2) * smooth(0.4, 0.9, a[:, 1])
        wet = np.clip(smooth(1.3, 0.1, a[:, 1]) * 0.9 + 0.45 * smooth(0.25, 0.7, noise(a * [1, 0.12, 1], 0.45, 2, 2.0)), 0, 1); road = smooth(2.3, 1.0, off_way(a[:, 0], a[:, 2])) * smooth(0.72, 0.9, up)
        print(many, len(a), len(b), 'open', seen.min().round(2), seen.mean().round(2), round(time.time() - t, 1), 's', flush=True)
        put(o, a.astype(np.float32), n.astype(np.float32), np.stack([road * 0.0, wet * (1 - 0.7 * road), np.zeros(len(a)), np.clip(green * (1 - road), 0, 1)], 1).astype(np.float32), np.stack([road * 0.42, -(1 - seen)], 1).astype(np.float32), b.astype(np.int32))
    # flat bits to grow or stand something on; tips for honey to hang from; the ways, with their real heights
    c = v[f].mean(1); nn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); area = np.linalg.norm(nn, axis=1) / 2; nn = nn / np.maximum(area * 2, 1e-9)[:, None]; nn = nn * np.where(look(vol, c + nn * 0.4) > look(vol, c - nn * 0.4), 1, -1)[:, None]
    ok = np.flatnonzero((nn[:, 1] > 0.82) & (c[:, 1] > 0.25) & (c[:, 1] < 16)); r = np.random.default_rng(3); i = r.choice(ok, 3800, p=area[ok] / area[ok].sum(), replace=False); room = look(vol, c[i] + [0, 1.8, 0]); i = i[room > 1.0]; put(o, np.concatenate([c[i], daylight(c[i], nn[i])[:, None], off_way(c[i, 0], c[i, 2])[:, None]], 1).astype(np.float32))
    tips = np.array([(q[0] + q[6] * q[3], q[1] - q[3] * (1 - q[5]), q[2] + q[7] * q[3], q[3]) for q in DOWNWARD], np.float32); put(o, tips); runs = trickles(vol); put(o, np.array([len(WAYS), len(runs)], np.int32))
    for k, w in WAYS.items():
        w = w.copy()
        for j in range(len(w)):
            y = floor_under(vol, w[j, 0], w[j, 2], w[j, 1] + 2.5)
            if y is not None: w[j, 1] = y
        put(o, np.frombuffer(k.encode(), np.uint8), w.astype(np.float32)); print(k, w.round(1).tolist())
    lx, lz, lv, lc, lf, deep = lake(vol); put(o, np.array([lx, lz, 1.0, deep.shape[0]], np.float32), deep.T.astype(np.float32), lv.astype(np.float32), lc.astype(np.float32), lf.astype(np.int32)); print('lake', len(lf), 'triangles, deepest', deep.max().round(2))
    for line, face, wide in runs: put(o, line, np.concatenate([face, [wide]]).astype(np.float32)); print('honey', line[0].round(1), '->', line[-1].round(1), len(line))
    print('done', round(time.time() - t, 1), 's')
    if len(sys.argv) > 2: picture(vol, sys.argv[2])


def picture(vol, to):
    """Seen from above with the roof off: how high the first floor under 14 m is; and a slice through the middle."""
    from PIL import Image
    ys = LOW[1] + np.arange(vol.shape[1]) * STEP; top = int((14.5 - LOW[1]) / STEP); sub = vol[:, :top] > 0; solid_ = ~sub; first = top - 1 - np.argmax(solid_[:, ::-1], axis=1); h = ys[np.clip(first, 0, len(ys) - 1)]; h = np.where(solid_[:, -1], 99, h)
    img = np.zeros(h.shape + (3,)); k = np.clip((h + 1.5) / 14, 0, 1); img[..., 0] = 60 + 180 * k; img[..., 1] = 60 + 170 * k; img[..., 2] = 60 + 140 * k; img[h < 0] = (230, 150, 20); img[h > 90] = (25, 22, 30); gx = np.gradient(h, axis=0); img *= np.clip(1 - 0.25 * gx, 0.5, 1.3)[..., None]
    for w in WAYS.values():
        for a, b in zip(w[:-1], w[1:]):
            for s in np.linspace(0, 1, 40): q = ((a + (b - a) * s - LOW) / STEP).round().astype(int); img[np.clip(q[0], 0, len(img) - 1), np.clip(q[2], 0, img.shape[1] - 1)] = (255, 40, 40)
    cut = vol[int((0 - LOW[0]) / STEP)]; side = np.where(cut[..., None] > 0, 200, 40) * np.ones(3); a = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8).transpose(1, 0, 2)); b = Image.fromarray(side.astype(np.uint8)[::-1]); cv = Image.new('RGB', (a.width + b.width + 6, max(a.height, b.height))); cv.paste(a, (0, 0)); cv.paste(b, (a.width + 6, 0)); cv.save(to)


if __name__ == '__main__': main()
