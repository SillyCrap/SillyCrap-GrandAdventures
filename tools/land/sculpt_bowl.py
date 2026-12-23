#!/usr/bin/env python3
"""Sculpts what Bee-lantis stands in: a ring of old jagged peaks with springs of honey in its cliffs, and the first queen, carved out of the back wall.
    python3 tools/land/sculpt_bowl.py DIR [ring] [queen] [look]      then      godot --headless --path . --script res://tools/land/sculpt_bowl.gd -- DIR
DIR has mount.bin in it: the high mountain's heights (sculpt_bowl.gd writes it if you run that with "-- DIR mount" first).
Everything's in the city's own metres (scripts/bee_latis_arrival.gd: you come out of the mountain at 0, 0, 0, and the city's towards -z). Angles go round the
middle from east (0) by the way in (90) and west (180) to the back (270). Change the tables and run it again. Used by scripts/world/bee_bowl.gd."""
import sys, time
import numpy as np
from scipy.ndimage import map_coordinates, zoom
from scipy.interpolate import PchipInterpolator
from skimage.measure import marching_cubes
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import fast_simplification
from sculpt_hive import noise, blocks, smooth, put, tidy, normals, lone, round_

MID = np.array([0.0, -58.0])
YAW, HERE = np.pi / 8, np.array([-250.4291, 17.84, -370.6425])               # where the city is in the world (scripts/bee_latis_path.gd)
FROM, W, D, CELL = np.array([-460.0, -1120.0]), 401, 505, 2.0                # assets/land/high_mountain.res
# how far it is from the middle to the foot of the cliffs, and how high the ring is there. The dolphins come in over the north-east (315 to 345): low there. The sun's at 201: a gap.
WALL = [(0, 56), (20, 58), (45, 63), (72, 59), (90, 53.6), (108, 60), (135, 71), (160, 76), (180, 78), (200, 80), (225, 79), (250, 76), (270, 74), (293, 73), (315, 67), (340, 60)]
CREST = [(0, 48), (7, 38), (14, 33), (26, 52), (33, 47), (45, 68), (55, 44), (63, 47), (74, 60), (82, 45), (92, 41), (100, 62), (107, 57), (118, 36), (127, 44), (136, 63), (144, 41), (151, 29), (160, 52), (168, 70), (175, 47), (184, 41), (192, 18), (201, 6), (209, 21), (217, 55), (223, 49), (232, 68), (246, 80), (258, 73), (268, 47), (276, 52), (284, 33), (293, 44), (299, 59), (308, 41), (320, 49), (330, 36), (340, 29), (350, 41)]
THICK = [(0, 6), (20, 7), (45, 13), (90, 15), (135, 16), (180, 17), (225, 18), (270, 17), (315, 11), (340, 7)]
# the springs: angle, how high the lip is, how wide the honey
SPRINGS = [(201, 4.0, 11.0), (221, 31.0, 4.4), (277, 27.0, 6.0), (291, 15.0, 3.2), (318, 27.0, 5.5), (333, 14.0, 3.6), (352, 27.0, 3.2), (14, 18.0, 5.0), (41, 37.0, 4.2), (62, 22.0, 3.0), (117, 21.0, 4.4), (139, 33.0, 5.2), (160, 12.0, 3.2), (178, 28.0, 5.6)]
QUEEN, QUEEN_TURN = np.array([-27.7, 0.0, -132.0]), np.radians(12.8)          # where she sits, and which way she looks
LOW, HIGH = np.array([-172.0, -112.0, -224.0]), np.array([100.0, 88.0, 66.0])
wall, crest, thick = round_(WALL), round_(CREST), round_(THICK)
high_mountain = None


def under(x, z):
    """How high the high mountain is there."""
    c, s = np.cos(YAW), np.sin(YAW); wx = HERE[0] + c * x + s * z; wz = HERE[2] - s * x + c * z
    return map_coordinates(high_mountain, [np.clip((wz - FROM[1]) / CELL, 0, D - 1), np.clip((wx - FROM[0]) / CELL, 0, W - 1)], order=1) - HERE[1]


def spin(x, z):
    dx, dz = x - MID[0], z - MID[1]; return np.degrees(np.arctan2(dz, dx)) % 360.0, np.hypot(dx, dz)


def foot(a, y, p):
    """Where the cliff's face is, looking from the middle: it leans back as it goes up, in steps, with buttresses."""
    ribs = noise(np.stack([p[:, 0], p[:, 1] * 0.16, p[:, 2]], 1), 0.040, 2, 11.0); ribs2 = noise(np.stack([p[:, 0], p[:, 1] * 0.10, p[:, 2]], 1), 0.115, 2, 31.0)
    q = (y + 34 + 3.0 * noise(p * [1, 0, 1], 0.03, 1, 7.0)) / 13.5; step = np.floor(q) + smooth(0.70, 1.0, q - np.floor(q)); shy = smooth(24, 9, np.abs((a - 90 + 180) % 360 - 180))      # (calmer by the way in)
    return wall(a) + 2.5 * step + 0.05 * (y + 34) + (1 - 0.75 * shy) * (10.5 * ribs + 5.0 * ribs2)


def air(p):
    x, y, z = p.T; a, far = spin(x, z); shake = 1.8 * np.stack([noise(p, 0.05, 2, 3.0), 0.6 * noise(p, 0.05, 2, 23.0), noise(p, 0.05, 2, 43.0)], 1)
    big, crack, own = blocks(p + shake, (11.0, 24.0, 11.0), 5); mid_, crack2, own2 = blocks(p + 50, (4.2, 8.6, 4.2), 6); fine = noise(p, 0.5, 3, 40.0)
    jag = 2.7 * big + 1.0 * mid_ + 0.28 * fine; gaps = 1.5 * np.exp(-(crack / 0.045) ** 2) + 0.5 * np.exp(-(crack2 / 0.06) ** 2)
    beds = np.abs(((y + x * 0.10 - z * 0.06 + 1.6 * noise(p, 0.04, 2, 9.0)) / 6.1) % 1.0 - 0.5); jag = jag + gaps + 0.7 * smooth(0.08, 0.0, beds); calm = smooth(6.0, 11.0, np.hypot(x, np.maximum(np.abs(y - 3) - 3, 0)) + 40 * (z < -8)); jag = jag * (0.3 + 0.7 * calm)
    inner = foot(a, y, p) - far + jag                                                                   # out in the middle: air
    # the top: horns and gaps, down on the far side to the mountain it stands on
    sx, sz = x + 1.8 * own[:, 1] + 0.7 * own2[:, 1], z + 1.8 * own[:, 2] + 0.7 * own2[:, 2]; a2, far2 = spin(sx, sz); top = crest(a2); e = under(x, z) - 2.5
    ridge = wall(a2) + 0.24 * np.maximum(top + 34, 0) + thick(a2) + 3.0 * noise(p * [1, 0, 1], 0.05, 1, 61.0); jagged = 0.022 * (top + 18) * (10.0 * noise(np.stack([sx, sx * 0, sz], 1), 0.075, 2, 71.0) + 9.0 * noise(np.stack([sx, sx * 0, sz], 1), 0.17, 2, 91.0) + 5.5 * own[:, 0] + 2.0 * own2[:, 0])
    t_in = top - 0.55 * np.maximum(ridge - far2, 0); reach = np.clip((top - e) / 1.7, 14, 58) * np.where((a2 > 306) | (a2 < 30), 0.42, 1.0); w = smooth(1.0, 0.0, (far2 - ridge) / reach)
    t = np.where(far2 < ridge, t_in + jagged, e + (top + jagged - e) * w ** 1.25); steep = np.clip((top - e) / reach * 1.4, 0.6, 3.2); over = (y - t + 0.8 * jag * smooth(0.02, 0.2, w)) / np.sqrt(1 + np.where(far2 < ridge, 0.5, steep) ** 2)
    out = np.maximum(inner, over)
    # the way in: the keepers' stair and its two galleries (bee_latis_road.gd)
    fy = np.where(z < 4.0, 0.0, -(z - 4.0) * 0.5); run = 145.0 - z; vault = np.maximum(1 - smooth(6, 17, np.abs(run - 48)), 1 - smooth(6, 17, np.abs(run - 102))); hw = 4.9 + 4.4 * vault; hh = 7.0 + 4.4 * vault
    way = np.minimum(np.minimum(hw - np.abs(x), hh - (y - fy) - 0.10 * x * x * (1 - 0.6 * vault)), np.minimum(y - fy + 1.1 + 2.1 * smooth(3.5, 12.0, z), z + 14.0)); out = np.maximum(out, way)
    # the springs: a cave each, its floor running out over the edge as a lip
    for (sa, lip, wide) in SPRINGS:
        q = np.radians(sa); dx, dz = np.cos(q), np.sin(q); u = -(x - MID[0]) * dz + (z - MID[1]) * dx; v = (x - MID[0]) * dx + (z - MID[1]) * dz; near = (np.abs(u) < wide + 9) & (v > 30) & (np.abs(y - lip) < wide + 14)
        if not near.any(): continue
        r0 = spring_face(sa, lip); hw_ = wide * 0.62 + 1.0; hh_ = 2.6 + wide * 0.62; uu, vv, yy = u[near], v[near] - r0, y[near] - lip; jn = 0.35 * jag[near]
        cave = (1 - ((np.abs(uu) / hw_) ** 2.4 + (np.maximum(yy, 0) / hh_) ** 2.2 + 1e-9) ** (1 / 2.3)) * min(hw_, hh_) + jn; cave = np.minimum(np.minimum(cave, yy + 0.15 * jn), 9.0 - vv); out[near] = np.maximum(out[near], np.where(vv > -14, cave, -9.0))
        tongue = np.maximum(np.maximum(np.abs(uu) - hw_ * 0.80 + 0.10 * np.maximum(-vv, 0) ** 1.5, np.abs(yy + 1.6 + 0.10 * np.maximum(-vv, 0)) - (1.55 - 0.16 * np.maximum(-vv, 0))), -2.6 - vv) - 0.5 * jn; out[near] = np.minimum(out[near], np.where(vv < 4, tongue, 9.0))
    # room for her to sit in
    c, s = np.cos(QUEEN_TURN), np.sin(QUEEN_TURN); dx, dz = x - QUEEN[0], z - QUEEN[2]; lx, lz = c * dx - s * dz, s * dx + c * dz; niche = np.minimum((1 - np.sqrt((lx / 45.0) ** 2 + ((y - 18.0) / 42.0) ** 2)) * 40, lz + 7.0) + 0.4 * jag; niche = np.maximum(niche, np.minimum(np.minimum(29.0 - np.abs(lx), lz + 7.0), 12.0 - y) + 0.4 * jag)
    out = np.maximum(out, np.where((np.abs(lx) < 52) & (lz < 40), niche, -9.0)); return out.astype(np.float32)


_faces = {}
def spring_face(sa, lip):
    """How far out the cliff is, there."""
    if (sa, lip) not in _faces: q = np.radians(sa); r = float(wall(sa)); p = np.array([[MID[0] + np.cos(q) * r, lip, MID[1] + np.sin(q) * r]]); _faces[(sa, lip)] = float(foot(np.array([float(sa)]), np.array([lip]), p)[0])
    return _faces[(sa, lip)]


# ------------------------------------------------------------------ the first queen

def ball(p, at, r): q = (p - at) / r; n = np.linalg.norm(q, axis=1); return (n - 1) * n / np.maximum(np.linalg.norm(q / r, axis=1), 1e-6)
def limb(p, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); e = b - a; t = np.clip(((p - a) @ e) / (e @ e), 0, 1); return np.linalg.norm(p - a - t[:, None] * e, axis=1) - (ra + (rb - ra) * t)
def join(a, b, k): h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def carve(a, b, k): return -join(-a, b, k)
def turned(p, deg): c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg)); return np.stack([c * p[:, 0] + s * p[:, 1], -s * p[:, 0] + c * p[:, 1], p[:, 2]], 1)
def cells(u, v, size):
    """A honeycomb: how near the wall between two cells (0 on it, .5 in the middle of one)."""
    q = np.stack([u, v], 1) / size; s = np.array([1.0, 1.7320508]); a = (q % s) - s / 2; b = ((q - s / 2) % s) - s / 2; g = np.where((a ** 2).sum(1)[:, None] < (b ** 2).sum(1)[:, None], a, b); g = np.abs(g); return 0.5 - np.maximum(g[:, 0], g[:, 0] * 0.5 + g[:, 1] * 0.8660254)


def queen(p, gilt=False):
    """x across, y up, z the way she looks. Less than nothing is stone."""
    m = p * [1, 1, 1]; side = np.sign(m[:, 0]) + (m[:, 0] == 0); m[:, 0] = np.abs(m[:, 0]); y = p[:, 1]; F = np.array
    jar_r = np.interp(y, [-9.0, -8.2, -6, -2, 1.5, 3.6, 4.6, 5.4, 6.6, 7.0], [3.6, 4.4, 5.7, 6.3, 5.6, 4.0, 3.6, 4.4, 4.8, 4.4]); far = np.hypot(p[:, 0], p[:, 2] - 13.5); jar = np.maximum(far - jar_r, np.maximum(y - 6.9, -8.9 - y)); jar = np.maximum(jar, -np.maximum(far - 3.7, 4.0 - y))
    if gilt:
        ang = np.arctan2(p[:, 0], p[:, 2] - 1.0); r = np.hypot(p[:, 0], (p[:, 2] - 1.0)); tip = 47.4 + 3.6 * np.abs(np.cos(ang * 3.5)) ** 3 + 1.4 * (np.abs(ang) < 0.32); crown = np.maximum(np.abs(r - 6.0 - 0.10 * (y - 43)) - 0.55, np.maximum(y - tip, 42.2 - y))
        band = np.maximum(np.abs(r - 6.0) - 0.95, np.abs(y - 43.0) - 0.8); gems = np.min([ball(p, F([np.sin(t) * 6.9, 43.0, 1.0 + np.cos(t) * 6.9]), F([0.9, 1.2, 0.9])) for t in np.linspace(-2.2, 2.2, 7)], axis=0)
        tips = np.min([ball(p, F([np.sin(t) * 7.0, 51.2, 1.0 + np.cos(t) * 7.0]), F([0.85, 0.85, 0.85])) for t in np.arange(7) * 2 * np.pi / 7], axis=0); return np.minimum(np.minimum(join(crown, band, 0.4), gems), tips), jar
    body = ball(p, F([0, 1.0, -0.5]), F([13.0, 17.0, 10.5])); body = body + 0.55 * smooth(0.25, 0.0, np.abs((y * 0.21 + 0.1) % 1.0 - 0.5)) * smooth(18, 12, y)                                       # stripes, cut in
    chest = ball(p, F([0, 20.5, 0]), F([10.2, 9.8, 8.2])); body = join(body, chest, 2.0); fur = np.min([ball(m, F([np.sin(t) * 6.8, 27.5 + 0.9 * np.cos(t * 5), 0.6 + np.cos(t) * 6.0]), F([2.7, 2.5, 2.7])) for t in np.linspace(0, np.pi, 9)], axis=0); body = join(body, fur, 0.7)
    head = ball(p, F([0, 36.2, 1.2]), F([9.2, 8.6, 8.3])); cheek = ball(m, F([4.6, 32.6, 6.2]), F([3.2, 2.7, 2.8])); head = join(head, cheek, 1.6); lid = ball(m, F([4.7, 37.2, 6.6]), F([3.5, 4.0, 2.7])); head = join(head, lid, 0.5)
    e = m - F([4.7, 36.2, 9.4]); slit = np.abs(e[:, 1] + 0.055 * (12.0 - e[:, 0] ** 2) * 0.62 - 0.1) - 0.36; head = carve(head, np.where((np.abs(e[:, 0]) < 3.4) & (m[:, 2] > 5.5), slit, 5.0), 0.25)                               # her eyes are shut
    grin = np.abs(y - 31.2 - 0.12 * p[:, 0] ** 2) - 0.34; head = carve(head, np.where((m[:, 0] < 3.3) & (p[:, 2] > 5), grin, 5.0), 0.2); nose = ball(p, F([0, 34.0, 9.5]), F([1.0, 0.8, 1.0])); head = join(head, nose, 0.5)
    feel = np.minimum(limb(m, (3.0, 43.0, 4.0), (6.4, 50.0, 6.6), 0.95, 0.75), limb(m, (6.4, 50.0, 6.6), (11.0, 53.0, 8.2), 0.75, 0.7)); feel = np.minimum(feel, ball(m, F([11.8, 53.4, 8.6]), F([1.7, 1.7, 1.7]))); head = join(head, feel, 0.5); body = join(body, head, 0.8)
    legs = np.minimum(join(limb(m, (7.0, -11.5, 0), (21.0, -13.5, 9.0), 6.6, 5.2), limb(m, (21.0, -13.5, 9.0), (3.0, -16.0, 15.5), 5.2, 3.4), 1.5), ball(m, F([21.5, -13.0, 9.2]), F([5.6, 5.4, 5.6]))); body = join(body, legs, 1.6)
    arms = np.minimum(limb(m, (9.8, 23.0, 1.0), (16.8, 9.5, 4.5), 3.2, 2.6), limb(m, (16.8, 9.5, 4.5), (6.2, -1.0, 13.5), 2.6, 2.0)); arms = join(arms, ball(m, F([6.0, -1.8, 14.4]), F([2.0, 3.0, 2.6])), 0.8); body = join(body, arms, 0.8)
    pray = np.minimum(limb(m, (8.6, 25.0, 3.5), (9.6, 16.0, 9.5), 2.4, 1.9), limb(m, (9.6, 16.0, 9.5), (1.5, 20.0, 11.8), 1.9, 1.3)); palm = ball(m, F([0.95, 22.6, 12.0]), F([0.95, 3.4, 1.7])); body = join(body, join(pray, palm, 0.6), 0.6)
    # what's behind her: four wings, veined, and a comb of light round her head
    for (at, r, deg) in ((F([22.0, 31.0, -5.6]), F([19.5, 8.6, 2.4]), 33), (F([19.0, 14.5, -5.0]), F([14.5, 6.8, 2.2]), 4)):
        q = turned(m - at, deg); wing = ball(q, F([0, 0, 0]), r); u, v = q[:, 0] / r[0], q[:, 1] / r[1]; vein = 0.5 * smooth(0.055, 0.0, np.abs(cells(q[:, 0] + 0.5 * q[:, 1], q[:, 1], 5.2))) + 0.6 * smooth(0.10, 0.0, np.abs(np.hypot(u, v) - 0.86)); body = np.minimum(body, wing + 0.35 - vein)
    r = np.hypot(p[:, 0], y - 37.5); halo = np.maximum(np.abs(p[:, 2] + 6.4) - 1.7, r - 18.5); comb = cells(p[:, 0], y - 37.5, 4.4); halo = halo + np.where(r < 15.5, 1.1 * smooth(0.05, 0.13, comb), 0) - 0.5 * smooth(0.9, 0.3, np.abs(r - 17.0)); ang = np.arctan2(p[:, 0], y - 37.5)
    rays = np.maximum(np.maximum(r - 21.5 - 3.6 * np.abs(np.cos(ang * 9)) ** 5, 17.0 - r), np.abs(p[:, 2] + 6.8) - 1.2); body = np.minimum(body, np.minimum(halo, rays))
    hexa = np.maximum(np.maximum(np.abs(p[:, 0]) * 0.8660254 + np.abs(p[:, 2] - 2) * 0.5, np.abs(p[:, 2] - 2)), 0); pl = np.maximum(hexa - 26.0 - 1.5 * (y < -22), y + 18.5); pl = pl + 0.9 * smooth(0.03, 0.10, cells(np.arctan2(p[:, 0], p[:, 2] - 2) * 24, y, 4.6)) * (y < -20.0); body = np.minimum(body, pl)
    # she's older than anything else here
    _, crack, _ = blocks(p + 1.2 * np.stack([noise(p, 0.12, 2, 3.0), noise(p, 0.12, 2, 23.0), noise(p, 0.12, 2, 43.0)], 1), (7.5, 8.5, 7.5), 15); worn = noise(p, 0.28, 3, 5.0); body = body + 0.75 * np.where((y > 29) & (p[:, 2] > 3), 0.35, 1.0) * np.exp(-(crack / 0.030) ** 2) * smooth(-0.1, 0.3, noise(p, 0.06, 1, 8.0)) + 0.32 * worn + 0.30 * np.clip(noise(p * [1, 0.10, 1], 0.5, 2, 12.0), 0, 1)
    chips = noise(p, 0.16, 2, 66.0); body = body + 1.1 * smooth(0.50, 0.75, chips) * np.where((y > 29) & (p[:, 2] > 3), 0.2, 1.0); return np.where(jar < 0.9, np.maximum(body, 0.25 - jar), body), jar


# ------------------------------------------------------------------ out of numbers, into stone

def volume(fn, lo, hi, st, near=2.6, C=4):
    n = np.round((hi - lo) / st).astype(int) + 1; axes = [lo[k] + np.arange(n[k]) * st for k in range(3)]; ca = [lo[k] + np.arange(0, n[k] + C, C) * st for k in range(3)]; g = np.stack(np.meshgrid(*ca, indexing='ij'), -1).reshape(-1, 3)
    rough = np.concatenate([fn(q) for q in np.array_split(g, max(1, len(g) // 600000))]).reshape([len(k) for k in ca]).astype(np.float32); full = zoom(rough, [((len(ca[k]) - 1) * C + 1) / len(ca[k]) for k in range(3)], order=1, grid_mode=False)[:n[0], :n[1], :n[2]]; full = np.clip(full, -4, 4)
    flat = full.reshape(-1); band = np.flatnonzero(np.abs(full) < near); print('  looking closely at', len(band), 'of', full.size, flush=True); i, j, k = np.unravel_index(band, full.shape); p = np.stack([axes[0][i], axes[1][j], axes[2][k]], 1)
    flat[band] = np.clip(np.concatenate([fn(q) for q in np.array_split(p, max(1, len(p) // 700000))]), -4, 4); return flat.reshape(full.shape)


def fewer(v, f, many, agg):
    while len(f) > many * 1.05:
        was = len(f); v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=int(max(many, len(f) * 0.45)), agg=agg)
        if len(f) > was * 0.97: break
    return v, f


class Vol:
    def __init__(s, v, lo, st): s.v, s.lo, s.st = v, lo, st
    def at(s, p, fill=4.0): return map_coordinates(s.v, ((p - s.lo) / s.st).T, order=1, mode='constant', cval=fill)      # (more than nothing: air)
    def surface(s): v, f, _, _ = marching_cubes(s.v, 0.0, spacing=(s.st,) * 3); return v + s.lo, f
    def out(s, v, f):
        n = normals(v, f)
        if s.at(v + n * s.st).mean() < s.at(v - n * s.st).mean(): return -n, f
        return n, f[:, [0, 2, 1]]
    def open(s, v, n, reach=(0.8, 1.6, 3.0, 5.0, 8.0, 12.0)):
        seen = np.zeros(len(v)); w = 0; r = np.random.default_rng(1); ways = r.normal(size=(30, 3)); ways /= np.linalg.norm(ways, axis=1, keepdims=True)
        for d in ways:
            face = np.clip(n @ d, 0, 1); clear = np.ones(len(v))
            for t in reach: clear = np.minimum(clear, np.clip(0.5 + s.at(v + n * 0.5 + d * t) / 0.9, 0, 1))
            seen += face * clear; w = w + face
        return np.clip(seen / np.maximum(w, 1e-6), 0, 1)


def ring(to):
    t = time.time(); vol = Vol(volume(air, LOW, HIGH, 0.8), LOW, 0.8); g = vol.v; g[0], g[-1], g[:, 0], g[:, :, 0], g[:, :, -1] = 4, 4, 4, 4, 4; print('ring worked out', round(time.time() - t, 1), 's', flush=True); v, f = vol.surface(); f = lone(f, len(v), 3000); c = v[f].mean(1)
    # what's under the clouds, and what's under the mountain, nobody sees
    a, far = spin(c[:, 0], c[:, 2]); buried = c[:, 1] < under(c[:, 0], c[:, 2]) - 3.5; ridge = wall(a) + thick(a) + 8; keep = ~((c[:, 1] < -46) & (far < ridge)) & ~(buried & (far > ridge)) & (c[:, 1] > LOW[1] + 1.5) & (c[:, 0] > LOW[0] + 1.5) & (c[:, 0] < HIGH[0] - 1.5) & (c[:, 2] > LOW[2] + 1.5) & (c[:, 2] < HIGH[2] - 1.5)
    v, f = tidy(v, f[keep]); f = lone(f, len(v), 800); v, f = tidy(v, f); print('  sculpted', len(f), round(time.time() - t, 1), 's', flush=True); o = open(to, 'wb')
    for many, agg in ((190000, 5.0), (60000, 6.0), (26000, 7.0)):                        # near, for phones, to bump into
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); up = n[:, 1]; a, far = spin(p[:, 0], p[:, 2]); inside = smooth(3.0, -3.0, far - wall(a) - 0.24 * (crest(a) + 34) - thick(a)); seen = vol.open(p, n); w1, w2 = noise(p, 0.09, 2, 9.0), noise(p, 0.35, 2, 19.0)
        snow = smooth(0.45, 0.72, up + 0.12 * w2) * np.clip(1 - inside * smooth(-6, -16, p[:, 1] - crest(a) * 0.9), 0, 1) * smooth(0.25, 0.5, seen); green = inside * smooth(0.40, 0.7, up + 0.2 * w2) * smooth(-0.35, 0.25, w1) * (1 - snow)
        wet = np.zeros(len(p))
        for (sa, lip, wide) in SPRINGS: off = np.abs(((a - sa + 180) % 360) - 180) * np.pi / 180 * far; wet = np.maximum(wet, smooth(wide * 0.75 + 3, wide * 0.4, off + 1.5 * w2) * smooth(lip + 6, lip, p[:, 1]) * inside)
        put(o, p.astype(np.float32), n.astype(np.float32), np.stack([p[:, 0] * 0, wet, np.clip(snow, 0, 1), np.clip(green, 0, 1)], 1).astype(np.float32), np.stack([p[:, 0] * 0, -(1 - seen) * 0.9], 1).astype(np.float32), i.astype(np.int32)); put(o, inside.astype(np.float32)); print('  ', many, len(p), len(i), 'open', seen.mean().round(2), round(time.time() - t, 1), 's', flush=True)
    # where trees can stand, inside and out; and where each spring's lip really is
    nn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); area = np.linalg.norm(nn, axis=1) / 2; nn = nn / np.maximum(area * 2, 1e-9)[:, None]; c = v[f].mean(1); nn *= np.where(vol.at(c + nn) > vol.at(c - nn), 1, -1)[:, None]; r = np.random.default_rng(4); ok = np.flatnonzero((nn[:, 1] > 0.72) & (c[:, 1] > -18)); k = r.choice(ok, min(2600, len(ok)), p=area[ok] / area[ok].sum(), replace=False)
    a, far = spin(c[k, 0], c[k, 2]); put(o, np.concatenate([c[k], (far < wall(a) + thick(a) + 6)[:, None], nn[k][:, [1]]], 1).astype(np.float32)); lips = []
    for (sa, lip, wide) in SPRINGS:
        q = np.radians(sa); d = np.array([np.cos(q), 0, np.sin(q)]); r0 = spring_face(sa, lip); back = np.array([MID[0], lip, MID[1]]) + d * r0; e = 0.0
        while e > -9 and vol.at((back + d * (e - 0.5) + [0, -0.6, 0])[None])[0] < 0: e -= 0.5
        lips.append([*(back + d * e), sa, wide, vol.at((back + d * 3 + [0, 1.0, 0])[None])[0]])
    lips = np.array(lips, np.float32); put(o, lips); print('  springs\n', lips.round(1))
    # and how the honey gets down from it: straight, until the cliff's in its way
    for (x, y, z, sa, wide, _) in lips:
        q = np.radians(sa); d = np.array([np.cos(q), 0, np.sin(q)]); side = np.array([-d[2], 0, d[0]]); cur = np.hypot(x - MID[0], z - MID[1]) - 1.6; line = []; fars = np.arange(44, 118, 0.4)
        for yy in np.arange(y - 1.2, -37, -0.8):
            hit = 200.0
            for u in (-0.42, -0.2, 0, 0.2, 0.42):
                w = vol.at(np.array([MID[0], yy, MID[1]]) + d * fars[:, None] + side * u * wide); k = np.flatnonzero(w < 0)
                if len(k): hit = min(hit, fars[k[0]])
            cur = min(cur - 0.012, hit - 0.85); line.append(np.array([MID[0], yy, MID[1]]) + d * cur)
        line = np.array(line); far_ = np.hypot(line[:, 0] - MID[0], line[:, 2] - MID[1]); soft = np.minimum(far_, np.convolve(np.pad(far_, 2, mode='edge'), np.ones(5) / 5, 'valid')); line[:, 0], line[:, 2] = MID[0] + d[0] * soft, MID[1] + d[2] * soft; put(o, line.astype(np.float32))
    np.save(to + '.npy', vol.v); o.close(); print('ring done', round(time.time() - t, 1), 's')


def her(to):
    t = time.time(); lo, hi = np.array([-42.0, -40.0, -9.5]), np.array([42.0, 60.0, 27.0]); vol = Vol(volume(lambda p: queen(p)[0].astype(np.float32), lo, hi, 0.40, 1.8), lo, 0.40); g = vol.v; g[0], g[-1], g[:, -1], g[:, :, -1] = 4, 4, 4, 4; v, f = vol.surface(); f = lone(f, len(v), 2000); c = v[f].mean(1); v, f = tidy(v, f[(c[:, 2] > -8.8) & (c[:, 1] > -38.5)])
    print('queen sculpted', len(f), round(time.time() - t, 1), 's', flush=True); o = open(to, 'wb')
    for many, agg in ((110000, 5.0), (30000, 6.0), (9000, 7.0)):
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, (0.5, 1.0, 2.0, 3.5, 6.0, 9.0)); up = n[:, 1]; w1 = noise(p, 0.12, 2, 9.0); green = 0.9 * smooth(0.5, 0.85, up) * smooth(-0.1, 0.35, w1) * smooth(44, 30, p[:, 1]); wet = smooth(6.0, 3.0, np.abs(p[:, 0]) + 1.5 * w1) * smooth(-3, -7, p[:, 1]) * (p[:, 2] > 8)
        put(o, p.astype(np.float32), n.astype(np.float32), np.stack([p[:, 0] * 0, wet, p[:, 0] * 0, np.clip(green, 0, 1)], 1).astype(np.float32), np.stack([p[:, 0] * 0, -(1 - seen) * 0.95], 1).astype(np.float32), i.astype(np.int32)); print('  ', many, len(p), len(i), 'open', seen.mean().round(2), flush=True)
    for name, k, l2, h2 in (('crown', 0, np.array([-9.0, 41, -8.5]), np.array([9.0, 53.5, 10.5])), ('jar', 1, np.array([-7.5, -10.0, 5.5]), np.array([7.5, 8.0, 21.5]))):
        fn = (lambda p: queen(p, True)[0].astype(np.float32)) if k == 0 else (lambda p: queen(p, True)[1].astype(np.float32)); vg = Vol(volume(fn, l2, h2, 0.17, 1.0), l2, 0.17); vg.v[:, 0] = 4; a, b = vg.surface(); a, b = fewer(a, b, 16000, 5.0); n, b = vg.out(a, b); put(o, a.astype(np.float32), n.astype(np.float32), b.astype(np.int32)); print('  ', name, len(b))
    o.close(); print('queen done', round(time.time() - t, 1), 's')


def look(d):
    """A plan of it from above, and a round view of the walls."""
    from PIL import Image
    v = np.load(d + '/ring.bin.npy'); solid = v < 0; top = LOW[1] + 0.8 * (v.shape[1] - 1 - np.argmax(solid[:, ::-1], axis=1)); top = np.where(solid.any(1), top, -99); gx, gz = np.gradient(top); s = np.clip(0.62 + 0.12 * (gx * 0.7 + gz * 0.7), 0.1, 1) * np.clip((top + 100) / 190, 0, 1); Image.fromarray((s.T * 255).astype(np.uint8)).save(d + '/plan.png')
    A, Y = np.meshgrid(np.arange(0, 360, 0.36), np.arange(84, -44, -0.4)); r = np.full(A.shape, 200.0)
    for k in np.arange(150, 20, -0.7):
        p = np.stack([MID[0] + np.cos(np.radians(A)) * k, Y, MID[1] + np.sin(np.radians(A)) * k], -1).reshape(-1, 3); r = np.where(map_coordinates(v, ((p - LOW) / 0.8).T, order=1, mode='constant', cval=4).reshape(A.shape) < 0, k, r)
    gy, ga = np.gradient(r); s = np.clip(0.55 + 0.25 * ga - 0.22 * gy, 0.05, 1); s = np.where(r > 199, 0.95, s); Image.fromarray((s * 255).astype(np.uint8)).save(d + '/round.png')


if __name__ == '__main__':
    d = sys.argv[1]; what = sys.argv[2:] or ['ring', 'queen', 'look']; high_mountain = np.fromfile(d + '/mount.bin', np.float32).reshape(D, W)
    if 'ring' in what: ring(d + '/ring.bin')
    if 'queen' in what: her(d + '/queen.bin')
    if 'look' in what: look(d)
