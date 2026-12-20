"""Remove the verified detached 630-triangle honey vapor ornament.

Usage: python remove_queen_baked_curl.py NEW_QUEEN.glb OUTPUT.glb
Reindexes only the matching surface, preserving source binary bytes and all
other surfaces, material/skin/morph accessors and animations exactly.
"""
import argparse
import json
from pathlib import Path
import struct
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

cli = argparse.ArgumentParser()
cli.add_argument("src", type=Path)
cli.add_argument("dst", type=Path)
args = cli.parse_args()
assert args.src.resolve() != args.dst.resolve()
content = args.src.read_bytes()
assert content[:4] == b"glTF"
size = struct.unpack_from("<I", content, 12)[0]
root = json.loads(content[20:20+size])
orig = content[28+size:]
raw = bytearray(orig)
MAIN = root["meshes"][0]
DT = {5126:"<f4", 5121:"u1", 5123:"<u2", 5125:"<u4"}
def arr(index,n):
    a=root["accessors"][index]
    bv=root["bufferViews"][a["bufferView"]]
    dt=np.dtype(DT[a["componentType"]])
    return np.ndarray((a["count"],n), dt, orig, bv.get("byteOffset",0)+a.get("byteOffset",0),
                      (bv.get("byteStride",dt.itemsize*n),dt.itemsize))
candidates=[]
for i, surface in enumerate(MAIN["primitives"]):
    verts=arr(surface["attributes"]["POSITION"],3)
    faces=arr(surface["indices"],1).reshape(-1,3)
    if len(faces)<630: continue
    points,inverse=np.unique(np.round(verts,5),axis=0,return_inverse=True)
    welded=inverse[faces]
    _,label=connected_components(coo_matrix((np.ones(welded.size),(welded.ravel(),np.roll(welded,1,axis=1).ravel())),shape=(len(points),len(points))).tocsr(),directed=False)
    tri_labels=label[welded[:,0]]
    for which in np.flatnonzero(np.bincount(tri_labels)==630):
        patch=points[label==which]
        if len(patch)==315 and np.allclose(patch.min(0),[.14787,.58147,.28358],atol=2e-5) and np.allclose(patch.max(0),[.32271,.92528,.38097],atol=2e-5):
            candidates.append((i,surface,faces,tri_labels==which))
assert len(candidates)==1,"No uniquely identified original curl; left the asset alone"
i,surface,faces,remove=candidates[0]
kept=faces[~remove]
assert len(faces)-len(kept)==630
raw.extend(bytes((-len(raw))%4))
index_view=len(root["bufferViews"])
bio=kept.astype(faces.dtype,copy=False).tobytes()
root["bufferViews"].append(dict(buffer=0,byteOffset=len(raw),byteLength=len(bio),target=34963))
raw.extend(bio)
old_ref=surface["indices"]
surface["indices"]=len(root["accessors"])
old_type=root["accessors"][old_ref]["componentType"]
root["accessors"].append(dict(bufferView=index_view,componentType=old_type,count=kept.size,type="SCALAR",min=[int(kept.min())],max=[int(kept.max())]))
root["buffers"][0]["byteLength"]=len(raw)
meta=json.dumps(root,separators=(",",":")).encode()
meta+=b" "*((-len(meta))%4)
raw.extend(bytes((-len(raw))%4))
args.dst.write_bytes(struct.pack("<4sII",b"glTF",2,28+len(meta)+len(raw))+struct.pack("<I4s",len(meta),b"JSON")+meta+struct.pack("<I4s",len(raw),b"BIN\0")+raw)
print(f"Removed exactly 630 original detached curl triangles from surface {i}: {len(faces)} to {len(kept)}; preserved {len(MAIN['primitives'])} surfaces and original BIN prefix.")
