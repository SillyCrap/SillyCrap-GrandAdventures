"""Apply a targeted scan-floor cleanup and independent toe weighting to Cheeks."""
import argparse
import hashlib
import json
import struct
from pathlib import Path

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

BASE = "de9c16d7346f6ac9733d25f94d168d59856a9723"
parser = argparse.ArgumentParser()
parser.add_argument("input", type=Path)
parser.add_argument("output", type=Path)
args = parser.parse_args()
original = args.input.read_bytes()
oid = hashlib.sha1(b"blob %d\0" % len(original) + original).hexdigest()
assert oid == BASE, "Face indices are authored for the exact live source blob"
json_len = struct.unpack_from("<I", original, 12)[0]
doc = json.loads(original[20:20 + json_len])
bin_ = bytearray(original[28 + json_len:])
prim = doc["meshes"][0]["primitives"][0]

def accessor(i):
    a = doc["accessors"][i]
    bv = doc["bufferViews"][a["bufferView"]]
    comps = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
    dt = np.dtype({5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]])
    return np.ndarray((a["count"], comps), dtype=dt, buffer=bin_,
                      offset=bv.get("byteOffset", 0) + a.get("byteOffset", 0),
                      strides=(bv.get("byteStride", comps * dt.itemsize), dt.itemsize))

v = accessor(prim["attributes"]["POSITION"])
joints = accessor(prim["attributes"]["JOINTS_0"])
weights = accessor(prim["attributes"]["WEIGHTS_0"])
indices = accessor(prim["indices"]).reshape(-1, 3)
# The first authored non-anatomical face run is the bare scan mat and connector.
# Three faces on the other side are the second flat scrap spur.
cut = np.r_[259:287, 4514:4517]
assert np.max(v[indices[cut]][:, :, 1]) < 0.027
keep = np.delete(indices, cut, axis=0)
n_old = len(indices)
indices[:len(keep)] = keep
doc["accessors"][prim["indices"]]["count"] = int(keep.size)
doc["accessors"][prim["indices"]]["max"] = [int(keep.max())]
doc["accessors"][prim["indices"]]["min"] = [int(keep.min())]

# Weld seam duplicates temporarily for the connected low-foot anatomy. The
# actual GLB keeps its original vertices, normals, UVs, and index layout.
p, welded = np.unique(np.round(v, 5), axis=0, return_inverse=True)
t = welded[keep]
edges = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
below = p[:, 1] < 0.097
edges = edges[np.all(below[edges], axis=1)]
graph = coo_matrix((np.ones(len(edges)), (edges[:, 0], edges[:, 1])),
                   shape=(len(p), len(p))).tocsr()
_, labels = connected_components(graph, directed=False)
ids, counts = np.unique(labels[below], return_counts=True)
feet = ids[np.argsort(-counts)[:2]]
assert (counts[np.argsort(-counts)[:2]] > 60).all()
foot_names = [doc["nodes"][i]["name"] for i in doc["skins"][0]["joints"]]
used = np.unique(keep)
stats = {}
for group in feet:
    source = used[labels[welded[used]] == group]
    side = "L" if np.median(v[source, 0]) < 0 else "R"
    own = foot_names.index("foot." + side)
    sole = source[v[source, 1] <= 0.055]
    start = np.sum(weights[sole] * (joints[sole] == own), axis=1)
    for i in source:
        # The toes move together. Feather upper sole at the shank joint so
        # the fold doesn't make a hard seam into the untouched upper leg.
        w = np.clip((.097 - float(v[i, 1])) / (.097 - .055), 0.0, 1.0)
        w = w * w * (3 - 2 * w)
        blend = np.bincount(joints[i], weights=weights[i], minlength=len(foot_names)) * (1.0 - w)
        blend[own] += w
        top = np.argsort(-blend, kind="stable")[:4]
        joints[i] = top
        weights[i] = blend[top] / blend[top].sum()
    finish = np.sum(weights[sole] * (joints[sole] == own), axis=1)
    assert (finish >= .99999).all()
    stats[side] = (len(source), len(sole), float(start.mean()), float(finish.mean()))
assert sorted(stats) == ["L", "R"]
assert np.allclose(weights.sum(1), 1, atol=3e-7)

out = json.dumps(doc, separators=(",", ":")).encode()
out += b" " * ((-len(out)) % 4)
payload = struct.pack("<I4s", len(out), b"JSON") + out + struct.pack("<I4s", len(bin_), b"BIN\0") + bin_
args.output.write_bytes(struct.pack("<4sII", b"glTF", 2, 12 + len(payload)) + payload)
print(f"Removed {n_old - len(keep)} scan-floor faces ({n_old} to {len(keep)}); toes bound to separate joints.")
for side, (painted, sole, before, after) in sorted(stats.items()):
    print(f"Foot {side}: {painted} repainted vertices; {sole} core sole verts: {before:.1%} -> {after:.1%} own joint.")
