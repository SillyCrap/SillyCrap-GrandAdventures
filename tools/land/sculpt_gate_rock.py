#!/usr/bin/env python3
"""Sculpts the rock the Dragon's and the Weaver's hidden gates stand in: an old outcrop of leaning beds, broken in blocks, that has grown over the gate, with some of it lying about.
    godot --headless --path . --script res://tools/land/sculpt_gate_rock.gd -- DIR ground      (first: the ground there, the way in, and which sides have to hide it from the roads)
    python3 tools/land/sculpt_gate_rock.py DIR
    godot --headless --path . --script res://tools/land/sculpt_gate_rock.gd -- DIR             (assets/models/dungeons/gate_rock/*.res)
In the gate's own metres: +z in front of it, y 0 where it stands. What a volume says is more than nothing in the air, less in the rock."""
import sys, time, json
import numpy as np
from scipy.ndimage import map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt_hive import noise, stone, smooth, put, tidy, lone
from sculpt_bowl import volume, fewer, Vol

D = sys.argv[1] if len(sys.argv) > 1 else '.'; GATES = json.load(open(D + '/gates.json')); LO, HI = np.array((-6.6, -3.6, -7.0)), np.array((7.0, 9.4, 7.4)); G = WAY = BOXES = None; SEED = 0.0
PAD = {'dragon': (0.0, 2.4), 'weaver': (0.49, 2.02)}
## what's come off it: where, how big, turned how
LOOSE = {'dragon': ((3.2, 3.4, 0.62, 0.4), (4.0, 2.4, 0.95, 1.7), (-3.9, -4.3, 0.8, 2.2), (2.5, 4.3, 0.34, 3.0), (-5.2, 1.0, 0.55, 0.9)), 'weaver': ((3.4, 3.6, 0.7, 0.4), (4.4, 2.9, 0.95, 1.5), (2.5, 4.2, 0.36, 2.9), (5.2, -2.6, 0.8, 0.8), (-1.0, -5.6, 0.7, 2.0))}


def ground(x, z): return map_coordinates(G, [z * 2 + 24, x * 2 + 24], order=1, mode='nearest')
def either(a, b, k): h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)


def beside(x, z):
    best = np.full(len(x), 1e9); on = np.zeros(len(x))
    for a, b in zip(WAY[:-1], WAY[1:]):
        d = b - a; l = d[0] ** 2 + d[2] ** 2
        if l < 1e-6: continue
        t = np.clip(((x - a[0]) * d[0] + (z - a[2]) * d[2]) / l, 0, 1); far = np.hypot(x - a[0] - d[0] * t, z - a[2] - d[2] * t); on = np.where(far < best, a[1] + d[1] * t, on); best = np.minimum(best, far)
    return best, on


def rock(p):
    x, y, z = p.T; name = NAME; jag, _ = stone(p, 0.62, 4.0 + SEED); big, _ = stone(p * np.array([1, 0.6, 1]), 1.5, 9.0 + SEED); flat = np.stack([x, x * 0, z], 1); lean = y + 0.16 * x - 0.10 * z + 0.35 * noise(flat, 0.25, 2, 5.0 + SEED)
    out = np.full(len(x), 9.0)
    for x0, y0, z0, x1, y1, z1, turn in BOXES:                # (each a lump about as big as it has to be to hide the gate from that side, rounded and grown into the next)
        if y0 < 0: y0 = -4.5; z0 -= 0.35
        c = np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]); h = np.array([(x1 - x0) / 2 + 0.22, (y1 - y0) / 2 + 0.2, (z1 - z0) / 2 + 0.22]); q = (p - c) / h; q[:, 0] += 0.10 * q[:, 1] * np.sign(q[:, 0]); r = (np.abs(q) ** 3.4).sum(1) ** (1 / 3.4); out = either(out, (r - 1) * h.min() * 0.95, 0.75)
    beds = 0.0
    for at, wide, seed in ((0.7, 0.22, 3), (1.7, 0.34, 5), (2.9, 0.20, 7), (3.9, 0.36, 9), (5.1, 0.24, 11), (6.0, 0.30, 13)): t = lean - at; beds = beds + wide * np.clip(0.4 + 0.9 * noise(flat, 0.35, 2, seed * 3.1 + SEED), 0, 1.2) * smooth(0.14, -0.04, t) * smooth(-1.0, -0.15, t)
    crown = 0.55 + 0.9 * noise(flat, 0.30, 2, 41.0 + SEED); out = out - beds + 0.46 * jag + 0.52 * big + smooth(4.9, 7.2, y) * crown * 0.9
    for bx, bz, r, turn in LOOSE[name]:
        near = (np.abs(x - bx) < r * 2) & (np.abs(z - bz) < r * 2)
        if not near.any(): continue
        foot = ground(np.array([bx]), np.array([bz]))[0]; c, s = np.cos(turn), np.sin(turn); q = np.stack([(x[near] - bx) / r, (y[near] - foot - r * 0.25) / (r * 0.8), (z[near] - bz) / (r * 0.85)], 1) @ np.array([[c, 0.25, -s], [-0.2, 1, 0.12], [s, 0.1, c]])
        out[near] = either(out[near], ((np.abs(q) ** 3.2).sum(1) ** (1 / 3.2) - 1) * r * 0.75 + 0.30 * jag[near] * min(r, 1.0), 0.10)
    # and what has to stay open: the gate's face and its steps, the way in, where you come back out
    rough = 0.30 * jag + 0.34 * big + 0.25 * noise(p, 0.55, 2, 57.0 + SEED)      # (broken, not cut)
    wide = 2.75 + 0.10 * np.clip(z, 0, 4) + 0.10 * (y - 2.0) * (y < 2.0); lip = 4.55 - 0.10 * x + 0.10 * np.clip(z, 0, 3); face = np.maximum(np.maximum(np.abs(x) - wide, -(z + 0.30)), (y - lip) * 0.8) + rough; core = np.maximum(np.maximum(np.abs(x) - 2.05, -(z + 0.20)), y - 4.05)
    out = np.maximum(out, np.minimum(-np.minimum(face, core), 0.8) * np.where(z < 1.7, 1.0, np.clip(1 - (z - 1.7) / 0.9, -1, 1)))
    far, on = beside(x, z); high = np.where(z > 2.4, 12.0, 3.4); out = np.maximum(out, np.minimum(np.maximum(1.62 - far + rough, 1.02 - far), on + high - y + 0.5 * rough))
    shut = np.maximum(np.maximum(np.maximum(-1.62 - x, x - 2.4), np.maximum(-1.5 - z, z + 0.40)), y - 4.1) + 0.05 * jag; out = np.minimum(out, np.maximum(shut, 0.95 - far))      # (right behind the doorway there's no seeing through)
    px, pz = PAD[name]; out = np.maximum(out, np.minimum(np.minimum(1.35 - np.abs(x - px), 1.3 - np.abs(z - pz)), 4.0 - y))
    return out.astype(np.float32)


def rooted(v, f):
    """Without the pieces that hang in the air."""
    a = np.concatenate([f[:, 0], f[:, 1]]); b = np.concatenate([f[:, 1], f[:, 2]]); n, own = connected_components(coo_matrix((np.ones(len(a)), (a, b)), shape=(len(v), len(v))), directed=False)
    low = np.full(n, 1e9); np.minimum.at(low, own, v[:, 1] - ground(v[:, 0], v[:, 2])); return f[low[own[f[:, 0]]] < 0.0]


def keep(name, vol, tiers):
    o = open(D + '/%s.bin' % name, 'wb'); g = vol.v; g[0], g[-1], g[:, 0], g[:, -1], g[:, :, 0], g[:, :, -1] = 4, 4, 4, 4, 4, 4; v, f = vol.surface(); hid = (v[:, 1] < ground(v[:, 0], v[:, 2]) - 0.45) | (v < vol.lo + vol.st * 2.5).any(1); f = f[~hid[f].all(1)]; f = lone(f, len(v), 250); f = rooted(v, f); v, f = tidy(v, f)
    print('  ', len(f), 'triangles as sculpted', v.min(0).round(1), v.max(0).round(1), flush=True)
    for many, agg in tiers:
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, (0.25, 0.6, 1.2, 2.4)); w = noise(p, 0.35, 2, 19.0); w2 = noise(p, 1.1, 2, 29.0); none = p[:, 0] * 0; low = p[:, 1] - ground(p[:, 0], p[:, 2])
        snow = smooth(0.46, 0.76, n[:, 1] + 0.20 * w2) * smooth(-0.60, 0.0, w + 0.30 * w2 + 0.45) * smooth(0.06, 0.36, seen); seen = seen * (0.55 + 0.45 * smooth(-0.1, 0.8, low))
        put(o, p.astype(np.float32), n.astype(np.float32), np.stack([none, none, snow, none], 1).astype(np.float32), np.stack([none, -(1 - seen) * 0.85], 1).astype(np.float32), i.astype(np.int32)); print('  ', name, many, len(p), len(i), 'open', seen.mean().round(2), 'snow', snow.mean().round(2), flush=True)
    o.close()


if __name__ == '__main__':
    for k, NAME in enumerate(GATES):
        t = time.time(); it = GATES[NAME]; G = np.array(it['ground'], np.float32).reshape(49, 49); WAY = np.array(it['way']); BOXES = it['boxes']; SEED = k * 7.0
        keep(NAME, Vol(volume(rock, LO, HI, 0.085, 0.9), LO, 0.085), ((26000, 5.0), (7000, 6.0), (5000, 7.0))); print(NAME, round(time.time() - t, 1), 's', flush=True)
