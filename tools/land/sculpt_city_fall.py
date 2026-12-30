#!/usr/bin/env python3
"""Sculpts the rock the river comes down in Three Lantern City (rock), and what its spray has frozen onto either side of it (ice): the water's warm, the rock isn't.
    godot --headless --path . --script res://tools/land/sculpt_city_fall.gd -- DIR ground      (first: how high scripts/world/city_land.gd has its ground)
    python3 tools/land/sculpt_city_fall.py DIR [rock ice]
    godot --headless --path . --script res://tools/land/sculpt_city_fall.gd -- DIR             (assets/models/city_fall/*.res)
In the world's metres. What a volume says is more than nothing in the air, less in the rock."""
import sys, time
import numpy as np
from scipy.ndimage import map_coordinates, distance_transform_edt, gaussian_filter
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt_hive import noise, stone, smooth, put, tidy, lone
from sculpt_bowl import volume, fewer, Vol

D = sys.argv[1] if len(sys.argv) > 1 else '.'
f = open(D + '/ground.bin', 'rb'); W, L, X0, Z0 = np.frombuffer(f.read(16), np.int32); GROUND = np.frombuffer(f.read(), np.float32).reshape(L, W)
MID, WATER, TOP = 58.5, 48.3, 62.0                       # the middle of the fall, how high the basin stands, and the streets over it
LO, HI = np.array((42.6, 45.6, -399.0)), np.array((69.0, 63.0, -383.5))


def ground(x, z): return map_coordinates(GROUND, [z - Z0, x - X0], order=1, mode='nearest')
def either(a, b, k): h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)      # (the smaller, and no edge between them)


class Rock:
    """How far off the rock something is, whichever way that is: on a cliff the heights alone won't tell you."""
    def __init__(s, lo, hi, st=0.2, more=None, soft=1.4):
        s.lo, s.st = np.array(lo, float) - 2.0, st; n = np.ceil((np.array(hi, float) + 2.0 - s.lo) / st).astype(int) + 1; x, y, z = [s.lo[k] + np.arange(n[k]) * st for k in range(3)]
        gx, gz = np.meshgrid(x, z, indexing='ij'); g = ground(gx.ravel(), gz.ravel()).reshape(gx.shape); air = y[None, :, None] > g[:, None, :]
        if more is not None: i, j, k = np.nonzero(air); air[i, j, k] = np.concatenate([more(q) for q in np.array_split(np.stack([x[i], y[j], z[k]], 1), 8)]) > 0
        s.d = gaussian_filter((distance_transform_edt(air) - distance_transform_edt(~air)).astype(np.float32) * st, soft)
    def off(s, p): return map_coordinates(s.d, ((p - s.lo) / s.st).T, order=1, mode='nearest')


def EAST(x): return np.interp(x, (59.5, 61.5, 64.0, 69.0), (0.0, 0.9, 1.6, 1.6))      # (the wall comes forward there)


LAND = OLD = None

# what's fallen off it, in the basin and under the wall: where, how big, how high its top (with room to get out between them for whoever's come down behind the water)
FALLEN = ((51.9, -391.2, 1.5, 51.0), (49.9, -392.4, 1.3, 51.9), (52.4, -389.3, 0.9, 50.3), (56.6, -388.4, 1.15, 50.1), (60.6, -388.2, 0.80, 49.1), (62.9, -388.9, 1.5, 49.9), (62.0, -386.6, 0.8, 48.8), (64.8, -387.2, 1.0, 50.4), (47.4, -391.0, 0.8, 52.0))
BEDS = ((49.4, 0.55, 3), (51.3, 0.95, 5), (53.6, 0.70, 7), (55.4, 1.10, 9), (57.9, 0.85, 11), (59.8, 1.05, 13), (61.2, 0.60, 15))      # a ledge ends at this height: how far it stands out over the next one up


def rock(p):
    """A horseshoe of old beds, broken in upright blocks: two noses the water comes down between, ledges, a hollow behind the water, and what's fallen off lying in the basin."""
    x, y, z = p.T; off = OLD.off(p); lean = y + 0.05 * (x - MID) + 0.45 * noise(np.stack([x, x * 0, z], 1), 0.16, 2, 5.0); jag, _ = stone(p, 0.80, 4.0); big, _ = stone(p * np.array([1, 0.55, 1]), 1.7, 9.0); u = x - MID; au = np.abs(u)
    flat = np.stack([x, x * 0, z], 1); grow = 0.35 * u * 0 + 0.55
    for at, wide, seed in BEDS:                                                         # (it steps back a little over each, not everywhere as far)
        own = np.clip(0.45 + 0.9 * noise(flat, 0.23, 2, seed * 3.1), 0, 1.2); t = lean - at; grow += wide * own * smooth(0.22, -0.05, t) * smooth(-2.1, -0.35, t)
    nose = 1.5 * np.exp(-((u + 5.9) / 1.4) ** 2) * smooth(62.5, 59.5, y) + 1.5 * np.exp(-((u - 5.0) / 1.4) ** 2) * smooth(61.5, 58.0, y); recess = smooth(3.7, 2.3, au)
    grow = (grow + nose * (1 + 0.35 * smooth(56, 49, y))) * (1 - recess) + recess * (0.18 + 0.45 * np.exp(-((lean - 57.2) / 0.55) ** 2) - 1.1 * smooth(48.5, 50.0, y) * smooth(55.5, 52.5, y))
    ends = smooth(43.4, 46.6, x) * smooth(68.4, 65.6, x) * smooth(-398.4, -396.2, z) * smooth(-389.6, -391.4, z - EAST(x)); by_house = 1 - 0.55 * smooth(50.5, 48.0, x) * smooth(-394.5, -392.0, z)
    grow = -0.7 + (grow + 0.7) * ends * by_house; wall = off - grow + (0.62 * jag + 0.42 * big) * (0.35 + 0.65 * ends) * (1 - 0.35 * recess)
    top = ground(x, z); wall = np.maximum(wall, y - np.maximum(np.where(off < 0, top - 0.15, TOP - 0.28), 47.0) - 0.07 * noise(p, 0.7, 2, 3.0))      # (never over the street, never through the snow on it)
    out = wall
    for k, (bx, bz, r, high) in enumerate(FALLEN):
        q = np.stack([(x - bx) / r, (y - high + r * 0.72) / (r * 0.78), (z - bz) / (r * 0.9)], 1); near = (np.abs(q) < 2.2).all(1)
        if not near.any(): continue
        c, s_ = np.cos(k * 1.9), np.sin(k * 1.9); e = q[near] @ np.array([[c, 0.22, -s_], [-0.2, 1, 0.1], [s_, 0.1, c]]); it = ((np.abs(e) ** 3.2).sum(1) ** (1 / 3.2) - 1) * r * 0.75 + 0.35 * jag[near] + 0.10 * noise(p[near], 1.1, 2, 7.0 + k); out[near] = either(out[near], it, 0.18)
    return out.astype(np.float32)


PIPES = []
_r = np.random.default_rng(8)
for k in range(150):                                      # icicles off the ledges and off the brim, thick and long near the water: which way off the middle, from how high, how long, how thick
    sd = _r.choice((-1, 1)); far = 3.35 + abs(_r.normal()) * 2.0; near = np.exp(-((far - 3.3) / 2.3) ** 2); PIPES.append((MID + sd * far, _r.choice((61.2, 59.8, 57.9, 55.4, 53.6, 51.3)) - _r.uniform(0, 0.35), _r.uniform(0.5, 1.2) + 2.6 * near * _r.uniform(0.3, 1), _r.uniform(0.09, 0.16) + 0.20 * near * _r.uniform(0.2, 1)))


def ice(p):
    """Either side of the water: it hangs off every ledge in a curtain, down past the next one near the water and only as a fringe further out; thickest where the spray lands."""
    x, y, z = p.T; off = LAND.off(p); u = x - MID; au = np.abs(u); side = np.sign(u); flat = np.stack([x, x * 0, side * 5], 1); inner = 3.05 + 0.25 * noise(np.stack([side * 9, y, y * 0], 1), 0.45, 2, 4.0); near = np.exp(-(np.maximum(au - 3.3, 0) / 1.35) ** 2)
    pipe = np.abs(np.sin(u * 3.4 + 1.3 * noise(flat, 0.6, 1, 3.0))) ** 0.8; thin = np.abs(np.sin(u * 8.3 + 1.7 * noise(np.stack([x, y * 0.10, z], 1), 0.8, 1, 5.0))) ** 0.7; thick = np.full(len(x), -0.4)
    for at, wide, seed in BEDS[1:]:
        d = at + 0.10 - y - 0.05 * u + 0.25 * noise(flat, 0.7, 1, seed * 2.3); hang = (0.35 + 5.2 * near * (0.45 + 0.75 * np.clip(0.5 + 0.9 * noise(flat, 0.55, 2, seed * 1.3), 0, 1))) * (0.42 + 0.40 * pipe + 0.18 * thin); t = d / hang
        it = (0.10 + near * (0.16 + 0.34 * pipe + 0.09 * thin)) * np.clip(1.02 - t, 0, 1) ** 0.55 * smooth(-0.35, 0.15, d); thick = np.maximum(thick, np.where((t < 1.0) & (d > -0.4) & (near > 0.10), it, -0.4))
    foot = near * smooth(-389.9, -391.0, z - EAST(x)) * smooth(52.6, 49.4, y) * (0.20 + 0.42 * pipe + 0.10 * thin); thick = np.maximum(thick, np.where(foot > 0.03, foot, -0.4)); thick = thick * smooth(inner - 0.25, inner + 0.35, au) * smooth(48.0, 48.7, y) * smooth(-390.3, -391.1, z - EAST(x)); thick = np.where(thick > 0.03, thick, -0.45) + 0.05 * noise(p * np.array([1, 0.4, 1]), 1.6, 2, 9.0) * (thick > 0.05) - 0.07; best = (off - thick) * 0.8
    for px, top, long, wide in PIPES:                     # each hangs from the edge of the rock at its height: found by looking in from the front
        near = (np.abs(x - px) < 0.9) & (y < top + 0.5) & (y > top - long - 0.4)
        if not near.any(): continue
        q = EDGE_Z(px, top); a, b, c = x[near] - px, top - y[near], z[near] - q; t = np.clip(b / long, -0.4, 1.3); w = wide * np.clip(1.04 - np.maximum(t, 0), 0, 2) ** 0.7 * (1 + 0.12 * np.sin(b * 7 + px * 3)); it = np.where(t < 1.02, np.hypot(a, c) - w, 0.4 + (t - 1.02) * long); it = np.where(b < 0, np.hypot(np.hypot(a, c), b) - w, it); best[near] = either(best[near], it, 0.14)
    for sd, at, high, wide in ((-1, (53.9, -392.0), 3.0, 0.9), (-1, (52.9, -391.7), 2.4, 0.8), (1, (62.3, -390.7), 3.0, 1.2)):      # (and where it comes down: heaps, licked round)
        dx, dz = x - at[0], z - at[1]; r = np.hypot(dx, dz); a = np.arctan2(dz, dx); heap = 47.6 + high * np.exp(-r / wide) * (1 + 0.16 * np.abs(np.sin(a * 5 + 1.2 * noise(p, 0.6, 1, 13.0)))) + 0.10 * noise(p, 1.2, 2, 13.0); cone = (y - heap) * 0.45 + 0.7 * smooth(wide * 1.5, wide * 2.4, r); best = either(best, cone, 0.45)
    return np.maximum(best, -(off + 0.6)).astype(np.float32)


_edge = {}
def EDGE_Z(px, y):
    if (px, y) not in _edge: z = np.arange(HI[2], LO[2], -0.05); d = LAND.off(np.stack([np.full(len(z), px), np.full(len(z), y - 0.12), z], 1)); k = np.flatnonzero(d < 0.10); _edge[(px, y)] = z[k[0]] if len(k) else -500.0
    return _edge[(px, y)]


def keep(name, vol, tiers, hidden, wet):
    """What's to be seen of it, with snow on it, how much sky it gets, how wet it is: near, from further off (and on phones), and to stand on."""
    o = open(D + '/%s.bin' % name, 'wb'); g = vol.v; g[0], g[-1], g[:, 0], g[:, -1], g[:, :, 0], g[:, :, -1] = 4, 4, 4, 4, 4, 4; v, f = vol.surface(); n0, n1 = vol.lo + vol.st * 2.5, vol.lo + (np.array(g.shape) - 3.5) * vol.st
    hid = (hidden.off(v) < -0.30) | ((v < n0) | (v > n1)).any(1); f = f[~hid[f].all(1)]; f = lone(f, len(v), 250 if name == 'rock' else 700); v, f = tidy(v, f)
    for many, agg in tiers:
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, (0.3, 0.7, 1.5, 3.0, 5.0)); w = noise(p, 0.16, 2, 19.0); w2 = noise(p, 0.6, 2, 29.0); damp = wet(p); none = p[:, 0] * 0
        if name == 'rock': snow = smooth(0.50, 0.78, n[:, 1] + 0.22 * w2) * smooth(-0.45, 0.1, w + 0.35 * w2 + 0.42) * smooth(0.10, 0.42, seen) * (1 - damp); moss = smooth(0.25, 0.7, n[:, 1] + 0.4 * w2) * smooth(0.05, 0.4, w2 + 0.3 * w) * smooth(1.0, 0.3, damp) * smooth(0.0, 0.3, damp); a, b = np.stack([none, damp, snow, moss], 1), np.stack([none, -(1 - seen) * 0.9], 1)
        else:
            snow = smooth(0.50, 0.82, n[:, 1] + 0.18 * w2) * smooth(-0.45, 0.1, w + 0.3 * w2 + 0.2) * (1 - 0.85 * damp); deep = np.ones(len(p))
            for t in (0.3, 0.6, 1.0, 1.6): deep = np.minimum(deep, np.where(vol.at(p - n * t) < 0, 1.0, t / 1.6))
            a, b = np.stack([snow, seen, deep, damp], 1), np.stack([np.clip((vol.at(p + n * 0.36) - 0.26) / 0.22, -1, 1), -(1 - seen) * 0.9], 1)
        put(o, p.astype(np.float32), n.astype(np.float32), a.astype(np.float32), b.astype(np.float32), i.astype(np.int32)); print('  ', name, many, len(p), len(i), 'open', seen.mean().round(2), 'snow', snow.mean().round(2), flush=True)
    o.close()


if __name__ == '__main__':
    t = time.time(); OLD = Rock(LO, HI)
    for name in sys.argv[2:] or ['rock', 'ice']:
        if name == 'rock': keep(name, Vol(volume(rock, LO, HI, 0.14, 1.2), LO, 0.14), ((60000, 5.0), (9000, 6.0), (7000, 7.0)), OLD, lambda p: smooth(5.6, 3.2, np.abs(p[:, 0] - MID)) * smooth(-0.45, 0.2, noise(p, 0.7, 2, 6.0) + 0.2) * smooth(-394.5, -393.0, p[:, 2]) + smooth(49.0, 48.4, p[:, 1]))
        else: LAND = Rock(LO, HI, st=0.12, more=rock, soft=0.8); lo, hi = np.array((49.5, 47.2, -396.0)), np.array((67.0, 62.4, -387.0)); keep(name, Vol(volume(ice, lo, hi, 0.10, 0.9), lo, 0.10), ((34000, 4.0), (6000, 5.0), (3000, 6.0)), LAND, lambda p: smooth(4.3, 3.0, np.abs(p[:, 0] - MID)) * smooth(-0.35, 0.25, noise(p, 0.7, 2, 6.0) + 0.2))
        print(name, round(time.time() - t, 1), 's', flush=True)
