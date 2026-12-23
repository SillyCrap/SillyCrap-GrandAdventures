#!/usr/bin/env python3
"""What the Queen's court is made of (scripts/world/queen_court.gd), and who it stands on:
the sleeping turtle, smoothed (the model's ten thousand triangles are too few for somebody twenty metres long), the old patchwork quilt over his belly, the throne of run-down wax, and its cushion.
    python3 tools/land/sculpt_court.py out.bin [picture.png]      then      godot --headless --path . --script res://tools/land/sculpt_court.gd -- out.bin
Everything but the turtle is in metres. The quilt's lies in the cave's own (queen_cave.gd); the throne and the cushion have (0, 0, 0) where the seat stands on the belly, looking along +z."""
import json, struct, sys, time
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt, minimum_filter1d, gaussian_filter1d
from skimage.measure import marching_cubes
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import fast_simplification
import cloth
from sculpt_hive import noise, blocks, smooth, put, tidy, normals

GLB = 'assets/models/props/turtle_rigged.glb'
SIZE, AT = np.array([12.6, 10.5, 12.6]), np.array([0, -1.05, -4.0])       # queen_cave.gd TURTLE_SIZE, TURTLE; and he's turned an eighth
MID = np.array([-2.0, -6.2])                                              # the middle of the quilt
CELL, HALF = 0.2, 48                                                      # its patches start and end on a grid of this; the map of them is 2 * HALF each way


def glb():
    f = open(GLB, 'rb').read(); n = struct.unpack('<I', f[12:16])[0]; j = json.loads(f[20:20 + n]); b = f[28 + n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); t = {5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
        return np.frombuffer(b, t, a['count'] * c, o).reshape(-1, c)
    p = j['meshes'][0]['primitives'][0]; at = p['attributes']; w = acc(at['WEIGHTS_0']).astype(float); return acc(at['POSITION']).astype(float), acc(at['TEXCOORD_0']).astype(float), acc(at['JOINTS_0']).astype(int), w / w.sum(1, keepdims=True), acc(p['indices']).reshape(-1, 3).astype(int)


def in_cave(p):
    q = p * SIZE; c = np.cos(np.pi / 4); return np.stack([c * q[:, 0] + c * q[:, 2], q[:, 1], -c * q[:, 0] + c * q[:, 2]], 1) + AT


def welded_normals(p, t):
    q, i = np.unique(np.round(p, 5), axis=0, return_inverse=True); i = i.ravel(); return normals(q, i[t])[i]


# ------------------------------------------------------------------ the turtle

def turtle(n=3):
    """Every triangle bent to fit how its corners lie (PN triangles), cut in n * n; then what the bending can't know: cloth that's slept in, hide with lumps in it."""
    p, uv, j, w, t = glb(); m = p * SIZE; nn = welded_normals(m, t); a, b, c = (m[t[:, k]] for k in range(3)); na, nb, nc = (nn[t[:, k]] for k in range(3))
    def pull(x, y, nx): return (2 * x + y - ((y - x) * nx).sum(1, keepdims=True) * nx) / 3
    e = [pull(a, b, na), pull(b, a, nb), pull(b, c, nb), pull(c, b, nc), pull(c, a, nc), pull(a, c, na)]; mid = sum(e) / 6; mid = mid + (mid - (a + b + c) / 3) / 2
    P, U, J, W, F = [], [], [], [], []; index = {}; k = 0; bones = np.zeros((len(p), 17))
    for q in range(4): np.add.at(bones, (np.arange(len(p)), j[:, q]), w[:, q])
    for x in range(n + 1):
        for y in range(n + 1 - x):
            u, v = x / n, y / n; o = 1 - u - v; index[(x, y)] = k; k += 1
            P.append(a * o ** 3 + b * u ** 3 + c * v ** 3 + 3 * (e[0] * o * o * u + e[1] * o * u * u + e[2] * u * u * v + e[3] * u * v * v + e[4] * v * v * o + e[5] * v * o * o) + 6 * mid * o * u * v)
            U.append(uv[t[:, 0]] * o + uv[t[:, 1]] * u + uv[t[:, 2]] * v); W.append(bones[t[:, 0]] * o + bones[t[:, 1]] * u + bones[t[:, 2]] * v)
    P, U, W = (np.stack(q, 1).reshape(len(t) * k, -1) for q in (P, U, W)); F = []
    for x in range(n):
        for y in range(n - x):
            F.append([index[(x, y)], index[(x + 1, y)], index[(x, y + 1)]])
            if x + y < n - 1: F.append([index[(x + 1, y)], index[(x + 1, y + 1)], index[(x, y + 1)]])
    F = (np.array(F)[None] + (np.arange(len(t)) * k)[:, None, None]).reshape(-1, 3)
    _, first, to = np.unique(np.round(np.concatenate([P / SIZE, U], 1), 5), axis=0, return_index=True, return_inverse=True); to = to.ravel(); P, U, W = P[first], U[first], W[first]; F = to[F]; F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 2] != F[:, 0])]
    from PIL import Image
    sheet = np.array(Image.open('assets/models/props/turtle_surface_response.png').convert('RGBA')).astype(np.float32) / 255; sheet = gaussian_filter(sheet, (4, 4, 0)); s = np.stack([map_coordinates(sheet[..., q], [U[:, 1] * 1023, U[:, 0] * 1023], order=1, mode='nearest') for q in range(3)], 1)
    N = welded_normals(P, F); cloth = np.clip(s[:, 1] * 1.6, 0, 1); hide = np.clip(1 - s.sum(1) * 1.4, 0, 1); ridge = 1 - np.abs(noise(P * [1, 0.45, 1], 0.9, 2, 3.0)) * 2.4
    P = P + N * (cloth * (0.055 * np.clip(ridge, -0.4, 1) + 0.03 * noise(P, 2.3, 2, 31.0)) + hide * 0.03 * noise(P, 1.6, 3, 9.0) + 0.012 * noise(P, 3.0, 2, 77.0))[:, None]; N = welded_normals(P, F)
    # how hollow it is there: dirt lies in it
    q, i = np.unique(np.round(P, 4), axis=0, return_inverse=True); i = i.ravel(); f = i[F]; tot = np.zeros((len(q), 3)); many = np.zeros(len(q))
    for x, y in ((0, 1), (1, 2), (2, 0), (1, 0), (2, 1), (0, 2)): np.add.at(tot, f[:, x], q[f[:, y]]); np.add.at(many, f[:, x], 1)
    lap = tot / np.maximum(many, 1)[:, None] - q; hollow = (lap[i] * N).sum(1); hollow = np.clip(0.5 + hollow * 7.0, 0, 1)
    W[(W[:, 0] > 0.88 * W.sum(1)) | (W.sum(1) < 1e-6)] = np.eye(17)[0]                 # (as good as all shell: all shell, that never moves)
    top = np.argsort(-W, axis=1)[:, :4]; ww = np.take_along_axis(W, top, 1); ww /= ww.sum(1, keepdims=True); back = N * SIZE; back /= np.maximum(np.linalg.norm(back, axis=1, keepdims=True), 1e-9)
    return P / SIZE, back, U, top.astype(np.int32), ww, hollow, P, F


# ------------------------------------------------------------------ the quilt

def from_above(p, t, st, x0, z0, n):
    h = np.full((n, n), -9.0)
    for a, b, c in p[t]:
        lo = np.maximum(np.floor((np.minimum(np.minimum(a, b), c)[[0, 2]] - [x0, z0]) / st).astype(int), 0); hi = np.minimum(np.ceil((np.maximum(np.maximum(a, b), c)[[0, 2]] - [x0, z0]) / st).astype(int) + 1, n)
        d = (b[0] - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (b[2] - a[2])
        if abs(d) < 1e-9 or (hi <= lo).any(): continue
        x, z = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]), indexing='ij'); px = x * st + x0; pz = z * st + z0
        u = ((px - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (pz - a[2])) / d; v = ((b[0] - a[0]) * (pz - a[2]) - (px - a[0]) * (b[2] - a[2])) / d; ok = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6)
        y = a[1] + u * (b[1] - a[1]) + v * (c[1] - a[1]); h[x[ok], z[ok]] = np.maximum(h[x[ok], z[ok]], y[ok])
    return h


def patches(r):
    """Cut up and sewn back together: for every square of the grid, where its patch starts, how big that is, what it's made of."""
    out = np.zeros((2 * HALF, 2 * HALF, 4), np.uint8); middle = np.zeros((2 * HALF, 2 * HALF, 2)); taken = np.zeros((2 * HALF, 2 * HALF), bool); last = []
    for y in range(2 * HALF):
        for x in range(2 * HALF):
            if taken[y, x]: continue
            w = h = 0
            for _ in range(12):
                ww, hh = r.choice([2, 3, 3, 4, 4, 5, 6]), r.choice([2, 3, 3, 4, 4, 5])
                if x + ww <= 2 * HALF and y + hh <= 2 * HALF and not taken[y:y + hh, x:x + ww].any(): w, h = ww, hh; break
            if w == 0:
                w = 1
                while w < 4 and x + w < 2 * HALF and not taken[y, x + w]: w += 1
                h = 1
                while h < 4 and y + h < 2 * HALF and not taken[y + h, x:x + w].any(): h += 1
            taken[y:y + h, x:x + w] = True; near = set(out[max(y - 1, 0), max(x - 1, 0):x + w + 1, 2].tolist() + out[max(y - 1, 0):y + h + 1, max(x - 1, 0), 2].tolist())
            tint = r.choice([k for k in range(10) if k + 1 not in near] or [0], p=None); what = r.choice(12, p=np.array([5, 3, 2.6, 1.6, 2.4, 2.0, 2.0, 2.2, 1.6, 1.6, 1.2, 1.4]) / 26.6)
            for yy in range(h):
                for xx in range(w): out[y + yy, x + xx] = (xx + 16 * yy, w + 16 * h, tint + 1, what + 16 * r.integers(1) + 16 * ((x * 7 + y * 13) % 16)); middle[y + yy, x + xx] = (x + w / 2, y + h / 2)
    return out, (middle - HALF) * CELL


def quilt(P, W, F, r):
    st, x0, z0, n = 0.1, -14.0, -18.0, 280; own = W[F].mean(1); belly = from_above(P, F[own > 0.6], st, x0, z0, n); limbs = from_above(P, F[own <= 0.6], st, x0, z0, n)
    X, Z = np.meshgrid(np.arange(n) * st + x0, np.arange(n) * st + z0, indexing='ij'); far = np.hypot(X - MID[0], Z - MID[1])
    # it's pulled tight over whatever's under it: never steeper than this, less so the nearer the edge
    steep = 0.24 + 2.6 * smooth(6.0, 7.6, far); g = np.where(belly > 2.0, belly, -9.0) + 0.05
    for _ in range(170):
        q = np.pad(g, 1, mode='edge'); best = g
        for dx, dz in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)): best = np.maximum(best, q[1 + dx:n + 1 + dx, 1 + dz:n + 1 + dz] - steep * st * np.hypot(dx, dz))
        g = best
    soft = gaussian_filter(g, 3.0); g = np.where(far < 7.0, np.maximum(soft, belly + 0.045), soft); g = np.maximum(gaussian_filter(g, 1.2), np.where(far < 7.0, belly + 0.03, -9))
    # out from the middle along every bearing, measured along the cloth
    A, step = 720, 0.05; ang = np.arange(A) * 2 * np.pi / A; rr = np.arange(0, 10.5, step); px = MID[0] + np.cos(ang)[:, None] * rr; pz = MID[1] + np.sin(ang)[:, None] * rr
    def pick(h, x, z, order=1): return map_coordinates(h, [(x - x0) / st, (z - z0) / st], order=order, mode='nearest')
    y = pick(g, px, pz); s = np.concatenate([np.zeros((A, 1)), np.cumsum(np.hypot(step, np.diff(y, axis=1)), 1)], 1)
    hit = pick(limbs, px, pz) > y - 0.25; hit |= y < 3.2; hit[:, :60] = False; first = np.where(hit.any(1), hit.argmax(1), len(rr) - 1); most = s[np.arange(A), first] - 0.25
    most = minimum_filter1d(most, 21, mode='wrap'); most = gaussian_filter1d(most, 9, mode='wrap'); most = np.minimum(most, 9.1 + 0.5 * np.sin(ang * 3 + 1.0) + 0.3 * np.sin(ang * 7))
    sheet, middle = patches(r); fine = 0.1; m = int(HALF * CELL / fine); u, v = np.meshgrid(np.arange(-m, m + 1) * fine, np.arange(-m, m + 1) * fine, indexing='ij'); a = np.arctan2(v, u) % (2 * np.pi); d = np.hypot(u, v)
    ka = a * A / (2 * np.pi); i0 = np.floor(ka).astype(int) % A; i1 = (i0 + 1) % A; fr = ka - np.floor(ka); reach = np.zeros(u.shape)
    for i in range(A):
        for idx, w in ((i0, 1 - fr), (i1, fr)): k = idx == i; reach[k] += np.interp(d[k], s[i], rr) * w[k]
    x, z = MID[0] + np.cos(a) * reach, MID[1] + np.sin(a) * reach; y = pick(g, x, z); p = np.stack([x, y, z], -1); nn = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0)); nn /= np.maximum(np.linalg.norm(nn, axis=-1, keepdims=True), 1e-9); nn *= np.sign(nn[..., 1:2])
    # cut to its patches; then let go of: it lies on his belly, catches on his straps, hangs off his sides and bunches up against his legs
    c = np.stack([u, v], -1)[:-1, :-1] + fine / 2; k = np.clip(np.floor(c / CELL).astype(int) + HALF, 0, 2 * HALF - 1); heart = middle[k[..., 1], k[..., 0]]; ha = (np.arctan2(heart[..., 1], heart[..., 0]) % (2 * np.pi)) * A / (2 * np.pi); keep = np.hypot(heart[..., 0], heart[..., 1]) < most[ha.astype(int) % A] - 0.30
    there = np.zeros(u.shape, bool); there[:-1, :-1] |= keep; there[1:, :-1] |= keep; there[:-1, 1:] |= keep; there[1:, 1:] |= keep
    lo = np.array([x0, 1.0, z0]); tall = 105; body = np.maximum(gaussian_filter(np.maximum(belly, -1), 0.6), limbs); ys = lo[1] + np.arange(tall) * st; full = ys[None, :, None] < body[:, None, :]; sd = (distance_transform_edt(~full) - distance_transform_edt(full)) * st
    at_, pairs, rest, give = cloth.sheet(there, u, fine, slack=1.035, bend=5e-6); start = (p + nn * 0.10 + 0.03 * noise(np.stack([u, v, u * 0], -1).reshape(-1, 3), 0.8, 2, 90.0).reshape(u.shape)[..., None] * nn)[there]
    lain = cloth.drop(start, np.ones(len(start)), pairs, rest, give, sd, lo, st, thick=0.05, grip=1.5, steps=1500, dt=1 / 200, damp=0.992); print('  the quilt came down by', np.abs(lain - start).max().round(2), 'at most', np.linalg.norm(lain - start, axis=1).mean().round(3), 'on average', flush=True)
    p = p.copy(); p[there] = lain
    for q in range(1): p2 = p.copy(); w = there[1:-1, 1:-1] & there[:-2, 1:-1] & there[2:, 1:-1] & there[1:-1, :-2] & there[1:-1, 2:]; p2[1:-1, 1:-1][w] = (p[1:-1, 1:-1] * 0.5 + (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) * 0.125)[w]; p = p2
    nn = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0)); nn /= np.maximum(np.linalg.norm(nn, axis=-1, keepdims=True), 1e-9); nn = nn if nn[there][:, 1].mean() > 0 else -nn
    cell = np.clip(np.floor(np.stack([u, v], -1) / CELL).astype(int) + HALF, 0, 2 * HALF - 1); own = sheet[cell[..., 1], cell[..., 0]].astype(int); size = np.stack([own[..., 1] % 16, own[..., 1] // 16], -1) * CELL; inside = (np.stack([u, v], -1) / CELL + HALF - cell + np.stack([own[..., 0] % 16, own[..., 0] // 16], -1)) * CELL
    edge = np.minimum(inside, size - inside).min(-1); puff = 0.034 * (1 - np.exp(-edge / 0.10))
    p = p + nn * puff[..., None]
    at_ = np.arange(u.size).reshape(u.shape); q = np.argwhere(keep); i, j = q.T; f = np.concatenate([np.stack([at_[i, j], at_[i + 1, j], at_[i, j + 1]], 1), np.stack([at_[i + 1, j], at_[i + 1, j + 1], at_[i, j + 1]], 1)])
    v3 = p.reshape(-1, 3); tex = np.stack([u, v], -1).reshape(-1, 2); used = np.unique(f); to = np.zeros(len(v3), int); to[used] = np.arange(len(used)); f = to[f]; v3 = v3[used]; tex = tex[used]; n3 = normals(v3, f)
    if n3[:, 1].mean() < 0: n3 = -n3
    else: f = f[:, [0, 2, 1]]
    hem = np.zeros(u.shape); inn = np.zeros((u.shape[0] + 1, u.shape[1] + 1), bool); inn[1:-1, 1:-1] = keep; whole = inn[:-1, :-1] & inn[1:, :-1] & inn[:-1, 1:] & inn[1:, 1:]; hem = np.clip(distance_transform_edt(whole) * fine, 0, 1).reshape(-1)[used]
    # to stand on: every third row of it
    k = 3; i, j = np.meshgrid(np.arange(0, 2 * m - k + 1, k), np.arange(0, 2 * m - k + 1, k), indexing='ij'); i, j = i.ravel(), j.ravel(); ok = keep[np.minimum(i + 1, 2 * m - 1), np.minimum(j + 1, 2 * m - 1)] & (d[i, j] < 8.4); i, j = i[ok], j[ok]; full_ = p.reshape(-1, 3)
    solid = np.concatenate([np.stack([at_[i, j], at_[i, j + k], at_[i + k, j]], 1), np.stack([at_[i + k, j], at_[i, j + k], at_[i + k, j + k]], 1)]); return v3, n3, tex, hem, f, sheet, full_[solid].reshape(-1, 3)


# ------------------------------------------------------------------ the throne: old wax that's run down over itself for a hundred years

def wax(p, runs):
    x, y, z = p.T; a = np.arctan2(x, z + 0.1); far = np.hypot(x, (z + 0.1) / 0.92); n1 = noise(p, 1.1, 3, 4.0); lobes = 0.10 * np.sin(a * 5 + 1.3) + 0.06 * np.sin(a * 11 + 0.4) + 0.05 * n1; out = np.full(len(p), 9.0)
    def melt(d, e, k): h = np.clip(0.5 + 0.5 * (e - d) / k, 0, 1); return e * (1 - h) + d * h - k * h * (1 - h)
    for (rad, top, foot) in ((1.86, 0.50, 0.34), (1.42, 0.80, 0.24)):                                                # two steps of it, spreading at the foot
        side = far - rad - lobes - foot * np.exp(-np.maximum(y + 0.15, 0) * 5.0) + 0.05 * np.sin(y * 21 + 3 * n1); d = np.maximum(side, y - top - 0.03 * n1); e = np.maximum(side + 0.10, 0) ** 2 + np.maximum(y - top + 0.10 - 0.03 * n1, 0) ** 2; out = melt(out, np.where((side > -0.10) & (y > top - 0.10), np.sqrt(e) - 0.10, d), 0.10)
    # where she sits: a bowl worn in it, with a rim that's curled over at the arms
    seat = np.sqrt((x / 1.16) ** 2 + ((z - 0.16) / 0.98) ** 2); wall = np.abs(seat - 1.0) * 1.05 - 0.14; rise = 0.80 + 0.46 * smooth(0.75, -0.30, z) + 0.10 * smooth(0.7, 1.05, np.abs(x)); arm = np.where(y > rise, np.hypot(np.maximum(wall, 0), y - rise) - 0.02 + 0.6 * np.minimum(wall, 0), wall) + 0.02 * n1; arm = np.where((z > 0.72), 9.0, arm); out = melt(out, np.maximum(arm, 0.3 - y), 0.09)
    for sx in (-1, 1): cx, cy, cz = sx * 1.10, 1.02, 0.74; q = np.sqrt((x - cx) ** 2 * 1.2 + (y - cy) ** 2 + (z - cz) ** 2); curl = q - 0.23 - 0.018 * np.sin(np.arctan2(y - cy, z - cz) * 2 + q * 40); out = melt(out, curl, 0.10)
    out = np.maximum(out, -(np.sqrt((x / 1.0) ** 2 + ((z - 0.20) / 0.84) ** 2 + ((y - 1.18) / 0.44) ** 2) - 1) * 0.42)
    # what ran over the edge and set on the way down
    for (ang, rad, top, long, fat, sway) in runs:
        cx, cz = np.sin(ang), np.cos(ang); near = ((x - cx * rad) ** 2 + (z + 0.1 - cz * rad * 0.92) ** 2) < 0.36 ** 2
        if not near.any(): continue
        t = np.clip((top - y[near]) / long, 0, 1); hang = rad + 0.10 * (np.sin(ang * 5 + 1.3)) + 0.06 * np.sin(ang * 11 + 0.4) + 0.02 + 0.05 * np.minimum(t * 4, 1); w = fat * (1.15 - 0.55 * t + 0.75 * np.exp(-((t - 0.93) / 0.09) ** 2)); ax = cx * hang + sway * t * cz; az = cz * hang * 0.92 - 0.1 - sway * t * cx
        d = np.sqrt((x[near] - ax) ** 2 + (z[near] - az) ** 2 + np.maximum(np.maximum(y[near] - top, top - long - y[near]), 0) ** 2) - w; out[near] = melt(out[near], d, 0.05)
    # comb, where it's broken open: cells let into the front and the sides of it
    cell = 0.155; round_ = a * 1.62; row = y / (cell * 0.866); col = round_ / cell - 0.5 * (np.floor(row) % 2); best = np.full(len(p), 9.0); pit = np.zeros(len(p))
    for dr in (-1, 0, 1):
        for dc in (-1, 0, 1):
            rj = np.floor(row) + dr; cj = np.floor(round_ / cell - 0.5 * (rj % 2)) + dc; hx = (cj + 0.5 + 0.5 * (rj % 2)) * cell; hy = (rj + 0.5) * cell * 0.866; ex, ey = np.abs(round_ - hx), np.abs(y - hy); hexed = np.maximum(ex * 0.5 + ey * 0.866, ex) - cell * 0.40; own = noise(np.stack([hx * 0.8, hy * 1.1, hx * 0], 1), 1.0, 2, 60.0)
            take = (hexed < best); best = np.where(take, hexed, best); pit = np.where(take, own, pit)
    much = smooth(0.05, 0.30, pit) * smooth(0.02, 0.10, y) * smooth(0.60, 0.50, y) * smooth(0.6, 0.2, -np.cos(a)); hole = np.maximum(best, (0.24 * much - (1.86 + lobes + 0.10 - far))); shell = np.maximum(best, 1.86 + lobes - 0.16 - far); out = np.maximum(out, np.where(much > 0.05, -hole * 1.0, -9.0)); out = np.minimum(out, 9.0)
    return out + 0.012 * noise(p, 5.0, 2, 20.0) + 0.006 * np.sin(y * 60 + 6 * n1) * smooth(0.02, 0.2, y)


def throne(r):
    runs = [(ang, 1.86 if q else 1.42, 0.47 if q else 0.77, r.uniform(0.16, 0.44 if q else 0.30), r.uniform(0.030, 0.060), r.uniform(-0.03, 0.03)) for q in (0, 1) for ang in np.arange(0, 2 * np.pi, 0.17 if q else 0.24) + r.uniform(-0.06, 0.06, len(np.arange(0, 2 * np.pi, 0.17 if q else 0.24)))]
    st = 0.022; lo, hi = np.array([-2.5, -0.62, -2.5]), np.array([2.5, 1.62, 2.4]); n = np.round((hi - lo) / st).astype(int) + 1; ax = [lo[k] + np.arange(n[k]) * st for k in range(3)]; p = np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3).astype(np.float32)
    vol = np.concatenate([wax(q, runs) for q in np.array_split(p, 24)]).reshape(n); vol[:, 0] = vol[0] = vol[-1] = vol[:, :, 0] = vol[:, :, -1] = 1; v, f, _, _ = marching_cubes(vol.astype(np.float32), 0.0, spacing=(st,) * 3); v = v + lo; keep = v[f][:, :, 1].min(1) > -0.58; v, f = tidy(v, f[keep])
    v, f = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=46000, agg=5.0); nn = normals(v, f); nn = -nn if (nn[:, 1] * (v[:, 1] > 0.7)).sum() < 0 else nn; a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; flip = ((np.cross(b - a, c - a) * nn[f].mean(1)).sum(1) > 0).mean() > 0.5; f = f[:, [0, 2, 1]] if flip else f
    def look(q): return map_coordinates(vol, ((q - lo) / st).T, order=1, mode='nearest')
    thin = np.clip(1 - sum(np.clip(-look(v - nn * d) / d, 0, 1) for d in (0.06, 0.14)) / 2, 0, 1); open_ = np.mean([np.clip(look(v + nn * d) / d, 0, 1) for d in (0.05, 0.12, 0.25)], 0); lie = smooth(0.72, 0.95, nn[:, 1]); return v, nn, np.stack([thin, open_, lie, np.ones(len(v))], 1), f


def cushion():
    """Velvet, stuffed with too much, with buttons pulled in; a cord round the seam. Two surfaces: the velvet, the cord."""
    n = 64; u = np.linspace(-1, 1, n + 1); X, Z = np.meshgrid(u, u, indexing='ij'); sq = (np.abs(X) ** 3.4 + np.abs(Z) ** 3.4) ** (1 / 3.4); m = np.maximum(np.abs(X), np.abs(Z)); s = np.where(sq > 1e-6, m / np.maximum(sq, 1e-6), 1.0); x, z = X * s * 0.93, Z * s * 0.80; dome = np.sqrt(np.clip(1 - m ** 2.6, 0, 1)); pull = np.zeros(X.shape)
    for bx, bz in ((0, 0), (-0.46, -0.40), (0.46, -0.40), (-0.46, 0.40), (0.46, 0.40)): d = np.hypot(X - bx, Z - bz); pull += 0.62 * np.exp(-(d / 0.085) ** 1.3) + 0.16 * np.exp(-(d / 0.30) ** 2) + 0.05 * np.exp(-d / 0.3) * np.cos(np.arctan2(Z - bz, X - bx) * 6) * smooth(0.02, 0.12, d)
    crease = 0.03 * np.sin(np.arctan2(Z, X) * 22 + 2 * np.sin(X * 5)) * smooth(0.55, 0.98, m) * (m < 0.999); top = 0.205 * dome * (1 - np.clip(pull, 0, 0.85)) + crease * dome; low = -0.15 * dome; out = []
    for h, side in ((top, 1), (low, -1)):
        y = h - 0.05 * np.exp(-((X * 0.9) ** 2 + (Z - 0.1) ** 2) * 2.2) * (side > 0); v = np.stack([x, y, z], -1).reshape(-1, 3); i, j = np.meshgrid(np.arange(n), np.arange(n), indexing='ij'); i, j = i.ravel(), j.ravel(); k = lambda a, b: a * (n + 1) + b; f = np.concatenate([np.stack([k(i, j), k(i + 1, j), k(i, j + 1)], 1), np.stack([k(i + 1, j), k(i + 1, j + 1), k(i, j + 1)], 1)])
        nn = normals(v, f); nn = nn if (nn[:, 1].mean() > 0) == (side > 0) else -nn; a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; f = f[:, [0, 2, 1]] if ((np.cross(b - a, c - a) * nn[f].mean(1)).sum(1) > 0).mean() > 0.5 else f; out.append((v, nn, np.stack([x, z], -1).reshape(-1, 2), f))
    v = np.concatenate([out[0][0], out[1][0]]); nn = np.concatenate([out[0][1], out[1][1]]); tex = np.concatenate([out[0][2], out[1][2]]); f = np.concatenate([out[0][3], out[1][3] + len(out[0][0])]); rim = [(np.cos(t) * np.abs(np.cos(t)) ** (2 / 3.4 - 1) * 0.93 if abs(np.cos(t)) > 1e-6 else 0.0, np.sin(t) * np.abs(np.sin(t)) ** (2 / 3.4 - 1) * 0.80 if abs(np.sin(t)) > 1e-6 else 0.0) for t in np.linspace(0, 2 * np.pi, 121)]
    return v, nn, tex, f, np.array([(a, 0.005 + 0.004 * np.sin(k * 0.7), b) for k, (a, b) in enumerate(rim)], np.float32)


def main():
    t0 = time.time(); r = np.random.default_rng(11); o = open(sys.argv[1], 'wb'); P, N, U, J, W, hollow, metres, F = turtle(); print('turtle', len(P), len(F), round(time.time() - t0, 1), 's', flush=True)
    shell = (W * (J == 0)).sum(1); v, n, tex, hem, f, sheet, solid = quilt(in_cave(P), shell, F, r); print('quilt', len(v), len(f), 'to stand on', len(solid) // 3, v.min(0).round(1), v.max(0).round(1), round(time.time() - t0, 1), 's', flush=True)
    # what the quilt's lying on gives a little, so that none of him comes through it; and what's well under it nobody'll ever see
    q = in_cave(P); st, x0, z0, m = 0.05, -14.0, -18.0, 560
    def under(least): h = from_above(v, f[hem[f].min(1) > least], st, x0, z0, m); i = np.clip(np.round((q[:, [0, 2]] - [x0, z0]) / st).astype(int), 0, m - 1); return h[i[:, 0], i[:, 1]]
    h = under(0.12); low = np.where((h > 0) & (q[:, 1] > h - 1.2), np.minimum(q[:, 1], h - 0.13), q[:, 1]); P = P.copy(); P[:, 1] += (low - q[:, 1]) / SIZE[1]; h = under(0.55); hid = (h > 0) & (q[:, 1] > h - 1.2); F = F[~hid[F].all(1)]
    used = np.unique(F); to = np.zeros(len(P), int); to[used] = np.arange(len(used)); F = to[F]; P, N, U, J, W, hollow, metres = (k[used] for k in (P, N, U, J, W, hollow, metres)); print('of the turtle that leaves', len(P), len(F))
    put(o, P.astype(np.float32), N.astype(np.float32), U.astype(np.float32), J, W.astype(np.float32), hollow.astype(np.float32), metres.astype(np.float32), F.astype(np.int32))
    put(o, v.astype(np.float32), n.astype(np.float32), tex.astype(np.float32), hem.astype(np.float32), f.astype(np.int32), sheet, solid.astype(np.float32))
    v, n, c, f = throne(r); print('throne', len(v), len(f), round(time.time() - t0, 1), 's', flush=True); put(o, v.astype(np.float32), n.astype(np.float32), c.astype(np.float32), f.astype(np.int32))
    v, n, tex, f, rim = cushion(); print('cushion', len(v), len(f)); put(o, v.astype(np.float32), n.astype(np.float32), tex.astype(np.float32), f.astype(np.int32), rim); print('done', round(time.time() - t0, 1), 's')


if __name__ == '__main__': main()
