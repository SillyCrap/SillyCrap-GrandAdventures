#!/usr/bin/env python3
"""The ranges on the skyline, all round the mountain, as one worn-down landscape instead of a ring of cones: ridges that branch, valleys that
drain. Same water and frost as the high mountain (sculpt_mountain.py), ten metres to a point.

  python3 sculpt_far.py <survey folder (survey_lower.gd, for the dolphins' ways)> <out.bin> [map.png]        needs pyfqmr as well

The outline goes to <out.bin> (bake_far.gd makes assets/land/far_ranges.res of it), the details to assets/textures/land/far_ranges.webp.
"""
import os
import sys
import numpy as np
from scipy import ndimage as ndi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sculpt_mountain as M
from sculpt_mountain import fbm, noise, ridged, smooth

STEP = 10.0
X0, X1, Z0, Z1 = -1000, 1000, -1400, 1000
W, D = int((X1 - X0) / STEP) + 1, int((Z1 - Z0) / STEP) + 1
X, Z = np.meshgrid(np.arange(X0, X1 + 1, STEP), np.arange(Z0, Z1 + 1, STEP))
MIST = -36.5                                       # (level.gd's valley floor: nothing under it shows)
for n, v in dict(STEP=STEP, X0=X0, X1=X1, Z0=Z0, Z1=Z1, W=W, D=D, X=X, Z=Z).items(): setattr(M, n, v)


def out_of(x0, z0, x1, z1): return np.hypot(np.maximum(np.maximum(x0 - X, X - x1), 0), np.maximum(np.maximum(z0 - Z, Z - z1), 0))


def shape(at):
    ways = np.fromfile(at + '/ways.bin', np.float32).reshape(-1, 4)
    # how far from everything that's near: the mountain, the lower slopes, the hidden wood, the city in the south
    near = np.minimum.reduce([out_of(-460, -1120, 340, -112), out_of(-320, -240, 340, 210), out_of(-420, -112, -198, 94), out_of(-110, 100, 110, 330)]); lane = np.abs(X) - 120 - 0.42 * np.maximum(Z - 210, 0); lane = np.where(Z > 150, lane + 2.2 * np.maximum(Z - 400 - 0.25 * np.abs(X), 0), 999)      # (open past the city, then closed off by a range of its own)
    u, v = (X - 194) * 0.724 + (Z + 634) * 0.690, (X - 194) * 0.690 - (Z + 634) * 0.724; vista = np.hypot(np.maximum(np.maximum(-40 - u, u - 520), 0), np.maximum(np.abs(v) - 440, 0))      # (eastern_vale_vista.gd has its own ranges there)
    near = np.minimum(near, vista + 20); wx, wz = X + 70 * fbm(X, Z, 300, 5, 3), Z + 70 * fbm(X, Z, 300, 9, 3)
    tall = np.interp(near, [0, 40, 130, 260, 420, 620], [0, 26, 130, 240, 330, 350]) * (0.72 + 0.55 * fbm(X, Z, 420, 13, 2) + 0.2) * (1 - smooth(560, 700, np.maximum(np.abs(X) - 280, np.where(Z > 0, Z - 280, -Z - 680))))
    crest = ridged(wx, wz, 230, 21, 4); goal = MIST - 26 + tall * (0.16 + 1.15 * crest) + 14 * fbm(X, Z, 60, 31, 3) * smooth(0, 100, tall); goal = np.where(lane < 60, np.minimum(goal, MIST - 14 + np.maximum(lane, 0) * 1.1), goal)
    hi = np.full((D, W), 1e9)
    for x, y, z, q in ways:
        i, j, k = int((x - X0) / STEP), int((z - Z0) / STEP), int(q / STEP) + 3
        if i < k or j < k or i >= W - k or j >= D - k: continue
        s = np.s_[j - k:j + k + 1, i - k:i + k + 1]; far = np.hypot(X[s] - x, Z[s] - z); hi[s] = np.minimum(hi[s], y - 6 + np.maximum(far - q - 8, 0) * 1.3)
    hi = np.where(near < 25, np.minimum(hi, MIST - 6), hi); lo = np.full((D, W), MIST - 40.0); hi = np.maximum(hi, lo + 0.1); free = np.ones((D, W), bool); free[0] = free[-1] = False; free[:, 0] = free[:, -1] = False
    h = np.clip(goal, lo, hi); jit = np.random.default_rng(7).random(W * D); hard = 0.7 + 0.6 * (0.5 + 0.5 * fbm(X, Z, 160, 61, 3)); most = 1.0 + 0.5 * fbm(X, Z, 90, 83, 2) + 0.8 * smooth(0.45, 0.75, crest)
    for k, rounds in ((0.10, 30), (0.12, 24), (0.08, 12)): M.rain(h, goal, lo, hi, free, hard, W, D, STEP, rounds, k, 0.42, 0.07, jit, 1); h = M.stands(h, most, lo, hi, free)
    h = np.clip(h + (ridged(X * .9 + Z * .4, Z * .9 - X * .4, 52, 131, 2) - 0.42) * 16 * smooth(0, 80, h - MIST), lo, hi); return h


FINE = 1.5625                                      # metres to a point of the map of the details (1280 x 1536 of them)


def details(h):
    """The same ranges gone over once more, six times as fine: gullies, ribs, ledges, screes. Too much for triangles that far away, so it goes into a
    map laid over them from above (shaders/far_range.gdshader): which way it leans (red, green), how much snow lies there (blue), how open to the sky (alpha)."""
    w, d = int(round((X1 - X0) / FINE)), int(round((Z1 - Z0) / FINE)); x, z = np.meshgrid(X0 + (np.arange(w) + 0.5) * FINE, Z0 + (np.arange(d) + 0.5) * FINE)
    big = ndi.map_coordinates(h, [(z - Z0) / STEP, (x - X0) / STEP], order=3, mode='nearest'); tilt = np.hypot(np.gradient(big, FINE, axis=1), np.gradient(big, FINE, axis=0)); steep = smooth(0.45, 1.3, tilt); up = smooth(0, 60, big - MIST)
    wx, wz = x + 14 * fbm(x, z, 46, 201, 3), z + 14 * fbm(x, z, 46, 205, 3)
    # beds of harder stone, that make ledges all along a face and lie a little aslant; ribs and cracks up and down it
    bed = (big + 0.16 * x - 0.11 * z + 9 * fbm(x, z, 120, 211, 2)) / 17.0; bed = bed + 0.35 * fbm(x, z, 60, 213, 2); part = bed - np.floor(bed); ledge = (smooth(0.0, 0.62, part) - part) * 7.5
    goal = big + up * (steep * (ledge * (0.5 + 0.5 * noise(x / 90, z / 90, 215)) + (ridged(wx, wz, 26, 221, 4) - 0.45) * 13) + (ridged(wx, wz, 70, 223, 4) - 0.45) * 12 + 1.6 * fbm(x, z, 9, 225, 3))
    lo, hi = goal - 16 * up - 0.1, goal + 7 * up + 0.1; free = np.ones((d, w), bool); free[0] = free[-1] = False; free[:, 0] = free[:, -1] = False; f = goal.copy(); jit = np.random.default_rng(17).random(w * d); hard = 0.75 + 0.5 * noise(x / 40, z / 40, 231)
    area = M.rain(f, goal, lo, hi, free, hard, w, d, FINE, 10, 0.20, 0.42, 0.06, jit, 1); loose = np.zeros((d, w)); M.slump(f, lo, hi, free, 1.25 + 1.1 * noise(x / 30, z / 30, 233) + 0.5 * steep, w, d, FINE, 5, loose)
    gx, gz = np.gradient(f, FINE, axis=1), np.gradient(f, FINE, axis=0); lie = 1 / np.sqrt(1 + gx ** 2 + gz ** 2); hollow = np.clip((ndi.gaussian_filter(f, 5) - f) / 5, -1, 1); shut = M.sky(f, w, d, FINE, 40)
    # snow: on whatever's flat enough, first in the hollows and the gullies it slides down, and on the side away from the wind; ragged where it stops
    lee = (gx * 0.74 + gz * 0.67) * -lie; above = f - MIST + 26 * fbm(x, z, 80, 241, 4); high = smooth(34, 84, above); most = 0.55 - 0.30 * smooth(60, 190, above); chute = smooth(5.2, 8.2, np.log(np.maximum(area, 1)))
    snow = high * smooth(-0.10, 0.13, lie - most + 0.16 * hollow + 0.10 * lee + 0.16 * chute + 0.05 * fbm(x, z, 7, 243, 2))
    out = np.stack([0.5 - 0.5 * gx * lie, 0.5 - 0.5 * gz * lie, snow, np.clip(1.08 - 1.15 * shut - 0.22 * np.clip(hollow, 0, 1), 0, 1)], -1); return f, (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)


def mesh(h, f, step=6.25, leave=0.36):
    """The outline: from the fine shape [f], and thinned out where it's even."""
    import pyfqmr
    x_, z_ = np.arange(X0, X1 + .1, step), np.arange(Z0, Z1 + .1, step); X, Z = np.meshgrid(x_, z_); D, W = X.shape; h = ndi.map_coordinates(ndi.gaussian_filter(f, 1.4), [(Z - Z0) / FINE - .5, (X - X0) / FINE - .5], order=1, mode='nearest'); STEP = step
    idx = np.arange(W * D).reshape(D, W); a, b, c, d = idx[:-1, :-1].ravel(), idx[:-1, 1:].ravel(), idx[1:, :-1].ravel(), idx[1:, 1:].ravel(); f = np.concatenate([np.stack([a, b, c], 1), np.stack([b, d, c], 1)]); hh = h.ravel(); f = f[(hh[f] > MIST - 2).any(1)]
    v = np.stack([X.ravel(), hh, Z.ravel()], 1); used = np.unique(f); to = np.full(W * D, -1); to[used] = np.arange(len(used)); s = pyfqmr.Simplify(); s.setMesh(v[used], to[f]); s.simplify_mesh(target_count=int(len(f) * leave), aggressiveness=7, preserve_border=True, verbose=False); v, f, _ = s.getMesh()
    gx, gz = np.gradient(h, STEP, axis=1), np.gradient(h, STEP, axis=0); at = [(v[:, 2] - Z0) / STEP, (v[:, 0] - X0) / STEP]; n = np.stack([-ndi.map_coordinates(gx, at, order=1), np.ones(len(v)), -ndi.map_coordinates(gz, at, order=1)], 1); return v, f, n / np.linalg.norm(n, axis=1, keepdims=True)


if __name__ == '__main__':
    h = shape(sys.argv[1]); fine, picture = details(h); v, f, n = mesh(h, fine); p = v[f]; up = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])[:, 1]; f = np.where((up > 0)[:, None], f[:, ::-1], f)                       # (seen from above they go round clockwise)
    with open(sys.argv[2], 'wb') as o: np.array([len(v), len(f)], np.int32).tofile(o); v.astype(np.float32).tofile(o); n.astype(np.float32).tofile(o); f.astype(np.int32).tofile(o)
    print('highest %.0f, %d triangles' % (h.max(), len(f)))
    from PIL import Image; Image.fromarray(picture, 'RGBA').save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/textures/land/far_ranges.webp'), lossless=True, exact=True, method=6)
    if len(sys.argv) > 3: from PIL import Image; Image.fromarray((np.clip(M.shade(h) * (.4 + .6 * smooth(MIST - 5, 200, h)), 0, 1) * 255).astype(np.uint8)).resize((W * 4, D * 4)).save(sys.argv[3])
