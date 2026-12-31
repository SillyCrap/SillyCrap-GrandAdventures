#!/usr/bin/env python3
"""Sculpts Wonderland (docs/wonderland.md): the ravine under the hollow tree, what hangs in it, and the tree you fall down.
    python3 tools/land/sculpt_wonder.py DIR [ravine slab roots shaft tree jaw ...]      then      godot --headless --path . --script res://tools/land/sculpt_wonder.gd -- DIR [the same]
In metres from the middle of the tree's hollow (scripts/world/wonderland.gd: HERE), y as high as it is in the world. +x is the way the tree looks and you come in; the picture the
owner gave (docs/refs/wonderland-owner-concept.jpg) looks along -x, so what's on its left is at +z here. The tables say what's where, and the game reads the same ones (plan.json)."""
import sys, time, json
import numpy as np
from scipy.interpolate import PchipInterpolator
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt_hive import noise, blocks, smooth, put, tidy, lone, round_
from sculpt_bowl import volume, fewer, Vol
import sculpt_old_tree as OT

D = sys.argv[1] if len(sys.argv) > 1 else '.'
# the ravine: how far its walls are from the middle at each height; where its ends are; how high its roof is, along it
WIDE = [(0, 9.0), (8, 12.5), (16, 17.0), (24, 22.0), (34, 26.0), (46, 27.5), (58, 27.0), (72, 23.0), (84, 15.0)]
WEST, EAST = -50.0, 38.0
ROOF = [(-50, 60.0), (-34, 72.0), (-18, 76.0), (0, 77.0), (16, 76.0), (30, 69.0), (38, 60.0)]
BED = 7.0                       # the brook
OPEN = 8.6                      # how wide the shaft is where it comes out of the roof
# where there's something to stand on: x, z, how far round, how high, how thick
LEDGES = {'red': (-9.0, 25.0, 4.6, 39.0, 7.0), 'chess': (15.0, -22.0, 6.4, 23.0, 8.0), 'jaw': (-6.0, -25.5, 5.0, 33.5, 9.0), 'far': (-37.0, 15.0, 5.0, 44.0, 7.0), 'west': (-30.0, -20.0, 5.5, 19.0, 9.0), 'east': (24.0, 17.0, 5.6, 17.0, 8.0)}
BROOK = [(-41.0, -1.0), (-33.0, 2.0), (-24.0, -3.0), (-13.0, 4.5), (-3.0, 8.4), (8.0, 4.5), (19.0, -4.0), (30.0, -1.0)]
# what hangs in it: x, top, z, how long, how wide, how deep
ISLES = {'slab': (-4.5, 31.0, 0.0, 12.5, 9.0, 8.5), 'arch': (-3.0, 28.0, 17.4, 6.2, 5.6, 9.5)}
STONES = {'one': (4.5, 30.6, 12.4, 1.7, 2.6), 'two': (-12.5, 31.6, 17.6, 1.9, 3.0), 'three': (-15.6, 35.0, 21.0, 1.6, 2.4), 'four': (6.5, 29.6, -12.0, 1.9, 3.0), 'five': (11.4, 26.6, -14.4, 1.6, 2.2), 'six': (-20.0, 29.0, 4.0, 2.0, 3.2), 'seven': (-25.0, 33.6, 8.6, 1.8, 2.8), 'eight': (-30.5, 39.0, 11.6, 1.9, 3.0),
          'nine': (14.0, 35.5, 9.0, 1.2, 2.0), 'ten': (17.0, 41.0, -8.0, 1.5, 2.6), 'eleven': (-22.0, 41.0, -9.0, 1.3, 2.2)}
# the ways through to what's behind the doors (docs/wonderland.md): from, to, half as wide, how high (0: it's a well, and round); and where the ravine's own rock leaves off and the room's begins (which way, how far)
WAYS = {'red': ((-9.0, 39.0, 26.8), (-9.0, 39.0, 36.0), 1.95, 5.7, 2, 31.0), 'chess': ((15.6, 23.0, -24.0), (15.6, 23.0, -36.0), 2.0, 5.4, 2, -30.0), 'glass': ((-17.0, 28.0, 20.0), (-17.0, 28.0, 36.0), 1.7, 4.2, 2, 31.0),
        'mouth': ((-6.0, 38.05, -30.0), (-6.0, 37.0, -38.0), 1.35, 2.7, 2, -33.0), 'cage': ((-4.5, 0.0, 0.0), (-4.5, 14.0, 0.0), 2.9, 0.0, 1, 4.6)}


def through(p, name, jag=0.0):
    """More than nothing: inside that way through."""
    a, b, w, high, axis, _ = WAYS[name]; a, b = np.array(a), np.array(b); d = p - a; e = b - a
    if high == 0.0: return np.minimum(w + 0.45 * jag - np.hypot(d[:, 0], d[:, 2]), 0.9 * np.minimum(d[:, 1], e[1] - d[:, 1]))
    t = np.clip(d[:, 2] / e[2], 0, 1); x = np.abs(d[:, 0] - e[0] * t); y = d[:, 1] - e[1] * t; top = high - w + np.sqrt(np.maximum(w * w - np.minimum(x, w) ** 2, 0)) * 0.96
    return np.minimum(np.minimum(w - x, np.minimum(y, top - y)), np.minimum(d[:, 2] * np.sign(e[2]), (b[2] - p[:, 2]) * np.sign(e[2]))) + 0.25 * jag


def bend(line, times=3):
    pts = np.array(line, float)
    for _ in range(times): q = 0.75 * pts[:-1] + 0.25 * pts[1:]; r = 0.25 * pts[:-1] + 0.75 * pts[1:]; pts = np.concatenate([pts[:1], np.stack([q, r], 1).reshape(-1, pts.shape[1]), pts[-1:]])
    return pts


def along(x, z, line):
    """How far off the line, and how far down it (0..1)."""
    best = np.full(len(x), 99.0); how = np.zeros(len(x)); pts = np.array(line); long = np.hypot(*np.diff(pts, axis=0).T); start = np.concatenate([[0], np.cumsum(long)])
    for k, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
        e = b - a; t = np.clip(((x - a[0]) * e[0] + (z - a[1]) * e[1]) / (e @ e), 0, 1); d = np.hypot(x - a[0] - e[0] * t, z - a[1] - e[1] * t); near = d < best; best = np.where(near, d, best); how = np.where(near, (start[k] + long[k] * t) / start[-1], how)
    return best, how


def stone(p, big=1.0):
    """Granite in upright blocks: how far each sticks out, with the cracks between them, and the odd bed right through. (And three numbers of the block's own.)"""
    shake = 0.6 * big * np.stack([noise(p, 0.13, 2, 3.0), 0.5 * noise(p, 0.13, 2, 23.0), noise(p, 0.13, 2, 43.0)], 1); a, c, own = blocks(p + shake, (4.0 * big, 10.5 * big, 4.0 * big), 5); b, d, _ = blocks(p + 50, (1.7 * big, 3.6 * big, 1.7 * big), 6)
    beds = np.abs(((p[:, 1] + 0.13 * p[:, 0] - 0.08 * p[:, 2] + 0.7 * noise(p, 0.08, 2, 9.0)) / (4.3 * big)) % 1.0 - 0.5)
    return 1.05 * big * a + 0.40 * big * b + 0.09 * noise(p, 1.1, 2, 40.0) + 0.60 * big * np.exp(-(c / 0.05) ** 2) + 0.20 * big * np.exp(-(d / 0.07) ** 2) + 0.26 * big * smooth(0.07, 0.0, beds), own


line = bend(BROOK)
wide = lambda y: np.interp(y, [q[0] for q in WIDE], [q[1] for q in WIDE])
roof = lambda x: np.interp(x, [q[0] for q in ROOF], [q[1] for q in ROOF])


def floor(x, z):
    """How high the ravine's floor is: banks up from the brook, a shelf, and what's come off the walls at their feet."""
    flat = np.stack([x, x * 0, z], 1); d, how = along(x, z, line); w1 = noise(flat, 0.055, 2, 5.0); w2 = noise(flat, 0.17, 2, 15.0); edge = wide(np.full(len(x), 10.0)) - np.abs(z)
    y = BED + 1.1 + 2.4 * smooth(1.5, 9.0, d + 2.5 * w1) + 1.3 * w1 + 0.45 * w2 + 3.2 * smooth(6.0, -2.0, edge + 3.0 * w1) + 2.5 * smooth(-30, -44, x) + 2.0 * smooth(24, 36, x)
    bed = BED - 0.45 - 0.8 * how; return np.where(d < 4.5, bed + (y - bed) * smooth(1.25, 4.0, d + 0.5 * w2), y)


def ravine(p):
    """More than nothing: air."""
    x, y, z = p.T; jag, own = stone(p, 1.55); ribs = noise(np.stack([x, y * 0.14, z], 1), 0.050, 2, 11.0); ribs2 = noise(np.stack([x, y * 0.10, z], 1), 0.135, 2, 31.0)
    q = (y + 3.0 * noise(p * [1, 0, 1], 0.04, 1, 7.0)) / 11.5; step = np.floor(q) + smooth(0.72, 1.0, q - np.floor(q)) - q; rough = 4.6 * ribs + 2.4 * ribs2 + 1.7 * step
    side = wide(y) + rough - np.abs(z)
    # the two ends: round, and each with a cleft in it
    ends = np.minimum(x - WEST, EAST - x) + 0.6 * rough - 0.018 * z * z
    top = roof(x) + 2.6 * noise(p, 0.06, 2, 51.0) + 1.5 * noise(p, 0.17, 2, 61.0) - 0.012 * z * z - y
    hang = np.clip(1 - np.abs(noise(p * [1, 0, 1], 0.085, 2, 71.0)) * 2.1, 0, 1) ** 1.6 * 5.0 * smooth(9.0, 15.0, np.hypot(x, z)); top = (top - hang) * 0.8
    r = np.hypot(x, z); out = np.minimum(np.minimum(side, ends), top)
    k = 3.0; m = np.minimum(np.minimum(side, ends), top); out = -k * np.log(np.exp(-np.clip(side - m, 0, 30) / k) + np.exp(-np.clip(ends - m, 0, 30) / k) + np.exp(-np.clip(top - m, 0, 30) / k)) + m      # (they run into each other)
    out = out + 0.85 * jag
    for cx, cz, far, high, deep in LEDGES.values():
        lie = np.stack([x, x * 0, z], 1); wob = 0.7 * noise(lie, 0.19, 2, 31.0) + 0.4 * noise(lie, 0.5, 2, 37.0); d = np.hypot(x - cx, z - cz) - far - wob; down = high - y
        body = np.maximum(np.maximum(y - high, d + 0.62 * np.maximum(down - 1.0, 0) - 0.9 * smooth(0.0, 1.0, down) + 0.7 * jag * smooth(0.4, 1.4, down)), down - deep)
        out = np.maximum(out, np.minimum(np.minimum(-0.6 - d, y - high), 6.5 - (y - high)))                                # (room to stand)
        out = np.minimum(out, body)
    out = np.maximum(out, np.where(y > 50, OPEN + 0.7 * noise(p, 0.12, 2, 81.0) - r, -9))                                  # where the shaft comes in
    f = floor(x, z); out = np.minimum(out, (y - f + 0.05 * jag) * 0.9)
    for name in WAYS: out = np.maximum(out, through(p, name, jag * (0.0 if name in ('red', 'chess') else 1.0)))
    return out.astype(np.float32)


def ours(mid):
    """Which triangles are the ravine's: not what's further in than where a room takes over."""
    keep_ = np.ones(len(mid), bool)
    for name, (a, b, w, high, axis, cut) in WAYS.items():
        near = np.hypot(mid[:, 0] - a[0], mid[:, 2] - a[2]) < w + 3.5 if axis == 1 else (np.abs(mid[:, 0] - a[0]) < w + 2.5) & (np.abs(mid[:, 1] - a[1] - high / 2) < high / 2 + 2.5)
        keep_ &= ~(near & ((mid[:, axis] - cut) * (-1 if axis == 1 else np.sign(cut)) > 0))
    return keep_


def lie(p, n, seen, kind):
    """What's grown on it: moss where it's level and on what's near the wet, wet along the brook and under the drips. (No snow gets down here.)"""
    up = n[:, 1]; w = noise(p, 0.10, 2, 19.0); w2 = noise(p, 0.42, 2, 29.0); d = along(p[:, 0], p[:, 2], line)[0] if kind == 'ravine' else np.full(len(p), 9.0); low = p[:, 1] < BED + 4
    wet = smooth(3.4, 1.2, d) * low + 0.45 * smooth(0.25, 0.6, noise(p * [1, 0.07, 1], 0.13, 2, 91.0)) * smooth(0.5, 0.0, up)
    green = smooth(0.28, 0.72, up + 0.30 * w2 + 0.10 * w) * smooth(-0.55, 0.05, w + 0.4 * w2) + 0.55 * smooth(0.05, 0.5, w + 0.5 * w2) * smooth(-0.55, 0.1, up) * smooth(46, 14, p[:, 1])
    return p[:, 0] * 0, np.clip(green, 0, 1) * (1 - 0.8 * smooth(3.0, 1.2, d) * low), np.clip(wet, 0, 1)


def keep(o, vol, tiers, kind, reach=(0.5, 1.0, 2.0, 3.6, 6.0, 9.0), shut=True, least=600, mine=None):
    """The skin of it, plainer and plainer: near, for phones, to bump into. [mine]: which of its triangles anybody'll ever see."""
    g = vol.v; out = 4 if shut else -4
    g[0], g[-1], g[:, 0], g[:, -1], g[:, :, 0], g[:, :, -1] = (out,) * 6; v, f = vol.surface(); f = lone(f, len(v), least); v, f = tidy(v, f)
    if mine is not None: f = f[mine(v[f].mean(1))]; v, f = tidy(v, f)
    print('  ', kind, len(f), 'as sculpted', flush=True)
    for many, agg in tiers:
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, reach); snow, green, wet = lie(p, n, seen, kind)
        put(o, p.astype(np.float32), n.astype(np.float32), np.stack([p[:, 0] * 0, wet, snow, green], 1).astype(np.float32), np.stack([p[:, 0] * 0, -(1 - seen) * 0.9], 1).astype(np.float32), i.astype(np.int32)); print('     ', many, len(p), len(i), 'open', seen.mean().round(2), 'green', green.mean().round(2), flush=True)


def heights(vol, lo, hi, start, way=-1.0, step=0.5):
    """How high the ground is, every half a metre, looked for from [start] on down (or up: the roof). -1000: there's nothing there."""
    xs, zs = np.arange(lo[0] + step, hi[0], step), np.arange(lo[2] + step, hi[2], step); X, Z = np.meshgrid(xs, zs); ys = np.arange(start, lo[1] if way < 0 else hi[1], way * vol.st); out = np.full(X.shape, -1000.0, np.float32); before = np.full(X.shape, -1.0); free = np.zeros(X.shape, bool)
    for y in ys:
        d = vol.at(np.stack([X.ravel(), np.full(X.size, y), Z.ravel()], 1)).reshape(X.shape); hit = free & (out < -999) & (d <= 0); out[hit] = (y - way * vol.st * (-d / np.maximum(before - d, 1e-6)))[hit]; free |= d > 0; before = d
    return xs, zs, out


def ground(name, vol, lo, hi, start, way=-1.0):
    xs, zs, h = heights(vol, lo, hi, start, way); j, i = np.nonzero(h > -999); p = np.stack([xs[i], h[j, i], zs[j]], 1).astype(np.float32); e = 0.45; n = np.stack([vol.at(p + np.eye(3)[k] * e) - vol.at(p - np.eye(3)[k] * e) for k in range(3)], 1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    out = np.zeros((3,) + h.shape, np.float32)
    for k, a in enumerate(lie(p, n, np.ones(len(p)), name)): out[k][j, i] = a
    np.concatenate([h[None], out]).astype(np.float32).tofile(D + '/%s_h.bin' % name); json.dump({'from': [float(xs[0]), float(zs[0])], 'size': [len(xs), len(zs)], 'step': 0.5}, open(D + '/%s_h.json' % name, 'w'))



class Limbs:
    """What's made of limbs and isn't a tree: each a line, how thick it is along it, what it is (0 stem, 1 root, 2 bough)."""
    def __init__(s, seed, tall): s.r = np.random.default_rng(seed); s.limbs = []; s.tips = []; s.hang = []; s.tall = tall; s.hollow = None; s.gate = None; s.mid = np.zeros(3)

    def grow(s, points, wide, kind=2, wild=0.0, many=14):
        """A limb through [points], as thick as [wide] says along it, wandering [wild] metres off the straight way."""
        p = np.array(points, float); w = np.array(wide, float); d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); d /= d[-1]; t = np.linspace(0, 1, many); q = np.stack([PchipInterpolator(d, p[:, k])(t) for k in range(3)], 1)
        a = s.r.uniform(0, 6.28, 6); off = np.stack([np.sin(t * 9 + a[0]) + 0.6 * np.sin(t * 19 + a[1]), 0.7 * np.sin(t * 8 + a[2]) + 0.5 * np.sin(t * 17 + a[3]), np.sin(t * 10 + a[4]) + 0.6 * np.sin(t * 21 + a[5])], 1); q = q + off * min(wild, 0.045 * float(np.linalg.norm(np.diff(p, axis=0), axis=1).sum())) * np.sin(np.pi * np.clip(t, 0, 1))[:, None] ** 0.7
        s.limbs.append([q, np.interp(t, np.linspace(0, 1, len(w)), w), kind]); return q, s.limbs[-1][1]


def crown():
    """The foot of the tree, seen from where no foot of a tree ought to be seen from: its stems come down out of the roof round the shaft, part in the front, and run out to both walls."""
    T = Limbs(5, 90.0); r = T.r; n = 15
    for k in range(n):
        a = 2 * np.pi * (k + 0.5) / n + r.uniform(-0.05, 0.05); front = abs(np.angle(np.exp(1j * a))); part = smooth(0.75, 0.15, front); s_ = np.sign(np.angle(np.exp(1j * a))); a1 = a + s_ * 0.34 * part; w = r.uniform(1.05, 1.45)
        z_ = np.sign(np.sin(a1)) if abs(np.sin(a1)) > 0.22 else r.choice([-1, 1]); ye = r.uniform(47, 61); far = 25.0 * np.cos(a1) + r.uniform(-4, 4); end = np.array([far, ye, z_ * (float(wide(ye)) + 3.0)]); at = lambda ang, R, y: np.array([np.cos(ang) * R, y, np.sin(ang) * R])
        knee = at(a1, 12.4, r.uniform(55.0, 58.0)); mid = knee * 0.45 + end * 0.55; mid[1] = min(knee[1], end[1]) + r.uniform(-1.0, 3.0)
        line, th = T.grow([at(a - 0.55, 7.0, 91.0), at(a - 0.25, 7.2, 80.0), at(a, 7.6, 71.0), at(a1, 8.6, 62.5), knee, mid, end], [w * 0.95, w, w * 1.05, w * 1.15, w * 1.0, w * 0.72, w * 0.5], 0, 0.55, 26)
        for j in range(3):                                          # what comes off it: on to the same wall, and some that never found one and hang down, curled
            i = int(r.integers(14, 22)); q = line[i]; to = np.array([q[0] + r.uniform(-9, 9), r.uniform(44, 62), z_ * (float(wide(52.0)) + 2.5)]) if j < 2 else q + np.array([r.uniform(-4, 4), -r.uniform(4, 9), r.uniform(-3, 3)]); m = (q + to) / 2 + np.array([r.uniform(-2, 2), r.uniform(-2.0, 1.0), r.uniform(-1, 1)])
            sub, sw = T.grow([q, m, to], [th[i] * 0.62, th[i] * 0.42, th[i] * (0.30 if j < 2 else 0.10)], 2, 0.8, 14)
            for e in range(2): i2 = int(r.integers(4, 11)); q2 = sub[i2]; T.grow([q2, q2 + np.array([r.uniform(-2.5, 2.5), r.uniform(-3.5, 1.0), r.uniform(-2, 2)]), q2 + np.array([r.uniform(-5, 5), r.uniform(-6.5, 0.5), r.uniform(-1, 4) * z_])], [sw[i2] * 0.6, sw[i2] * 0.4, 0.05], 2, 0.5, 9)
        a2 = a + np.pi / n; front = abs(np.angle(np.exp(1j * a2)))      # and behind those, thinner ones, so it's a wall
        low = 72.0 if front < 0.5 else 58.0 if front > 0.9 else 64.0; T.grow([at(a2 - 0.55, 8.0, 91.0), at(a2 - 0.2, 8.1, 80.0), at(a2 + 0.05, 8.4, low + 5), at(a2 + 0.1, 9.4, low)], [1.15, 1.2, 1.05, 0.5], 0, 0.4, 14)
    for sz in (-1, 1):                                              # what the table and the chairs hang on (wonderland.gd TABLE and SEATS): roots, two to a leg, and a loose end over every chair
        for sx in (-1, 1):
            foot = np.array([-9.6 + 1.07 * sx, 40.45, 4.32 * sz])
            for e in (-1, 1): T.grow([np.array([-7.6 + 1.4 * sx, 61.0, (6.0 + e) * sz]), np.array([-9.0 + 1.9 * sx + 0.8 * e, 54.0, (6.4 - 0.9 * e) * sz]), np.array([-9.9 + 1.3 * sx - 0.55 * e, 47.0, (4.9 + 0.45 * e) * sz]), foot + [0.13 * e, 3.0, -0.10 * e], foot + [-0.05 * e, 0.0, 0.05 * e]], [0.72, 0.46, 0.30, 0.20, 0.15], 1, 0.7, 22)
        for x, z in ((-9.6, 6.53), (-12.1, 2.1)): T.grow([np.array([x * 0.86, 61.0, (z + 2.2) * sz]), np.array([x + 0.8, 55.0, (z + 1.0) * sz]), np.array([x - 0.4, 51.4, (z + 0.2) * sz]), np.array([x, 48.6, z * sz])], [0.60, 0.42, 0.28, 0.12], 1, 0.6, 14)
    return T


def keep_crown():
    T = crown(); S = OT.laid(T); hid = lambda v: (np.abs(v[:, 2]) > np.interp(v[:, 1], [q[0] for q in WIDE], [q[1] for q in WIDE]) + 7.0) | (v[:, 1] > 90.4)
    def fn(p):
        d = OT.wood(p, T, S); r = np.hypot(p[:, 0], p[:, 2]); return np.maximum(d, np.where(p[:, 1] > 57, 5.6 - 0.8 * smooth(62, 80, p[:, 1]) - r, -9)).astype(np.float32)      # (nothing sticks out into the shaft)
    def mossy(P, N, moss): r = np.hypot(P[:, 0], P[:, 2]); inside = smooth(8.3, 6.6, r) * smooth(55, 60, P[:, 1]); return moss * (1 - inside) * smooth(82, 60, P[:, 1]) + 0.4 * smooth(0.35, 0.8, N[:, 1]) * (1 - inside), 0 * inside
    OT.keep('crown', T, S, ((110000, 5.0), (30000, 6.0), (14000, 7.0)), 0.17, fn, ((-34.0, 36.0, -36.0), (34.0, 91.0, 36.0)), hid, mossy, 1.1)



def under(p, q, top, deep, seed):
    """How far below the underside a point is: a mountain the wrong way up, hanging in horns and ribs."""
    flat = np.stack([p[:, 0], p[:, 0] * 0, p[:, 2]], 1); w = 1 - np.abs(noise(flat, 2.3 / deep, 2, seed)) * 1.9; w2 = 1 - np.abs(noise(flat, 6.5 / deep, 2, seed + 7)) * 1.8; big = 0.5 + 0.5 * noise(flat, 1.6 / deep, 1, seed + 19)
    body = np.clip(1 - q, 0, 1) ** 0.66; horn = np.clip(w, 0, 1) ** 1.5; bottom = top - 0.12 * deep - 0.90 * deep * body * (0.20 + 0.62 * horn * (0.55 + 0.75 * big) + 0.26 * np.clip(w2, -0.3, 1)); return (bottom - p[:, 1]) / (1.0 + 1.5 * smooth(0.0, 0.6, body))


def beds(p, thick):
    """Rock that lies in slabs: how far each bed sticks out, with a crack between it and the next."""
    y = (p[:, 1] + 0.05 * p[:, 0] - 0.03 * p[:, 2] + 0.35 * noise(p * [1, 0, 1], 0.10, 2, 9.0)) / thick; k = np.floor(y); f = y - k; own = np.sin(k * 12.9898 + 4.1) * 43758.5453 % 1.0; return own, np.minimum(f, 1 - f) * thick


def slab(p):
    """Where the table hangs over: slabs on slabs, broken off all round, thick enough for a cage to hang from. Level enough on top to land on, and not so level that you'd call it a floor."""
    x, top, z, far_x, far_z, deep = ISLES['slab']; dx, y, dz = p[:, 0] - x, p[:, 1], p[:, 2] - z; flat = np.stack([dx, dx * 0, dz], 1); a = np.arctan2(dz / far_z, dx / far_x); own, crack = beds(p, 1.5); jag, _ = stone(p, 0.95); big, c2, _ = blocks(p * [1, 0.2, 1] + 0.5 * noise(p, 0.3, 1, 5.0)[:, None], (3.4, 9.0, 2.8), 21)
    R = 1.0 + 0.10 * np.sin(2 * a + 0.8) + 0.07 * np.sin(5 * a + 2.0) + 0.05 * noise(flat, 0.3, 2, 3.0); q = np.hypot(dx / far_x, dz / far_z) / R; far = (q - 1) * min(far_x, far_z); down = np.maximum(top - y, 0)
    ground = top + 0.030 * dx + 0.014 * dz + 0.13 * noise(flat, 0.16, 2, 13.0) - 0.22 * np.exp(-(c2 / 0.045) ** 2) + 0.42 * smooth(0.35, 0.9, noise(flat, 0.12, 1, 23.0)) * smooth(0.5, 0.95, q)
    side = far + (1.9 * own - 0.6) * smooth(0.4, 1.6, down) + 0.55 * np.exp(-(crack / 0.10) ** 2) + 0.9 * jag * smooth(0.1, 0.8, down) + 0.7 * big * smooth(0.2, 1.0, down) + 0.55 * np.maximum(down - 2.6, 0)
    return np.maximum(np.maximum((y - ground) * 0.9, side), under(p, np.clip(q, 0, 1), top - 1.0, deep, 4.0) + 0.8 * jag).astype(np.float32)


def voussoirs(u, r, at, many, seed):
    """An arch's own stones round it: how far each is set in or out, and the joints."""
    k = np.floor(u * many); f = u * many - k; own = np.sin(k * 78.233 + seed) * 43758.5453 % 1.0; return own, np.minimum(f, 1 - f) / many


def arch(p):
    """The one with the gate on it that goes nowhere: a stone that hangs in chains, and an arch on top that somebody took a lot of trouble over."""
    x, top, z, far_x, far_z, deep = ISLES['arch']; dx, y, dz = p[:, 0] - x, p[:, 1], p[:, 2] - z; flat = np.stack([dx, dx * 0, dz], 1); a = np.arctan2(dz / far_z, dx / far_x); jag, _ = stone(p + 30, 0.95); R = 1.0 + 0.09 * np.sin(3 * a + 1.8) + 0.06 * np.sin(5 * a) + 0.06 * noise(flat, 0.4, 2, 3.0); q = np.hypot(dx / far_x, dz / far_z) / R; far = (q - 1) * min(far_x, far_z); down = np.maximum(top - y, 0)
    # paved, once: big flags, some gone, some up on edge
    shake = 0.25 * noise(p, 0.5, 1, 5.0)[:, None]; own, c, tone = blocks(p * [1, 0, 1] + shake, (1.5, 9.0, 1.2), 33); paved = smooth(0.95, 0.75, q + 0.12 * noise(flat, 0.35, 2, 63.0)); ground = top - 0.16 * (1 - paved) + paved * (0.05 * own - 0.09 * np.exp(-(c / 0.05) ** 2)) + 0.05 * noise(flat, 0.3, 2, 13.0)
    out = np.maximum(np.maximum((y - ground) * 0.9, far + (0.30 + 0.8 * smooth(0.2, 1.4, down)) * jag * smooth(0.0, 0.5, down) + 0.25 * np.maximum(down - 1.5, 0)), under(p, np.clip(q, 0, 1), top, deep, 14.0) + 0.9 * jag)
    # the arch: it stands across x (you look through it along x), 2.0 clear either side, sprung at 3.0
    h = y - top + 0.3; w_, half, thick, rise = 2.05, 0.62, 0.98, 3.1; worn = 0.035 * noise(p, 1.7, 2, 71.0) + 0.05 * np.maximum(noise(p, 0.7, 2, 81.0) - 0.2, 0); leg = np.maximum(np.maximum(np.abs(np.abs(dz) - w_ - thick / 2) - thick / 2, np.abs(dx) - half), h - rise)
    lift = h / 0.62; k = np.floor(lift); f = lift - k; j1 = np.minimum(f, 1 - f) * 0.62; o1 = np.sin(k * 45.1 + np.sign(dz) * 7.7) * 4375.85 % 1.0; leg = leg + 0.09 * np.exp(-(j1 / 0.035) ** 2) + 0.07 * o1
    foot = np.maximum(np.maximum(np.abs(np.abs(dz) - w_ - thick / 2) - thick / 2 - 0.20, np.abs(dx) - half - 0.20), np.abs(h - 0.25) - 0.42); cap = np.maximum(np.maximum(np.abs(np.abs(dz) - w_ - thick / 2) - thick / 2 - 0.16, np.abs(dx) - half - 0.14), np.abs(h - rise) - 0.16)
    r = np.hypot(dz, h - rise); ang = np.arctan2(h - rise, dz) / np.pi; o2, j2 = voussoirs(np.clip(ang, 0, 0.999), r, 0, 11, 3.0); ring = np.maximum(np.maximum(np.abs(r - w_ - thick / 2) - thick / 2 - 0.05 * o2, np.abs(dx) - half - 0.06 * o2), rise - 0.02 - h) + 0.10 * np.exp(-(j2 * np.pi * r / 0.040) ** 2)
    key = np.maximum(np.maximum(np.abs(dz) - 0.34 - 0.10 * (h - rise - w_), np.abs(dx) - half - 0.20), np.abs(h - rise - w_ - thick / 2) - thick / 2 - 0.26)
    gate = np.minimum(np.minimum(np.minimum(leg, foot), np.minimum(cap, ring)), key) + worn; return np.minimum(out, gate).astype(np.float32)


def crumb(name):
    x0, top, z0, big, deep = STONES[name]; seed = sum(map(ord, name)) * 0.37 % 40
    def fn(p):
        x, y, z = p.T; jag, _ = stone(p + seed * 3, 0.42 + 0.07 * big); dx, dz = x - x0, z - z0; far = np.hypot(dx, dz); a = np.arctan2(dz, dx); R = big * (1 + 0.13 * np.sin(2 * a + seed) + 0.09 * np.sin(3 * a + seed * 2)); w = noise(np.stack([x, x * 0, z], 1), 0.9 / big, 2, seed)
        g = top - 0.05 + 0.08 * big * w - 0.16 * big * (far / R) ** 2.6; return np.maximum(np.maximum(y - g + 0.2 * jag, far - R + (0.35 + 0.65 * smooth(top - 0.3, top - 1.8, y)) * jag), under(p, far / (R + 0.5), top, deep, seed) + 0.8 * jag).astype(np.float32)
    return fn, np.array([x0 - big * 1.6, top - deep * 1.2, z0 - big * 1.6]), np.array([x0 + big * 1.6, top + 0.2 * big + 0.8, z0 + big * 1.6])


def keep_isles():
    for name, fn, st, many in (('slab', slab, 0.16, (46000, 12000, 7000)), ('arch', arch, 0.10, (44000, 12000, 6000))):
        x, top, z, a, b, deep = ISLES[name]; lo = np.array([x - a * 1.35, top - deep * 1.25, z - b * 1.35]); hi = np.array([x + a * 1.35, top + (7.6 if name == 'arch' else 1.6), z + b * 1.35]); vol = Vol(volume(fn, lo, hi, st, 0.9), lo, st); o = open(D + '/%s.bin' % name, 'wb')
        if name == 'slab': ground('slab', vol, lo, hi, top + 1.4)
        keep(o, vol, tuple(zip(many, (5.0, 6.0, 7.0))), name, (0.3, 0.7, 1.4, 2.6)); o.close()
    o = open(D + '/stones.bin', 'wb'); all_ = [[], [], []]
    for name in STONES:
        fn, lo, hi = crumb(name); vol = Vol(volume(fn, lo, hi, 0.10, 0.9), lo, 0.10); f = open(D + '/one.tmp', 'wb'); big = STONES[name][3]; keep(f, vol, ((int(2300 * big), 5.0), (int(620 * big), 6.0), (int(420 * big), 7.0)), name, (0.3, 0.7, 1.4)); f.close(); raw = open(D + '/one.tmp', 'rb').read(); at = 0; got = []
        while at < len(raw): n = int(np.frombuffer(raw, np.int32, 1, at)[0]); got.append(raw[at + 4:at + 4 + n]); at += 4 + n
        for k in range(3): all_[k].append(got[k * 5:k * 5 + 5])
    for k in range(3):
        base = 0; out = [[] for _ in range(5)]; dims = (3, 3, 4, 2)
        for g in all_[k]:
            for j in range(4): out[j].append(np.frombuffer(g[j], np.float32).reshape(-1, dims[j]))
            out[4].append(np.frombuffer(g[4], np.int32).reshape(-1, 3) + base); base += len(out[0][-1])
        put(o, *[np.concatenate(q) for q in out])
    o.close()


# the one with the teeth: it grew out of the wall over the ledge, had a look round, and never shut its mouth again. Its jaws open at +z.
JAW = np.array([-6.0, 39.2, -17.6])


def jaw():
    T = Limbs(9, 60.0); r = T.r; at = lambda x, y, z: JAW + np.array([x, y, z])
    for k in range(5):                                              # its neck: stems out of the rock, wound round each other
        a = 2 * np.pi * k / 5; c, s_ = np.cos, np.sin; T.grow([at(3.6 * c(a) - 1.0, 1.0 + 3.2 * s_(a), -14.0), at(2.0 * c(a + 0.5), 0.4 + 1.7 * s_(a + 0.5), -8.4), at(1.35 * c(a + 1.2), 0.5 + 1.2 * s_(a + 1.2), -4.2), at(1.15 * c(a + 1.7), 0.75 + 1.05 * s_(a + 1.7), -1.4)], [1.25, 0.95, 0.85, 0.80], 0, 0.35, 16)
    for sx in (-1, 1):
        T.grow([at(0.95 * sx, 1.35, -1.8), at(1.45 * sx, 2.25, 0.8), at(1.30 * sx, 2.65, 3.0), at(0.72 * sx, 2.25, 5.0), at(0.30 * sx, 1.55, 6.2)], [0.95, 0.80, 0.66, 0.50, 0.36], 0, 0.12, 16)            # upper
        T.grow([at(1.00 * sx, 0.0, -1.8), at(1.50 * sx, -1.35, 0.4), at(1.32 * sx, -2.40, 2.4), at(0.78 * sx, -2.75, 4.2), at(0.28 * sx, -2.55, 5.3)], [0.90, 0.74, 0.58, 0.44, 0.34], 0, 0.12, 16)       # lower
        T.grow([at(1.35 * sx, 2.1, 0.2), at(1.75 * sx, 0.6, 0.0), at(1.5 * sx, -1.0, 0.2)], [0.42, 0.34, 0.42], 0, 0.1, 9)                                                                                          # the corner of the mouth
        T.grow([at(1.35 * sx, 2.7, 0.6), at(1.62 * sx, 3.35, 1.5), at(1.10 * sx, 3.40, 2.6)], [0.34, 0.40, 0.24], 0, 0.05, 9)                                                                                       # a brow
        for j in range(5): h = r.uniform(2.6, 5.4); z = -0.8 - 2.1 * j + r.uniform(-0.5, 0.5); lean_ = r.uniform(0.5, 2.4) * sx; q, w = T.grow([at(0.7 * sx, 1.7, z), at(0.7 * sx + lean_ * 0.4, 1.9 + h * 0.5, z - 0.5), at(0.7 * sx + lean_, 1.9 + h, z - r.uniform(0.2, 1.8))], [0.36, 0.22, 0.05], 2, 0.3, 11); T.grow([q[6], q[6] + [0.9 * sx, 0.7, 0.8], q[6] + [1.2 * sx + r.uniform(-0.6, 0.6), 1.9, 0.9]], [w[6] * 0.7, w[6] * 0.4, 0.03], 2, 0.2, 7)
        for j in range(6): z = -2.4 - 1.9 * j; T.grow([at(0.8 * sx, -0.7, z), at(1.5 * sx + r.uniform(-0.5, 0.5), -2.6, z + r.uniform(-0.8, 0.8)), at(1.3 * sx + r.uniform(-1.2, 1.2), -4.4 - r.uniform(0, 1.8), z + r.uniform(-1.2, 1.2))], [0.40, 0.22, 0.05], 1, 0.35, 12)
    T.grow([at(0, 2.55, -1.6), at(0, 3.05, 1.2), at(0, 2.85, 3.6), at(0, 2.15, 5.6), at(0, 1.62, 6.5)], [0.85, 0.72, 0.62, 0.46, 0.34], 0, 0.06, 16); T.grow([at(0, -0.7, -1.8), at(0, -2.35, 1.0), at(0, -2.95, 3.4), at(0, -2.75, 5.4)], [0.95, 0.70, 0.52, 0.36], 0, 0.06, 14)
    return T


def teeth():
    """Where, which way, how long: the upper ones down and the lower ones up, the long ones in front."""
    out = []; r = np.random.default_rng(4)
    for sx in (-1, 1):
        for k, (z, x, y, l) in enumerate([(5.75, 0.42, 1.40, 1.05), (4.85, 0.80, 1.85, 1.55), (3.9, 1.05, 2.15, 0.95), (3.0, 1.22, 2.25, 0.80), (2.1, 1.35, 2.10, 0.70), (1.3, 1.40, 1.85, 0.55)]): out.append([JAW + [x * sx, y, z], np.array([0.05 * sx, -1.0, -0.10 + r.uniform(-0.1, 0.1)]), l, 0.17 + 0.05 * l])
        for k, (z, x, y, l) in enumerate([(4.75, 0.42, -2.55, 0.95), (3.95, 0.80, -2.45, 1.40), (3.1, 1.08, -2.15, 0.80), (2.3, 1.25, -1.85, 0.70), (1.5, 1.34, -1.40, 0.55)]): out.append([JAW + [x * sx, y, z], np.array([0.05 * sx, 1.0, 0.05 + r.uniform(-0.1, 0.1)]), l, 0.16 + 0.05 * l])
    return out


def keep_jaw():
    T = jaw(); S = OT.laid(T)
    def fn(p):
        d = OT.wood(p, T, S); q = p - JAW; e = np.sqrt((q[:, 0] / 1.22) ** 2 + ((q[:, 1] + 0.02 - 0.02 * q[:, 2]) / (1.22 + 0.22 * np.clip(q[:, 2], 0, 6))) ** 2); throat = np.maximum((1 - e) * 0.9, -9); d = np.maximum(d, throat)
        for sx in (-1, 1): d = np.maximum(d, 0.27 - np.linalg.norm((q - [1.42 * sx, 2.95, 1.75]) * [0.8, 1.25, 1.0], axis=1))                    # (eyes: two holes)
        return d.astype(np.float32)
    def mossy(P, N, moss): q = P - JAW; inside = smooth(1.05, 0.8, np.sqrt((q[:, 0] / 1.15) ** 2 + (q[:, 1] / (1.28 + 0.22 * np.clip(q[:, 2], 0, 6))) ** 2)) * smooth(-13.0, -10.5, q[:, 2]) * smooth(5.5, 1.5, q[:, 2]); return moss * (1 - inside), 0.85 * inside
    OT.keep('jaw', T, S, ((42000, 5.0), (12000, 6.0), (6000, 7.0)), 0.075, fn, (JAW - [6.5, 8.0, 13.0], JAW + [6.5, 8.6, 7.6]), lambda v: v[:, 2] < JAW[2] - 12.6, mossy, 0.6)


# and the shaft from the ground down to the crown: how wide it is, how it bends (not at all: you fall straight down it)
SHAFT = [(108.5, 2.55), (103, 2.6), (98, 3.4), (92, 5.4), (86, 6.6), (80, 7.2), (76, 7.4)]


def shaft(p):
    """Air: earth and stones first, then the mountain."""
    r = np.hypot(p[:, 0], p[:, 2]); y = p[:, 1]; R = np.interp(y, [q[0] for q in SHAFT[::-1]], [q[1] for q in SHAFT[::-1]]); jag, _ = stone(p, 0.42 + 0.05 * np.clip(103 - y, 0, 16)[:, None] if False else 0.62); earth = smooth(92, 99, y)
    return (R - r + (1 - 0.72 * earth) * jag + 0.35 * noise(p, 0.55, 2, 9.0) * (0.4 + earth)).astype(np.float32)


def keep_shaft():
    lo, hi, st = np.array([-9.6, 78.0, -9.6]), np.array([9.6, 104.2, 9.6]), 0.13; vol = Vol(volume(shaft, lo, hi, st, 0.9), lo, st); o = open(D + '/shaft.bin', 'wb'); g = vol.v; g[0], g[-1], g[:, :, 0], g[:, :, -1] = -4, -4, -4, -4; v, f = vol.surface(); f = lone(f, len(v), 600); v, f = tidy(v, f); print('  ', 'shaft', len(f), 'as sculpted', flush=True)
    for many, agg in ((26000, 5.0), (8000, 6.0), (5000, 7.0)):
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, (0.3, 0.7, 1.4, 2.4)); w = noise(p, 0.35, 2, 19.0); dirt = smooth(93, 100, p[:, 1] + 2.0 * w)
        put(o, p.astype(np.float32), n.astype(np.float32), np.stack([p[:, 0] * 0, 0.3 * smooth(0.1, 0.5, w), p[:, 0] * 0, 0.35 * smooth(0.0, 0.6, noise(p, 0.6, 2, 29.0)) * (1 - dirt)], 1).astype(np.float32), np.stack([0.9 * dirt, -(1 - seen) * 0.9], 1).astype(np.float32), i.astype(np.int32)); print('     ', many, len(p), len(i), flush=True)
    o.close(); T = Limbs(17, 110.0); r = T.r; at = lambda a, R, y: np.array([np.cos(a) * R, y, np.sin(a) * R]); R = lambda y: float(np.interp(y, [q[0] for q in SHAFT[::-1]], [q[1] for q in SHAFT[::-1]]))
    for k in range(11):                                             # the roots that come down it, in and out of the wall
        a = 2 * np.pi * k / 11 + r.uniform(-0.2, 0.2); turn = r.uniform(0.7, 1.7); w = r.uniform(0.26, 0.48); ys = np.linspace(104.5, r.uniform(77, 90), 8); q, th = T.grow([at(a + turn * (104.5 - y) / 26.0, R(y) + r.uniform(-0.12, 0.42), y) for y in ys], [w, w * 1.05, w, w * 0.9, w * 0.8, w * 0.7, w * 0.5, w * 0.25], 0, 0.16, 26)
        for j in range(3): i = int(r.integers(4, 20)); b = np.arctan2(q[i, 2], q[i, 0]) + r.choice([-1, 1]) * r.uniform(0.3, 0.8); y2 = q[i, 1] - r.uniform(1.6, 4.0); T.grow([q[i], at((b + np.arctan2(q[i, 2], q[i, 0])) / 2, R(q[i, 1]) - 0.1, q[i, 1] - 1.0), at(b, R(y2) + 0.3, y2)], [th[i] * 0.6, th[i] * 0.45, 0.06], 2, 0.15, 9)
    S = OT.laid(T); deep = lambda v: np.hypot(v[:, 0], v[:, 2]) > np.interp(v[:, 1], [q[0] for q in SHAFT[::-1]], [q[1] for q in SHAFT[::-1]]) + 0.9
    OT.keep('shaft_roots', T, S, ((30000, 5.0), (9000, 6.0), (100, 7.0)), 0.075, lambda p: OT.wood(p, T, S), ((-9.4, 77.0, -9.4), (9.4, 104.1, 9.4)), deep, lambda P, N, moss: (0.35 * moss, P[:, 0] * 0), 0.6)


if __name__ == '__main__':
    what = sys.argv[2:] or ['ravine', 'crown', 'isles', 'jaw', 'shaft']; t = time.time()
    if 'ravine' in what:
        lo, hi = np.array([WEST - 9.0, 2.0, -40.0]), np.array([EAST + 9.0, 92.0, 40.0]); st = 0.42; vol = Vol(volume(ravine, lo, hi, st, 2.2), lo, st); o = open(D + '/ravine.bin', 'wb'); print('ravine worked out', round(time.time() - t, 1), 's', flush=True)
        ground('ravine', vol, lo, hi, 22.0); ground('roof', vol, lo, hi, 50.0, 1.0)
        keep(o, vol, ((230000, 5.0), (56000, 6.0), (30000, 7.0)), 'ravine', shut=False, least=3000, mine=ours); o.close(); np.save(D + '/ravine_vol.npy', vol.v[::2, ::2, ::2]); print('ravine', round(time.time() - t, 1), 's', flush=True)
    if 'isles' in what: keep_isles(); print('isles', round(time.time() - t, 1), 's', flush=True)
    if 'jaw' in what: keep_jaw(); print('jaw', round(time.time() - t, 1), 's', flush=True)
    if 'shaft' in what: keep_shaft(); print('shaft', round(time.time() - t, 1), 's', flush=True)
    if 'crown' in what: keep_crown(); print('crown', round(time.time() - t, 1), 's', flush=True)
    json.dump({'ledges': LEDGES, 'brook': line.round(3).tolist(), 'isles': ISLES, 'stones': STONES, 'bed': BED, 'open': OPEN, 'shaft': SHAFT, 'jaw': JAW.tolist(), 'ways': WAYS, 'teeth': [[q[0].tolist(), q[1].tolist(), q[2], q[3]] for q in teeth()]}, open(D + '/plan.json', 'w'))
