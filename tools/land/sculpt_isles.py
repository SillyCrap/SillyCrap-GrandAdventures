#!/usr/bin/env python3
"""Sculpts what Bee-lantis is built on: one great island in the sky, terraced like a hill town, and the small ones round it; and the wax that hangs under them.
    python3 tools/land/sculpt_isles.py DIR [names...]      then      godot --headless --path . --script res://tools/land/sculpt_isles.gd -- DIR
In the city's own metres (scripts/bee_latis_arrival.gd: you come out of the mountain at 0, 0, 0, and the city's towards -z). Angles go round from east (0) by the south (90, where you
come from). The tables say what's where; scripts/world/bee_city.gd builds on it, and reads the same numbers out of what this writes. Change them and run it again."""
import sys, time, json
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt_hive import noise, blocks, smooth, put, tidy, normals, lone, round_
from sculpt_bowl import volume, fewer, Vol, cells

# ---- the great island: its middle, its rim (how far out by angle), its three terraces (height; a circle: middle and radius)
MAIN, DEEP = np.array([0.0, -66.0]), 27.0
RIM = [(0, 25.0), (30, 24.6), (60, 25.2), (84, 25.0), (96, 25.0), (120, 25.2), (150, 24.6), (180, 25.0), (215, 24.2), (245, 25.6), (270, 25.0), (300, 25.4), (330, 24.4)]
LOW, MIDDLE, HIGH = -5.77, -2.20, 1.60
SECOND, THIRD = (0.0, -76.0, 22.0), (0.0, -80.0, 14.0)
# the stairs up: x, where they start and stop (z), heights; the same on both sides
STAIR, STAIRS = 3.6, [(7.0, -51.9, -57.9, LOW, MIDDLE), (7.0, -63.6, -70.0, MIDDLE, HIGH)]
# the honey: a basin on every terrace (x, z, half its size both ways, the terrace), what it runs over the edge by (from z to z), and the two channels to the rim
BASINS = [(0.0, -71.4, 2.9, 4.2, HIGH), (0.0, -62.4, 3.3, 3.9, MIDDLE), (0.0, -51.2, 4.6, 3.0, LOW)]
SPILLS = [(-67.8, -65.0, HIGH, 1.15), (-59.0, -53.0, MIDDLE, 1.25)]
CHANNEL, CHANNEL_WIDE, CUT = [(1.6, -49.4), (4.4, -47.4), (6.6, -45.4), (7.6, -43.0), (7.7, -37.5)], 0.85, 0.62
# the small ones: x, how high their floor is, z, how big, how deep, how much of them is level
ISLES = {'west': (-26.0, -3.82, -43.7, 6.7, 12.0, 6.0), 'east': (26.0, -2.22, -43.7, 6.7, 13.0, 6.0), 'far_west': (-43.0, -2.0, -80.0, 7.8, 15.0, 6.2), 'far_east': (43.0, -1.0, -82.0, 7.8, 16.0, 6.2),
         'back': (23.0, 17.0, -112.0, 6.6, 14.0, 4.6), 'side': (40.5, 14.0, -57.0, 4.9, 11.0, 3.4), 'near_west': (-16.5, -5.2, -22.5, 4.3, 9.0, 2.4), 'near_east': (20.0, -1.2, -20.5, 4.7, 10.0, 2.8)}
# wax hanging under the rim: x, z, its top, how long, how thick
WAX = [(-12.4, -45.8, -7.4, 8.5, 2.3), (-8.6, -43.9, -7.6, 5.4, 1.6), (9.6, -44.0, -7.6, 7.0, 1.9), (13.6, -46.6, -7.2, 4.4, 1.5), (20.6, -53.6, -7.2, 8.0, 2.4), (-21.0, -54.6, -7.2, 6.6, 2.0), (-26.0, -41.0, -8.5, 6.4, 1.9), (27.0, -40.8, -7.2, 5.6, 1.7), (-38.6, -76.0, -7.0, 6.0, 1.8), (39.0, -77.6, -6.0, 7.0, 2.0)]
rim = round_(RIM)


def stone(p, big=1.0):
    """Rock's own roughness: how far in or out it goes, and how much of a crack there is."""
    shake = 0.5 * big * np.stack([noise(p, 0.16, 2, 3.0), noise(p, 0.16, 2, 23.0), noise(p, 0.16, 2, 43.0)], 1); a, c, own = blocks(p + shake, (3.4 * big, 6.4 * big, 3.4 * big), 5); b, d, _ = blocks(p + 50, (1.3 * big, 2.2 * big, 1.3 * big), 6)
    beds = np.abs(((p[:, 1] + 0.11 * p[:, 0] - 0.07 * p[:, 2] + 0.5 * noise(p, 0.1, 2, 9.0)) / (2.4 * big)) % 1.0 - 0.5)
    return 0.80 * big * a + 0.30 * big * b + 0.07 * noise(p, 1.3, 2, 40.0) + 0.45 * big * np.exp(-(c / 0.05) ** 2) + 0.16 * big * np.exp(-(d / 0.07) ** 2) + 0.25 * big * smooth(0.09, 0.0, beds), own


def under(p, q, far, top, deep, seed):
    """How far below the underside a point is: it hangs down like a mountain the wrong way up, in horns."""
    horn = np.stack([p[:, 0], p[:, 0] * 0, p[:, 2]], 1); w = 1 - np.abs(noise(horn, 2.6 / deep, 2, seed)) * 1.6; w2 = 1 - np.abs(noise(horn, 6.5 / deep, 2, seed + 7)) * 1.6
    body = np.clip(1 - q, 0, 1) ** 0.80; bottom = top - 0.10 * deep - 0.90 * deep * body * (0.42 + 0.44 * w + 0.20 * w2); return (bottom - p[:, 1]) / (1.0 + 0.9 * smooth(0.0, 0.6, body))


def channel(x, z):
    """How far it is to the middle of the nearer channel."""
    best = np.full(len(x), 99.0); pts = np.array(CHANNEL); ax = np.abs(x)
    for a, b in zip(pts[:-1], pts[1:]): e = b - a; t = np.clip(((ax - a[0]) * e[0] + (z - a[1]) * e[1]) / (e @ e), 0, 1); best = np.minimum(best, np.hypot(ax - a[0] - e[0] * t, z - a[1] - e[1] * t))
    return best


def basin(x, z, b): return (1 - np.sqrt(((x - b[0]) / b[2]) ** 2 + ((z - b[1]) / b[3]) ** 2)) * min(b[2], b[3])


def great(p):
    """More than nothing: air."""
    x, y, z = p.T; jag, own = stone(p, 1.25); dx, dz = x - MAIN[0], z - MAIN[1]; a = np.degrees(np.arctan2(dz, dx)) % 360; far = np.hypot(dx, dz); R = rim(a); low = smooth(LOW - 0.35, LOW - 1.6, y)
    side = far - R - 0.9 * smooth(LOW - 0.3, LOW - 1.2, y) + (0.10 + 0.95 * low) * jag; out = np.maximum(np.maximum(y - LOW, side), under(p, far / (R + 1.0), far, LOW, DEEP, 5.0) + 0.9 * jag)
    for (cx, cz, r), level, foot in ((SECOND, MIDDLE, LOW), (THIRD, HIGH, MIDDLE)):
        ledge = np.maximum(np.maximum(y - level, np.hypot(x - cx, z - cz) - r + 0.30), np.maximum(side, foot - 3.0 - y)); out = np.minimum(out, ledge)
    for (sx, z0, z1, y0, y1) in STAIRS:                                   # the way up is cut into the terrace
        up = y0 + (y1 - y0) * np.clip((z0 - z) / (z0 - z1), 0, 1) - 0.22; run = np.maximum(np.abs(np.abs(x) - sx) - STAIR / 2 - 0.02, np.maximum(z - z0 - 0.4, z1 - z)); out = np.maximum(out, np.minimum(-run, (y - up) * 0.86))
    for b in BASINS: out = np.maximum(out, np.minimum(np.minimum(basin(x, z, b), y - b[4] + CUT), 1.4 - (y - b[4])))
    for (z0, z1, level, half) in SPILLS: out = np.maximum(out, np.minimum(np.minimum(half - np.abs(x), np.minimum(z - z0, z1 - z)), np.minimum(y - level + CUT * 0.75, 1.0 - y + level)))
    return np.maximum(out, np.minimum(np.minimum(CHANNEL_WIDE - channel(x, z), y - LOW + CUT), 1.0 - y + LOW)).astype(np.float32)


def small(name):
    cx, top, cz, big, deep, flat = ISLES[name]; seed = sum(map(ord, name)) * 0.37 % 40
    def fn(p):
        x, y, z = p.T; jag, own = stone(p + seed * 3, 0.55 + 0.055 * big); dx, dz = x - cx, z - cz; far = np.hypot(dx, dz); a = np.arctan2(dz, dx); R = big * (1 + 0.10 * np.sin(2 * a + seed) + 0.07 * np.sin(3 * a + seed * 2) + 0.05 * np.sin(5 * a + seed * 3))
        w = noise(np.stack([x, x * 0, z], 1), 0.35, 2, seed); rough = smooth(flat - 0.2, flat + 0.9, far); g = top - 0.10 + rough * (0.55 * w + 0.12 * noise(p, 1.1, 2, 9.0) - 0.35 * np.maximum(far - flat, 0) ** 1.4 * 0.5)
        return np.maximum(np.maximum(y - g, far - R + (0.25 + 0.75 * smooth(top - 0.2, top - 1.6, y)) * jag), under(p, far / (R + 0.5), far, top, deep, seed) + 0.8 * jag).astype(np.float32)
    return fn, np.array([cx - big * 1.45, top - deep * 1.18, cz - big * 1.45]), np.array([cx + big * 1.45, top + 1.6, cz + big * 1.45])


def wax(p):
    x, y, z = p.T; out = np.full(len(x), 4.0)
    for (cx, cz, top, long, r) in WAX:
        near = (np.abs(x - cx) < r + 1.2) & (np.abs(z - cz) < r + 1.2) & (y < top + 1.4) & (y > top - long - 0.8)
        if not near.any(): continue
        X, Y, Z = x[near] - cx, y[near], z[near] - cz; t = (top - Y) / long; far = np.hypot(X, Z); a = np.arctan2(X, Z); body = r * np.clip(1 - np.clip(t, 0, 1) ** 1.9, 0, 1) ** 0.62 * smooth(-0.22, 0.10, t); many = max(9, int(r * 6.2 / 0.72)); size = 2 * np.pi / many
        hex_ = cells(a / size * 0.72, Y, 0.42); deep = 0.36 * smooth(0.055, 0.13, hex_) * smooth(0.25, 0.9, body); ring_ = 0.10 * np.sin(Y * 2.1 + cx); out[near] = np.minimum(out[near], np.maximum((far - body - ring_ + deep) * 0.80, (Y - top - 1.2)))
    return out.astype(np.float32)


def level(p):
    """1 where it's paved: nothing grows there."""
    out = np.zeros(len(p)); a = np.degrees(np.arctan2(p[:, 2] - MAIN[1], p[:, 0])) % 360; out = np.maximum(out, smooth(-0.4, -0.8, np.hypot(p[:, 0], p[:, 2] - MAIN[1]) - rim(a)) * (p[:, 1] > LOW - 0.9))
    for (cx, top, cz, big, deep, flat) in ISLES.values(): out = np.maximum(out, smooth(flat + 0.1, flat - 0.2, np.hypot(p[:, 0] - cx, p[:, 2] - cz)) * (np.abs(p[:, 1] - top) < 0.5))
    return out


def keep(o, vol, tiers, reach=(0.4, 0.8, 1.6, 2.8, 4.5, 7.0), wetly=None):
    g = vol.v; g[0], g[-1], g[:, 0], g[:, -1], g[:, :, 0], g[:, :, -1] = 4, 4, 4, 4, 4, 4; v, f = vol.surface(); f = lone(f, len(v), 600); v, f = tidy(v, f)
    for many, agg in tiers:
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, reach); w = noise(p, 0.35, 2, 19.0); up = n[:, 1]; green = smooth(0.35, 0.75, up + 0.25 * w) * (1 - level(p)); wet = wetly(p) if wetly else p[:, 0] * 0
        put(o, p.astype(np.float32), n.astype(np.float32), np.stack([p[:, 0] * 0, wet, p[:, 0] * 0, np.clip(green * (1 - wet), 0, 1)], 1).astype(np.float32), np.stack([p[:, 0] * 0, -(1 - seen) * 0.9], 1).astype(np.float32), i.astype(np.int32)); print('  ', many, len(p), len(i), 'open', seen.mean().round(2), flush=True)
    return v, f


if __name__ == '__main__':
    d = sys.argv[1]; what = sys.argv[2:] or ['great', 'wax', 'small']; t = time.time()
    if 'great' in what:
        lo, hi = np.array([-29.0, LOW - DEEP - 3.0, -95.0]), np.array([29.0, HIGH + 1.4, -37.0]); st = 0.36; vol = Vol(volume(great, lo, hi, st, 1.8), lo, st); o = open(d + '/great.bin', 'wb')
        sticky = lambda p: np.clip(np.maximum(smooth(1.5, 0.95, channel(p[:, 0], p[:, 2])) * (p[:, 1] > LOW - 9), smooth(2.6, 1.3, np.hypot(np.abs(p[:, 0]) - 7.7, p[:, 2] + 41.6))), 0, 1)
        keep(o, vol, ((150000, 5.0), (28000, 6.0), (20000, 7.0)), wetly=sticky); o.close(); print('great', round(time.time() - t, 1), 's', flush=True)
    if 'small' in what:
        o = open(d + '/small.bin', 'wb')
        for name in ISLES: fn, lo, hi = small(name); st = 0.22; vol = Vol(volume(fn, lo, hi, st, 1.4), lo, st); print(name); big = ISLES[name][3] > 6; keep(o, vol, ((30000 if big else 18000, 5.0), (4500 if big else 3000, 6.0), (2600, 7.0)))
        o.close(); print('small', round(time.time() - t, 1), 's', flush=True)
    if 'wax' in what:
        o = open(d + '/wax.bin', 'wb'); many = []
        for w in WAX:
            lo, hi = np.array([w[0] - w[4] - 0.6, w[2] - w[3] - 0.6, w[1] - w[4] - 0.6]), np.array([w[0] + w[4] + 0.6, w[2] + 1.5, w[1] + w[4] + 0.6]); vol = Vol(volume(wax, lo, hi, 0.11, 0.7), lo, 0.11); keep(o, vol, ((26000, 4.0), (1800, 5.0)), (0.12, 0.25, 0.5, 1.0, 1.8, 3.0))
        o.close(); print('wax', round(time.time() - t, 1), 's', flush=True)
    a = np.arange(0, 360, 2.0); line = np.stack([MAIN[0] + np.cos(np.radians(a)) * rim(a), MAIN[1] + np.sin(np.radians(a)) * rim(a)], 1)
    json.dump({'rim': line.round(3).tolist(), 'levels': [LOW, MIDDLE, HIGH], 'second': SECOND, 'third': THIRD, 'stair': STAIR, 'stairs': STAIRS, 'basins': BASINS, 'spills': SPILLS, 'channel': CHANNEL, 'channel_wide': CHANNEL_WIDE, 'cut': CUT, 'isles': ISLES, 'wax': WAX}, open(d + '/plan.json', 'w'))
