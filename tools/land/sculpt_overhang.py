#!/usr/bin/env python3
"""Sculpts the shelf of rock over Casey's tavern in Lantern Town (assets/concept_atlas/casey_tavern.jpg).

    pip install numpy scipy scikit-image fast-simplification
    python3 tools/land/sculpt_overhang.py OUT.bin && godot --headless --path . --script res://tools/land/sculpt_overhang.gd -- OUT.bin

Worked out as a solid, like the honey cave (sculpt_cave.py, which it borrows its tools from): a block of cliff with a shelter hollowed out of the foot of it.
"""
import sys, time
import numpy as np
from skimage.measure import marching_cubes
from scipy.ndimage import map_coordinates
import fast_simplification
import sculpt_cave as C
from sculpt_cave import noise, blocks, smooth

LOW, HIGH, STEP = np.array([12.0, 1.0, -33.0]), np.array([46.0, 29.0, -3.0]), 0.2
YARD, COURT, CRAG = 3.55, 9.6, np.array([19.0, -20.9])      # lantern_land.gd
# the shelters hollowed out of it, for the tavern and for its upper house: the middle on the ground at the front, how far it goes each way, how square it is
ROOMS = [((26.0, 2.4, -7.0), (8.0, 9.2, 9.4), 7.4), ((33.8, 5.0, -9.0), (4.0, 8.4, 7.4), 4.0)]
STAIRS = np.array([(16.8, 0.75, -3.6), (14.6, 2.6, -7.6), (12.6, 5.2, -12.4), (12.8, 7.5, -17.2), (15.4, 9.6, -19.4)])      # up to the pagoda


def front(x): return np.interp(x, [12, 15, 16.5, 18.5, 21, 23.5, 27, 31, 34, 37, 40, 46], [-14.0, -9.4, -7.4, -6.8, -7.6, -7.0, -5.9, -6.6, -7.4, -8.4, -9.6, -11.0])      # how far out it comes
def lid(x, z):
    court = np.hypot((x - CRAG[0]) * 1.18, (z - CRAG[1]) * 0.96); rock = np.interp(x, [12, 16, 20, 23, 25.5, 29, 34, 38, 46], [4.0, 6.4, 8.2, 10.2, 13.4, 15.6, 17.4, 20.0, 21.0]) + np.clip((-15.0 - z) * 0.75, 0, 9.0) * smooth(24.5, 29, x)
    return rock + (COURT - 0.35 - rock) * smooth(8.0, 7.0, court)


def solid(p):
    warp = noise(p, 0.17, 3, 3.0); fine = noise(p, 0.60, 3, 40.0); q = p + np.stack([warp * 1.0, fine * 0.3, np.roll(warp, 7) * 1.0], 1)
    own, crack, _ = blocks(q, (4.2, 2.6, 4.0), 11); own2, crack2, _ = blocks(q + 50, (1.7, 1.2, 1.7), 6); x, y, z = p.T      # (lying blocks: it has come off in slabs)
    court = np.hypot((x - CRAG[0]) * 1.18, (z - CRAG[1]) * 0.96); calm = smooth(7.0, 8.4, court)                  # (the court on the top of it's level)
    out = z - front(x) + 0.10 * np.maximum(12.0 - y, 0) * smooth(8.5, 13, y); above = y - lid(x, z) - ((own - 0.5) * 2.2 + 0.6 * warp) * calm
    west = 15.3 + 0.7 * warp + 0.10 * np.maximum(y - 3, 0) - x
    d = np.maximum(np.maximum(out + (own - 0.5) * 1.8 + (own2 - 0.5) * 0.35, above * 0.85), west + (own - 0.5) * 1.3)
    d += 0.95 * np.exp(-(crack / 0.055) ** 2) * smooth(-3.0, 0.5, d + 0.5) * np.maximum(calm, 0.15) + 0.14 * np.exp(-(crack2 / 0.06) ** 2) * calm + 0.10 * fine
    beds = np.abs(((y - x * 0.16 + z * 0.05 + warp * 1.1) / 2.6) % 1.0 - 0.5); d += 0.42 * smooth(0.09, 0.0, beds) * calm
    for mid, size, big in ROOMS:
        a = np.abs((p - mid) / np.array(size)); deep = np.where(z > mid[2], 0.0, a[:, 2]); r = (a[:, 0] ** 2.4 + np.maximum((y - mid[1]) / size[1], 0) ** 2.2 + deep ** 2.4 + 1e-9) ** (1 / 2.35)
        d = np.maximum(d, -((r - 1.0) * big + ((own2 - 0.5) * 0.6 + (own - 0.5) * 1.0) * min(big / 7.0, 1.0) + 0.25 * fine))
    # room for the stairs
    best = np.full(len(p), 99.0)
    near = (x < 19) & (z > -22)
    for a, b in zip(STAIRS[:-1], STAIRS[1:]):
        e = b - a; u = np.clip(((x[near] - a[0]) * e[0] + (z[near] - a[2]) * e[2]) / (e[0] ** 2 + e[2] ** 2), 0, 1); off = np.hypot(x[near] - a[0] - e[0] * u, z[near] - a[2] - e[2] * u); best[near] = np.minimum(best[near], np.maximum(off - 1.9, (a[1] + e[1] * u - 0.8) - y[near]))
    return np.maximum(d, -best)


def main():
    t = time.time(); C.LOW, C.STEP = LOW, STEP; n = np.round((HIGH - LOW) / STEP).astype(int) + 1; axes = [LOW[k] + np.arange(n[k]) * STEP for k in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing='ij'), -1).reshape(-1, 3); vol = np.empty(len(grid), np.float32)
    for i in range(0, len(grid), 600000): vol[i:i + 600000] = solid(grid[i:i + 600000])
    vol = np.clip(vol, -3, 3).reshape(n); vol[0], vol[-1], vol[:, 0], vol[:, -1], vol[:, :, 0], vol[:, :, -1] = 3, 3, 3, 3, 3, 3
    v, f, _, _ = marching_cubes(vol, 0.0, spacing=(STEP,) * 3); v += LOW; c = v[f].mean(1)
    f = f[(c[:, 1] > np.where(c[:, 0] < 20, 1.4, 2.4)) & (c[:, 0] < HIGH[0] - 0.4) & (c[:, 2] > LOW[2] + 0.4) & ~((c[:, 0] > 41.5) & (c[:, 1] < 16)) & ~((c[:, 2] < -26) & (c[:, 1] < 12))]
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]]]); _, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(v),) * 2), directed=False); many = np.bincount(lab[f[:, 0]]); f = f[many[lab[f[:, 0]]] > 3000]; v, f = C.tidy(v, f)
    print('sculpted', len(f), 'triangles', round(time.time() - t, 1), 's'); o = open(sys.argv[1], 'wb')
    for many in (34000, 6400, 5000):                                               # near, far, to bump into
        a, b = fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_count=many, agg=5.0); nn = C.normals(a, b)
        at = lambda k: map_coordinates(vol, ((a + nn * k - LOW) / STEP).T, order=1, mode='nearest').mean()
        if at(0.4) > at(-0.4): b = b[:, [0, 2, 1]]
        else: nn = -nn
        seen = C.sky(a, nn, vol); w = noise(a, 0.35, 2, 9.0); up = nn[:, 1]; out = smooth(0.45, 0.8, seen); court = np.hypot((a[:, 0] - CRAG[0]) * 1.18, (a[:, 2] - CRAG[1]) * 0.96) < 8.4
        snow = smooth(0.45, 0.72, up + 0.15 * w) * out; green = smooth(0.5, 0.8, up) * (1 - snow) * 0.8 + 0.4 * smooth(0.2, 0.6, up) * smooth(0.0, 0.5, w)
        wet = np.clip(0.5 * (1 - out) + 0.4 * smooth(0.2, 0.7, noise(a * [1, 0.15, 1], 0.5, 2, 2.0)), 0, 1)
        C.put(o, a.astype(np.float32), nn.astype(np.float32), np.stack([np.zeros(len(a)), wet, snow, np.clip(green, 0, 1)], 1).astype(np.float32), np.stack([np.zeros(len(a)), -(1 - seen)], 1).astype(np.float32), b.astype(np.int32)); print(many, len(b), 'sky', seen.min().round(2), seen.mean().round(2))
    print(round(time.time() - t, 1), 's')


if __name__ == '__main__': main()
