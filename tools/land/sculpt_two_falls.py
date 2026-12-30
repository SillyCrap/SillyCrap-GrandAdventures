#!/usr/bin/env python3
"""Sculpts the ice at Two Falls Camp: the fall that froze (still), and what the running one's spray has built up on the rock to either side of it (spray).
And the rock in the middle of the gorge (pillar): its tops are the land's own, to walk on, with the snow and the way; its sides are made here, and stand a hand out past them.
    godot --headless --path . --script res://tools/land/sculpt_two_falls.gd -- DIR ground      (first: how high scripts/world/falls_land.gd has its ground)
    python3 tools/land/sculpt_two_falls.py DIR [still spray pillar]
    godot --headless --path . --script res://tools/land/sculpt_two_falls.gd -- DIR             (assets/models/two_falls/*.res)
In the world's metres. What a volume says is more than nothing in the air, less in the ice. Ice is measured by how far it stands off the rock, whichever way the rock goes."""
import sys, time
import numpy as np
from scipy.ndimage import map_coordinates, distance_transform_edt, gaussian_filter
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt_hive import noise, stone, smooth, put, tidy, lone
from sculpt_bowl import volume, fewer, Vol

D = sys.argv[1] if len(sys.argv) > 1 else '.'
F = open(D + '/ground.bin', 'rb'); W, L, X0, Z0 = np.frombuffer(F.read(16), np.int32); GROUND = np.frombuffer(F.read(), np.float32).reshape(L, W)
STILL = np.array([72.6, -226.8]); OUT = np.array([-0.834, -0.552]); ACROSS = np.array([0.552, -0.834]); BROW = 55.0      # where it goes over the edge, which way that is, and how high
RUNS = 50.6; HEAD = 43.0; HALF = 3.2                                                                                    # the running one: where its middle is, how high its lip, and how far its water reaches to either side

PILLAR = (60.0, -250.0); LEDGE = 10.4; BRINK, BANK, TOP = 21.6, 27.0, 33.6                                             # the rock in the middle: falls_land.gd's


def ground(x, z): return map_coordinates(GROUND, [z - Z0, x - X0], order=1, mode='nearest')


class Rock:
    """How far off the rock something is, whichever way that is: on a cliff the heights alone won't tell you."""
    def __init__(s, lo, hi, st=0.25):
        s.lo, s.st = np.array(lo, float) - 2.0, st; n = np.ceil((np.array(hi, float) + 2.0 - s.lo) / st).astype(int) + 1; x, y, z = [s.lo[k] + np.arange(n[k]) * st for k in range(3)]
        gx, gz = np.meshgrid(x, z, indexing='ij'); g = ground(gx.ravel(), gz.ravel()).reshape(gx.shape); air = y[None, :, None] > g[:, None, :]
        s.d = gaussian_filter((distance_transform_edt(air) - distance_transform_edt(~air)).astype(np.float32) * st, 1.6)
    def off(s, p): return map_coordinates(s.d, ((p - s.lo) / s.st).T, order=1, mode='nearest')


ROCK = None


PLATES = {}


def ribs(u, down, *how):
    """[pipes], drawn once on a plate and looked up from there: there are a couple of hundred of them."""
    ST = 0.05; U, H = 13.0, 62.0
    if how not in PLATES: a, b = np.meshgrid(np.arange(-U, U + ST, ST), np.arange(-3.0, H, ST * 2), indexing='ij'); PLATES[how] = pipes(a.ravel(), b.ravel(), *how).reshape(a.shape).astype(np.float32)
    return map_coordinates(PLATES[how], [(u + U) / ST, (down + 3.0) / (ST * 2)], order=1, mode='nearest')


def pipes(u, down, seed, many, spread, long, wide, fore, start=(0.0, 0.0)):
    """Organ pipes: each comes down from where the water ran, gets thinner, wanders a little, and stops when it likes. [long], [wide], [fore] and [start] are from-to."""
    r = np.random.default_rng(seed); thick = np.zeros(len(u))
    for k in range(many):
        at = r.normal() * spread; s0 = r.uniform(*start); ln = r.uniform(*long); wd = r.uniform(*wide); fr = r.uniform(*fore) * np.exp(-(at / (spread * 2.2)) ** 2); a, b = r.uniform(0, 6.3, 2)
        t = np.clip((down - s0) / ln, 0, 1.2); wob = 0.35 * wd * np.sin(down * 0.31 + a) + 0.10 * np.sin(down * 1.3 + b); w = wd * np.clip(1.08 - 0.70 * t ** 2.2, 0.05, 2) * (1 + 0.10 * np.sin(down * 1.9 + a) + 0.05 * np.sin(down * 5.3 + b))
        q = np.clip(1 - ((u - at - wob) / w) ** 2, 0, 1); thick = np.maximum(thick, np.where((q > 0) & (down > s0) & (t < 1.0), fr * np.sqrt(q) * smooth(0, 1.6, down - s0) * np.clip(1.12 - t, 0, 1) ** 0.45, 0))
    return thick


def still(p):
    """Fifty-odd metres of it, off the block across the gorge from the camp, in three goes: each time it swells out over a ledge and hangs down past it in a curtain."""
    x, y, z = p.T; q = np.stack([x, z], 1) - STILL; u = q @ ACROSS; s = q @ OUT; down = BROW - y; off = ROCK.off(p); flat = np.stack([u, y * 0.22, u * 0], 1)
    half = 3.0 + 3.4 * smooth(4, 46, down) + 1.1 * noise(np.stack([y * 0.0 + np.sign(u) * 9, y, y * 0], 1), 0.13, 2, 5.0) + 0.6 * smooth(12, 16, down) * smooth(26, 18, down)
    edge = smooth(half + 1.3, half - 1.5, np.abs(u - 0.8 * np.sin(down * 0.09))); body = (0.30 + 1.05 * smooth(3, 30, down)) * edge
    a = (ribs(u, down, 3, 15, 2.7, (22, 62), (0.75, 1.5), (0.9, 2.4), (1.0, 9.0)) + 0.60 * ribs(u, down, 4, 90, 3.0, (5, 26), (0.22, 0.55), (0.35, 1.1), (1.0, 40.0)) + 0.40 * ribs(u, down, 5, 150, 3.2, (3, 13), (0.10, 0.24), (0.25, 0.6), (1.0, 48.0))) * edge
    b = 0.0 * u
    for k, (at, swell, seed) in enumerate(((14.5, 1.5, 21), (30.0, 1.9, 22))):                                           # (a ledge: it swells, and below it hangs)
        d = down - at - 0.8 * noise(flat, 0.35, 2, seed * 1.7); hang = 4.0 + 5.0 * np.clip(0.5 + noise(np.stack([u, u * 0, u * 0 + seed], 1), 0.75, 2, 3.0), 0, 1.3); t = np.clip(d / hang, 0, 2)
        fringe = np.where(t < 1, np.clip(1.05 - t, 0, 1) ** 0.6, 0) * smooth(-3.4, 0.2, d); teeth = 0.45 + 0.35 * np.abs(np.sin(u * 2.3 + 1.2 * noise(flat, 0.5, 1, seed) + k)) ** 0.7 + 0.30 * np.abs(np.sin(u * 6.1 + 1.9 * noise(flat, 0.8, 1, seed + 5.0))) ** 0.8; b = np.maximum(b, swell * fringe * teeth * smooth(half + 0.4, half - 1.6, np.abs(u)) + body)
    m = np.clip(0.5 + 0.5 * (a + 0.35 * body - b) / 0.5, 0, 1); thick = b * (1 - m) + (a + 0.35 * body) * m + 0.5 * m * (1 - m) * (np.minimum(a, b) > 0.05); thick = np.maximum(thick, body)
    thick = thick + (0.16 * noise(np.stack([x, y * 0.35, z], 1), 0.9, 2, 3.0) + 0.05 * noise(p, 2.6, 1, 9.0)) * np.clip(thick * 2, 0, 1); thick = np.where((thick > 0.02) & (s < 9.5), thick, -0.5) * smooth(-0.6, 2.4, down) - 0.12; ice = (off - thick) * 0.72
    f = STILL + OUT * 8.2; dx, dz = x - f[0], z - f[1]; r = np.hypot(dx, dz * 0.92); a = np.arctan2(dz, dx); foot = ground(x, z); heap = -4.4 + 11.5 * np.exp(-(r / (4.6 + 0.8 * np.sin(a * 3 + 1))) ** 1.25) + 0.55 * noise(p, 0.45, 2, 13.0) + 0.45 * np.abs(np.sin(a * 6.5 + 0.9 * noise(p, 0.3, 1, 2.0))) * smooth(0.5, 3.0, r)
    cone = (y - heap) * 0.42 + 0.9 * smooth(6.5, 9.5, r); k = 0.9; m = np.clip(0.5 + 0.5 * (cone - ice) / k, 0, 1); return np.maximum(cone * (1 - m) + ice * m - k * m * (1 - m), -(off + 0.9)).astype(np.float32)


def spray(p):
    """Either side of the water, and a skin of it behind."""
    x, y, z = p.T; u = x - RUNS; down = HEAD - y; off = ROCK.off(p); side = np.sign(u); au = np.abs(u); flat = np.stack([u, y * 0.2, side * 7], 1); inner = HALF + 0.15 + 0.5 * noise(np.stack([side * 9, y, y * 0], 1), 0.35, 2, 4.0) - 0.4 * smooth(2, 0, down)
    reach = 4.6 + 2.2 * smooth(2, 34, down) + 1.0 * noise(np.stack([side * 5, y, y * 0], 1), 0.16, 2, 8.0) + 0.8 * side * smooth(6, 14, down); grow = smooth(inner - 0.5, inner + 0.7, au) * smooth(reach + 1.6, reach - 0.8, au)
    body = (0.45 + 1.0 * smooth(2, 34, down)) * grow; thick = body
    fine = sum(0.6 * ribs(u - sd * (HALF + 1.9), down, 41 + k, 48, 1.4, (4, 20), (0.18, 0.45), (0.3, 1.0), (0.4, 32.0)) * (side == sd) for k, sd in enumerate((-1, 1))) * grow
    for k, sd in enumerate((-1, 1)):
        w = ribs((u - sd * (HALF + 2.0)) , down, 31 + k, 22, 1.25, (9, 46), (0.40, 0.95), (0.8, 2.1), (0.4, 9.0)) * smooth(inner - 0.2, inner + 0.6, au) * (side == sd); m = np.clip(0.5 + 0.5 * (w - thick) / 0.4, 0, 1); thick = thick * (1 - m) + np.maximum(w, thick) * m + 0.15 * m * (1 - m) * (w > 0.05)
    thick = thick + fine
    behind = (0.06 + 0.40 * smooth(12, 36, down) + 0.12 * noise(flat, 0.9, 2, 17.0)) * smooth(inner + 0.4, inner - 0.6, au) * smooth(1.5, 5.0, down); thick = np.maximum(thick, behind)
    thick = thick + (0.14 * noise(np.stack([x, y * 0.35, z], 1), 0.9, 2, 3.0) + 0.05 * noise(p, 2.6, 1, 9.0)) * np.clip(thick * 2, 0, 1); thick = np.where(thick > 0.03, thick, -0.5) * smooth(-0.3, 1.8, down) - 0.12; ice = (off - thick) * 0.72
    best = ice
    for sd, at, high, wide in ((-1, (42.2, -282.2), 5.2, 3.3), (1, (59.6, -282.6), 7.4, 3.0), (-1, (40.6, -277.6), 2.2, 2.4)):                                    # (and where it comes down again: heaps, licked round)
        dx, dz = x - at[0], z - at[1]; r = np.hypot(dx, dz); heap = 1.0 + high * np.exp(-(r / wide) ** 1.6) + 0.35 * noise(p, 0.5, 2, 13.0); cone = (y - heap) * 0.5 + 0.9 * smooth(wide * 1.3, wide * 2.0, r); k = 0.8; m = np.clip(0.5 + 0.5 * (cone - best) / k, 0, 1); best = cone * (1 - m) + best * m - k * m * (1 - m)
    return np.maximum(best, -(off + 0.9)).astype(np.float32)


def pillar(p):
    """What the river's left standing: a crown, and the ledge half round it (by the south, 0 in the east) that the way goes over on, both on the one stock."""
    x, y, z = p.T; dx, dz = x - PILLAR[0], z - PILLAR[1]; far = np.hypot(dx, dz); a = np.arctan2(dz, dx); a = np.where(a > -np.pi / 2, a, a + 2 * np.pi); jag, _ = stone(p, 1.0, 6.0); big, _ = stone(p * np.array([1, 0.5, 1]), 2.3, 15.0)
    way = np.linspace(0, np.pi, 40); on = np.interp(a, way, ground(PILLAR[0] + 8.65 * np.cos(way), PILLAR[1] + 8.65 * np.sin(way)))      # (the way's own height, whatever the road made of it)
    below = np.maximum(on - y, 0); swing = 1 + 0.05 * np.sin(2 * a + 0.7) + 0.04 * np.sin(3 * a + 2.0 + y * 0.08); calm = smooth(-0.5, 3.0, below)      # (where the way is it doesn't stick out into it)
    crown = far - np.interp(y, (-4.0, 6.0, 16.0, 22.0, 27.0, 30.0, TOP), (13.5, 11.0, 8.7, 7.0, 6.7, 6.6, 6.4)) * (1 + (swing - 1) * smooth(0, 3, below)) + (0.75 * jag + 0.50 * big) * (0.45 + 0.55 * calm)
    crown = np.maximum(crown * 0.92, y - TOP + 0.20 + 0.06 * noise(p, 0.5, 2, 3.0))
    ledge = far - np.interp(below, (0.0, 1.5, 5.0, 10.0, 16.0, 24.0, 32.0), (11.7, 12.0, 12.3, 12.7, 13.8, 15.4, 18.0)) * (1 + (swing - 1) * smooth(1, 8, below)) + (0.70 * jag + 0.55 * big) * (0.35 + 0.65 * smooth(0.0, 2.5, below))
    ends = np.where(a > np.pi / 2, a - np.pi - 0.30, -0.36 - a) * np.maximum(far, 4.0) - 0.10 * below + 0.6 * jag + 0.4 * big; ledge = np.maximum(np.maximum(ledge, ends) * 0.92, y - on + 0.16 + 0.05 * noise(p, 0.6, 2, 9.0))
    k = 0.45; h = np.clip(0.5 + 0.5 * (ledge - crown) / k, 0, 1); return (ledge + (crown - ledge) * h - k * h * (1 - h) * smooth(0.0, 1.5, below)).astype(np.float32)


def keep(name, vol, tiers, wet):
    """What's to be seen of it, with snow on it, how much sky it gets, how thick it is and how wet: near, from further off (and on phones), and to stand on."""
    o = open(D + '/%s.bin' % name, 'wb'); g = vol.v; g[0], g[-1], g[:, 0], g[:, -1], g[:, :, 0], g[:, :, -1] = 4, 4, 4, 4, 4, 4; v, f = vol.surface(); hid = ROCK.off(v) < -0.35; f = f[~hid[f].all(1)]; f = lone(f, len(v), 250); v, f = tidy(v, f)
    for many, agg in tiers:
        p, i = fewer(v, f, many, agg); p, i = tidy(p, i); n, i = vol.out(p, i); seen = vol.open(p, n, (0.4, 0.9, 1.8, 3.4, 6.0, 9.0)); w = noise(p, 0.16, 2, 19.0); w2 = noise(p, 0.6, 2, 29.0); damp = wet(p)
        snow = smooth(0.46, 0.80, n[:, 1] + 0.18 * w2) * smooth(-0.55, 0.0, w + 0.3 * w2 + 0.25) * (1 - 0.85 * damp); deep = np.ones(len(p))
        for t in (0.5, 1.0, 1.8, 3.0): deep = np.minimum(deep, np.where(vol.at(p - n * t) < 0, 1.0, t / 3.0))
        if name == 'pillar': none = p[:, 0] * 0; snow = smooth(0.50, 0.78, n[:, 1] + 0.22 * w2) * smooth(-0.30, 0.25, w + 0.35 * w2 + 0.42) * smooth(0.10, 0.42, seen); put(o, p.astype(np.float32), n.astype(np.float32), np.stack([none, none, snow, none], 1).astype(np.float32), np.stack([none, -(1 - seen) * 0.9], 1).astype(np.float32), i.astype(np.int32)); print('  ', name, many, len(p), len(i), flush=True); continue
        put(o, p.astype(np.float32), n.astype(np.float32), np.stack([snow, seen, deep, damp], 1).astype(np.float32), np.stack([np.clip((vol.at(p + n * 0.36) - 0.26) / 0.22, -1, 1), -(1 - seen) * 0.9], 1).astype(np.float32), i.astype(np.int32)); print('  ', name, many, len(p), len(i), 'open', seen.mean().round(2), 'snow', snow.mean().round(2), flush=True)
    o.close()


if __name__ == '__main__':
    t = time.time()
    for name in sys.argv[2:] or ['still', 'spray', 'pillar']:
        if name == 'still': e = STILL + OUT * 5.0; lo, hi, st = (e[0] - 11.5, -7.0, e[1] - 11.5), (e[0] + 12.5, BROW + 3.0, e[1] + 12.5), 0.20; fn, wet = still, lambda p: 0 * p[:, 0]
        elif name == 'pillar': lo, hi, st = (PILLAR[0] - 19, -4.0, PILLAR[1] - 19), (PILLAR[0] + 19, TOP + 1.0, PILLAR[1] + 19), 0.24; fn, wet = pillar, lambda p: 0 * p[:, 0]
        else: lo, hi, st = (36.0, -2.0, -290.5), (65.0, HEAD + 1.5, -274.0), 0.18; fn, wet = spray, lambda p: smooth(HALF + 1.6, HALF + 0.3, np.abs(p[:, 0] - RUNS)) * smooth(-0.35, 0.25, noise(p, 0.7, 2, 6.0) + 0.2)
        ROCK = Rock(lo, hi); lo, hi = np.array(lo), np.array(hi); keep(name, Vol(volume(fn, lo, hi, st, 1.4), lo, st), ((52000, 4.0), (9000, 5.0), (3600, 6.0)) if name == 'still' else ((64000, 5.0), (11000, 6.0), (9000, 7.0)) if name == 'pillar' else ((36000, 4.0), (7000, 5.0), (2600, 6.0)), wet); print(name, round(time.time() - t, 1), 's', flush=True)
