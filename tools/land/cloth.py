#!/usr/bin/env python3
"""Real cloth, worked out beforehand: a sheet of points a hand apart, held together along the threads, across them and against folding, that falls, lies on what's under it and catches on it (small steps of XPBD).
    drop(p, rest, tie, solid, ...) -> where it's come to rest."""
import numpy as np, numba as nb


@nb.njit(cache=False, fastmath=True)
def _sample(sd, lo, st, x, y, z):
    nx, ny, nz = sd.shape; fx = min(max((x - lo[0]) / st, 0.0), nx - 1.001); fy = min(max((y - lo[1]) / st, 0.0), ny - 1.001); fz = min(max((z - lo[2]) / st, 0.0), nz - 1.001); i, j, k = int(fx), int(fy), int(fz); a, b, c = fx - i, fy - j, fz - k; s = 0.0
    for q in range(8): u, v, w = q & 1, (q >> 1) & 1, (q >> 2) & 1; s += sd[i + u, j + v, k + w] * (a if u else 1 - a) * (b if v else 1 - b) * (c if w else 1 - c)
    return s


@nb.njit(cache=False, fastmath=True)
def _run(p, live, pairs, rest, soft, sd, lo, st, thick, grip, steps, dt, damp, wind):
    n = len(p); v = np.zeros_like(p); was = p.copy()
    for step in range(steps):
        calm = 1.0 if step < steps * 0.7 else 0.985
        for i in range(n):
            if live[i] == 0: continue
            v[i, 1] -= 9.8 * dt; v[i, 0] += wind * np.sin(p[i, 2] * 2.1 + step * 0.01) * dt
            for k in range(3): v[i, k] *= damp * calm; was[i, k] = p[i, k]; p[i, k] += v[i, k] * dt
        for q in range(len(pairs)):
            i, j = pairs[q, 0], pairs[q, 1]; wi, wj = float(live[i]), float(live[j]); w = wi + wj
            if w == 0: continue
            dx, dy, dz = p[i, 0] - p[j, 0], p[i, 1] - p[j, 1], p[i, 2] - p[j, 2]; d = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-9; c = d - rest[q]
            if soft[q] < 0 and c > 0: continue                                    # (this one only minds being pushed together: it's what makes a fold round)
            s = c / (w + abs(soft[q]) / (dt * dt)) / d; p[i, 0] -= wi * s * dx; p[i, 1] -= wi * s * dy; p[i, 2] -= wi * s * dz; p[j, 0] += wj * s * dx; p[j, 1] += wj * s * dy; p[j, 2] += wj * s * dz
        e = st * 0.5
        for i in range(n):
            if live[i] == 0: continue
            d = _sample(sd, lo, st, p[i, 0], p[i, 1], p[i, 2]) - thick
            if d < 0:
                gx = _sample(sd, lo, st, p[i, 0] + e, p[i, 1], p[i, 2]) - _sample(sd, lo, st, p[i, 0] - e, p[i, 1], p[i, 2]); gy = _sample(sd, lo, st, p[i, 0], p[i, 1] + e, p[i, 2]) - _sample(sd, lo, st, p[i, 0], p[i, 1] - e, p[i, 2]); gz = _sample(sd, lo, st, p[i, 0], p[i, 1], p[i, 2] + e) - _sample(sd, lo, st, p[i, 0], p[i, 1], p[i, 2] - e)
                g = np.sqrt(gx * gx + gy * gy + gz * gz) + 1e-9; gx /= g; gy /= g; gz /= g; push = min(-d, 0.05); p[i, 0] += gx * push; p[i, 1] += gy * push; p[i, 2] += gz * push
                mx, my, mz = p[i, 0] - was[i, 0], p[i, 1] - was[i, 1], p[i, 2] - was[i, 2]; into = mx * gx + my * gy + mz * gz; mx -= into * gx; my -= into * gy; mz -= into * gz; m = np.sqrt(mx * mx + my * my + mz * mz) + 1e-9; hold = min(1.0, grip * push / m); p[i, 0] -= mx * hold; p[i, 1] -= my * hold; p[i, 2] -= mz * hold
            for k in range(3): v[i, k] = (p[i, k] - was[i, k]) / dt
    return p


def sheet(keep, u, fine, slack=1.0, stretch=0.0, shear=2e-7, bend=2e-6):
    """The ties of a square net: keep[i, j] = is there a point; each row (i, j, how far apart, how soft). Bending: against its neighbour's neighbour, pushed together only."""
    at = -np.ones(keep.shape, int); at[keep] = np.arange(keep.sum()); out = []
    for di, dj, soft in ((1, 0, stretch), (0, 1, stretch), (1, 1, shear), (1, -1, shear), (2, 0, -bend), (0, 2, -bend), (4, 0, -bend * 3), (0, 4, -bend * 3)):
        a = at[max(0, -di):keep.shape[0] - max(0, di), max(0, -dj):keep.shape[1] - max(0, dj)]; b = at[max(0, di):, max(0, dj):][:a.shape[0], :a.shape[1]] if dj >= 0 else at[di:, :keep.shape[1] + dj][:a.shape[0], :a.shape[1]]
        ok = (a >= 0) & (b >= 0); far = np.hypot(di, dj) * fine * (slack if soft >= 0 else slack * (0.93 if abs(di) + abs(dj) < 3 else 0.80)); out.append(np.stack([a[ok], b[ok], np.full(ok.sum(), far), np.full(ok.sum(), soft)], 1))
    q = np.concatenate(out); r = np.random.default_rng(1); q = q[r.permutation(len(q))]; return at, q[:, :2].astype(np.int64), q[:, 2].copy(), q[:, 3].copy()


def drop(p, live, pairs, rest, soft, sd, lo, st, thick=0.03, grip=1.2, steps=1200, dt=1 / 240, damp=0.996, wind=0.0):
    return _run(p.astype(np.float64).copy(), live.astype(np.int64), pairs, rest, soft, sd.astype(np.float64), np.asarray(lo, float), float(st), thick, grip, steps, dt, damp, wind)
