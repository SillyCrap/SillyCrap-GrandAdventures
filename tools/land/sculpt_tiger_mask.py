#!/usr/bin/env python3
"""The stone tiger in Wonderland's smoke room (docs/wonderland.md, scripts/world/wonder_smoke.gd): the sort of face that's put over a gate or on a child's hat to frighten off whatever comes for children.
It's in four bits, and there's gold for the joins.
    python3 -B tools/land/sculpt_tiger_mask.py DIR      then      godot --headless --path . --script res://tools/land/sculpt_tiger_mask.gd -- DIR
Metres; it looks along +z; the floor you walk in on, between its teeth, is at y = FLOOR."""
import sys, time
import numpy as np
from scipy import ndimage as ni
from skimage.measure import marching_cubes
import fast_simplification
D = sys.argv[1]; ST = 0.055 if len(sys.argv) < 3 else float(sys.argv[2]); T0 = time.time(); FLOOR = -4.4
LO, HI = np.array([-5.7, -5.9, -1.5]), np.array([5.7, 5.7, 3.1]); N = np.ceil((HI - LO) / ST).astype(int) + 1
X, Y, Z = [(LO[k] + ST * np.arange(N[k], dtype=np.float32)).reshape([-1 if j == k else 1 for j in range(3)]) for k in range(3)]; AX = np.abs(X)
F = np.full(N, 9.0, np.float32)                                         # less than nothing: stone

def box(lo, hi): return tuple(slice(max(int((lo[k] - LO[k]) / ST), 0), min(int((hi[k] - LO[k]) / ST) + 2, N[k])) for k in range(3))
def at(b): return X[b[0]], Y[:, b[1]], Z[:, :, b[2]]
def join(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def ball(p, c, r): q = [(p[k] - c[k]) / r[k] for k in range(3)]; n = np.sqrt(q[0] ** 2 + q[1] ** 2 + q[2] ** 2); g = np.sqrt((q[0] / r[0]) ** 2 + (q[1] / r[1]) ** 2 + (q[2] / r[2]) ** 2); return (n - 1) * n / np.maximum(g, 1e-5)
def limb(p, a, b, ra, rb): a, b = np.array(a, float), np.array(b, float); d = b - a; q = [p[k] - a[k] for k in range(3)]; t = np.clip((q[0] * d[0] + q[1] * d[1] + q[2] * d[2]) / (d @ d), 0, 1); return np.sqrt(sum((q[k] - d[k] * t) ** 2 for k in range(3))) - (ra + (rb - ra) * t)
INK = {k: np.full(N, 9.0, np.float32) for k in ('black', 'white', 'red')}
def on(fn, lo, hi, k, how='add', ink=None):
    """Put on (or taken out of) both sides at once: only where it is."""
    for s in ((1, -1) if lo[0] >= 0 and hi[0] > .01 and not (lo[0] == 0) else (1,)):
        b = box([min(s * lo[0], s * hi[0]) if s < 0 else lo[0], lo[1], lo[2]], [max(s * lo[0], s * hi[0]) if s < 0 else hi[0], hi[1], hi[2]]); x, y, z = at(b); v = fn((x * s, y, z)).astype(np.float32); F[b] = join(F[b], v, k) if how == 'add' else -join(-F[b], v, k)
        if ink: INK[ink][b] = np.minimum(INK[ink][b], np.broadcast_to(v, F[b].shape))
def path(points, ra, rb, k, how='add', ink=None):
    p = np.array(points, float); n = len(p) - 1; far = max(ra, rb) + 3 * k + .1
    for i in range(n): r0, r1 = ra + (rb - ra) * i / n, ra + (rb - ra) * (i + 1) / n; lo, hi = np.minimum(p[i], p[i + 1]) - far, np.maximum(p[i], p[i + 1]) + far; lo[0] = max(lo[0], .001); on(lambda q: limb(q, p[i], p[i + 1], r0, r1), lo, hi, k, how, ink)
def noise(size, seed, many=3):
    r = np.random.default_rng(seed); out = np.zeros(N, np.float32)
    for o in range(many): g = r.standard_normal(np.maximum(np.ceil((HI - LO) / (size / 2 ** o)).astype(int) + 3, 4)).astype(np.float32); out += ni.zoom(g, N / (np.array(g.shape) - 2.0), order=1)[:N[0], :N[1], :N[2]] * .5 ** o
    return out
def face(x, y): return 1.62 * np.sqrt(np.maximum(1 - (x / 4.75) ** 2 - ((y - .1) / 4.7) ** 2, 0)) + .15       # how far out the front of it is there

# the face: a bowl, its hollow side behind
F = np.maximum(ball((X, Y, Z), (0, .1, -.1), (4.75, 4.75, 1.85)), -ball((X, Y, Z), (0, .1, -.75), (4.25, 4.2, 1.75))).astype(np.float32); F = np.maximum(F, -.55 - Z)
on(lambda p: np.maximum(ball(p, (3.75, 3.75, .05), (1.5, 1.5, .75)), -.55 - p[2]), (2.0, 2.0, -.6), (5.5, 5.5, 1.1), .25); on(lambda p: ball(p, (3.92, 3.92, .85), (.98, .98, .62)), (2.6, 2.6, -.4), (5.3, 5.3, 1.8), .12, 'out', 'white'); path([(3.35, 3.3, .42), (3.75, 3.85, .42), (4.05, 4.45, .40)], .24, .05, .10)
# the word on its forehead: king
for y, w, r in ((3.55, 1.02, .17), (2.78, .78, .155), (1.98, 1.10, .17)): on(lambda p: limb(p, (-w, y + .05, face(w, y) + .06), (0, y, face(0, y) + .10), r * .8, r), (-1.7, y - .6, .5), (.02, y + .6, 2.6), .05, 'add', 'black'); on(lambda p: limb(p, (0, y, face(0, y) + .10), (w, y + .05, face(w, y) + .06), r, r * .7), (-.02, y - .6, .5), (1.7, y + .6, 2.6), .05, 'add', 'black')
on(lambda p: limb(p, (0, 3.55, face(0, 3.55) + .10), (0, 1.98, face(0, 2) + .10), .15, .15), (-.6, 1.4, .8), (.6, 4.1, 2.5), .05, 'add', 'black')
# eyebrows like fire, eyes like lamps
path([(.82, 1.25, 1.95), (1.35, 1.85, 1.98), (2.15, 2.02, 1.80), (2.95, 1.86, 1.42), (3.55, 2.15, 1.00)], .30, .10, .12, 'add', 'black'); path([(1.55, 1.95, 1.90), (1.95, 2.45, 1.70), (1.75, 2.80, 1.55)], .19, .04, .08, 'add', 'black'); path([(2.40, 2.00, 1.65), (2.85, 2.50, 1.30), (2.65, 2.90, 1.15)], .17, .04, .08, 'add', 'black')
on(lambda p: ball(p, (1.88, .72, 1.42), (1.10, 1.04, .70)), (.4, -.8, .2), (3.4, 2.2, 2.6), .18, 'add', 'white')
on(lambda p: np.sqrt((np.hypot(p[0] - 1.88, p[1] - .72) - .92) ** 2 + (p[2] - 1.92) ** 2) - .15, (.6, -.6, 1.2), (3.1, 2.0, 2.5), .07, 'add', 'black')
EYE = np.hypot(AX - 1.88, Y - .72) - .70; F = -join(-F, np.broadcast_to(EYE, N).astype(np.float32), .05)
# the nose, what it breathes through, and the lips
path([(.001, 1.55, 1.75), (.001, .4, 1.95), (.001, -.45, 2.18)], .34, .55, .30); on(lambda p: ball(p, (0, -.72, 2.25), (.98, .56, .58)), (-1.6, -1.7, 1.2), (1.6, .2, 3.1), .16, 'add', 'red'); on(lambda p: ball(p, (.62, -.80, 2.35), (.42, .36, .42)), (.05, -1.5, 1.6), (1.4, -.1, 3.1), .10, 'add', 'red')
for s in (1, -1): b = box((s * .46 - .5, -1.5, 1.9), (s * .46 + .5, -.4, 3.1)); F[b] = -join(-F[b], ball(at(b), (s * .46, -.95, 2.62), (.21, .16, .40)).astype(np.float32), .05)
on(lambda p: ball(p, (1.42, -1.52, 1.72), (1.50, .82, .74)), (.02, -2.8, .6), (3.4, -.2, 2.9), .16, 'add', 'white')
for q in ((1.05, -1.35), (1.55, -1.25), (2.05, -1.38), (1.30, -1.72), (1.85, -1.72)):
    for s in (1, -1): b = box((s * q[0] - .2, q[1] - .2, 1.6), (s * q[0] + .2, q[1] + .2, 2.9)); x, y, z = at(b); F[b] = -join(-F[b], np.broadcast_to(np.hypot(x - s * q[0], y - q[1]) - .075, F[b].shape).astype(np.float32) + np.maximum(2.12 + .30 * (1 - ((abs(q[0]) - 1.42) / 1.5) ** 2) - z, 0) * 2, .03)
# whiskers, and the fur, in curls
path([(2.55, -1.2, 1.55), (3.4, -.95, 1.30), (4.3, -1.05, .85), (5.0, -.70, .55)], .15, .04, .06); path([(2.55, -1.6, 1.45), (3.4, -1.65, 1.15), (4.2, -1.95, .70), (4.9, -1.80, .45)], .14, .04, .06)
for c, r, a0, d in (((3.55, .15), .72, .3, 1), ((3.75, -2.75), .74, 2.6, -1), ((2.85, -4.05), .66, 2.9, -1), ((4.25, 1.55), .55, .1, 1)):
    t = np.linspace(0, 1, 22); a = a0 + d * t * 8.6; rr = r * (1 - .86 * t); path([(c[0] + np.cos(u) * v, c[1] + np.sin(u) * v, max(face(c[0] + np.cos(u) * v, c[1] + np.sin(u) * v), .32) + .05) for u, v in zip(a, rr)], .17, .10, .05, 'add', 'white' if c[1] < 0 else None)
# the mouth: right through, wide enough to walk in
LIP = -2.10 + .055 * X ** 2; GAPE = np.maximum(np.maximum(Y - LIP, FLOOR - Y), AX - 2.55); GAPE = np.where(AX > 2.0, np.maximum(GAPE, np.hypot(np.maximum(AX - 2.0, 0), np.maximum(np.maximum(Y - LIP + .55, FLOOR + .55 - Y), 0)) - .55), GAPE); F = -join(-F, np.broadcast_to(GAPE, N).astype(np.float32), .07)
path([(.001, -2.02, 2.05), (1.0, -2.02, 2.02), (1.9, -1.88, 1.75), (2.6, -2.15, 1.35), (2.78, -3.2, 1.12), (2.62, -4.2, 1.12)], .17, .17, .06, 'add', 'red')
on(lambda p: np.maximum(ball(p, (0, -4.95, .75), (3.1, .95, 1.15)), p[1] - FLOOR), (-3.6, -5.9, -.55), (3.6, -4.3, 2.2), .10); F = np.maximum(F, -.55 - Z)
TEETH = np.full(N, 9.0, np.float32)
def tooth(x, y0, y1, r, z, bend=0.0):
    global F
    for s in (1, -1):
        for i in range(5): u, v = i / 5, (i + 1) / 5; c = lambda t: np.array([s * (x + bend * t * t), y0 + (y1 - y0) * t, z - .10 * t * t]); a, b_ = c(u), c(v); far = r + .25; b = box(np.minimum(a, b_) - far, np.maximum(a, b_) + far); w = limb(at(b), a, b_, r * (1 - u ** 1.5) + .012, r * (1 - v ** 1.5) + .012).astype(np.float32); TEETH[b] = np.minimum(TEETH[b], w); F[b] = join(F[b], w, .03)
tooth(1.18, -2.0, -3.45, .33, 1.92, .06); tooth(.40, -2.05, -2.55, .20, 2.02); tooth(1.85, -1.95, -2.55, .19, 1.70, .05); tooth(2.05, -4.45, -3.35, .28, 1.40, .10); tooth(1.45, -4.45, -4.05, .16, 1.62)
# stripes cut into it, that were black once
GROOVE = np.full(N, 9.0, np.float32)
for pts, w in (([(1.55, 3.95), (2.15, 3.35), (2.95, 3.05)], .20), ([(2.0, 4.3), (2.75, 3.75), (3.1, 3.35)], .14), ([(4.65, .55), (4.1, .72), (3.35, 1.02)], .18), ([(4.6, -.35), (4.2, -.45), (3.5, -.55)], .16), ([(3.6, -3.75), (3.2, -3.25), (2.95, -2.75)], .15), ([(.55, .95), (.95, .25), (.75, -.15)], .10)):
    for i in range(12):
        t = np.linspace(0, 1, 13); p = np.array([(1 - u) ** 2 * np.array(pts[0]) + 2 * u * (1 - u) * np.array(pts[1]) + u * u * np.array(pts[2]) for u in t]); a, b_ = p[i], p[i + 1]; r = w * np.sin(np.pi * (.12 + .86 * (i + .5) / 12)) ** .8
        for s in (1, -1):
            b = box((min(s * a[0], s * b_[0]) - .4, min(a[1], b_[1]) - .4, .0), (max(s * a[0], s * b_[0]) + .4, max(a[1], b_[1]) + .4, 2.8)); x, y, z = at(b); d = b_ - a; u = np.clip(((x * s - a[0]) * d[0] + (y - a[1]) * d[1]) / (d @ d), 0, 1); GROOVE[b] = np.minimum(GROOVE[b], np.broadcast_to(np.hypot(x * s - a[0] - d[0] * u, y - a[1] - d[1] * u) - r, F[b].shape))
F = np.where(Z > .1, F + .10 * np.clip(1 - np.maximum(GROOVE, 0) / .05, 0, 1) * (F > -.3), F).astype(np.float32)
# old, and it's been dropped
n1, n2 = noise(1.1, 1), noise(.30, 2, 2); F += .030 * n1 + .010 * n2 + .10 * np.clip(noise(.8, 3, 2) - 1.5, 0, 1); print('shape %.1fs' % (time.time() - T0), N)

# where it broke: the middle, the two sides, the jaw
def zig(v, seed, step=.55): r = np.random.default_rng(seed); k = np.arange(-7, 7.01, step); return np.interp(v, k, r.uniform(-1, 1, len(k)))
half = np.interp(Y[0, :, 0], [-6, -2.1, -.6, .8, 2.0, 3.4, 5], [1.9, 1.62, 1.18, .72, 1.55, 1.75, 1.35]).reshape(1, -1, 1); w = .10 * n1
right = X - half - .20 * zig(Y, 4) + w + .08 * zig(Z, 7, .4); left = -X - half - .20 * zig(Y, 5) + w + .08 * zig(Z, 8, .4); low = -2.95 - .95 * np.clip((1.95 - AX) / .15, 0, 1) - Y + .22 * zig(X, 6) + .07 * zig(Z, 9, .4) + w
PIECES = {'jaw': low, 'left': np.minimum(left, -low), 'right': np.minimum(right, -low), 'brow': np.minimum(np.minimum(-left, -right), -low)}   # (more than nothing: it's that one's)

out = open(D + '/tiger.bin', 'wb'); solid = (F < 0).astype(np.float32); wide = ni.gaussian_filter(solid, .30 / ST); near = ni.gaussian_filter(solid, .10 / ST)
def is_(M, a, soft=.09): return np.clip(1 - ni.map_coordinates(M, a.T, order=1, mode='nearest') / soft, 0, 1)
def keep(name, V, tiers):
    v, f, _, _ = marching_cubes(np.pad(V, 1, constant_values=1.0), 0.0); v = (v - 1).astype(np.float32); f = f.astype(np.int32)[:, ::-1]
    for many in tiers:
        a, b = (v, f) if len(f) <= many else fast_simplification.simplify(v, f, target_count=many, agg=4.0)
        t = a[b]; n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); nn = np.zeros_like(a)
        for k in range(3): np.add.at(nn, b[:, k], n)
        g = np.stack([ni.map_coordinates(GR[k], a.T, order=1, mode='nearest') for k in range(3)], 1); gn = g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        if (nn * gn).sum() < 0: b = b[:, ::-1]; nn = -nn
        whole = np.abs(ni.map_coordinates(F, a.T, order=1, mode='nearest')) < .035; nn = np.where(whole[:, None], gn, nn).astype(np.float32)                       # (off the shape itself where it's not a break)
        q = (a + nn * (.22 / ST)).T; q2 = (a + nn * (.07 / ST)).T; dark = np.clip(1.25 - 1.5 * ni.map_coordinates(wide, q, order=1, mode='nearest') - .7 * ni.map_coordinates(near, q2, order=1, mode='nearest'), 0, 1)
        col = np.stack([dark, (~whole).astype(np.float32), is_(GROOVE, a, .05), np.ones(len(a))], 1).astype(np.float32); ink = np.stack([is_(INK['black'], a), is_(INK['white'], a), is_(INK['red'], a), is_(TEETH, a, .16)], 1).astype(np.float32)
        p = (a * ST + LO).astype(np.float32); np.array([len(p), len(b)], np.int32).tofile(out); p.tofile(out); nn.astype(np.float32).tofile(out); col.tofile(out); ink.tofile(out); b.astype(np.int32).tofile(out); print(name, len(p), len(b), 'broken %.2f' % col[:, 1].mean(), '%.1fs' % (time.time() - T0))
GR = np.gradient(ni.gaussian_filter(F, 1.0))
for name in ('left', 'right', 'brow', 'jaw'): keep(name, np.maximum(F, .045 - PIECES[name]).astype(np.float32), (26000, 4200, 900))
seam = np.min([np.abs(p) for p in (np.where(low > -9, low, 9), np.where(-low > -.05, np.minimum(np.abs(left), np.abs(right)), 9))], axis=0)
keep('gold', np.maximum(F + .055 + .02 * n2, seam - .11).astype(np.float32), (14000, 3000, 400)); out.close()
