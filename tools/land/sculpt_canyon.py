#!/usr/bin/env python3
"""Sculpts what's under something or hangs over it in the Ice Canyon: the walls of ice, the boulder that's jammed between them, the falls that froze, the two little caves,
the needle that stands in the chasm and the pillar beside it.
    godot --headless --path . --script res://tools/land/sculpt_canyon.gd -- DIR ground      (first: how high scripts/world/canyon_land.gd has its ground, and where its slot runs)
    python3 tools/land/sculpt_canyon.py DIR [ice jam falls cave_a cave_b needle pillar]
    godot --headless --path . --script res://tools/land/sculpt_canyon.gd -- DIR             (assets/models/ice_canyon/*.res)
In the world's metres. What a volume says is more than nothing in the air, less in the ice or the rock."""
import sys, time, json
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt_hive import noise, blocks, smooth, put, tidy, lone
from sculpt_bowl import volume, fewer, Vol
from sculpt_sky_harbour import bend

D = sys.argv[1] if len(sys.argv) > 1 else '.'
PLAN = json.load(open(D + '/ground.json')); GROUND = np.fromfile(D + '/ground.bin', np.float32).reshape(PLAN['d'], PLAN['w']); FLOOR = 8.4
SLOT = bend(PLAN['slot'], 2); STREAM = bend(PLAN['stream'], 2); GATE = np.array(PLAN['gate'])                       # where the ice block is: x, z and which way it goes through (x, z)
NEEDLE = (-7.0, -124.4); PILLAR = (8.8, -118.4)


def ground(x, z): return map_coordinates(GROUND, [(z - PLAN['from'][1]) / PLAN['step'], (x - PLAN['from'][0]) / PLAN['step']], order=1, mode='nearest')


def along(x, z, line):
    """How far along the line, and how far off it (to its left: less than nothing)."""
    best = np.full(len(x), 1e9); how = np.zeros(len(x)); side = np.zeros(len(x)); long = np.hypot(*np.diff(line, axis=0).T); start = np.concatenate([[0], np.cumsum(long)])
    for k, (a, b) in enumerate(zip(line[:-1], line[1:])):
        e = b - a; t = np.clip(((x - a[0]) * e[0] + (z - a[1]) * e[1]) / (e @ e), 0 if k else -9, 1 if k < len(line) - 2 else 9); dx, dz = x - a[0] - e[0] * t, z - a[1] - e[1] * t; d = np.hypot(dx, dz); near = d < best
        best = np.where(near, d, best); how = np.where(near, start[k] + long[k] * t, how); side = np.where(near, np.where(e[0] * dz - e[1] * dx >= 0, d, -d), side)
    return how, side, start[-1]


def stone(p, big=1.0, seed=0.0):
    """Granite, broken in upright blocks: how far each sticks out, with the cracks between them."""
    q = p + seed * 13.0; shake = 0.6 * big * np.stack([noise(q, 0.13, 2, 3.0), 0.5 * noise(q, 0.13, 2, 23.0), noise(q, 0.13, 2, 43.0)], 1); a, c, own = blocks(q + shake, (2.9 * big, 6.0 * big, 2.9 * big), 5); b, d, _ = blocks(q + 50, (1.25 * big, 2.3 * big, 1.25 * big), 6)
    return 0.62 * big * a + 0.26 * big * b + 0.06 * noise(q, 1.6, 2, 40.0) + 0.40 * big * np.exp(-(c / 0.05) ** 2) + 0.14 * big * np.exp(-(d / 0.07) ** 2), own


def bowls(u, v, size, seed):
    """Scallops, the way the wind licks them into ice: shallow bowls with sharp rims. -1 (the rim) .. 0 (the bottom of one)."""
    r = np.random.default_rng(seed); q = np.stack([u / size[0], v / size[1]], 1); lo = np.floor(q.min(0)) - 1; n = (np.ceil(q.max(0)) + 1 - lo).astype(int); seeds = lo + np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing='ij'), -1).reshape(-1, 2) + r.random((n.prod(), 2)) * 0.9
    d, _ = cKDTree(seeds).query(q, k=1, workers=-1); return -np.clip(d / 0.72, 0, 1) ** 2


GS, _, _ = (lambda a: (a[0][0], 0, 0))(along(np.array([GATE[0]]), np.array([GATE[1]]), SLOT))


def walls(p):
    x, y, z = p.T; s, d, long = along(x, z, SLOT); up = y - FLOOR; side = np.where(d > 0, 1.0, -1.0); flat = np.stack([s, up * 0.55, side * 40.0], 1)
    c = 1.05 * np.sin(s * 0.40 + up * 0.26) * smooth(3.0, 8.0, up)                                                                    # it wanders, over your head
    w = 3.05 + 0.42 * noise(flat, 0.17, 2, 5.0) + 0.55 * smooth(2.4, 0.1, up) - 0.95 * smooth(4.0, 8.5, up) + 3.0 * smooth(9.0, 15.5, up) + 0.55 * noise(flat, 0.33, 2, 15.0) * smooth(2.0, 5.0, up)
    w = w - 0.55 * np.exp(-((s - GS) / 2.4) ** 2) * smooth(4.5, 2.5, up)                                                              # close, where the way's barred
    ends = smooth(9.0, 2.5, s) + smooth(long - 9.0, long - 2.5, s); w = w + 0.9 * ends
    shape = 0.30 * bowls(s + side * 7.0 + 0.3 * noise(p, 0.5, 1, 3.0), up + 0.12 * s, (1.75, 1.05), 11) + 0.12 * bowls(s + side * 3.0, up, (0.62, 0.40), 12) + 0.16 * noise(np.stack([s * 0.22, up * 1.5, side * 9], 1), 0.9, 2, 8.0) + 0.02 * noise(p, 2.4, 1, 2.0)
    out = (w + shape - np.abs(d - c)) * 0.92; top = 12.6 + 2.6 * noise(np.stack([s, s * 0, side * 30.0], 1), 0.13, 2, 21.0) - 4.0 * ends + 0.35 * noise(p, 0.35, 2, 33.0)
    front = np.stack([d * 0.5, up * 0.5, side * 3.0], 1); lean = 0.13 * np.maximum(up, 0) ** 1.15 + 0.9 * noise(front, 0.22, 2, 51.0) + 0.22 * np.maximum(np.abs(d) - 3.6, 0) ** 1.3 + 0.45 * bowls(d + 5.0, up, (1.5, 1.7), 13); out = np.maximum(out, np.maximum(4.4 + lean - s, s - (long - 4.4 - lean)) * 0.9)            # (either end of it stands back, broken off)
    out = np.maximum(out, (up - top) * 0.85); return np.maximum(out, np.abs(d) - 9.4), s, d


def ice(p):
    x, y, z = p.T; out, s, d = walls(p); _, off, _ = along(x, z, STREAM); bed = np.where(np.abs(off) < 2.2, FLOOR - 0.075 - 0.34 * smooth(1.35, 1.9, np.abs(off) + 0.25 * noise(p, 0.5, 2, 71.0)), FLOOR - 0.9); out = np.minimum(out, y - bed)
    fx, fz = PLAN['stream'][0]; far = np.hypot((x - fx - 1.5), (z - fz + 0.4)); a = np.arctan2(z - fz + 0.4, x - fx - 1.5); run = np.abs(np.sin(a * 5.5 + 0.35 * y + 1.5 * noise(p, 0.22, 2, 3.0))) ** 0.7            # what came down here once, and stopped
    fall = far - 2.25 - 0.55 * run + 0.10 * (y - FLOOR) - 1.1 * smooth(1.8, 0.0, y - FLOOR) - 0.18 * noise(p, 0.7, 2, 9.0); fall = fall + 2.6 * smooth(8.5, 13.0, y - FLOOR + 0.8 * noise(p, 0.5, 2, 13.0)) ; return np.minimum(out, fall).astype(np.float32)


def falls(p):
    """Over the edge of the chasm: the stream's last word. It lies on the rock, wherever that is, and hangs free of it lower down."""
    x, y, z = p.T; ex, ez = PLAN['stream'][-1]; down = FLOOR - y; u = x - ex; e = 0.5; g = ground(x, z); gx, gz = (ground(x + e, z) - ground(x - e, z)) / (2 * e), (ground(x, z + e) - ground(x, z - e)) / (2 * e); gap = (y - g) / np.sqrt(1 + gx * gx + gz * gz)
    r = np.random.default_rng(8); thick = np.full(len(x), -9.0); starts = smooth(0.5, 2.8, down)      # (it goes over the edge as one smooth sheet; only then does it break up into ribs)
    for k in range(30):
        at = r.normal() * 1.75; long = r.uniform(5.0, 17.0) * np.exp(-(at / 3.4) ** 2); wide = r.uniform(0.28, 0.62); fore = r.uniform(0.35, 1.15) * np.exp(-(at / 3.0) ** 2); t = np.clip(down / long, 0, 1.4); wob = 0.18 * np.sin(down * 0.7 + k * 2.1) + 0.07 * np.sin(down * 2.3 + k)
        w = wide * np.clip(1.0 - 0.75 * t ** 1.5, 0.02, 1) * (1.0 + 0.12 * np.sin(down * 3.4 + k * 1.7)); q = np.clip(1 - ((u - at - wob) / w) ** 2, 0, 1); strand = np.where((q > 0) & (t < 1), fore * np.sqrt(q) * np.clip(1.15 - t, 0, 1) ** 0.5 * starts, -9.0); thick = np.maximum(thick, strand)
    sheet = (0.34 - 0.75 * np.clip((np.abs(u) - 1.0) / 2.6, 0, 1) - 0.030 * np.maximum(down - 5.0, 0)) + 0.16 * noise(p, 0.8, 2, 3.0); sheet = sheet + 0.16 * (1 - starts); m = np.clip(0.5 + 0.5 * (thick - sheet) / 0.22, 0, 1); thick = np.where(thick < -5, sheet, sheet + (thick - sheet) * m + 0.22 * m * (1 - m)); return np.maximum(gap - thick, FLOOR - 0.10 - down - y + 2 * (y - FLOOR + 0.10)).astype(np.float32)


def jam(p):
    """A rock as big as a house that fell in from the top and never got any further: there's just the height of the ice under it."""
    x, y, z = p.T; g = np.array(GATE); way = g[2:]; u = (x - g[0]) * way[1] - (z - g[1]) * way[0]; v = (x - g[0]) * way[0] + (z - g[1]) * way[1]; up = y - FLOOR; jag, _ = stone(p, 0.95, 1.0)
    a = 0.13; uu, yy = u * np.cos(a) + (up - 6.6) * np.sin(a), -u * np.sin(a) + (up - 6.6) * np.cos(a); body = np.maximum(np.maximum(np.abs(uu) - 6.6, np.abs(v + 0.3 + 0.18 * yy) - 2.35 + 0.05 * np.abs(uu)), np.abs(yy) - 3.35 + 0.10 * np.abs(uu)); body = body + 0.12 * np.hypot(v, yy)
    b = np.maximum(np.maximum(np.abs(u - 2.2 + 0.4 * (up - 11)) - 2.1, np.abs(v - 0.6) - 1.9), np.abs(up - 11.0) - 1.9) + 0.10 * np.hypot(u - 2.2, up - 11.0); out = np.minimum(body, b) + jag * smooth(-0.2, 0.7, up - 2.9 + 0.4 * jag); under_ = 2.80 - up + 0.05 * noise(p, 0.8, 2, 3.0); return np.maximum(out, under_).astype(np.float32)


FALLEN = ((-2.50, 0.95, 0.80, 0.78, 1.10, 0.80, 0.18, 0.05), (2.55, 1.00, 0.85, 0.82, 1.15, 0.82, -0.22, -0.06), (-1.25, 1.05, 2.02, 0.74, 0.48, 0.62, 0.30, 0.16), (0.30, 1.20, 2.10, 0.86, 0.56, 0.66, -0.35, -0.10), (1.62, 1.05, 2.06, 0.58, 0.52, 0.60, 0.75, 0.20),
    (-2.45, 0.75, 2.45, 0.66, 0.58, 0.72, 0.50, -0.25), (2.55, 0.70, 2.55, 0.74, 0.62, 0.70, -0.55, 0.22), (-0.62, 0.70, 3.00, 0.78, 0.55, 0.60, 0.95, 0.12), (1.00, 0.62, 3.12, 0.80, 0.60, 0.62, 0.20, -0.18), (0.10, 0.30, 3.95, 0.66, 0.50, 0.55, 0.65, 0.25), (-1.85, 0.35, 3.45, 0.62, 0.50, 0.58, -0.30, 0.30),
    (-2.95, 2.25, 0.18, 0.56, 0.40, 0.48, 0.60, 0.30), (2.60, 2.35, 0.14, 0.44, 0.34, 0.50, -0.40, -0.35), (3.45, 1.75, 0.22, 0.50, 0.44, 0.42, 1.10, 0.20))


def fallen(u, v, up, p):
    """What came down over the low cave's mouth and stopped on a log: blocks with their corners knocked off (across, out of the door, up; half as big as; turned; tipped)."""
    out = np.full(len(u), 9.0); chip = 0.05 * noise(p, 1.5, 2, 61.0) + 0.03 * noise(p, 3.5, 1, 71.0)
    for k, (cu, cv, cy, hu, hy, hv, turn, tip) in enumerate(FALLEN):
        a, b, c = u - cu, v - cv, up - cy; a, b = a * np.cos(turn) + b * np.sin(turn), -a * np.sin(turn) + b * np.cos(turn); a, c = a * np.cos(tip) + c * np.sin(tip), -a * np.sin(tip) + c * np.cos(tip); h = np.array([hu, hy, hv]); q = np.abs(np.stack([a, c, b], 1)); d = q - h
        it = np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(1), 0); lean = 1 + 0.16 * np.sin(k * 2.1 + np.array([0.0, 2.0, 4.0])); it = np.maximum(it, ((q / h) @ lean - 2.25) * h.min() * 0.62); out = np.minimum(out, it + chip)
    return out


def cave(name):
    (mx, mz, r), (ix, iz) = PLAN['rooms'][name]; low = name == 'cave_b'; way = np.array([ix - mx, iz - mz]); way = way / np.hypot(*way); door = np.hypot(ix - mx, iz - mz) - 0.6
    def fn(p):
        x, y, z = p.T; up = y - FLOOR; dx, dz = x - mx, z - mz; v = dx * way[0] + dz * way[1]; u = dx * way[1] - dz * way[0]; jag, _ = stone(p, 0.8, 2.0 + low); far = np.hypot(dx, dz)
        body = np.sqrt((dx / 5.6) ** 2 + (dz / 5.6) ** 2 + (np.maximum(up - 1.0, 0) / 5.4) ** 2) * 5.4 - 5.4 + 0.9 * jag; body = np.maximum(body, v - door - 0.7 + 0.30 * (up - 2) + 0.5 * jag)              # a hump of rock, with a flat face to the hollow
        room = 1.0 - np.sqrt((far / (r + 0.35)) ** 2 + (np.maximum(up - 0.6, 0) / 3.0) ** 2); wide = 1.62; tall = 3.0
        hall = np.minimum(wide + 0.10 * noise(p, 0.6, 2, 3.0) - np.abs(u) - 0.55 * np.maximum(up - 1.7, 0) ** 1.6 * 0.5, tall - up) if not low else np.minimum(1.70 - np.abs(u), 1.42 + 0.10 * noise(p, 0.6, 2, 3.0) - up)
        if low: body = np.minimum(body, fallen(u, v - door, up, p))
        hall = np.minimum(hall, v + 0.2); return np.maximum(body, np.maximum(room * 2.6, hall) + 0.10 * jag).astype(np.float32)
    return fn, np.array([mx - 7.0, FLOOR - 0.8, mz - 7.0]), np.array([mx + 7.0, FLOOR + 7.6, mz + 7.0])


def tower(p, far, a, table, swing):
    y = p[:, 1]; k = np.array(table, float); return far - np.interp(y, k[:, 0], k[:, 1]) * (1 + 0.07 * np.sin(2 * a + swing) + 0.05 * np.sin(3 * a + 2.0 * swing + y * 0.09))


def needle(p):
    """What the chasm left standing: three pillars grown together, each broken off higher than the last. The village's square is on the first (8.4), a shelf on the second (15.4), the lookout on the third (22)."""
    x, y, z = p.T; jag, own = stone(p, 1.15, 3.0); big, _ = stone(p * np.array([1, 0.5, 1]), 2.4, 9.0); out = np.full(len(x), 9.0)
    for (cx, cz, top, table, swing) in ((0.0, 0.0, 8.4, [(-48, 12.0), (-36, 9.0), (-22, 6.4), (-10, 4.6), (-2, 4.2), (4.5, 4.9), (7.4, 5.7), (8.4, 5.8)], 0.7), (-1.9, 0.9, 15.4, [(-30, 6.0), (-6, 3.6), (8.4, 3.7), (12, 3.3), (15.4, 3.2)], 2.1), (-2.5, -1.0, 22.0, [(-30, 5.0), (0, 2.6), (15, 2.35), (19, 2.1), (21.0, 2.45), (22, 2.5)], 4.0)):
        dx, dz = x - NEEDLE[0] - cx, z - NEEDLE[1] - cz; dx = dx - 0.9 * np.sin(y * 0.10) * smooth(6, -12, y); dz = dz - 0.7 * np.cos(y * 0.09) * smooth(6, -12, y); far = np.hypot(dx, dz); a = np.arctan2(dz, dx); edge = smooth(1.2, 0.3, np.abs(y - top))
        side = tower(p, far, a, table, swing) + (0.75 * jag + 0.45 * big) * (1 - 0.7 * edge); it = np.maximum(side * 0.92, y - top + 0.35 * smooth(1.0, 0.0, -side) ** 2 - 0.05 * noise(p, 0.5, 2, 3.0)); h = np.clip(0.5 + 0.5 * (it - out) / 0.7, 0, 1); out = it + (out - it) * h - 0.35 * h * (1 - h)
    return out.astype(np.float32)


def pillar(p):
    x, y, z = p.T; dx, dz = x - PILLAR[0], z - PILLAR[1]; a = np.arctan2(dz, dx); jag, _ = stone(p, 0.75, 4.0); far = np.hypot(dx - 0.6 * np.sin(y * 0.13) * smooth(7, -4, y), dz - 0.5 * np.cos(y * 0.16) * smooth(7, -4, y)); r = np.interp(y, [-44, -30, -16, -4, 3, 6.6, 8.4], [3.6, 3.1, 2.6, 1.9, 1.65, 2.15, 2.25]) * (1 + 0.08 * np.sin(3 * a + 1.0))
    return np.maximum(far - r + 0.62 * jag * (1 - 0.8 * smooth(1.0, 0.3, np.abs(y - 8.4))), y - 8.4 - 0.04 * noise(p, 0.6, 2, 3.0)).astype(np.float32)


def bare(v, f, sink):
    """Without what's under the ground."""
    under_ = v[:, 1] < ground(v[:, 0], v[:, 2]) - sink; return f[~under_[f].all(1)]


def keep(name, vol, tiers, sink=0.5, frozen=False, reach=(0.4, 0.9, 1.8, 3.4, 6.0, 9.0), least=400):
    o = open(D + '/%s.bin' % name, 'wb'); g = vol.v; g[0], g[-1], g[:, 0], g[:, -1], g[:, :, 0], g[:, :, -1] = 4, 4, 4, 4, 4, 4; v, f = vol.surface(); f = bare(v, f, sink); f = lone(f, len(v), least); v, f = tidy(v, f)
    for many, agg in tiers:
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, reach); up = n[:, 1]; w = noise(p, 0.16, 2, 19.0); w2 = noise(p, 0.6, 2, 29.0); none = p[:, 0] * 0
        if frozen:                                                                       # how much snow lies on it, how much of the sky it gets, how thin it is (light comes through), how near the stream
            snow = smooth(0.50, 0.80, up + 0.18 * w2) * smooth(-0.45, 0.10, w + 0.3 * w2 + 0.25); s, d, _ = along(p[:, 0], p[:, 2], STREAM); wet = smooth(1.9, 1.2, np.abs(d)) * smooth(FLOOR + 0.35, FLOOR + 0.1, p[:, 1]); snow = snow * (1 - 0.85 * wet)
            deep = np.ones(len(p));
            for t in (0.5, 1.0, 1.8, 3.0): deep = np.minimum(deep, np.where(vol.at(p - n * t) < 0, 1.0, t / 3.0))
            if name == 'falls': ex = PLAN['stream'][-1][0]; snow = np.maximum(snow, smooth(1.3, 2.7, np.abs(p[:, 0] - ex) + 0.55 * w2) * smooth(0.35, 0.75, up))      # (drifted over at the sides, where it meets the ground)
            col = np.stack([snow, seen, deep, wet], 1)
        else: snow = smooth(0.50, 0.78, up + 0.22 * w2) * smooth(-0.30, 0.25, w + 0.35 * w2 + 0.42) * smooth(0.10, 0.42, seen); col = np.stack([none, none, snow, 0.28 * smooth(0.4, 0.75, up + 0.2 * w2) * smooth(-0.1, 0.3, w2) * (1 - snow)], 1)
        bent = np.clip((vol.at(p + n * 0.36) - 0.30) / 0.22, -1, 1) if frozen else none                                     # (ice: 1 on a sharp edge, -1 at the bottom of a hollow)
        put(o, p.astype(np.float32), n.astype(np.float32), col.astype(np.float32), np.stack([bent, -(1 - seen) * 0.9], 1).astype(np.float32), i.astype(np.int32)); print('  ', name, many, len(p), len(i), 'open', seen.mean().round(2), 'snow', snow.mean().round(2), flush=True)
    o.close()


def box(fn, lo, hi, st, near): lo, hi = np.array(lo, float), np.array(hi, float); return Vol(volume(fn, lo, hi, st, near), lo, st)


if __name__ == '__main__':
    what = sys.argv[2:] or ['ice', 'jam', 'falls', 'cave_a', 'cave_b', 'needle', 'pillar']; t = time.time(); lo, hi = SLOT.min(0) - 11, SLOT.max(0) + 11
    for name in what:
        if name == 'ice': keep(name, box(ice, (lo[0], FLOOR - 1.0, lo[1] + 6), (hi[0], FLOOR + 18.5, hi[1] - 4), 0.20, 1.8), ((150000, 4.0), (30000, 5.0), (26000, 6.0)), 0.5, True, least=900)
        elif name == 'jam': g = GATE; keep(name, box(jam, (g[0] - 8.5, FLOOR + 2.0, g[1] - 8.5), (g[0] + 8.5, FLOOR + 15.0, g[1] + 8.5), 0.17, 1.6), ((26000, 5.0), (5000, 6.0), (4500, 7.0)), 0.6)
        elif name == 'falls': e = PLAN['stream'][-1]; keep(name, box(falls, (e[0] - 5.5, FLOOR - 19.0, PLAN['lip'] - 6.0), (e[0] + 5.5, FLOOR + 0.2, PLAN['lip'] + 3.0), 0.11, 0.9), ((40000, 4.0), (8000, 5.0), (3000, 6.0)), 0.25, True, least=150)
        elif name.startswith('cave'): fn, a, b = cave(name); keep(name, box(fn, a, b, 0.13 if name == 'cave_b' else 0.17, 1.5), ((34000 if name == 'cave_b' else 26000, 5.0), (6000, 6.0), (7000, 7.0)), 0.35, least=250)
        elif name == 'needle': keep(name, box(needle, (NEEDLE[0] - 15, -44.0, NEEDLE[1] - 15), (NEEDLE[0] + 15, 23.4, NEEDLE[1] + 15), 0.30, 2.0), ((70000, 5.0), (12000, 6.0), (12000, 7.0)), 1.0)
        elif name == 'pillar': keep(name, box(pillar, (PILLAR[0] - 8, -42.0, PILLAR[1] - 8), (PILLAR[0] + 8, 9.4, PILLAR[1] + 8), 0.24, 1.8), ((26000, 5.0), (5000, 6.0), (4500, 7.0)), 1.0)
        print(name, round(time.time() - t, 1), 's', flush=True)
