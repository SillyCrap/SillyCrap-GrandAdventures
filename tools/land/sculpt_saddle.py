#!/usr/bin/env python3
"""Sculpts the crag Wind-Bell Fortress stands on: what the wind's left of a piece of mountain that was in its way. Beds that lean, buttresses, a needle or two, and what's come off it lying round the foot.
    godot --headless --path . --script res://tools/land/sculpt_saddle.gd -- DIR ground      (first: how high scripts/world/saddle_land.gd has its ground)
    python3 tools/land/sculpt_saddle.py DIR
    godot --headless --path . --script res://tools/land/sculpt_saddle.gd -- DIR             (assets/models/saddle/*.res)
In the world's metres. What a volume says is more than nothing in the air, less in the rock."""
import sys, time, json
import numpy as np
from scipy.ndimage import map_coordinates
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import sculpt_city_fall as CF
from sculpt_hive import noise, stone, smooth, put, tidy, lone
from sculpt_bowl import volume, fewer, Vol

D = sys.argv[1] if len(sys.argv) > 1 else '.'
PLAN = json.load(open(D + '/plan.json')); HOOF = np.array(PLAN['hoof']); CROWN = np.array(PLAN['crown']); QUIET = np.array(PLAN['quiet']); STREET = np.array(PLAN['road']); BEHIND = np.array(PLAN['behind'])
TOP = PLAN['top']; MID = CROWN.mean(0); ground, either, Rock = CF.ground, CF.either, CF.Rock
LO, HI = np.array((-135.0, 78.0, -546.5)), np.array((-72.0, 121.0, -482.0))
OFF = None
BEDS = ((86.5, 1.5, 3), (90.2, 0.9, 5), (94.0, 1.7, 7), (98.4, 1.0, 9), (102.0, 1.8, 11), (105.4, 0.9, 13), (108.6, 1.5, 15), (111.4, 0.8, 17))      # a ledge ends at this height: how far it stands out over the next one up
## where from the middle (degrees, 0 east, 90 south), how far out, how wide, how high its top: buttresses that didn't go when the rest did
NOSES = ((100, 1.6, 0.16, 105.0), (148, 2.6, 0.13, 101.0), (186, 1.9, 0.15, 97.0), (60, 2.2, 0.17, 107.0), (20, 2.4, 0.13, 109.5), (-28, 2.6, 0.16, 110.0), (-60, 2.6, 0.12, 109.0), (-82, 3.6, 0.24, 111.6), (-112, 2.2, 0.12, 110.0), (-140, 2.4, 0.12, 109.0), (-167, 1.9, 0.26, 111.6), (-82, 4.6, 0.30, 109.2), (-169, 3.6, 0.34, 109.2))      # (the last four hold up the towers)
## (x, z, from, to, how thick at the foot, how thick at the top, how far it leans): needles
NEEDLES = ((-126.6, -511.0, 84.0, 104.6, 3.0, 0.9, 0.05), (-78.4, -528.4, 88.0, 115.8, 3.1, 0.8, -0.03), (-129.4, -517.0, 86.0, 96.0, 2.3, 0.8, 0.09), (-88.6, -541.8, 94.0, 109.4, 2.3, 0.7, 0.03), (-77.6, -521.4, 86.0, 102.0, 2.4, 0.8, -0.08))


def along(line, x, z):
    best = np.full(len(x), 1e9); high = np.zeros(len(x))
    for a, b in zip(line[:-1], line[1:]):
        d = b - a; t = np.clip(((x - a[0]) * d[0] + (z - a[2]) * d[2]) / (d[0] ** 2 + d[2] ** 2), 0, 1); far = np.hypot(x - a[0] - d[0] * t, z - a[2] - d[2] * t); high = np.where(far < best, a[1] + d[1] * t, high); best = np.minimum(best, far)
    return best, high


def inside(poly, x, z):
    best = np.full(len(x), 1e9); odd = np.zeros(len(x), bool)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        d = b - a; t = np.clip(((x - a[0]) * d[0] + (z - a[1]) * d[1]) / (d @ d), 0, 1); best = np.minimum(best, np.hypot(x - a[0] - d[0] * t, z - a[1] - d[1] * t)); odd ^= ((a[1] > z) != (b[1] > z)) & (x < d[0] * (z - a[1]) / (d[1] + 1e-12) + a[0])
    return np.where(odd, best, -best)


_r = np.random.default_rng(12); FALLEN = []
while len(FALLEN) < 46:                                   # what's come off it: where, how big, turned how
    a = _r.uniform(0, 2 * np.pi); far = _r.uniform(23.5, 30.5); x, z = MID[0] + np.cos(a) * far * 1.02, MID[1] + np.sin(a) * far * 1.10; X, Z = np.array([x]), np.array([z])
    if along(HOOF, X, Z)[0][0] < 5.0 or along(STREET, X, Z)[0][0] < 12.0 or inside(QUIET, X, Z)[0] > -2.5 or z < -541.0 or not (LO[0] + 3 < x < HI[0] - 3 and LO[2] + 3 < z < HI[2] - 3): continue
    if x > -84 and z < -531: continue                       # (somebody goes through there now and then)
    FALLEN.append((x, z, _r.uniform(0.6, 1.2) * _r.choice((1.0, 1.0, 1.7)), _r.uniform(0, 6.3)))


def crag(p):
    x, y, z = p.T; off = OFF.off(p); dx, dz = x - MID[0], z - MID[1]; a = np.arctan2(dz, dx); lean = y + 0.10 * dx - 0.05 * dz + 0.8 * noise(np.stack([x, x * 0, z], 1), 0.10, 2, 5.0)
    jag, _ = stone(p, 1.0, 4.0); big, _ = stone(p * np.array([1, 0.5, 1]), 2.6, 9.0); huge, _ = stone(p * np.array([1, 0.34, 1]), 5.2, 21.0); flat = np.stack([x, x * 0, z], 1); grow = 0.35
    for at, wide, seed in BEDS:                             # (it steps back a little over each, not everywhere as far)
        own = np.clip(0.42 + 0.95 * noise(flat, 0.13, 2, seed * 3.1), 0, 1.25); t = lean - at; grow = grow + wide * own * smooth(0.30, -0.08, t) * smooth(-3.0, -0.4, t)
    for deg, far, wide, high in NOSES: d = np.angle(np.exp(1j * (a - np.radians(deg)))); grow = grow + far * np.exp(-(d / wide) ** 2) * smooth(high + 0.8, high - 1.6, y) * (1 + 0.5 * smooth(high, 84.0, y))
    grow = grow + 1.2 * smooth(97.0, 84.0, y)
    way, on = along(HOOF, x, z)
    wall = off - grow + 0.75 * jag + 0.75 * big + 0.95 * huge
    # nothing over the ramp but air, nor over the crown or the terrace; what's beside them may stick up a little
    edge = np.minimum(way - 2.75, 99.0); lid = np.where(edge < 0.0, on - 0.35, on - 0.35 + np.maximum(edge, 0) * 3.4); lid = np.where((way < 6.5) & (y < on + 8.0), lid, 200.0)
    inn = inside(CROWN, x, z); cap = np.where(inn > 0.2, TOP - 0.5, TOP + 0.5 + 0.9 * noise(flat, 0.35, 2, 41.0)); q = inside(QUIET, x, z); cap = np.where(q > -0.4, np.minimum(cap, 106.55), np.where(q > -2.2, np.minimum(cap, 107.2 + 0.7 * noise(flat, 0.5, 2, 43.0)), cap))
    inner = (way < 8.0) & (inn > -8.0) & (y > on - 0.5) & (y < on + 7.5)      # (beside the ramp on the hill's side: the wall may come out over its edge by a hand's breadth, not more)
    wall = np.where(inner, np.maximum(wall, off - 0.55 + 0.5 * jag + 0.25 * big), wall)
    out = np.maximum(np.maximum(wall, (y - lid) * 0.8), y - cap)
    back = along(BEHIND, x, z)[0]; out = np.maximum(out, np.where(back < 5.0, off + 0.35 - 0.9 * np.maximum(back - 1.9, 0), -9.0))      # (nor on the way out behind Auntie Ginger's)
    out = np.where(z < -541.5, np.maximum(out, off - 0.4 * smooth(-544.5, -541.5, z)), out)      # (the town's floor begins there)
    for nx, nz, low, high, thick, thin, bend in NEEDLES:
        near = (np.abs(x - nx) < 6.5) & (np.abs(z - nz) < 6.5) & (y > low - 2) & (y < high + 1.5)
        if not near.any(): continue
        s = np.clip((y[near] - low) / (high - low), 0, 1); ex, ez = x[near] - nx - bend * (y[near] - low), z[near] - nz - 0.6 * bend * (y[near] - low); ang = np.arctan2(ez, ex); wide = (thick + (thin - thick) * s ** 0.8) * (1 + 0.16 * np.sin(2 * ang + nx) + 0.10 * np.sin(3 * ang + nz)) * (1 + 0.14 * np.sin(y[near] * 1.05 + nx))
        it = np.maximum((np.hypot(ex, ez) - wide) * 0.9 + 0.55 * jag[near] + 0.45 * big[near], y[near] - high + 0.35 * jag[near]); out[near] = either(out[near], it, 0.5)
    for k, (bx, bz, r, turn) in enumerate(FALLEN):
        near = (np.abs(x - bx) < r * 2.2) & (np.abs(z - bz) < r * 2.2)
        if not near.any(): continue
        foot = GROUND_AT[k]; near &= np.abs(y - foot) < r * 2.4
        if not near.any(): continue
        c, s_ = np.cos(turn), np.sin(turn); q = np.stack([(x[near] - bx) / r, (y[near] - foot - r * 0.22) / (r * 0.8), (z[near] - bz) / (r * 0.9)], 1) @ np.array([[c, 0.25, -s_], [-0.2, 1, 0.12], [s_, 0.1, c]])
        it = ((np.abs(q) ** 3.0).sum(1) ** (1 / 3.0) - 1) * r * 0.75 + 0.42 * jag[near] * min(r, 1.0); out[near] = either(out[near], it, 0.12)
    return out.astype(np.float32)


def keep(name, vol, tiers):
    o = open(D + '/%s.bin' % name, 'wb'); g = vol.v; g[0], g[-1], g[:, 0], g[:, -1], g[:, :, 0], g[:, :, -1] = 4, 4, 4, 4, 4, 4; v, f = vol.surface(); n0, n1 = vol.lo + vol.st * 2.5, vol.lo + (np.array(g.shape) - 3.5) * vol.st
    hid = (OFF.off(v) < -0.35) | ((v < n0) | (v > n1)).any(1); f = f[~hid[f].all(1)]; f = lone(f, len(v), 400); v, f = tidy(v, f); print('  ', len(f), 'triangles as sculpted', flush=True)
    for many, agg in tiers:
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, (0.4, 0.9, 1.8, 3.4, 6.0)); w = noise(p, 0.16, 2, 19.0); w2 = noise(p, 0.6, 2, 29.0); none = p[:, 0] * 0
        lee = 0.5 + 0.5 * np.clip((n[:, 0] + 0.6 * n[:, 2]) * 1.4, -1, 1)      # (the wind's from the west: that side's blown bare)
        snow = smooth(0.46, 0.76, n[:, 1] + 0.20 * w2 + 0.10 * (lee - 0.5)) * smooth(-0.50, 0.0, w + 0.30 * w2 + 0.20 + 0.45 * lee) * smooth(0.06, 0.36, seen); put(o, p.astype(np.float32), n.astype(np.float32), np.stack([none, none, snow, none], 1).astype(np.float32), np.stack([none, -(1 - seen) * 0.85], 1).astype(np.float32), i.astype(np.int32))
        print('  ', name, many, len(p), len(i), 'open', seen.mean().round(2), 'snow', snow.mean().round(2), flush=True)
    o.close()


if __name__ == '__main__':
    t = time.time(); OFF = Rock(LO, HI, st=0.35, soft=1.3); GROUND_AT = [float(ground(np.array([q[0]]), np.array([q[1]]))[0]) for q in FALLEN]; print('ground', round(time.time() - t, 1), 's', flush=True)
    keep('crag', Vol(volume(crag, LO, HI, 0.25, 1.6), LO, 0.25), ((150000, 5.0), (30000, 6.0), (16000, 7.0))); print('crag', round(time.time() - t, 1), 's', flush=True)
