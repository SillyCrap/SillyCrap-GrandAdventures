#!/usr/bin/env python3
"""Shapes the high mountain between the places on it: ridges, gullies, cliffs with ledges, scree, snow where snow would lie.

Whatever's built stays on exactly the ground it had. The survey (survey_mountain.gd) says what stands where, what hangs over the
ground and what runs under it; in between, water, frost and gravity do the work. The result is a file bake_mountain.gd turns into
assets/land/high_mountain.res. All three steps: tools/land/mountain.sh

  python3 sculpt_mountain.py <survey folder> <out.npz> [preview.png]

Needs numpy, scipy and numba; the triangles need pyfqmr (pip install pyfqmr).
"""
import sys
import numpy as np
from numba import njit, prange
from scipy import ndimage as ndi

STEP = 2.0
X0, X1, Z0, Z1 = -460, 340, -1120, -112            # all of it, the slopes nobody walks on too
TOWN = (-220, 160, -240)                           # the lower land (scripts/terrain.gd): its sides, and where it starts
FOOT = -104.0                                      # how far down they go: into the mist
IN = (-260, 260, -1000, -240)                      # the part you can stand on (HighMountain's own grid, 4 m)
W, D = int((X1 - X0) / STEP) + 1, int((Z1 - Z0) / STEP) + 1
X, Z = np.meshgrid(np.arange(X0, X1 + 1, STEP), np.arange(Z0, Z1 + 1, STEP))


# ---------------------------------------------------------------- noise
def _hash(ix, iz, seed):
    n = (ix * 374761393 + iz * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFFFF) / 0xFFFFFF


def noise(x, z, seed):
    ix, iz = np.floor(x).astype(np.int64), np.floor(z).astype(np.int64)
    u, v = x - ix, z - iz
    u, v = u * u * u * (u * (u * 6 - 15) + 10), v * v * v * (v * (v * 6 - 15) + 10)
    a, b, c, d = (_hash(ix + i, iz + j, seed) for i, j in ((0, 0), (1, 0), (0, 1), (1, 1)))
    return (a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v) * 2 - 1


def fbm(x, z, size, seed, octaves=4, gain=0.5):
    s, amp, tot = 0.0, 1.0, 0.0
    for o in range(octaves):
        a = 0.6 * o + 0.3
        s = s + amp * noise((x * np.cos(a) - z * np.sin(a)) / size + 17.3 * o, (x * np.sin(a) + z * np.cos(a)) / size - 9.1 * o, seed + o)
        tot += amp; amp *= gain; size *= 0.5
    return s / tot


def ridged(x, z, size, seed, octaves=4):
    s, amp, tot, w = 0.0, 1.0, 0.0, 1.0
    for o in range(octaves):
        a = 0.7 * o
        n = 1 - np.abs(noise((x * np.cos(a) - z * np.sin(a)) / size + 5.7 * o, (x * np.sin(a) + z * np.cos(a)) / size + 3.3 * o, seed + o)) * 1.6
        n = np.clip(n, 0, 1) ** 2 * w
        w = np.clip(n * 1.6, 0, 1); s = s + n * amp; tot += amp; amp *= 0.5; size *= 0.5
    return s / tot


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- what's there already
def survey(at):
    size = np.fromfile(at + '/heights.bin', np.int32, 2)
    old = np.fromfile(at + '/heights.bin', np.float32, offset=8).reshape(size[1], size[0]).astype(float)
    cut = np.fromfile(at + '/cut.bin', np.float32).reshape(old.shape)
    ink = np.fromfile(at + '/ink.bin', np.float32).reshape(381, 261, 4)
    few = np.fromfile(at + '/few.bin', np.float32).reshape(-1, 6)
    tris = np.fromfile(at + '/tris.bin', np.float32).reshape(-1, 3, 3)
    bores = np.fromfile(at + '/bores.bin', np.float32).reshape(-1, 3)
    apron = np.fromfile(at + '/apron.bin', np.float32).reshape(-1, 3, 3)
    return old, cut, ink, few, tris, bores, apron


def drawn(old, x, z):
    """The old ground exactly as it was drawn: 4 m triangles."""
    fx = np.clip((x - IN[0]) / 4, 0, old.shape[1] - 1.001); fz = np.clip((z - IN[2]) / 4, 0, old.shape[0] - 1.001)
    i, j = fx.astype(int), fz.astype(int); u, v = fx - i, fz - j
    a, b, c, d = old[j, i], old[j, i + 1], old[j + 1, i], old[j + 1, i + 1]
    return np.where(u + v <= 1, a + (b - a) * u + (c - a) * v, d + (c - d) * (1 - u) + (b - d) * (1 - v))


@njit(cache=True)
def stand(boxes, h, w, d, x0, z0, step, touch, over, under, foot):
    for n in range(boxes.shape[0]):
        ax, ay, az, bx, by, bz = boxes[n]
        i0 = max(int(np.floor((ax - x0) / step)), 0); i1 = min(int(np.ceil((bx - x0) / step)), w - 1)
        j0 = max(int(np.floor((az - z0) / step)), 0); j1 = min(int(np.ceil((bz - z0) / step)), d - 1)
        for j in range(j0, j1 + 1):
            for i in range(i0, i1 + 1):
                s = h[j, i]
                if ay < s + 3.0 and by > s - 4.0: touch[j, i] = 1; foot[j, i] = min(foot[j, i], ay)
                elif ay >= s + 3.0: over[j, i] = min(over[j, i], ay - 3.0)
                else: under[j, i] = max(under[j, i], by + 3.5)


@njit(cache=True)
def cone(v, free, up, w, d, rounds):
    """The lowest ground there can be so far from what has to stay (or the highest, with -v): falls away by up[] a metre."""
    r2 = np.sqrt(2.0); r5 = np.sqrt(5.0)
    ns = [(-1, 0, 1.0), (0, -1, 1.0), (-1, -1, r2), (1, -1, r2), (-2, -1, r5), (-1, -2, r5), (1, -2, r5), (2, -1, r5)]
    for r in range(rounds):
        for pas in range(2):
            for jj in range(d):
                j = jj if pas == 0 else d - 1 - jj
                for ii in range(w):
                    i = ii if pas == 0 else w - 1 - ii
                    if not free[j, i]: continue
                    for (a, b, l) in ns:
                        if pas == 1: a = -a; b = -b
                        q = i + a; p = j + b
                        if q < 0 or p < 0 or q >= w or p >= d: continue
                        t = v[p, q] - up[j, i] * l
                        if t > v[j, i]: v[j, i] = t


# ---------------------------------------------------------------- water, frost, gravity
@njit(cache=True)
def run_off(h, w, d, jit):
    """Which way each spot drains (the steepest way down, or up out of a hollow the shortest way), and the order from the bottom up."""
    n = w * d; rec = np.empty(n, np.int64); order = np.empty(n, np.int64); seen = np.zeros(n, np.uint8); level = np.empty(n)
    # a heap by height: the flood comes in from the edge
    heap_k = np.empty(n * 2, np.int64); heap_v = np.empty(n * 2); size = 0; f = h.ravel()
    def_push = 0
    for j in range(d):
        for i in range(w):
            if i == 0 or j == 0 or i == w - 1 or j == d - 1:
                k = j * w + i; seen[k] = 1; rec[k] = k; c = size; size += 1; v = f[k]
                while c > 0 and heap_v[(c - 1) // 2] > v: heap_v[c] = heap_v[(c - 1) // 2]; heap_k[c] = heap_k[(c - 1) // 2]; c = (c - 1) // 2
                heap_v[c] = v; heap_k[c] = k
    m = 0
    while size > 0:
        k = heap_k[0]; v = heap_v[0]; size -= 1; lv = heap_v[size]; lk = heap_k[size]; c = 0
        while True:
            q = 2 * c + 1
            if q >= size: break
            if q + 1 < size and heap_v[q + 1] < heap_v[q]: q += 1
            if heap_v[q] >= lv: break
            heap_v[c] = heap_v[q]; heap_k[c] = heap_k[q]; c = q
        heap_v[c] = lv; heap_k[c] = lk
        level[k] = v; order[m] = k; m += 1; j = k // w; i = k % w
        for b in range(-1, 2):
            for a in range(-1, 2):
                if a == 0 and b == 0: continue
                q = i + a; p = j + b
                if q < 0 or p < 0 or q >= w or p >= d: continue
                e = p * w + q
                if seen[e]: continue
                seen[e] = 1; rec[e] = k; nv = max(f[e], v + 1e-4); c = size; size += 1
                while c > 0 and heap_v[(c - 1) // 2] > nv: heap_v[c] = heap_v[(c - 1) // 2]; heap_k[c] = heap_k[(c - 1) // 2]; c = (c - 1) // 2
                heap_v[c] = nv; heap_k[c] = e
    for k in range(n):                                   # the steepest way down, where there is one
        j = k // w; i = k % w
        if i == 0 or j == 0 or i == w - 1 or j == d - 1: continue
        best = 0.0; way = -1
        for b in range(-1, 2):
            for a in range(-1, 2):
                if a == 0 and b == 0: continue
                e = (j + b) * w + i + a; s = (f[k] - f[e]) / (1.0 if a == 0 or b == 0 else 1.41421356) * (1.0 + jit[k] * ((a * 3 + b * 5 + 11) % 7 - 3) * 0.05)
                if s > best and level[e] <= level[k]: best = s; way = e
        if way >= 0: rec[k] = way
    return rec, order


@njit(cache=True)
def rain(h, goal, lo, hi, free, hard, w, d, step, rounds, k_, m_, pull, jit, seed):
    """Water cuts down along where it gathers, frost breaks what's too steep, and the mountain keeps being pushed back up to [goal]."""
    n = w * d; f = h.ravel(); g = goal.ravel(); l = lo.ravel(); u = hi.ravel(); fr = free.ravel(); ha = hard.ravel(); area = np.empty(n)
    for r in range(rounds):
        rec, order = run_off(h, w, d, jit)
        area[:] = step * step
        for q in range(n - 1, -1, -1):
            k = order[q]
            if rec[k] != k: area[rec[k]] += area[k]
        for q in range(n):
            k = order[q]; e = rec[k]
            if not fr[k] or e == k: continue
            far = step if abs(k - e) == 1 or abs(k - e) == w else step * 1.41421356
            c = k_ * ha[k] * area[k] ** m_ / far; want = f[k] + (g[k] - f[k]) * pull
            v = (want + c * f[e]) / (1.0 + c) if want > f[e] else want
            f[k] = min(max(v, l[k]), u[k])
    return area.reshape(d, w)


@njit(cache=True)
def slump(h, lo, hi, free, most, w, d, step, rounds, loose):
    """Whatever's steeper than it can stand comes down and lies at the bottom."""
    for r in range(rounds):
        for pas in range(2):
            for jj in range(1, d - 1):
                j = jj if pas == 0 else d - 1 - jj
                for ii in range(1, w - 1):
                    i = ii if (pas + r) % 2 == 0 else w - 1 - ii
                    if not free[j, i]: continue
                    v = h[j, i]; low = v; a_ = 0; b_ = 0; steep = 0.0
                    for b in range(-1, 2):
                        for a in range(-1, 2):
                            if a == 0 and b == 0: continue
                            l = step if a == 0 or b == 0 else step * 1.41421356; s = (v - h[j + b, i + a]) / l
                            if s > steep: steep = s; a_ = a; b_ = b
                    if steep <= most[j, i]: continue
                    l = step if a_ == 0 or b_ == 0 else step * 1.41421356; t = (steep - most[j, i]) * l * 0.35; t = min(t, v - lo[j, i])
                    if t <= 0: continue
                    h[j, i] = v - t; p = j + b_; q = i + a_
                    if free[p, q]: got = min(t, hi[p, q] - h[p, q]); h[p, q] += max(got, 0.0); loose[p, q] += max(got, 0.0)


@njit(parallel=True, cache=True)
def sky(h, w, d, step, reach):
    """How much of the sky you can't see, 0..1."""
    out = np.zeros((d, w)); dirs = 12
    for j in prange(d):
        for i in range(w):
            sum_ = 0.0
            for q in range(dirs):
                a = q * 2 * np.pi / dirs; dx = np.cos(a); dz = np.sin(a); top = 0.0; far = 1.0
                while far < reach:
                    x = int(round(i + dx * far)); z = int(round(j + dz * far))
                    if x < 0 or z < 0 or x >= w or z >= d: break
                    top = max(top, (h[z, x] - h[j, i]) / (far * step)); far *= 1.35
                    far = max(far, 1.0)
                sum_ += top / np.sqrt(1 + top * top)
            out[j, i] = sum_ / dirs
    return out


# ---------------------------------------------------------------- the big shape, where there's nothing yet
HORNS = [   # peaks of bare granite: where, how high, how far down they reach (x, z), which way they lean, how many ribs
    (200, -484, 176, 46, 52, 0.26, 4), (206, -768, 288, 50, 56, -0.24, 5), (236, -560, 128, 26, 30, 0.1, 3), (232, -860, 214, 34, 36, 0.2, 4), (176, -905, 236, 32, 34, -0.2, 3), (214, -398, 104, 28, 30, 0.0, 3), (188, -322, 78, 26, 28, 0.2, 3),
    (-214, -610, 176, 34, 40, 0.2, 4), (-232, -690, 206, 30, 38, -0.2, 4), (-206, -412, 122, 32, 34, 0.1, 3), (-186, -330, 92, 30, 32, -0.1, 3), (-236, -560, 128, 24, 28, 0.0, 3), (-128, -968, 238, 34, 28, 0.0, 4), (122, -978, 246, 40, 30, 0.1, 4),
    (-64, -1034, 262, 46, 34, 0.1, 4), (66, -1040, 258, 44, 36, -0.1, 4), (0, -1010, 226, 40, 26, 0.0, 3), (-196, -1010, 196, 36, 34, 0.0, 3), (196, -1000, 204, 38, 34, 0.0, 3), (-146, -520, 132, 20, 24, 0.0, 3), (118, -716, 190, 24, 24, 0.0, 3), (-104, -640, 146, 18, 20, 0.0, 3), (44, -486, 100, 16, 18, 0.0, 3),
]


def horns(x, z):
    """Broad at the foot, sheer higher up, ribbed: a crest that breaks into towers, not a cone."""
    wx = x + 11 * fbm(x, z, 46, 5, 3); wz = z + 11 * fbm(x, z, 46, 45, 3); top = np.full(x.shape, -400.0)
    for n, (px, pz, high, rx, rz, lean, ribs) in enumerate(HORNS):
        dx = (wx - px) + (wz - pz) * lean; dz = wz - pz; ang = np.arctan2(dz / rz, dx / rx); r = np.hypot(dx / rx, dz / rz)
        r = np.maximum(r * (1 + 0.24 * np.cos(ang * ribs + n * 1.9 + 0.8 * r) + 0.10 * np.cos(ang * (2 * ribs + 1) - n)) + 0.05 * noise(x / 9 + n, z / 9, 9), 0)
        up = np.where(r < 1, 1 - 0.55 * r ** 1.5, 0.45 * np.exp(-1.4 * (np.maximum(r, 1) - 1))); top = np.maximum(top, high - (high + 60) * (1 - up) * 0.62 - 7 * np.clip(r, 0, 1) ** 0.5 - np.maximum(r - 0.95, 0) * (rx + rz) * 0.52)
    return top


def buried(bores):
    """Tunnels that run outside the old land: how high the rock has to be to have them inside it, and the slopes down from there."""
    out = bores[(np.abs(bores[:, 0]) > 236) & (bores[:, 1] > FOOT - 8) & (bores[:, 0] < X1 + 40)][::2]; top = np.full((D, W), -1e9); near = np.full((D, W), 1e9); roof = np.full((D, W), -1e9); rough = 9 * fbm(X, Z, 52, 401, 3) + 12 * (ridged(X, Z, 60, 411, 3) - 0.4)
    for x, y, z in out:
        i, j, r = int((x - X0) / STEP), int((z - Z0) / STEP), 95; s = np.s_[max(j - r, 0):max(j + r, 0), max(i - r, 0):max(i + r, 0)]; far = np.hypot(X[s] - x, Z[s] - z); near[s] = np.minimum(near[s], far)
        top[s] = np.maximum(top[s], y + 14 - 1.05 * np.maximum(far - 10, 0)); roof[s] = np.where(far < 9, np.maximum(roof[s], y + 10), roof[s])
    return top + rough * smooth(6, 40, near), roof, near


def lie(old, inside, bores):
    """How the land lies when nobody's looking closely: as it did in the middle, and off the sides in buttresses, not in a line."""
    calm = ndi.gaussian_filter(drawn(old, X, Z), 7); t = np.clip((-Z - 240) / 690, 0, 1); shoulder = ndi.gaussian_filter1d(20 + t * 172, 12, axis=0)
    ribs = 30 * fbm(X * 0.35, Z, 96, 301, 2) + 26 * (ridged(X * 0.30, Z, 64, 311, 2) - 0.45) + 12 * fbm(X, Z, 34, 321, 2)
    # Where a tunnel swings out of the old land the mountain goes out with it, as one broad shoulder with a crest of its own.
    way = bores[(bores[:, 0] < -236) & (bores[:, 1] > -70)]; way = way[np.argsort(way[:, 2])]; z = Z[:, 0]; g = lambda a: ndi.gaussian_filter1d(a, 9)
    share = g(smooth(way[0, 2] - 70, way[0, 2] - 10, z) * (1 - smooth(way[-1, 2] + 10, way[-1, 2] + 70, z)))[:, None] * (X < 0); out = g(np.interp(z, way[:, 2], -way[:, 0]))[:, None]; tall = g(np.interp(z, way[:, 2], way[:, 1]))[:, None]
    edge = 156 + (np.maximum(out - 156, 0) + 6) * share; crest = tall + 20 + 60 * np.maximum(ridged(X, Z, 70, 421, 3) - 0.42, 0) + 16 * fbm(X, Z, 44, 431, 2); shoulder = shoulder + (crest - shoulder) * share * smooth(156, np.maximum(out - 8, 160), -X)
    side = np.abs(X) - edge - ribs * (1 - 0.6 * share); ribs_n = 24 * fbm(X, Z * 0.35, 90, 331, 2) + 24 * (ridged(X, Z * 0.30, 60, 341, 2) - 0.45); north = -Z - 962 - ribs_n
    # south of the high land there's only the corners either side of the town's own
    corner = np.minimum(smooth(-300, -236, Z), smooth(-14, 26, np.maximum(X - TOWN[1], TOWN[0] - X) + 0.3 * ribs)) * np.maximum(Z + 262 + 0.5 * ribs_n, 0)
    off = np.hypot(np.hypot(np.maximum(side, 0), np.maximum(north, 0)), corner); fall = 1.15 * off * smooth(0, 40, off) + 0.30 * np.maximum(off - 40, 0); falls = shoulder - fall
    rim = np.minimum(np.minimum(X - X0, X1 - X), np.minimum(Z - Z0, Z1 - Z)) + 10 * fbm(X, Z, 40, 351, 2); falls = FOOT + 16 + np.logaddexp((falls - FOOT - 16) / 14, 0) * 14; falls = FOOT + (falls - FOOT) * smooth(0, 80, rim)
    top, _, _ = buried(bores); falls = np.where(top > -1e8, np.logaddexp(falls / 9, np.maximum(top, -900) / 9) * 9, falls)
    mid = 1 - smooth(-26, 12, np.maximum(np.maximum(np.abs(X) - 156 - ribs, north), np.where(corner > 0, corner, -99))); return calm * mid + falls * (1 - mid), off


def benches(h, much):
    """The big faces go down in walls and benches, each buttress broken off at heights of its own. Snow and pines sit on them."""
    own = 60 * fbm(X, Z, 66, 361, 3) + 34 * (ridged(X, Z, 48, 371, 2) - 0.45); tall = 54 + 16 * fbm(X, Z, 150, 381, 2); s = (h + own) / tall; part = s - np.floor(s)
    return h + ((np.floor(s) + smooth(0.46, 1.0, part) + 0.16 * (np.minimum(part, 0.46) / 0.46 - smooth(0.46, 1.0, part))) * tall - own - h) * much


def membrane(target, held, base, reach):
    """The smoothest land that runs through everything that stays, and otherwise follows [target]. reach: how many metres it takes to get there."""
    from scipy.sparse import diags, coo_matrix
    from scipy.sparse.linalg import cg
    n = W * D; idx = np.arange(n).reshape(D, W); lam = (STEP / reach) ** 2; free = ~held.ravel(); rows, cols, vals = [], [], []; diag = lam.ravel().copy(); rhs = (lam * target).ravel()
    for a, b in ((idx[:, :-1].ravel(), idx[:, 1:].ravel()), (idx[:-1].ravel(), idx[1:].ravel())):
        for p, q in ((a, b), (b, a)):
            diag += np.bincount(p, minlength=n); k = free[p]; p, q = p[k], q[k]; inner = free[q]; rows.append(p[inner]); cols.append(q[inner]); np.add.at(rhs, p[~inner], base.ravel()[q[~inner]])
    rows, cols = np.concatenate(rows), np.concatenate(cols); diag[~free] = 1; rhs[~free] = base.ravel()[~free]
    m = diags(diag) - coo_matrix((np.ones(len(rows)), (rows, cols)), shape=(n, n)); out, _ = cg(m.tocsr(), rhs, x0=np.where(free, target.ravel(), base.ravel()), rtol=1e-5, maxiter=1500, M=diags(1 / diag)); return out.reshape(D, W)


def stands(h, most, lo, hi, free, times=1):
    """Nothing steeper than it can stand: the crests come down as much as the hollows fill up."""
    for _ in range(times):
        up = most * STEP; low = -h.copy(); cone(low, free, up, W, D, 3); low = -low; top = h.copy(); cone(top, free, up, W, D, 3)
        h = np.where(free, np.clip(0.62 * low + 0.38 * top, lo, hi), h)
    return h


def shape(at, say=print):
    old, cut, ink, few, tris, bores, apron = survey(at)
    H4 = drawn(old, X, Z); inside = (X >= IN[0]) & (X <= IN[1]) & (Z >= IN[2]) & (Z <= IN[3])
    target, off = lie(old, inside, bores); base = np.where(inside, H4, target)

    # What has to stay, what the ground may not rise into, what it has to go on covering.
    touch = np.zeros((D, W), np.uint8); over = np.full((D, W), 1e9); under = np.full((D, W), -1e9)
    boxes = np.concatenate([few, np.concatenate([tris.min(1), tris.max(1)], 1)]).astype(np.float64)
    foot = np.full((D, W), 1e9); stand(boxes, base, W, D, float(X0), float(Z0), STEP, touch, over, under, foot)
    over = np.where(inside, over, ndi.minimum_filter(np.minimum(over, foot - 4), 3)); touch &= inside.astype(np.uint8)              # (beyond the old land nothing stands on it: it keeps under everything)
    for a, b in zip(bores[:-1], bores[1:]):                                        # tunnels: rock over them, all the way
        l = np.linalg.norm(b - a)
        if l > 20 or l < 1e-3: continue
        i, j = (a[0] - X0) / STEP, (a[2] - Z0) / STEP; i0, i1, j0, j1 = int(i - 5), int(i + 6), int(j - 5), int(j + 6)
        if i0 < 0 or j0 < 0 or i1 >= W or j1 >= D: continue
        s = np.s_[j0:j1, i0:i1]; near = np.hypot(X[s] - a[0], Z[s] - a[2]) < 8.5; deep = base[s] > a[1] + 7
        under[s] = np.where(near & deep, np.maximum(under[s], a[1] + 9.5), under[s])
    rim = np.minimum(np.minimum(X - X0, X1 - X), Z - Z0); top, roof, near_tube = buried(bores); west = X < -230 + 5 * fbm(X, Z, 16, 451, 2); roof = np.maximum(roof, np.where(near_tube < 80, top - 6 - 110 * (1 - smooth(10, 90, rim)), -1e9)); own = buried(bores[(bores[:, 2] > -760) & (bores[:, 2] < -690)])[2]; out_ = ~inside | (west & (own < 85) & (base < roof - 12))      # (and where the survey railway's tube hung in the open at the old land's corner: up to a cliff with its portal, across from the station)
    under = np.where(out_, np.maximum(under, roof), under); over = np.where(out_ & (near_tube < 34), 1e9, over)
    holes = np.isnan(cut); holes = np.kron(ndi.binary_dilation(holes, iterations=1), np.ones((2, 2)))[:381, :261] > 0
    road = np.zeros((D, W)); yards = np.zeros((D, W)); wet0 = np.zeros((D, W)); ash = np.zeros((D, W)); i0, j0 = int((IN[0] - X0) / STEP), int((IN[2] - Z0) / STEP); at0 = (i0, j0); s = np.s_[j0:j0 + 381, i0:i0 + 261]
    road[s] = ink[..., 0]; wet0[s] = ink[..., 1]; ash[s] = ink[..., 2]; yards[s] = ink[..., 3]
    held = touch > 0; held[s] |= holes; held |= (road > 0.12) | (yards > 0); held = ndi.binary_dilation(held, iterations=1) & inside
    held |= (Z > TOWN[2] - 6) & (X > TOWN[0] - 6) & (X < TOWN[1] + 6) & (Z <= TOWN[2] + 2)                                                # the join with the town's land
    pockets, n = ndi.label(~held); deep = ndi.maximum(ndi.distance_transform_edt(~held), pockets, range(1, n + 1)); held |= np.concatenate([[False], np.array(deep) * STEP < 6])[pockets] & inside      # (a scrap of ground between two houses stays what it is)
    say('held %.0f%% of the ground you can walk on' % (100 * held[inside].mean()))

    # How far away from all that, and so how much it may change.
    far = ndi.distance_transform_edt(~held) * STEP
    split = ridged(X * 0.92 + Z * 0.39, (Z * 0.92 - X * 0.39) * 0.75, 30, 171, 3); chip = ridged(X, Z, 12, 181, 2)      # in ribs, not in a cone round the place
    ribs = 0.25 + 1.25 * split + 0.55 * (chip - 0.4); easy = smooth(6, 34, far)
    steepest = 0.22 + (1.9 * smooth(0, 11, far) + 2.6 * easy * (0.6 + 0.4 * fbm(X, Z, 60, 7, 2))) * np.clip(ribs, 0.18 + 0.42 * easy, 1.7)
    down = np.maximum(steepest, 0.22 + (1.5 * smooth(0, 11, far) + 2.2 * smooth(6, 40, far)) * np.clip(ribs, 0.55, 1.5))
    free = ~held; lo = np.where(held, base, -1e9); hi = np.where(held, -base, -1e9)
    cone(lo, free, down * STEP, W, D, 6); cone(hi, free, steepest * STEP * 0.9, W, D, 6); hi = -hi
    lo = np.where(inside, np.minimum(lo, base), lo); hi = np.where(inside, np.maximum(hi, base), hi)      # (what's there now is always all right: some of it's a cliff already)
    ease = np.where(inside & (far < 16), 0.6 + 1.5 * far, 1e6); lo = np.maximum(lo, base - ease); hi = np.minimum(hi, base + ease)                    # and it never differs much right beside a place
    lo = np.maximum(lo, np.where(free, under, lo)); hi = np.minimum(hi, np.where(free, over, hi)); hi = np.maximum(hi, lo + 0.01)

    ways = np.fromfile(at + '/ways.bin', np.float32).reshape(-1, 4); fly = np.full((D, W), 1e9)            # nothing in the dolphins' way
    for x, y, z, r in ways:
        i0, i1, j0, j1 = int((x - r - X0) / STEP), int((x + r - X0) / STEP) + 2, int((z - r - Z0) / STEP), int((z + r - Z0) / STEP) + 2
        if i1 <= 0 or j1 <= 0 or i0 >= W or j0 >= D: continue
        s = np.s_[max(j0, 0):j1, max(i0, 0):i1]; fly[s] = np.where(np.hypot(X[s] - x, Z[s] - z) < r, np.minimum(fly[s], y), fly[s])
    fly = np.where(fly < 1e8, np.maximum(fly, np.where(inside, base, -1e9)), fly); hi = np.minimum(hi, np.where(free, fly, hi)); lo = np.minimum(lo, np.maximum(hi - 0.01, np.where(free, -1e9, lo)))

    # The shape it's pushed towards: runs smoothly through all that; then horns, spurs and hollows where there's room for them.
    goal = membrane(target, held, base, 30 + 14 * smooth(0, 60, off)); gorge = np.where(inside, np.minimum(ndi.minimum_filter(H4, 5) - ndi.gaussian_filter(H4, 14), 0), 0); goal = goal + np.minimum(ndi.gaussian_filter(gorge, 1.5) + 12, 0) * smooth(2, 14, far)
    room = smooth(5, 34, far); up = horns(X, Z); k = 7.0; goal = goal + (np.logaddexp(goal / k, up / k) * k - goal) * room
    warp = (X + 20 * fbm(X, Z, 60, 21, 3), Z + 20 * fbm(X, Z, 60, 22, 3)); spurs = ridged(*warp, 78, 33, 3) - 0.42
    goal = goal + spurs * (17 + 20 * smooth(5, 70, off)) * smooth(5, 38, far) + fbm(X, Z, 30, 55, 3) * 3.5 * smooth(4, 22, far)
    peak = smooth(-4, 30, up - goal + 24) * smooth(70, 130, up); bench = smooth(6, 40, np.maximum(off, far - 22)) * (1 - 0.55 * peak); goal = benches(goal, 0.9 * bench)
    # The crest over a tunnel that runs outside the old land: well above it, uneven, with buttresses down the outside.
    tube = near_tube; crest = top + 9 + 34 * np.maximum(ridged(X, Z, 58, 441, 3) - 0.38, 0) + 10 * fbm(X, Z, 34, 443, 3) + 22 * (ridged(X * 0.5, Z, 30, 445, 2) - 0.5) * smooth(12, 50, tube); crest = crest - 110 * (1 - smooth(10, 90, rim)); goal = np.where((top > -1e8) & out_, np.logaddexp(goal / 5, np.maximum(crest, -900) / 5) * 5, goal)
    hard = 0.6 + 0.8 * (0.5 + 0.5 * fbm(X * 0.8 + Z * 0.6, (Z * 0.8 - X * 0.6) * 2.2, 80, 61, 3))
    # Where it's sound rock it stands up in walls; the rest lies at the slope snow and rubble lie at.
    rock = 0.5 + 0.62 * fbm(X * 0.9 + Z * 0.44, (Z * 0.9 - X * 0.44) * 1.5, 62, 77, 3); wall = smooth(0.44, 0.66, rock + 0.10 * smooth(120, 260, goal) + 0.34 * smooth(0, 50, off) + 0.30 * smooth(-6, 14, up - goal) + 0.5 * (1 - smooth(20, 60, near_tube))); most = 0.60 + 0.16 * fbm(X, Z, 50, 78, 2) + (2.6 + 0.8 * smooth(10, 60, off)) * wall
    h = np.where(held, base, np.clip(goal, lo, hi)); jit = np.random.default_rng(3).random(W * D); loose = np.zeros((D, W))
    for k, rounds in ((0.030, 26), (0.034, 22), (0.030, 14)):
        area = rain(h, goal, lo, hi, free, hard, W, D, STEP, rounds, k, 0.48, 0.040, jit, 1); was = h; h = stands(h, most, lo, hi, free); loose += np.clip(h - was, 0, 3)
    say('rained')
    h = np.where(free, np.clip(benches(h, 0.72 * bench), lo, hi), h)
    # Walls go up in steps, each with a ledge that catches snow; joints run down them.
    gx, gz = np.gradient(h, STEP, axis=1), np.gradient(h, STEP, axis=0); steep = ndi.gaussian_filter(np.hypot(gx, gz), 1.5)
    bed = 25.0 + 9.0 * fbm(X, Z, 120, 88, 2); lift = 0.26 * X - 0.17 * Z + 34 * fbm(X, Z, 58, 99, 3); t = (h + lift) / bed; part = t - np.floor(t); stepped = (np.floor(t) + smooth(0.30, 0.96, part)) * bed - lift
    share = smooth(1.35, 2.1, steep) * smooth(4, 18, far) * free * (0.15 + 0.7 * smooth(-0.2, 0.3, fbm(X, Z, 34, 161, 3))) ; h = np.clip(h + (stepped - h) * share, lo, hi)
    joint = ridged(X * 0.94 + Z * 0.34, (Z * 0.94 - X * 0.34) * 0.8, 25, 131, 3) - 0.42; small = ridged(X * 0.80 - Z * 0.60, Z * 0.80 + X * 0.60, 11, 141, 2) - 0.42
    h = np.clip(h + (joint * 4.6 * smooth(4, 20, far) + small * 1.9 * smooth(1, 8, far) + fbm(X, Z, 7, 151, 2) * 0.5) * np.clip(steep, 0, 2.6) * smooth(0.55, 1.3, steep) * free, lo, hi)
    was = h; h = stands(h, np.maximum(most, 0.66), lo, hi, free); loose += np.clip(h - was, 0, 3)
    # Nothing jagged left where it isn't rock.
    gx, gz = np.gradient(h, STEP, axis=1), np.gradient(h, STEP, axis=0); steep = np.hypot(gx, gz); sm = ndi.gaussian_filter(h, 1.3); h = np.where(free, np.clip(h + (sm - h) * (1 - smooth(0.75, 1.15, steep)), lo, hi), h)
    h = np.where(held, base, h)
    i0, j0 = at0
    # Which of the squares' two triangles aren't there: the tunnels' mouths (4 m triangles, as jade_bores.gd takes them out), and the town's own land.
    gone = np.isnan(cut); a, b, c, d = gone[:-1, :-1], gone[:-1, 1:], gone[1:, :-1], gone[1:, 1:]; first, second = a | b | c, b | c | d; open_ = np.zeros((D, W), np.uint8); o = np.zeros((380, 260), np.uint8)
    o[::2, ::2] = first * 3; o[1::2, 1::2] = second * 3; o[::2, 1::2] = first * 1 + second * 2; o[1::2, ::2] = first * 1 + second * 2; open_[j0:j0 + 380, i0:i0 + 260] = o
    open_[(Z >= TOWN[2]) & (X >= TOWN[0]) & (X < TOWN[1])] = 3
    near = ndi.distance_transform_edt(~(held & inside)) * STEP; low_roof = over - h < 13
    kept = np.maximum(1 - smooth(1, 7, far), 1.0 * ndi.binary_dilation(low_roof & free, iterations=1))
    off_by = np.abs(h - base) * inside * (far < 5); say('next to what stays, it changes by %.1f m at most' % off_by.max())
    return dict(h=h, base=base, held=held, far=far, road=road, wet0=wet0, ash=ash, area=area, loose=loose, inside=inside, lo=lo, hi=hi, open=open_, kept=kept, grain=1 + 1.5 * smooth(9, 32, near) + 2.2 * smooth(32, 95, near))


def layers(q):
    """What lies on it: snow, scree, wet, green; and how much of the sky is hidden."""
    h = q['h']; gx, gz = np.gradient(h, STEP, axis=1), np.gradient(h, STEP, axis=0); steep = np.hypot(gx, gz); hidden = sky(h, W, D, STEP, 34.0)
    bowl = ndi.gaussian_filter(h, 4) - h                                            # hollows hold snow, crests are blown bare
    lee = np.clip((gx * 0.75 + gz * 0.66) / np.sqrt(1 + steep ** 2), -1, 1); some = fbm(X, Z, 40, 211, 4)
    line = smooth(-88, -14, h + 26 * some); fl = np.pad(h, 1, mode='edge'); one = [np.abs(h - q_) / STEP for q_ in (fl[1:-1, :-2], fl[1:-1, 2:], fl[:-2, 1:-1], fl[2:, 1:-1])]; flat = np.hypot(np.minimum(one[0], one[1]), np.minimum(one[2], one[3])); rest = np.minimum(steep, 0.35 * steep + 0.65 * flat)   # (a ledge is one step wide)                                           # hardly any at the bottom
    snow = 1.12 - 0.62 * smooth(0.68, 1.50, rest - 0.12 * bowl) - 0.5 * smooth(1.35, 2.3, rest) + 0.05 * np.clip(bowl, -4, 4) + 0.10 * lee + 0.16 * some
    snow = np.clip(snow * (0.25 + 0.75 * line), 0, 1); snow *= 1 - 0.9 * np.clip(q['ash'], 0, 1)
    foot = ndi.maximum_filter(np.where(steep > 1.3, 1.0, 0.0), 5); scree = np.clip(smooth(0.6, 3.5, q['loose']) * 0.9 + 0.55 * foot * smooth(1.1, 0.7, steep), 0, 1) * (1 - q['road'])
    flow = smooth(6.2, 8.4, np.log(q['area'])); wet = np.clip(np.maximum(flow * 0.55, q['wet0'] * 0.8), 0, 1) * (1 - 0.6 * line * (q['wet0'] < 0.05))
    green = np.clip((1 - line) * 0.9 * smooth(1.0, 0.5, steep) + 0.35 * smooth(0.1, 0.5, some) * smooth(120, 60, h) * smooth(0.9, 0.5, steep), 0, 1) * (1 - 0.7 * snow)
    return dict(snow=snow, scree=scree, wet=wet, green=green, hidden=np.clip((hidden - 0.18) * 1.5, 0, 1), steep=steep)


def shade(h, extra=None):
    gx, gz = np.gradient(h, STEP, axis=1), np.gradient(h, STEP, axis=0); n = np.sqrt(1 + gx ** 2 + gz ** 2)
    return np.clip(0.30 + 0.75 * (-gx * 0.62 - gz * -0.40 + 0.62) / n, 0, 1)


if __name__ == '__main__':
    import time
    t0 = time.time(); q = shape(sys.argv[1]); print('shaped %.0f s' % (time.time() - t0)); q.update(layers(q)); print('layers %.0f s' % (time.time() - t0))
    np.savez_compressed(sys.argv[2], **q)
    with open(sys.argv[2].replace('.npz', '.bin'), 'wb') as f:                      # for bake_mountain.gd: width, depth, then these, each point by point
        np.array([W, D, X0, Z0], np.int32).tofile(f)
        for n in ('h', 'base', 'road', 'snow', 'green', 'scree', 'wet', 'ash', 'hidden', 'kept', 'grain', 'open'): q[n].astype(np.float32).tofile(f)
    if len(sys.argv) > 3:
        from PIL import Image
        g = (slice(None),) * 2; s = q['snow'][..., None]; rock = np.array([0.40, 0.42, 0.48]); white = np.array([0.95, 0.97, 1.0]); sh = shade(q['h'])[..., None] * (1 - 0.6 * q['hidden'][..., None])
        c = sh * (rock + (white - rock) * smooth(0.40, 0.55, s)); c[..., 1] += 0.10 * q['green']; c[q['road'] > 0.3] *= [1.0, 0.75, 0.5]
        im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); im.resize((W * 2, D * 2)).save(sys.argv[3]); d = (q['h'] - q['base'])[q['inside']]; print('changed by', np.percentile(d, [1, 10, 25, 50, 75, 90, 99]).round(1), 'steep', np.percentile(q['steep'][q['inside']], [25, 50, 75, 90, 97]).round(2))
