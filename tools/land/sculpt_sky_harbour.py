#!/usr/bin/env python3
"""Sculpts Cloud Dock's floating harbour: two mountains that lost their footing, with a harbour on top, and the crumbs that float round them.
    python3 tools/land/sculpt_sky_harbour.py DIR [a b crumbs]      then      godot --headless --path . --script res://tools/land/sculpt_sky_harbour.gd -- DIR
In the world's metres, where they are when they aren't bobbing. Angles go round from east (0) by the south (90). The tables say what's where: scripts/world/sky_harbour.gd builds
on it and reads the same numbers out of what this writes (heights and all), so change them here and run it again."""
import sys, time, json
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt_hive import noise, blocks, smooth, put, tidy, lone, round_
from sculpt_bowl import volume, fewer, Vol

# mid: where; top: the yard's height; rim: how far out by angle; crags: x, z, how far round, how high over the yard; ledges: x, z, radius, how high over the yard;
# stream: a line of points it's cut along (x, z), and how high over the yard it starts
ISLES = {
    'a': {'mid': (206.0, -54.5), 'top': 34.62, 'deep': 47.0, 'seed': 5.0,
          'rim': [(0, 26.6), (24, 28.4), (48, 25.4), (72, 28.0), (96, 26.2), (122, 29.6), (150, 27.4), (172, 26.0), (194, 26.6), (216, 28.6), (240, 25.0), (262, 23.4), (284, 23.6), (308, 26.8), (334, 29.4)],
          'crags': [(196.0, -33.6, 9.6, 17.5), (186.4, -39.8, 7.4, 11.0), (206.6, -29.6, 7.2, 12.0), (224.8, -32.6, 5.6, 7.5)],
          'ledges': [(217.0, -39.6, 9.6, 2.9), (207.4, -38.0, 4.2, 6.9)], 'stream': [], 'falls': None},
    'b': {'mid': (297.0, -49.3), 'top': 37.31, 'deep': 58.0, 'seed': 21.0,
          'rim': [(0, 33.5), (20, 36.4), (44, 32.0), (66, 33.8), (90, 30.4), (112, 33.6), (138, 30.6), (160, 32.6), (182, 28.6), (204, 31.8), (228, 33.2), (250, 29.6), (270, 28.8), (290, 29.8), (314, 33.6), (338, 31.4)],
          'crags': [(318.0, -29.0, 10.6, 24.0), (308.0, -24.0, 8.4, 16.0), (326.6, -38.0, 7.4, 13.0), (277.4, -27.4, 7.0, 8.5)],
          'ledges': [(296.0, -34.6, 13.6, 4.2), (311.4, -33.4, 5.6, 10.8)], 'stream': [(319.0, -40.6), (315.0, -46.0), (316.6, -52.6), (313.4, -59.6), (318.6, -66.4), (325.4, -72.6), (331.0, -78.0)], 'falls': (0.55, 1.35)},
}
# the crumbs: x, top, z, how big, how deep
CRUMBS = {'pine': (258.5, 46.0, -25.5, 6.4, 19.0), 'under': (250.0, 22.0, -70.0, 7.4, 22.0), 'west': (234.0, 28.0, -94.5, 4.8, 15.0), 'far': (340.0, 47.0, -90.0, 5.4, 17.0), 'high': (228.0, 55.0, -16.0, 4.2, 14.0), 'low': (278.0, 17.0, -8.0, 6.0, 18.0), 'pebble': (243.0, 40.0, -40.5, 2.2, 6.4)}
rims = {k: round_(v['rim']) for k, v in ISLES.items()}


def stone(p, big=1.0):
    """Granite, broken in upright blocks: how far each sticks out, with the cracks between them, and the odd bed right through."""
    shake = 0.6 * big * np.stack([noise(p, 0.13, 2, 3.0), 0.5 * noise(p, 0.13, 2, 23.0), noise(p, 0.13, 2, 43.0)], 1); a, c, own = blocks(p + shake, (4.0 * big, 10.5 * big, 4.0 * big), 5); b, d, _ = blocks(p + 50, (1.7 * big, 3.6 * big, 1.7 * big), 6)
    beds = np.abs(((p[:, 1] + 0.13 * p[:, 0] - 0.08 * p[:, 2] + 0.7 * noise(p, 0.08, 2, 9.0)) / (4.3 * big)) % 1.0 - 0.5)
    return 1.05 * big * a + 0.40 * big * b + 0.09 * noise(p, 1.1, 2, 40.0) + 0.60 * big * np.exp(-(c / 0.05) ** 2) + 0.20 * big * np.exp(-(d / 0.07) ** 2) + 0.26 * big * smooth(0.07, 0.0, beds), own


def under(p, q, top, deep, seed):
    """How far below the underside a point is: a mountain the wrong way up, hanging in horns and ribs."""
    flat = np.stack([p[:, 0], p[:, 0] * 0, p[:, 2]], 1); w = 1 - np.abs(noise(flat, 2.3 / deep, 2, seed)) * 1.9; w2 = 1 - np.abs(noise(flat, 6.5 / deep, 2, seed + 7)) * 1.8; big = 0.5 + 0.5 * noise(flat, 1.6 / deep, 1, seed + 19)
    body = np.clip(1 - q, 0, 1) ** 0.66; horn = np.clip(w, 0, 1) ** 1.5; bottom = top - 0.12 * deep - 0.90 * deep * body * (0.20 + 0.62 * horn * (0.55 + 0.75 * big) + 0.26 * np.clip(w2, -0.3, 1)); return (bottom - p[:, 1]) / (1.0 + 1.5 * smooth(0.0, 0.6, body))


def along(x, z, line):
    """How far off the stream's middle, and how far down it (0..1)."""
    best = np.full(len(x), 99.0); how = np.zeros(len(x)); pts = np.array(line); long = np.hypot(*np.diff(pts, axis=0).T); start = np.concatenate([[0], np.cumsum(long)])
    for k, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
        e = b - a; t = np.clip(((x - a[0]) * e[0] + (z - a[1]) * e[1]) / (e @ e), 0, 1); d = np.hypot(x - a[0] - e[0] * t, z - a[1] - e[1] * t); near = d < best; best = np.where(near, d, best); how = np.where(near, (start[k] + long[k] * t) / start[-1], how)
    return best, how


def bend(line, times=3):
    pts = np.array(line, float)
    for _ in range(times): q = 0.75 * pts[:-1] + 0.25 * pts[1:]; r = 0.25 * pts[:-1] + 0.75 * pts[1:]; pts = np.concatenate([pts[:1], np.stack([q, r], 1).reshape(-1, 2), pts[-1:]])
    return pts


for I in ISLES.values(): I['line'] = bend(I['stream']) if I['stream'] else []


def crag(x, z, I, own):
    """How high the crags stand over the yard here: sharp ones, each block broken off at its own height."""
    out = np.zeros(len(x)); flat = np.stack([x, x * 0, z], 1)
    for cx, cz, r, high in I['crags']:
        far = np.hypot(x - cx, z - cz) / r; body = np.clip(1.35 - far * 1.12, 0, 1); body = body ** 0.80
        out = np.maximum(out, high * body * (0.80 + 0.26 * own[:, 0] + 0.18 * noise(flat, 0.23, 2, 71.0)))
    return out


def isle(name):
    I = ISLES[name]; (mx, mz), top, deep = I['mid'], I['top'], I['deep']; rim = rims[name]
    def fn(p):
        x, y, z = p.T; jag, own = stone(p, 1.45); dx, dz = x - mx, z - mz; a = np.degrees(np.arctan2(dz, dx)) % 360; far = np.hypot(dx, dz); R = rim(a); low = smooth(top - 0.35, top - 2.2, y)
        flat = np.stack([x, x * 0, z], 1); R = R + 1.5 * noise(flat, 0.085, 2, I['seed'] + 3.0); butt = 2.6 * noise(flat, 0.115, 2, I['seed'] + 13.0) * smooth(top - 1.0, top - 6.0, y)
        side = far - R - butt - 1.1 * smooth(top - 0.4, top - 1.8, y) + 1.3 * smooth(top - 4.0, top - 13.0, y) + (0.12 + 1.0 * low) * jag                      # the edge: a brow, then in under it
        h = crag(x + 1.6 * own[:, 1], z + 1.6 * own[:, 2], I, own); wild = smooth(0.4, 2.0, h); ground = top - 0.10 + (0.16 * noise(p, 0.30, 2, 9.0) - 0.04) * smooth(R - 7.0, R - 2.0, far) + h
        steep = 1.0 + 1.3 * wild; out = np.maximum(np.maximum((y - ground + 0.85 * wild * jag) / steep, side), under(p, far / (R + 1.0), top, deep, I['seed']) + 0.95 * jag)
        for cx, cz, r, up in I['ledges']:                                                                                                             # terraces, level on top
            d = np.hypot(x - cx, z - cz); lie_ = np.stack([x, x * 0, z], 1); wob = 0.55 * noise(lie_, 0.22, 2, 31.0); out_ = 0.9 + 1.5 * np.abs(noise(lie_, 0.17, 2, 57.0)); wall = d - r - wob - 0.22 * (top + up - y) - out_ * smooth(top + up - 0.5, top + up - 1.6, y) + 0.95 * jag * smooth(top + up - 0.15, top + up - 0.9, y)
            out = np.maximum(out, np.minimum(np.minimum(r - 0.8 + wob - d, y - top - up), 7.0 - (y - top - up))); out = np.minimum(out, np.maximum(np.maximum(y - top - up, wall), np.maximum(side, top - 4.0 - y)))
        if len(I['line']):                                                                                                                            # the stream's bed, and the notch it leaves by
            d, how = along(x, z, I['line']); wide = 1.15 + 0.9 * how; bed = top - 0.62 - 0.35 * how; cut = np.minimum(np.minimum(wide - d + 0.30 * jag, (y - bed) * 0.8), 2.4 - (y - top)); out = np.maximum(out, cut)
        return out.astype(np.float32)
    r = max(v for _, v in I['rim']) + 3.5; high = max(c[3] for c in I['crags']) * 1.25 + 3.0
    return fn, np.array([mx - r, top - deep * 1.16, mz - r]), np.array([mx + r, top + high, mz + r])


def crumb(name):
    cx, top, cz, big, deep = CRUMBS[name]; seed = sum(map(ord, name)) * 0.37 % 40
    def fn(p):
        x, y, z = p.T; jag, _ = stone(p + seed * 3, 0.50 + 0.07 * big); dx, dz = x - cx, z - cz; far = np.hypot(dx, dz); a = np.arctan2(dz, dx); R = big * (1 + 0.13 * np.sin(2 * a + seed) + 0.09 * np.sin(3 * a + seed * 2)); w = noise(np.stack([x, x * 0, z], 1), 0.9 / big, 2, seed)
        g = top - 0.10 + 0.16 * big * w - 0.30 * big * (far / R) ** 2.2; return np.maximum(np.maximum(y - g + 0.3 * jag, far - R + (0.35 + 0.65 * smooth(top - 0.3, top - 1.8, y)) * jag), under(p, far / (R + 0.5), top, deep, seed) + 0.8 * jag).astype(np.float32)
    return fn, np.array([cx - big * 1.6, top - deep * 1.18, cz - big * 1.6]), np.array([cx + big * 1.6, top + 0.35 * big + 1.2, cz + big * 1.6])


def lie(p, n, seen, name=None):
    """What's on it: snow where it's level and open, moss and grass where the snow's gone, wet along the stream; bare where the harbour stands."""
    up = n[:, 1]; w = noise(p, 0.11, 2, 19.0); w2 = noise(p, 0.45, 2, 29.0); calm = np.zeros(len(p)); wet = np.zeros(len(p))
    if name:
        I = ISLES[name]; far = np.hypot(p[:, 0] - I['mid'][0], p[:, 2] - I['mid'][1])
        if len(I['line']): d, how = along(p[:, 0], p[:, 2], I['line']); wet = smooth(2.6, 1.0, d) * (p[:, 1] > I['top'] - 9)
        calm = smooth(0.35, 0.1, np.abs(p[:, 1] - I['top'] + 0.1)) * smooth(30.0, 18.0, far + 7.0 * w)
    snow = smooth(0.52, 0.80, up + 0.22 * w) * smooth(-0.25, 0.30, w + 0.35 * w2 + 0.46 - 0.14 * calm) * smooth(0.12, 0.45, seen) * (1 - wet)
    green = 0.55 * smooth(0.42, 0.75, up + 0.22 * w2) * smooth(-0.35, 0.2, w2) * (1 - snow) * (1 - wet); return snow, green, wet


def keep(o, vol, tiers, name=None, reach=(0.5, 1.0, 2.0, 3.6, 6.0, 9.0)):
    g = vol.v; g[0], g[-1], g[:, 0], g[:, -1], g[:, :, 0], g[:, :, -1] = 4, 4, 4, 4, 4, 4; v, f = vol.surface(); f = lone(f, len(v), 600); v, f = tidy(v, f)
    for many, agg in tiers:
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, reach); snow, green, wet = lie(p, n, seen, name)
        put(o, p.astype(np.float32), n.astype(np.float32), np.stack([p[:, 0] * 0, wet, snow, np.clip(green, 0, 1)], 1).astype(np.float32), np.stack([p[:, 0] * 0, -(1 - seen) * 0.9], 1).astype(np.float32), i.astype(np.int32)); print('  ', name, many, len(p), len(i), 'open', seen.mean().round(2), 'snow', snow.mean().round(2), flush=True)


def heights(vol, lo, hi, step=0.5):
    """How high the top is, every half a metre (-1000: there's nothing there)."""
    xs, zs = np.arange(lo[0], hi[0], step), np.arange(lo[2], hi[2], step); ys = np.arange(hi[1] - 0.2, lo[1], -vol.st); out = np.full((len(zs), len(xs)), -1000.0, np.float32); X, Z = np.meshgrid(xs, zs); before = np.full(X.shape, 4.0)
    for y in ys:
        d = vol.at(np.stack([X.ravel(), np.full(X.size, y), Z.ravel()], 1)).reshape(X.shape); hit = (out < -999) & (d <= 0); out[hit] = (y + vol.st * (-d / np.maximum(before - d, 1e-6)))[hit]; before = d
    return out


def covered(vol, h, lo, name, step=0.5):
    """What lies on the top at the same points as heights(): snow, green, wet, so that the game knows what's underfoot (prints, puffs, what grows)."""
    zs, xs = np.nonzero(h > -999); p = np.stack([lo[0] + xs * step, h[zs, xs], lo[2] + zs * step], 1).astype(np.float32); e = 0.45; n = np.stack([vol.at(p + np.eye(3)[k] * e) - vol.at(p - np.eye(3)[k] * e) for k in range(3)], 1); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    seen = vol.open(p, n, (0.5, 1.0, 2.0, 3.6, 6.0, 9.0)); out = np.zeros((3,) + h.shape, np.float32)
    for k, a in enumerate(lie(p, n, seen, name)): out[k][zs, xs] = a
    return out


if __name__ == '__main__':
    d = sys.argv[1]; what = sys.argv[2:] or ['a', 'b', 'crumbs']; t = time.time()
    for name in ISLES:
        if name not in what: continue
        fn, lo, hi = isle(name); st = 0.40; vol = Vol(volume(fn, lo, hi, st, 2.2), lo, st); o = open(d + '/%s.bin' % name, 'wb'); h = heights(vol, lo, hi)
        keep(o, vol, ((170000 if name == 'b' else 130000, 5.0), (26000, 6.0), (22000, 7.0)), name); o.close(); np.concatenate([h[None], covered(vol, h, lo, name)]).astype(np.float32).tofile(d + '/%s_h.bin' % name); json.dump({'from': [float(lo[0]), float(lo[2])], 'size': [h.shape[1], h.shape[0]], 'step': 0.5}, open(d + '/%s_h.json' % name, 'w')); print(name, round(time.time() - t, 1), 's', flush=True)
    if 'crumbs' in what:
        o = open(d + '/crumbs.bin', 'wb')
        for name in CRUMBS: fn, lo, hi = crumb(name); st = 0.10 + 0.022 * CRUMBS[name][3]; vol = Vol(volume(fn, lo, hi, st, 1.6), lo, st); keep(o, vol, ((22000, 5.0), (3000, 6.0)))
        o.close(); print('crumbs', round(time.time() - t, 1), 's', flush=True)
    plan = {k: {'mid': I['mid'], 'top': I['top'], 'ledges': I['ledges'], 'crags': I['crags'], 'stream': np.array(I['line']).round(3).tolist(), 'rim': [[I['mid'][0] + np.cos(np.radians(a)) * float(rims[k](a)), I['mid'][1] + np.sin(np.radians(a)) * float(rims[k](a))] for a in range(0, 360, 4)]} for k, I in ISLES.items()}
    json.dump({'isles': plan, 'crumbs': CRUMBS}, open(d + '/plan.json', 'w'))
