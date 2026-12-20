"""Move the heroes' authored hoof gloves out of a body GLB.

Usage: python tools/rig/split_boxing_gloves.py source.glb hero.glb equipment.glb
The equipment scene retains the original two bone-local offsets, meshes and
materials. Runtime attaches them to the appropriate hoof only after pickup.
"""
import copy
import json
import struct
import sys
from pathlib import Path


def pack(path, data, payload):
    data["buffers"][0]["byteLength"] = len(payload)
    doc = json.dumps(data, separators=(",", ":")).encode()
    doc += b" " * (-len(doc) % 4)
    Path(path).write_bytes(struct.pack("<4sII", b"glTF", 2, 28+len(doc)+len(payload))
                           + struct.pack("<I4s", len(doc), b"JSON") + doc
                           + struct.pack("<I4s", len(payload), b"BIN\0") + payload)


def split(source, body_path, gloves_path):
    raw = Path(source).read_bytes()
    size, tag = struct.unpack_from("<I4s", raw, 12)
    if raw[:8] != b"glTF\x02\0\0\0" or tag != b"JSON" or raw[24+size:28+size] != b"BIN\0":
        raise ValueError("Expected a binary glTF scene")
    body = json.loads(raw[20:20+size])
    payload = raw[28+size:]
    by_name = {n["name"]: i for i, n in enumerate(body["nodes"]) if "name" in n}
    gloves = [by_name[name] for name in ("glove_L", "glove_R")]
    for i, bone in zip(gloves, ("FL_hoof", "FR_hoof")):
        if i not in body["nodes"][by_name[bone]]["children"] or body["nodes"][i].get("children"):
            raise ValueError("The original hoof attachment is missing")
    gear = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0, 1]}],
            "nodes": [], "meshes": [], "materials": [], "accessors": [],
            "bufferViews": [], "buffers": [{}]}
    gear_bytes = bytearray()
    remaps = {name: {} for name in ("accessors", "bufferViews", "materials", "meshes")}

    def move(key, i):
        indices = remaps[key]
        if i in indices:
            return indices[i]
        item = copy.deepcopy(body[key][i])
        if key == "bufferViews":
            if item["buffer"] != 0 or item.get("extensions"):
                raise ValueError("Expected one uncompressed buffer")
            start, length = item.get("byteOffset", 0), item["byteLength"]
            gear_bytes.extend(bytes(-len(gear_bytes) % 4))
            item["byteOffset"] = len(gear_bytes)
            gear_bytes.extend(payload[start:start+length])
        elif key == "accessors":
            if "sparse" in item:
                raise ValueError("Unexpected sparse prop accessor")
            item["bufferView"] = move("bufferViews", item["bufferView"])
        elif key == "materials":
            material = item.get("pbrMetallicRoughness", {})
            if any(k.endswith("Texture") for k in [*item, *material]) or item.get("extensions"):
                raise ValueError("Expected solid-color gear materials")
        elif key == "meshes":
            for surface in item["primitives"]:
                surface["attributes"] = {attr: move("accessors", buf) for attr, buf in surface["attributes"].items()}
                surface["indices"] = move("accessors", surface["indices"])
                surface["material"] = move("materials", surface["material"])
        indices[i] = len(gear[key])
        gear[key].append(item)
        return indices[i]

    glove_meshes = set()
    for i in gloves:
        node = copy.deepcopy(body["nodes"][i])
        glove_meshes.add(node["mesh"])
        node["mesh"] = move("meshes", node["mesh"])
        gear["nodes"].append(node)

    kept_nodes = [i for i in range(len(body["nodes"])) if i not in gloves]
    node_map = {old: new for new, old in enumerate(kept_nodes)}
    kept_meshes = [i for i in range(len(body["meshes"])) if i not in glove_meshes]
    mesh_map = {old: new for new, old in enumerate(kept_meshes)}
    body["meshes"] = [body["meshes"][i] for i in kept_meshes]
    body["nodes"] = [body["nodes"][i] for i in kept_nodes]
    for node in body["nodes"]:
        if "children" in node:
            node["children"] = [node_map[c] for c in node["children"] if c in node_map]
            if not node["children"]:
                del node["children"]
        if "mesh" in node:
            node["mesh"] = mesh_map[node["mesh"]]
    for skin in body["skins"]:
        skin["joints"] = [node_map[k] for k in skin["joints"]]
        if "skeleton" in skin:
            skin["skeleton"] = node_map[skin["skeleton"]]
    for animation in body.get("animations", []):
        for track in animation["channels"]:
            target = track["target"]
            if "node" in target:
                target["node"] = node_map[target["node"]]
    for scene in body["scenes"]:
        scene["nodes"] = [node_map[i] for i in scene["nodes"]]
    gear_bytes.extend(bytes(-len(gear_bytes) % 4))
    pack(body_path, body, payload)
    pack(gloves_path, gear, gear_bytes)


if __name__ == "__main__":
    split(*sys.argv[1:])
