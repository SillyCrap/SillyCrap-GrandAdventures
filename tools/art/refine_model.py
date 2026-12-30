#!/usr/bin/env python3
"""Makes a model light enough for the game out of a full-size scan or export, without losing what was modelled on it: fewer triangles, a new layout for its skin, and everything that got
left out (fur, wrinkles, chips) baked into a normal map from the full-size one.

  python3 tools/art/refine_model.py full.obj full.png out.glb --triangles 50000 --size 2048 [--tall 1.0] [--name Guru]

Needs numpy, scipy, numba, fast_simplification, xatlas, trimesh, Pillow. The model comes out standing on y = 0 and [--tall] metres high, in the middle of x and z as it was.
"""
import argparse, sys, time
import numpy as np
from scipy.spatial import cKDTree
from numba import njit, prange
from PIL import Image

Image.MAX_IMAGE_PIXELS = None


def read_obj(path):
    v, vt, f = [], [], []
    with open(path, "rb") as h:
        for line in h:
            if line.startswith(b"v "): v.append(line[2:])
            elif line.startswith(b"vt "): vt.append(line[3:])
            elif line.startswith(b"f "): f.append(line[2:])
    nv = len(v[0].split())
    V = np.fromstring(b" ".join(v), sep=" ").reshape(-1, nv)[:, :3]; nt = len(vt[0].split())
    T = np.fromstring(b" ".join(vt), sep=" ").reshape(-1, nt)[:, :2]
    parts = f[0].split()[0].count(b"/") + 1
    many = np.array([len(x.split()) for x in f[:1000]])
    if not (many == 3).all(): sys.exit("only triangles, please")
    F = np.fromstring(b" ".join(f).replace(b"/", b" "), sep=" ", dtype=np.int64).reshape(-1, 3, parts)
    return V, T, F[:, :, 0] - 1, F[:, :, 1] - 1


def normals(V, F):
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); out = np.zeros_like(V)
    for k in range(3): np.add.at(out, F[:, k], n)
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)


@njit(cache=True)
def raster(uv, F, size, tri, bary):
    for t in range(F.shape[0]):
        x0, y0 = uv[F[t, 0]] * size - 0.5; x1, y1 = uv[F[t, 1]] * size - 0.5; x2, y2 = uv[F[t, 2]] * size - 0.5
        d = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(d) < 1e-12: continue
        for y in range(max(0, int(np.floor(min(y0, y1, y2)) - 1)), min(size - 1, int(np.ceil(max(y0, y1, y2)) + 1)) + 1):
            for x in range(max(0, int(np.floor(min(x0, x1, x2)) - 1)), min(size - 1, int(np.ceil(max(x0, x1, x2)) + 1)) + 1):
                a = ((y1 - y2) * (x - x2) + (x2 - x1) * (y - y2)) / d; b = ((y2 - y0) * (x - x2) + (x0 - x2) * (y - y2)) / d; c = 1.0 - a - b; low = min(a, b, c)
                if low >= -1e-6 or (low > -0.35 and tri[y, x] < 0): tri[y, x] = t; bary[y, x, 0] = a; bary[y, x, 1] = b; bary[y, x, 2] = c


@njit(parallel=True, cache=True)
def nearest(P, N, near, V, F, start, faces, FN):
    """The place on the full-size model each point of the light one stands for: [face, how far between its corners]."""
    many = P.shape[0]; out = np.full(many, -1, np.int64); w = np.zeros((many, 3))
    for i in prange(many):
        best = 1e30
        for ask in range(2):
            for k in range(near.shape[1]):
                for j in range(start[near[i, k]], start[near[i, k] + 1]):
                    f = faces[j]
                    if ask == 0 and FN[f, 0] * N[i, 0] + FN[f, 1] * N[i, 1] + FN[f, 2] * N[i, 2] < 0.1: continue
                    a = V[F[f, 0]]; e0 = V[F[f, 1]] - a; e1 = V[F[f, 2]] - a; q = P[i] - a
                    d00 = (e0 * e0).sum(); d01 = (e0 * e1).sum(); d11 = (e1 * e1).sum(); d20 = (q * e0).sum(); d21 = (q * e1).sum(); den = d00 * d11 - d01 * d01
                    if den < 1e-24: continue
                    v = (d11 * d20 - d01 * d21) / den; u = (d00 * d21 - d01 * d20) / den; v = min(max(v, 0.0), 1.0); u = min(max(u, 0.0), 1.0); s = u + v
                    if s > 1.0: u /= s; v /= s
                    r = q - e0 * v - e1 * u; dd = (r * r).sum()
                    if dd < best: best = dd; out[i] = f; w[i, 0] = 1.0 - u - v; w[i, 1] = v; w[i, 2] = u
            if out[i] >= 0: break
    return out, w


def look_up(img, uv):
    h, w = img.shape[:2]; x = (uv[:, 0] % 1.0) * w - 0.5; y = (1.0 - uv[:, 1] % 1.0) * h - 0.5
    x0 = np.floor(x).astype(np.int64); y0 = np.floor(y).astype(np.int64); fx = (x - x0)[:, None]; fy = (y - y0)[:, None]; g = lambda a, b: img[np.clip(b, 0, h - 1), np.clip(a, 0, w - 1)]
    return (g(x0, y0) * (1 - fx) + g(x0 + 1, y0) * fx) * (1 - fy) + (g(x0, y0 + 1) * (1 - fx) + g(x0 + 1, y0 + 1) * fx) * fy


def grown(img, has):
    """What's between the islands: the nearest thing that's on one, so that smaller versions of the picture don't pick up the background."""
    from scipy.ndimage import distance_transform_edt
    i = distance_transform_edt(~has, return_distances=False, return_indices=True); return img[i[0], i[1]]


def bake(V, F, colour, v, f, size, say=lambda *a: None, HN=None):
    """Lays the light model (v, f) out and paints on it what the full one (V, F) looks like there. colour(faces, weights) gives the full one's colour at places on it.
    Returns corners, triangles, normals, tangents (with their hand), uv, the skin and the normal map."""
    import xatlas
    vm, f, uv = xatlas.parametrize(v.astype(np.float32), f.astype(np.uint32)); v = v[vm].astype(np.float64); f = f.astype(np.int64); say("laid out:", len(v), "corners")
    un, back = np.unique(np.round(v * 1e6).astype(np.int64), axis=0, return_inverse=True); back = back.ravel(); w0 = np.zeros((len(un), 3)); w0[back] = v; n = normals(w0, back[f])[back]
    if HN is None: HN = normals(V, F)
    FN = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); FN /= np.maximum(np.linalg.norm(FN, axis=1, keepdims=True), 1e-12)
    order = np.argsort(F.ravel(), kind="stable"); faces = (order // 3).astype(np.int64); start = np.zeros(len(V) + 1, np.int64); np.add.at(start, F.ravel() + 1, 1); start = np.cumsum(start)
    tri = np.full((size, size), -1, np.int64); bary = np.zeros((size, size, 3)); raster(uv.astype(np.float64), f, size, tri, bary); has = tri >= 0; t = tri[has]; b = bary[has]; say("%.0f%% of the skin used" % (has.mean() * 100))
    at = (v[f[t]] * b[:, :, None]).sum(1); no = (n[f[t]] * b[:, :, None]).sum(1); no /= np.maximum(np.linalg.norm(no, axis=1, keepdims=True), 1e-12)
    near = cKDTree(V).query(at, k=8, workers=-1)[1]; hit, w = nearest(at, no, near, V, F, start, faces, FN); say("found where it all came from")
    col = colour(hit, w); hn = (HN[F[hit]] * w[:, :, None]).sum(1); hn /= np.maximum(np.linalg.norm(hn, axis=1, keepdims=True), 1e-12)
    # the way the skin runs, at every corner
    e1 = v[f[:, 1]] - v[f[:, 0]]; e2 = v[f[:, 2]] - v[f[:, 0]]; d1 = uv[f[:, 1]] - uv[f[:, 0]]; d2 = uv[f[:, 2]] - uv[f[:, 0]]; r = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]; r = np.where(np.abs(r) < 1e-14, 1e-14, r)[:, None]
    ta = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r; ta /= np.maximum(np.linalg.norm(ta, axis=1, keepdims=True), 1e-12); area = np.linalg.norm(np.cross(e1, e2), axis=1, keepdims=True); tan = np.zeros_like(v)
    for k in range(3): np.add.at(tan, f[:, k], ta * area)
    hand = np.where(r[:, 0] < 0, -1.0, 1.0); sign = np.zeros(len(v)); [np.add.at(sign, f[:, k], hand) for k in range(3)]; sign = np.where(sign < 0, -1.0, 1.0)
    tan -= n * (tan * n).sum(1, keepdims=True); tan /= np.maximum(np.linalg.norm(tan, axis=1, keepdims=True), 1e-12)
    tp = (tan[f[t]] * b[:, :, None]).sum(1); tp -= no * (tp * no).sum(1, keepdims=True); tp /= np.maximum(np.linalg.norm(tp, axis=1, keepdims=True), 1e-12); bp = np.cross(no, tp) * sign[f[t, 0]][:, None]
    tn = np.stack([(hn * tp).sum(1), (hn * bp).sum(1), np.maximum((hn * no).sum(1), 0.15)], 1); tn /= np.linalg.norm(tn, axis=1, keepdims=True)
    A = np.zeros((size, size, 3)); A[has] = col; A = grown(A, has); M = np.zeros((size, size, 3)); M[..., 2] = 1.0; M[has] = tn; M = grown(M, has)
    pic = lambda a: Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8)[::-1]); return v, f, n, np.concatenate([tan, sign[:, None]], 1), uv, pic(A), pic(M * 127.5 + 127.5)


def named(glb):
    """The two pictures in it get names, so that Godot takes them out as <model>_colour.jpg and <model>_normal.jpg."""
    import json, struct
    long = struct.unpack("<I", glb[12:16])[0]; j = json.loads(glb[20:20 + long]); m = j["materials"][0]
    for what, t in (("colour", m["pbrMetallicRoughness"]["baseColorTexture"]), ("normal", m["normalTexture"])): j["images"][j["textures"][t["index"]]["source"]]["name"] = what
    b = json.dumps(j, separators=(",", ":")).encode(); b += b" " * (-len(b) % 4); out = struct.pack("<I", len(b)) + b"JSON" + b + glb[20 + long:]; return glb[:8] + struct.pack("<I", 12 + len(out)) + out


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("obj"); ap.add_argument("skin"); ap.add_argument("out"); ap.add_argument("--triangles", type=int, default=50000); ap.add_argument("--size", type=int, default=2048)
    ap.add_argument("--tall", type=float, default=1.0); ap.add_argument("--name", default="Model"); ap.add_argument("--quality", type=int, default=92); o = ap.parse_args(); t0 = time.time(); say = lambda *a: print("%5.1f s " % (time.time() - t0), *a, flush=True)
    import fast_simplification, trimesh
    V, T, F, FT = read_obj(o.obj); say("read", len(V), "corners", len(F), "triangles"); low = V[:, 1].min(); s = o.tall / (V[:, 1].max() - low); V = (V - [0, low, 0]) * s
    v, f = fast_simplification.simplify(V.astype(np.float32), F.astype(np.int32), target_count=o.triangles, agg=4.0); say("down to", len(f)); img = np.asarray(Image.open(o.skin).convert("RGB"), dtype=np.float64)
    v, f, n, tan, uv, a, m = bake(V, F, lambda hit, w: look_up(img, (T[FT[hit]] * w[:, :, None]).sum(1)), v, f, o.size, say); say("baked")
    import io
    def jpg(i, q): h = io.BytesIO(); i.save(h, "JPEG", quality=q, subsampling=0); h.seek(0); j = Image.open(h); j.load(); return j
    mat = trimesh.visual.material.PBRMaterial(name=o.name, baseColorTexture=jpg(a, o.quality), normalTexture=jpg(m, 94), metallicFactor=0.0, roughnessFactor=0.62)
    mesh = trimesh.Trimesh(v, f, vertex_normals=n, process=False, visual=trimesh.visual.TextureVisuals(uv=uv, material=mat)); scene = trimesh.Scene(); scene.add_geometry(mesh, node_name=o.name, geom_name=o.name); open(o.out, "wb").write(named(scene.export(file_type="glb"))); say("wrote", o.out)


if __name__ == "__main__": main()
