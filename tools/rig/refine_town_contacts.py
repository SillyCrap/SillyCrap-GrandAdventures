"""Rebake only the skin channels of the three original town models.

Requires NumPy and SciPy. Supply the original assets/models/folk directory
from b12193f9 and a separate output directory. All meshes, UVs, original
images, bind transforms, clip curves and the chef's separate coat stay put.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct

import numpy as np
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components, dijkstra

SOURCE = {
    "cat_frantic": "0a2c2d9764aac0a1e9ee5b264cde351364a06800f4ffcd24a94dbd8939ac379e",
    "cat_honey": "840e021f67c384af9570b269d1e11ad8f0b8c0f3c0a99fd2c87a18c6638c7076",
    "mayor_chuanshan": "dcf9e0fcb3f8b3ee3b742014aa8f646684c8f8158a2c3c4bb2f4acfa5de49e99",
}


class Rig:
    def __init__(self, path):
        self.data = bytearray(path.read_bytes())
        if hashlib.sha256(self.data).hexdigest() != SOURCE[path.stem]:
            raise ValueError(f"Expected the original bind and topology for {path}")
        size = struct.unpack_from("<I", self.data, 12)[0]
        self.doc = json.loads(self.data[20:20 + size])
        self.start = 28 + size
        self.joints = [self.doc["nodes"][i]["name"] for i in self.doc["skins"][0]["joints"]]
        self.regions = []

    def array(self, idx, writable=False):
        a = self.doc["accessors"][idx]
        view = self.doc["bufferViews"][a["bufferView"]]
        dtype = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        width = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        assert "byteStride" not in view and not a.get("normalized")
        start = self.start + view.get("byteOffset", 0) + a.get("byteOffset", 0)
        values = np.ndarray((a["count"], width), dtype, self.data, start)
        if writable:
            self.regions.append(slice(start, start + values.nbytes))
        else:
            values.setflags(write=False)
        return values

    def part(self, mesh, surface):
        prim = self.doc["meshes"][mesh]["primitives"][surface]
        attributes = prim["attributes"]
        return self.array(attributes["POSITION"]), self.array(prim["indices"]).reshape(-1, 3), attributes

    def skin(self, attributes, rows, target, strength):
        # Coalesce duplicate influences before selecting the eight largest.
        joint = [self.array(attributes["JOINTS_" + i], True) for i in "01"]
        weight = [self.array(attributes["WEIGHTS_" + i], True) for i in "01"]
        ids = np.hstack(joint)[rows]
        original = np.hstack(weight)[rows]
        dense = np.zeros((len(rows), len(self.joints)))
        np.add.at(dense, (np.arange(len(rows))[:, None], ids), original)
        fixed = np.zeros_like(dense)
        allowed = [self.joints.index(name) for name in target]
        if len(allowed) == 1:
            fixed[:, allowed[0]] = 1
        else:
            fixed[:, allowed] = dense[:, allowed]
            assert np.all(fixed.sum(axis=1) > .001)
            fixed /= fixed.sum(axis=1, keepdims=True)
        t = np.clip(strength, 0, 1).reshape(-1, 1)
        t = t * t * (3 - 2 * t)
        blend = dense * (1 - t) + fixed * t
        take = np.argsort(-blend, axis=1, kind="stable")[:, :8]
        result = np.take_along_axis(blend, take, axis=1)
        result /= result.sum(axis=1, keepdims=True)
        assert np.isfinite(result).all() and np.min(result) >= 0
        for bank in range(2):
            columns = slice(4 * bank, 4 * bank + 4)
            joint[bank][rows] = take[:, columns]
            weight[bank][rows] = result[:, columns]
        print(target, "vertices", len(rows), "fully pinned", int((t == 1).sum()),
              "max removed influence", round(float(np.max(dense - blend)), 4))


def graph(vertices, triangles):
    # Weld for analysis only. The original UV seams remain unchanged.
    p, inverse = np.unique(vertices, axis=0, return_inverse=True)
    ids = inverse.ravel()
    f = ids[triangles]
    edges = np.vstack((f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]))
    edges = np.unique(np.sort(edges, axis=1), axis=0)
    return p, ids, edges


def bind_seam(rig, mesh, surface, insert, spread, expected):
    verts, triangles, attributes = rig.part(mesh, surface)
    p, ids, edges = graph(verts, triangles)
    edge_length = np.linalg.norm(p[edges[:, 0]] - p[edges[:, 1]], axis=1)
    g = csr_matrix((edge_length, edges.T), shape=(len(p), len(p)))
    anchors = set(map(tuple, rig.part(mesh, insert)[0]))
    seam = [i for i, v in enumerate(p) if tuple(v) in anchors]
    assert len(seam) == expected
    # Follow the surface instead of catching the other paw across an air gap.
    distance = dijkstra(g, directed=False, indices=seam, min_only=True)[ids]
    selected = np.flatnonzero(distance < spread)
    rig.skin(attributes, selected, ["head"], 1 - distance[selected] / spread)
    piece, _, insert_attr = rig.part(mesh, insert)
    rig.skin(insert_attr, np.arange(len(piece)), ["head"], np.ones(len(piece)))


def mayor(rig):
    verts, triangles, attr = rig.part(0, 0)
    p, ids, edges = graph(verts, triangles)
    # Below the coat the two boots, staff and curled tail are separate
    # components even where the right boot almost touches the tail.
    edges = edges[(p[edges, 1] < .125).all(axis=1)]
    g = csr_matrix((np.ones(len(edges)), edges.T), shape=(len(p), len(p)))
    _, labels = connected_components(g, directed=False)
    for count, names in (
        (3569, ["tail_01", "tail_02", "tail_03", "tail_04"]),
        (1917, ["foot_r", "toe_r", "shin_r", "thigh_r"]),
        (1886, ["foot_l", "toe_l", "shin_l", "thigh_l"]),
    ):
        island, = np.flatnonzero(np.bincount(labels) == count)
        rows = np.flatnonzero(labels[ids] == island)
        rig.skin(attr, rows, names, (.125 - verts[rows, 1]) / .05)


def pack_mayor(rig, output):
    """Keep the .glb entry point. Separate the original albedo and skin
    streams so subsequent weight edits needn't rewrite the whole model."""
    doc = rig.doc
    buffers = [bytearray(), bytearray()]
    attributes = doc["meshes"][0]["primitives"][0]["attributes"]
    skin = {doc["accessors"][val]["bufferView"] for name, val in attributes.items()
            if name.startswith(("JOINTS_", "WEIGHTS_"))}
    image, = doc["images"]
    image_id = image["bufferView"]
    # Preserve bufferView numbers, including those shared by clip samplers.
    # The PNG is a third GLB buffer, keeping its original MIME and image ID.
    for i, view in enumerate(doc["bufferViews"]):
        start = rig.start + view.get("byteOffset", 0)
        block = rig.data[start:start + view["byteLength"]]
        if i == image_id:
            assert block.startswith(b"\x89PNG")
            buffers.append(block)
            view.update(buffer=2, byteOffset=0)
            continue
        target = int(i in skin)
        buf = buffers[target]
        buf.extend(bytes(-len(buf) % 4))
        view.update(buffer=target, byteOffset=len(buf))
        buf.extend(block)
    buffers[0].extend(bytes(-len(buffers[0]) % 4))
    doc["buffers"] = [{"byteLength": len(b)} for b in buffers]
    for i, name in enumerate(["mayor_chuanshan_skin.bin", "mayor_chuanshan_albedo.bin"], 1):
        doc["buffers"][i]["uri"] = name
        (output / name).write_bytes(buffers[i])
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    length = 28 + len(header) + len(buffers[0])
    return (struct.pack("<4sIII4s", b"glTF", 2, length, len(header), b"JSON") + header
            + struct.pack("<I4s", len(buffers[0]), b"BIN\0") + buffers[0])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use a separate destination for inspection")
    args.output.mkdir(exist_ok=True, parents=True)
    for key in SOURCE:
        path = args.source / (key + ".glb")
        rig = Rig(path)
        if key == "mayor_chuanshan":
            mayor(rig)
        elif key == "cat_frantic":
            # Pin the hat lining and seam to the head. Keep spring motion above it.
            bind_seam(rig, 1, 0, 1, .092, 41)
        else:
            # Only the carry rig lacks the ordinary chef's fitted eye islands.
            bind_seam(rig, 0, 0, 1, .052, 24)
        original = bytearray(path.read_bytes())
        for region in rig.regions:
            original[region] = rig.data[region]
        assert original == rig.data
        data = pack_mayor(rig, args.output) if key == "mayor_chuanshan" else rig.data
        (args.output / path.name).write_bytes(data)


if __name__ == "__main__":
    main()
