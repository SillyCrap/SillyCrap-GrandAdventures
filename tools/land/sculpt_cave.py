#!/usr/bin/env python3
"""Sculpts the honey cave's mouth: the cliff head it opens in, and the comb that lines it (docs/refs/honey_bog.jpg).

    pip install numpy scipy scikit-image fast-simplification
    python3 tools/land/sculpt_cave.py OLD_HEIGHTS.bin OUT.bin        # then tools/land/sculpt_cave.gd makes the .res files of it

Worked out as a solid (how far is every point from the rock?), so it can overhang, crack and have an arch cut through it, which a map of
heights can't. Everything's in the world's own metres. Change the numbers at the top and run it again.
"""
import sys, struct, time
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import map_coordinates, gaussian_filter
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
import fast_simplification

LOW, HIGH, STEP = np.array([-213.0, -34.0, -176.0]), np.array([-150.0, -2.0, -121.0]), 0.25
HONEY = -32.35
DOOR = np.array([-181.0, -30.1, -136.6])                    # the tunnel's lip (bee_cave_passage.gd)
# the foot of the cliff, as you'd walk along it: x, z
FOOT = [(-216, -134), (-207, -130.0), (-201, -126.4), (-195.5, -124.4), (-191.6, -125.2), (-187, -127.6), (-181, -129.6), (-176, -131.0), (-171.5, -132.0), (-167, -134.4), (-162.5, -138.0), (-158.5, -143.5), (-155.5, -152.0), (-153, -166), (-150, -180)]
TOP = [(-216, -3.5), (-207, -5.5), (-199, -7.0), (-191, -8.0), (-182, -10.0), (-174, -12.5), (-168, -16.5), (-162, -21.0), (-157, -26.0), (-150, -30.0)]
TUNNEL = np.array([(-181.0, -30.10, -134.25), (-181.0, -30.09, -138.0), (-181.0, -31.61, -142.15), (-181.0, -34.80, -147.20), (-180.15, -40.35, -156.4), (-178.25, -45.65, -164.5)])
# honey running down the comb: which side (-1 west), from where to where along it, how high up it starts, how many cells it comes out of
FLOWS = [(-1, -127.6, -134.6, 5.4, 15)]
SHAFT = (-180.45, -148.4, 2.5)

rng = np.random.default_rng(23)
_lat = rng.random((64, 64, 64)).astype(np.float32)


def noise(p, freq, octaves=3, seed=0.0):
    """-1..1"""
    out = np.zeros(p.shape[0], np.float32); amp = 1.0; total = 0.0
    for o in range(octaves):
        q = (p * freq + seed + o * 17.3) % 64.0
        out += amp * map_coordinates(_lat, q.T, order=1, mode='grid-wrap'); total += amp; amp *= 0.5; freq *= 2.03
    return (out / total - 0.5) * 2.0


def blocks(p, size, seed):
    """Which block each point's in, 0..1 (its own number), and how near its edge (0 in a crack)."""
    q = p / np.array(size); r = np.random.default_rng(seed); lo = np.floor(q.min(0)) - 1; hi = np.ceil(q.max(0)) + 1; n = (hi - lo).astype(int)
    seeds = lo + np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing='ij'), -1).reshape(-1, 3) + r.random((n.prod(), 3)) * 0.86
    d, i = cKDTree(seeds).query(q, k=2, workers=-1)
    return r.random(len(seeds))[i[:, 0]].astype(np.float32), (d[:, 1] - d[:, 0]).astype(np.float32), seeds[i[:, 0], 1] * size[1]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


foot = PchipInterpolator(*zip(*FOOT)); top = PchipInterpolator(*zip(*TOP))


def arch(z):
    """The hollow at z: where its middle is, half its width, how high its crown."""
    s = np.clip((-126.6 - z) / 10.0, 0, 1); return -181.9 + 0.9 * s, 9.6 - 6.0 * s ** 1.5, 12.0 - 5.3 * s ** 1.25, s


BASE = -31.4


def hollow(p, bump):
    """Less than nothing inside the grotto."""
    cx, hw, high, s = arch(p[:, 2]); dx = np.abs(p[:, 0] - cx - 0.7 * smooth(2, 9, p[:, 1] - BASE)) / hw; dy = np.maximum(p[:, 1] - BASE, 0) / high
    r = (dx ** 2.5 + dy ** 2.1 + 1e-9) ** (1 / 2.3); near = np.minimum(hw, high)
    return (r - 1.0) * near + bump * 0.55 * (1 - 0.7 * s) + 40.0 * smooth(-136.4, -137.4, p[:, 2])


SECTION = [(-3.28, -2.0), (-3.42, 1.86), (-3.64, 2.64), (-3.20, 3.08), (-2.78, 3.26), (-2.28, 3.92), (-1.42, 4.02), (-0.58, 4.71), (0.36, 5.61), (1.28, 5.19), (2.06, 4.50), (2.72, 4.40), (3.26, 3.03), (3.52, 1.82), (3.28, -2.0)]


def tunnel(p):
    """The way down, whose own walls are bee_cave_passage.gd's: this only keeps out of it. At the lip it lies tight against them."""
    out = np.full(len(p), 9.0, np.float32); m = (np.abs(p[:, 0] + 181.0) < 9) & (p[:, 2] < -133.0); q = p[m]
    t = np.interp(-q[:, 2], -TUNNEL[:, 2], TUNNEL[:, 1]); cx = np.interp(-q[:, 2], -TUNNEL[:, 2], TUNNEL[:, 0]); u = q[:, 0] - cx; h = q[:, 1] - t
    d2 = np.full(len(q), 1e9); inside = np.zeros(len(q), bool)
    for i in range(len(SECTION)):
        a, b = np.array(SECTION[i]), np.array(SECTION[(i + 1) % len(SECTION)]); e = b - a; k = np.clip(((u - a[0]) * e[0] + (h - a[1]) * e[1]) / (e @ e), 0, 1)
        d2 = np.minimum(d2, (u - a[0] - e[0] * k) ** 2 + (h - a[1] - e[1] * k) ** 2)
        cross = ((a[1] > h) != (b[1] > h)); x = a[0] + (h - a[1]) * e[0] / (e[1] if abs(e[1]) > 1e-9 else 1e-9); inside ^= cross & (u < x)
    out[m] = np.where(inside, -1, 1) * np.sqrt(d2) - np.interp(-q[:, 2], [133, 136.4, 137.2, 139], [0.0, 0.0, 0.05, 1.3]); return out


def solid(p, old):
    warp = noise(p, 0.16, 3, 3.0); fine = noise(p, 0.55, 3, 40.0)
    q = p + np.stack([warp * 1.1, fine * 0.35, np.roll(warp, 7) * 1.1], 1)
    own, crack, _ = blocks(q, (2.7, 5.6, 2.7), 5); own2, crack2, _ = blocks(q + 50, (1.15, 1.7, 1.15), 6)
    x, y, z = p.T; up = y - HONEY
    front = z - foot(x) + 0.13 * np.maximum(up - 3, 0) - 1.1 * smooth(9.0, 12.0, up) * smooth(9.5, 4, np.abs(x + 181.5)) * smooth(17, 13, up)      # (leans back; a brow over the arch)
    front += 1.5 * smooth(0.0, 1.0, up / 14 - 0.95)                                                              # (a ledge near the top)
    behind = smooth(-150, -168, z); lid = top(x) * (1 - behind) + (old - 1.6) * behind + 1.0 * warp
    lid += (own - 0.5) * 3.6 * (1 - behind)                                                                       # (each column's broken off at a height of its own)
    above = y - lid; d = np.maximum(front + (own - 0.5) * 2.3 + (own2 - 0.5) * 0.55, above * 0.8)
    d += 0.95 * np.exp(-(crack / 0.055) ** 2) * smooth(-3.0, 0.5, d + 0.5) + 0.20 * np.exp(-(crack2 / 0.07) ** 2) + 0.16 * fine
    beds = np.abs(((y + x * 0.10 - z * 0.06 + warp * 1.3) / 2.9) % 1.0 - 0.5); d += 0.42 * smooth(0.10, 0.0, beds)
    edge = (own2 - 0.5) * 0.9 + 0.5 * warp + 0.22 * fine; cave = hollow(p, edge)
    d = np.maximum(d, -cave)
    d = np.maximum(d, -tunnel(p)); d = np.maximum(d, SHAFT[2] - np.hypot(x - SHAFT[0], z - SHAFT[1]) + 0.3 * warp)
    return d, cave


def old_heights(path):
    h = np.fromfile(path, np.float32).reshape(-1, 191)
    return lambda x, z: map_coordinates(h, [(z + 240) / 2, (x + 220) / 2], order=1, mode='nearest')


def rock(old):
    n = np.round((HIGH - LOW) / STEP).astype(int) + 1; vol = np.empty(n, np.float32); zs = LOW[2] + np.arange(n[2]) * STEP
    xs = LOW[0] + np.arange(n[0]) * STEP; ys = LOW[1] + np.arange(n[1]) * STEP; grid = np.stack(np.meshgrid(xs, ys, zs, indexing='ij'), -1).reshape(-1, 3)
    # Only near the skin: a quick look first says where that is.
    quick = np.maximum(grid[:, 2] - foot(grid[:, 0]) + 0.13 * np.maximum(grid[:, 1] - HONEY - 3, 0), grid[:, 1] - top(grid[:, 0]) * (1 - smooth(-150, -168, grid[:, 2])) - (old(grid[:, 0], grid[:, 2]) - 1.6) * smooth(-150, -168, grid[:, 2]))
    cx, hw, high, s = arch(grid[:, 2]); inner = (np.abs(grid[:, 0] + 181) < 13) & (grid[:, 2] > -168) & (grid[:, 1] < -16) | (np.hypot(grid[:, 0] - SHAFT[0], grid[:, 2] - SHAFT[1]) < 5)
    near = (np.abs(quick) < 5.5) | inner; flat = np.where(quick > 0, 3.0, -3.0).astype(np.float32); p = grid[near]
    d, _ = solid(p, old(p[:, 0], p[:, 2])); flat[near] = np.clip(d, -3, 3); vol = flat.reshape(n)
    vol[0], vol[-1], vol[:, 0], vol[:, -1], vol[:, :, 0], vol[:, :, -1] = 3, 3, 3, 3, 3, 3
    v, f, _, _ = marching_cubes(vol, 0.0, spacing=(STEP,) * 3); v += LOW
    # Loose crumbs go, and so does what's under the ground or inside the hill where nobody will ever see it.
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    m = len(v); e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]]]); _, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(m, m)), directed=False); big = np.bincount(lab).argmax(); f = f[lab[f[:, 0]] == big]
    c = v[f].mean(1); keep = (c[:, 1] > -33.6) & (c[:, 0] > LOW[0] + 0.3) & (c[:, 0] < HIGH[0] - 0.3) & (c[:, 2] > LOW[2] + 0.3) & ~((c[:, 1] < -25) & (c[:, 2] < -139.5) & (c[:, 0] < -160)) & (c[:, 1] > old(c[:, 0], c[:, 2]) - 1.2 - 3.0 * (c[:, 2] > -150))
    f = f[keep]; e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]]]); _, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(m, m)), directed=False); many = np.bincount(lab[f[:, 0]]); f = f[many[lab[f[:, 0]]] > 4000]
    return v, f, vol


def tidy(v, f):
    used = np.unique(f); to = np.zeros(len(v), int); to[used] = np.arange(len(used)); return v[used], to[f]


def normals(v, f):
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]; n = np.cross(b - a, c - a); out = np.zeros_like(v)
    for k in range(3): np.add.at(out, f[:, k], n)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)


def sky(v, n, vol):
    """How much of the sky a point sees, 0..1, going by how much rock's in the way at a few distances."""
    seen = np.zeros(len(v)); w = 0; r = np.random.default_rng(1); ways = r.normal(size=(40, 3)); ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    for d in ways:
        d = d if d[1] > -0.2 else d * [1, -1, 1]; face = np.clip((n @ d), 0, 1); clear = np.ones(len(v))
        for t in (0.6, 1.2, 2.2, 3.6, 5.5, 8.0, 11.0):
            q = (v + n * 0.35 + d * t - LOW) / STEP; clear = np.minimum(clear, np.clip(0.5 + map_coordinates(vol, q.T, order=1, mode='constant', cval=3.0) / 0.5, 0, 1))
        seen += face * clear; w = w + face
    return np.clip(seen / np.maximum(w, 1e-6), 0, 1)


def comb(vol):
    """Wax all over the inside: one skin, a little in from the rock, that goes into it where it stops. UV in metres along it."""
    A, Z = 190, 74; th = np.linspace(-0.04, np.pi + 0.04, A); zz = np.linspace(-126.0, -136.9, Z); T, zg = np.meshgrid(th, zz)
    cx, hw, high, s = arch(zg); c, si = np.cos(T), np.maximum(np.sin(T), 0.0); x = np.sign(c) * np.abs(c) ** (2 / 2.5) ; y = si ** (2 / 2.1)
    mid = [arch(-130.0)[1], arch(-130.0)[2]]; px = x[0] * mid[0]; py = y[0] * mid[1]; along = np.concatenate([[0], np.cumsum(np.hypot(np.diff(px), np.diff(py)))])
    u = np.tile(along, (Z, 1)); w = np.tile((-126.0 - zz)[:, None], (1, A)) * 1.12
    q = np.stack([u, w * 1.3, np.zeros_like(u)], -1).reshape(-1, 3); m = noise(q, 0.20, 2, 11.0).reshape(Z, A) * 0.75 + noise(q, 0.62, 2, 5.0).reshape(Z, A) * 0.30
    west = smooth(-0.1, -0.75, -x)                                            # (x goes from east, +1, to west, -1)
    lipz = foot(cx + x * hw) - 0.13 * np.maximum(y * high - 2, 0); inside = lipz - zg                            # how far in from the edge of the rock
    m += 0.30 + 0.35 * smooth(0.2, -0.8, x) + 0.25 * smooth(0.55, 0.95, y) - 0.55 * smooth(0.35, 0.95, x) * smooth(0.5, 0.0, y) - 1.5 * smooth(2.8, 0.0, inside + 1.3 * noise(q, 0.5, 2, 31.0).reshape(Z, A))
    thin = 1 - 0.8 * smooth(0.55, 0.95, s); fat = np.where(m > 0.0, -0.6 + 1.05 * smooth(0.0, 0.35, m) + np.clip(m - 0.2, 0, 1.1) ** 0.9 * thin, -0.6); r = 1.0 - np.minimum(fat, 0.10 + 0.9 * thin + fat * thin) / np.minimum(hw, high)
    P = np.stack([cx + 0.7 * smooth(2, 9, y * high) + x * hw * r, BASE + y * high * r, zg], -1).reshape(-1, 3).astype(np.float32)
    off = map_coordinates(vol, ((P - LOW) / STEP).T, order=1, mode='constant', cval=3.0).reshape(Z, A); m = m - 1.8 * smooth(1.25 + 0.7 * np.clip(m, 0, 1), 2.3 + 0.7 * np.clip(m, 0, 1), off)      # (where the rock's gone from behind it, there's none)
    f = []
    for j in range(Z - 1):
        for i in range(A - 1):
            a = j * A + i; b = a + A
            if max(m.flat[a], m.flat[b], m.flat[a + 1], m.flat[b + 1]) < -0.10: continue
            f += [(a, a + 1, b), (a + 1, b + 1, b)]
    f = np.array(f); n = normals(P, f); mid_ = np.array([-181.5, -27.0, -131.0])
    if ((mid_ - P[f[:, 0]]) * np.cross(P[f[:, 1]] - P[f[:, 0]], P[f[:, 2]] - P[f[:, 0]])).sum(1).mean() < 0: f = f[:, [0, 2, 1]]; n = -n
    G = P.reshape(Z, A, 3); run_ = np.concatenate([np.zeros((1, A)), np.cumsum(np.linalg.norm(np.diff(gaussian_filter(G, (1.0, 2.0, 0)), axis=0), axis=2), axis=0)]); run_ -= run_[Z // 2]; w = gaussian_filter(run_, (0, 5.0))      # (cells as long as they're wide, round the lip as well)
    uv = np.stack([u, w], -1).reshape(-1, 2); skin = gaussian_filter(P.reshape(Z, A, 3), (2.0, 5.0, 0)); face = gaussian_filter(n.reshape(Z, A, 3), (2.0, 5.0, 0)); runs, hung = [], []
    on = lambda a, t, z: np.array([map_coordinates(a[..., k], [[np.interp(-z, -zz, np.arange(Z))], [np.interp(t, th, np.arange(A))]], order=1)[0] for k in range(3)])
    for (side, za, zb, high_, streams) in FLOWS:                                  # honey running down the comb: it comes out of a lot of cells and joins up on the way
        NZ, NH = int((za - zb) / 0.09), int(high_ / 0.10) + 19; zs = np.linspace(za, zb, NZ); t1 = np.linspace(0.02, 1.25, 60); bottom = 3.10 if side < 0 else 0.04; rows = []
        for z in zs:
            line = np.array([on(skin, bottom - t if side < 0 else bottom + t, z) for t in t1]); out = np.array([on(face, bottom - t if side < 0 else bottom + t, z) for t in t1]); out /= np.linalg.norm(out, axis=1, keepdims=True)
            far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]); up = np.linspace(-1.9, high_, NH); at_ = np.stack([np.interp(np.maximum(up, 0), far, line[:, k]) for k in range(3)], -1); at_[:, 1] += np.minimum(up, 0); rows.append((at_, np.stack([np.interp(np.maximum(up, 0), far, out[:, k]) for k in range(3)], -1), up))
        at_ = np.stack([r[0] for r in rows]); out = np.stack([r[1] for r in rows]); H = np.tile(rows[0][2], (NZ, 1)); zg_ = np.tile(zs[:, None], (1, NH)); q2 = np.stack([zg_ * 0.0, H * 0.45, zg_ * 0.0], -1).reshape(-1, 3); thick = np.full((NZ, NH), -0.25); r = np.random.default_rng(9)
        for k in range(streams):
            z = zb + (za - zb) * (k + 0.5 + r.uniform(-0.3, 0.3)) / streams; top_ = high_ * r.uniform(0.30, 0.94); big = r.uniform(0.7, 1.35); down = top_ - H; w = (0.09 + 0.085 * np.maximum(down, 0) ** 0.9) * big; mid = z + 0.30 * noise(q2 + [k * 9.1, 0, 0], 1.0, 2).reshape(NZ, NH) * np.minimum(np.maximum(down, 0), 1.5)
            one = (1 - ((zg_ - mid) / w) ** 2); thick = np.log(np.exp(26 * thick) + np.exp(26 * np.where(down > 0, np.clip(one, -1.6, 1) * (-0.02 + 0.22 * smooth(-0.1, 0.8, down) + 0.018 * np.maximum(down, 0)) * big, -0.25))) / 26
        thick += 0.16 * smooth(0.55, -0.4, H) ** 2 * smooth(0.0, 0.1, thick) + 0.05 * noise(np.stack([zg_ * 1.3, H * 0.5, H * 0], -1).reshape(-1, 3), 1.0, 2, 3.0).reshape(NZ, NH) * smooth(0, 0.1, thick)
        flat = out * [1, 0, 1]; flat /= np.maximum(np.linalg.norm(flat, axis=2, keepdims=True), 0.3); at_ = at_ + flat * (1.25 * smooth(1.2, -1.7, H) ** 1.6)[..., None]      # (it spreads where it goes in)
        F_ = (at_ + out * (thick - 0.07)[..., None]).reshape(-1, 3).astype(np.float32); g = [(a, a + 1, a + NH) for a in range((NZ - 1) * NH) if (a + 1) % NH] + [(a + 1, a + NH + 1, a + NH) for a in range((NZ - 1) * NH) if (a + 1) % NH]; g = np.array(g); T = thick.reshape(-1); g = g[T[g].max(1) > 0.03]
        fn = normals(F_, g); 
        if (fn[np.unique(g)] * out.reshape(-1, 3)[np.unique(g)]).sum() < 0: fn = -fn
        else: g = g[:, [0, 2, 1]]
        runs.append((F_, fn.astype(np.float32), np.stack([zg_, high_ - H], -1).reshape(-1, 2).astype(np.float32), np.stack([np.full(len(T), 0.5), np.zeros(len(T))], 1).astype(np.float32), (T - 0.05).clip(0.005, 1).astype(np.float32), g.astype(np.int32)))
    for t in np.linspace(0.75, 2.45, 13):                                          # and hanging off the front edge of it
        col = np.argmin(np.abs(th - t)); there = np.flatnonzero(m[:, col] > 0.25)
        if len(there): hung.append(P.reshape(Z, A, 3)[min(there[0] + 1, Z - 1), col] + [0, 0.12, 0])
    return P, n, uv, m.reshape(-1).astype(np.float32), f, runs, np.array(hung, np.float32)


def lobes():
    """The way bees really hang it: slabs of comb down from the roof, cells on both sides."""
    out = []; r = np.random.default_rng(4)
    for (x, z, wide, long, turn) in [(-186.2, -129.6, 1.55, 3.3, 0.35), (-183.3, -131.0, 1.9, 4.3, 0.10), (-180.6, -132.0, 1.35, 2.7, -0.2), (-178.3, -132.9, 1.5, 3.5, -0.35), (-184.8, -133.2, 1.3, 2.9, 0.25), (-188.0, -131.6, 1.0, 2.3, 0.6)]:
        cx, hw, high, _ = arch(np.array([z])); roof = BASE + high[0] * max(1 - (abs(x - cx[0]) / hw[0]) ** 2.5, 0.05) ** (1 / 2.1) + 0.5; N = 18
        for side in (1, -1):
            U, V = np.meshgrid(np.linspace(-1, 1, N), np.linspace(-1, 1, N)); a = U * np.sqrt(1 - V * V / 2); b = V * np.sqrt(1 - U * U / 2); edge = np.clip(1 - a * a - b * b, 0, 1)
            wob = 1 + 0.12 * np.sin(np.arctan2(b, a) * 3 + x); lx = a * wide * wob; ly = b * long * wob * np.where(b < 0, 1.0, 0.45); lz = side * 0.30 * edge ** 0.35 + 0.16 * np.sin(ly * 1.3 + x)
            P = np.stack([x + lx * np.cos(turn) + lz * np.sin(turn), roof - long * 0.10 + ly, z - lx * np.sin(turn) + lz * np.cos(turn)], -1).reshape(-1, 3).astype(np.float32); f = []
            for j in range(N - 1):
                for i in range(N - 1): k = j * N + i; f += [(k, k + 1, k + N), (k + 1, k + N + 1, k + N)] if side < 0 else [(k, k + N, k + 1), (k + 1, k + N, k + N + 1)]
            f = np.array(f); n = normals(P, f); want = np.array([np.sin(turn), 0, np.cos(turn)]) * side
            if (n @ want).mean() < 0: n = -n; f = f[:, [0, 2, 1]]
            out.append((P, n, np.stack([lx + x * 7.7 + side * 3.0, ly + z * 3.1], -1).reshape(-1, 2), (edge ** 0.5).reshape(-1).astype(np.float32), f))
    return out


def put(o, *arrays):
    for a in arrays: b = np.ascontiguousarray(a).tobytes(); o.write(struct.pack('<I', len(b))); o.write(b)


def main():
    t = time.time(); old = old_heights(sys.argv[1]); v, f, vol = rock(old); v, f = tidy(v, f); print('sculpted', len(f), 'triangles', round(time.time() - t, 1), 's')
    o = open(sys.argv[2], 'wb')
    for many in (46000, 11000, 5200):                                          # near, far, to bump into
        near = (np.hypot(v[f].mean(1)[:, 0] + 181.5, v[f].mean(1)[:, 2] + 130) < 60)
        a, b = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=many, agg=7.0 if many > 20000 else 9.0); n = normals(a, b)
        # which way is out? marching cubes says; check it against the solid
        q = (a + n * 0.4 - LOW) / STEP; outward = map_coordinates(vol, q.T, order=1, mode='nearest').mean() > map_coordinates(vol, ((a - n * 0.4 - LOW) / STEP).T, order=1, mode='nearest').mean()
        if not outward: n = -n
        else: b = b[:, [0, 2, 1]]                                                # (Godot's front faces go the other way round)
        seen = sky(a, n, vol); inner = np.clip(-hollow(a, np.zeros(len(a))) + 1.2, 0, 1) * (a[:, 2] < foot(a[:, 0]) - 0.8); up = a[:, 1] - HONEY; w = noise(a, 0.35, 2, 9.0)
        green = smooth(0.62, 0.86, n[:, 1]) * smooth(4, 8, up) * (1 - inner) + 0.55 * smooth(0.35, 0.7, n[:, 1]) * smooth(0.1, 0.6, w + 0.3) * (1 - inner)
        wet = np.clip(smooth(1.6, 0.0, up) * 0.8 + inner * 0.35 + 0.3 * smooth(0.3, 0.8, noise(a * [1, 0.15, 1], 0.5, 2, 2.0)), 0, 1)
        print(many, len(a), len(b), 'sky', seen.min().round(2), seen.mean().round(2)); put(o, a.astype(np.float32), n.astype(np.float32), np.stack([np.zeros(len(a)), wet, np.zeros(len(a)), np.clip(green, 0, 1)], 1).astype(np.float32), np.stack([np.zeros(len(a)), -(1 - seen)], 1).astype(np.float32), b.astype(np.int32))
    P, n, uv, m, f2, runs, hung = comb(vol); parts = [(P, n, uv, m, f2)] + lobes(); at = 0; V, N, U, M, F = [], [], [], [], []
    for p in parts: V.append(p[0]); N.append(p[1]); U.append(p[2]); M.append(p[3]); F.append(p[4] + at); at += len(p[0])
    V = np.concatenate(V); N = np.concatenate(N); seen = sky(V, N, vol); put(o, V.astype(np.float32), N.astype(np.float32), np.concatenate(U).astype(np.float32), np.stack([np.concatenate(M), seen], 1).astype(np.float32), np.concatenate(F).astype(np.int32)); print('comb', len(V), sum(len(x) for x in F))
    # where something could grow: flat bits on top, in the open
    c = v[f].mean(1); nn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); area = np.linalg.norm(nn, axis=1) / 2; ny = np.abs(nn[:, 1]) / np.maximum(area * 2, 1e-9)
    ok = (ny > 0.80) & (c[:, 1] > -24) & (c[:, 1] > old(c[:, 0], c[:, 2]) + 0.3) & (hollow(c, np.zeros(len(c))) > 1.5); r = np.random.default_rng(3); i = r.choice(np.flatnonzero(ok), 1500, p=area[ok] / area[ok].sum()); room = map_coordinates(vol, ((c[i] + [0, 2.0, 0] - LOW) / STEP).T, order=1, mode='nearest'); put(o, c[i][room > 1.2].astype(np.float32)); put(o, hung)
    for r in runs: put(o, *r); print('honey', len(r[0]), len(r[5]))
    print('spots', (room > 1.2).sum(), round(time.time() - t, 1), 's')


if __name__ == '__main__': main()
