#!/usr/bin/env python3
"""Sculpts the oldest trees there are: stems that have grown together, roots that stand up out of the ground like walls before they go in, boughs as thick as a goat is long, a hollow or two.
    python3 tools/land/sculpt_old_tree.py DIR [name ...]
    godot --headless --path . --script res://tools/land/sculpt_old_tree.gd -- DIR [name ...]             (assets/models/old_trees/*.res, with their leaves on)
In the tree's own metres: it stands on y = 0, the hollow (if it has one) faces +z. What a volume says is more than nothing in the air, less in the wood.
First every limb is a line that gets thinner; what's sculpted is all of them grown together, with the grain running along whichever is nearest. The bark's laid round each limb (UV)."""
import sys, time, json
import numpy as np
import numba as nb
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt_hive import noise, smooth, put, tidy, lone
from sculpt_bowl import volume, fewer, Vol

D = sys.argv[1] if len(sys.argv) > 1 else '.'
## stems: how many have grown together, how thick each, how far apart; twist: how far round they go on the way up; fork: how high; tall; reach: how far the boughs go; lean; roots; hollow: how high its middle is, how wide, how high (or None); gate: a way through under it
TREES = {
    'grandfather': dict(seed=3, stems=5, thick=0.92, apart=0.95, twist=0.9, fork=5.2, tall=17.0, reach=10.5, lean=(0.02, 0.05), roots=10, far=6.6, hollow=(1.25, 0.72, 1.25), boughs=8),
    'elder': dict(seed=11, stems=4, thick=0.80, apart=0.72, twist=-1.3, fork=4.4, tall=14.0, reach=9.0, lean=(0.10, -0.03), roots=8, far=5.2, hollow=(2.75, 0.50, 0.80), boughs=7),
    'leaner': dict(seed=23, stems=3, thick=0.74, apart=0.58, twist=0.8, fork=3.8, tall=11.5, reach=9.5, lean=(0.0, 0.52), roots=9, far=5.6, hollow=None, boughs=7),
    'gate': dict(seed=31, stems=4, thick=0.72, apart=1.55, twist=0.25, fork=5.6, tall=15.5, reach=9.4, lean=(-0.03, 0.02), roots=9, far=5.4, hollow=None, boughs=8, gate=(1.35, 3.1)),
}


def unit(v): return v / max(np.linalg.norm(v), 1e-9)


class Tree:
    """Its limbs: [line, how thick at each point, what it is (0 stem, 1 root, 2 bough, 3 arm)], and where the leaves go."""
    def __init__(s, seed, stems, thick, apart, twist, fork, tall, reach, lean, roots, far, hollow, boughs, gate=None):
        r = s.r = np.random.default_rng(seed); s.limbs = []; s.tips = []; s.twigs = []; s.hang = []; s.tall = tall; s.hollow = hollow; s.gate = gate; L = np.array([lean[0], 0, lean[1]]); tops = []
        for k in range(stems):                                       # the stems, wound round each other
            a0 = 2 * np.pi * (k + 0.5 * bool(gate)) / stems + r.uniform(-0.2, 0.2); high = fork * r.uniform(0.92, 1.14); t = np.linspace(0, 1, 12); pts = []
            for q in t: a = a0 + twist * q; out = apart * (1.0 - 0.45 * q) * (1.0 + (0.35 if gate else 0.12) * (1 - q) ** 2); y = -0.5 + (high + 0.5) * q; pts.append([np.cos(a) * out + L[0] * y + 0.12 * np.sin(q * 7 + k), y, np.sin(a) * out + L[2] * y * (0.4 + 0.6 * q) + 0.12 * np.cos(q * 6 + k * 2)])
            wide = thick * r.uniform(0.85, 1.15) * (1.0 - 0.30 * t) * (1 + 0.30 * np.exp(-((t * high) / 0.9) ** 1.0)); s.limbs.append([np.array(pts), wide, 0]); tops.append((np.array(pts[-1]), wide[-1], a0 + twist, unit(np.array(pts[-1]) - np.array(pts[-3]))))
        s.mid = np.mean([q[0] for q in tops], 0)
        for k in range(roots):                                       # the roots: off the foot, over the ground, up and down over what's in the way, and in; some fork
            a = 2 * np.pi * (k + r.uniform(-0.25, 0.25)) / roots
            if hollow and hollow[0] < 1.8 and abs(np.angle(np.exp(1j * (a - np.pi / 2)))) < 0.30: a += 0.42 * np.sign(np.angle(np.exp(1j * (a - np.pi / 2))) or 1)
            if gate and min(abs(np.angle(np.exp(1j * (a - q)))) for q in (np.pi / 2, -np.pi / 2)) < 0.42: continue
            s._root(np.array([np.cos(a) * (apart + thick * 0.35), r.uniform(1.0, 2.1), np.sin(a) * (apart + thick * 0.35)]) + L * 1.0, a, far * r.uniform(0.70, 1.15), thick * r.uniform(0.40, 0.58), r)
        for k in range(boughs):                                      # and the boughs: out of the stems' ends, first up, then out, and they rest a little at the end
            at, w, a0, way = tops[k % stems]; a = a0 + (0 if k < stems else np.pi / stems) + r.uniform(-0.3, 0.3); up = r.uniform(0.35, 1.0) if k < stems else r.uniform(0.9, 1.9); long = reach * (r.uniform(0.80, 1.05) if k < stems else r.uniform(0.60, 0.80))
            s._bough(at - way * 0.5, unit(np.array([np.cos(a), up, np.sin(a)]) + L * 0.8), long, w * r.uniform(0.62, 0.80), r)
        for k in range(boughs - 1):                                  # over those, a dome: steeper and shorter, all the way round, and one up the middle
            at, w, a0, way = tops[k % stems]; a = 2 * np.pi * (k + 0.5) / (boughs - 2) + r.uniform(-0.25, 0.25); up = 6.0 if k == boughs - 2 else r.uniform(1.15, 2.1); s._bough(at - way * 0.35, unit(np.array([np.cos(a), up, np.sin(a)]) + L * 0.6), reach * r.uniform(0.56, 0.72), w * r.uniform(0.42, 0.55), r)

    def _root(s, at, a, long, w, r, deep=0):
        n = 13; p = [at]; bend = r.uniform(-0.55, 0.55); ang = a; high = at[1]
        for i in range(1, n):
            t = i / (n - 1); ang += bend * 0.16 + 0.10 * np.sin(i * 1.7 + a * 3); q = p[-1] + np.array([np.cos(ang), 0, np.sin(ang)]) * long / (n - 1); q[1] = high * np.exp(-t * 6.5) + 0.20 * w / 0.4 * (1 - t) + 0.14 * np.sin(t * 11 + a * 5) * t * (1 - t) * 2.4 - 0.55 * t ** 2.2; p.append(q)
        t = np.linspace(0, 1, n); s.limbs.append([np.array(p), w * (1 - 0.72 * t) * (1 + 0.5 * np.exp(-t * 5)) , 1])
        if deep < 1 and r.random() < 0.75: k = int(r.integers(4, 7)); s._root(p[k] + np.array([0, 0.02, 0]), ang + r.choice([-1, 1]) * r.uniform(0.55, 0.9), long * 0.52, w * 0.55, r, deep + 1)

    def _bough(s, at, way, long, w, r, deep=0):
        n = 11 if deep == 0 else 8; p = [at]; d = way.copy(); side = unit(np.cross(d, [0, 1, 0])); swing = r.uniform(-0.5, 0.5); level = np.array([d[0], 0, d[2]]); level = unit(level)
        for i in range(1, n):
            t = i / (n - 1); knee = 0.26 * np.sin(i * 2.1 + at[0] * 3 + deep); d = unit(d + side * (swing * 0.20 + knee * 0.55) + level * 0.20 + np.array([0, (0.10 if t > 0.7 else -0.10 if deep == 0 else 0.03) + 0.30 * knee, 0])); p.append(p[-1] + d * long / (n - 1))
        p = np.array(p); t = np.linspace(0, 1, n); wide = w * (1 - 0.74 * t ** 0.8); s.limbs.append([p, wide, 2 if deep == 0 else 3])
        if deep == 0 and way[1] < 0.72:
            for k in (5, 7, 9): s.hang.append([*p[k], float(wide[k])])
        if deep < 2:
            for e, k in enumerate((3, 5, 7, 9) if deep == 0 else (3, 5)):
                q = unit(d * 0.35 + level * 0.45 + side * (1 if (e + deep) % 2 else -1) * r.uniform(0.7, 1.1) + np.array([0, r.uniform(0.15, 0.65), 0])); self_long = long * (r.uniform(0.34, 0.50) if deep == 0 else r.uniform(0.40, 0.55)); s._bough(p[k], q, self_long, wide[k] * 0.62, r, deep + 1)
        for k in ((n - 1, n - 3) if deep else (n - 1, 7, 5, 4) if way[1] > 0.72 else (n - 1,)): s.tips.append([*p[k], *unit(p[k] - p[k - 2]), 1.0 if deep < 2 else 0.8])


@nb.njit(parallel=True, fastmath=True, cache=False)
def grown(p, a, b, wa, wb, kind, run, frame, foot):
    """How far from the wood each spot is (all limbs melted into each other), and on which limb it is, how far along it, how far round."""
    n = p.shape[0]; m = a.shape[0]; out = np.empty(n, np.float32); own = np.empty(n, np.int32); al = np.empty(n, np.float32); ro = np.empty(n, np.float32)
    for i in nb.prange(n):
        x, y, z = p[i, 0], p[i, 1], p[i, 2]; best = 1e9; d = 9.0; who = 0; ba = 0.0; bo = 0.0
        for k in range(m):
            dx, dy, dz = b[k, 0] - a[k, 0], b[k, 1] - a[k, 1], b[k, 2] - a[k, 2]; ex, ey, ez = x - a[k, 0], y - a[k, 1], z - a[k, 2]; l = dx * dx + dy * dy + dz * dz; t = min(max((ex * dx + ey * dy + ez * dz) / l, 0.0), 1.0); w = wa[k] + (wb[k] - wa[k]) * t
            qx, qy, qz = ex - dx * t, ey - dy * t, ez - dz * t
            if kind[k] == 1: h = 0.62; far = np.sqrt(qx * qx + qz * qz + (qy * h) * (qy * h))        # (a root's higher than it's wide)
            else: far = np.sqrt(qx * qx + qy * qy + qz * qz)
            g = far - w
            if g < best: best = g; who = k; ba = run[k] + t * np.sqrt(l); bo = np.arctan2(qx * frame[k, 3] + qy * frame[k, 4] + qz * frame[k, 5], qx * frame[k, 0] + qy * frame[k, 1] + qz * frame[k, 2])
            if g < 1.4:
                soft = 0.10 + 0.42 * w; h = min(max(0.5 + 0.5 * (g - d) / soft, 0.0), 1.0); d = g * (1 - h) + d * h - soft * h * (1 - h)
        out[i] = d if d < 9.0 else best; own[i] = who; al[i] = ba; ro[i] = bo
    return out, own, al, ro


def laid(tree):
    A, B, WA, WB, K, RUN, F, LIMB = [], [], [], [], [], [], [], []
    for j, (p, w, kind) in enumerate(tree.limbs):
        run = 0.0; side = np.array([1.0, 0.1, 0.05])
        for i in range(len(p) - 1):
            d = unit(p[i + 1] - p[i]); side = unit(side - d * (side @ d)); up = np.cross(d, side); A.append(p[i]); B.append(p[i + 1]); WA.append(w[i]); WB.append(w[i + 1]); K.append(kind); RUN.append(run); F.append([*side, *up]); LIMB.append(j); run += np.linalg.norm(p[i + 1] - p[i])
    return [np.array(q, np.float64) for q in (A, B, WA, WB)] + [np.array(K, np.int32), np.array(RUN), np.array(F), np.array(LIMB, np.int32)]


def wood(p, T, S):
    d, own, al, ro = grown(p.astype(np.float64), *S[:7], 0.0); w = np.maximum(S[2][own], 0.05); thick = np.clip(w / 0.8, 0.0, 1.0)
    round_ = ro * np.maximum(w, 0.2); q = np.stack([np.cos(ro) * w * 2.2 + S[7][own] * 3.7, al * 0.42, np.sin(ro) * w * 2.2], 1).astype(np.float32); furrow = np.abs(noise(q, 1.25, 2, 7.0)); deep = np.abs(noise(q, 0.55, 2, 31.0)); lumps = noise(p.astype(np.float32), 0.55, 3, 13.0)
    d = d - thick * (0.16 * np.minimum(furrow * 2.2, 0.8) + 0.20 * np.minimum(deep * 2.0, 0.7) - 0.14) - 0.13 * lumps * (0.25 + 0.75 * thick)
    knots = noise(p.astype(np.float32), 0.42, 1, 77.0); d = d - 0.30 * smooth(0.42, 0.72, knots) * thick
    if T.hollow:                                                    # where a bough came off long ago, and it's rotted in: a lip that's grown round it, and dark behind
        y0, a, b = T.hollow; x, y, z = p.T; face = T.face; e = np.sqrt((x / a) ** 2 + ((y - y0) / b) ** 2 + 0.002); e = e * (1 + 0.10 * np.sin(np.arctan2(y - y0, x) * 3 + 1.0)); lip = np.exp(-((e - 1.22) / 0.20) ** 2) * smooth(-0.9, -0.1, z - face) * smooth(1.2, 0.4, z - face); d = d - 0.20 * lip
        inside = np.maximum((np.sqrt((x / (a * 0.92 + 0.10 * smooth(0, -0.6, z - face))) ** 2 + ((y - y0) / (b * 0.95)) ** 2 + (np.minimum(z - face + 0.15, 0) / 0.95) ** 2) - 1.0) * a, -9); d = np.maximum(d, -inside * 0.9 + 0.05 * lumps)
    if T.gate:                                                      # (and this one you can walk through)
        x, y, z = p.T; a, b = T.gate; g = np.maximum(np.abs(x) - a, 0); arch = np.where(y > b - a, np.hypot(x, y - (b - a)) - a, np.abs(x) - a) + 0.22 * lumps; d = np.maximum(d, np.where(np.abs(z) < 5.0, -arch, d))
    return d.astype(np.float32)


def face_of(T, S):
    y0 = T.hollow[0]; z = np.arange(5.0, -2.0, -0.03); q = np.stack([z * 0, z * 0 + y0, z], 1); d = grown(q, *S[:7], 0.0)[0]; k = np.flatnonzero(d < 0); return float(z[k[0]])


def keep(name, T, S, tiers, st=0.085, fn=None, box=None, gone=None, mossy=None, near=0.62):
    """[fn], [box], [gone], [mossy]: for what isn't a tree standing on the ground but is made of limbs all the same (sculpt_wonder.py): its own volume, how far it goes, which corners nobody'll see, how green."""
    lim = np.concatenate([q[0] for q in T.limbs]); lo = lim.min(0) - 1.0; hi = lim.max(0) + 1.0; lo[1] = -0.75; o = open(D + '/%s.bin' % name, 'wb'); t0 = time.time(); fn = fn or (lambda p: wood(p, T, S))
    if box is not None: lo, hi = np.array(box[0], float), np.array(box[1], float)
    vol = Vol(volume(fn, lo, hi, st, near, 5), lo, st); g = vol.v; g[0], g[-1], g[:, 0], g[:, -1], g[:, :, 0], g[:, :, -1] = 4, 4, 4, 4, 4, 4; v, f = vol.surface(); f = lone(f, len(v), 2000); v, f = tidy(v, f); hid = gone(v) if gone else v[:, 1] < -0.45; f = f[~hid[f].all(1)]; print('  ', name, len(f), 'as sculpted', round(time.time() - t0, 1), 's', flush=True)
    for many, agg in tiers:
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); i = lone(i, len(p), 30); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, (0.25, 0.6, 1.2, 2.4)); _, own, al, ro = grown(p.astype(np.float64), *S[:7], 0.0)
        # each triangle's bark is laid round one limb: where it goes over a seam, or on to another limb, its corners are its own
        limb = S[7][own]; which = limb[i[:, 0]]; corner = i.reshape(-1); lead = np.repeat(which, 3); seg0 = own[i[:, 0]]; ang = ro[corner].copy(); along = al[corner].copy(); other = limb[corner] != lead
        if other.any():
            c = np.flatnonzero(other); s0 = np.repeat(seg0, 3)[c]; q = p[corner[c]] - S[0][s0]; F = S[6][s0]; ang[c] = np.arctan2((q * F[:, 3:]).sum(1), (q * F[:, :3]).sum(1)); d = S[1][s0] - S[0][s0]; along[c] = S[5][s0] + (q * d).sum(1) / np.linalg.norm(d, axis=1)
        a3 = ang.reshape(-1, 3); a3 = np.where(a3 - a3[:, [0]] > np.pi, a3 - 2 * np.pi, a3); a3 = np.where(a3 - a3[:, [0]] < -np.pi, a3 + 2 * np.pi, a3); big = np.array([max(q[1][0], 0.08) for q in T.limbs]); round_ = np.maximum(1, np.round(big[which] * 2 * np.pi / 1.5)); u = (a3 / (2 * np.pi) * round_[:, None]).reshape(-1); w = along / 2.1
        key = np.stack([corner, np.round(u * 512).astype(int), np.round(w * 512).astype(int)], 1); uni, first, to = np.unique(key, axis=0, return_index=True, return_inverse=True); P, N, U, seen = p[uni[:, 0]], n[uni[:, 0]], np.stack([u[first], w[first]], 1), seen[uni[:, 0]]; i = to.reshape(-1, 3)
        w1 = noise(P.astype(np.float32), 0.45, 2, 19.0); w2 = noise(P.astype(np.float32), 1.6, 2, 29.0); low = smooth(6.5, 0.0, P[:, 1]); moss = np.clip(smooth(0.05, 0.75, N[:, 1] + 0.45 * w1 + 0.25 * w2) * (0.45 + 0.65 * low) + 0.75 * low * smooth(0.05, 0.5, w1 + 0.4 * w2 - 0.2 * N[:, 2]), 0, 1); inside = P[:, 0] * 0
        if mossy: moss, inside = mossy(P, N, moss)
        if T.hollow: y0, a, b = T.hollow; inside = smooth(1.05, 0.8, np.sqrt((P[:, 0] / a) ** 2 + ((P[:, 1] - y0) / b) ** 2)) * smooth(0.05, -0.12, P[:, 2] - T.face) * smooth(-2.2, -1.9, P[:, 2] - T.face)
        put(o, P.astype(np.float32), N.astype(np.float32), np.stack([moss, seen, inside, np.clip(P[:, 1] / T.tall, 0, 1)], 1).astype(np.float32), U.astype(np.float32), i.astype(np.int32)); print('     ', many, len(P), len(i), 'moss', moss.mean().round(2), 'open', seen.mean().round(2), flush=True)
    o.close(); json.dump({"tips": T.tips, "hang": T.hang, "tall": T.tall, "mid": list(T.mid), "hollow": [0, T.hollow[0], T.face, T.hollow[1], T.hollow[2]] if T.hollow else []}, open(D + '/%s.json' % name, 'w'), default=float); print(name, round(time.time() - t0, 1), 's', len(T.tips), 'tips', flush=True)


if __name__ == '__main__':
    for name in (sys.argv[2:] or list(TREES)):
        T = Tree(**TREES[name]); S = laid(T); T.face = face_of(T, S) if T.hollow else 0.0; keep(name, T, S, ((16000, 5.0), (5200, 6.0), (2600, 7.0)))
