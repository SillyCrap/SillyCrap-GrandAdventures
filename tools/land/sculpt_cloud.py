#!/usr/bin/env python3
"""The clouds round Bee-lantis (scripts/world/fun_clouds.gd): fat ones to bounce on, heaps for the sea of them, and a few that look like somebody you know.
    godot --headless --path . --script res://tools/land/sculpt_cloud.gd -- shapes DIR        (who they look like, as plain triangles)
    python3 tools/land/sculpt_cloud.py DIR
    godot --headless --path . --script res://tools/land/sculpt_cloud.gd -- keep DIR          (into assets/models/clouds)
A cloud is balls on balls on balls, run together: that's what makes a cauliflower of it. Every one is about 1 m in radius; the ones to stand on have their top at y = 0."""
import struct, sys, time
import numpy as np
from numba import njit, prange
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import fast_simplification


@njit(cache=True)
def pile(lo, st, n, c, r, sq, k):
    """How far every point of the grid is from the balls, run together (k: how softly). sq: how flat a ball is."""
    s = np.zeros((n[0], n[1], n[2]), np.float32)
    for b in range(len(r)):
        far = r[b] + 7 * k; a0 = [max(int((c[b, i] - far - lo[i]) / st), 0) for i in range(3)]; a1 = [min(int((c[b, i] + far - lo[i]) / st) + 2, n[i]) for i in range(3)]
        for x in range(a0[0], a1[0]):
            for y in range(a0[1], a1[1]):
                for z in range(a0[2], a1[2]):
                    dx = lo[0] + x * st - c[b, 0]; dy = (lo[1] + y * st - c[b, 1]) / sq[b]; dz = lo[2] + z * st - c[b, 2]
                    s[x, y, z] += np.exp(-(np.sqrt(dx * dx + dy * dy + dz * dz) - r[b]) / k)
    for x in range(n[0]):
        for y in range(n[1]):
            for z in range(n[2]): s[x, y, z] = -k * np.log(max(s[x, y, z], 1e-9))
    return s


def dots(rng, n):
    v = rng.normal(size=(n, 3)); return v / np.linalg.norm(v, axis=1, keepdims=True)


def bud(rng, c, r, sq, each, size, out, up=0.0):
    """Smaller balls all over the bigger ones, but only where they'd show. up: how much they'd sooner sit on top."""
    p, q = [], []
    for i in range(len(r)):
        d = dots(rng, each); d = d[d[:, 1] > rng.uniform(-1, 1, len(d)) - 1 + up] if up else d
        p.append(c[i] + d * r[i] * out * np.array([1, sq[i], 1])); q.append(r[i] * rng.uniform(*size, len(d)))
    p, q = np.concatenate(p), np.concatenate(q); keep = np.ones(len(p), bool)
    for i in range(len(r)): keep &= np.linalg.norm((p - c[i]) / [1, sq[i], 1], axis=1) > r[i] * 0.86
    return p[keep], q[keep]


def thin(p, q, share):
    """Not two in the same place."""
    order = np.argsort(-q); t = cKDTree(p); gone = np.zeros(len(p), bool); keep = []
    for i in order:
        if gone[i]: continue
        keep.append(i); gone[t.query_ball_point(p[i], q[i] * share)] = True
    return p[keep], q[keep]


def grow(rng, c, r, sq=None, buds=((14, (0.36, 0.56), 0.9), (12, (0.34, 0.5), 0.92)), k=0.018, up=0.0):
    sq = np.ones(len(r)) if sq is None else np.asarray(sq, float); C, R, Q = [c], [r], [sq]; a, b, s = c, r, sq
    for each, size, out in buds:
        a, b = bud(rng, a, b, s, each, size, out, up); a, b = thin(a, b, 0.62); s = np.ones(len(b)); C.append(a); R.append(b); Q.append(s)
    return np.concatenate(C), np.concatenate(R), np.concatenate(Q), k


def solid(balls, st, tris, flat=None, cut=None, least=()):
    c, r, sq, k = balls; lo = (c - r[:, None]).min(0) - 0.08; hi = (c + r[:, None]).max(0) + 0.08; n = np.ceil((hi - lo) / st).astype(int) + 1
    d = pile(lo, st, n, c, r, sq, k); gy = (lo[1] + np.arange(n[1]) * st)[None, :, None]
    if flat is not None:                                    # to stand on: nothing sticks up in the middle, and it's only a little lumpy
        x = (lo[0] + np.arange(n[0]) * st)[:, None, None]; z = (lo[2] + np.arange(n[2]) * st)[None, None, :]; far = np.sqrt(x * x + z * z)
        top = flat(x, z, far) + 0.018 * np.sin(x * 9 + 1) * np.sin(z * 8 + x * 3); e = (gy - top) * 0.8; h = np.clip(0.5 + 0.5 * (d - e) / 0.1, 0, 1); d = e * (1 - h) + d * h + 0.1 * h * (1 - h)
    if cut is not None: d = np.maximum(d, cut - gy)
    d[0] = d[-1] = 1; d[:, 0] = d[:, -1] = 1; d[:, :, 0] = d[:, :, -1] = 1
    v, f, _, _ = marching_cubes(d.astype(np.float32), 0.0); f = f[:, ::-1]
    # how shut in it is: how much cloud there is about, at two sizes
    full = (d < 0).astype(np.float32); near, wide = gaussian_filter(full, 0.05 / st), gaussian_filter(full, 0.16 / st)
    v, f = v.astype(np.float32), f.astype(np.int32)
    for _ in range(6):                                      # (it stops half way if it's asked for the lot at once)
        if len(f) > tris * 1.1: v, f = fast_simplification.simplify(v, f, target_count=max(tris, len(f) // 2), agg=6)
    g = np.gradient(gaussian_filter(d, 0.6))
    nrm = np.stack([map_coordinates(q, v.T, order=1) for q in g], 1); nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
    a = map_coordinates(near, v.T, order=1); b = map_coordinates(wide, v.T, order=1); shut = np.clip((a - 0.5) * 1.6 + (b - 0.42) * 1.3 + 0.25, 0, 1); p = lo + v * st
    n0 = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); wrong = (n0 * nrm[f].mean(1)).sum(1).mean() > 0       # (Godot's fronts go clockwise)
    if wrong: f = f[:, ::-1]
    return p.astype(np.float32), nrm.astype(np.float32), shut.astype(np.float32), f.astype(np.int32)


def pad(seed):
    rng = np.random.default_rng(seed); n = 9; a = np.arange(n) / n * 2 * np.pi + rng.uniform(-.18, .18, n); out = rng.uniform(.5, .64, n)
    c = np.stack([np.cos(a) * out, rng.uniform(-.42, -.3, n), np.sin(a) * out], 1); r = rng.uniform(.33, .43, n)
    m = 6; b = rng.uniform(0, 7) + np.arange(m) / m * 2 * np.pi; c2 = np.stack([np.cos(b) * .27, rng.uniform(-.74, -.6, m), np.sin(b) * .27], 1)
    c = np.concatenate([c, c2, [[0, -.4, 0], [rng.uniform(-.1, .1), -.92, rng.uniform(-.1, .1)]]]); r = np.concatenate([r, rng.uniform(.26, .36, m), [.42, .24]])
    return solid(grow(rng, c, r), .016, 9000, flat=lambda x, z, far: np.clip(far - .62, 0, 1) * .16)


def nine():
    """The big one: a seat with a back to it."""
    rng = np.random.default_rng(99); n = 22; a = np.arange(n) / n * 2 * np.pi; back = np.clip(-np.sin(a), 0, 1) ** .6; out = rng.uniform(.72, .8, n)
    c = np.stack([np.cos(a) * out, -.16 + .17 * back, np.sin(a) * out], 1); r = rng.uniform(.15, .19, n) + .07 * back
    m = 60; q = np.sqrt((np.arange(m) + .5) / m) * .74; b = np.arange(m) * 2.39996; c = np.concatenate([c, np.stack([np.cos(b) * q, -.165 + rng.uniform(-.02, .02, m), np.sin(b) * q], 1), np.stack([np.cos(b) * q * .8, -.34 + .16 * q + rng.uniform(-.06, .02, m), np.sin(b) * q * .8], 1)]); r = np.concatenate([r, rng.uniform(.15, .175, m), rng.uniform(.14, .2, m)])
    return solid(grow(rng, c, r, k=.012), .0125, 26000, flat=lambda x, z, far: np.where(z < 0, 1, 0) * np.clip(far - .54, 0, 1) * 3 + np.clip(far - .66, 0, 1) * .12)


def heap(seed):
    rng = np.random.default_rng(seed); n = 11; a = rng.uniform(0, 7, n); q = np.sqrt(rng.uniform(0, 1, n)) * .62
    c = np.stack([np.cos(a) * q, rng.uniform(-.2, .12, n) + .3 * (1 - q / .62), np.sin(a) * q], 1); r = rng.uniform(.3, .44, n)
    return solid(grow(rng, c, r, k=.022, buds=((13, (.36, .56), .9), (9, (.34, .5), .92)), up=.4), .022, 5200, cut=-.42)


def tower(seed):
    """One that's gone up and up: what stands round the city, and hides the cliffs."""
    rng = np.random.default_rng(seed); n = 26; h = np.linspace(0, 1, n) ** 1.15; a = rng.uniform(0, 7, n); lean = rng.uniform(-.25, .25, 2); wide = (1 - h) ** .7 * .62 + .05
    c = np.stack([np.cos(a) * wide * rng.uniform(.4, 1, n) + lean[0] * h, h * 1.5 - .15, np.sin(a) * wide * rng.uniform(.4, 1, n) + lean[1] * h], 1); r = rng.uniform(.27, .37, n) * (1 - .32 * h)
    return solid(grow(rng, c, r, k=.016, buds=((14, (.36, .56), .9), (9, (.34, .5), .92)), up=.25), .018, 14000, cut=-.35)


def alike(path, seed, fat):
    """Somebody, in cloud: the balls go where they are, as big as they're thick there."""
    import trimesh
    rng = np.random.default_rng(seed); t = np.fromfile(path, np.float32).reshape(-1, 3); m = trimesh.Trimesh(t, np.arange(len(t)).reshape(-1, 3), process=True); size = m.extents.max(); mid = m.bounds.mean(0); m.apply_translation(-mid); m.apply_scale(2 / size)
    from scipy.ndimage import distance_transform_edt, binary_fill_holes, binary_closing
    g = m.voxelized(.02).fill(); full = np.pad(g.matrix, 4); full = binary_fill_holes(binary_closing(full, iterations=2)); deep = distance_transform_edt(full) * .02; at = g.translation - .08
    i = np.argwhere(deep > .014); w = deep[tuple(i.T)]; p = at + i * .02; order = np.argsort(-w + rng.uniform(0, .012, len(w))); t = cKDTree(p); gone = np.zeros(len(p), bool); c, r = [], []
    for j in order:
        if gone[j]: continue
        c.append(p[j]); r.append(max(w[j] * 1.02 + fat, .034)); gone[t.query_ball_point(p[j], max(w[j] * .7, .03))] = True
    c, r = np.array(c), np.array(r); print(path, len(r), 'balls')
    v, n, shut, f = solid(grow(rng, c, r, k=.009, buds=((9, (.34, .5), .84),)), .0125, 15000)
    # which bones move it: what holds the nearest bit of whoever it is, evened out a little
    held = np.fromfile(path.replace('.tris', '.held'), np.float32).reshape(-1, 11); near = cKDTree((held[:, :3] - mid) * 2 / size)
    def bones(q):
        d, j = near.query(q, k=14); w = np.exp(-(d - d[:, :1]) / .03)[:, :, None] * held[j, 7:11]; b = held[j, 3:7].astype(int); many = int(held[:, 3:7].max()) + 1; all_ = np.zeros((len(q), many), np.float32)
        np.add.at(all_, (np.repeat(np.arange(len(q)), b[0].size), b.reshape(-1)), w.reshape(-1)); top = np.argsort(-all_, 1)[:, :4]; w = np.take_along_axis(all_, top, 1); return top.astype(np.int32), (w / w.sum(1, keepdims=True)).astype(np.float32)
    # and the wisps: spread evenly over it, as big as it's thick there
    order = rng.permutation(len(v)); t = cKDTree(v); gone = np.zeros(len(v), bool); pick = []; thick = r[cKDTree(c).query(v)[1]]; big = np.clip(.045 + .50 * thick, .055, .17)
    for j in order:
        if gone[j]: continue
        pick.append(j); gone[t.query_ball_point(v[j], big[j] * .62)] = True
    b, w = bones(v); pick = np.array(pick); wisps = np.concatenate([v[pick], n[pick], big[pick, None], rng.uniform(0, 1, (len(pick), 1)), b[pick], w[pick]], 1).astype(np.float32); print(path, len(pick), 'wisps')
    return v, n, shut, f, np.array([*mid, size / 2], np.float32), b, w, wisps


if __name__ == '__main__':
    to = sys.argv[1] + '/'; only = sys.argv[2:]
    todo = {'pad_1': lambda: pad(3), 'pad_2': lambda: pad(8), 'pad_3': lambda: pad(21), 'nine': nine, 'heap_1': lambda: heap(1), 'heap_2': lambda: heap(5), 'heap_3': lambda: heap(12), 'tower_1': lambda: tower(2), 'tower_2': lambda: tower(9), 'tower_3': lambda: tower(17)}
    for i, who in enumerate(['stiffles', 'larry', 'ralph', 'dolphin', 'carl', 'belton', 'alf', 'casey', 'cheeks', 'walter', 'ram', 'gomez', 'cat_frantic']): todo[who] = lambda who=who, i=i: alike(to + who + '.tris', 40 + i, .006)
    for name, make in todo.items():
        if only and name not in only: continue
        t0 = time.time(); got = make(); p, n, a, f = got[:4]
        with open(to + name + '.cloud', 'wb') as o:
            for q in got: b = q.tobytes(); o.write(struct.pack('<I', len(b))); o.write(b)
        print(name, len(f), 'triangles', np.round(p.min(0), 2), np.round(p.max(0), 2), 'shut in %.2f' % a.mean(), '%.1f s' % (time.time() - t0), flush=True)
